--!nonstrict
-- The server side of a mog (docs/arcade-plan.md section 3d): challenges and
-- accepts, the best-of-3 reads, the simultaneous reveal, the cartoon cannon and
-- the end of the mog. The rules are in MogFlow (who may challenge whom) and
-- MogRules (the match); this wires them to players, remotes and characters.
--
-- Policy conditions (docs/review-policy-mog.md) kept here:
--  * Opt-in every time: a challenge waits for an explicit accept; Duels off;
--    the Roblox block list (reported by the client) and anyone reported.
--  * Picks are held in MogRules and revealed together; a pick outside the
--    window is rejected; every remote is type-checked and throttled.
--  * The real avatar is never moved. The loser's stunt double is a server clone
--    launched from a cartoon cannon (no damage, no impact effects); clones are
--    capped (MogRules.canSpawnClone) and a confetti pop shows instead at the cap.
--  * Only preset lines (MogMoves.Callouts); no free text; no tallies are kept,
--    shown or saved; nothing pays tickets.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local MogMoves = require(Shared.MogMoves)
local Net = require(Shared.Net)
local Analytics = require(script.Parent.Analytics)
local DataService = require(script.Parent.DataService)
local MogFlow = require(script.Parent.MogFlow)
local MogRules = require(script.Parent.MogRules)
local RegularRules = require(script.Parent.RegularRules)

local MogService = {}

local flow = MogFlow.new()
local blockedBy: { [Player]: { [number]: boolean } } = {} -- the Roblox block list each client reported
local reportedBy: { [Player]: { [number]: boolean } } = {} -- people this player reported, for this visit
local matchOf: { [Player]: any } = {}
local recent: { [Player]: { userId: number, at: number } } = {} -- the last opponent, for reports
local friendCache: { [string]: { value: boolean, at: number } } = {}
local activeClones = 0
local nextMatchId = 0
local clonesFolder: Folder? = nil
local regularHandler: ((Player, number) -> ())? = nil
local busyCheck: ((Player) -> boolean)? = nil -- TournamentService: a signed-up player isn't free for a casual mog

-- Reports are kept for review; there is no tally per player.
MogService.reports = {} :: { { reporter: number, reported: number, reason: string, at: number } }

local NOTICE = {
	Unavailable = "They can't play a mog right now.",
	Busy = "Finish what you're doing first.",
	TargetBusy = "They're busy right now.",
	NotFriends = "Mogs are with friends for now.",
	Gap = "One moment before the next challenge.",
	RateLimit = "That's a lot of challenges. Try again in a bit.",
	Pending = "You already have a challenge going.",
	TargetPending = "They already have a challenge waiting.",
	YouDuelsOff = "Turn Duels on to challenge someone.",
}

local function send(part: any, payload: { [string]: any })
	if part.player and part.player.Parent then
		Net.event("MogState"):FireClient(part.player, payload)
	end
end

local function notice(player: Player, text: string)
	Net.event("Notice"):FireClient(player, text)
end

local function partFor(player: Player): any
	return { id = player.UserId, name = player.DisplayName, player = player }
end

-- The model a mog animates and launches: a player's character, or an NPC
-- regular's own rig (part.character). Never moves a real avatar.
local function characterOf(part: any): Model?
	if part.character then
		return if part.character.Parent then part.character else nil
	end
	return part.player and part.player.Character
end

local function duelsOff(player: Player): boolean
	local p = DataService.get(player)
	return p == nil or p.duelsOff == true
end

local function areFriends(a: Player, b: Player): boolean
	if RunService:IsStudio() and Config.Mog.StudioSkipsFriendsOnly then
		return true
	end
	local key = math.min(a.UserId, b.UserId) .. ":" .. math.max(a.UserId, b.UserId)
	local cached = friendCache[key]
	if cached == nil or os.clock() - cached.at > Config.Mog.FriendCacheSeconds then
		local ok, result = pcall(function()
			return a:IsFriendsWithAsync(b.UserId)
		end)
		if not ok then
			return false -- not cached: ask again next time
		end
		cached = { value = result == true, at = os.clock() }
		friendCache[key] = cached
	end
	return cached.value
end

-- A player whose block list hasn't arrived yet counts as blocked: unknown fails closed.
local function isBlockedPair(a: Player, b: Player): boolean
	if blockedBy[a] == nil or blockedBy[b] == nil then
		return true
	end
	return blockedBy[a][b.UserId] == true
		or blockedBy[b][a.UserId] == true
		or (reportedBy[a] ~= nil and reportedBy[a][b.UserId] == true)
		or (reportedBy[b] ~= nil and reportedBy[b][a.UserId] == true)
end

-- Animations and the cartoon cannon -----------------------------------------

-- Plays an animation on a player's character, cut to Config.Mog.MoveSeconds so
-- no emote is longer than another.
local function playAnimation(part: any, animationId: string?, seconds: number?)
	local character = characterOf(part)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator or not animationId then
		return
	end
	task.spawn(function()
		local ok, track = pcall(function()
			local animation = Instance.new("Animation")
			animation.AnimationId = animationId
			local t = animator:LoadAnimation(animation)
			animation:Destroy()
			return t
		end)
		if not ok or not track then
			return
		end
		track.Priority = Enum.AnimationPriority.Action4
		track.Looped = false
		track:Play(0.1)
		task.delay(seconds or Config.Mog.MoveSeconds, function()
			pcall(function()
				track:Stop(0.15)
				track:Destroy()
			end)
		end)
	end)
end

-- The emote a player has equipped in a slot, if they still own it and it fits.
local function slotItem(player: Player?, slot: string): any?
	local p = player and DataService.get(player)
	local id = p and p.mogSlots and p.mogSlots[slot]
	local item = id and Catalog.get(id)
	if item and p.inventory[id] == true and MogMoves.fitsSlot(slot, item) then
		return item
	end
	return nil
end

-- A regular's emotes come from its data (Regulars), checked against the same
-- slot rules as a player's, so no regular has an animation a player couldn't.
local function regularSlotItem(part: any, slot: string): any?
	local id = if slot == "Signature" then part.regular.signature else part.regular.moves[slot]
	local item = id and Catalog.get(id)
	if item and MogMoves.fitsSlot(slot, item) then
		return item
	end
	return nil
end

local function animationOf(part: any, move: string, signature: boolean): string?
	if part.regular then
		if signature then
			return MogMoves.signatureAnimation(regularSlotItem(part, "Signature"))
		end
		return MogMoves.animationFor(move, regularSlotItem(part, move))
	end
	if signature then
		return MogMoves.signatureAnimation(slotItem(part.player, "Signature"))
	end
	return MogMoves.animationFor(move, slotItem(part.player, move))
end

local function getFolder(): Folder
	local folder = clonesFolder
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "MogClones"
		folder.Parent = workspace
		clonesFolder = folder
	end
	return folder :: Folder
end

local function fx(sound: string, position: Vector3)
	Net.event("MogState"):FireAllClients({ kind = "fx", sound = sound, position = position })
end

-- A tame confetti burst: the pop when a launch ends, or instead of one at the clone cap.
local function popAt(position: Vector3)
	local anchor = Instance.new("Part")
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.Position = position
	anchor.Name = "MogConfetti"
	local emitter = Instance.new("ParticleEmitter")
	emitter.Rate = 0
	emitter.Lifetime = NumberRange.new(0.8, 1.4)
	emitter.Speed = NumberRange.new(14, 34)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Acceleration = Vector3.new(0, -30, 0)
	emitter.Size = NumberSequence.new(0.7, 0.2)
	emitter.RotSpeed = NumberRange.new(-300, 300)
	emitter.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 196, 64)),
		ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 70, 200)),
		ColorSequenceKeypoint.new(0.66, Color3.fromRGB(60, 230, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(80, 255, 140)),
	})
	emitter.Parent = anchor
	anchor.Parent = getFolder()
	emitter:Emit(40)
	fx("pop", position)
	task.delay(2, function()
		anchor:Destroy()
	end)
end

-- A toy cannon: a tilted barrel, a base and a bright muzzle ring.
local function buildCannon(position: Vector3, direction: Vector3): (Model, Vector3)
	local model = Instance.new("Model")
	model.Name = "MogCannon"
	local function part(size: Vector3, color: Color3, cframe: CFrame, shape: Enum.PartType?): Part
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Material = Enum.Material.SmoothPlastic
		p.Shape = shape or Enum.PartType.Block
		p.Size = size
		p.Color = color
		p.CFrame = cframe
		p.Parent = model
		return p
	end
	local aim = CFrame.lookAt(position, position + direction)
	local barrelCF = aim * CFrame.new(0, 0, -1.5) * CFrame.Angles(0, math.rad(90), 0)
	part(Vector3.new(5, 3.4, 3.4), Color3.fromRGB(60, 120, 235), barrelCF, Enum.PartType.Cylinder)
	local muzzleCF = aim * CFrame.new(0, 0, -4) * CFrame.Angles(0, math.rad(90), 0)
	part(Vector3.new(0.8, 4, 4), Color3.fromRGB(255, 196, 64), muzzleCF, Enum.PartType.Cylinder)
	part(Vector3.new(4, 1.6, 4), Color3.fromRGB(255, 70, 200), CFrame.new(position + Vector3.new(0, -1.2, 0)))
	model.Parent = getFolder()
	return model, (aim * CFrame.new(0, 0, -3)).Position
end

-- The loser's stunt double: a server clone fired from a cannon, then a confetti
-- pop. The real avatar stays where it is (hidden for the moment of the launch).
-- At the clone cap the launch is skipped and only the pop shows.
local function launchDouble(loser: any, winner: any)
	local character = characterOf(loser)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local origin = root.Position
	if not MogRules.canSpawnClone(activeClones) then
		popAt(origin + Vector3.new(0, 3, 0))
		return
	end
	activeClones += 1
	local cleanup = nil
	local ok, err = pcall(function()
		local away = Vector3.new(1, 0, 0)
		local winnerCharacter = characterOf(winner)
		local winnerRoot = winnerCharacter and winnerCharacter:FindFirstChild("HumanoidRootPart")
		if winnerRoot then
			local flat = Vector3.new(origin.X - winnerRoot.Position.X, 0, origin.Z - winnerRoot.Position.Z)
			if flat.Magnitude > 0.1 then
				away = flat.Unit
			end
		end
		local aimDir = (away * Config.Mog.CannonSideSpeed + Vector3.new(0, Config.Mog.CannonSpeed, 0)).Unit
		local cannon, muzzle = buildCannon(origin + Vector3.new(0, 1.5, 0), aimDir)

		local wasArchivable = character.Archivable
		character.Archivable = true
		local clone = character:Clone()
		character.Archivable = wasArchivable
		clone.Name = "StuntDouble"
		for _, d in clone:GetDescendants() do
			if d:IsA("BaseScript") or d:IsA("Tool") or d:IsA("ProximityPrompt") or d:IsA("BillboardGui") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.CanCollide = false
				d.CanTouch = false
				d.CanQuery = false
				d.Anchored = false
			end
		end
		local cloneHumanoid = clone:FindFirstChildOfClass("Humanoid")
		local cloneRoot = clone:FindFirstChild("HumanoidRootPart")
		if not cloneHumanoid or not cloneRoot then
			clone:Destroy()
			cannon:Destroy()
			error("no clone rig")
		end
		cloneHumanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		cloneHumanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		clone:PivotTo(CFrame.new(muzzle))
		cloneRoot.Anchored = true
		clone.Parent = getFolder()

		-- Hide the real avatar for the moment of the launch. The cleanup is
		-- defined first, so an error part-way still puts everything back.
		local hidden = {}
		local hiddenGuis = {} -- a regular's name tag and prompt
		local realHumanoid = character:FindFirstChildOfClass("Humanoid")
		local nameMode = realHumanoid and realHumanoid.DisplayDistanceType
		cleanup = function()
			local at = if cloneRoot.Parent then cloneRoot.Position else origin + Vector3.new(0, 20, 0)
			popAt(at)
			clone:Destroy()
			cannon:Destroy()
			for d, t in hidden do
				if d.Parent then
					d.Transparency = t
				end
			end
			for g in hiddenGuis do
				if g.Parent then
					g.Enabled = true
				end
			end
			if realHumanoid and realHumanoid.Parent and nameMode then
				realHumanoid.DisplayDistanceType = nameMode
			end
		end
		for _, d in character:GetDescendants() do
			if (d:IsA("BasePart") or d:IsA("Decal")) and d.Transparency < 1 then
				hidden[d] = d.Transparency
				d.Transparency = 1
			elseif d:IsA("BillboardGui") and d.Enabled then
				hiddenGuis[d] = true
				d.Enabled = false
			end
		end
		if realHumanoid then
			realHumanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
		fx("boing", origin)

		task.delay(Config.Mog.CannonLoadSeconds, function()
			if not cloneRoot.Parent then
				return
			end
			fx("whoosh", muzzle)
			cloneRoot.Anchored = false
			cloneHumanoid:ChangeState(Enum.HumanoidStateType.Physics)
			pcall(function()
				cloneRoot:SetNetworkOwner(nil)
			end)
			cloneRoot.AssemblyLinearVelocity = away * Config.Mog.CannonSideSpeed + Vector3.new(0, Config.Mog.CannonSpeed, 0)
			cloneRoot.AssemblyAngularVelocity = Vector3.new(0, Config.Mog.CannonSpin, 0)
		end)
	end)
	if not ok or not cleanup then
		activeClones -= 1
		warn("[MogService] stunt double failed:", err)
		if cleanup then
			pcall(cleanup)
		else
			popAt(origin + Vector3.new(0, 3, 0))
		end
		return
	end
	task.delay(Config.Mog.CannonLoadSeconds + Config.Mog.CloneSeconds, function()
		pcall(cleanup)
		activeClones -= 1
	end)
end

-- A match ------------------------------------------------------------------

local function nameOf(m: any): (any) -> string
	return function(id)
		return m.byId[id].name
	end
end

local function opponentOf(m: any, part: any): any
	return if m.parts[1] == part then m.parts[2] else m.parts[1]
end

local function conclude(m: any, winnerId: number?, drawn: boolean, forfeit: boolean, leaver: any?)
	if m.concluded then
		return
	end
	m.concluded = true
	m.ended = true
	for _, c in m.conns do
		c:Disconnect()
	end
	m.conns = {}
	local lines = MogFlow.endLines(winnerId, nameOf(m))
	for _, part in m.parts do
		if part ~= leaver then
			local other = opponentOf(m, part)
			send(part, {
				kind = "over",
				winner = winnerId,
				you = part.id,
				drawn = drawn,
				forfeit = forfeit,
				canReport = other.player ~= nil,
				headline = lines.headline,
				consolation = lines.consolation,
				opponent = { id = other.id, name = other.name },
				tournament = m.tournament == true,
				-- A tournament has no rematch button: the bracket moves on.
				canRematch = not other.bot
					and not m.tournament
					and leaver == nil
					and ((other.player ~= nil and other.player.Parent ~= nil) or (other.regular ~= nil and characterOf(other) ~= nil)),
			})
			if part.player and not forfeit then
				-- The onboarding funnel; also ends the first-steps hint. Never lets analytics break the cleanup below.
				task.spawn(Analytics.step, part.player, "FirstMogFinished")
			end
		else
			send(part, { kind = "closed" })
		end
		if part.player then
			matchOf[part.player] = nil
			recent[part.player] = { userId = opponentOf(m, part).id, at = os.clock() }
		end
	end
	flow:finish(m.parts[1].id, m.parts[2].id)

	-- A tournament match tells its bracket who took it (nil: a draw or an abort).
	local onDone = m.onDone
	if onDone then
		m.onDone = nil
		task.spawn(onDone, winnerId, drawn)
	end

	-- The stage direction: the winner cheers; the loser is launched, then
	-- gets a friendly wave. A leaver owes nothing; a draw is just a wave.
	task.spawn(function()
		local winner = if winnerId then m.byId[winnerId] else nil
		if winner then
			local loser = opponentOf(m, winner)
			playAnimation(winner, MogMoves.VictoryAnimation)
			if not forfeit then
				launchDouble(loser, winner)
				task.wait(Config.Mog.CannonLoadSeconds + Config.Mog.CloneSeconds + 0.3)
				playAnimation(loser, MogMoves.ConsolationAnimation)
			end
		elseif drawn then
			for _, part in m.parts do
				playAnimation(part, MogMoves.ConsolationAnimation)
			end
		end
	end)
end

local function forfeit(m: any, part: any)
	if m.ended then
		return
	end
	m.ended = true
	local rules = m.rules
	if rules.phase == "over" then
		-- The last read was decided and its reveal is still showing: the real
		-- result stands, whoever leaves now.
		conclude(m, rules.matchWinner, rules.drawn, true, part)
		return
	end
	local winnerId = rules:forfeit(part.id)
	conclude(m, winnerId, false, true, part)
end

local function reveal(m: any, result: any)
	local lines = MogFlow.readLines(result, nameOf(m))
	local picks = {}
	for i, part in m.parts do
		local pick = result.picks[part.id]
		if pick then
			picks[i] = { userId = part.id, move = pick.move, signature = pick.signature, line = lines.moves[part.id] }
			playAnimation(part, animationOf(m.byId[part.id], pick.move, pick.signature))
		else
			picks[i] = { userId = part.id, missed = true }
		end
	end
	local message = {
		kind = "reveal",
		read = result.read,
		picks = picks,
		effect = lines.effect,
		won = lines.won,
		winner = result.winner,
		wins = { [1] = result.wins[m.parts[1].id], [2] = result.wins[m.parts[2].id] },
		seconds = Config.Mog.RevealSeconds,
	}
	for _, part in m.parts do
		send(part, message)
	end
end

local function openRead(m: any)
	local rules = m.rules
	rules:openRead(os.clock())
	for _, part in m.parts do
		local view = rules:view(part.id)
		local other = opponentOf(m, part)
		send(part, {
			kind = "read",
			read = view.read,
			seconds = Config.Mog.PickSeconds,
			mine = view.wins[part.id],
			theirs = view.wins[other.id],
			signatureAvailable = view.signatureAvailable,
		})
	end
end

local function runLoop(m: any)
	local rules = m.rules
	task.wait(Config.Mog.BetweenReadsSeconds)
	while not m.ended do
		openRead(m)
		while not m.ended and not rules:ready(os.clock()) do
			task.wait(0.05)
		end
		if m.ended then
			return
		end
		local result = rules:resolve(os.clock(), function(info)
			return MogFlow.flourishWinner(m.seed, info.read, info.players)
		end)
		reveal(m, result)
		task.wait(Config.Mog.RevealSeconds)
		if m.ended then
			return
		end
		if result.matchOver then
			conclude(m, result.matchWinner, result.drawn, false, nil)
			return
		end
		task.wait(Config.Mog.BetweenReadsSeconds)
	end
end

-- An error in the loop must never leave two players stuck in a mog.
local function run(m: any)
	local ok, err = pcall(runLoop, m)
	if not ok then
		warn("[MogService] mog loop failed:", err)
		m.ended = true
		conclude(m, nil, true, true, nil)
	end
end

-- `options.tournament` marks a bracket match (no rematch button); `options.onDone`
-- is called once with the winner's id (nil for a draw or an abort).
local function startMatch(a: any, b: any, options: any?)
	nextMatchId += 1
	local m = {
		id = nextMatchId,
		parts = { a, b },
		byId = { [a.id] = a, [b.id] = b },
		rules = MogRules.new(a.id, b.id),
		seed = nextMatchId * 7919 + os.time() % 100003,
		ended = false,
		concluded = false,
		conns = {},
		tournament = options and options.tournament == true,
		onDone = options and options.onDone,
	}
	for _, part in m.parts do
		if part.player then
			matchOf[part.player] = m
			-- Sitting down at a game cabinet leaves the mog.
			table.insert(
				m.conns,
				part.player:GetAttributeChangedSignal("InGame"):Connect(function()
					if part.player:GetAttribute("InGame") then
						forfeit(m, part)
					end
				end)
			)
		end
	end
	for _, part in m.parts do
		local other = opponentOf(m, part)
		send(part, {
			kind = "start",
			matchId = m.id,
			you = part.id,
			opponent = { id = other.id, name = other.name },
			readsToWin = Config.Mog.ReadsToWin,
			canReport = other.player ~= nil,
			tournament = m.tournament,
		})
	end
	task.spawn(run, m)
	return m
end

-- Remote handlers ------------------------------------------------------------

local function endChallenge(fromId: number, toId: number, message: string?)
	for _, id in { fromId, toId } do
		local p = Players:GetPlayerByUserId(id)
		if p then
			Net.event("MogState"):FireClient(p, { kind = "challengeEnded", message = if id == fromId then message else nil })
		end
	end
end

local function onChallenge(player: Player, targetUserId: any)
	if type(targetUserId) ~= "number" or not flow:allow(player.UserId, "challenge", Config.Mog.ChallengeCallGapSeconds, os.clock()) then
		return
	end
	if targetUserId < 0 then
		-- A regular (an id below zero is never a Roblox user): its own handler checks range.
		if regularHandler then
			regularHandler(player, targetUserId)
		end
		return
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	if not target or target == player then
		return
	end
	local friends = areFriends(player, target) -- may yield, so before the facts
	if not player.Parent or not target.Parent then
		return
	end
	local ok, reason = flow:challenge(player.UserId, target.UserId, {
		blocked = isBlockedPair(player, target),
		friends = friends,
		fromDuelsOff = duelsOff(player),
		toDuelsOff = duelsOff(target),
		fromInGame = player:GetAttribute("InGame") == true or (busyCheck ~= nil and busyCheck(player)),
		toInGame = target:GetAttribute("InGame") == true or (busyCheck ~= nil and busyCheck(target)),
	}, os.clock())
	if not ok then
		local public = MogFlow.publicReason(reason)
		notice(player, NOTICE[public] or NOTICE.Unavailable)
		return
	end
	Net.event("MogState"):FireClient(target, {
		kind = "incoming",
		from = player.UserId,
		name = player.DisplayName,
		seconds = Config.Mog.ChallengeSeconds,
	})
	Net.event("MogState"):FireClient(player, {
		kind = "outgoing",
		to = target.UserId,
		name = target.DisplayName,
		seconds = Config.Mog.ChallengeSeconds,
	})
end

local function onRespond(player: Player, fromUserId: any, accept: any)
	if type(fromUserId) ~= "number" or type(accept) ~= "boolean" then
		return
	end
	if not flow:allow(player.UserId, "respond", Config.Mog.RespondGapSeconds, os.clock()) then
		return
	end
	local challenger = Players:GetPlayerByUserId(fromUserId)
	-- Things can change while a challenge waits: re-check before it starts.
	if accept and challenger and (isBlockedPair(player, challenger) or duelsOff(challenger)) then
		if flow:cancel(fromUserId) then
			endChallenge(fromUserId, player.UserId, NOTICE.Unavailable)
		end
		return
	end
	local result = flow:respond(player.UserId, fromUserId, accept, os.clock())
	if result == "accepted" and challenger then
		if player:GetAttribute("InGame") or challenger:GetAttribute("InGame") then
			flow:finish(player.UserId, fromUserId)
			endChallenge(fromUserId, player.UserId, NOTICE.Unavailable)
			return
		end
		endChallenge(fromUserId, player.UserId)
		startMatch(partFor(challenger), partFor(player))
	elseif result == "accepted" then
		flow:finish(player.UserId, fromUserId)
		endChallenge(fromUserId, player.UserId)
	elseif result == "declined" then
		-- The challenger is told nothing about why: no negative feedback.
		endChallenge(fromUserId, player.UserId, "No mog this time.")
	elseif result == "Expired" then
		endChallenge(fromUserId, player.UserId, "No answer.")
	elseif result == "Busy" then
		flow:cancel(fromUserId)
		endChallenge(fromUserId, player.UserId, NOTICE.Unavailable)
	end
end

local function onPick(player: Player, move: any, signature: any, read: any)
	if not flow:allow(player.UserId, "pick", Config.Mog.PickGapSeconds, os.clock()) then
		return
	end
	local m = matchOf[player]
	if not m or m.ended then
		return
	end
	local part = m.byId[player.UserId]
	-- A pick belongs to one read: a late one can't land in the next.
	if type(read) ~= "number" or read ~= m.rules.readsPlayed + 1 then
		send(part, { kind = "pickRejected", reason = "NoRead" })
		return
	end
	local ok, reason = m.rules:commit(player.UserId, move, signature, os.clock())
	if ok then
		send(part, { kind = "picked" })
		send(opponentOf(m, part), { kind = "opponentPicked" })
	elseif reason ~= "Already" then
		send(part, { kind = "pickRejected", reason = reason })
	end
end

local function leave(player: Player)
	local m = matchOf[player]
	if m then
		forfeit(m, m.byId[player.UserId])
		return
	end
	local to = flow:cancel(player.UserId)
	if to then
		endChallenge(player.UserId, to)
	end
end

local function onSetting(player: Player, off: any)
	if type(off) ~= "boolean" or not flow:allow(player.UserId, "setting", Config.Mog.SettingGapSeconds, os.clock()) then
		return
	end
	local p = DataService.get(player)
	if not p then
		return
	end
	p.duelsOff = off
	if off then
		-- A challenge waiting for this player is withdrawn quietly.
		local from = flow:incomingFrom(player.UserId)
		if from then
			flow:cancel(from)
			endChallenge(from, player.UserId, "No mog this time.")
		end
	end
	DataService.push(player)
end

local function onSlot(player: Player, slot: any, itemId: any)
	if type(slot) ~= "string" or not table.find(MogMoves.Slots, slot) then
		return
	end
	if itemId ~= nil and type(itemId) ~= "string" then
		return
	end
	if not flow:allow(player.UserId, "slot:" .. slot, Config.Mog.SettingGapSeconds, os.clock()) then
		return
	end
	local p = DataService.get(player)
	if not p then
		return
	end
	if itemId == nil then
		p.mogSlots[slot] = nil
	else
		local item = Catalog.get(itemId)
		if not item or p.inventory[itemId] ~= true or not MogMoves.fitsSlot(slot, item) then
			return
		end
		p.mogSlots[slot] = itemId
	end
	DataService.push(player)
end

local function onBlocked(player: Player, list: any)
	if not flow:allow(player.UserId, "blocked", Config.Mog.BlockedGapSeconds, os.clock()) then
		return
	end
	blockedBy[player] = MogFlow.cleanBlocked(list)
end

local function onReport(player: Player, userId: any, reason: any)
	if type(userId) ~= "number" or userId <= 0 or type(reason) ~= "string" or not table.find(Config.Mog.ReportReasons, reason) then
		return
	end
	if not flow:allow(player.UserId, "report", Config.Mog.ReportGapSeconds, os.clock()) then
		return
	end
	-- Only the person from the mog in progress or the one just finished.
	local m = matchOf[player]
	local valid = false
	if m then
		valid = opponentOf(m, m.byId[player.UserId]).id == userId
	else
		local r = recent[player]
		valid = r ~= nil and r.userId == userId and os.clock() - r.at <= Config.Mog.ReportWindowSeconds
	end
	if not valid then
		return
	end
	if #MogService.reports >= 200 then
		table.remove(MogService.reports, 1)
	end
	table.insert(MogService.reports, { reporter = player.UserId, reported = userId, reason = reason, at = os.time() })
	warn(("[Mog] report: %d reported %d (%s)"):format(player.UserId, userId, reason))
	reportedBy[player] = reportedBy[player] or {}
	reportedBy[player][userId] = true -- no more mogs between them this visit
	notice(player, "Thanks. We got your report, and you won't be matched with them.")
end

local function onRemoving(player: Player)
	local m = matchOf[player]
	if m then
		forfeit(m, m.byId[player.UserId])
	end
	for _, id in flow:clearPlayer(player.UserId) do
		endChallenge(id, id)
	end
	blockedBy[player] = nil
	reportedBy[player] = nil
	matchOf[player] = nil
	recent[player] = nil
end

-- NPC opponents --------------------------------------------------------------
-- A practice bot (Studio only) and the NPC regulars (RegularService) share one
-- seam: an NPC part has an id below zero and no player; `chooser(history, rules)`
-- returns its move and whether it spends its signature. The history is only the
-- reads already played, so an NPC can be read but never cheats (a regular's
-- chooser never sees the current pick; only the Studio practice bot does).

-- The reads played so far as the NPC saw them, oldest first.
local function historyFor(m: any, npcId: number, playerId: number): { any }
	local out = {}
	for _, r in m.rules.history do
		local mine, theirs = r.picks[npcId], r.picks[playerId]
		table.insert(out, {
			mine = mine and mine.move,
			theirs = theirs and theirs.move,
			won = if r.winner == nil then nil else r.winner == npcId,
		})
	end
	return out
end

local function runNpc(m: any, player: Player, npc: any, chooser: (any, any) -> (string, boolean?), delayMin: number, delayMax: number)
	task.spawn(function()
		local rng = Random.new()
		while not m.ended do
			if m.rules.phase == "picking" and not m.rules.picks[npc.id] then
				-- A moment to think, like a person; never past the pick window.
				task.wait(delayMin + rng:NextNumber() * (delayMax - delayMin))
				if m.ended then
					return
				end
				if m.rules.phase == "picking" and not m.rules.picks[npc.id] then
					-- Only the Studio practice bot is handed the rules (its dev cheat reads the live pick).
					local move, signature = chooser(historyFor(m, npc.id, player.UserId), if npc.bot then m.rules else nil)
					local ok = m.rules:commit(npc.id, move, signature == true, os.clock())
					if ok then
						send(m.parts[1], { kind = "opponentPicked" })
					end
				end
			end
			task.wait(0.1)
		end
	end)
end

local function startNpc(player: Player, npc: any, chooser: (any, any) -> (string, boolean?), delayMin: number, delayMax: number): boolean
	if matchOf[player] or not flow:begin(player.UserId, npc.id) then
		return false
	end
	local m = startMatch(partFor(player), npc)
	runNpc(m, player, npc, chooser, delayMin, delayMax)
	return true
end

-- Studio only: a practice opponent, so a one-client playtest can run a whole
-- mog. `mode` is "win" or "lose" (the bot counters or loses to the player's
-- pick, read straight from the rules: a dev cheat) or "random".
function MogService.startPractice(player: Player, mode: string?)
	assert(RunService:IsStudio(), "practice mogs are Studio only")
	local rng = Random.new()
	local bot = { id = -1, name = "Practice Bot", bot = true }
	return startNpc(player, bot, function(_, rules)
		local theirs = rules.picks[player.UserId]
		local pick = MogMoves.Order[rng:NextInteger(1, 3)]
		if theirs and mode == "lose" then
			pick = MogMoves.Moves[theirs.move].beats
		elseif theirs and mode == "win" then
			for _, id in MogMoves.Order do
				if MogMoves.beats(id, theirs.move) then
					pick = id
				end
			end
		end
		return pick, false
	end, 0.4, 1.6)
end

-- A mog against an NPC regular (docs/arcade-plan.md section 3c). The player
-- asked for it (one tap on the regular), which is the opt-in; the regular
-- always accepts. Returns true, or false and a reason for the player.
function MogService.startRegular(player: Player, regular: any, character: Model): (boolean, string?)
	if matchOf[player] then
		return false, NOTICE.Busy
	end
	if player:GetAttribute("InGame") or (busyCheck ~= nil and busyCheck(player)) then
		return false, NOTICE.Busy
	end
	if flow:isBusy(regular.id) then
		return false, NOTICE.TargetBusy
	end
	if not flow:allow(player.UserId, "regular", Config.Regulars.ChallengeGapSeconds, os.clock()) then
		return false, NOTICE.Gap
	end
	local rng = Random.new()
	local npc = { id = regular.id, name = regular.name, character = character, regular = regular }
	local started = startNpc(player, npc, function(history)
		return RegularRules.choose(regular, history, rng)
	end, Config.Regulars.PickDelayMin, Config.Regulars.PickDelayMax)
	if not started then
		return false, NOTICE.Busy
	end
	return true
end

-- A tournament match (TournamentService): both sides are in the bracket, which
-- they joined or are regulars. Each spec is { player = Player } or { regular =
-- <Regulars entry>, character = <its rig> }; two regulars are settled by
-- TournamentRules.simulate instead. `onDone(winnerId, drawn)` runs once when the
-- mog ends. Returns the match handle, or nil and why ("busy" | "npc").
function MogService.startTournament(specA: any, specB: any, onDone: (number?, boolean?) -> ()): (any?, string?)
	local function partOf(spec: any): any
		if spec.player then
			return partFor(spec.player)
		end
		return { id = spec.regular.id, name = spec.regular.name, character = spec.character, regular = spec.regular }
	end
	local a, b = partOf(specA), partOf(specB)
	if a.regular and b.regular then
		return nil, "npc"
	end
	if b.player and not a.player then
		a, b = b, a -- the player first, like startNpc
	end
	for _, part in { a, b } do
		if part.player and (matchOf[part.player] or part.player:GetAttribute("InGame")) then
			return nil, "busy"
		end
	end
	if not flow:begin(a.id, b.id) then
		return nil, "busy"
	end
	local m = startMatch(a, b, { tournament = true, onDone = onDone })
	if b.regular then
		local rng = Random.new()
		runNpc(m, a.player, b, function(history)
			return RegularRules.choose(b.regular, history, rng)
		end, Config.Regulars.PickDelayMin, Config.Regulars.PickDelayMax)
	end
	return m
end

-- Ends a tournament match that ran too long (a draw; the bracket has settled it already).
function MogService.abort(m: any)
	if m and not m.concluded then
		m.ended = true
		conclude(m, nil, true, true, nil)
	end
end

-- A player backs out of the tournament: a bracket match they are in ends (they forfeit); a
-- casual mog or challenge that has nothing to do with the bracket is left alone.
function MogService.leaveMatch(player: Player)
	local m = matchOf[player]
	if m and m.tournament then
		forfeit(m, m.byId[player.UserId])
	end
end

-- Withdraws any challenge waiting for this player, or sent by them (signing up for a bracket).
function MogService.clearChallenges(player: Player)
	local to = flow:cancel(player.UserId)
	if to then
		endChallenge(player.UserId, to)
	end
	local from = flow:incomingFrom(player.UserId)
	if from then
		flow:cancel(from)
		endChallenge(from, player.UserId, "No mog this time.")
	end
end

-- True for a pair that can't be matched: a block either way, or a report this visit.
function MogService.isBlockedPair(a: Player, b: Player): boolean
	return isBlockedPair(a, b)
end

-- TournamentService: a player signed up for the bracket isn't free for a casual challenge.
function MogService.setBusyCheck(check: (Player) -> boolean)
	busyCheck = check
end

-- Is this player free to play now? (Not mid-mog, not at a cabinet.)
function MogService.isFree(player: Player): boolean
	return matchOf[player] == nil and player:GetAttribute("InGame") ~= true
end

-- RegularService registers how a tap on a regular (or the rematch button, which
-- challenges the regular's negative id) is handled.
function MogService.setRegularHandler(handler: (Player, number) -> ())
	regularHandler = handler
end

function MogService.isBusy(id: number): boolean
	return flow:isBusy(id)
end

-- The two floor marks of the challenge pad (Vector3, contestant 1 then 2), found by
-- their Contestant attribute so a rebuilt arena still works; nil if there is no pad.
function MogService.padMarks(): { Vector3 }?
	local arena = workspace:FindFirstChild("MogArena", true)
	local pad = arena and arena:FindFirstChild("ChallengePad")
	if not pad then
		return nil
	end
	local marks = {}
	for _, child in pad:GetChildren() do
		local n = child:GetAttribute("Contestant")
		if n and child:IsA("BasePart") then
			marks[n] = child.Position + Vector3.new(0, Config.MogCutscene.MarkTopOffset, 0)
		end
	end
	if marks[1] and marks[2] then
		return marks
	end
	return nil
end

function MogService.matchOf(player: Player): any?
	return matchOf[player]
end

function MogService.activeClones(): number
	return activeClones
end

function MogService.start()
	Net.event("MogChallenge").OnServerEvent:Connect(onChallenge)
	Net.event("MogRespond").OnServerEvent:Connect(onRespond)
	Net.event("MogPick").OnServerEvent:Connect(onPick)
	Net.event("MogLeave").OnServerEvent:Connect(leave)
	Net.event("MogReport").OnServerEvent:Connect(onReport)
	Net.event("MogSetting").OnServerEvent:Connect(onSetting)
	Net.event("MogSlot").OnServerEvent:Connect(onSlot)
	Net.event("MogBlocked").OnServerEvent:Connect(onBlocked)
	Players.PlayerRemoving:Connect(onRemoving)
	task.spawn(function()
		while true do
			task.wait(1)
			local now = os.clock()
			for _, e in flow:expire(now) do
				endChallenge(e.from, e.to, "No answer.")
			end
			flow:prune(now)
			for key, entry in friendCache do
				if now - entry.at > Config.Mog.FriendCacheSeconds then
					friendCache[key] = nil
				end
			end
		end
	end)
end

return MogService
