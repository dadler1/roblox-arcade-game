--!nonstrict
-- The world effects of the aura timing clash (R-0043 P7): what the worn cosmetics do in the ring or on the stage on the three fixed
-- beats (entrance, round result, finisher; never during the 3 s sweep), as the presentation table `ClashShowcase` and `ClashFx` say.
-- Everything is built on this client only (anchored parts, lights and emitters in the cutscene's local folder, plus a local plaque
-- style and a pet-trick request on the player's own pet) and cleaned up with the match; no effect changes a result, a camera or the
-- length of a beat, and the same outfit at the same rarity looks the same for every player.
--
-- Comfort: with Calm or Reduced Motion (`tweens` false) the lights and signs still show but nothing moves, grows or pops; bursts
-- are halved. A sustained emitter never exceeds CosmeticFx.maxRate for its rarity, no particle lives past CosmeticFx.MaxLifetime.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local ClashFx = require(Shared.ClashFx)
local Config = require(Shared.Config)
local CosmeticSets = require(Shared.CosmeticSets)
local UI = require(script.Parent.UI)

local ClashStage = {}
ClashStage.__index = ClashStage

-- Every pet trick request gets a number that never repeats on this client, so a second match's first request is never equal to the last
-- value the animator saw in the first (review of P7, Major 3).
local trickSerial = 0

local SPARKLE = "rbxasset://textures/particles/sparkles_main.dds"
local DOT = "rbxasset://textures/particles/smoke_main.dds"

-- Gear ------------------------------------------------------------------------------------------------------------------------------

-- What a character wears, as the showcase table reads it: { Hat = { id, rarity }, Back = ..., Pet = ... }. The accessories carry their
-- catalog id (`ItemId`, set by CosmeticService and NpcRig); the pet is `workspace.Pets.<name>_Pet`.
function ClashStage.gearOf(character: Model?, ownerName: string?): { [string]: any }
	local look = {}
	if not character then
		return look
	end
	for _, slot in { "Hat", "Back" } do
		local acc = character:FindFirstChild("Cosmetic_" .. slot)
		local id = acc and acc:GetAttribute("ItemId")
		local item = type(id) == "string" and Catalog.get(id) or nil
		if item and item.rarity then
			look[slot] = { id = id, rarity = item.rarity }
		end
	end
	local pets = workspace:FindFirstChild("Pets")
	local pet = pets and ownerName and pets:FindFirstChild(ownerName .. "_Pet")
	local id = pet and pet:GetAttribute("ItemId")
	local item = type(id) == "string" and Catalog.get(id) or nil
	if item and item.rarity then
		look.Pet = { id = id, rarity = item.rarity }
	end
	return look
end

-- The avatar standing at a seat's mark: the local player's own, a human opponent's, or a regular's rig clone in the ring.
function ClashStage.characterAt(seat: number, mySeat: number, oppId: number?, mark: Vector3, oppName: string?): (Model?, string?)
	local me = Players.LocalPlayer
	if seat == mySeat then
		return me.Character, me.Name
	end
	local other = oppId and oppId > 0 and Players:GetPlayerByUserId(oppId) or nil
	if other and other.Character then
		return other.Character, other.Name
	end
	-- a regular's rig: the nearest humanoid model at the mark that is not a player's avatar (a spectator or the other seat's player
	-- standing there is never the opponent); the one named for the opponent wins when there are several
	local params = OverlapParams.new()
	params.FilterDescendantsInstances = if me.Character then { me.Character } else {}
	params.FilterType = Enum.RaycastFilterType.Exclude
	local best, bestDistance = nil, math.huge
	for _, part in workspace:GetPartBoundsInRadius(mark, 6, params) do
		local model = part:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") and not Players:GetPlayerFromCharacter(model) then
			local distance = (part.Position - mark).Magnitude
			if oppName ~= nil and model.Name == oppName then
				return model, nil
			end
			if distance < bestDistance then
				best, bestDistance = model, distance
			end
		end
	end
	return best, nil
end

-- Building ----------------------------------------------------------------------------------------------------------------------------

function ClashStage.new(opts: any)
	local self = setmetatable({}, ClashStage)
	self.folder = opts.folder -- a Folder in Workspace, destroyed with the match
	self.marks = opts.marks -- { Vector3, Vector3 }
	self.seat = opts.seat
	self.signs = opts.signs
	self.layout = opts.layout
	self.tweens = opts.tweens ~= false
	self.characterOf = opts.characterOf -- (seat) -> Model?, ownerName?
	self.crowd = opts.crowd -- { react = (reaction) -> () }? (ArenaCrowd)
	self.log = {} :: { { id: string, seat: number, beat: string } }
	self.signed = {} :: { [number]: boolean }
	self.undo = {} :: { () -> () }
	self.dead = false
	self.limiter = ClashFx.newFlashLimiter() -- the 3 Hz limit across every flash of this stage
	self.anchors = {} :: { Instance } -- the PetAnchors a trick was requested on (cleared at destroy)
	return self
end

local function root(character: Model?): BasePart?
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- An invisible anchored part for lights and emitters, at a position, gone after `seconds`.
function ClashStage:_anchor(position: Vector3, seconds: number): BasePart
	local part = Instance.new("Part")
	part.Name = "ClashFx"
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.one * 0.2
	part.CFrame = CFrame.new(position)
	part.Parent = self.folder
	Debris:AddItem(part, seconds + 1)
	return part
end

-- One flash (a burst, a ring, a pop) against the stage's 3 Hz limit: false means skip it.
function ClashStage:_flash(n: number?): boolean
	return ClashFx.takeFlash(self.limiter, os.clock(), n or 1)
end

-- Emitters live on avatars and pets, outside the folder: remember them so skip and leave stop and remove them.
function ClashStage:_track(instance: Instance)
	table.insert(self.undo, function()
		if instance.Parent then
			if instance:IsA("ParticleEmitter") then
				instance.Enabled = false
			end
			instance:Destroy()
		end
	end)
end

local function tween(instance: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	local t = TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Sine, Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end

-- A burst of `count` particles at a part, in `color`, over `life` seconds.
function ClashStage:_burst(parent: Instance, count: number, color: Color3, life: number, speed: number, size: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARKLE
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.8
	e.Lifetime = NumberRange.new(math.min(life, Config.CosmeticFx.MaxLifetime))
	e.Speed = NumberRange.new(speed * 0.6, speed)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(1, 0) })
	e.Rate = 0
	e.Enabled = false
	e.Parent = parent
	e:Emit(if self.tweens then count else math.ceil(count / 2))
	Debris:AddItem(e, life + 0.5)
	self:_track(e)
end

-- A slow emitter (a sparkle on a back item, a pet's trail): `rate` a second for `seconds`, then off.
function ClashStage:_emitter(parent: Instance, rate: number, color: Color3, seconds: number)
	if rate <= 0 then
		return
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture = SPARKLE
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.7
	e.Lifetime = NumberRange.new(1.2, math.min(2, Config.CosmeticFx.MaxLifetime))
	e.Speed = NumberRange.new(0.5, 1.5)
	e.SpreadAngle = Vector2.new(120, 120)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	e.Rate = rate
	e.Parent = parent
	task.delay(seconds, function()
		if e.Parent then
			e.Enabled = false
		end
	end)
	Debris:AddItem(e, seconds + 3)
	self:_track(e)
end

-- The back item's handle, or the hat's.
local function handleOf(character: Model?, slot: string): BasePart?
	local acc = character and character:FindFirstChild("Cosmetic_" .. slot)
	return acc and acc:FindFirstChild("Handle")
end

local function petOf(ownerName: string?): Instance?
	local pets = workspace:FindFirstChild("Pets")
	return pets and ownerName and pets:FindFirstChild(ownerName .. "_Pet")
end

local function petBody(pet: Instance?): BasePart?
	if not pet then
		return nil
	end
	if pet:IsA("BasePart") then
		return pet
	end
	return pet:IsA("Model") and (pet.PrimaryPart or pet:FindFirstChildWhichIsA("BasePart", true)) or nil
end

-- The effects ------------------------------------------------------------------------------------------------------------------------

-- Each builder gets { character, name, seat, rarity, seconds, color, look, piece } and builds one layer.
local BUILD = {}

function BUILD.BackSpotlight(self, c)
	local r = root(c.character)
	if not r then
		return
	end
	local part = self:_anchor(r.Position + Vector3.new(0, 9, 0) - r.CFrame.LookVector * 2, c.seconds)
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 50
	light.Range = 18
	light.Color = c.color
	light.Brightness = 0
	light.Parent = part
	local up = tween(light, math.min(0.25, c.seconds / 3), { Brightness = 3 })
	task.delay(math.max(0, c.seconds - 0.3), function()
		if light.Parent then
			tween(light, 0.3, { Brightness = 0 })
		end
	end)
	return up
end

function BUILD.ThemeSparkle(self, c)
	local handle = handleOf(c.character, "Back")
	if handle then
		self:_emitter(handle, ClashFx.rateFor("ThemeSparkle", c.rarity), c.color, c.seconds)
	end
end

function BUILD.BackFlare(self, c)
	local handle = handleOf(c.character, "Back")
	if not handle or not self.tweens then
		return
	end
	local size = handle.Size
	local out = tween(handle, c.seconds * 0.4, { Size = size * 1.15 })
	local back = nil
	task.delay(c.seconds * 0.5, function()
		if handle.Parent and not self.dead then
			back = tween(handle, c.seconds * 0.4, { Size = size })
		end
	end)
	table.insert(self.undo, function()
		out:Cancel()
		if back then
			back:Cancel()
		end
		if handle.Parent then
			handle.Size = size
		end
	end)
	return out
end

function BUILD.FloorRingBurst(self, c)
	local r = root(c.character)
	if not r then
		return
	end
	local ring = Instance.new("Part")
	ring.Name = "ClashRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored, ring.CanCollide, ring.CanTouch, ring.CanQuery = true, false, false, false
	ring.Material = Enum.Material.Neon
	ring.Color = c.color
	ring.Transparency = 0.2
	ring.Size = Vector3.new(0.2, 3, 3)
	ring.CFrame = CFrame.new(r.Position - Vector3.new(0, 2.95, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = self.folder
	Debris:AddItem(ring, c.seconds + 1)
	if self.tweens then
		tween(ring, math.min(c.seconds, 1.0), { Size = Vector3.new(0.2, 12, 12), Transparency = 1 })
	else
		task.delay(math.min(c.seconds, 1.0), function()
			ring:Destroy()
		end)
	end
end

local function trick(self, c, name)
	-- only the pet's owner's client moves a pet (it owns its physics); everyone else sees it move; the trail and glints are local
	if c.seat ~= self.seat or not name then
		return
	end
	local r = root(c.character)
	local anchor = r and r:FindFirstChild("PetAnchor")
	if anchor then
		trickSerial += 1
		table.insert(self.anchors, anchor)
		anchor:SetAttribute("ClashTrick", ("%s#%d"):format(name, trickSerial))
	end
end

function BUILD.PetHop(self, c)
	trick(self, c, ClashFx.trickFor("PetHop"))
end

function BUILD.PetTrick(self, c)
	local r = root(c.character)
	local anchor = r and r:FindFirstChild("PetAnchor")
	local text = anchor and anchor:GetAttribute("PetTricks")
	local own = nil
	if type(text) == "string" then
		own = {}
		for name in string.gmatch(text, "[^,%s]+") do
			table.insert(own, name)
		end
	end
	trick(self, c, ClashFx.trickFor("PetTrick", own))
end

function BUILD.PetLap(self, c)
	trick(self, c, ClashFx.trickFor("PetLap"))
end

function BUILD.PetTrail(self, c)
	local body = petBody(petOf(c.name))
	if body then
		self:_emitter(body, ClashFx.rateFor("PetTrail", c.rarity), c.color, c.seconds)
	end
end

function BUILD.HatGlint(self, c)
	local handle = handleOf(c.character, "Hat") or root(c.character)
	if handle then
		self:_burst(handle, ClashFx.countFor("HatGlint"), UI.Colors.White, 0.8, 4, 0.7)
	end
end

local function plaqueLayer(id)
	return function(self, c)
		local effect = ClashFx.Effects[id]
		if self.signs and self.signs.setPlaqueStyle then
			self.signs:setPlaqueStyle(c.seat, ClashFx.colorFor(id, c.rarity), effect.thickness, effect.gold)
		end
	end
end
BUILD.PlaqueEdge = plaqueLayer("PlaqueEdge")
BUILD.PlaqueFrame = plaqueLayer("PlaqueFrame")
BUILD.PlaqueGoldFrame = plaqueLayer("PlaqueGoldFrame")

function BUILD.CrownPop(self, c)
	local r = root(c.character)
	if not r then
		return
	end
	local crown = Instance.new("Part")
	crown.Name = "ClashCrown"
	crown.Shape = Enum.PartType.Cylinder
	crown.Anchored, crown.CanCollide, crown.CanTouch, crown.CanQuery = true, false, false, false
	crown.Material = Enum.Material.Neon
	crown.Color = ClashFx.colorFor("CrownPop", c.rarity)
	crown.Size = Vector3.new(0.3, 1.6, 1.6)
	local top = r.Position + Vector3.new(0, 3.6, 0)
	crown.CFrame = CFrame.new(top) * CFrame.Angles(0, 0, math.rad(90))
	crown.Parent = self.folder
	Debris:AddItem(crown, c.seconds + 0.5)
	if self.tweens then
		crown.Size = Vector3.new(0.3, 0.2, 0.2)
		tween(crown, 0.3, { Size = Vector3.new(0.3, 1.6, 1.6) }, Enum.EasingStyle.Back)
		task.delay(math.max(0.3, c.seconds - 0.3), function()
			if crown.Parent then
				tween(crown, 0.3, { Transparency = 1 })
			end
		end)
	end
	self:_burst(crown, ClashFx.countFor("CrownPop"), ClashFx.colorFor("CrownPop", c.rarity), 0.9, 5, 0.6)
end

function BUILD.Emote(_self, c)
	-- the worn emote's own animation on this avatar (the winner's flourish); with none worn the stage poses already play the free default
	local item = c.piece and c.piece.id and Catalog.get(c.piece.id)
	local humanoid = c.character and c.character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not (item and item.animationId and item.animationId ~= "" and animator) then
		return
	end
	local anim = Instance.new("Animation")
	anim.AnimationId = item.animationId
	local ok, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	if ok and track then
		track.Priority = Enum.AnimationPriority.Action4
		track.Looped = false
		track:Play(0.1)
		task.delay(c.seconds, function()
			pcall(function()
				track:Stop(0.2)
			end)
		end)
	end
	anim:Destroy()
end

function BUILD.SparkleBurst(self, c)
	local r = root(c.character)
	if r then
		self:_burst(r, ClashFx.countFor("SparkleBurst"), c.color, 1.0, 8, 0.7)
	end
end

function BUILD.RarityConfetti(self, c)
	local r = root(c.character)
	if not r then
		return
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture = DOT
	e.Color = ColorSequence.new(c.color)
	e.LightEmission = 0.4
	e.Lifetime = NumberRange.new(1.4, 2.0)
	e.Speed = NumberRange.new(8, 14)
	e.Acceleration = Vector3.new(0, -14, 0)
	e.SpreadAngle = Vector2.new(60, 60)
	e.RotSpeed = NumberRange.new(-180, 180)
	e.Size = NumberSequence.new(0.35)
	e.Rate = 0
	e.Enabled = false
	local holder = self:_anchor(r.Position + Vector3.new(0, 2.5, 0), c.seconds + 2)
	e.Parent = holder
	e:Emit(if self.tweens then ClashFx.countFor("RarityConfetti") else 8)
	Debris:AddItem(e, 3)
end

function BUILD.SpotlightSweep(self, c)
	local a, b = self.marks[1], self.marks[2]
	local part = self:_anchor((a + b) / 2 + Vector3.new(0, 14, 0), c.seconds)
	local light = Instance.new("SpotLight")
	light.Face = Enum.NormalId.Bottom
	light.Angle = 45
	light.Range = 30
	light.Color = c.color
	light.Brightness = 2.5
	light.Parent = part
	if self.tweens then
		-- the beam sweeps from one mark to the other over the beat
		local from, to = Vector3.new(a.X, 0, a.Z), Vector3.new(b.X, 0, b.Z)
		local start = os.clock()
		local conn
		conn = game:GetService("RunService").Heartbeat:Connect(function()
			local u = math.clamp((os.clock() - start) / math.max(c.seconds, 0.1), 0, 1)
			if not part.Parent then
				conn:Disconnect()
				return
			end
			local target = from:Lerp(to, u)
			part.CFrame = CFrame.lookAt(part.Position, Vector3.new(target.X, a.Y - 3, target.Z))
			if u >= 1 then
				conn:Disconnect()
			end
		end)
		table.insert(self.undo, function()
			conn:Disconnect()
		end)
	else
		part.CFrame = CFrame.lookAt(part.Position, (a + b) / 2 - Vector3.new(0, 3, 0))
	end
end

-- A trail on the stunt double's root in `self.cannonColor` (ClashFx.cannonTrail; none in Calm or with Reduced Motion).
function ClashStage:_trailOn(double: Instance)
	local spec = ClashFx.cannonTrail(self.cannonColor, self.tweens)
	local rootPart = double:FindFirstChild("HumanoidRootPart")
	if self.dead or not spec or not rootPart or not rootPart:IsA("BasePart") or rootPart:FindFirstChild("ClashCannonTrail") then
		return
	end
	local top = Instance.new("Attachment")
	top.Name = "ClashCannonTrailTop"
	top.Position = Vector3.new(0, spec.lift, 0)
	top.Parent = rootPart
	local bottom = Instance.new("Attachment")
	bottom.Name = "ClashCannonTrailBottom"
	bottom.Position = Vector3.new(0, -spec.lift, 0)
	bottom.Parent = rootPart
	local trail = Instance.new("Trail")
	trail.Name = "ClashCannonTrail"
	trail.Attachment0, trail.Attachment1 = top, bottom
	trail.Color = ColorSequence.new(spec.color)
	trail.Lifetime = spec.lifetime
	trail.MinLength = spec.minLength
	trail.LightEmission = spec.lightEmission
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new(spec.width)
	trail.Parent = rootPart
	self:_track(trail)
	self:_track(top)
	self:_track(bottom)
end

function BUILD.CannonTrailColour(self, c)
	-- the loser's stunt double is a server clone launched from the cannon: it leaves in the winner's confetti colour (local look only)
	self.cannonColor = c.color
	if self.cannonWatch then
		return
	end
	local function onDouble(child: Instance)
		if child.Name == ClashFx.StuntDoubleName and child:IsA("Model") then
			task.spawn(function()
				local rootPart = child:WaitForChild("HumanoidRootPart", 3) -- the clone arrives whole; the wait only covers a streamed-in part
				if not (rootPart and rootPart:IsA("BasePart")) then
					return
				end
				-- another match's double (the server holds every ring's clones in one folder) starts far from our marks
				local near = false
				for _, mark in self.marks or {} do
					if (rootPart.Position - mark).Magnitude <= ClashFx.CannonTrailRange then
						near = true
					end
				end
				if near then
					self:_trailOn(child)
				end
			end)
		end
	end
	local connections = {}
	local function watchFolder(folder: Instance)
		table.insert(connections, folder.ChildAdded:Connect(onDouble))
		for _, child in folder:GetChildren() do
			onDouble(child) -- a double that is already in flight
		end
	end
	local existing = workspace:FindFirstChild(ClashFx.CloneFolderName)
	if existing then
		watchFolder(existing)
	end
	-- the server makes the folder with its first clone
	table.insert(
		connections,
		workspace.ChildAdded:Connect(function(child)
			if child.Name == ClashFx.CloneFolderName then
				watchFolder(child)
			end
		end)
	)
	self.cannonWatch = connections
	table.insert(self.undo, function()
		for _, connection in connections do
			connection:Disconnect()
		end
		self.cannonWatch = nil
	end)
end

-- Playing a showcase action -------------------------------------------------------------------------------------------------------------

-- Builds every layer of `action.entry` for `action.seat` (an action of ClashScript: { beat, seat, slot, entry, piece }). `look` is the
-- seat's worn gear (for the set sign). Layers start together; each fits inside the entry's own seconds.
function ClashStage:play(action: any, look: { [string]: any }?)
	if self.dead or not action or not action.entry then
		return
	end
	local character, name = self.characterOf(action.seat)
	local entry = action.entry
	for _, id in ClashFx.layersOf(entry) do
		local build = BUILD[id]
		local flashes = ClashFx.Effects[id].flashes
		if build and flashes > 0 and not self:_flash(flashes) then
			build = nil -- over the 3 Hz limit right now: the flash is skipped, never the beat
		end
		if build then
			local ok, err = pcall(build, self, {
				character = character,
				name = name,
				seat = action.seat,
				rarity = entry.rarity,
				seconds = math.max(entry.seconds, 0.2),
				color = ClashFx.colorFor(id, entry.rarity),
				look = look,
				piece = action.piece,
			})
			if not ok then
				warn("[ClashStage] effect " .. id .. " failed:", err)
			end
			table.insert(self.log, { id = id, seat = action.seat, beat = entry.beat })
		end
	end
	if entry.beat == "entrance" then
		self:_setSign(action.seat, look)
	end
end

-- A worn complete set: the set's name sign over the avatar and its theme trim (a floor ring) on the mark, the same size for every set.
function ClashStage:_setSign(seat: number, look: { [string]: any }?)
	if self.signed[seat] or not look then
		return
	end
	local set = CosmeticSets.completeFor(look.Hat and look.Hat.id, look.Back and look.Back.id, look.Pet and look.Pet.id)
	if not set then
		return
	end
	self.signed[seat] = true
	if self.signs then
		self.signs:say(seat, set.name .. " set", "good", "line", Config.AuraClash.Showcase.EntranceSeconds)
	end
	local mark = self.marks[seat]
	local trim = Instance.new("Part")
	trim.Name = "ClashSetTrim"
	trim.Shape = Enum.PartType.Cylinder
	trim.Anchored, trim.CanCollide, trim.CanTouch, trim.CanQuery = true, false, false, false
	trim.Material = Enum.Material.Neon
	trim.Color = Config.RarityColors.Rare
	trim.Transparency = 0.35
	trim.Size = Vector3.new(0.15, 7, 7)
	trim.CFrame = CFrame.new(mark - Vector3.new(0, 2.9, 0)) * CFrame.Angles(0, 0, math.rad(90))
	trim.Parent = self.folder
	Debris:AddItem(trim, Config.AuraClash.Showcase.EntranceSeconds + 0.5)
end

-- A Perfect stop by `seat` (either player's): a "Perfect!" sign over them, their pet hops, the crowd or the rim roars.
function ClashStage:perfect(seat: number, look: { [string]: any }?)
	if self.dead then
		return
	end
	if self.signs then
		self.signs:say(seat, "Perfect!", "good", "line", 1.4)
	end
	local character, name = self.characterOf(seat)
	if look and look.Pet then
		trick(self, { seat = seat, character = character }, "Hop")
	end
	local body = petBody(petOf(name))
	if body and look and look.Pet and self:_flash(1) then
		self:_burst(body, 6, Config.RarityColors[look.Pet.rarity] or UI.Colors.White, 0.8, 4, 0.5)
	end
	self:reactCrowd({ variety = 4, cheer = "roar", sign = false, flash = false, rarity = nil, color = Config.RarityColors.Legendary })
end

-- The crowd's reaction to a round win (ClashFx.crowdFor): in a tournament the fans cheer; in a private ring there are no people, so the
-- neon rim pulses (Config.AuraClash.Showcase.RimPulseSeconds); a sign wave and flash pops for the bigger outfits.
function ClashStage:reactCrowd(reaction: any)
	if self.dead then
		return
	end
	if self.layout == "stage" then
		if self.crowd and self.crowd.react then
			self.crowd.react(reaction)
		end
	else
		self:_rimPulse(reaction.color)
	end
	if reaction.flash then
		self:_flashPops()
	end
	self.lastReaction = reaction
end

local function ringModel(position: Vector3): Model?
	for _, room in workspace:GetDescendants() do
		if room:IsA("Model") and room:GetAttribute("AuraRoom") ~= nil then
			if (room:GetPivot().Position - position).Magnitude < 80 then
				return room
			end
		end
	end
	return nil
end

function ClashStage:_rimPulse(color: Color3)
	local room = self.room
	if room == nil then
		room = ringModel(self.marks[1]) or false
		self.room = room
	end
	local neon = room and room:FindFirstChild("RingNeon", true)
	if not neon then
		return
	end
	local seconds = Config.AuraClash.Showcase.RimPulseSeconds
	if self.rimBase == nil then
		-- the room's own neon colour, read once: a second pulse at the same moment (a Perfect and the round win) must not take the first
		-- pulse's colour as its base, and the undo puts this colour back, never a pulse
		self.rimBase = neon.Color
		table.insert(self.undo, function()
			if self.rimTween then
				self.rimTween:Cancel()
			end
			if neon.Parent then
				neon.Color = self.rimBase
			end
		end)
	end
	local base = self.rimBase
	neon.Color = color
	if self.tweens then
		self.rimTween = tween(neon, seconds, { Color = base })
	else
		task.delay(seconds, function()
			if neon.Parent then
				neon.Color = base
			end
		end)
	end
end

-- Two or three quick pops of light over the marks (at most 3 a second): the roar's flash.
function ClashStage:_flashPops()
	if not self.tweens then
		return
	end
	for i, at in ClashFx.PopTimes do
		task.delay(at, function()
			if self.dead or not self:_flash(1) then
				return
			end
			local mark = self.marks[if i % 2 == 1 then 1 else 2]
			local part = self:_anchor(mark + Vector3.new(0, 8, 0), 0.4)
			local light = Instance.new("PointLight")
			light.Range = 22
			light.Brightness = 3
			light.Color = UI.Colors.White
			light.Parent = part
			tween(light, 0.3, { Brightness = 0 })
		end)
	end
end

function ClashStage:destroy()
	self.dead = true
	for _, undo in self.undo do
		pcall(undo)
	end
	self.undo = {}
	for _, anchor in self.anchors do
		if anchor.Parent then
			anchor:SetAttribute("ClashTrick", nil)
		end
	end
	self.anchors = {}
	if self.folder and self.folder.Parent then
		for _, child in self.folder:GetChildren() do
			child:Destroy()
		end
	end
end

return ClashStage
