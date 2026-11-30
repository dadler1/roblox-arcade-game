--!nonstrict
-- The mog tournament in the world (docs/arcade-plan.md section 3c): the sign-up
-- prompt on the arena podium, the 4-player bracket on the main stage, the big
-- screen, the announcer lines and the aura awards (AuraService). The state machine, the
-- bracket and the screen lines are in TournamentRules (pure, tested); the mog
-- itself is MogService; the NPC regulars that fill seats are RegularService.
--
-- Policy conditions (docs/review-policy-mog.md) kept here:
--  * Opt-in: nobody is added to a bracket; signing up is the consent to be paired
--    and moved to the stage for matches, and Leave works at any time.
--  * Duels off, the block list and reports are respected: a player with Duels
--    off can't sign up, and a signed-up player who turns it on gives their match
--    away; two players who block each other (or reported each other) can't be
--    in the same bracket.
--  * The mog inside is the ordinary mog: preset lines only, no free text, no
--    tallies. The screen and announcer never name a loser negatively.
--  * Rewards are fixed aura by placing (the battle ledger, inside the tournament sub-cap). Never tickets,
--    never random, nothing staked.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local GateClock = require(Shared.GateClock)
local Net = require(Shared.Net)
local Analytics = require(script.Parent.Analytics)
local AuraService = require(script.Parent.AuraService)
local DataService = require(script.Parent.DataService)
local MogService = require(script.Parent.MogService)
local RegularService = require(script.Parent.RegularService)
local TournamentRules = require(script.Parent.TournamentRules)

local TournamentService = {}

local cfg = Config.Tournament
local HEIGHT = 3.15 -- a standing avatar's root above a mark on the stage deck
local FLOOR_HEIGHT = 3.5 -- ...and above the arena floor

local rules: any = nil
local prompt: ProximityPrompt? = nil
local marks: { Vector3 } = {} -- the two contestant marks on the stage deck
local labels: { [string]: TextLabel } = {} -- the big screen's labels
local shown: { [string]: string } = {} -- what each label shows now (so unchanged text isn't resent)
local lastCall: { [Player]: number } = {}
local rewards: { [number]: any } = {} -- userId -> what this tournament paid them
local live: { [number]: any } = {} -- match index -> the mog in progress
local held: { [number]: number } = {} -- regular id -> its seat, while the bracket holds it
local fresh = false -- the next state push is the first of a new sign-up

local function now(): number
	return os.clock()
end

local function notice(player: Player, text: string)
	Net.event("Notice"):FireClient(player, text)
end

-- The icon is an Icons key ("trophy"), never an emoji: the client draws it in its toast (card f55135).
local function announce(text: string)
	Net.event("Announce"):FireAllClients(text, nil, "trophy")
end

local function playerOf(entrant: any): Player?
	if entrant.npc then
		return nil
	end
	return Players:GetPlayerByUserId(entrant.id)
end

-- The stage ---------------------------------------------------------------------

local function markPoint(i: number): Vector3
	return marks[i] + Vector3.new(0, HEIGHT, 0)
end

-- Where a regular waits on the deck while it isn't playing: beside each mark,
-- then behind them.
local function waitPoint(k: number): Vector3
	local mid = (marks[1] + marks[2]) / 2
	local spots = {
		marks[1] + Vector3.new(-6, 0, 0),
		marks[2] + Vector3.new(6, 0, 0),
		mid + Vector3.new(0, 0, 4),
		mid + Vector3.new(0, 0, -4),
	}
	return spots[(k - 1) % #spots + 1] + Vector3.new(0, HEIGHT, 0)
end

-- Where a regular goes when it leaves the bracket: the arena floor in front of the stage.
local function floorPoint(k: number): Vector3
	local mark = marks[(k - 1) % 2 + 1]
	return Vector3.new(mark.X, FLOOR_HEIGHT, mark.Z + 18)
end

local function placePlayer(player: Player, i: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not root then
		return
	end
	local at, toward = markPoint(i), markPoint(3 - i)
	character:PivotTo(CFrame.lookAt(at, Vector3.new(toward.X, at.Y, toward.Z)))
	root.AssemblyLinearVelocity = Vector3.zero
end

-- The state sent to one player -------------------------------------------------------

local function stateFor(player: Player, t: number): any
	local view = rules:view(t)
	local entrant = rules.byId[player.UserId]
	return {
		kind = "state",
		phase = view.phase,
		fresh = fresh and view.phase == "signup",
		count = view.count,
		spots = view.spots,
		closesIn = view.signupLeft,
		joined = entrant ~= nil and not entrant.out,
		canLeave = rules:isEntrant(player.UserId),
		status = rules:statusFor(player.UserId),
		champion = view.champion,
		reward = rewards[player.UserId],
		pitch = cfg.Pitch,
	}
end

local function pushTo(player: Player)
	if rules then
		Net.event("TournamentState"):FireClient(player, stateFor(player, now()))
	end
end

local function pushAll()
	local t = now()
	for _, player in Players:GetPlayers() do
		Net.event("TournamentState"):FireClient(player, stateFor(player, t))
	end
	fresh = false
end

-- The big screen -----------------------------------------------------------------------

local function setLabel(name: string, text: string)
	local label = labels[name]
	if label and shown[name] ~= text then
		shown[name] = text
		label.Text = text
	end
end

local function updateScreen(t: number)
	local lines = TournamentRules.screenLines(rules:view(t))
	setLabel("Title", lines.title)
	setLabel("TimerHeader", lines.timerHeader)
	setLabel("Timer", GateClock.countdown(lines.timer))
	for i, text in lines.bracket do
		setLabel("Bracket" .. i, text)
	end
end

-- Rewards ----------------------------------------------------------------------------------

-- A placing pays aura through the battle ledger (AuraService), inside the tournament sub-cap and the battle cap; returns
-- what was paid and the player's shown aura. A tournament match never moves aura between players.
local function awardFlex(player: Player, place: string): (number, number)
	return AuraService.awardPlacing(player, place)
end

-- Signing up and leaving ---------------------------------------------------------------------

local function duelsOff(player: Player): boolean
	local profile = DataService.get(player)
	return profile == nil or profile.duelsOff == true
end

local function join(player: Player)
	if rules.phase ~= "signup" then
		notice(player, "Sign-up isn't open right now.")
		return
	end
	if rules.byId[player.UserId] then
		notice(player, "You're already in.")
		return
	end
	if duelsOff(player) then
		notice(player, "Turn Duels on to enter.")
		return
	end
	if not MogService.isFree(player) then
		notice(player, "Finish what you're doing first.")
		return
	end
	for _, e in rules.entrants do
		local other = playerOf(e)
		if other and MogService.isBlockedPair(player, other) then
			notice(player, "Can't join this round.") -- never says why
			return
		end
	end
	local ok, why = rules:join({ id = player.UserId, name = player.DisplayName }, now())
	if not ok then
		notice(player, if why == "Full" then "This tournament is full." else "Sign-up has closed.")
		return
	end
	MogService.clearChallenges(player) -- a waiting challenge is withdrawn: the bracket comes first
	pcall(function()
		Analytics.custom(player, "TournamentSignup", 1, "signedUp", nil, Analytics.bucket(player))
	end)
	notice(player, "You're in! Regulars fill any empty seats.")
	pushAll()
end

local function leaveTournament(player: Player)
	if rules:leave(player.UserId) then
		pcall(function()
			Analytics.custom(player, "TournamentSignup", 1, "withdrew", nil, Analytics.bucket(player))
		end)
		notice(player, "You left the tournament.")
		MogService.leaveMatch(player) -- a mog in progress ends; a waiting match is given away
		pushAll()
	end
end

local function onJoin(player: Player, want: any)
	if Config.AuraBattles.Live ~= true then
		return -- R-0066: no tournament sign-up while battles are hidden
	end
	if type(want) ~= "boolean" or not rules then
		return
	end
	local t = now()
	if lastCall[player] and t - lastCall[player] < cfg.JoinGapSeconds then
		return
	end
	lastCall[player] = t
	if want then
		join(player)
	else
		leaveTournament(player)
	end
end

-- Playing a match ---------------------------------------------------------------------------------

-- Calls a match: moves both sides to the stage and starts the mog. A contestant
-- who is busy gets a few seconds; one who left, backed out or turned Duels on
-- gives the match away.
local function playMatch(index: number)
	local m = rules.matches[index]
	local deadline = now() + cfg.StartRetrySeconds
	local function ready(e: any): (boolean, boolean) -- (gone, free)
		if e.npc then
			return false, true
		end
		local player = playerOf(e)
		if not player or e.out or not DataService.get(player) then
			return true, false
		end
		if duelsOff(player) then
			rules:leave(e.id)
			return true, false
		end
		return false, MogService.isFree(player)
	end
	-- A block or report made after signing up still holds: such a pair is never put on the
	-- stage together; the match is settled by the seeded coin without being played.
	local pa, pb = playerOf(m.a), playerOf(m.b)
	if pa and pb and MogService.isBlockedPair(pa, pb) then
		rules:report(index, nil, now())
		notice(pa, "That match was settled without playing.")
		notice(pb, "That match was settled without playing.")
		pushAll()
		return
	end
	while true do
		if rules.phase ~= "bracket" or m.state ~= "live" then
			return
		end
		local goneA, freeA = ready(m.a)
		local goneB, freeB = ready(m.b)
		if goneA or goneB or now() > deadline then
			local aOk, bOk = freeA and not goneA, freeB and not goneB
			local winner = nil
			if aOk and not bOk then
				winner = m.a.id
			elseif bOk and not aOk then
				winner = m.b.id
			end
			rules:report(index, winner, now())
			pushAll()
			return
		end
		if freeA and freeB then
			break
		end
		task.wait(0.5)
	end

	local specs = {}
	for i, e in { m.a, m.b } do
		local player = playerOf(e)
		if player then
			placePlayer(player, i)
			specs[i] = { player = player }
		else
			local model = RegularService.model(e.id)
			RegularService.place(e.id, markPoint(i), markPoint(3 - i))
			specs[i] = { regular = e.regular, character = model }
		end
	end
	local lift = Vector3.new(0, Config.MogCutscene.MarkTopOffset, 0)
	local handle = MogService.startTournament(specs[1], specs[2], function(winnerId, _drawn, leaverId)
		rules:report(index, winnerId, now(), leaverId)
		pushAll()
	end, { marks[1] + lift, marks[2] + lift })
	if not handle then
		rules:report(index, nil, now())
		pushAll()
		return
	end
	live[index] = handle
end

-- Events ----------------------------------------------------------------------------------------------------

-- A regular leaves the bracket: back to the floor in front of the stage.
local function release(id: number)
	local seat = held[id]
	if seat then
		held[id] = nil
		RegularService.hold(id, false, floorPoint(seat))
	end
end

local function releaseAll()
	for id in table.clone(held) do
		release(id)
	end
end

local function handle(event: any)
	local kind, data = event.kind, event.data
	if kind == "signupOpen" then
		fresh = true
		if prompt then
			prompt.Enabled = true
		end
		announce("The Aura Tournament is open! Sign up at the podium in the Aura Arena.")
		pushAll()
	elseif kind == "joined" or kind == "left" then
		pushAll()
	elseif kind == "signupCancelled" then
		if prompt then
			prompt.Enabled = false
		end
		announce(
			if data.reason == "NoEntrants"
				then "Nobody signed up this time. The next Aura Tournament is coming up."
				else "The Aura Tournament is taking a break. Try the next one!"
		)
		pushAll()
	elseif kind == "bracketStart" then
		if prompt then
			prompt.Enabled = false
		end
		for k, e in rules.entrants do
			if e.npc then
				held[e.id] = k
				RegularService.hold(e.id, true)
				RegularService.place(e.id, waitPoint(k), (marks[1] + marks[2]) / 2)
			end
		end
		announce("The bracket is set! Watch the Aura Arena stage.")
		pushAll()
	elseif kind == "playMatch" then
		task.spawn(playMatch, data.index)
	elseif kind == "matchAbort" then
		MogService.abort(live[data.index])
	elseif kind == "matchDone" then
		live[data.index] = nil
		-- A regular that is out goes back to the floor; one that advances waits on the deck.
		if data.loser.npc then
			release(data.loser.id)
		end
		if data.winner.npc and held[data.winner.id] then
			RegularService.place(data.winner.id, waitPoint(held[data.winner.id]), (marks[1] + marks[2]) / 2)
		end
		pushAll()
	elseif kind == "results" then
		rewards = {}
		for _, placing in rules:placings() do
			local player = playerOf(placing.entrant)
			if player then
				local granted, total = awardFlex(player, placing.place)
				rewards[player.UserId] = { place = placing.place, flex = granted, total = total, capped = granted < placing.flex }
			end
		end
		if data.champion.out then
			announce("The Aura Tournament is over. Thanks for playing!")
		else
			announce(("Congratulations to %s, the Aura Tournament champion!"):format(data.champion.name))
		end
		pushAll()
	elseif kind == "idle" then
		releaseAll()
		rewards = {}
		pushAll()
	end
end

-- Start ------------------------------------------------------------------------------------------------------------

-- Auto mode (Studio only): the player's own matches are played by the server making their stops through
-- MogService.devPick, the same handler a client's stop reaches. Everything else is real: the sign-up, the
-- bracket, the regulars' stops, the cutscenes, the results and the Flex awards.
local autoRun = 0

local function autoDrive(player: Player, run: number)
	local started = os.clock()
	while autoRun == run and rules.phase ~= "idle" and rules.phase ~= "results" and os.clock() - started < 900 do
		task.wait(0.25)
		if player.Parent and rules.phase == "bracket" then
			MogService.devPick(player)
		end
	end
end

-- Studio only (DevCommands): "open", "join", "close", "go" (open, join and close), "auto" (go, then play the
-- player's matches to the end), "result" (a JSON summary), "rebind" or "state".
function TournamentService.dev(action: string, player: Player?): string
	if action == "rebind" then
		return TournamentService.devRebind()
	end
	if not rules then
		return "no tournament (no arena)"
	end
	if action == "open" then
		return if rules:forceOpen(now()) then "opened" else "not idle (" .. rules.phase .. ")"
	elseif action == "join" then
		if player then
			join(player)
		end
		return "joined: " .. #rules.entrants
	elseif action == "close" then
		rules:forceClose(now())
		return "closing"
	elseif action == "go" or action == "auto" then
		rules:forceOpen(now())
		if player then
			join(player)
		end
		rules:forceClose(now())
		if action == "auto" and player then
			autoRun += 1
			task.spawn(autoDrive, player, autoRun)
			return "auto"
		end
		return "going"
	elseif action == "result" then
		local view = rules:view(now())
		local matches = {}
		for _, m in view.matches do
			table.insert(matches, { name = m.name, state = m.state, a = m.a, b = m.b, winner = m.winner })
		end
		local rewardsOut = {}
		for userId, reward in rewards do
			rewardsOut[tostring(userId)] = reward
		end
		return HttpService:JSONEncode({ phase = view.phase, champion = view.champion, count = view.count, matches = matches, rewards = rewardsOut })
	end
	local view = rules:view(now())
	local parts = { view.phase, ("%d/%d"):format(view.count, view.spots) }
	for _, m in view.matches do
		table.insert(parts, ("%s[%s %s vs %s -> %s]"):format(m.name, m.state, tostring(m.a), tostring(m.b), tostring(m.winner)))
	end
	return table.concat(parts, " ")
end

function TournamentService.isEntrant(player: Player): boolean
	return rules ~= nil and rules:isEntrant(player.UserId)
end

-- Finds the arena in the current venue: the contestant marks, the big screen's labels and the sign-up
-- prompt (rebuilt, keeping its enabled state). False, with a warning, when there is no arena.
local function bindWorld(): boolean
	local venue = workspace:FindFirstChild("Venue")
	local arcade = venue and (venue:FindFirstChild("Arcade") or venue:FindFirstChild("ArcadeWing"))
	local arena = arcade and arcade:FindFirstChild("MogArena")
	local anchor = arena and arena:FindFirstChild("Podium") and arena.Podium:FindFirstChild("PromptAnchor")
	local stage = arena and arena:FindFirstChild("Stage")
	if not arena or not anchor or not stage then
		warn("[TournamentService] no Mog Arena in the venue, so no tournaments")
		return false
	end
	local found: { Vector3 } = {}
	for _, child in stage:GetChildren() do
		local n = child:GetAttribute("Contestant")
		if n and child:IsA("BasePart") then
			found[n] = child.Position
		end
	end
	if not found[1] or not found[2] then
		warn("[TournamentService] the stage has no contestant marks, so no tournaments")
		return false
	end
	marks = found
	table.clear(labels)
	table.clear(shown)
	local display = arena:FindFirstChild("Screen") and arena.Screen:FindFirstChild("Display")
	local gui = display and display:FindFirstChild("ScreenGui")
	if gui then
		for _, name in { "Title", "TimerHeader", "Timer", "Bracket1", "Bracket2", "Bracket3" } do
			local label = gui:FindFirstChild(name)
			if label and label:IsA("TextLabel") then
				labels[name] = label
			end
		end
	end

	local wasEnabled = prompt ~= nil and prompt.Enabled
	if prompt then
		prompt:Destroy()
	end
	local p = Instance.new("ProximityPrompt")
	p.Name = "TournamentPrompt"
	p.ActionText = "Sign up"
	p.ObjectText = "Aura Tournament"
	p.HoldDuration = 0
	p.MaxActivationDistance = cfg.PromptDistance
	p.RequiresLineOfSight = false
	p.Enabled = wasEnabled
	p.Parent = anchor
	prompt = p
	p.Triggered:Connect(function(player)
		if rules.byId[player.UserId] then
			notice(player, "You're in! Use Leave on the banner to back out.")
		else
			onJoin(player, true)
		end
	end)
	return true
end

-- Studio only (DevCommands "tournament rebind"): finds the arena again, for a rehearsal that swaps the
-- venue after the service started (the marks, the screen and the prompt belong to the arena it found).
function TournamentService.devRebind(): string
	if not RunService:IsStudio() then
		return "Studio only"
	end
	if not rules then
		return "no tournament (no arena at start)"
	end
	return if bindWorld() then "rebound" else "no arena"
end

function TournamentService.start()
	if Config.AuraBattles.Live ~= true then
		-- R-0066: no sign-up window ever opens, so there is no banner, no podium prompt and no bracket. The remote stays
		-- unconnected; onJoin also checks the switch for a test that calls it.
		Net.event("TournamentJoin").OnServerEvent:Connect(onJoin)
		return
	end
	if not bindWorld() then
		return
	end

	rules = TournamentRules.new(os.time())
	rules:schedule(now(), cfg.FirstSignupDelay)

	MogService.setBusyCheck(TournamentService.isEntrant)
	Net.event("TournamentJoin").OnServerEvent:Connect(onJoin)
	Players.PlayerAdded:Connect(function(player)
		task.delay(4, function()
			if player.Parent then
				pushTo(player)
			end
		end)
	end)
	Players.PlayerRemoving:Connect(function(player)
		lastCall[player] = nil
		rewards[player.UserId] = nil
		if rules:leave(player.UserId) then
			pushAll()
		end
	end)

	task.spawn(function()
		while true do
			task.wait(0.5)
			local t = now()
			local ok, err = pcall(function()
				if rules.phase == "signup" then
					rules:setPool(RegularService.available())
					-- Turning Duels off after signing up is backing out.
					for _, e in table.clone(rules.entrants) do
						local player = playerOf(e)
						if player and duelsOff(player) and rules:leave(e.id) then
							notice(player, "You left the tournament because Duels are off.")
						end
					end
				end
				for _, event in rules:tick(t) do
					-- One event failing must not drop the rest (Flex, holds and releases ride on them).
					local eventOk, eventErr = pcall(handle, event)
					if not eventOk then
						warn("[TournamentService] event", event.kind, "failed:", eventErr)
					end
				end
				updateScreen(t)
			end)
			if not ok then
				warn("[TournamentService] tick failed:", err)
			end
		end
	end)
end

return TournamentService
