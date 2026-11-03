--!nonstrict
-- The NPC regulars in the world (docs/arcade-plan.md sections 3c and 3d): six
-- named characters that wander the Arcade aisles, stand at cabinets, and take
-- a mog whenever a player taps them. Who they are is in Shared.Regulars, what
-- they pick and where they walk next is in RegularRules (pure, tested); this
-- builds their rigs, drives them and hands a challenge to MogService.
--
--  * They are server-built models in Workspace.Regulars, not Players, so they
--    never count toward the player cap, and a real avatar is never moved.
--  * Only the nearest few animate (Config.Regulars.MaxAnimated) and only while
--    a player is within Config.Regulars.ActiveRange; the rest stand frozen.
--  * They are labelled "Regular", never passed off as players. Their mog lines
--    are the same neutral presets (MogMoves.Callouts); there is no free text.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local MogMoves = require(Shared.MogMoves)
local Net = require(Shared.Net)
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

local rng = Random.new()
local folder: Folder? = nil
local npcs: { any } = {}
local byId: { [number]: any } = {}
local graph: any = nil
local spots: { any } = {}
local generation = 0 -- bumped by devRestart (Studio): the loop of an earlier start stops when it sees a newer number

local function notice(player: Player, text: string)
	Net.event("Notice"):FireClient(player, text)
end

local function groundPoint(x: number, z: number): Vector3
	return Vector3.new(x, ROOT_HEIGHT, z)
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

local function spotFree(position: Vector3): boolean
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { folder }
	for _, part in workspace:GetPartBoundsInBox(CFrame.new(position.X, 3.5, position.Z), Vector3.new(2.6, 5, 2.6), params) do
		if part.CanCollide and part.Name ~= "Floor" then
			return false
		end
	end
	return true
end

local function buildGraph(arcade: Instance)
	-- The active layout's aisle corners, with any leg longer than LinkDistance cut into nodes
	-- (the same list as Config.Regulars.Aisles; "current" is the hand-placed one).
	local all = VenueLayout.aisleNodes(VenueLayout.get(Config.Venue.Layout), Config.Regulars.LinkDistance)
	local function makeGraph(nodes)
		return RegularRules.buildGraph(nodes, Config.Regulars.LinkDistance, function(i, j)
			return legClear(groundPoint(nodes[i][1], nodes[i][2]), groundPoint(nodes[j][1], nodes[j][2]))
		end)
	end
	-- Keep the biggest group of corners that can reach each other, so a corner a
	-- later build boxed in is dropped rather than walked to.
	local first = makeGraph(all)
	local best: { [number]: boolean } = {}
	local bestSize = 0
	for i = 1, #all do
		local group = RegularRules.reachable(first, i)
		local size = 0
		for _ in group do
			size += 1
		end
		if size > bestSize then
			best, bestSize = group, size
		end
	end
	if bestSize < #all then
		warn(("[RegularService] %d of %d aisle corners are cut off and were dropped"):format(#all - bestSize, #all))
		local kept = {}
		for i, node in all do
			if best[i] then
				table.insert(kept, node)
			end
		end
		first = makeGraph(kept)
	end
	graph = first

	-- Cabinet spots: beside a cabinet's front edge, facing its screen. The stations may sit in
	-- sub-folders of the Arcade (the redesign groups them by zone), so search all its descendants.
	for _, model in arcade:GetDescendants() do
		local gameType = model:IsA("Model") and model:GetAttribute("GameType")
		local body = gameType and model:FindFirstChild("Body")
		local screen = gameType and model:FindFirstChild("Screen")
		if body and screen and table.find(Config.Regulars.PlayGames, gameType) then
			local position = (body.CFrame * CFrame.new(body.Size.X / 2 + Config.Regulars.SpotSideOffset, -4.5, Config.Regulars.SpotFrontOffset)).Position
			position = groundPoint(position.X, position.Z)
			if spotFree(position) then
				local node = RegularRules.nearestNode(graph, { position.X, position.Z }, function(i)
					return legClear(groundPoint(graph.nodes[i][1], graph.nodes[i][2]), position)
				end, Config.Regulars.LinkDistance + 8)
				if node then
					table.insert(spots, { id = model.Name, node = node, position = position, face = screen.Position })
				end
			end
		end
	end
end

-- A regular's rig ------------------------------------------------------------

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

local function buildNpc(def: any, at: Vector3): any?
	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = def.skin
	desc.TorsoColor = def.shirt
	desc.LeftArmColor = def.shirt
	desc.RightArmColor = def.shirt
	desc.LeftLegColor = def.pants
	desc.RightLegColor = def.pants
	desc.Face = Config.Regulars.Face
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	desc:Destroy()
	if not ok or not model then
		warn("[RegularService] could not build", def.key, model)
		return nil
	end
	model.Name = "Regular_" .. def.key
	model:SetAttribute("Regular", true)
	model:SetAttribute("RegularId", def.id)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	local head = model:FindFirstChild("Head")
	if not humanoid or not root or not head then
		model:Destroy()
		return nil
	end
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	humanoid.WalkSpeed = Config.Regulars.WalkSpeed
	humanoid.BreakJointsOnDeath = false
	if not head:FindFirstChildWhichIsA("Decal") then
		-- The description's face doesn't show on the default dynamic head, so paint the stock smile on.
		local face = Instance.new("Decal")
		face.Name = "face"
		face.Face = Enum.NormalId.Front
		face.Texture = "rbxassetid://" .. Config.Regulars.Face
		face.Parent = head
	end
	addAccessory(humanoid, def.hat, "Hat")
	addAccessory(humanoid, def.back, "Back")
	nameTag(head, def.name)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end
	model:PivotTo(CFrame.new(at))
	model.Parent = folder
	pcall(function()
		root:SetNetworkOwner(nil) -- the server drives them
	end)

	local npc = {
		def = def,
		model = model,
		humanoid = humanoid,
		root = root,
		idle = loadTrack(animator, Config.Regulars.IdleAnimation, Enum.AnimationPriority.Idle, true),
		walk = loadTrack(animator, Config.Regulars.WalkAnimation, Enum.AnimationPriority.Movement, true),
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

local function setFrozen(npc: any, frozen: boolean)
	if npc.frozen == frozen then
		return
	end
	npc.frozen = frozen
	npc.root.Anchored = frozen
	if frozen then
		npc.target = nil
		if npc.walk then
			npc.walk:Stop(0)
		end
		if npc.idle then
			npc.idle:Stop(0)
		end
	else
		pcall(function()
			npc.root:SetNetworkOwner(nil) -- anchoring can hand the part to a nearby player
		end)
		if npc.idle then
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
	if npc.walk and npc.walk.IsPlaying then
		npc.walk:Stop(0.2)
	end
	if npc.idle and not npc.idle.IsPlaying then
		npc.idle:Play(0.2)
	end
end

local function walkTo(npc: any, point: Vector3)
	npc.target = point
	npc.humanoid:MoveTo(point)
	if npc.idle and npc.idle.IsPlaying then
		npc.idle:Stop(0.2)
	end
	if npc.walk and not npc.walk.IsPlaying then
		npc.walk:Play(0.2)
		npc.walk:AdjustSpeed(Config.Regulars.WalkSpeed / 12)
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

local function apply(npc: any, action: any, now: number)
	local kind = action.kind
	if kind == "idle" then
		if npc.kind ~= "idle" then
			standStill(npc)
			npc.idleSince = now
			npc.signatureShown = false
		elseif not npc.signatureShown and now - npc.idleSince > 1.5 then
			-- Show off the signature emote now and then (cut to the same length as in a mog).
			npc.signatureShown = true
			if rng:NextNumber() < Config.Regulars.SignatureChance then
				local item = npc.def.signature and Catalog.get(npc.def.signature)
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
	elseif kind == "snap" then
		local point = if action.spot then action.spot.position else nodePoint(action.node)
		npc.model:PivotTo(CFrame.new(point))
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

local function tick(now: number)
	local list = {}
	for _, npc in npcs do
		local busy = MogService.isBusy(npc.def.id) or npc.held == true
		table.insert(list, { id = npc.def.id, distance = nearestPlayerDistance(npc.root.Position), busy = busy })
	end
	local active = RegularRules.animated(list)

	local taken = {}
	for _, npc in npcs do
		if npc.wanderer.spot then
			taken[npc.wanderer.spot.id] = true
		end
	end

	for i, npc in npcs do
		local busy = list[i].busy
		local held = now < npc.holdUntil -- the cannon launch is still playing
		npc.prompt.Enabled = not busy and not held
		if not active[npc.def.id] then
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
				local arrived = false
				if npc.target then
					local flat = Vector3.new(npc.root.Position.X - npc.target.X, 0, npc.root.Position.Z - npc.target.Z).Magnitude
					arrived = flat <= Config.Regulars.ArriveDistance
				end
				local action = RegularRules.update(npc.wanderer, now, { graph = graph, spots = spots, taken = taken, arrived = arrived }, rng)
				if action.spot then
					taken[action.spot.id] = true
				end
				apply(npc, action, now)
			end
		end
		npc.wasBusy = busy
	end
end

-- Challenges -----------------------------------------------------------------------

-- A tap on a regular, or the rematch button (which challenges its id). The
-- regular always accepts; the player has to be close.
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

-- The regulars free to take a bracket seat: built, not in a mog and not held already.
function RegularService.available(): { any }
	local out = {}
	for _, npc in npcs do
		if not npc.held and not MogService.isBusy(npc.def.id) then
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

-- One line per regular, for DevCommands ("state").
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
	graph = nil
	if folder then
		folder:Destroy()
		folder = nil
	end
	RegularService.start()
	return "restarted"
end

function RegularService.start()
	local venue = workspace:FindFirstChild("Venue")
	local arcade = venue and (venue:FindFirstChild("Arcade") or venue:FindFirstChild("ArcadeWing"))
	if not arcade then
		warn("[RegularService] no Arcade in the venue, so no regulars")
		return
	end
	local regulars = Instance.new("Folder")
	regulars.Name = "Regulars"
	regulars.Parent = workspace
	folder = regulars
	MogService.setRegularHandler(RegularService.challenge)

	local mine = generation
	task.spawn(function()
		buildGraph(arcade)
		if #graph.nodes < 2 then
			warn("[RegularService] fewer than two aisle corners, so no regulars")
			return
		end
		local starts = {}
		for i = 1, #graph.nodes do
			starts[i] = i
		end
		for i = #starts, 2, -1 do
			local j = rng:NextInteger(1, i)
			starts[i], starts[j] = starts[j], starts[i]
		end
		for n, def in Regulars.List do
			local node = starts[(n - 1) % #starts + 1]
			local npc = buildNpc(def, nodePoint(node))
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
	end)
end

return RegularService
