--!nonstrict
-- A fake Instance tree: Instance.new, Parent/children, Name, properties, attributes, tags,
-- the usual signals, FindFirstChild*, WaitForChild (yields on the virtual clock), Clone, Destroy,
-- and a small class table (Model, parts, Folder, ProximityPrompt, Humanoid, Seat ...). Other fakes
-- add their own classes with `define`.
--
-- Known differences from the engine:
--  * Any property can be read or written on any class; an unknown one reads as nil instead of
--    raising "is not a valid member". A typo in a property name does not fail a test.
--  * Properties do not interact (setting Position does not move CFrame, no physics, no
--    Touched, no ancestry-based replication).
--  * Signals run handlers immediately (see signal.luau).
--  * AncestryChanged fires for the instance and its descendants, but not Changed on children.
--  * Clone copies properties, attributes, tags and children but no connections; it ignores
--    Archivable. A property that refers to an Instance (PrimaryPart) keeps pointing at the same
--    Instance, or at its copy when that Instance is inside the cloned tree.
--  * Tags live in the CollectionService fake (when one is attached); instances do not report
--    "added to the data model" to tag signals, only AddTag does.
--  * Destroyed instances keep readable properties, and reparenting them raises like the engine.

local roblox = require("@lune/roblox")
local Signal = require("./signal")

local STANDARD_SIGNALS = {
	ChildAdded = true,
	ChildRemoved = true,
	DescendantAdded = true,
	DescendantRemoving = true,
	AncestryChanged = true,
	Destroying = true,
	Changed = true,
	AttributeChanged = true,
}

-- The class tree used by IsA.
local PARENTS = {
	Part = "BasePart",
	MeshPart = "BasePart",
	Seat = "BasePart",
	VehicleSeat = "BasePart",
	SpawnLocation = "BasePart",
	WedgePart = "BasePart",
	BasePart = "PVInstance",
	Model = "PVInstance",
	PVInstance = "Instance",
	RemoteEvent = "BaseRemoteEvent",
	UnreliableRemoteEvent = "BaseRemoteEvent",
	BaseRemoteEvent = "Instance",
}

local Instances = {}

local function clonePlain(value)
	if type(value) == "table" then
		return table.clone(value)
	end
	return value
end

function Instances.new(scheduler)
	local F: any = {}
	local states = setmetatable({}, { __mode = "k" })
	local classes = {} -- name -> definition
	local resolved = {} -- name -> merged definition
	local meta = {}

	local function define(name: string, def)
		def = def or {}
		def.name = name
		classes[name] = def
		resolved[name] = nil
	end
	F.define = define

	local function merged(className: string)
		local cached = resolved[className]
		if cached then
			return cached
		end
		local chain = {}
		local cursor: string? = className
		while cursor do
			table.insert(chain, 1, cursor)
			local def = classes[cursor]
			if def and def.parent then
				cursor = def.parent
			elseif PARENTS[cursor] then
				cursor = PARENTS[cursor]
			elseif cursor ~= "Instance" then
				cursor = "Instance"
			else
				cursor = nil
			end
		end
		local out = { methods = {}, setters = {}, getters = {}, signals = {}, defaults = {}, inits = {}, ancestors = {} }
		for _, name in chain do
			out.ancestors[name] = true
			local def = classes[name]
			if def then
				for k, v in def.methods or {} do
					out.methods[k] = v
				end
				for k, v in def.setters or {} do
					out.setters[k] = v
				end
				for k, v in def.getters or {} do
					out.getters[k] = v
				end
				for _, s in def.signals or {} do
					out.signals[s] = true
				end
				for k, v in def.defaults or {} do
					out.defaults[k] = v
				end
				if def.init then
					table.insert(out.inits, def.init)
				end
			end
		end
		resolved[className] = out
		return out
	end

	local function isInstance(value): boolean
		return type(value) == "table" and states[value] ~= nil
	end
	F.isInstance = isInstance

	local function stateOf(inst)
		return states[inst]
	end
	F.stateOf = stateOf

	local function signalOf(st, inst, name: string)
		local signal = st.signals[name]
		if not signal then
			signal = Signal.new(scheduler, name)
			st.signals[name] = signal
		end
		return signal
	end
	F.signalOf = function(inst, name: string)
		return signalOf(states[inst], inst, name)
	end

	local function fire(st, inst, name: string, ...)
		local signal = st.signals[name]
		if signal then
			signal:Fire(...)
		end
	end

	local function ancestorsOf(st)
		local list = {}
		local cursor = st.parent
		while cursor do
			table.insert(list, cursor)
			cursor = states[cursor].parent
		end
		return list
	end

	local function isDescendantOf(inst, ancestor): boolean
		local cursor = states[inst].parent
		while cursor do
			if cursor == ancestor then
				return true
			end
			cursor = states[cursor].parent
		end
		return false
	end

	local function fireAncestry(inst, newParent)
		local st = states[inst]
		fire(st, inst, "AncestryChanged", inst, newParent)
		local sig = st.propSignals and st.propSignals.Parent
		if sig then
			sig:Fire()
		end
		for _, child in table.clone(st.children) do
			fireAncestry(child, states[child].parent)
		end
	end

	local function setParent(inst, newParent)
		local st = states[inst]
		if newParent ~= nil and not isInstance(newParent) then
			error("Attempt to set Parent to a non-Instance value", 3)
		end
		if st.destroyed and newParent ~= nil then
			error(("The Parent property of %s is locked because it was destroyed"):format(st.name), 3)
		end
		if st.parent == newParent then
			return
		end
		if newParent == inst or (newParent ~= nil and isDescendantOf(newParent, inst)) then
			error("Attempt to set " .. st.name .. " as its own ancestor", 3)
		end
		local old = st.parent
		if old then
			local oldSt = states[old]
			local at = table.find(oldSt.children, inst)
			if at then
				table.remove(oldSt.children, at)
			end
			fire(oldSt, old, "ChildRemoved", inst)
			fire(oldSt, old, "DescendantRemoving", inst)
			for _, a in ancestorsOf(oldSt) do
				fire(states[a], a, "DescendantRemoving", inst)
			end
		end
		st.parent = newParent
		fireAncestry(inst, newParent)
		if newParent then
			local newSt = states[newParent]
			table.insert(newSt.children, inst)
			fire(newSt, newParent, "ChildAdded", inst)
			fire(newSt, newParent, "DescendantAdded", inst)
			for _, a in ancestorsOf(newSt) do
				fire(states[a], a, "DescendantAdded", inst)
			end
		end
	end

	local function notifyProperty(st, inst, name: string, value)
		local sig = st.propSignals and st.propSignals[name]
		if sig then
			sig:Fire()
		end
		fire(st, inst, "Changed", name)
	end

	local function findChild(st, name: string, recursive: boolean?)
		for _, child in st.children do
			if states[child].name == name then
				return child
			end
		end
		if st.exposed and st.exposed[name] ~= nil then
			return st.exposed[name]
		end
		if recursive then
			for _, child in st.children do
				local found = findChild(states[child], name, true)
				if found then
					return found
				end
			end
		end
		return nil
	end

	local function descendants(st, out)
		for _, child in st.children do
			table.insert(out, child)
			descendants(states[child], out)
		end
		return out
	end

	-- Methods every instance has ------------------------------------------------------------
	local BASE = {}

	function BASE.IsA(self, className: string)
		return merged(states[self].class).ancestors[className] == true
	end

	function BASE.GetFullName(self)
		local parts = {}
		local cursor = self
		while cursor do
			local st = states[cursor]
			if st.class ~= "DataModel" then
				table.insert(parts, 1, st.name)
			end
			cursor = st.parent
		end
		return table.concat(parts, ".")
	end

	function BASE.IsDescendantOf(self, ancestor)
		return isDescendantOf(self, ancestor)
	end

	function BASE.IsAncestorOf(self, other)
		return isInstance(other) and isDescendantOf(other, self)
	end

	function BASE.FindFirstChild(self, name: string, recursive: boolean?)
		return findChild(states[self], name, recursive)
	end

	function BASE.FindFirstChildOfClass(self, className: string)
		for _, child in states[self].children do
			if states[child].class == className then
				return child
			end
		end
		return nil
	end

	function BASE.FindFirstChildWhichIsA(self, className: string, recursive: boolean?)
		local function search(st)
			for _, child in st.children do
				if merged(states[child].class).ancestors[className] then
					return child
				end
			end
			if recursive then
				for _, child in st.children do
					local found = search(states[child])
					if found then
						return found
					end
				end
			end
			return nil
		end
		return search(states[self])
	end

	function BASE.FindFirstAncestor(self, name: string)
		for _, a in ancestorsOf(states[self]) do
			if states[a].name == name then
				return a
			end
		end
		return nil
	end

	function BASE.FindFirstAncestorOfClass(self, className: string)
		for _, a in ancestorsOf(states[self]) do
			if states[a].class == className then
				return a
			end
		end
		return nil
	end

	function BASE.FindFirstAncestorWhichIsA(self, className: string)
		for _, a in ancestorsOf(states[self]) do
			if merged(states[a].class).ancestors[className] then
				return a
			end
		end
		return nil
	end

	function BASE.GetChildren(self)
		return table.clone(states[self].children)
	end

	function BASE.GetDescendants(self)
		return descendants(states[self], {})
	end

	function BASE.WaitForChild(self, name: string, timeout: number?)
		local st = states[self]
		local found = findChild(st, name, false)
		if found then
			return found
		end
		if scheduler.active == 0 or not coroutine.isyieldable() then
			return nil -- cannot wait from the test's main thread
		end
		local co = coroutine.running()
		local finished = false
		local conn, timer
		local function finish(value)
			if finished then
				return
			end
			finished = true
			conn:Disconnect()
			if timer then
				scheduler:cancel(timer)
			end
			scheduler:wake(co, value)
		end
		conn = signalOf(st, self, "ChildAdded"):Connect(function(child)
			if states[child].name == name then
				finish(child)
			end
		end)
		if timeout then
			timer = scheduler:delay(timeout, function()
				finish(nil)
			end)
		end
		return coroutine.yield()
	end

	function BASE.SetAttribute(self, name: string, value)
		local st = states[self]
		local old = st.attrs[name]
		if old == value then
			return
		end
		st.attrs[name] = value
		local sig = st.attrSignals and st.attrSignals[name]
		if sig then
			sig:Fire()
		end
		fire(st, self, "AttributeChanged", name)
	end

	function BASE.GetAttribute(self, name: string)
		return states[self].attrs[name]
	end

	function BASE.GetAttributes(self)
		return table.clone(states[self].attrs)
	end

	function BASE.GetAttributeChangedSignal(self, name: string)
		local st = states[self]
		st.attrSignals = st.attrSignals or {}
		local sig = st.attrSignals[name]
		if not sig then
			sig = Signal.new(scheduler, "Attribute:" .. name)
			st.attrSignals[name] = sig
		end
		return sig
	end

	function BASE.GetPropertyChangedSignal(self, name: string)
		local st = states[self]
		st.propSignals = st.propSignals or {}
		local sig = st.propSignals[name]
		if not sig then
			sig = Signal.new(scheduler, "Property:" .. name)
			st.propSignals[name] = sig
		end
		return sig
	end

	function BASE.AddTag(self, tag: string)
		if F.collection then
			F.collection:AddTag(self, tag)
		end
	end

	function BASE.RemoveTag(self, tag: string)
		if F.collection then
			F.collection:RemoveTag(self, tag)
		end
	end

	function BASE.HasTag(self, tag: string)
		return F.collection ~= nil and F.collection:HasTag(self, tag)
	end

	function BASE.GetTags(self)
		return if F.collection then F.collection:GetTags(self) else {}
	end

	function BASE.ClearAllChildren(self)
		for _, child in table.clone(states[self].children) do
			child:Destroy()
		end
	end

	function BASE.Destroy(self)
		local st = states[self]
		if st.destroyed then
			return
		end
		st.destroyed = true
		fire(st, self, "Destroying")
		for _, child in table.clone(st.children) do
			child:Destroy()
		end
		if st.parent then
			st.destroyed = false -- allow the unparent, then lock again
			setParent(self, nil)
			st.destroyed = true
		end
		for _, signal in st.signals do
			signal:DisconnectAll()
		end
	end

	function BASE.Clone(self)
		local st = states[self]
		local copy = F.new(st.class)
		local cst = states[copy]
		cst.name = st.name
		for k, v in st.props do
			-- An Instance-valued property (PrimaryPart, an ObjectValue's Value) is a reference, never a copy.
			cst.props[k] = if states[v] ~= nil then v else clonePlain(v)
		end
		for k, v in st.attrs do
			cst.attrs[k] = v
		end
		if F.collection then
			for _, tag in F.collection:GetTags(self) do
				F.collection:AddTag(copy, tag)
			end
		end
		for _, child in st.children do
			local c = child:Clone()
			states[c].parent = nil
			setParent(c, copy)
		end
		-- Like the engine, a reference to something inside the cloned tree points at its copy (a vehicle's PrimaryPart is the new body).
		local map = { [self] = copy }
		local originals, copies = self:GetDescendants(), copy:GetDescendants()
		for i, original in originals do
			map[original] = copies[i]
		end
		for _, node in map do
			for k, v in states[node].props do
				if type(v) == "table" and map[v] ~= nil then
					states[node].props[k] = map[v]
				end
			end
		end
		return copy
	end

	classes.Instance = { methods = BASE }

	-- The metatable --------------------------------------------------------------------------
	function meta.__index(inst, key)
		local st = states[inst]
		if not st then
			return nil
		end
		local def = merged(st.class)
		local getter = def.getters[key]
		if getter then
			return getter(inst, st)
		end
		local method = def.methods[key]
		if method then
			return method
		end
		if key == "ClassName" then
			return st.class
		elseif key == "Name" then
			return st.name
		elseif key == "Parent" then
			return st.parent
		end
		if STANDARD_SIGNALS[key] or def.signals[key] then
			return signalOf(st, inst, key)
		end
		local prop = st.props[key]
		if prop ~= nil then
			return prop
		end
		if type(key) == "string" then
			return findChild(st, key, false)
		end
		return nil
	end

	function meta.__newindex(inst, key, value)
		local st = states[inst]
		if key == "Parent" then
			setParent(inst, value)
			return
		elseif key == "Name" then
			if st.name ~= value then
				st.name = tostring(value)
				notifyProperty(st, inst, "Name", value)
			end
			return
		elseif key == "ClassName" then
			error("ClassName is read-only", 2)
		end
		local def = merged(st.class)
		local old = st.props[key]
		local setter = def.setters[key]
		if setter then
			local handled = setter(inst, st, value, old)
			if handled == true then
				return
			end
		end
		st.props[key] = value
		if old ~= value then
			notifyProperty(st, inst, key, value)
		end
	end

	function meta.__tostring(inst)
		return states[inst].name
	end

	-- Construction ---------------------------------------------------------------------------
	function F.new(className: string, parent)
		local def = merged(className)
		local inst = setmetatable({}, meta)
		local st = {
			class = className,
			name = className,
			parent = nil,
			children = {},
			props = {},
			attrs = {},
			signals = {},
			destroyed = false,
		}
		for k, v in def.defaults do
			st.props[k] = clonePlain(v)
		end
		states[inst] = st
		for _, init in def.inits do
			init(inst, st)
		end
		if parent ~= nil then
			setParent(inst, parent)
		end
		return inst
	end

	-- Adds a child-like member that FindFirstChild / WaitForChild / indexing return, without
	-- parenting anything (used to expose game module folders under a container).
	function F.expose(inst, name: string, value)
		local st = states[inst]
		st.exposed = st.exposed or {}
		st.exposed[name] = value
		st.props[name] = value
	end

	F.Instance = { new = F.new }

	-- Built-in classes -----------------------------------------------------------------------
	define("Folder")
	define("Model", {
		methods = {
			GetPivot = function(self)
				local st = states[self]
				if st.props.__pivot then
					return st.props.__pivot
				end
				local root = findChild(st, "HumanoidRootPart", false)
				if root and root.CFrame then
					return root.CFrame
				end
				local primary = st.props.PrimaryPart
				if primary and primary.CFrame then
					return primary.CFrame
				end
				return roblox.CFrame.new()
			end,
			PivotTo = function(self, cf)
				local st = states[self]
				st.props.__pivot = cf
				local root = findChild(st, "HumanoidRootPart", false)
				if root then
					root.CFrame = cf
					root.Position = cf.Position
				end
				-- A model with a PrimaryPart (a vehicle) moves that part; the other parts are not simulated.
				local primary = st.props.PrimaryPart
				if primary then
					local before = primary.CFrame
					primary.CFrame = cf
					primary.Position = cf.Position
					-- A vehicle's other parts are welded to its PrimaryPart in the engine, so they move with it (rigidly).
					if before and not root then
						local delta = cf * before:Inverse()
						for _, d in self:GetDescendants() do
							if d ~= primary and d:IsA("BasePart") and d.CFrame then
								d.CFrame = delta * d.CFrame
								d.Position = d.CFrame.Position
							end
						end
					end
				end
			end,
			MoveTo = function(self, position)
				local st = states[self]
				local root = findChild(st, "HumanoidRootPart", false)
				if root then
					root.Position = position
					root.CFrame = roblox.CFrame.new(position)
				end
			end,
		},
	})
	define("BasePart", {
		defaults = {
			Position = roblox.Vector3.zero,
			Size = roblox.Vector3.new(4, 1, 2),
			Anchored = false,
			CanTouch = true,
			CanCollide = true,
			Transparency = 0,
			CollisionGroup = "Default",
			AssemblyLinearVelocity = roblox.Vector3.zero,
			AssemblyAngularVelocity = roblox.Vector3.zero,
		},
		methods = {
			GetPivot = function(self)
				return self.CFrame or roblox.CFrame.new(self.Position)
			end,
			PivotTo = function(self, cf)
				self.CFrame = cf
				self.Position = cf.Position
			end,
			-- Network ownership is only recorded (NetworkOwner: a Player, or nil for the server). Like the engine, an anchored part
			-- cannot be given an owner: the call raises.
			SetNetworkOwner = function(self, player)
				if self.Anchored then
					error("Network Ownership API cannot be called on Anchored parts or parts welded to Anchored parts.", 2)
				end
				self.NetworkOwner = player
			end,
			GetNetworkOwner = function(self)
				return self.NetworkOwner
			end,
			SetNetworkOwnershipAuto = function(self)
				self.NetworkOwner = nil
			end,
		},
	})
	define("ProximityPrompt", {
		signals = { "Triggered", "PromptShown", "PromptHidden" },
		defaults = { Enabled = true, MaxActivationDistance = 10, HoldDuration = 0, ActionText = "", ObjectText = "" },
		methods = {
			-- Test helper: a player uses the prompt. Returns whether it fired (a disabled prompt
			-- cannot be used).
			_trigger = function(self, player)
				if not self.Enabled then
					return false
				end
				signalOf(states[self], self, "Triggered"):Fire(player)
				return true
			end,
		},
	})
	define("BindableEvent", {
		signals = { "Event" },
		methods = {
			Fire = function(self, ...)
				signalOf(states[self], self, "Event"):Fire(...)
			end,
		},
	})
	define("BindableFunction")
	define("Animation")
	define("ParticleEmitter")
	define("Weld")
	define("Configuration")
	define("StringValue")
	define("NumberValue")
	define("IntValue")
	define("BoolValue")
	define("ObjectValue")

	return F
end

return Instances
