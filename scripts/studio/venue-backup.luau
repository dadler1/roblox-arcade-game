-- Backs up and restores Workspace.Venue as JSON, because Studio can't write
-- files itself. Run in the Edit datamodel through execute_luau; it talks to
-- scripts/studio/backup-receiver.py on localhost (start that first).
--
--   execute_luau code (Edit):
--     local HttpService = game:GetService("HttpService")
--     return loadstring(HttpService:GetAsync("http://127.0.0.1:34891/script/venue-backup.luau"))("export")
--   or, if loadstring is off, paste this file with its `local mode, arg = ...` line
--   changed to e.g. `local mode, arg = "export", nil`.
--
--   "export"            serialize Workspace.Venue and POST it; the receiver files it in backups/
--   "restore" [name]    GET the newest backup (or backups/<name>) and rebuild it as
--                       Workspace.VenueRestored, beside the live venue (nothing is replaced)
--   "hash" [root]       the fingerprint of Workspace.<root> (default Venue)
--   "diff"              the first instances that differ between Venue and VenueRestored
--   "classes"           which classes Workspace.Venue holds and which this script can't back up
--
-- The fingerprint covers names, classes, properties, attributes and tags, and
-- ignores child order, so export -> restore -> "hash" VenueRestored must equal
-- "hash" Venue. Only the properties listed below are saved; anything else is
-- reported as skipped (classes) or not compared (properties).
--
-- Instance references (Weld.Part0, Weld.Part1, WeldConstraint, Model.PrimaryPart) are saved
-- as {"I", record id} of the target, which must be inside the exported venue (a target
-- outside it counts as "unencoded"). Restore sets them in a second pass, after every
-- instance exists. The fingerprint compares them by the target's path.
-- Attributes whose name starts with "RBX_" (the Studio assistant's RBX_AI_GENERATED and
-- friends) are saved in the export, but a script cannot set them ("CoreScript permission
-- required"), so restore skips them and the fingerprint ignores them.
-- VehicleSeat, Weld, WeldConstraint and UIGradient are saved since 2026-11-23 (LB3).
--
-- MeshPart (MeshId, TextureID, CollisionFidelity, RenderFidelity), SurfaceAppearance
-- and each part's MaterialVariant name are saved. MeshId can't be assigned to a
-- MeshPart made with Instance.new in some contexts, so restore first tries to set
-- it, then builds the part with AssetService:CreateMeshPartAsync, and if neither
-- works it keeps an empty MeshPart and counts it ("mesh failures" in the restore
-- message, and a fingerprint that no longer matches). The MaterialVariant instances
-- themselves live in MaterialService, not in the venue, so only their names are kept.

local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local AssetService = game:GetService("AssetService")

local BASE = "http://127.0.0.1:34891"
local CHUNK = 700000 -- bytes per POST, under Roblox's request size limit

-- Properties by class --------------------------------------------------------------
local PART = {
	"Anchored",
	"CanCollide",
	"CanQuery",
	"CanTouch",
	"CastShadow",
	"Color",
	"Material",
	"Transparency",
	"Reflectance",
	"Size",
	"CFrame",
	"Massless",
	"Locked",
	"TopSurface",
	"BottomSurface",
	"LeftSurface",
	"RightSurface",
	"FrontSurface",
	"BackSurface",
	"MaterialVariant",
	"CustomPhysicalProperties", -- the bumper cars' Puck; nil (the default) is left out
}
local GUI = {
	"AnchorPoint",
	"BackgroundColor3",
	"BackgroundTransparency",
	"BorderSizePixel",
	"Position",
	"Size",
	"Visible",
	"ZIndex",
	"LayoutOrder",
	"Rotation",
	"ClipsDescendants",
}
local TEXT = {
	"Text",
	"TextColor3",
	"TextSize",
	"TextScaled",
	"TextWrapped",
	"TextTransparency",
	"TextStrokeTransparency",
	"TextStrokeColor3",
	"Font",
	"TextXAlignment",
	"TextYAlignment",
	"RichText",
	"LineHeight",
}

local function join(...)
	local out = {}
	for _, list in { ... } do
		for _, p in list do
			table.insert(out, p)
		end
	end
	return out
end

local PROPS = {
	Part = join({ "Shape" }, PART),
	MeshPart = join(PART, { "MeshId", "TextureID", "CollisionFidelity", "RenderFidelity" }),
	SurfaceAppearance = { "ColorMap", "MetalnessMap", "NormalMap", "RoughnessMap", "AlphaMode" },
	WedgePart = PART,
	CornerWedgePart = PART,
	TrussPart = PART,
	Seat = join(PART, { "Disabled" }),
	VehicleSeat = join(PART, { "Disabled", "MaxSpeed", "Torque", "TurnSpeed", "HeadsUpDisplay" }),
	Weld = { "C0", "C1", "Enabled", "Part0", "Part1" },
	WeldConstraint = { "Enabled", "Part0", "Part1" },
	UIGradient = { "Color", "Enabled", "Offset", "Rotation", "Transparency" },
	SpawnLocation = join({ "Shape" }, PART, { "Neutral", "Duration", "AllowTeamChangeOnTouch", "Enabled" }),
	Model = { "PrimaryPart" },
	Folder = {},
	SpecialMesh = { "MeshType", "MeshId", "TextureId", "Scale", "Offset", "VertexColor" },
	Decal = { "Texture", "Face", "Transparency", "Color3", "ZIndex" },
	Texture = { "Texture", "Face", "Transparency", "Color3", "ZIndex", "StudsPerTileU", "StudsPerTileV" },
	PointLight = { "Color", "Brightness", "Range", "Shadows", "Enabled" },
	SpotLight = { "Color", "Brightness", "Range", "Shadows", "Enabled", "Angle", "Face" },
	SurfaceLight = { "Color", "Brightness", "Range", "Shadows", "Enabled", "Angle", "Face" },
	SurfaceGui = {
		"Face",
		"SizingMode",
		"PixelsPerStud",
		"LightInfluence",
		"AlwaysOnTop",
		"Brightness",
		"Enabled",
		"ClipsDescendants",
		"CanvasSize",
		"ZIndexBehavior",
	},
	BillboardGui = { "Size", "StudsOffset", "ExtentsOffset", "MaxDistance", "AlwaysOnTop", "LightInfluence", "Enabled", "ClipsDescendants" },
	Frame = GUI,
	TextLabel = join(GUI, TEXT),
	TextButton = join(GUI, TEXT),
	ImageLabel = join(GUI, { "Image", "ImageColor3", "ImageTransparency", "ScaleType" }),
	UICorner = { "CornerRadius" },
	UIStroke = { "Color", "Thickness", "Transparency", "ApplyStrokeMode" },
	UIListLayout = { "FillDirection", "HorizontalAlignment", "VerticalAlignment", "SortOrder", "Padding" },
	UIPadding = { "PaddingTop", "PaddingBottom", "PaddingLeft", "PaddingRight" },
	Attachment = { "CFrame" },
	Sound = { "SoundId", "Volume", "Looped", "PlaybackSpeed", "RollOffMaxDistance", "RollOffMinDistance", "RollOffMode" },
	ProximityPrompt = { "ActionText", "ObjectText", "HoldDuration", "MaxActivationDistance", "RequiresLineOfSight", "Enabled", "KeyboardKeyCode", "Style" },
	ClickDetector = { "MaxActivationDistance" },
	StringValue = { "Value" },
	BoolValue = { "Value" },
	NumberValue = { "Value" },
	IntValue = { "Value" },
	ParticleEmitter = {
		"Color",
		"Size",
		"Transparency",
		"Lifetime",
		"Rate",
		"Speed",
		"SpreadAngle",
		"LightEmission",
		"Texture",
		"Enabled",
		"Rotation",
		"RotSpeed",
		"Acceleration",
	},
	Script = { "Source", "Enabled" },
	LocalScript = { "Source", "Enabled" },
	ModuleScript = { "Source" },
}

-- Encoding -------------------------------------------------------------------------
-- Numbers are kept exactly as Studio reports them (float32 widened to double). Rounding
-- them looks tidier but moves a value by one step now and then on the way back
-- (Part.Color is 8-bit, rotation matrices are renormalised), which would break the fingerprint.

-- Record id of every instance serialize() will write, so an Instance property can be saved as
-- the target's id. serialize() fills it before it encodes anything.
local refIds: { [Instance]: number } = {}

local function r4(n: number): number
	return if n == 0 then 0 else n -- also turns -0 into 0, which a rebuilt CFrame loses
end

local function encode(v: any): any
	local t = typeof(v)
	if t == "number" then
		return r4(v)
	elseif t == "boolean" or t == "string" then
		return v
	elseif t == "Color3" then
		return { "C", v.R, v.G, v.B } -- unrounded: Part.Color is stored in 8 bits and a rounded value can land one step off
	elseif t == "Vector3" then
		return { "V", r4(v.X), r4(v.Y), r4(v.Z) }
	elseif t == "Vector2" then
		return { "V2", r4(v.X), r4(v.Y) }
	elseif t == "CFrame" then
		local c = { v:GetComponents() }
		for i, x in c do
			c[i] = r4(x)
		end
		return { "CF", table.unpack(c) }
	elseif t == "UDim2" then
		return { "U2", r4(v.X.Scale), v.X.Offset, r4(v.Y.Scale), v.Y.Offset }
	elseif t == "UDim" then
		return { "U", r4(v.Scale), v.Offset }
	elseif t == "EnumItem" then
		return { "E", tostring(v.EnumType), v.Name }
	elseif t == "NumberRange" then
		return { "NR", r4(v.Min), r4(v.Max) }
	elseif t == "NumberSequence" then
		local out = { "NS" }
		for _, k in v.Keypoints do
			table.insert(out, { r4(k.Time), r4(k.Value), r4(k.Envelope) })
		end
		return out
	elseif t == "Instance" then
		local id = refIds[v]
		return if id then { "I", id } else nil -- a target outside the export can't be saved
	elseif t == "PhysicalProperties" then
		return { "PP", v.Density, v.Friction, v.Elasticity, v.FrictionWeight, v.ElasticityWeight }
	elseif t == "ColorSequence" then
		local out = { "CS" }
		for _, k in v.Keypoints do
			table.insert(out, { r4(k.Time), k.Value.R, k.Value.G, k.Value.B })
		end
		return out
	end
	return nil -- a type this script can't save
end

local function decode(e: any): any
	if type(e) ~= "table" then
		return e
	end
	local k = e[1]
	if k == "C" then
		return Color3.new(e[2], e[3], e[4])
	elseif k == "V" then
		return Vector3.new(e[2], e[3], e[4])
	elseif k == "V2" then
		return Vector2.new(e[2], e[3])
	elseif k == "CF" then
		return CFrame.new(table.unpack(e, 2, 13))
	elseif k == "U2" then
		return UDim2.new(e[2], e[3], e[4], e[5])
	elseif k == "U" then
		return UDim.new(e[2], e[3])
	elseif k == "E" then
		return (Enum :: any)[e[2]][e[3]]
	elseif k == "NR" then
		return NumberRange.new(e[2], e[3])
	elseif k == "NS" then
		local keys = {}
		for i = 2, #e do
			table.insert(keys, NumberSequenceKeypoint.new(e[i][1], e[i][2], e[i][3]))
		end
		return NumberSequence.new(keys)
	elseif k == "PP" then
		return PhysicalProperties.new(e[2], e[3], e[4], e[5], e[6])
	elseif k == "CS" then
		local keys = {}
		for i = 2, #e do
			table.insert(keys, ColorSequenceKeypoint.new(e[i][1], Color3.new(e[i][2], e[i][3], e[i][4])))
		end
		return ColorSequence.new(keys)
	end
	return nil -- an "I" (instance reference) is resolved by restore() once every instance exists
end

-- Attributes Roblox reserves for itself; a script can't set them.
local RESERVED_ATTRIBUTE_PREFIX = "RBX_"
local function isReserved(name: string): boolean
	return string.sub(name, 1, #RESERVED_ATTRIBUTE_PREFIX) == RESERVED_ATTRIBUTE_PREFIX
end

-- Defaults, to leave out properties that haven't changed.
-- Whether a property goes into the export. A value equal to a fresh instance's is left out to keep the file small, except Size and CFrame
-- and a MeshPart's CollisionFidelity: a fresh MeshPart reads Box, and the restore builds a mesh with Default, so a Box part with no value
-- in the file came back as Default (50 parts, batch 3 of 2026-11-24). Pure: tests/specs/venuebackup.spec.luau runs it.
local function keepProp(class: string, name: string, matchesDefault: boolean): boolean
	if name == "Size" or name == "CFrame" then
		return true
	end
	if class == "MeshPart" and name == "CollisionFidelity" then
		return true
	end
	return not matchesDefault
end

local defaults: { [string]: Instance? } = {}
local function defaultOf(class: string): Instance?
	if defaults[class] == nil then
		local ok, inst = pcall(Instance.new, class)
		defaults[class] = if ok then inst else false :: any
	end
	return defaults[class] or nil
end

local function same(a: any, b: any): boolean
	return HttpService:JSONEncode({ a }) == HttpService:JSONEncode({ b })
end

-- One record per instance, in the parent-before-child order restore needs.
-- Returns the records, the classes it skipped (with counts) and the number of
-- property values it couldn't encode.
local function serialize(root: Instance)
	local records, skipped, unencoded = {}, {}, 0
	-- Pre-pass: the id each instance will get (same order as the visit below).
	refIds = {}
	local nextId = 0
	local function assign(inst: Instance)
		if not PROPS[inst.ClassName] then
			return
		end
		nextId += 1
		refIds[inst] = nextId
		for _, child in inst:GetChildren() do
			assign(child)
		end
	end
	for _, child in root:GetChildren() do
		assign(child)
	end
	local function visit(inst: Instance, parentId: number)
		local class = inst.ClassName
		local list = PROPS[class]
		if not list then
			skipped[class] = (skipped[class] or 0) + 1
			return
		end
		local default = defaultOf(class)
		local props = {}
		for _, name in list do
			local ok, value = pcall(function()
				return (inst :: any)[name]
			end)
			if ok and value ~= nil then -- nil: an unset reference or physics setting, the default
				local e = encode(value)
				if e == nil then
					unencoded += 1
				else
					local matchesDefault = false
					if default then
						local okd, dv = pcall(function()
							return (default :: any)[name]
						end)
						matchesDefault = okd and same(e, encode(dv))
					end
					if keepProp(class, name, matchesDefault) then
						table.insert(props, { name, e })
					end
				end
			end
		end
		local attrs = {}
		for k, v in inst:GetAttributes() do
			local e = encode(v)
			if e ~= nil then
				table.insert(attrs, { k, e })
			end
		end
		table.sort(attrs, function(a, b)
			return a[1] < b[1]
		end)
		local tags = CollectionService:GetTags(inst)
		table.sort(tags)
		table.insert(records, { id = #records + 1, parent = parentId, class = class, name = inst.Name, props = props, attrs = attrs, tags = tags })
		local id = #records
		for _, child in inst:GetChildren() do
			visit(child, id)
		end
	end
	for _, child in root:GetChildren() do
		visit(child, 0)
	end
	return records, skipped, unencoded
end

local function hash(s: string, h: number): number
	for i = 1, #s do
		h = (h * 31 + string.byte(s, i)) % 2147483629
	end
	return h
end

-- One comparable line per instance under `root` ("<path>|<class>|<props>"), and the
-- serialize() extras.
local function linesOf(root: Instance)
	local records, skipped, unencoded = serialize(root)
	local paths = {}
	for _, r in records do
		paths[r.id] = (if r.parent == 0 then "" else paths[r.parent]) .. "/" .. r.name
	end
	local lines = {}
	for _, r in records do
		-- A reference is compared by the target's path (ids depend on child order); reserved
		-- attributes are left out because restore can't set them.
		local props = {}
		for _, p in r.props do
			local v = p[2]
			if type(v) == "table" and v[1] == "I" then
				v = { "I", paths[v[2]] }
			end
			table.insert(props, { p[1], v })
		end
		local attrs = {}
		for _, a in r.attrs do
			if not isReserved(a[1]) then
				table.insert(attrs, a)
			end
		end
		table.insert(lines, paths[r.id] .. "|" .. r.class .. "|" .. HttpService:JSONEncode({ props, attrs, r.tags }))
	end
	table.sort(lines)
	return lines, records, skipped, unencoded
end

-- Order-independent fingerprint of the saved properties under `root`.
local function fingerprint(root: Instance): string
	local lines, records, skipped, unencoded = linesOf(root)
	local h = 0
	for _, line in lines do
		h = hash(line, h)
	end
	local skippedCount = 0
	for _, n in skipped do
		skippedCount += n
	end
	return ("%d instances hash=%d skipped=%d unencoded=%d"):format(#records, h, skippedCount, unencoded)
end

-- Transport ----------------------------------------------------------------------
local function request(method: string, path: string, body: string?): string
	local res = HttpService:RequestAsync({
		Url = BASE .. path,
		Method = method,
		Headers = { ["Content-Type"] = "text/plain" },
		Body = body,
	})
	if not res.Success then
		error(("%s %s -> %d %s"):format(method, path, res.StatusCode, res.Body), 0)
	end
	return res.Body
end

local function export(): string
	local venue = workspace:FindFirstChild("Venue")
	if not venue then
		return "no Workspace.Venue"
	end
	local records, skipped, unencoded = serialize(venue)
	local data = {
		format = "venue-export-1",
		count = #records,
		exportedAt = os.time(),
		skipped = skipped,
		unencoded = unencoded,
		fingerprint = fingerprint(venue),
		records = records,
	}
	local json = HttpService:JSONEncode(data)
	local run = tostring(os.time())
	local n = math.ceil(#json / CHUNK)
	local reply = ""
	for i = 1, n do
		reply = request("POST", ("/venue?run=%s&i=%d&n=%d"):format(run, i, n), json:sub((i - 1) * CHUNK + 1, i * CHUNK))
	end
	return ("%s; %d instances, %d bytes in %d part(s); %s"):format(reply, #records, #json, n, data.fingerprint)
end

local function propOf(r: any, name: string): any
	for _, p in r.props do
		if p[1] == name then
			return decode(p[2])
		end
	end
	return nil
end

-- Makes the instance for a record. Returns it and how: "plain", "asset" (a MeshPart built
-- with AssetService:CreateMeshPartAsync because MeshId could not be assigned) or "meshFailed"
-- (an empty MeshPart, because neither way worked). nil if the class can't be created at all.
local function createInstance(r: any): (Instance?, string)
	local ok, inst = pcall(Instance.new, r.class)
	if not ok then
		return nil, "plain"
	end
	if r.class ~= "MeshPart" then
		return inst, "plain"
	end
	local meshId = propOf(r, "MeshId")
	if meshId == nil or meshId == "" then
		return inst, "plain"
	end
	pcall(function()
		(inst :: any).MeshId = meshId
	end)
	if (inst :: any).MeshId == meshId then
		return inst, "plain"
	end
	-- MeshId is not assignable here: build the part from the asset instead.
	local options = {
		CollisionFidelity = propOf(r, "CollisionFidelity") or Enum.CollisionFidelity.Default,
		RenderFidelity = propOf(r, "RenderFidelity") or Enum.RenderFidelity.Automatic,
	}
	local made
	for _, source in { meshId, if Content :: any then (Content :: any).fromUri(meshId) else nil } do
		local built, result = pcall(function()
			return AssetService:CreateMeshPartAsync(source, options)
		end)
		if built and result then
			made = result
			break
		end
	end
	if made then
		inst:Destroy()
		return made, "asset"
	end
	return inst, "meshFailed"
end

local function restore(name: string?): string
	local body = request("GET", "/venue/" .. (name or "latest"))
	local data = HttpService:JSONDecode(body)
	if data.format ~= "venue-export-1" then
		return "not a venue export"
	end
	local old = workspace:FindFirstChild("VenueRestored")
	if old then
		old:Destroy()
	end
	local root = Instance.new("Folder")
	root.Name = "VenueRestored"
	local made: { [number]: Instance } = {}
	local failed = 0
	local meshViaAsset, meshFailed = 0, 0
	local reservedSkipped, refsSet = 0, 0
	local pending: { { inst: Instance, name: string, target: number } } = {} -- references, set after every instance exists
	local collision: { { inst: Instance, value: any } } = {} -- CollisionFidelity, set once the part has a parent
	-- Counted from the records, apart from the list above: a list that stays empty must show as a failure, not as "0 of 0".
	local collisionExpected = 0
	for _, r in data.records do
		if r.class == "MeshPart" then
			for _, p in r.props do
				if p[1] == "CollisionFidelity" then
					collisionExpected += 1
				end
			end
		end
	end
	for _, r in data.records do
		local inst, how = createInstance(r)
		if how == "asset" then
			meshViaAsset += 1
		elseif how == "meshFailed" then
			meshFailed += 1
		end
		if not inst then
			failed += 1
		else
			inst.Name = r.name
			for _, p in r.props do
				if type(p[2]) == "table" and p[2][1] == "I" then
					table.insert(pending, { inst = inst, name = p[1], target = p[2][2] })
					continue
				end
				if r.class == "MeshPart" and p[1] == "CollisionFidelity" then
					-- The engine drops this value when it is set before the part has a parent
					-- (50 of 1056 meshes came back as Default). The second pass sets it.
					table.insert(collision, { inst = inst, value = decode(p[2]) })
					continue
				end
				-- A MeshId that is already right (the part was built from it) needs no assignment.
				local skip = r.class == "MeshPart" and p[1] == "MeshId" and inst.MeshId == decode(p[2])
				local pok = skip or pcall(function()
					(inst :: any)[p[1]] = decode(p[2])
				end)
				if not pok then
					failed += 1
				end
			end
			for _, a in r.attrs do
				if isReserved(a[1]) then
					reservedSkipped += 1 -- RBX_AI_GENERATED and friends: "CoreScript permission required"
				else
					local aok = pcall(function()
						inst:SetAttribute(a[1], decode(a[2]))
					end)
					if not aok then
						failed += 1
					end
				end
			end
			for _, tag in r.tags do
				CollectionService:AddTag(inst, tag)
			end
			inst.Parent = if r.parent == 0 then root else made[r.parent]
			made[r.id] = inst
		end
	end
	-- Second pass: references (Weld parts, Model.PrimaryPart), now that every target exists.
	for _, ref in pending do
		local target = made[ref.target]
		local rok = target ~= nil and pcall(function()
			(ref.inst :: any)[ref.name] = target
		end)
		if rok then
			refsSet += 1
		else
			failed += 1
		end
	end
	root.Parent = workspace
	-- Second pass, part two: CollisionFidelity, now that every part has a parent. Read each value
	-- back, because a value that does not stay is the fault this pass exists to fix.
	local collisionSet = 0
	if #collision ~= collisionExpected then
		failed += math.abs(collisionExpected - #collision)
	end
	for _, c in collision do
		local part = c.inst :: any
		pcall(function()
			part.CollisionFidelity = c.value
		end)
		if part.CollisionFidelity == c.value then
			collisionSet += 1
		else
			failed += 1
		end
	end
	return (
		"restored %d instances into Workspace.VenueRestored (%d failed; meshes built from the asset: %d, mesh failures: %d; "
		.. "references set: %d of %d; CollisionFidelity set: %d of %d (records: %d); reserved RBX_ attributes skipped: %d); %s"
	):format(
		#data.records,
		failed,
		meshViaAsset,
		meshFailed,
		refsSet,
		#pending,
		collisionSet,
		#collision,
		collisionExpected,
		reservedSkipped,
		fingerprint(root)
	)
end

local function classes(): string
	local venue = workspace:FindFirstChild("Venue")
	if not venue then
		return "no Workspace.Venue"
	end
	local counts, unsupported = {}, {}
	for _, d in venue:GetDescendants() do
		counts[d.ClassName] = (counts[d.ClassName] or 0) + 1
		if not PROPS[d.ClassName] then
			unsupported[d.ClassName] = (unsupported[d.ClassName] or 0) + 1
		end
	end
	local function list(t)
		local out = {}
		for k, v in t do
			table.insert(out, k .. "=" .. v)
		end
		table.sort(out)
		return table.concat(out, " ")
	end
	return "classes: " .. list(counts) .. "\nunsupported: " .. (if next(unsupported) then list(unsupported) else "none")
end

-- The first few instances whose saved data differs between two roots (for a failed round trip).
local function diff(a: string, b: string): string
	local rootA, rootB = workspace:FindFirstChild(a), workspace:FindFirstChild(b)
	if not rootA or not rootB then
		return "missing root"
	end
	local la, lb = linesOf(rootA), linesOf(rootB)
	local setB = {}
	for _, line in lb do
		setB[line] = true
	end
	local out, shown = {}, 0
	for _, line in la do
		if not setB[line] then
			shown += 1
			if shown <= 5 then
				local path = line:match("^[^|]*")
				local other
				for _, l in lb do
					if l:sub(1, #path + 1) == path .. "|" then
						other = l
						break
					end
				end
				table.insert(out, "A: " .. line:sub(1, 300) .. "\nB: " .. (other or "(missing)"):sub(1, 300))
			end
		end
	end
	return ("%d differ\n%s"):format(shown, table.concat(out, "\n"))
end

local mode, arg = ...
if mode == "export" then
	return export()
elseif mode == "restore" then
	return restore(arg)
elseif mode == "hash" then
	local root = workspace:FindFirstChild(arg or "Venue")
	return if root then fingerprint(root) else "no Workspace." .. (arg or "Venue")
elseif mode == "classes" then
	return classes()
elseif mode == "diff" then
	return diff("Venue", "VenueRestored")
end
return 'usage: ("export" | "restore" [name] | "hash" [root] | "classes")'
