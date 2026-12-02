--!nonstrict
-- Seats and matches. Every table or cabinet is a Model tagged "GameStation"
-- with a GameType attribute and Seat1 (Seat2, ...) children. Players sit with
-- a ProximityPrompt; a match starts once the station's seats are full, or,
-- for games in Config.LobbySeconds, when the join countdown that starts
-- with the first player ends.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local GameRegistry = require(Shared.GameRegistry)
local GameCopy = require(Shared.GameCopy)
local InviteRules = require(Shared.InviteRules)
local MogTimeline = require(Shared.MogTimeline)
local Analytics = require(script.Parent.Analytics)
local Telemetry = require(script.Parent.Telemetry)
local BoardService = require(script.Parent.BoardService)
local DataService = require(script.Parent.DataService)
local CoopRules = require(script.Parent.CoopRules)
local GamePayouts = require(script.Parent.GamePayouts)
local MasteryService = require(script.Parent.MasteryService)
local QuestService = require(script.Parent.QuestService)
local TicketService = require(script.Parent.TicketService)
local WheelService = require(script.Parent.WheelService)
local SeatRules = require(script.Parent.SeatRules)
local RemoteGuard = require(script.Parent.RemoteGuard)
local ZonePropDress = require(script.Parent.ZonePropDress)

local Games = script.Parent.Games
local GameModules: { [string]: any } = {
	Checkers = require(Games.Checkers),
	Mancala = require(Games.Mancala),
	FourInRow = require(Games.FourInRow),
	Snake = require(Games.Snake),
	SpellVolley = require(Games.SpellVolley),
	BrickBuddies = require(Games.BrickBuddies),
	BottleSplash = require(Games.BottleSplash),
	TowerStack = require(Games.TowerStack),
	SnackTray = require(Games.SnackTray),
	SnackDrop = require(Games.SnackDrop),
	BasketToss = require(Games.BasketToss),
	RunEscape = require(Games.RunEscape),
	MountainRacers = require(Games.MountainRacers),
	FizzFloat = require(Games.FizzFloat),
	MoleMallet = require(Games.MoleMallet),
}

type Station = {
	model: Model,
	gameType: string,
	seats: { Seat },
	occupants: { [number]: Player? },
	match: any?,
	matchId: string?,
	ending: boolean,
	roster: { Player }?, -- players in the match, in match order
	rosterIndex: { [number]: number }?, -- seat index -> match index
	lobbyEndsAt: number?,
	lobbyToken: number,
	startedAt: number?, -- os.clock() when the current match started
	published: { [string]: boolean }?, -- the attributes ctx.publish put on the model (the live match board)
	boardToken: number?, -- bumps when a match publishes or ends, so a late clear of the board is skipped
	botSeat: number?, -- Studio only (seatBot): the seat a scripted bot holds until the match ends
	inputs: { [number]: number }?, -- valid inputs the server counted for each match seat this round (the co-op idle gate)
	practice: boolean?, -- a co-op round with one player (R-0073): it pays from the CoopPractice pool key
	practiceNowUsed: boolean?, -- this wait took a "Play with bot" request (R-0078): one start a wait; a new wait or an empty station clears it
}

local StationService = {}

local stations: { [Model]: Station } = {}
local seatedAt: { [Player]: { station: Station, index: number } } = {}
local lastSolo: { [Player]: SeatRules.PlayAgainEntry } = {} -- the last solo cabinet a player finished, for Play Again
local satAt: { [Player]: number } = {} -- os.clock() a player sat at a 2+ seat station, until it starts

local StationState = Net.event("StationState")
local MatchStart = Net.event("MatchStart")
local MatchState = Net.event("MatchState")
local MatchInput = Net.event("MatchInput")
local MatchResult = Net.event("MatchResult")
local LeaveSeat = Net.event("LeaveSeat")
local ArcadeFrame = Net.unreliable("ArcadeFrame")
local ArcadeInput = Net.unreliable("ArcadeInput")
local PlayTogether = Net.event("PlayTogether")

local practiceNowAllowed -- defined with "Play with bot" below; sit() reads it
local openPlayTogether -- defined with "Play again together" below; endMatch calls it
local finishVote -- defined with "Play again together" below; sit() calls it

-- An open "Play again together" vote (R-0082): the two players of a finished match, in match order, and their old seats.
type Vote = {
	station: any,
	vote: any, -- MogTimeline.newRematchVote over the two UserIds
	players: { Player },
	seat: { [Player]: number },
	calls: { [Player]: number }, -- PlayTogether calls each player sent in this vote (MaxVotes)
	closesAt: number, -- os.clock()
	closed: boolean,
}
local votes: { [Player]: Vote } = {} -- the open vote a player is in
local stationVotes: { [any]: Vote } = {} -- the open vote at a station

local function seatCount(station: Station): number
	return Config.SeatsRequired[station.gameType] or 2
end

local function setPrompts(station: Station)
	for i, seat in station.seats do
		local prompt = seat:FindFirstChild("SitPrompt") :: ProximityPrompt?
		if prompt then
			prompt.Enabled = station.occupants[i] == nil and station.match == nil and not station.ending
		end
	end
end

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

local function unseat(player: Player)
	local humanoid = humanoidOf(player)
	if humanoid and humanoid.SeatPart then
		humanoid.Sit = false
		local weld = humanoid.SeatPart:FindFirstChild("SeatWeld")
		if weld then
			weld:Destroy()
		end
		humanoid.Jump = true
	end
end

-- Throws a humanoid out of a seat the station did not put it in.
-- A humanoid thrown out in the same frame it sat keeps a stale SeatPart and
-- stays stuck, so wait until its state has become Seated.
local function eject(humanoid: Humanoid, seat: Seat, stillUnassigned: () -> boolean)
	if not humanoid.Parent then
		return
	end
	local player = Players:GetPlayerFromCharacter(humanoid.Parent)
	if RunService:IsStudio() then
		print("[StationService] ejecting an unassigned occupant from", seat:GetFullName(), player and player.Name)
	end
	task.spawn(function()
		local deadline = os.clock() + Config.PlayAgain.EjectWaitSeconds
		while humanoid:GetState() ~= Enum.HumanoidStateType.Seated and seat.Occupant == humanoid and os.clock() < deadline do
			task.wait()
		end
		if humanoid.SeatPart ~= seat or not stillUnassigned() then
			return
		end
		if player then
			unseat(player)
		else
			humanoid.Sit = false
		end
	end)
end

local function clearSeat(station: Station, index: number)
	local player = station.occupants[index]
	station.occupants[index] = nil
	if player then
		seatedAt[player] = nil
		player:SetAttribute("InGame", nil)
	end
	setPrompts(station)
end

-- Results -------------------------------------------------------------------

local function displayName(player: Player?): string
	return if player then player.DisplayName else "Your opponent"
end

-- Pays one seat of a co-op round (R-0073). "base" is the tickets for the round's progress. The idle-partner gate zeroes a
-- player with no valid input; a practice round (one player) pays half from the CoopPractice pool key and writes no pair record;
-- a pair round goes through payMatch with the CoopSteps multiplier. Returns the payout and a note that replaces the pool's own.
local function payCoopSeat(station: Station, player: Player, index: number, base: number, multiplier: number): (TicketService.Payout, string?)
	if base > 0 and not CoopRules.hasInput(station.inputs, index) then
		return { tickets = 0 }, GameCopy.coop.idleNote
	end
	if station.practice then
		if base <= 0 then
			return { tickets = 0 }, GameCopy.coop.practiceNoProgress
		end
		return TicketService.payCoopPractice(player, base), nil
	end
	return TicketService.payMatch(player, base, multiplier, station.gameType), nil
end

-- Pays each player and shows their results. Returns each player's outcome
-- and score for analytics. `botMatch` (Studio only, the bot seat) pays nothing: a human cannot farm tickets from the bot.
local function payout(station: Station, result: any, players: { Player? }, botMatch: boolean?, together: boolean?): ({ [number]: string }, { [number]: number })
	local gameType = station.gameType
	local cfg = (Config.Payouts :: any)[gameType]
	local name = Config.GameNames[gameType]
	local messages: { [number]: any } = {}
	local outcomes: { [number]: string } = {}
	local scores: { [number]: number } = {}

	local row = GameRegistry.get(gameType)
	local settle = if row and row.payout == "pooled" then GamePayouts.solo[gameType] else nil

	if settle then
		-- A solo cabinet: the pool pays, GamePayouts says how (shared/GameRegistry gives the payout kind).
		local p = players[1]
		if p then
			outcomes[1], scores[1], messages[1] = settle(p, result, TicketService)
		end
	elseif row and row.payout == "places" then
		local function ordinal(n: number): string
			return ({ "1st", "2nd", "3rd", "4th" })[n] or (n .. "th")
		end
		local function timeText(i: number): string
			local ticks = result.times[i]
			return if ticks then ("%.1fs"):format(ticks / Config.MountainRacers.TickRate) else "DNF"
		end
		if result.count == 1 then
			local p = players[1]
			if p then
				local pay = if result.finished[1] then TicketService.payRacePractice(p) else { tickets = 0 }
				outcomes[1] = if result.finished[1] then "done" else "dnf"
				messages[1] = {
					title = if result.finished[1] then "Practice run done!" else "Out of time",
					detail = ("Time %s · %d crashes · %d boosts"):format(timeText(1), result.crashes[1], result.boosts[1]),
					tickets = pay.tickets,
					note = pay.note,
					done = pay.done,
					half = pay.half,
				}
			end
		else
			-- Repeat races against the same opponents pay less, as in other games.
			local mults = {}
			for i = 1, result.count do
				mults[i] = 1
			end
			for i = 1, result.count do
				for j = i + 1, result.count do
					local a, b = players[i], players[j]
					if a and b then
						local mi, mj = TicketService.recordPair(a, b, gameType)
						mults[i] = math.min(mults[i], mi)
						mults[j] = math.min(mults[j], mj)
					end
				end
			end
			for i = 1, result.count do
				local p = players[i]
				if p then
					local place = result.places[i]
					local base = if result.finished[i] then cfg.places[place] or 0 else 0
					outcomes[i] = if not result.finished[i] then "dnf" elseif place == 1 then "win" else "loss"
					scores[i] = if result.finished[i] then place else nil
					local pay = TicketService.payMatch(p, base, mults[i], gameType)
					messages[i] = {
						title = if result.finished[i] then ("%s place!"):format(ordinal(place)) else "Didn't finish",
						detail = ("%s of %d · time %s · %d crashes · %d boosts"):format(
							ordinal(place),
							result.count,
							timeText(i),
							result.crashes[i],
							result.boosts[i]
						),
						tickets = pay.tickets,
						note = if base > 0 then pay.note else nil,
					}
				end
			end
		end
	elseif row and row.payout == "levels" then
		local a, b = players[1], players[2]
		local m1, m2 = 1, 1
		if a and b then
			m1, m2 = TicketService.recordPair(a, b, gameType)
		end
		local mults = { m1, m2 }
		for i = 1, 2 do
			local p = players[i]
			if p then
				local base = if result.leaver == i then 0 else cfg.perLevel * result.levelsCleared
				outcomes[i] = if result.leaver == i then "forfeit" else "done"
				scores[i] = result.levelsCleared
				local pay, note = payCoopSeat(station, p, i, base, mults[i])
				messages[i] = {
					title = if result.leaver and result.leaver ~= i then "Your partner left" else "Game over",
					detail = ("Levels cleared: %d"):format(result.levelsCleared),
					tickets = pay.tickets,
					note = if result.leaver == i then nil else note or pay.note,
					done = pay.done,
					half = pay.half,
				}
			end
		end
	elseif row and row.payout == "trays" then
		-- Snack Tray Tilt (R-0073): Payouts.perTray tickets for each tray the pair served, for both players; the one who left gets 0. The
		-- result card names no player and no failure: it says what the pair served together.
		local a, b = players[1], players[2]
		local m1, m2 = 1, 1
		if a and b then
			m1, m2 = TicketService.recordPair(a, b, gameType)
		end
		local mults = { m1, m2 }
		for i = 1, 2 do
			local p = players[i]
			if p then
				local mine = if result.leaver == i then 0 else cfg.perTray * result.trays
				outcomes[i] = if result.leaver == i then "forfeit" else "done"
				if result.leaver ~= i then -- a leaver posts no board row and no best
					scores[i] = result.trays
				end
				local pay, note = payCoopSeat(station, p, i, mine, mults[i])
				messages[i] = {
					title = if result.leaver and result.leaver ~= i then GameCopy.snackTray.palLeft else GameCopy.snackTray.title,
					detail = GameCopy.traysServed(result.trays),
					tickets = pay.tickets,
					note = if result.leaver == i then nil else note or pay.note,
					done = pay.done,
					half = pay.half,
				}
			end
		end
	elseif row and row.payout == "floors" then
		-- Tower Stack Together (R-0073): Payouts.perTenFloors tickets for each 10 floors, at most maxTickets, for both players; the one who left gets 0.
		local a, b = players[1], players[2]
		local m1, m2 = 1, 1
		if a and b then
			m1, m2 = TicketService.recordPair(a, b, gameType)
		end
		local mults = { m1, m2 }
		local base = math.min(cfg.perTenFloors * (result.floors // 10), cfg.maxTickets)
		for i = 1, 2 do
			local p = players[i]
			if p then
				local mine = if result.leaver == i then 0 else base
				outcomes[i] = if result.leaver == i then "forfeit" else "done"
				if result.leaver ~= i then -- a leaver posts no board row and no best
					scores[i] = result.floors
				end
				local pay, note = payCoopSeat(station, p, i, mine, mults[i])
				messages[i] = {
					title = if result.leaver and result.leaver ~= i then GameCopy.towerStack.palLeft else GameCopy.floors(result.floors),
					detail = GameCopy.towerStack.perfectsFormat:format(result.perfects or 0),
					tickets = pay.tickets,
					note = if result.leaver == i then nil else note or pay.note,
					done = pay.done,
					half = pay.half,
				}
			end
		end
	elseif row and row.payout == "waves" then
		-- Bottle Splash Team (R-0073): Payouts.perWave tickets for each wave, at most maxTickets, for both players; the one who left gets 0.
		local a, b = players[1], players[2]
		local m1, m2 = 1, 1
		if a and b then
			m1, m2 = TicketService.recordPair(a, b, gameType)
		end
		local mults = { m1, m2 }
		local base = math.min(cfg.perWave * result.waves, cfg.maxTickets)
		for i = 1, 2 do
			local p = players[i]
			if p then
				local mine = if result.leaver == i then 0 else base
				outcomes[i] = if result.leaver == i then "forfeit" else "done"
				if result.leaver ~= i then -- a leaver posts no board row and no best
					scores[i] = result.waves
				end
				local pay, note = payCoopSeat(station, p, i, mine, mults[i])
				local title = if result.leaver and result.leaver ~= i
					then GameCopy.bottleSplash.palLeft
					elseif station.practice then GameCopy.bottleSplash.practiceTitle
					elseif result.waves >= Config.BottleSplash.Waves then GameCopy.bottleSplash.allWaves
					else GameCopy.waves(result.waves)
				messages[i] = {
					title = title,
					detail = GameCopy.bottleSplash.doublesFormat:format(result.doubles),
					tickets = pay.tickets,
					note = if result.leaver == i then nil else note or pay.note,
					done = pay.done,
					half = pay.half,
				}
			end
		end
	else
		local a, b = players[1], players[2]
		local m1, m2 = 1, 1
		if a and b then
			m1, m2 = TicketService.recordPair(a, b, gameType)
		end
		local mults = { m1, m2 }
		for i = 1, 2 do
			local p = players[i]
			if p then
				local base, title, detail = 0, "", ""
				if result.draw then
					base, title, detail = cfg.draw or 0, "Draw", "Nobody wins this one."
					outcomes[i] = "draw"
				elseif result.winner == i then
					outcomes[i] = if result.forfeit then "forfeitWin" else "win"
					base = if result.forfeit then cfg.forfeitWin else cfg.win
					title = "You win!"
					detail = if result.forfeit then displayName(players[3 - i]) .. " forfeited." else ("You beat %s."):format(displayName(players[3 - i]))
				else
					outcomes[i] = if result.forfeit then "forfeit" else "loss"
					title = if result.forfeit then "You forfeited" else "You lose"
					detail = if result.forfeit then "Forfeits pay nothing." else displayName(players[3 - i]) .. " wins."
				end
				local pay = if botMatch then { tickets = 0, note = nil } else TicketService.payMatch(p, base, mults[i], gameType)
				messages[i] = { title = title, detail = detail, tickets = pay.tickets, note = if base > 0 then pay.note else nil }
			end
		end
	end

	for i, msg in messages do
		local p = players[i]
		if p and p.Parent then
			-- "Play again together" (R-0082): the card offers it with the partner's name and id for the face chip (no other data).
			local partner = if together then players[3 - i] else nil
			if partner then
				msg.together = { name = partner.DisplayName, userId = partner.UserId }
			end
			-- The scores above are the ones the server computed or replayed.
			if scores[i] then
				msg.best = BoardService.record(p, gameType, scores[i])
			end
			-- Mastery XP (R-0048 P3): prestige only, from the server's own result. A win, a podium place or a new best is the bonus.
			local opponents = {}
			for j, other in players do
				if j ~= i and other then
					table.insert(opponents, other.UserId)
				end
			end
			-- A podium place is one of the top three and never last, so a 2 or 3 player race does not give everyone the bonus.
			local podium = gameType == "MountainRacers" and (result.count or 1) > 1 and scores[i] ~= nil and scores[i] <= math.min(3, result.count - 1)
			local okXp, line = pcall(MasteryService.onMatch, p, {
				game = gameType,
				outcome = outcomes[i],
				seconds = os.clock() - (station.startedAt or os.clock()),
				bonus = outcomes[i] == "win" or podium or msg.best ~= nil,
				opponents = opponents,
			})
			msg.xp = if okXp then MasteryService.resultLine(line) else nil
			msg.game = name
			MatchResult:FireClient(p, msg)
		end
	end
	return outcomes, scores
end

-- The game name used in analytics fields: a solo Mountain Racers run is
-- logged as practice.
local function analyticsKey(gameType: string, playerCount: number): string
	return if gameType == "MountainRacers" and playerCount == 1 then "MountainRacersPractice" else gameType
end

-- Puts match state on the station model for the boards (see ctx.publish).
local function publishBoard(station: Station, data: { [string]: any })
	local published = station.published or {}
	station.published = published
	station.boardToken = (station.boardToken or 0) + 1
	for key, value in data do
		if type(key) == "string" and (type(value) == "string" or type(value) == "number" or type(value) == "boolean") then
			station.model:SetAttribute(key, value)
			published[key] = true
		end
	end
end

-- A match that published ends as "over" with its winner, stays up for a few seconds, then the board goes back to idle.
local function finishBoard(station: Station, result: any)
	if not station.published or next(station.published) == nil then
		return
	end
	publishBoard(station, {
		Phase = "over",
		Winner = if type(result) == "table" and type(result.winner) == "number" then result.winner else 0,
		Forfeit = type(result) == "table" and result.forfeit == true,
	})
	local token = station.boardToken
	task.delay(Config.Scoreboards.GameOverSeconds, function()
		if station.boardToken ~= token or station.match or not station.published then
			return -- another match has published since
		end
		for key in station.published do
			station.model:SetAttribute(key, nil)
		end
		station.published = nil
	end)
end

local function endMatch(station: Station, result: any)
	if station.ending then
		return
	end
	station.ending = true
	local botMatch = station.botSeat ~= nil -- read before the seat is freed: the payout below needs it
	station.botSeat = nil
	local match = station.match
	finishBoard(station, result)
	station.match = nil
	station.matchId = nil
	ZonePropDress.setDisplay(station.model, true) -- a board table's idle pieces come back (R-0063)
	if match and match.destroy then
		match:destroy()
	end
	-- Players still seated, in match order (a player who left gets nothing).
	local players: { Player? } = {}
	local roster: { Player } = station.roster or {}
	for i, p in roster do
		local entry = seatedAt[p]
		if entry and entry.station == station then
			players[i] = p
		end
	end
	-- The seat each match index sat in, for "Play again together" (same seat index, D5).
	local seatOf: { [number]: number } = {}
	local rosterIndex: { [number]: number } = station.rosterIndex or {}
	for seatIndex, matchIndex in rosterIndex do
		seatOf[matchIndex] = seatIndex
	end
	local humansAtEnd = 0
	for i in roster do
		if players[i] then
			humansAtEnd += 1
		end
	end
	local together = SeatRules.playTogetherOffered({
		gameType = station.gameType,
		humans = humansAtEnd,
		rosterSize = #roster,
		botMatch = botMatch,
		practice = station.practice == true,
		forfeit = type(result) == "table" and result.forfeit == true,
		leaver = if type(result) == "table" then result.leaver else nil,
	})
	station.roster = nil
	station.rosterIndex = nil
	local outcomes, scores = payout(station, result, players, botMatch, together)
	station.inputs = nil
	station.practice = nil
	local key = analyticsKey(station.gameType, #roster)
	local seconds = math.floor(os.clock() - (station.startedAt or os.clock()))
	local humans = 0 -- players still here at the end: a "together" quest needs another one
	for i in roster do
		if players[i] then
			humans += 1
		end
	end
	for i, p in roster do
		if players[i] then
			local bucket = Analytics.bucket(p)
			Analytics.custom(p, "MatchFinished", seconds, key, outcomes[i] or "done", bucket)
			if scores[i] then
				Analytics.custom(p, "MatchScore", scores[i], key, nil, bucket)
			end
			Analytics.step(p, "FirstMatchFinished")
			-- The quest board (X2): server results only; a failure here never touches the match.
			task.spawn(QuestService.onMatch, p, {
				game = station.gameType,
				outcome = outcomes[i] or "done",
				score = scores[i],
				humans = humans,
				levels = if station.gameType == "BrickBuddies" then scores[i] else nil,
				seconds = seconds,
			})
			-- The pick meter (fair-claws): a counted game adds play points, after the payout, so it changes no outcome. A bot
			-- match (Studio only) adds none.
			if not botMatch then
				task.spawn(WheelService.onMatch, p, { outcome = outcomes[i] or "done", seconds = seconds })
			end
		elseif p.Parent then
			Analytics.custom(p, "MatchFinished", seconds, key, "left", Analytics.bucket(p))
		end
	end
	-- Remember single-player cabinets so the results panel can offer Play Again.
	if seatCount(station) == 1 and players[1] then
		lastSolo[players[1] :: Player] = SeatRules.remember(station, os.clock())
	end
	for i = 1, seatCount(station) do
		local p = station.occupants[i]
		clearSeat(station, i)
		if p then
			unseat(p)
		end
	end
	station.ending = false
	setPrompts(station)
	if together then
		openPlayTogether(station, { players[1] :: Player, players[2] :: Player }, seatOf)
	end
end

-- Match start -----------------------------------------------------------------

local function startMatch(station: Station)
	-- Seated players in seat order; lobby games may have empty seats.
	local roster: { Player } = {}
	local rosterIndex = {}
	for i = 1, seatCount(station) do
		local p = station.occupants[i]
		if p then
			table.insert(roster, p)
			rosterIndex[i] = #roster
		end
	end
	station.roster = roster
	station.rosterIndex = rosterIndex
	station.lobbyEndsAt = nil
	station.lobbyToken += 1
	local matchId = HttpService:GenerateGUID(false)
	station.matchId = matchId
	local matchSeed = Random.new():NextInteger(1, 2147483646)
	local function stillHere(p: Player): boolean
		local entry = seatedAt[p]
		return entry ~= nil and entry.station == station
	end

	local ctx = {
		players = roster,
		matchId = matchId,
		seed = matchSeed, -- generated games (Run and Escape, Mountain Racers) build their course from it
		send = function(index: number?, data: any)
			for i, p in roster do
				if (index == nil or index == i) and stillHere(p) then
					MatchState:FireClient(p, matchId, data)
				end
			end
		end,
		frame = function(data: any)
			for _, p in roster do
				if stillHere(p) then
					ArcadeFrame:FireClient(p, matchId, data)
				end
			end
		end,
		-- Public match state for the boards in the world (client/TableBoards): attributes on the station model, which
		-- replicate to everyone near it. Strings and numbers only; a match that has ended cannot publish.
		publish = function(data: { [string]: any })
			if station.matchId ~= matchId then
				return
			end
			publishBoard(station, data)
		end,
		finish = function(result: any)
			if station.matchId == matchId then
				endMatch(station, result)
			end
		end,
	}

	local names, userIds = {}, {}
	for i, p in roster do
		names[i] = p.DisplayName
		userIds[i] = p.UserId
	end
	local botIndex = if station.botSeat then #roster + 1 else nil -- the bot is the last match seat; it is not in the roster, so it is never paid
	if botIndex then
		names[botIndex] = Config.DevBot.Name
		userIds[botIndex] = 0
	end
	for i, p in roster do
		p:SetAttribute("InGame", true)
		StationState:FireClient(p, { state = "playing" })
		MatchStart:FireClient(p, {
			matchId = matchId,
			gameType = station.gameType,
			gameName = Config.GameNames[station.gameType],
			you = i,
			names = names,
			userIds = userIds,
			seed = matchSeed,
		})
	end
	station.startedAt = os.clock()
	station.inputs = {}
	station.practice = CoopRules.canPractice(station.gameType) and #roster == 1 and not botIndex
	local key = analyticsKey(station.gameType, #roster)
	for _, p in roster do
		local bucket = Analytics.bucket(p)
		Analytics.custom(p, "MatchStarted", #roster, key, Telemetry.runWord(p, key), bucket)
		if satAt[p] then
			Analytics.custom(p, "SeatWaited", math.floor(os.clock() - satAt[p]), station.gameType, "started", bucket)
			satAt[p] = nil
		end
		Analytics.step(p, "FirstMatchStarted")
	end
	local match = GameModules[station.gameType].new(ctx)
	station.match = match
	ZonePropDress.setDisplay(station.model, false) -- a board table's idle pieces hide while its match runs (R-0063)
	if botIndex and match.setBot then
		match:setBot(botIndex, Config.DevBot.MoveSeconds)
	end
	setPrompts(station)
	match:start()
end

local function checkStart(station: Station)
	if station.match or station.ending then
		return
	end
	for i = 1, seatCount(station) do
		if not station.occupants[i] and station.botSeat ~= i then
			return
		end
	end
	startMatch(station)
end

-- Leaving --------------------------------------------------------------------

function StationService.leave(player: Player)
	local entry = seatedAt[player]
	if not entry then
		return
	end
	local station, index = entry.station, entry.index
	if station.match then
		-- Leaving mid-match is a forfeit; the match decides what that means.
		-- A match that carries on without the player returns true.
		local matchIndex = if station.rosterIndex then station.rosterIndex[index] or index else index
		local carriesOn = station.match:leave(matchIndex) == true
		if station.match and carriesOn then
			clearSeat(station, index)
			if player.Parent then
				StationState:FireClient(player, { state = "none" })
			end
			unseat(player)
		elseif station.match then
			-- If the match didn't end itself, end it on the leaver's behalf.
			endMatch(station, { winner = 3 - matchIndex, forfeit = true })
		end
	else
		if satAt[player] then
			Analytics.custom(player, "SeatWaited", math.floor(os.clock() - satAt[player]), station.gameType, "gaveUp", Analytics.bucket(player))
			satAt[player] = nil
		end
		clearSeat(station, index)
		if player.Parent then
			StationState:FireClient(player, { state = "none" })
		end
		unseat(player)
		-- An empty lobby stops counting down.
		if station.lobbyEndsAt and next(station.occupants) == nil then
			station.lobbyEndsAt = nil
			station.lobbyToken += 1
		end
		if next(station.occupants) == nil then
			station.practiceNowUsed = nil
		end
	end
end

-- "Play with bot" (R-0078) ---------------------------------------------------------

-- Whether `player` may start the practice round now at `station`: the pure rule in CoopRules, fed only from server state.
practiceNowAllowed = function(station: Station, player: Player): boolean
	local entry = seatedAt[player]
	local occupants = 0
	for _ in station.occupants do
		occupants += 1
	end
	return (
		CoopRules.practiceNowAllowed({
			gameType = station.gameType,
			seated = entry ~= nil and entry.station == station,
			occupants = occupants,
			seats = seatCount(station),
			matchRunning = station.match ~= nil or station.ending,
			botSeat = station.botSeat,
			used = station.practiceNowUsed == true,
		})
	)
end

-- A lone player at a co-op practice game asks to start now with no 20 s wait. The request carries nothing; the station is the
-- one the server seated the player at. The flag is set before startMatch, so a spam of requests starts one round only, even when
-- startMatch raises an error before it sets station.match.
local function startPracticeNow(player: Player)
	local entry = seatedAt[player]
	local station = entry and entry.station
	if not station or not practiceNowAllowed(station, player) then
		return
	end
	station.practiceNowUsed = true
	startMatch(station)
end

-- "Play again together" (R-0082) -------------------------------------------------------

-- Takes a vote off the books (the remote ignores its players from now on). Returns false if it was already closed.
local function closeVote(v: Vote): boolean
	if v.closed then
		return false
	end
	v.closed = true
	for _, p in v.players do
		if votes[p] == v then
			votes[p] = nil
		end
	end
	if stationVotes[v.station] == v then
		stationVotes[v.station] = nil
	end
	return true
end

local function logVote(v: Vote, outcome: string)
	for _, p in v.players do
		if p.Parent then
			Analytics.custom(p, "PlayTogether", 1, v.station.gameType, outcome, Analytics.bucket(p))
		end
	end
end

local function tellEnded(v: Vote)
	for _, p in v.players do
		if p.Parent then
			PlayTogether:FireClient(p, { state = "ended" })
		end
	end
end

-- Ends a vote that did not start a match: both cards fall back to Done. `outcome` is declined, timeout, taken or left.
finishVote = function(v: Vote, outcome: string)
	if not closeVote(v) then
		return
	end
	logVote(v, outcome)
	tellEnded(v)
end

-- Whether `player` may still take part, and if not, the outcome word for analytics. Server state only.
local function voteCheck(v: Vote, player: Player): (boolean, string?)
	local station = v.station
	local index = v.seat[player]
	local root = player.Parent and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local distance = if root and index then (root.Position - station.seats[index].Position).Magnitude else nil
	local now = os.clock()
	local seatFree = index ~= nil and station.occupants[index] == nil and station.match == nil and not station.ending
	local ok = SeatRules.playTogetherAllowed({
		inVote = votes[player] == v,
		now = now,
		closesAt = v.closesAt,
		distance = distance,
		seated = seatedAt[player] ~= nil,
		seatFree = seatFree,
	})
	if ok then
		return true, nil
	end
	if now >= v.closesAt then
		return false, "timeout"
	end
	if seatedAt[player] ~= nil or not seatFree then
		return false, "taken"
	end
	return false, "left"
end

-- Sitting ----------------------------------------------------------------------

-- `source` ("prompt", "playAgain" or "dev") is printed in Studio so an
-- unexpected seat can be traced.
local function sit(station: Station, index: number, player: Player, source: string)
	if seatedAt[player] or station.occupants[index] or station.match or station.ending then
		return
	end
	local humanoid = humanoidOf(player)
	if not humanoid or humanoid.Health <= 0 or humanoid.SeatPart then
		return
	end
	-- Payouts need a profile, and taking the save lock can take a while.
	if not DataService.get(player) then
		Net.event("Notice"):FireClient(player, "Loading your tickets… try again in a moment.")
		return
	end
	local seat = station.seats[index]
	if RunService:IsStudio() then
		print("[StationService] seating", player.Name, "at", station.model.Name, "via", source)
	end
	lastSolo[player] = nil
	-- Sitting anywhere ends this player's "Play again together" vote; a third player taking a seat here ends the pair's vote.
	local mine = votes[player]
	if mine then
		finishVote(mine, "taken")
	end
	local here = stationVotes[station]
	if here then
		finishVote(here, "taken")
	end
	seatedAt[player] = { station = station, index = index }
	station.occupants[index] = player
	setPrompts(station)
	seat:Sit(humanoid)
	player:SetAttribute("InGame", true)
	if seatCount(station) > 1 then
		satAt[player] = os.clock()
	end
	Analytics.step(player, "FirstSit")
	-- A co-op station also waits for a partner for a short time; alone after that, the round starts as practice (R-0073).
	local lobby = (Config.LobbySeconds :: any)[station.gameType]
	local coopWait = if CoopRules.canPractice(station.gameType) and seatCount(station) > 1 then Config.CoopPractice.WaitSeconds else nil
	lobby = lobby or coopWait
	if lobby and not station.lobbyEndsAt then
		station.practiceNowUsed = nil -- a new wait takes one new "Play with bot" request
		station.lobbyEndsAt = workspace:GetServerTimeNow() + lobby
		station.lobbyToken += 1
		local token = station.lobbyToken
		task.delay(lobby, function()
			if station.lobbyToken == token and not station.match and not station.ending and next(station.occupants) ~= nil then
				startMatch(station)
			end
		end)
	end
	if seatCount(station) > 1 then
		-- Everyone waiting sees the same countdown. A lone player at a practice game also gets "Play with bot" (R-0078); the
		-- same rule decides the request, so the button shows only when the server would accept it.
		for _, p in station.occupants do
			StationState:FireClient(p, {
				state = "waiting",
				game = Config.GameNames[station.gameType],
				startsAt = station.lobbyEndsAt,
				practiceLine = if coopWait then GameCopy.coop.practiceLine else nil,
				botOffer = if coopWait and practiceNowAllowed(station, p) then GameCopy.coop.playWithBot else nil,
			})
		end
	end
	checkStart(station)
end

-- Both said yes: the server checks both players again, then seats only those two, each in their old seat. If either cannot sit,
-- the other is stood up and both cards fall back to Done (D6). The vote is closed before seating, so sit() does not end it.
local function startTogether(v: Vote)
	for _, p in v.players do
		local ok, why = voteCheck(v, p)
		if not ok then
			finishVote(v, why or "taken")
			return
		end
	end
	closeVote(v)
	local station = v.station
	for _, p in v.players do
		sit(station, v.seat[p], p, "playTogether")
	end
	local seatedBoth = true
	for _, p in v.players do
		local entry = seatedAt[p]
		if not entry or entry.station ~= station then
			seatedBoth = false
		end
	end
	if not seatedBoth then
		for _, p in v.players do
			local entry = seatedAt[p]
			if entry and entry.station == station then
				satAt[p] = nil -- the server stands this player up: not a "gaveUp" wait (review code 2)
				StationService.leave(p)
			end
		end
		logVote(v, "taken")
		tellEnded(v)
		return
	end
	logVote(v, "accepted")
	for _, p in v.players do
		PlayTogether:FireClient(p, { state = "start" })
	end
end

-- Opens the vote after endMatch stood the pair up. A watcher checks distance, seats and the window every CheckSeconds.
openPlayTogether = function(station: Station, pair: { Player }, seatOf: { [number]: number })
	for _, p in pair do
		local old = votes[p]
		if old then
			finishVote(old, "taken")
		end
	end
	local oldHere = stationVotes[station]
	if oldHere then
		finishVote(oldHere, "taken")
	end
	local v: Vote = {
		station = station,
		vote = MogTimeline.newRematchVote({ pair[1].UserId, pair[2].UserId }),
		players = pair,
		seat = { [pair[1]] = seatOf[1] or 1, [pair[2]] = seatOf[2] or 2 },
		calls = {},
		closesAt = os.clock() + Config.PlayTogether.Seconds,
		closed = false,
	}
	v.vote:open(v.closesAt)
	votes[pair[1]] = v
	votes[pair[2]] = v
	stationVotes[station] = v
	task.spawn(function()
		while not v.closed do
			task.wait(Config.PlayTogether.CheckSeconds)
			if v.closed then
				return
			end
			for _, p in v.players do
				local ok, why = voteCheck(v, p)
				if not ok then
					finishVote(v, why or "left")
					return
				end
			end
		end
	end)
end

-- A client's answer: yes (true) or no (false). Ignored unless it is a boolean from a player in an open vote. A no always ends the
-- vote for both (review roblox 1: a spam of yes must never use up the budget a later no needs). A repeat yes changes nothing and is
-- not counted; only new yes calls count toward MaxVotes.
local function onPlayTogether(player: Player, yes: any)
	if type(yes) ~= "boolean" then
		return
	end
	local v = votes[player]
	if not v or v.closed then
		return
	end
	if not yes then
		finishVote(v, "declined")
		return
	end
	if v.vote.votes[player.UserId] == true then
		return -- already said yes
	end
	local calls = (v.calls[player] or 0) + 1
	v.calls[player] = calls
	if calls > Config.PlayTogether.MaxVotes then
		return
	end
	local ok, why = voteCheck(v, player)
	if not ok then
		finishVote(v, why or "left")
		return
	end
	local answer = v.vote:cast(player.UserId, true, os.clock())
	if answer == "pending" then
		PlayTogether:FireClient(player, { state = "waiting" })
		for _, other in v.players do
			if other ~= player and other.Parent then
				PlayTogether:FireClient(other, { state = "partnerReady" })
			end
		end
	elseif answer == "start" then
		startTogether(v)
	else
		finishVote(v, "timeout")
	end
end

-- A join that carries the results-card invite tag logs one JoinedFromInvite, with no inviter id (R-0082 c4).
function StationService.noteJoin(player: Player, joinData: any)
	if InviteRules.fromInvite(joinData) then
		Analytics.custom(player, "JoinedFromInvite", 1, Analytics.bucket(player))
	end
end

-- Sits a player at a station's seat, as if they used its prompt. Used by
-- Studio dev commands.
function StationService.sitAt(model: Model, index: number, player: Player): string
	local station = stations[model]
	if not station then
		return "not a registered station"
	end
	sit(station, index, player, "dev")
	return if seatedAt[player] then "seated" else "could not sit (seat taken or match running?)"
end

-- Studio only (DevCommands "botseat"): fills the empty seat of the board-game station the player sits at with a scripted bot and
-- starts the match through the normal path (startMatch). The bot is not a Player: it has no seat model, no profile and no payout.
-- It plays through TurnGame (setBot). Leaving or forfeiting ends the match as with a human; endMatch frees the bot seat.
function StationService.seatBot(player: Player): string
	if not RunService:IsStudio() then
		return "bot seats run in Studio only"
	end
	local entry = seatedAt[player]
	if not entry then
		return "sit at a board game first"
	end
	local station = entry.station
	if not (Config.DevBot.Games :: any)[station.gameType] then
		return "no bot for " .. station.gameType
	end
	if station.match or station.ending or station.botSeat then
		return "a match is already running here"
	end
	local free = nil
	for i = 1, seatCount(station) do
		if not station.occupants[i] then
			if free then
				return "more than one free seat"
			end
			free = i
		end
	end
	if not free then
		return "no free seat"
	end
	station.botSeat = free
	checkStart(station)
	if not station.match then
		station.botSeat = nil
		return "the match did not start"
	end
	return ("bot seated at %s seat %d"):format(station.model.Name, free)
end

local function register(model: Instance)
	if not model:IsA("Model") or stations[model] then
		return
	end
	local gameType = model:GetAttribute("GameType")
	if type(gameType) ~= "string" or not GameModules[gameType] then
		warn("[StationService] Unknown GameType on", model:GetFullName())
		return
	end
	local station: Station = {
		model = model,
		gameType = gameType,
		seats = {},
		occupants = {},
		match = nil,
		matchId = nil,
		ending = false,
		lobbyToken = 0,
	}
	for i = 1, Config.SeatsRequired[gameType] do
		local seat = model:WaitForChild("Seat" .. i, 10)
		if not seat or not seat:IsA("Seat") then
			warn("[StationService] Missing Seat" .. i .. " in", model:GetFullName())
			return
		end
		seat.CanTouch = false -- only the prompt seats players
		station.seats[i] = seat
		local prompt = seat:FindFirstChild("SitPrompt") :: ProximityPrompt?
		if not prompt then
			local p = Instance.new("ProximityPrompt")
			p.Name = "SitPrompt"
			p.ActionText = "Sit"
			p.ObjectText = Config.GameNames[gameType]
			p.HoldDuration = 0
			p.MaxActivationDistance = 8
			p.RequiresLineOfSight = false
			p.Parent = seat
			prompt = p
		end
		(prompt :: ProximityPrompt).Triggered:Connect(function(player)
			sit(station, i, player, "prompt")
		end)
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local occupant = seat.Occupant
			local p = station.occupants[i]
			if occupant then
				-- Only the station seats players; anyone else who lands here
				-- (by touch or another script) is thrown out.
				local owner = Players:GetPlayerFromCharacter(occupant.Parent)
				if not SeatRules.occupantAllowed(p, owner) then
					eject(occupant, seat, function()
						return seat.Occupant == occupant and not SeatRules.occupantAllowed(station.occupants[i], owner)
					end)
				end
			end
			if not p or station.ending then
				return
			end
			if occupant == nil or occupant ~= humanoidOf(p) then
				StationService.leave(p)
			end
		end)
	end
	stations[model] = station
	setPrompts(station)
end

-- Per-player token buckets for the two input remotes (security audit M1 and M2). A call with no token left
-- is dropped before any game code runs; so is a payload that is not a table or that holds too many values.
local matchLimiter = RemoteGuard.limiter(Config.RemoteGuard.MatchInput)
local arcadeLimiter = RemoteGuard.limiter(Config.RemoteGuard.ArcadeInput)

local function inputAllowed(limiter: any, player: Player, payload: any): boolean
	if type(payload) ~= "table" then
		return false
	end
	if not limiter:allow(player, os.clock()) then
		return false
	end
	return RemoteGuard.withinSize(payload, Config.RemoteGuard.MaxPayloadValues, Config.RemoteGuard.MaxPayloadDepth)
end

function StationService.start()
	-- Telemetry asks where a player is: the game type of the station they sit at (read only).
	Telemetry.addContext(function(player)
		local entry = seatedAt[player]
		return if entry then entry.station.gameType else nil
	end)
	for _, model in CollectionService:GetTagged("GameStation") do
		task.spawn(register, model)
	end
	CollectionService:GetInstanceAddedSignal("GameStation"):Connect(register)

	LeaveSeat.OnServerEvent:Connect(function(player)
		StationService.leave(player)
	end)

	Net.event("PlayAgain").OnServerEvent:Connect(function(player, practiceNow)
		-- A seated player is not asking to sit again. With Net.PracticeNow it is "Play with bot" (R-0078); an old results card sends none.
		if seatedAt[player] then
			if practiceNow == Net.PracticeNow then
				startPracticeNow(player)
			end
			return
		end
		local entry = lastSolo[player]
		local station = entry and entry.station
		if not station or station.occupants[1] or station.match then
			return
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local distance = if root then (root.Position - station.seats[1].Position).Magnitude else nil
		if SeatRules.playAgainAllowed(entry, os.clock(), distance) then
			sit(station, 1, player, "playAgain")
		else
			lastSolo[player] = nil
		end
	end)

	MatchInput.OnServerEvent:Connect(function(player, matchId, payload)
		local entry = seatedAt[player]
		if not entry or entry.station.matchId ~= matchId or not entry.station.match then
			return
		end
		if not inputAllowed(matchLimiter, player, payload) then
			return
		end
		local station = entry.station
		local matchIndex = if station.rosterIndex then station.rosterIndex[entry.index] or entry.index else entry.index
		-- A game answers true for an input that changed something; the server counts those for the co-op idle gate.
		if station.match:input(matchIndex, payload) == true and station.inputs then
			station.inputs[matchIndex] = (station.inputs[matchIndex] or 0) + 1
		end
	end)

	ArcadeInput.OnServerEvent:Connect(function(player, matchId, payload)
		local entry = seatedAt[player]
		if not entry or entry.station.matchId ~= matchId or not entry.station.match then
			return
		end
		local match = entry.station.match
		if match.arcadeInput and inputAllowed(arcadeLimiter, player, payload) then
			local station = entry.station
			local matchIndex = if station.rosterIndex then station.rosterIndex[entry.index] or entry.index else entry.index
			if match:arcadeInput(matchIndex, payload) == true and station.inputs then
				station.inputs[matchIndex] = (station.inputs[matchIndex] or 0) + 1
			end
		end
	end)

	PlayTogether.OnServerEvent:Connect(onPlayTogether)

	Players.PlayerRemoving:Connect(function(player)
		local v = votes[player]
		if v then
			finishVote(v, "left")
		end
		StationService.leave(player)
		lastSolo[player] = nil
		matchLimiter:clear(player)
		arcadeLimiter:clear(player)
	end)

	-- Dying (or respawning) while seated also leaves the seat.
	local function onCharacterRemoving(player: Player)
		local v = votes[player]
		if v then
			finishVote(v, "left")
		end
		StationService.leave(player)
		lastSolo[player] = nil
	end
	-- The join data is read once, in a pcall: only its LaunchData tag is looked at (R-0082 c4).
	local function joinData(player: Player): any
		local ok, data = pcall(function()
			return (player :: any):GetJoinData()
		end)
		return if ok then data else nil
	end
	Players.PlayerAdded:Connect(function(player)
		StationService.noteJoin(player, joinData(player))
		player.CharacterRemoving:Connect(function()
			onCharacterRemoving(player)
		end)
	end)
	for _, player in Players:GetPlayers() do
		StationService.noteJoin(player, joinData(player)) -- players who joined before the service started (review roblox 2)
		player.CharacterRemoving:Connect(function()
			onCharacterRemoving(player)
		end)
	end
end

return StationService
