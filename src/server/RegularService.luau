--!nonstrict
-- The NPC walkers in the world (docs/arcade-plan.md sections 3c and 3d, card arcade-life-crowd): six named regulars that wander
-- the Arcade aisles, stand at cabinets and take an aura battle whenever a player taps them, and 18 extras with no name tag. Who they are is in Shared.Regulars, what each wears in Shared.NpcLooks, where they may stop in Shared.AisleWalkPlan,
-- what they pick and where they walk next is in RegularRules (pure, tested); this builds their rigs, drives them and hands a
-- challenge to MogService.
--
--  * They are server-built models in Workspace.Regulars, not Players, so they never count toward the player cap, and a real
--    avatar is never moved. Rigs never collide with players or each other (the "Regulars" collision group).
--  * Only the nearest few move (AisleWalkPlan.Tuning.MaxWalking) and only the nearest MaxAnimated play tracks, and only while a
--    player is within Config.Regulars.ActiveRange; the rest stand frozen. A walker standing still is anchored.
--  * Every walker can be challenged (a "MogPrompt" on its root); the named regulars carry a name tag and can join a bracket, the
--    extras carry no tag and are in no list and no bracket, and play a plain habit (Regulars.Extras). Their aura lines are the same neutral presets (MogMoves.Callouts); no free text.
--  * A walker at a cabinet steps away when a player sits at it or comes close.

local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local AisleWalkPlan = require(Shared.AisleWalkPlan)
local MogMoves = require(Shared.MogMoves)
local Net = require(Shared.Net)
local NpcLooks = require(Shared.NpcLooks)
local Regulars = require(Shared.Regulars)
local VenueLayout = require(Shared.VenueLayout)
local CosmeticAssets = require(script.Parent.CosmeticAssets)
local MogService = require(script.Parent.MogService)
local AuraRooms = require(script.Parent.AuraRooms)
local RegularRules = require(script.Parent.RegularRules)

local RegularService = {}

local TOO_FAR = "Walk up to them first."
local ROOT_HEIGHT = 3.1 -- HumanoidRootPart height above the floor for an R15 rig standing on it
local BLOCK = Vector3.new(2.6, 4, 2.6) -- the body a leg must clear
local Tuning = AisleWalkPlan.Tuning

local rng = Random.new()
local folder: Folder? = nil
local npcs: { any } = {}
local byId: { [number]: any } = {}
local graph: any = nil
local spots: { any } = {} -- cabinet spots (play trips)
local places: { any } = {} -- watch, wheel and bench places
local keepOut: { any } = {}
local nodeOk: { [number]: boolean } = {} -- a corner a walker may stop at
local info: any = { waiting = false, corners = 0, kept = 0, dropped = 0, legs = 0 }
local generation = 0 -- bumped by devRestart (Studio): the loop of an earlier start stops when it sees a newer number
local collisionReady = false

local function notice(player: Player, text: string)
	Net.event("Notice"):FireClient(player, text)
end

local function groundPoint(x: number, z: number): Vector3
	return Vector3.new(x, ROOT_HEIGHT, z)
end

-- The collision groups: rigs never push a player or each other, and a player never pushes a rig. Everything else collides as
-- before (the game had no collision groups until this card).
local function setupCollision()
	if collisionReady then
		return
	end
	collisionReady = true
	local ok, err = pcall(function()
		local group = Tuning.CollisionGroup
		pcall(function()
			PhysicsService:RegisterCollisionGroup(group)
		end)
		pcall(function()
			PhysicsService:RegisterCollisionGroup("Players")
		end)
		PhysicsService:CollisionGroupSetCollidable(group, group, false)
		PhysicsService:CollisionGroupSetCollidable(group, "Players", false)
		local function tag(character: Model)
			for _, d in character:GetDescendants() do
				if d:IsA("BasePart") then
					d.CollisionGroup = "Players"
				end
			end
			character.DescendantAdded:Connect(function(d)
				if d:IsA("BasePart") then
					d.CollisionGroup = "Players"
				end
			end)
		end
		local function watch(player: Player)
			if player.Character then
				tag(player.Character)
			end
			player.CharacterAdded:Connect(tag)
		end
		for _, player in Players:GetPlayers() do
			watch(player)
		end
		Players.PlayerAdded:Connect(watch)
	end)
	if not ok then
		collisionReady = false -- tried again at the next start
		warn("[RegularService] collision groups failed, so walkers collide with players:", err)
	end
end

-- The world ------------------------------------------------------------------

-- Is the straight leg between two points free of solid things? Players and
-- the regulars themselves don't block it, and neither does anything that
-- isn't collidable.
local function legClear(a: Vector3, b: Vector3): boolean
	local filter = { folder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(filter, p.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local from = Vector3.new(a.X, 3.5, a.Z)
	local direction = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	for _ = 1, 12 do
		params.FilterDescendantsInstances = filter
		local hit = workspace:Blockcast(CFrame.new(from), BLOCK, direction, params)
		if not hit then
			return true
		end
		if hit.Instance.CanCollide then
			return false
		end
		table.insert(filter, hit.Instance)
	end
	return false
end

-- The floor height under a point (0 if the ray finds nothing).
local function floorAt(x: number, z: number): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder }
	local hit = workspace:Raycast(Vector3.new(x, 12, z), Vector3.new(0, -24, 0), params)
	return if hit then hit.Position.Y else 0
end

-- Is a body's width of floor free of solid things at body height (from two to five studs above the local floor, so a raised
-- floor piece such as the Prize Hall's is not an obstacle)?
local function spotFree(position: Vector3): boolean
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder }
	local floorY = floorAt(position.X, position.Z)
	for _, part in workspace:GetPartBoundsInBox(CFrame.new(position.X, floorY + 3.5, position.Z), Vector3.new(2.6, 3, 2.6), params) do
		if part.CanCollide and part.Name ~= "Floor" then
			return false
		end
	end
	return true
end

local function buildGraph(arcade: Instance)
	-- The active layout's aisle corners, with any leg longer than LinkDistance cut into nodes
	-- (the same list as Config.Regulars.Aisles; "current" is the hand-placed one).
	local layout = VenueLayout.get(Config.Venue.Layout)
	local all, legs = VenueLayout.aisleNodes(layout, Config.Regulars.LinkDistance)
	local function makeGraph(nodes)
		return RegularRules.buildGraph(nodes, Config.Regulars.LinkDistance, function(i, j)
			return legClear(groundPoint(nodes[i][1], nodes[i][2]), groundPoint(nodes[j][1], nodes[j][2]))
		end)
	end
	-- Keep the biggest group of corners that can reach each other, so a corner a
	-- later build boxed in is dropped rather than walked to.
	local first = makeGraph(all)
	local keep, dropped = RegularRules.pruneToLargest(first)
	if dropped > 0 then
		warn(("[RegularService] %d of %d aisle corners are cut off and were dropped"):format(dropped, #all))
		local kept = {}
		for _, i in keep do
			table.insert(kept, all[i])
		end
		first = makeGraph(kept)
	end
	graph = first
	info.corners, info.kept, info.dropped, info.legs = #all, #keep, dropped, if legs then #legs else 0

	keepOut = AisleWalkPlan.keepOut(layout)
	table.clear(nodeOk)
	for i, node in graph.nodes do
		nodeOk[i] = AisleWalkPlan.inKeepOut(keepOut, node[1], node[2]) == nil
	end

	-- A node with a clear leg to a point, within a walkable distance of it.
	local function nodeFor(position: Vector3): number?
		return RegularRules.nearestNode(graph, { position.X, position.Z }, function(i)
			return legClear(groundPoint(graph.nodes[i][1], graph.nodes[i][2]), position)
		end, Config.Regulars.LinkDistance + 8)
	end

	-- Cabinet spots: beside a cabinet's front edge, facing its screen. The stations may sit in
	-- sub-folders of the Arcade (the redesign groups them by zone), so search all its descendants.
	-- No spot is inside a keep-out shape or within SeatClearance of any seat.
	local seats = {}
	for _, model in arcade:GetDescendants() do
		if model:IsA("Model") and model:GetAttribute("GameType") then
			for _, name in { "Seat1", "Seat2" } do
				local seat = model:FindFirstChild(name)
				if seat then
					table.insert(seats, { station = model.Name, position = seat.Position })
				end
			end
		end
	end
	for _, model in arcade:GetDescendants() do
		local gameType = model:IsA("Model") and model:GetAttribute("GameType")
		local body = gameType and model:FindFirstChild("Body")
		local screen = gameType and model:FindFirstChild("Screen")
		if body and screen and table.find(Config.Regulars.PlayGames, gameType) then
			local position = (body.CFrame * CFrame.new(body.Size.X / 2 + Config.Regulars.SpotSideOffset, -4.5, Config.Regulars.SpotFrontOffset)).Position
			position = groundPoint(position.X, position.Z)
			local clearOfSeats = true
			for _, seat in seats do
				local flat = Vector3.new(seat.position.X - position.X, 0, seat.position.Z - position.Z).Magnitude
				if seat.station ~= model.Name and flat < Tuning.SeatClearance then
					clearOfSeats = false
					break
				end
			end
			if clearOfSeats and not AisleWalkPlan.inKeepOut(keepOut, position.X, position.Z) and spotFree(position) then
				local node = nodeFor(position)
				if node then
					table.insert(spots, {
						id = model.Name,
						gameType = gameType,
						node = node,
						position = position,
						face = screen.Position,
						zone = AisleWalkPlan.zoneOf(layout, position.X, position.Z),
						model = model,
					})
				end
			end
		end
	end

	-- Watch spots, wheel spots and bench seats from the plan. A bench place needs a real bench model beside it: the walker
	-- stands in front of the bench (the walk target), then sits on its cushion.
	local benches = {}
	for _, d in arcade:GetDescendants() do
		if d:IsA("Model") and d.Name:match("^Bench_%d+$") then
			table.insert(benches, d)
		end
	end
	local claimed = {}
	local benchPairs: { [string]: any } = {}
	for _, p in AisleWalkPlan.places(layout) do
		if p.kind == "hangout" then
			-- Plan sit points come in pairs round a bench centre; group them by that centre.
			local key = p.id:match("^Bench_(%-?%d+_%-?%d+)_%d$")
			benchPairs[key] = benchPairs[key] or { x = 0, z = 0, n = 0, face = p.face, zone = p.zone }
			local b = benchPairs[key]
			b.x += p.x
			b.z += p.z
			b.n += 1
		elseif not AisleWalkPlan.inKeepOut(keepOut, p.x, p.z) then
			local position = groundPoint(p.x, p.z)
			if spotFree(position) then
				local node = nodeFor(position)
				if node then
					table.insert(places, {
						id = p.id,
						kind = p.kind,
						node = node,
						position = position,
						face = Vector3.new(p.face[1], 3.1, p.face[2]),
						zone = p.zone,
						pose = "stand",
					})
				end
			end
		end
	end
	for key, b in benchPairs do
		local cx, cz = b.x / b.n, b.z / b.n
		local best, bestD = nil, 12
		for _, model in benches do
			local c = model:GetBoundingBox().Position
			local d = Vector3.new(c.X - cx, 0, c.Z - cz).Magnitude
			if d < bestD and not claimed[model] then
				best, bestD = model, d
			end
		end
		if best then
			claimed[best] = true
			local cf, size = best:GetBoundingBox()
			-- The bench's width is its longer horizontal side; it faces across that, towards the plan's target.
			local alongLocal, faceLocal = cf.RightVector, cf.LookVector
			local width, depth = size.X, size.Z
			if size.Z > size.X then
				alongLocal, faceLocal, width, depth = cf.LookVector, cf.RightVector, size.Z, size.X
			end
			local along = Vector3.new(alongLocal.X, 0, alongLocal.Z).Unit
			local faceDir = Vector3.new(faceLocal.X, 0, faceLocal.Z).Unit
			local toTarget = Vector3.new(b.face[1] - cx, 0, b.face[2] - cz)
			if toTarget:Dot(faceDir) < 0 then
				faceDir = -faceDir
			end
			local centre = Vector3.new(cf.Position.X, 0, cf.Position.Z)
			local floorY = floorAt(centre.X, centre.Z)
			local front = centre + faceDir * (depth / 2 + 2.2)
			local node = nodeFor(groundPoint(front.X, front.Z))
			if node and not AisleWalkPlan.inKeepOut(keepOut, front.X, front.Z) then
				for k, side in { -1, 1 } do
					local seat = centre + along * side * (width * 0.22) - faceDir * 0.2
					table.insert(places, {
						id = ("Bench_%s_%d"):format(best.Name, k),
						kind = "hangout",
						node = node,
						position = Vector3.new(front.X, floorY + ROOT_HEIGHT, front.Z) + along * side * (width * 0.22),
						seat = Vector3.new(seat.X, floorY + Tuning.SeatTop + Tuning.SitRootAbove, seat.Z),
						face = Vector3.new(centre.X + faceDir.X * 10, floorY + ROOT_HEIGHT, centre.Z + faceDir.Z * 10),
						zone = b.zone,
						pose = "sit",
					})
				end
			end
		end
		local _ = key
	end
end

-- A walker's rig ------------------------------------------------------------

local function nameTag(head: BasePart, name: string)
	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromScale(Config.Regulars.NameTagStuds.X, Config.Regulars.NameTagStuds.Y) -- in studs, so it shrinks with distance
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.MaxDistance = Config.Regulars.NameTagDistance
	gui.AlwaysOnTop = false
	local function label(text: string, y: number, h: number, color: Color3)
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromScale(0, y)
		l.Size = UDim2.fromScale(1, h)
		l.Text = text
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.TextColor3 = color
		l.TextStrokeTransparency = 0.4
		l.Parent = gui
	end
	label(name, 0, 0.6, Color3.fromRGB(255, 244, 225))
	label("Regular", 0.62, 0.38, Color3.fromRGB(150, 150, 175))
	gui.Parent = head
end

local function addAccessory(humanoid: Humanoid, itemId: string?, slot: string)
	local item = itemId and Catalog.get(itemId)
	local accessory = item and CosmeticAssets.clone(item)
	if accessory then
		accessory.Name = "Cosmetic_" .. slot
		humanoid:AddAccessory(accessory)
	end
end

local function loadTrack(animator: Animator, id: string, priority: Enum.AnimationPriority, looped: boolean): AnimationTrack?
	local ok, track = pcall(function()
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local t = animator:LoadAnimation(animation)
		animation:Destroy()
		return t
	end)
	if not ok or not track then
		return nil
	end
	track.Priority = priority
	track.Looped = looped
	return track
end

-- Humanoid states a walker never needs: fewer states, less server work per rig.
local UNUSED_STATES = {
	Enum.HumanoidStateType.Climbing,
	Enum.HumanoidStateType.FallingDown,
	Enum.HumanoidStateType.Ragdoll,
	Enum.HumanoidStateType.GettingUp,
	Enum.HumanoidStateType.Swimming,
	Enum.HumanoidStateType.Flying,
	Enum.HumanoidStateType.PlatformStanding,
	Enum.HumanoidStateType.Seated,
}

local function buildNpc(def: any, look: any, at: Vector3, isExtra: boolean): any?
	local desc = Instance.new("HumanoidDescription")
	local colors = NpcLooks.partColors(look)
	desc.HeadColor = look.skin
	desc.TorsoColor = colors.UpperTorso
	desc.LeftArmColor = colors.LeftUpperArm
	desc.RightArmColor = colors.RightUpperArm
	desc.LeftLegColor = colors.LeftUpperLeg
	desc.RightLegColor = colors.RightUpperLeg
	desc.Face = Config.Regulars.Face
	desc.HeightScale = look.height
	desc.WidthScale = look.width
	desc.DepthScale = look.width
	desc.HeadScale = look.head
	desc.BodyTypeScale = 0
	desc.ProportionScale = 0
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	desc:Destroy()
	if not ok or not model then
		warn("[RegularService] could not build", def.key, model)
		return nil
	end
	model.Name = if isExtra then "Walker_" .. def.key else "Regular_" .. def.key
	model:SetAttribute(if isExtra then "Extra" else "Regular", true)
	if not isExtra then
		model:SetAttribute("RegularId", def.id)
	end
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- never send half a body
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	local head = model:FindFirstChild("Head")
	if not humanoid or not root or not head then
		model:Destroy()
		return nil
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.WalkSpeed = look.walkSpeed
	humanoid.BreakJointsOnDeath = false
	for _, state in UNUSED_STATES do
		pcall(function()
			humanoid:SetStateEnabled(state, false)
		end)
	end
	-- Sleeves, shorts and shoes: colour the individual body parts of the look.
	for partName, color in colors do
		local part = model:FindFirstChild(partName)
		if part and part:IsA("BasePart") then
			part.Color = color
		end
	end
	if not head:FindFirstChildWhichIsA("Decal") then
		-- The description's face doesn't show on the default dynamic head, so paint the stock smile on.
		local face = Instance.new("Decal")
		face.Name = "face"
		face.Face = Enum.NormalId.Front
		face.Texture = "rbxassetid://" .. Config.Regulars.Face
		face.Parent = head
	end
	addAccessory(humanoid, look.hat, "Hat")
	addAccessory(humanoid, look.back, "Back")
	if not isExtra then
		nameTag(head, def.name)
	end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CollisionGroup = Tuning.CollisionGroup
		end
	end
	model:PivotTo(CFrame.new(at))
	model.Parent = folder
	pcall(function()
		root:SetNetworkOwner(nil) -- the server drives them
	end)

	local npc = {
		def = def,
		look = look,
		isExtra = isExtra,
		model = model,
		humanoid = humanoid,
		root = root,
		rootHeight = ROOT_HEIGHT * look.height,
		walkSpeed = look.walkSpeed,
		idle = loadTrack(animator, Config.Regulars.IdleAnimation, Enum.AnimationPriority.Idle, true),
		walk = loadTrack(animator, Config.Regulars.WalkAnimation, Enum.AnimationPriority.Movement, true),
		sit = nil,
		animator = animator,
		wanderer = nil,
		frozen = false,
		target = nil,
		kind = "idle",
		wasBusy = false,
		holdUntil = 0,
		idleSince = 0,
		signatureShown = false,
		nextCheer = 0,
	}

	-- Every walker accepts a challenge, the extras too (Daniel could not challenge the walkers he sees).
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "MogPrompt"
	prompt.ActionText = "Aura battle"
	prompt.ObjectText = def.name
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = Config.Regulars.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.Parent = root
	npc.prompt = prompt
	prompt.Triggered:Connect(function(player)
		RegularService.challenge(player, def.id)
	end)
	return npc
end

-- Behaviour ---------------------------------------------------------------------

local function playOnce(npc: any, animationId: string, seconds: number)
	local track = loadTrack(npc.animator, animationId, Enum.AnimationPriority.Action, false)
	if track then
		track:Play(0.15)
		task.delay(seconds, function()
			pcall(function()
				track:Stop(0.2)
				track:Destroy()
			end)
		end)
	end
end

-- A walker standing still is anchored (no physics, nothing to replicate but its tracks); one that walks is not.
local function anchor(npc: any, on: boolean)
	if npc.root.Anchored == on then
		return
	end
	npc.root.Anchored = on
	if not on then
		pcall(function()
			npc.root:SetNetworkOwner(nil) -- anchoring can hand the part to a nearby player
		end)
	end
end

-- Frozen: far from every player. Anchored, no tracks.
local function setFrozen(npc: any, frozen: boolean)
	if npc.frozen == frozen then
		return
	end
	npc.frozen = frozen
	if frozen then
		npc.target = nil
		anchor(npc, true)
		if npc.walk then
			npc.walk:Stop(0)
		end
		if npc.idle then
			npc.idle:Stop(0)
		end
		if npc.sit then
			npc.sit:Stop(0)
		end
	else
		if npc.kind == "sit" and npc.sit then
			npc.sit:Play(0.2)
		elseif npc.idle then
			npc.idle:Play(0.2)
		end
	end
end

local function faceTowards(npc: any, point: Vector3)
	local p = npc.root.Position
	local flat = Vector3.new(point.X, p.Y, point.Z)
	if (flat - p).Magnitude > 0.1 then
		npc.root.CFrame = CFrame.lookAt(p, flat)
	end
end

local function standStill(npc: any)
	npc.target = nil
	npc.humanoid:Move(Vector3.zero)
	npc.humanoid:MoveTo(npc.root.Position)
	anchor(npc, true)
	if npc.walk and npc.walk.IsPlaying then
		npc.walk:Stop(0.2)
	end
	if npc.idle and not npc.idle.IsPlaying then
		npc.idle:Play(0.2)
	end
end

local function walkTo(npc: any, point: Vector3)
	anchor(npc, false)
	npc.target = point
	npc.humanoid:MoveTo(point)
	if npc.idle and npc.idle.IsPlaying then
		npc.idle:Stop(0.2)
	end
	if npc.walk and not npc.walk.IsPlaying then
		npc.walk:Play(0.2)
		npc.walk:AdjustSpeed(npc.walkSpeed / 12)
	end
end

local function nodePoint(index: number): Vector3
	local node = graph.nodes[index]
	return groundPoint(node[1], node[2])
end

local function nearestNodeIndex(position: Vector3): number
	local best, bestD = 1, math.huge
	for i, node in graph.nodes do
		local d = (Vector3.new(node[1], 0, node[2]) - Vector3.new(position.X, 0, position.Z)).Magnitude
		if d < bestD then
			best, bestD = i, d
		end
	end
	return best
end

-- Stands a walker up from a bench, in front of it.
local function standUp(npc: any, spot: any?)
	if npc.sit then
		npc.sit:Stop(0.2)
	end
	if spot then
		npc.model:PivotTo(CFrame.new(spot.position.X, floorAt(spot.position.X, spot.position.Z) + npc.rootHeight, spot.position.Z))
	end
	npc.humanoid.Sit = false
end

local function sitDown(npc: any, spot: any)
	standStill(npc)
	if not npc.sit then
		npc.sit = loadTrack(npc.animator, Tuning.SitAnimation, Enum.AnimationPriority.Action, true)
	end
	local seat = spot.seat
	npc.model:PivotTo(CFrame.lookAt(seat, Vector3.new(spot.face.X, seat.Y, spot.face.Z)))
	if npc.idle and npc.idle.IsPlaying then
		npc.idle:Stop(0.2)
	end
	if npc.sit then
		npc.sit:Play(0.2)
	end
end

local function apply(npc: any, action: any, now: number)
	local kind = action.kind
	if npc.kind == "sit" and kind ~= "sit" then
		standUp(npc, npc.spotSat)
		npc.spotSat = nil
	end
	if kind == "idle" then
		if npc.kind ~= "idle" then
			standStill(npc)
			npc.idleSince = now
			npc.signatureShown = false
		elseif not npc.signatureShown and now - npc.idleSince > 1.5 then
			-- Show off the signature emote now and then (cut to the same length as in a mog).
			npc.signatureShown = true
			if npc.def.signature and rng:NextNumber() < Config.Regulars.SignatureChance then
				local item = Catalog.get(npc.def.signature)
				playOnce(npc, MogMoves.signatureAnimation(item), Config.Mog.MoveSeconds)
			end
		end
	elseif kind == "move" then
		walkTo(npc, nodePoint(action.node))
	elseif kind == "spot" then
		walkTo(npc, action.spot.position)
	elseif kind == "play" then
		if npc.kind ~= "play" then
			standStill(npc)
			faceTowards(npc, action.spot.face)
			npc.nextCheer = now + 2 + rng:NextNumber() * 3
		elseif now >= npc.nextCheer then
			npc.nextCheer = now + Config.Regulars.CheerGapMin + rng:NextNumber() * (Config.Regulars.CheerGapMax - Config.Regulars.CheerGapMin)
			if rng:NextNumber() < Config.Regulars.CheerChance then
				playOnce(npc, MogMoves.VictoryAnimation, Config.Mog.MoveSeconds)
			end
		end
	elseif kind == "watch" then
		if npc.kind ~= "watch" then
			standStill(npc)
		end
		faceTowards(npc, action.spot.face)
	elseif kind == "sit" then
		if npc.kind ~= "sit" then
			sitDown(npc, action.spot)
			npc.spotSat = action.spot
		end
	elseif kind == "chat" then
		if npc.kind ~= "chat" then
			standStill(npc)
		end
		local partner = byId[action.with]
		if partner then
			faceTowards(npc, partner.root.Position)
		end
	elseif kind == "snap" then
		local point = if action.spot then action.spot.position else nodePoint(action.node)
		npc.model:PivotTo(CFrame.new(point.X, floorAt(point.X, point.Z) + npc.rootHeight, point.Z))
		standStill(npc)
		if action.spot then
			faceTowards(npc, action.spot.face)
		end
	end
	npc.kind = if kind == "snap" then (if action.spot then "play" else "move") else kind
end

local function nearestPlayerDistance(position: Vector3): number?
	local best: number? = nil
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local d = (root.Position - position).Magnitude
			if best == nil or d < best then
				best = d
			end
		end
	end
	return best
end

-- Which stations have a player in a seat right now.
local function seatedStations(): { [string]: boolean }
	local out = {}
	for _, spot in spots do
		local model = spot.model
		local seat1 = model and model:FindFirstChild("Seat1")
		local seat2 = model and model:FindFirstChild("Seat2")
		if (seat1 and seat1:IsA("Seat") and seat1.Occupant ~= nil) or (seat2 and seat2:IsA("Seat") and seat2.Occupant ~= nil) then
			out[spot.id] = true
		end
	end
	return out
end

local function tick(now: number)
	local list = {}
	local live = false
	for _, npc in npcs do
		local busy = MogService.isBusy(npc.def.id) or npc.held == true
		if npc.held then
			live = true -- a bracket is on: watch trips go up
		end
		local w = npc.wanderer
		table.insert(list, {
			id = npc.def.id,
			distance = nearestPlayerDistance(npc.root.Position),
			busy = busy,
			walks = w.mode == "walk" or (w.mode == "idle" and now >= w.untilAt),
		})
	end
	local tiers = RegularRules.animated(list)

	local wanderers = {}
	for _, npc in npcs do
		table.insert(wanderers, npc.wanderer)
	end
	local taken, zoneUse, kindUse = RegularRules.usage(wanderers)
	local seated = seatedStations()
	for id in seated do
		taken[id] = true
	end
	local players = {}
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			table.insert(players, { x = root.Position.X, z = root.Position.Z })
		end
	end

	for i, npc in npcs do
		local busy = list[i].busy
		local held = now < npc.holdUntil -- the cannon launch is still playing
		local tier = tiers[npc.def.id]
		if npc.prompt then
			npc.prompt.Enabled = not busy and not held
		end
		if not tier then
			setFrozen(npc, true)
			RegularRules.hold(npc.wanderer, now)
		else
			setFrozen(npc, false)
			if busy then
				-- In a mog: stand and face the player who challenged.
				if not npc.wasBusy then
					standStill(npc)
				end
				-- The challenger is away in a private aura ring: face their stand-in, where they stood.
				local standIn = if npc.opponent then AuraRooms.standInPosition(npc.opponent.UserId) else nil
				if standIn then
					faceTowards(npc, standIn)
				elseif npc.opponent and npc.opponent.Character and npc.opponent.Character:FindFirstChild("HumanoidRootPart") then
					faceTowards(npc, npc.opponent.Character.HumanoidRootPart.Position)
				end
			elseif held or (npc.wasBusy and not busy) then
				if npc.wasBusy then
					npc.prompt.Enabled = false
					npc.holdUntil = now + Config.Regulars.AfterMogSeconds
					npc.opponent = nil
					standStill(npc)
				end
				RegularRules.hold(npc.wanderer, now)
			else
				if npc.holdUntil > 0 then
					npc.holdUntil = 0
					-- Back to wandering from the nearest corner.
					npc.wanderer = RegularRules.newWanderer(nearestNodeIndex(npc.root.Position), now)
					npc.wanderer.untilAt = now + 2
					npc.kind = "play" -- so the first idle stands still afresh
				end
				local w = npc.wanderer
				if tier == "linger" and list[i].walks then
					-- No walking slot free: stand where it is and wait for one.
					if npc.kind ~= "idle" then
						standStill(npc)
						npc.kind = "idle"
					end
					RegularRules.hold(w, now)
				else
					local arrived = false
					if npc.target then
						local flat = Vector3.new(npc.root.Position.X - npc.target.X, 0, npc.root.Position.Z - npc.target.Z).Magnitude
						arrived = flat <= Config.Regulars.ArriveDistance
					end
					local yield = w.spot ~= nil and (w.mode == "play" or w.mode == "walk") and RegularRules.shouldYield(w.spot, players, seated)
					local action = RegularRules.update(w, now, {
						graph = graph,
						spots = spots,
						places = places,
						taken = taken,
						zoneUse = zoneUse,
						kindUse = kindUse,
						live = live,
						stopOk = function(n)
							return nodeOk[n] == true
						end,
						yield = yield,
						arrived = arrived,
					}, rng)
					if action.spot then
						taken[action.spot.id] = true
					end
					apply(npc, action, now)
				end
			end
		end
		npc.wasBusy = busy
	end

	-- Two walkers who stand close together at a corner sometimes stop and wave.
	local meet = {}
	for _, npc in npcs do
		if tiers[npc.def.id] and not npc.held and not MogService.isBusy(npc.def.id) then
			local w = npc.wanderer
			if w.mode == "idle" or w.mode == "chat" then
				table.insert(meet, { id = npc.def.id, x = npc.root.Position.X, z = npc.root.Position.Z, w = w, ok = nodeOk[w.node] == true })
			end
		end
	end
	for _, pair in RegularRules.chatPairs(meet, now, rng) do
		local a, b = byId[pair[1].id], byId[pair[2].id]
		RegularRules.startChat(a.wanderer, b.def.id, now, rng)
		RegularRules.startChat(b.wanderer, a.def.id, now, rng)
		-- Face each other, ChatGap studs apart, and the one with the higher id waves once.
		local mid = (a.root.Position + b.root.Position) / 2
		local axis = a.root.Position - b.root.Position
		axis = Vector3.new(axis.X, 0, axis.Z)
		axis = if axis.Magnitude > 0.1 then axis.Unit else Vector3.xAxis
		standStill(a)
		standStill(b)
		a.model:PivotTo(CFrame.lookAt(mid + axis * (Tuning.ChatGap / 2), mid))
		b.model:PivotTo(CFrame.lookAt(mid - axis * (Tuning.ChatGap / 2), mid))
		a.kind, b.kind = "chat", "chat"
		local waver = if a.def.id > b.def.id then a else b
		playOnce(waver, MogMoves.signatureAnimation(Catalog.get("BigWave")), 1.6)
	end
end

-- Challenges -----------------------------------------------------------------------

-- A tap on a regular, or the rematch button (which challenges its id). The
-- regular always accepts; the player has to be close. The extras accept too, with a plain habit (Regulars.Extras).
function RegularService.challenge(player: Player, id: number)
	local npc = byId[id]
	if not npc then
		return
	end
	if npc.held then
		notice(player, "They're busy right now.") -- in the tournament bracket
		return
	end
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health <= 0 then
		return
	end
	if (root.Position - npc.root.Position).Magnitude > Config.Regulars.ChallengeRange then
		notice(player, TOO_FAR)
		return
	end
	local ok, why = MogService.startRegular(player, npc.def, npc.model)
	if ok then
		npc.opponent = player
		standStill(npc)
		faceTowards(npc, root.Position)
	elseif why then
		notice(player, why)
	end
end

-- Tournaments (TournamentService) ----------------------------------------------------

-- The regulars free to take a bracket seat: built, not in a mog and not held already. Only the named six.
function RegularService.available(): { any }
	local out = {}
	for _, npc in npcs do
		if not npc.isExtra and not npc.held and not MogService.isBusy(npc.def.id) then
			table.insert(out, { id = npc.def.id, name = npc.def.name, regular = npc.def })
		end
	end
	return out
end

-- A regular's rig (for the stage), or nil.
function RegularService.model(id: number): Model?
	local npc = byId[id]
	return npc and npc.model
end

-- Holds a regular for the bracket: it stops wandering and can't be challenged.
-- Releasing it sends it to `releaseAt` (a world point) so it doesn't walk off a stage.
function RegularService.hold(id: number, on: boolean, releaseAt: Vector3?)
	local npc = byId[id]
	if not npc then
		return
	end
	npc.held = on
	if on then
		setFrozen(npc, false)
		standStill(npc)
	elseif releaseAt then
		npc.model:PivotTo(CFrame.new(releaseAt))
		standStill(npc)
	end
end

-- Puts a held regular at a spot on the stage, facing a point.
function RegularService.place(id: number, at: Vector3, facing: Vector3?)
	local npc = byId[id]
	if not npc then
		return
	end
	npc.model:PivotTo(if facing then CFrame.lookAt(at, Vector3.new(facing.X, at.Y, facing.Z)) else CFrame.new(at))
	standStill(npc)
end

-- Studio only (DevCommands): brings a regular to the player and starts the mog.
function RegularService.devStart(player: Player, which: any): string
	local def = Regulars.byName(which or 1)
	local npc = def and byId[def.id]
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not npc or not root then
		return "no such regular or no character"
	end
	setFrozen(npc, false)
	npc.model:PivotTo(CFrame.lookAt(root.Position + root.CFrame.LookVector * 6, root.Position))
	RegularService.challenge(player, def.id)
	return if MogService.isBusy(def.id) then "started " .. def.name else "not started"
end

-- One line per walker, for DevCommands ("state").
function RegularService.describe(): string
	local out = {}
	for _, npc in npcs do
		local p = npc.root.Position
		table.insert(out, ("%s(%.0f,%.0f %s%s)"):format(npc.def.key, p.X, p.Z, npc.kind, if npc.frozen then " frozen" else ""))
	end
	return table.concat(out, " ")
end

function RegularService.count(): number
	return #npcs
end

-- Which collision pairs are on (the rehearsal's regulars_collide row): rigs never push a player or each other, players still
-- collide with players and with the world.
local function collisionFacts(): any
	local group = Tuning.CollisionGroup
	local ok, facts = pcall(function()
		return {
			rigsPlayers = PhysicsService:CollisionGroupsAreCollidable(group, "Players"),
			rigsRigs = PhysicsService:CollisionGroupsAreCollidable(group, group),
			rigsWorld = PhysicsService:CollisionGroupsAreCollidable(group, "Default"),
			playersPlayers = PhysicsService:CollisionGroupsAreCollidable("Players", "Players"),
			playersWorld = PhysicsService:CollisionGroupsAreCollidable("Players", "Default"),
		}
	end)
	return if ok then facts else { error = tostring(facts) }
end

-- How the crowd stands (DevCommands "audit" and the rehearsal): the aisle graph, the places, the rigs and what moves.
function RegularService.stats(): any
	local perGame = {}
	for _, gameType in Config.Regulars.PlayGames do
		perGame[gameType] = 0
	end
	for _, spot in spots do
		perGame[spot.gameType] = (perGame[spot.gameType] or 0) + 1
	end
	local perKind = { watch = 0, wheel = 0, hangout = 0 }
	for _, place in places do
		perKind[place.kind] = (perKind[place.kind] or 0) + 1
	end
	local named, extras, walking, animated, parts = 0, 0, 0, 0, 0
	local prompts, tags, atomic, looksOk, stillInKeepOut = 0, 0, 0, 0, {}
	local facingCount, facingWorst, offFloor = 0, 0, 0
	local spotsInUse = {} -- the places walkers are heading to or stopped at
	for _, npc in npcs do
		if npc.wanderer and npc.wanderer.spot then
			table.insert(spotsInUse, npc.wanderer.spot.id)
		end
		-- A walker stopped at a place faces its focus point (a screen, the arena, the wheel, a bench's front), within 3 degrees.
		local spot = npc.wanderer and npc.wanderer.spot
		if spot and spot.face and not npc.frozen and (npc.kind == "play" or npc.kind == "watch" or npc.kind == "sit") then
			local look = npc.root.CFrame.LookVector
			local toFocus = Vector3.new(spot.face.X - npc.root.Position.X, 0, spot.face.Z - npc.root.Position.Z)
			if toFocus.Magnitude > 0.5 then
				local flat = Vector3.new(look.X, 0, look.Z).Unit
				local degrees = math.deg(math.acos(math.clamp(flat:Dot(toFocus.Unit), -1, 1)))
				facingCount += 1
				facingWorst = math.max(facingWorst, degrees)
			end
		end
		-- A standing walker rests on its floor: its root is within half a stud of floor + its own root height.
		if npc.kind ~= "sit" and npc.kind ~= "move" and npc.kind ~= "spot" and not npc.frozen then
			local p = npc.root.Position
			if math.abs(p.Y - (floorAt(p.X, p.Z) + npc.rootHeight)) > 0.8 then
				offFloor += 1
			end
		end
		if npc.root:FindFirstChild("MogPrompt") then
			prompts += 1
		end
		if npc.model:FindFirstChildWhichIsA("BillboardGui", true) then
			tags += 1
		end
		if npc.model.ModelStreamingMode == Enum.ModelStreamingMode.Atomic then
			atomic += 1
		end
		-- The rig wears its look: every body part colour, the four scales, and a worn hat / back item where the look has one.
		local matches = true
		for partName, color in NpcLooks.partColors(npc.look) do
			local part = npc.model:FindFirstChild(partName)
			if not part or math.abs(part.Color.R - color.R) + math.abs(part.Color.G - color.G) + math.abs(part.Color.B - color.B) > 0.02 then
				matches = false
			end
		end
		local scale = npc.humanoid:FindFirstChild("BodyHeightScale")
		if not scale or math.abs(scale.Value - npc.look.height) > 0.02 then
			matches = false
		end
		if matches then
			looksOk += 1
		end
		local p = npc.root.Position
		if
			not npc.frozen
			and (npc.kind == "idle" or npc.kind == "watch" or npc.kind == "sit" or npc.kind == "chat")
			and AisleWalkPlan.inKeepOut(keepOut, p.X, p.Z)
		then
			table.insert(stillInKeepOut, npc.model.Name)
		end
		if npc.isExtra then
			extras += 1
		else
			named += 1
		end
		if not npc.root.Anchored then
			walking += 1
		end
		if (npc.walk and npc.walk.IsPlaying) or (npc.idle and npc.idle.IsPlaying) or (npc.sit and npc.sit.IsPlaying) then
			animated += 1
		end
	end
	if folder then
		for _, d in folder:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
			end
		end
	end
	return {
		waiting = info.waiting,
		layout = Config.Venue.Layout,
		corners = info.corners,
		kept = info.kept,
		dropped = info.dropped,
		legs = info.legs,
		spots = perGame,
		places = perKind,
		rigs = { named = named, extras = extras },
		walking = walking,
		animated = animated,
		parts = parts,
		prompts = prompts,
		tags = tags,
		atomic = atomic,
		looksOk = looksOk,
		stillInKeepOut = stillInKeepOut,
		facingCount = facingCount,
		facingWorst = facingWorst,
		offFloor = offFloor,
		collide = collisionFacts(),
		spotsInUse = spotsInUse,
	}
end

-- Studio only (DevCommands "regulars restart"): the same start again against the world as it is now,
-- for a rehearsal that swaps the venue after the services started. The old loop stops at its next tick,
-- the rigs and the folder go, and the graph and the spots are built afresh. A live server does nothing.
function RegularService.devRestart(): string
	if not RunService:IsStudio() then
		return "Studio only"
	end
	generation += 1
	for _, npc in npcs do
		npc.model:Destroy()
	end
	table.clear(npcs)
	table.clear(byId)
	table.clear(spots)
	table.clear(places)
	table.clear(keepOut)
	table.clear(nodeOk)
	info = { waiting = false, corners = 0, kept = 0, dropped = 0, legs = 0 }
	graph = nil
	if folder then
		folder:Destroy()
		folder = nil
	end
	RegularService.start()
	return "restarted"
end

-- Builds the crowd in the venue that is there now.
local function build(arcade: Instance, mine: number)
	local regulars = Instance.new("Folder")
	regulars.Name = "Regulars"
	regulars.Parent = workspace
	folder = regulars
	buildGraph(arcade)
	if #graph.nodes < 2 then
		warn("[RegularService] fewer than two aisle corners, so no regulars")
		return
	end

	-- The extras are for the redesigned Arcade; the old venue keeps its six regulars until the cutover.
	local roster = Regulars.roster(if Config.Venue.Layout == "redesign" then Tuning.ExtraCount else 0)
	local looks = NpcLooks.assign(roster, NpcLooks.Defaults.Seed)
	local lookList = {}
	for _, entry in roster do
		table.insert(lookList, looks[entry.key])
	end
	local starts = RegularRules.placeStarts(graph, lookList, NpcLooks.Defaults.Seed, function(i)
		return nodeOk[i] == true
	end)
	for n, entry in roster do
		local def = Regulars.byName(entry.key)
		local isExtra = def == nil
		if isExtra then
			for _, e in Regulars.Extras do
				if e.key == entry.key then
					def = e
				end
			end
		end
		local node = starts[n]
		local npc = buildNpc(def, looks[entry.key], nodePoint(node), isExtra)
		if generation ~= mine then
			if npc then
				npc.model:Destroy()
			end
			return
		end
		if npc then
			npc.wanderer = RegularRules.newWanderer(node, os.clock())
			npc.wanderer.untilAt = os.clock() + rng:NextNumber() * Config.Regulars.IdleMax
			table.insert(npcs, npc)
			byId[def.id] = npc
			if npc.idle then
				npc.idle:Play(0)
			end
		end
	end
	while generation == mine do
		task.wait(Config.Regulars.TickSeconds)
		if generation ~= mine then
			return
		end
		local ok, err = pcall(tick, os.clock())
		if not ok then
			warn("[RegularService] tick failed:", err)
		end
	end
end

function RegularService.start()
	setupCollision()
	MogService.setRegularHandler(RegularService.challenge)
	local mine = generation

	-- Is the venue in the world the one this build expects? A Studio preview of the redesign starts with the old saved venue and
	-- cuts the new one over a few seconds later, so the walkers wait for the cutover instead of building (and warning) against
	-- the wrong walls.
	local function ready(): (Instance?, string, any)
		local venue = workspace:FindFirstChild("Venue")
		local arcade = venue and (venue:FindFirstChild("Arcade") or venue:FindFirstChild("ArcadeWing"))
		local stored = venue and venue:GetAttribute("LayoutVersion")
		local status = if venue then VenueLayout.versionStatus(stored, VenueLayout.get(Config.Venue.Layout).version) else "missing"
		return arcade, status, stored
	end

	local arcade, status, stored = ready()
	if status == "ok" and not arcade then
		warn("[RegularService] no Arcade in the venue, so no regulars")
		return
	end
	if status ~= "ok" then
		info.waiting = true
		print(("[RegularService] waiting for the %s venue (the saved venue is layout %s)"):format(Config.Venue.Layout, tostring(stored or 1)))
		-- Checked once a second until the cutover has put the right venue in place (the wait ends at once on a restart).
		task.spawn(function()
			while generation == mine do
				task.wait(1.5)
				if generation ~= mine then
					return
				end
				local a, s = ready()
				if s == "ok" and a then
					info.waiting = false
					build(a, mine)
					return
				end
			end
		end)
		return
	end
	info.waiting = false
	task.spawn(build, arcade, mine)
end

return RegularService
