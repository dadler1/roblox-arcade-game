--!nonstrict
-- The server side of a mog (docs/arcade-plan.md section 3d): challenges and
-- accepts, the best-of-3 reads, the simultaneous reveal, the cartoon cannon and
-- the end of the mog. The rules are in MogFlow (who may challenge whom) and
-- MogRules (the match); this wires them to players, remotes and characters.
--
-- The mog is a directed cutscene (docs/mog-cutscene.md): MogTimeline decides when
-- each beat happens, every message carries server times (GetServerTimeNow) so both
-- contestants and nearby spectators cut together, and a casual mog is played in a
-- private aura ring far from the venue (docs/cards/aura-private-arena.md; src/server/AuraRooms): the arena
-- plays only a tournament. Accepting moves both players to a ring (a stand-in idles where each stood; all
-- rings busy: the mog is not started; rings switched off: the in-place layout, where nobody is moved), and
-- every way out (Done, leave, forfeit, death, respawn, disconnect, report, timeout) puts them back.
--
-- Policy conditions (docs/review-policy-mog.md) kept here:
--  * Opt-in every time: a challenge waits for an explicit accept; Duels off;
--    the Roblox block list (reported by the client) and anyone reported.
--  * Picks are held in MogRules and revealed together; a pick outside the
--    window is rejected; every remote is type-checked and throttled.
--  * The loser's stunt double is a server clone launched from a cartoon cannon (no
--    damage, no impact effects); clones are capped (MogRules.canSpawnClone) and a
--    confetti pop shows instead at the cap. A real avatar is never flung or
--    ragdolled: the only thing done to it is the consented move onto the pad and
--    back (a placement with the velocity cleared).
--  * A report ends the mog with no result for either player, and no cannon.
--  * MogShow (spectators) carries only public facts; a pick never reaches it before
--    the reveal plays (MogTimeline.showMessage).
--  * Only preset lines (MogMoves.Callouts); no free text; no tallies are kept,
--    shown or saved; nothing pays tickets.
--
-- Timing Clash (R-0043, docs/cards/aura-timing-clash-spec.md; behind Config.AuraClash.Enabled, off until P7): the reads are
-- replaced by best-of-3 rounds. The mode is fixed when a match starts (m.clash is a ClashRules match, m.rules is nil; with
-- the flag off m.rules is the old MogRules match and none of the clash code runs). The server decides every round from its
-- own clock:
--  * A round opens at server time `now`; the sweep starts GetReadySeconds later (`S`) and the window runs StopWindowSeconds
--    from there. The meter's phase comes only from `S`. Each human's ping is sampled at the open and again as a stop arrives
--    (Player:GetNetworkPing, server-measured); the compensation is half the lower of the two.
--  * MogPick carries only the round number. onPick/onStop read that one number and nothing else from the client; the stop
--    time is the server's receive time minus ClashRules.compensation(ping), never a client time, position or score.
--  * Stops are hidden: a player is told `stopped` for their own lock, and `opponentStopped` only once they have locked
--    themselves (or when the round closes), so the lamp cannot say where the other stopped. Both stops are revealed
--    together in `roundResult`. Spectators get only the opening and the result (no locks).
--  * Leave is a forfeit, a report is no result, a late/early/duplicate/wrong-round/forged stop is rejected by ClashRules.
-- Everything after the last round (cannon, ledger, take, rematch) is the same `conclude` the old reads used.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local ClashRules = require(Shared.ClashRules)
local Config = require(Shared.Config)
local MogMoves = require(Shared.MogMoves)
local MogTimeline = require(Shared.MogTimeline)
local Net = require(Shared.Net)
local Analytics = require(script.Parent.Analytics)
local AuraService = require(script.Parent.AuraService)
local DataService = require(script.Parent.DataService)
local QuestService = require(script.Parent.QuestService)
local MogFlow = require(script.Parent.MogFlow)
local MogPlacement = require(script.Parent.MogPlacement)
local AuraRooms = require(script.Parent.AuraRooms)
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
local roomMatch: { [number]: any } = {} -- ring index -> the battle holding it (a rematch replaces it)
local seenIntro: { [number]: boolean } = {} -- who has watched the full intro this server session
local pendingReturn: { [Player]: { cf: CFrame, expires: number } } = {} -- a player who died or reset in a mog, to put back on spawn
local startMatch: any, runNpc: any, timeoutMatch: any -- defined below (a rematch starts a match from inside the end of one)
local CS = Config.MogCutscene

-- Timing Clash counters (log only, no behaviour): the PO reads `MogService.clashStats()` to decide whether
-- MaxCompensationSeconds should rise (economy report: raise 0.12 to 0.15 if over 5 percent of samples are clamped).
local clashStats = {
	rounds = 0, -- rounds opened
	compSamples = 0, -- ping samples taken (one per human per round)
	compClamped = 0, -- samples where half the ping was over MaxCompensationSeconds
	stops = 0, -- stops accepted
	rejected = {} :: { [string]: number }, -- by reason: TooEarly, TooLate, Already, NoRound, BadTime, NotPlayer, Dropped (bad payload)
}

-- Reports are kept for review; there is no tally per player.
MogService.reports = {} :: { { reporter: number, reported: number, reason: string, at: number } }

local NOTICE = {
	Unavailable = "They can't have an aura battle right now.",
	Busy = "Finish what you're doing first.",
	TargetBusy = "They're busy right now.",
	NotFriends = "Aura battles are with friends for now.",
	Gap = "One moment before the next challenge.",
	RateLimit = "That's a lot of challenges. Try again in a bit.",
	Pending = "You already have a challenge going.",
	TargetPending = "They already have a challenge waiting.",
	YouDuelsOff = "Turn Duels on to challenge someone.",
	RingsFull = "All aura rings busy. Try again soon!",
}

-- The rules and the loop run on os.clock; messages carry server time, so every client schedules
-- the same beat against its own GetServerTimeNow.
local function stamp(clockTime: number): number
	return clockTime + (workspace:GetServerTimeNow() - os.clock())
end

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

-- The same answer without ever yielding: only a friendship asked for within FriendCacheSeconds counts, so a verdict that has
-- to be made in one step (the end of a battle) never waits on the web, and an unknown one fails closed.
local function friendsCached(a: Player, b: Player): boolean
	if RunService:IsStudio() and Config.Mog.StudioSkipsFriendsOnly then
		return true
	end
	local cached = friendCache[math.min(a.UserId, b.UserId) .. ":" .. math.max(a.UserId, b.UserId)]
	return cached ~= nil and cached.value and os.clock() - cached.at <= Config.Mog.FriendCacheSeconds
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

-- Layout, the warp and the way back ---------------------------------------------------

-- A character in shape to be moved: alive, with a humanoid and a root. The practice bot has no body.
local function bodyReady(part: any): boolean
	if part.bot then
		return true
	end
	local character = characterOf(part)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return character ~= nil and humanoid ~= nil and humanoid.Health > 0 and character:FindFirstChild("HumanoidRootPart") ~= nil
end

local function rootOf(part: any): BasePart?
	local character = characterOf(part)
	return character and character:FindFirstChild("HumanoidRootPart")
end

-- The two floor marks facing each other, as CFrames.
local function faceMarks(p1: Vector3, p2: Vector3): { CFrame }
	return {
		CFrame.lookAt(p1, Vector3.new(p2.X, p1.Y, p2.Z)),
		CFrame.lookAt(p2, Vector3.new(p1.X, p2.Y, p1.Z)),
	}
end

-- The floor under a standing avatar.
local function floorUnder(part: any, root: BasePart): Vector3
	local character = characterOf(part)
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local lift = (if humanoid then humanoid.HipHeight else 2) + root.Size.Y / 2
	return Vector3.new(root.Position.X, root.Position.Y - lift, root.Position.Z)
end

-- Where each of the two stands now, for a mog played in place. A rig-less opponent (the
-- practice bot) gets a mark in front of the player.
local function inPlaceMarks(a: any, b: any): { CFrame }
	local ra, rb = rootOf(a), rootOf(b)
	local pa = if ra then floorUnder(a, ra) else nil
	local pb = if rb then floorUnder(b, rb) else nil
	if pa and not pb then
		pb = MogPlacement.spotAhead(pa, (ra :: BasePart).CFrame.LookVector, CS.PracticeBotDistance)
	elseif pb and not pa then
		pa = MogPlacement.spotAhead(pb, (rb :: BasePart).CFrame.LookVector, CS.PracticeBotDistance)
	elseif not pa or not pb then
		pa, pb = Vector3.new(-3, 0, 0), Vector3.new(3, 0, 0)
	end
	return faceMarks(pa, MogPlacement.separate(pa, pb, 1))
end

-- Rings are on but every one is held by a battle: a casual mog cannot start (nobody is moved).
local function ringsFull(): boolean
	return CS.WarpEnabled and AuraRooms.enabled() and AuraRooms.full()
end

-- Decides where a casual mog is played. A private ring if one is free and both are in shape to be moved;
-- otherwise right where they stand (the in-place layout, nobody is moved: rings switched off, or a body that
-- cannot be moved). Never the arena: only a tournament plays there. Returns the layout, the two marks (seat 1,
-- seat 2) as floor CFrames and the ring's index.
local function chooseLayout(m: any, a: any, b: any): (string, { CFrame }, number?)
	local layout = MogPlacement.layout({
		warp = CS.WarpEnabled,
		rooms = AuraRooms.enabled(),
		roomFree = not AuraRooms.full(),
		ready = { bodyReady(a), bodyReady(b) },
	})
	if layout == "room" then
		local index, marks = AuraRooms.claim(m, function(ringIndex)
			local current = roomMatch[ringIndex]
			if current then
				timeoutMatch(current)
			end
		end)
		if index and marks then
			roomMatch[index] = m
			return "room", faceMarks(marks[1], marks[2]), index
		end
	end
	return "inPlace", inPlaceMarks(a, b), nil
end

-- Waits for the pad to stream in around a player before they are moved there.
local function streamPad(m: any)
	if not workspace.StreamingEnabled then
		return
	end
	local waiting = 0
	for i, part in m.parts do
		if part.player then
			waiting += 1
			task.spawn(function()
				pcall(function()
					part.player:RequestStreamAroundAsync(m.marks[i].Position, CS.StreamTimeoutSeconds)
				end)
				waiting -= 1
			end)
		end
	end
	local deadline = os.clock() + CS.StreamTimeoutSeconds + 0.5
	while waiting > 0 and os.clock() < deadline do
		task.wait(0.05)
	end
end

-- Puts one contestant a few studs behind their mark, facing the other, and notes where they
-- were. The client walks them onto the mark. Never flings: it is a move to a standing spot
-- with the velocity cleared, and a seated avatar is stood up first.
local function placeOnMark(m: any, part: any, i: number)
	if m.layout == "room" and not part.player then
		return -- a regular never leaves the arcade: its ring clone is placed by placeRig
	end
	local character = characterOf(part)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	part.returnCF = character:GetPivot()
	if m.layout == "room" and part.player then
		-- The stand-in is made in this same step, at the spot they leave from (a seated player steps out in front of the seat).
		part.returnCF = AuraRooms.depart(part.player, character)
	end
	local lift = (if humanoid then humanoid.HipHeight else 2) + root.Size.Y / 2
	local at, facing = MogPlacement.standAt(m.marks[i].Position, m.marks[3 - i].Position, lift, CS.WarpBehindStuds)
	if m.layout == "room" then
		AuraRooms.standUp(character) -- out of the seat, weld and all, before a 6,000-stud move
	elseif humanoid and humanoid.Sit then
		humanoid.Sit = false
	end
	character:PivotTo(CFrame.lookAt(at, facing))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	if m.layout == "room" and part.player then
		AuraRooms.followPet(part.player, character:GetPivot())
		if not Config.AuraClash.Enabled then
			-- the one beat line on the way in (nothing on the way back). The Timing Clash has none: this toast sat across the middle of
			-- the screen over the left avatar's hat for the whole entrance, and the overlay's plaques and round pill say it already.
			notice(part.player, "Aura battle!")
		end
	end
end

-- A regular does not leave the arcade: its rig keeps idling there (facing the stand-in) and a still clone of it
-- takes its mark in the ring. Returns false when the clone could not be made.
local function placeRig(m: any, part: any, i: number): boolean
	if part.player or not part.regular or not part.character or not m.room then
		return true
	end
	local clone = AuraRooms.cloneRig(m.room, part.character, m.marks[i].Position, m.marks[3 - i].Position)
	if not clone then
		return false
	end
	part.character = clone
	return true
end

-- Takes a contestant back to where they accepted. If their avatar is gone or dead (they died,
-- reset or are leaving) the spot waits for their next spawn.
local function warpBack(m: any, part: any, reason: string)
	local cf = part.returnCF
	part.returnCF = nil
	local character = characterOf(part)
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local bodyOk = root ~= nil and (humanoid == nil or humanoid.Health > 0)
	local plan = MogPlacement.returnPlan(m.layout, reason, cf ~= nil, bodyOk)
	if plan == "back" then
		character:PivotTo(cf)
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		if m.layout == "room" and part.player then
			AuraRooms.followPet(part.player, cf)
			AuraRooms.arrive(part.player) -- the stand-in goes in the same step the avatar lands
		end
	elseif plan == "onSpawn" and part.player and part.player.Parent then
		pendingReturn[part.player] = { cf = cf, expires = os.clock() + CS.ReturnPendingSeconds }
	end
end

-- Spectators -----------------------------------------------------------------------------

-- The public MogShow broadcast: players near the pair see what the server shows (names, the
-- read, who has locked in, and the moves only from the moment they play). MogTimeline builds
-- the payload from a whitelist, so a pick cannot ride along early. Blocked pairs get nothing.
local function spectate(m: any, stage: string, extra: { [string]: any }?, at: number?)
	if not m.tournament then
		return -- only a tournament is watched; a casual battle is private, in a ring or (rings off) in place: no crowd cheer, show dim or mirror
	end
	local facts: { [string]: any } = { matchId = m.id, layout = m.layout, marks = m.marks, names = { m.parts[1].name, m.parts[2].name } }
	if extra then
		for k, v in extra do
			facts[k] = v
		end
	end
	local message = MogTimeline.showMessage(stage, facts, at or workspace:GetServerTimeNow())
	if not message then
		return
	end
	local centre = (m.marks[1].Position + m.marks[2].Position) / 2
	for _, other in Players:GetPlayers() do
		if not m.byId[other.UserId] then
			local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if root and MogTimeline.inRange((root.Position - centre).Magnitude) then
				local blocked = false
				for _, part in m.parts do
					if part.player and isBlockedPair(other, part.player) then
						blocked = true
					end
				end
				if not blocked then
					Net.event("MogShow"):FireClient(other, message)
				end
			end
		end
	end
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

-- Waits until the time `getTime()` gives has passed, or until `m[flag]` is set. The time may
-- move while we wait (a Skip pulls it in).
local function sleepUntil(m: any, flag: string, getTime: () -> number)
	while not m[flag] and os.clock() < getTime() do
		task.wait(math.clamp(getTime() - os.clock(), 0.01, 0.05))
	end
end

-- Everyone is out: the match is over for good and its books are closed.
local function finishMatch(m: any)
	if m.finished then
		return
	end
	m.finished = true
	for _, c in m.conns do
		c:Disconnect()
	end
	m.conns = {}
	if not m.handedOver then
		flow:finish(m.parts[1].id, m.parts[2].id)
		if m.room then
			roomMatch[m.room] = nil
			AuraRooms.release(m.room)
			m.room = nil
		end
		spectate(m, "closed")
	end
end

-- One contestant leaves the cutscene: back to where they accepted (unless they walked to a
-- cabinet themselves), and the client is told to hand everything back.
local function exitPart(m: any, part: any, reason: string)
	if part.exited then
		return
	end
	part.exited = true
	if part.player and matchOf[part.player] == m then
		matchOf[part.player] = nil
	end
	if m.layout == "room" and part.player and part.returnCF and part.player.Parent then
		AuraRooms.streamHome(part.player, part.returnCF) -- waits (a second at most) for the way home to stream in
	end
	-- "ingame": they sat down at a cabinet themselves, so they stay there. A failure here must not strand the ring: the
	-- match still finishes (the ring is freed) and the AuraRooms sweep brings a player left in a ring home.
	local returned, why = pcall(warpBack, m, part, reason)
	if not returned then
		warn("[MogService] could not send a contestant home:", why)
	end
	send(part, { kind = "exit", reason = reason })
	part.returned = true
	-- The match is over for good (and its ring freed) only when both are home: a player still waiting for the way
	-- home to stream in is still in the ring.
	if m.parts[1].returned and m.parts[2].returned then
		finishMatch(m)
	end
end

-- One contestant leaves while the match goes on (a leaver, or Done in the end window): in a ring the way home waits for
-- streaming, so it must not hold up the thread that is announcing the result.
local function exitAside(m: any, part: any, reason: string)
	if m.layout == "room" then
		task.spawn(exitPart, m, part, reason)
	else
		exitPart(m, part, reason)
	end
end

local function exitMatch(m: any, reason: string)
	for _, part in m.parts do
		if m.layout == "room" then
			-- Each player waits for their own way home to stream in: side by side, not one after the other.
			task.spawn(exitPart, m, part, reason)
		else
			exitPart(m, part, reason)
		end
	end
end

-- The rematch happens: the same two, the same marks, a short intro and no warp.
local function doRematch(m: any)
	if m.finished then
		return
	end
	-- Friends only, asked again: a rematch is a new battle that can take, and the take relies on a fresh answer (areFriends
	-- yields only when the answer is older than FriendCacheSeconds). Not friends any more, or unknown: the battle ends here.
	local pa, pb = m.parts[1].player, m.parts[2].player
	if pa and pb and not areFriends(pa, pb) then
		exitMatch(m, "end")
		return
	end
	if m.finished then
		return
	end
	m.handedOver = true
	for _, c in m.conns do
		c:Disconnect()
	end
	m.conns = {}
	m.finished = true
	local ring = m.room
	m.room = nil -- the new match owns the ring now
	local started, fresh = pcall(startMatch, m.parts[1], m.parts[2], { rematch = true, layout = m.layout, marks = m.marks, room = ring })
	if not started then
		-- The rematch could not start: nobody stays in the ring. The old match takes the ring back and sends everyone home.
		warn("[MogService] rematch failed to start:", fresh)
		m.room = ring
		m.finished = false
		m.handedOver = false
		exitMatch(m, "error")
		return
	end
	fresh.npc = m.npc
	if m.npc then
		runNpc(fresh, m.npc.player, m.npc.part, m.npc.chooser, m.npc.delayMin, m.npc.delayMax)
	end
end

-- After the result: the cannon, the winner moment and (casual) the rematch window, then everyone goes home.
local function runEnding(m: any)
	sleepUntil(m, "finished", function()
		return m.endsClock
	end)
	if m.finished then
		return
	end
	if not m.ending.rematchUntil or m.noRematch then
		exitMatch(m, "end")
		return
	end
	while not m.finished do
		local result = m.rematch:expire(os.clock())
		if m.noRematch or result == "declined" or result == "timeout" then
			break
		elseif result == "start" then
			doRematch(m)
			return
		end
		task.wait(0.05)
	end
	exitMatch(m, "end")
end

-- Aura for a finished casual battle (card aura-battles; AuraService does the maths). A no-contest, a tournament match, a
-- practice bot and a leaver before the first reveal pay nothing and take nothing. Between two players the take also needs
-- every server check to hold now, at the end: friends (the Studio skip is Studio only), no block or report between them,
-- and Battles off for neither. The checks can only say no, and none of them yields (the friendship is the one remembered
-- from the challenge, see friendsCached), so a leaver's profile is read and written in one step before its final save.
local function settleAura(m: any, winnerId: number?, drawn: boolean, forfeit: boolean, leaver: any?)
	local a, b = m.parts[1], m.parts[2]
	if a.bot or b.bot then
		return
	end
	-- A forfeit counts only when someone left after the first reveal; an abort or a fault (no leaver) pays nothing.
	if forfeit and (leaver == nil or (winnerId == nil and not drawn) or (if m.clash then m.clash.roundsPlayed else m.rules.readsPlayed) < 1) then
		return
	end
	local leaverId = if leaver then leaver.id else nil
	if a.regular or b.regular then
		local part, npc = if a.regular then b else a, if a.regular then a else b
		if part.player and leaverId ~= part.id then
			local outcome = if drawn or winnerId == nil then "draw" elseif winnerId == part.id then "win" else "loss"
			AuraService.settleRegular(part.player, npc.id, outcome)
		end
		return
	end
	local pairOk = friendsCached(a.player, b.player) and not isBlockedPair(a.player, b.player) and not duelsOff(a.player) and not duelsOff(b.player)
	local canTake = pairOk and winnerId ~= nil and not drawn
	AuraService.settlePlayers(a.player, b.player, if drawn then nil else winnerId, canTake, leaverId)
	-- Policy PA-2.4: the rematch pedestal says whether this pair's rematch could still move aura (either way: the loser may win
	-- the rematch). It follows `over` at once, long before the pedestals rise, and is read from the ledgers just settled.
	if m.ending and m.ending.rematchUntil and not m.noRematch then
		local takes = AuraService.rematchTakes(a.player, b.player, pairOk)
		if takes ~= nil then
			for _, part in m.parts do
				send(part, { kind = "rematchTake", takes = takes })
			end
		end
	end
end

local function conclude(m: any, winnerId: number?, drawn: boolean, forfeit: boolean, leaver: any?, startClock: number?, noResult: boolean?, why: string?)
	if m.concluded then
		return
	end
	m.concluded = true
	m.ended = true
	local from = startClock or os.clock()
	local lines = MogFlow.endLines(winnerId, nameOf(m))
	local winner = if winnerId then m.byId[winnerId] else nil
	local loser = if winner then opponentOf(m, winner) else nil

	-- Can the two play again? Casual only, and only if nobody left and both are still here.
	local rematchOffered = not noResult and not m.tournament and not forfeit and leaver == nil
	for _, part in m.parts do
		local present = part.bot or part.player and part.player.Parent ~= nil or part.regular ~= nil and characterOf(part) ~= nil
		if not present then
			rematchOffered = false
		end
	end
	local ending = MogTimeline.afterMatch(from, {
		winner = winner ~= nil,
		drawn = drawn,
		forfeit = forfeit,
		tournament = m.tournament,
		rematch = rematchOffered,
	})
	m.ending = ending
	m.endsClock = ending.endsAt
	m.rematch = MogTimeline.newRematchVote({ m.parts[1].id, m.parts[2].id }, MogTimeline.autoIds({ m.parts[1].id, m.parts[2].id }))
	if ending.rematchUntil then
		m.rematch:open(ending.rematchUntil)
	end
	m.skip:close()
	if not m.tournament and not noResult and not forfeit then
		m.skip:open("winner", ending.winnerAt, ending.endsAt)
	end

	for _, part in m.parts do
		if noResult then
			send(part, { kind = "closed", reason = why or "report" })
		elseif part ~= leaver then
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
				canRematch = rematchOffered,
				winnerSeat = if winner then (if m.parts[1] == winner then 1 else 2) else nil,
				cannonAt = if ending.cannonAt then stamp(ending.cannonAt) else nil,
				winnerAt = stamp(ending.winnerAt),
				endsAt = stamp(ending.endsAt),
				rematch = if rematchOffered then { open = true, untilAt = stamp(ending.rematchUntil) } else nil,
			})
			if part.player and not forfeit then
				-- The onboarding funnel; also ends the first-steps hint. Never lets analytics break the cleanup below.
				task.spawn(Analytics.step, part.player, "FirstMogFinished")
				-- The quest board (X2): a finished mog counts, against a regular too; two real players count as a game together.
				task.spawn(QuestService.onMog, part.player, if other.player ~= nil then 2 else 1)
			end
		else
			send(part, { kind = "closed" })
		end
		if part.player then
			recent[part.player] = { userId = opponentOf(m, part).id, at = os.clock() }
		end
	end
	if not noResult and not m.tournament then
		task.spawn(settleAura, m, winnerId, drawn, forfeit, leaver)
	end
	if not noResult then
		spectate(m, "over", {
			winnerSeat = if winner then (if m.parts[1] == winner then 1 else 2) else nil,
			drawn = drawn,
			cannonAt = if ending.cannonAt then stamp(ending.cannonAt) else nil,
			winnerAt = stamp(ending.winnerAt),
			endsAt = stamp(ending.endsAt),
		})
	end

	-- Whoever left is out at once. A tournament match and a report end everything now; otherwise
	-- the others stay for the winner moment and the rematch window.
	if leaver then
		exitAside(m, leaver, leaver.exitReason or "left")
	end
	if m.tournament or noResult then
		exitMatch(m, if noResult then (why or "report") else "end")
	end
	-- Ring battle: start streaming each player's home in now, so the way back is not a wait.
	if m.layout == "room" then
		for _, part in m.parts do
			if part.player and part.returnCF then
				AuraRooms.prefetch(part.player, part.returnCF)
			end
		end
	end

	-- A tournament match tells its bracket who took it (nil: a draw or an abort) and who walked out of it, if anyone.
	local onDone = m.onDone
	if onDone then
		m.onDone = nil
		task.spawn(onDone, winnerId, drawn, if leaver then leaver.id else nil)
	end

	-- The stage direction: the winner cheers; the loser is launched, then gets a friendly wave.
	-- A leaver owes nothing, a draw is just a wave and a report shows nothing at all.
	if not noResult then
		task.spawn(function()
			local function waitFor(untilClock: number)
				local seconds = untilClock - os.clock()
				if seconds > 0 then
					task.wait(seconds)
				end
				return not m.cancelled
			end
			if winner and loser then
				if forfeit then
					playAnimation(winner, MogMoves.VictoryAnimation)
				else
					if not waitFor(ending.cannonAt) then
						return
					end
					launchDouble(loser, winner)
					if not waitFor(ending.winnerAt) then
						return
					end
					playAnimation(winner, MogMoves.VictoryAnimation)
					playAnimation(loser, MogMoves.ConsolationAnimation)
				end
			elseif drawn then
				for _, part in m.parts do
					playAnimation(part, MogMoves.ConsolationAnimation)
				end
			end
		end)
	end
	if not m.tournament and not noResult then
		task.spawn(runEnding, m)
	end
end

-- A contestant leaves, dies, resets, disconnects or sits at a cabinet.
local function forfeit(m: any, part: any, reason: string?)
	if m.finished then
		return
	end
	if m.concluded then
		-- The result is in and the end is showing: leaving is Done, and the others go home too.
		m.noRematch = true
		exitAside(m, part, reason or "left")
		return
	end
	if m.ended then
		return
	end
	m.ended = true
	part.exitReason = reason or "left"
	local rules = m.clash or m.rules
	if rules.phase == "over" then
		-- The last read (or round) was decided and its reveal is still showing: the real
		-- result stands, whoever leaves now.
		conclude(m, rules.matchWinner, rules.drawn, true, part)
		return
	end
	local winnerId
	if m.clash then
		local result = m.clash:forfeit(part.id) -- no round is scored; the other side wins at once
		winnerId = if result then result.matchWinner else nil
	else
		winnerId = rules:forfeit(part.id)
	end
	conclude(m, winnerId, false, true, part)
end

-- A report ends the mog with no result for anyone, no cannon, and nobody "wins" by it.
local function endNoResult(m: any, why: string?)
	if m.finished then
		return
	end
	m.cancelled = true
	m.noRematch = true
	if m.concluded then
		exitMatch(m, why or "report")
		return
	end
	m.ended = true
	conclude(m, nil, false, true, nil, nil, true, why)
end

-- A ring battle that outlived Config.AuraRooms.MaxSessionSeconds ends with no result for either player and both go home.
timeoutMatch = function(m: any)
	if m.finished then
		return
	end
	m.cancelled = true
	m.noRematch = true
	if m.concluded then
		exitMatch(m, "timeout")
		return
	end
	m.ended = true
	conclude(m, nil, false, true, nil, nil, true, "timeout")
end

local function reveal(m: any, result: any, plan: any)
	local lines = MogFlow.readLines(result, nameOf(m))
	local picks = {}
	local moves = {}
	for i, part in m.parts do
		local pick = result.picks[part.id]
		if pick then
			picks[i] = { userId = part.id, move = pick.move, signature = pick.signature, line = lines.moves[part.id] }
			moves[i] = pick.move
		else
			picks[i] = { userId = part.id, missed = true }
			moves[i] = ""
		end
	end
	local winnerSeat = nil
	if result.winner ~= nil then
		winnerSeat = if m.parts[1].id == result.winner then 1 else 2
	end
	local wins = { [1] = result.wins[m.parts[1].id], [2] = result.wins[m.parts[2].id] }
	local ending = nil
	if result.matchOver then
		ending = MogTimeline.afterMatch(plan.reactionEndsAt, {
			winner = result.matchWinner ~= nil,
			drawn = result.drawn,
			tournament = m.tournament,
			rematch = not m.tournament,
		})
	end
	local message = {
		kind = "reveal",
		read = result.read,
		picks = picks,
		effect = lines.effect,
		won = lines.won,
		winner = result.winner,
		wins = wins,
		seconds = Config.Mog.RevealSeconds,
		-- The cutscene's schedule, in server time.
		moves = moves,
		reason = result.reason,
		winnerSeat = winnerSeat,
		showAt = stamp(plan.showAt),
		keyAt = stamp(plan.keyAt),
		clashAt = if plan.clashAt then stamp(plan.clashAt) else nil,
		reactionAt = stamp(plan.reactionAt),
		reactionEndsAt = stamp(plan.reactionEndsAt),
		nextAt = if plan.nextOpensAt then stamp(plan.nextOpensAt) else nil,
		matchOver = result.matchOver,
		cannonAt = if ending and ending.cannonAt then stamp(ending.cannonAt) else nil,
		winnerAt = if ending then stamp(ending.winnerAt) else nil,
		endsAt = if ending then stamp(ending.endsAt) else nil,
	}
	for _, part in m.parts do
		send(part, message)
	end
	-- The moves play when the reveal shows (the server starts them, so spectators see them
	-- through replication); the spectator broadcast goes out then too, never before.
	local showClock = plan.showAt
	task.delay(math.max(0, showClock - os.clock()), function()
		if m.finished or m.cancelled or m.ended then
			return
		end
		for _, part in m.parts do
			local pick = result.picks[part.id]
			if pick then
				playAnimation(part, animationOf(part, pick.move, pick.signature))
			end
		end
		spectate(m, "reveal", {
			read = result.read,
			wins = wins,
			moves = moves,
			reason = result.reason,
			effect = lines.effect,
			winnerSeat = winnerSeat,
			showAt = stamp(showClock),
			nextAt = if plan.nextOpensAt then stamp(plan.nextOpensAt) else nil,
		}, stamp(showClock))
	end)
end

local function readyFlags(m: any): { boolean }
	return { m.rules.picks[m.parts[1].id] ~= nil, m.rules.picks[m.parts[2].id] ~= nil }
end

local function openRead(m: any, window: any)
	local rules = m.rules
	rules:openRead(window.opensAt)
	m.window = window
	m.bothPickedAt = nil
	m.closeAt = nil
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
			opensAt = stamp(window.opensAt),
			closesAt = stamp(window.closesAt),
		})
	end
	local view = rules:view(m.parts[1].id)
	spectate(m, "read", {
		read = view.read,
		wins = { rules.wins[m.parts[1].id], rules.wins[m.parts[2].id] },
		ready = readyFlags(m),
		opensAt = stamp(window.opensAt),
		closesAt = stamp(window.closesAt),
	})
end

-- A pick landed: tell the spectators who is ready, and if that makes both, close the read soon.
local function afterCommit(m: any)
	local a, b = m.parts[1], m.parts[2]
	local view = m.rules:view(a.id)
	spectate(m, "read", {
		read = view.read,
		wins = { m.rules.wins[a.id], m.rules.wins[b.id] },
		ready = readyFlags(m),
		opensAt = stamp(m.window.opensAt),
		closesAt = stamp(m.window.closesAt),
	})
	if m.rules.picks[a.id] and m.rules.picks[b.id] and not m.closeAt then
		m.bothPickedAt = os.clock()
		m.closeAt = MogTimeline.earlyClose(m.window, m.bothPickedAt)
		for _, part in m.parts do
			send(part, { kind = "closing", read = view.read, closesAt = stamp(m.closeAt) })
		end
	end
end

-- The opening of a match (the old reads and the clash share it): the warp, the intro and Skip. Returns the clock time the
-- first read or round opens, or nil if the match ended on the way.
local function runOpening(m: any): number?
	-- On the pad the warp happens behind the fade, a moment into the first beat.
	if MogTimeline.warps(m.layout) and m.intro.warpSeconds > 0 then
		streamPad(m)
		sleepUntil(m, "ended", function()
			return m.startClock + CS.WarpFadeSeconds
		end)
		if m.ended then
			return nil
		end
		for i, part in m.parts do
			placeOnMark(m, part, i)
			if not placeRig(m, part, i) then
				warn("[MogService] could not clone the regular's rig into the ring; ending the mog")
				endNoResult(m, "error")
				return nil
			end
		end
	end
	-- The intro can be cut short by both players pressing Skip.
	sleepUntil(m, "ended", function()
		return m.introEndsClock
	end)
	if m.ended then
		return nil
	end
	m.skip:close()
	return m.introEndsClock + (if m.intro.kind == "none" then CS.FirstReadDelaySeconds else CS.PickSetupSeconds)
end

local function runLoop(m: any)
	local rules = m.rules
	local opens = runOpening(m)
	if not opens then
		return
	end
	while not m.ended do
		sleepUntil(m, "ended", function()
			return opens
		end)
		if m.ended then
			return
		end
		local window = MogTimeline.window(opens)
		openRead(m, window)
		-- The read closes when the window runs out, or a moment after both have picked.
		while not m.ended do
			local t = os.clock()
			if m.closeAt then
				if t >= m.closeAt then
					break
				end
			elseif t > rules:closesAt() then
				break
			end
			-- Poll for a pick that closes the read early, but never sleep past the deadline: the reveal goes out as the
			-- read resolves, so a fixed 30 ms nap here would delay it by up to 30 ms on top of the network.
			task.wait(math.clamp((m.closeAt or rules:closesAt()) - t, 0.005, 0.03))
		end
		if m.ended then
			return
		end
		local resolveAt = m.closeAt or window.resolveAt
		local result = rules:resolve(os.clock(), function(info)
			return MogFlow.flourishWinner(m.seed, info.read, info.players)
		end)
		local plan = MogTimeline.afterResolve(resolveAt, result.reason, result.matchOver)
		reveal(m, result, plan)
		sleepUntil(m, "ended", function()
			return plan.reactionEndsAt
		end)
		if m.ended then
			return
		end
		if result.matchOver then
			conclude(m, result.matchWinner, result.drawn, false, nil, plan.reactionEndsAt)
			return
		end
		opens = plan.nextOpensAt
	end
end

-- Timing Clash ---------------------------------------------------------------------------------

-- The server-measured ping of a player in SECONDS (Player:GetNetworkPing; R-0043 P7 read 0.0002 to 0.0005 in a Studio playtest on a local
-- server, i.e. 0.2 to 0.5 ms as seconds, where milliseconds would be under a microsecond; the Roblox docs say seconds too), or nil if it is not a finite number.
local function samplePing(player: Player): number?
	local ok, ping = pcall(function()
		return player:GetNetworkPing()
	end)
	if ok and type(ping) == "number" and ping == ping and ping ~= math.huge and ping ~= -math.huge then
		return ping
	end
	return nil
end

-- The latency compensation for a stop: half the LOWER of the ping sampled when the round opened and the ping sampled as the
-- stop arrives (clamped by ClashRules.compensation). A player who lag-spikes at the open and then plays on a clean line is
-- not given the spike's compensation for every stop (it would shift the stops about 0.12 s early); the cost is that a
-- spike at the stop itself is not made up for either. Both numbers are the server's own measurements.
local function stopCompensation(m: any, player: Player): number
	local best = samplePing(player)
	local opened = if m.pingOpen then m.pingOpen[player.UserId] else nil
	if opened ~= nil and (best == nil or opened < best) then
		best = opened
	end
	return ClashRules.compensation(best)
end

-- Each player is shown the other's lock lamp only once they have locked themselves, so the instant it lights cannot tell
-- them where the other stopped (Daniel's lock-lamp rule). Called after every stop and, with `closing`, when the round closes
-- (a player who never locked is shown the other's lock then, just before the result).
local function lightLamps(m: any, closing: boolean)
	local c = m.clash
	for _, part in m.parts do
		local other = opponentOf(m, part)
		if not m.lamp[part.id] and c:hasStopped(other.id) and (closing or c:hasStopped(part.id)) then
			m.lamp[part.id] = true
			local closesAt = if closing then os.clock() else MogTimeline.clashCloseAt(m.sweepAt, m.bothStoppedAt)
			send(part, { kind = "opponentStopped", round = c.round, closesAt = stamp(closesAt) })
		end
	end
end

-- A stop from a human or an NPC for the open round. `now` is the server's own clock at receipt and `comp` the latency
-- compensation for this player (stopCompensation; an NPC's is 0): neither comes from a client. ClashRules rejects an early, late,
-- duplicate or wrong-round stop; the first stop stands.
local function commitStop(m: any, part: any, round: any, now: number, comp: number): (boolean, string)
	local c = m.clash
	local ok, reason = c:stop(part.id, round, now, comp)
	if not ok then
		clashStats.rejected[reason] = (clashStats.rejected[reason] or 0) + 1
		return false, reason
	end
	clashStats.stops += 1
	send(part, { kind = "stopped", round = c.round }) -- only the lock: never where
	if c:bothStopped() and m.bothStoppedAt == nil then
		m.bothStoppedAt = now
	end
	lightLamps(m, false)
	return true, "ok"
end

-- The NPC's stop for the round that just opened (P3): its time comes from RegularRules.stopPlan, seeded by the match, the round
-- and its id and decided now, before any human input, from its level alone (it never sees the human's stop). It is delivered at
-- that moment through commitStop and ClashRules:stop like a human's stop, with no latency compensation, so the same checks
-- (round, window, first stop stands) apply. A miss never stops.
local function scheduleNpcStop(m: any, round: number)
	local npc = m.npc
	if not npc or m.ended then
		return
	end
	local c = m.clash
	local part = npc.part
	local plan = RegularRules.stopPlan(
		RegularRules.levelOf(part.regular),
		c.halfPeriod,
		RegularRules.clashRng(npc.seed, round, part.id),
		part.regular and part.regular.bias
	)
	if plan.miss then
		return
	end
	local stopAt = m.sweepAt + plan.at
	task.delay(math.max(0, stopAt - os.clock()), function()
		if m.ended or m.cancelled or m.clash ~= c or c.round ~= round or c.phase ~= "sweep" then
			return
		end
		commitStop(m, part, round, stopAt, 0)
	end)
end

-- Opens the next round on the server's clock: samples each human's ping (kept for the compensation, see stopCompensation),
-- fixes the sweep start and tells both players and, in a tournament, the spectators.
local function openClashRound(m: any)
	local c = m.clash
	local cfg = Config.AuraClash
	local plan = MogTimeline.clashOpen(os.clock())
	m.pingOpen, m.lamp, m.bothStoppedAt = {}, {}, nil
	for _, part in m.parts do
		if part.player then
			local ping = samplePing(part.player) -- an NPC has no latency and no sample (its stop is committed with comp 0)
			m.pingOpen[part.id] = ping
			clashStats.compSamples += 1
			if ping ~= nil and ping / 2 > cfg.MaxCompensationSeconds then
				clashStats.compClamped += 1
			end
		end
	end
	local round = c:openRound(plan.sweepAt)
	clashStats.rounds += 1
	m.sweepAt = plan.sweepAt
	for _, part in m.parts do
		local other = opponentOf(m, part)
		send(part, {
			kind = "round",
			round = round,
			speedIndex = c.speedIndex,
			halfPeriod = c.halfPeriod,
			opensAt = stamp(plan.opensAt),
			sweepAt = stamp(plan.sweepAt),
			closesAt = stamp(plan.closesAt),
			mine = c.wins[part.id],
			theirs = c.wins[other.id],
			roundsToWin = cfg.RoundsToWin,
		})
	end
	scheduleNpcStop(m, round)
	spectate(m, "round", {
		round = round,
		wins = { c.wins[m.parts[1].id], c.wins[m.parts[2].id] },
		halfPeriod = c.halfPeriod,
		sweepAt = stamp(plan.sweepAt),
		closesAt = stamp(plan.closesAt),
	})
end

-- Both stops, revealed together. Seat arrays follow m.parts; a missing stop has no position (`false`).
local function revealClash(m: any, result: any, plan: any)
	local a, b = m.parts[1], m.parts[2]
	local function seats(map: { [any]: any }, missing: any): { any }
		local x, y = map[a.id], map[b.id]
		return { if x == nil then missing else x, if y == nil then missing else y }
	end
	local winnerSeat = nil
	if result.winner ~= nil then
		winnerSeat = if a.id == result.winner then 1 else 2
	end
	local wins = seats(result.wins, 0)
	local ending = nil
	if result.matchOver then
		ending = MogTimeline.afterMatch(plan.revealEndsAt, {
			winner = result.matchWinner ~= nil,
			drawn = result.drawn,
			tournament = m.tournament,
			rematch = not m.tournament,
		})
	end
	local message = {
		kind = "roundResult",
		round = result.round,
		speedIndex = result.speedIndex,
		halfPeriod = result.halfPeriod,
		reason = result.reason, -- "closer" | "wash"
		winner = result.winner,
		winnerSeat = winnerSeat,
		offs = seats(result.offs, Config.AuraClash.MissedOff),
		positions = seats(result.xs, false),
		missed = seats(result.missed, true),
		perfect = seats(result.perfect, false),
		wins = wins,
		seconds = Config.AuraClash.RevealSeconds,
		showAt = stamp(plan.showAt),
		revealEndsAt = stamp(plan.revealEndsAt),
		nextAt = if plan.nextOpensAt then stamp(plan.nextOpensAt) else nil,
		matchOver = result.matchOver,
		cannonAt = if ending and ending.cannonAt then stamp(ending.cannonAt) else nil,
		winnerAt = if ending then stamp(ending.winnerAt) else nil,
		endsAt = if ending then stamp(ending.endsAt) else nil,
	}
	for _, part in m.parts do
		send(part, message)
	end
	local showClock = plan.showAt
	task.delay(math.max(0, showClock - os.clock()), function()
		if m.finished or m.cancelled or m.ended then
			return -- someone left in the lead before the reveal: the spectators already have `over`
		end
		spectate(m, "roundResult", {
			round = result.round,
			wins = wins,
			halfPeriod = result.halfPeriod,
			winnerSeat = winnerSeat, -- nil with equal scores is a wash; no reason field rides along
			offs = message.offs,
			positions = message.positions,
			missed = message.missed,
			perfect = message.perfect,
			showAt = stamp(showClock),
			nextAt = message.nextAt,
		}, stamp(showClock))
	end)
end

-- When the open round closes: the window (plus the compensation grace) or a moment after both have stopped.
local function clashClosesClock(m: any): number
	return MogTimeline.clashCloseAt(m.sweepAt, m.bothStoppedAt)
end

local function runClashLoop(m: any)
	local c = m.clash
	local opens = runOpening(m)
	if not opens then
		return
	end
	while not m.ended do
		sleepUntil(m, "ended", function()
			return opens
		end)
		if m.ended then
			return
		end
		openClashRound(m)
		-- Poll for a stop that closes the round early, but never sleep past the close.
		while not m.ended and os.clock() < clashClosesClock(m) do
			task.wait(math.clamp(clashClosesClock(m) - os.clock(), 0.005, 0.03))
		end
		if m.ended then
			return
		end
		local resolveAt = clashClosesClock(m)
		lightLamps(m, true)
		local result = c:resolve()
		if not result then
			return -- the match was closed under us (a forfeit): nothing to reveal
		end
		local plan = MogTimeline.clashAfterResolve(resolveAt, result.matchOver)
		revealClash(m, result, plan)
		sleepUntil(m, "ended", function()
			return plan.revealEndsAt
		end)
		if m.ended then
			return
		end
		if result.matchOver then
			conclude(m, result.matchWinner, result.drawn, false, nil, plan.revealEndsAt)
			return
		end
		opens = plan.nextOpensAt
	end
end

-- An error in the loop must never leave two players stuck in a mog.
local function run(m: any)
	local ok, err = pcall(if m.clash then runClashLoop else runLoop, m)
	if not ok then
		warn("[MogService] mog loop failed:", err)
		m.ended = true
		conclude(m, nil, true, true, nil)
		exitMatch(m, "error")
	end
end

-- `options.tournament` marks a bracket match (no rematch button); `options.onDone`
-- is called once with the winner's id (nil for a draw or an abort) and the id of whoever walked out; `options.marks` are
-- the stage's two floor positions for that bracket match. `options.rematch` with
-- `options.layout` and `options.marks` continues the same pair without a warp.
startMatch = function(a: any, b: any, options: any?)
	local opt = options or {}
	local clashOn = Config.AuraClash.Enabled == true
	nextMatchId += 1
	local m = {
		id = nextMatchId,
		parts = { a, b },
		byId = { [a.id] = a, [b.id] = b },
		rules = if clashOn then nil else MogRules.new(a.id, b.id),
		clash = if clashOn then ClashRules.new(a.id, b.id) else nil, -- the mode is fixed for the match (see the header)
		seed = nextMatchId * 7919 + os.time() % 100003,
		ended = false,
		concluded = false,
		finished = false,
		conns = {},
		tournament = opt.tournament == true,
		onDone = opt.onDone,
	}
	for _, part in m.parts do
		part.exited = false
		part.returned = false
	end

	if opt.layout then
		m.layout, m.marks, m.room = opt.layout, opt.marks, opt.room
		if m.room then
			roomMatch[m.room] = m
			AuraRooms.renew(m.room)
		end
	elseif m.tournament and opt.marks then
		m.layout, m.marks = "stage", faceMarks(opt.marks[1], opt.marks[2])
	elseif m.tournament then
		m.layout, m.marks = "stage", inPlaceMarks(a, b)
	else
		m.layout, m.marks, m.room = chooseLayout(m, a, b)
	end

	-- The opening: the full one the first time a player sees it, a short one after.
	local seen = true
	for _, part in m.parts do
		if part.player and not seenIntro[part.id] then
			seen = false
		end
	end
	local kind = MogTimeline.introKind(m.layout, seen, opt.rematch == true)
	m.intro = MogTimeline.intro(kind, { layout = m.layout, warp = not opt.rematch })
	if kind == "full" then
		for _, part in m.parts do
			if part.player then
				seenIntro[part.id] = true
			end
		end
	end
	m.startClock = os.clock()
	m.introEndsClock = m.startClock + m.intro.seconds
	m.skip = MogTimeline.newSkipVote({ a.id, b.id }, MogTimeline.autoIds({ a.id, b.id }))
	if m.intro.skipFrom then
		m.skip:open("intro", m.startClock + m.intro.skipFrom, m.startClock + m.intro.skipUntil)
	end

	for _, part in m.parts do
		if part.player then
			matchOf[part.player] = m
			-- Sitting down at a game cabinet leaves the mog, and so does losing the avatar.
			table.insert(
				m.conns,
				part.player:GetAttributeChangedSignal("InGame"):Connect(function()
					if part.player:GetAttribute("InGame") then
						forfeit(m, part, "ingame")
					end
				end)
			)
			table.insert(
				m.conns,
				part.player.CharacterRemoving:Connect(function()
					forfeit(m, part, "removing")
				end)
			)
			local humanoid = part.player.Character and part.player.Character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				table.insert(
					m.conns,
					humanoid.Died:Connect(function()
						forfeit(m, part, "died")
					end)
				)
			end
		end
	end

	local beats = {}
	for _, beat in m.intro.beats do
		table.insert(beats, { name = beat.name, at = stamp(m.startClock + beat.at), ends = stamp(m.startClock + beat.ends) })
	end
	local opensFirst = m.introEndsClock + (if kind == "none" then CS.FirstReadDelaySeconds else CS.PickSetupSeconds)
	for i, part in m.parts do
		local other = opponentOf(m, part)
		send(part, {
			kind = "start",
			matchId = m.id,
			you = part.id,
			opponent = { id = other.id, name = other.name },
			readsToWin = if m.clash then Config.AuraClash.RoundsToWin else Config.Mog.ReadsToWin,
			mode = if m.clash then "clash" else "reads",
			canReport = other.player ~= nil,
			tournament = m.tournament,
			-- The cutscene's plan, in server time.
			layout = m.layout,
			marks = m.marks,
			seat = i,
			intro = kind,
			rematch = opt.rematch == true,
			introBeats = beats,
			startedAt = stamp(m.startClock),
			warpAt = if MogTimeline.warps(m.layout) and m.intro.warpSeconds > 0 then stamp(m.startClock + CS.WarpFadeSeconds) else nil,
			skipFrom = if m.intro.skipFrom then stamp(m.startClock + m.intro.skipFrom) else nil,
			introEndsAt = stamp(m.introEndsClock),
			firstReadAt = stamp(opensFirst),
			opponentKind = if other.player then "player" else "regular",
		})
	end
	spectate(m, "start", { readsToWin = if m.clash then Config.AuraClash.RoundsToWin else Config.Mog.ReadsToWin })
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

-- A rematch vote from a player (the Rematch pedestal, or the old end card's button).
local function castRematch(m: any, player: Player, yes: boolean)
	local part = m.byId[player.UserId]
	if not m.concluded or m.finished or not m.rematch or not part then
		return
	end
	local status = m.rematch:cast(player.UserId, yes, os.clock())
	if status ~= "closed" then
		send(opponentOf(m, part), { kind = "opponentRematch", yes = yes })
	end
end

local function onChallenge(player: Player, targetUserId: any)
	if type(targetUserId) ~= "number" or not flow:allow(player.UserId, "challenge", Config.Mog.ChallengeCallGapSeconds, os.clock()) then
		return
	end
	-- The old end card's Rematch button challenges the opponent again: while the end is showing
	-- that is a rematch vote, since both players are still on the pad.
	local current = matchOf[player]
	if current and current.concluded and not current.finished then
		local opponent = opponentOf(current, current.byId[player.UserId])
		if opponent.id == targetUserId then
			castRematch(current, player, true)
		else
			notice(player, NOTICE.Busy)
		end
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
	if ringsFull() then
		notice(player, NOTICE.RingsFull) -- before the other player is asked to accept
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
		stake = AuraService.stakeText(), -- shown before Accept (nil while the take is switched off)
	})
	Net.event("MogState"):FireClient(player, {
		kind = "outgoing",
		to = target.UserId,
		name = target.DisplayName,
		seconds = Config.Mog.ChallengeSeconds,
		stake = AuraService.stakeText(), -- shown before Send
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
		if ringsFull() then
			flow:finish(player.UserId, fromUserId)
			notice(challenger, NOTICE.RingsFull)
			notice(player, NOTICE.RingsFull)
			return
		end
		startMatch(partFor(challenger), partFor(player))
	elseif result == "accepted" then
		flow:finish(player.UserId, fromUserId)
		endChallenge(fromUserId, player.UserId)
	elseif result == "declined" then
		-- The challenger is told nothing about why: no negative feedback.
		endChallenge(fromUserId, player.UserId, "No aura battle this time.")
	elseif result == "Expired" then
		endChallenge(fromUserId, player.UserId, "No answer.")
	elseif result == "Busy" then
		flow:cancel(fromUserId)
		endChallenge(fromUserId, player.UserId, NOTICE.Unavailable)
	end
end

-- A Timing Clash stop. The payload is one number, the round (MogPick:FireServer(round)); nothing else the client sent is
-- read, so there is no time, position or score to forge. The stop is judged at the server's receive time minus the
-- compensation (stopCompensation: half the lower of the ping at the round's open and at the stop). Rejections are silent (the
-- player sees "Missed" in the result); a stop refused as too early is not spent and does not use up the throttle.
local function onStop(m: any, player: Player, round: any)
	if not flow:allow(player.UserId, "stop", Config.AuraClash.StopGapSeconds, os.clock()) then
		return
	end
	if m.ended or m.finished then
		return
	end
	if type(round) ~= "number" or round ~= math.floor(round) then
		clashStats.rejected.Dropped = (clashStats.rejected.Dropped or 0) + 1 -- not a whole round number: dropped before the rules
		return
	end
	local part = m.byId[player.UserId]
	if not part then
		return
	end
	local ok, reason = commitStop(m, part, round, os.clock(), stopCompensation(m, player))
	if not ok and reason == "TooEarly" then
		flow.lastCall[player.UserId .. ":stop"] = nil -- tap again at once: the early stop was not spent
	end
end

-- MogPick is the old rock-paper-scissors pick (move, signature, read) while Config.AuraClash.Enabled is off, and a Timing
-- Clash stop (round) when it is on. The mode is the match's, not read from the client.
local function onPick(player: Player, move: any, signature: any, read: any)
	local m = matchOf[player]
	if m and m.clash then
		onStop(m, player, move) -- the first argument is the round; the rest are ignored
		return
	end
	if not flow:allow(player.UserId, "pick", Config.Mog.PickGapSeconds, os.clock()) then
		return
	end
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
		afterCommit(m)
	elseif reason ~= "Already" then
		send(part, { kind = "pickRejected", reason = reason })
	end
end

-- Both players pressing Skip during the intro or the winner moment moves the next beat up.
local function onSkip(player: Player)
	if not flow:allow(player.UserId, "skip", Config.Mog.SkipGapSeconds, os.clock()) then
		return
	end
	local m = matchOf[player]
	if not m or m.finished or m.tournament then
		return
	end
	local phase = m.skip.phase
	local accepted, complete = m.skip:press(player.UserId, os.clock())
	if not accepted then
		return
	end
	send(opponentOf(m, m.byId[player.UserId]), { kind = "opponentSkip" })
	if not complete then
		return
	end
	local to = os.clock() + CS.SkipBlendSeconds
	m.skip:close()
	if phase == "intro" and to < m.introEndsClock then
		m.introEndsClock = to
		for _, part in m.parts do
			send(part, { kind = "skipped", phase = phase, introEndsAt = stamp(to), firstReadAt = stamp(to + CS.PickSetupSeconds) })
		end
	elseif phase == "winner" and to < m.endsClock then
		m.endsClock = to
		local rematchUntil = if m.ending.rematchUntil then to + CS.RematchSeconds else nil
		m.ending.endsAt, m.ending.rematchUntil = to, rematchUntil
		if rematchUntil and m.rematch.isOpen then
			m.rematch.untilAt = rematchUntil
		end
		for _, part in m.parts do
			send(part, { kind = "skipped", phase = phase, endsAt = stamp(to), rematchUntil = if rematchUntil then stamp(rematchUntil) else nil })
		end
	end
end

local function onRematchVote(player: Player, yes: any)
	if type(yes) ~= "boolean" or not flow:allow(player.UserId, "rematch", Config.Mog.RematchGapSeconds, os.clock()) then
		return
	end
	local m = matchOf[player]
	if m then
		castRematch(m, player, yes)
	end
end

local function leave(player: Player)
	local m = matchOf[player]
	if m then
		forfeit(m, m.byId[player.UserId], "left")
		return
	end
	local to = flow:cancel(player.UserId)
	if to then
		endChallenge(player.UserId, to)
	end
end

-- The settings remote carries either a bare boolean (Battles off, the old payload) or a table of switches:
-- { battlesOff = boolean?, hideAura = boolean?, boardOptIn = boolean? }. Anything else is dropped; each switch is its own
-- setting, changed here and nowhere else (the client never sends an aura amount).
local function onSetting(player: Player, setting: any)
	local off, hide, board = nil, nil, nil
	if type(setting) == "boolean" then
		off = setting
	elseif type(setting) == "table" then
		off, hide, board = setting.battlesOff, setting.hideAura, setting.boardOptIn
	end
	for _, value in { off, hide, board } do
		if value ~= nil and type(value) ~= "boolean" then
			return
		end
	end
	if off == nil and hide == nil and board == nil then
		return
	end
	if not flow:allow(player.UserId, "setting", Config.Mog.SettingGapSeconds, os.clock()) then
		DataService.push(player) -- the switch the player just tapped snaps back to what the server holds
		return
	end
	local p = DataService.get(player)
	if not p then
		return
	end
	if off ~= nil then
		p.duelsOff = off
		if off then
			task.spawn(QuestService.onDuelsOff, player) -- a mog goal swaps itself (X2)
			-- A challenge waiting for this player is withdrawn quietly.
			local from = flow:incomingFrom(player.UserId)
			if from then
				flow:cancel(from)
				endChallenge(from, player.UserId, "No aura battle this time.")
			end
		end
	end
	if hide ~= nil then
		AuraService.setHidden(player, hide)
	end
	if board ~= nil then
		AuraService.setBoardOptIn(player, board)
	end
	AuraService.publish(player) -- the shield on the plate follows Battles off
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
		-- The Timing Clash's slots are "Round 1/2/3 flourish": any emote with an animation goes in any of them (the family only decides a
		-- slot while the rock-paper-scissors loop runs; P8 removes this test).
		local fits = MogMoves.fitsSlot(slot, item) or (Config.AuraClash.Enabled and MogMoves.fitsSlot("Signature", item))
		if not item or p.inventory[itemId] ~= true or not fits then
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
	-- Reporting ends the mog with no result for either player: nobody wins because of a report.
	if m then
		endNoResult(m)
	end
end

local function onRemoving(player: Player)
	local m = matchOf[player]
	if m then
		forfeit(m, m.byId[player.UserId], "removing")
	end
	for _, id in flow:clearPlayer(player.UserId) do
		endChallenge(id, id)
	end
	blockedBy[player] = nil
	reportedBy[player] = nil
	matchOf[player] = nil
	recent[player] = nil
	pendingReturn[player] = nil
	AuraRooms.remove(player.UserId)
end

-- A player who died or reset in a mog is put back at their old spot when they spawn again.
local function watchSpawns(player: Player)
	player.CharacterAdded:Connect(function(character)
		local pending = pendingReturn[player]
		if not pending then
			return
		end
		pendingReturn[player] = nil
		if os.clock() > pending.expires then
			AuraRooms.arrive(player) -- too late to go back: they spawn at the normal spawn, and the stand-in goes
			return
		end
		local root = character:WaitForChild("HumanoidRootPart", 5)
		if root and character.Parent and not matchOf[player] then
			character:PivotTo(pending.cf)
			root.AssemblyLinearVelocity = Vector3.zero
			AuraRooms.followPet(player, pending.cf)
		end
		AuraRooms.arrive(player)
	end)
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

runNpc = function(m: any, player: Player, npc: any, chooser: (any, any) -> (string, boolean?), delayMin: number, delayMax: number)
	m.npc = { player = player, part = npc, chooser = chooser, delayMin = delayMin, delayMax = delayMax }
	if m.clash then
		-- Timing Clash (P3): the NPC stops from a seeded plan at each round's open (scheduleNpcStop, called by openClashRound),
		-- from its level and nothing else. A fresh seed for each match, a rematch included.
		m.npc.seed = Random.new():NextInteger(1, 2147483646)
		return
	end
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
						afterCommit(m)
					end
				end
			end
			task.wait(0.1)
		end
	end)
end

local function startNpc(player: Player, npc: any, chooser: (any, any) -> (string, boolean?), delayMin: number, delayMax: number): (boolean, string?)
	if ringsFull() then
		return false, NOTICE.RingsFull
	end
	if matchOf[player] or not flow:begin(player.UserId, npc.id) then
		return false, nil
	end
	local m = startMatch(partFor(player), npc)
	runNpc(m, player, npc, chooser, delayMin, delayMax)
	return true, nil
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

-- Studio only (TournamentService auto mode): makes one pick for the player in the read that is open, through
-- onPick, the handler a client's pick reaches (same throttle, same read check). A random move, no signature.
-- Returns whether a pick was made.
function MogService.devPick(player: Player): boolean
	if not RunService:IsStudio() then
		return false
	end
	local m = matchOf[player]
	if m and m.clash then
		-- A stop for the open round, through the same handler a client's stop reaches (the same throttle, the same round check).
		if m.ended or m.clash.phase ~= "sweep" or m.clash:hasStopped(player.UserId) then
			return false
		end
		onPick(player, m.clash.round)
		return m.clash:hasStopped(player.UserId)
	end
	if not m or m.ended or m.rules.phase ~= "picking" or m.rules.picks[player.UserId] then
		return false
	end
	local before = m.rules.picks[player.UserId]
	onPick(player, MogMoves.Order[Random.new():NextInteger(1, #MogMoves.Order)], false, m.rules.readsPlayed + 1)
	return before == nil and m.rules.picks[player.UserId] ~= nil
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
	if ringsFull() then
		return false, NOTICE.RingsFull -- before the cooldown is used up
	end
	if not flow:allow(player.UserId, "regular", Config.Regulars.ChallengeGapSeconds, os.clock()) then
		return false, NOTICE.Gap
	end
	local rng = Random.new()
	local npc = { id = regular.id, name = regular.name, character = character, regular = regular }
	local started, why = startNpc(player, npc, function(history)
		return RegularRules.choose(regular, history, rng)
	end, Config.Regulars.PickDelayMin, Config.Regulars.PickDelayMax)
	if not started then
		return false, why or NOTICE.Busy
	end
	return true
end

-- A tournament match (TournamentService): both sides are in the bracket, which
-- they joined or are regulars. Each spec is { player = Player } or { regular =
-- <Regulars entry>, character = <its rig> }; two regulars are settled by
-- TournamentRules.simulate instead. `onDone(winnerId, drawn, leaverId)` runs once when the
-- mog ends. `stageMarks` are the two floor positions they stand on (spec 1, spec 2).
-- Returns the match handle, or nil and why ("busy" | "npc").
function MogService.startTournament(specA: any, specB: any, onDone: (number?, boolean?, number?) -> (), stageMarks: { Vector3 }?): (any?, string?)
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
	local marks = stageMarks
	if b.player and not a.player then
		a, b = b, a -- the player first, like startNpc
		if marks then
			marks = { marks[2], marks[1] }
		end
	end
	for _, part in { a, b } do
		if part.player and (matchOf[part.player] or part.player:GetAttribute("InGame")) then
			return nil, "busy"
		end
	end
	if not flow:begin(a.id, b.id) then
		return nil, "busy"
	end
	local m = startMatch(a, b, { tournament = true, onDone = onDone, marks = marks })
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
		forfeit(m, m.byId[player.UserId], "left")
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
		endChallenge(from, player.UserId, "No aura battle this time.")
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

-- Are all the private aura rings held by battles right now? (A casual mog cannot start then.)
function MogService.roomsFull(): boolean
	return ringsFull()
end

-- The ring battle holding this player, if any (the sweep and the tests ask).
function MogService.roomOf(player: Player): number?
	local m = matchOf[player]
	return if m and m.layout == "room" then m.room else nil
end

function MogService.matchOf(player: Player): any?
	return matchOf[player]
end

-- Timing Clash counters since the server started: rounds opened, ping samples, samples clamped by MaxCompensationSeconds,
-- stops accepted and rejections by reason. The PO reads them to decide whether to raise MaxCompensationSeconds.
function MogService.clashStats(): any
	return clashStats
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
	Net.event("MogSkip").OnServerEvent:Connect(onSkip)
	Net.event("MogRematchVote").OnServerEvent:Connect(onRematchVote)
	Players.PlayerRemoving:Connect(onRemoving)
	AuraRooms.setProbe(function(player)
		local m = matchOf[player]
		return m ~= nil and m.layout == "room", pendingReturn[player] ~= nil
	end)
	AuraRooms.start()
	Players.PlayerAdded:Connect(watchSpawns)
	for _, player in Players:GetPlayers() do
		watchSpawns(player)
	end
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
