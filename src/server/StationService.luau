--!nonstrict
-- Seats and matches. Every table or cabinet is a Model tagged "GameStation"
-- with a GameType attribute and Seat1 (and Seat2) children. Players sit with
-- a ProximityPrompt; a match starts once the station's seats are full.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local TicketService = require(script.Parent.TicketService)

local Games = script.Parent.Games
local GameModules: { [string]: any } = {
	Checkers = require(Games.Checkers),
	Mancala = require(Games.Mancala),
	FourInRow = require(Games.FourInRow),
	Snake = require(Games.Snake),
	SpellVolley = require(Games.SpellVolley),
	BrickBuddies = require(Games.BrickBuddies),
	SnackDrop = require(Games.SnackDrop),
	BasketToss = require(Games.BasketToss),
	RunEscape = require(Games.RunEscape),
}

type Station = {
	model: Model,
	gameType: string,
	seats: { Seat },
	occupants: { [number]: Player? },
	match: any?,
	matchId: string?,
	ending: boolean,
}

local StationService = {}

local stations: { [Model]: Station } = {}
local seatedAt: { [Player]: { station: Station, index: number } } = {}
local lastSolo: { [Player]: Station } = {}

local StationState = Net.event("StationState")
local MatchStart = Net.event("MatchStart")
local MatchState = Net.event("MatchState")
local MatchInput = Net.event("MatchInput")
local MatchResult = Net.event("MatchResult")
local LeaveSeat = Net.event("LeaveSeat")
local ArcadeFrame = Net.unreliable("ArcadeFrame")
local ArcadeInput = Net.unreliable("ArcadeInput")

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

local function payout(station: Station, result: any, players: { Player? })
	local gameType = station.gameType
	local cfg = (Config.Payouts :: any)[gameType]
	local name = Config.GameNames[gameType]
	local messages: { [number]: any } = {}

	if gameType == "SnackDrop" then
		local p = players[1]
		if p then
			local pay = TicketService.paySnackDrop(p, result.score)
			messages[1] = {
				title = "Time's up!",
				detail = ("Score %d · %d snacks caught · stunned %d×"):format(result.score, result.caught, result.stuns),
				tickets = pay.tickets,
				note = pay.note,
				replay = true,
			}
		end
	elseif gameType == "BasketToss" then
		local p = players[1]
		if p then
			local pay = TicketService.payBasketToss(p, result.score)
			messages[1] = {
				title = "Time's up!",
				detail = ("Score %d · %d baskets from %d shots"):format(result.score, result.baskets, result.shots),
				tickets = pay.tickets,
				note = pay.note,
				replay = true,
			}
		end
	elseif gameType == "RunEscape" then
		local p = players[1]
		if p then
			local pay = TicketService.payRunEscape(p, result.score)
			local c = result.counts
			messages[1] = {
				title = if result.escaped then "You escaped!" else "Locked in!",
				detail = ("Tokens %d/%d/%d/%d = %d · time bonus %d · score %d"):format(c[1], c[2], c[3], c[4], result.points, result.bonus, result.score),
				tickets = pay.tickets,
				note = pay.note,
				replay = true,
			}
		end
	elseif gameType == "Snake" then
		local p = players[1]
		if p then
			local pay = TicketService.paySnake(p, result.fruit)
			messages[1] = {
				title = "Game over",
				detail = ("You ate %d fruit."):format(result.fruit),
				tickets = pay.tickets,
				note = pay.note,
				replay = true,
			}
		end
	elseif gameType == "BrickBuddies" then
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
				local pay = TicketService.payMatch(p, base, mults[i])
				messages[i] = {
					title = if result.leaver and result.leaver ~= i then "Your partner left" else "Game over",
					detail = ("Levels cleared: %d"):format(result.levelsCleared),
					tickets = pay.tickets,
					note = if result.leaver == i then nil else pay.note,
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
				elseif result.winner == i then
					base = if result.forfeit then cfg.forfeitWin else cfg.win
					title = "You win!"
					detail = if result.forfeit then displayName(players[3 - i]) .. " forfeited." else ("You beat %s."):format(displayName(players[3 - i]))
				else
					title = if result.forfeit then "You forfeited" else "You lose"
					detail = if result.forfeit then "Forfeits pay nothing." else displayName(players[3 - i]) .. " wins."
				end
				local pay = TicketService.payMatch(p, base, mults[i])
				messages[i] = { title = title, detail = detail, tickets = pay.tickets, note = if base > 0 then pay.note else nil }
			end
		end
	end

	for i, msg in messages do
		local p = players[i]
		if p and p.Parent then
			msg.game = name
			MatchResult:FireClient(p, msg)
		end
	end
end

local function endMatch(station: Station, result: any)
	if station.ending then
		return
	end
	station.ending = true
	local match = station.match
	station.match = nil
	station.matchId = nil
	if match and match.destroy then
		match:destroy()
	end
	local players: { Player? } = {}
	for i = 1, seatCount(station) do
		players[i] = station.occupants[i]
	end
	payout(station, result, players)
	-- Remember single-player cabinets so the results panel can offer Play Again.
	if seatCount(station) == 1 and players[1] then
		lastSolo[players[1] :: Player] = station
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
end

-- Match start -----------------------------------------------------------------

local function startMatch(station: Station)
	local roster: { Player } = {}
	for i = 1, seatCount(station) do
		roster[i] = station.occupants[i] :: Player
	end
	local matchId = HttpService:GenerateGUID(false)
	station.matchId = matchId

	local ctx = {
		players = roster,
		matchId = matchId,
		send = function(index: number?, data: any)
			for i, p in roster do
				if (index == nil or index == i) and station.occupants[i] == p then
					MatchState:FireClient(p, matchId, data)
				end
			end
		end,
		frame = function(data: any)
			for i, p in roster do
				if station.occupants[i] == p then
					ArcadeFrame:FireClient(p, matchId, data)
				end
			end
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
		})
	end
	local match = GameModules[station.gameType].new(ctx)
	station.match = match
	setPrompts(station)
	match:start()
end

local function checkStart(station: Station)
	if station.match or station.ending then
		return
	end
	for i = 1, seatCount(station) do
		if not station.occupants[i] then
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
		station.match:leave(index)
		-- If the match didn't end itself, end it on the leaver's behalf.
		if station.match then
			endMatch(station, { winner = 3 - index, forfeit = true })
		end
	else
		clearSeat(station, index)
		if player.Parent then
			StationState:FireClient(player, { state = "none" })
		end
		unseat(player)
	end
end

-- Sitting ----------------------------------------------------------------------

local function sit(station: Station, index: number, player: Player)
	if seatedAt[player] or station.occupants[index] or station.match or station.ending then
		return
	end
	local humanoid = humanoidOf(player)
	if not humanoid or humanoid.Health <= 0 or humanoid.SeatPart then
		return
	end
	local seat = station.seats[index]
	seatedAt[player] = { station = station, index = index }
	station.occupants[index] = player
	setPrompts(station)
	seat:Sit(humanoid)
	player:SetAttribute("InGame", true)
	if seatCount(station) > 1 then
		StationState:FireClient(player, { state = "waiting", game = Config.GameNames[station.gameType] })
	end
	checkStart(station)
end

-- Sits a player at a station's seat, as if they used its prompt. Used by
-- Studio dev commands.
function StationService.sitAt(model: Model, index: number, player: Player): string
	local station = stations[model]
	if not station then
		return "not a registered station"
	end
	sit(station, index, player)
	return if seatedAt[player] then "seated" else "could not sit (seat taken or match running?)"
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
			sit(station, i, player)
		end)
		seat:GetPropertyChangedSignal("Occupant"):Connect(function()
			local p = station.occupants[i]
			if not p or station.ending then
				return
			end
			local humanoid = humanoidOf(p)
			if seat.Occupant == nil or seat.Occupant ~= humanoid then
				StationService.leave(p)
			end
		end)
	end
	stations[model] = station
	setPrompts(station)
end

function StationService.start()
	for _, model in CollectionService:GetTagged("GameStation") do
		task.spawn(register, model)
	end
	CollectionService:GetInstanceAddedSignal("GameStation"):Connect(register)

	LeaveSeat.OnServerEvent:Connect(function(player)
		StationService.leave(player)
	end)

	Net.event("PlayAgain").OnServerEvent:Connect(function(player)
		local station = lastSolo[player]
		if station and not station.occupants[1] and not station.match then
			sit(station, 1, player)
		end
	end)

	MatchInput.OnServerEvent:Connect(function(player, matchId, payload)
		local entry = seatedAt[player]
		if not entry or entry.station.matchId ~= matchId or not entry.station.match then
			return
		end
		if type(payload) ~= "table" then
			return
		end
		entry.station.match:input(entry.index, payload)
	end)

	ArcadeInput.OnServerEvent:Connect(function(player, matchId, payload)
		local entry = seatedAt[player]
		if not entry or entry.station.matchId ~= matchId or not entry.station.match then
			return
		end
		local match = entry.station.match
		if match.arcadeInput and type(payload) == "table" then
			match:arcadeInput(entry.index, payload)
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		StationService.leave(player)
		lastSolo[player] = nil
	end)

	-- Dying (or respawning) while seated also leaves the seat.
	Players.PlayerAdded:Connect(function(player)
		player.CharacterRemoving:Connect(function()
			StationService.leave(player)
		end)
	end)
	for _, player in Players:GetPlayers() do
		player.CharacterRemoving:Connect(function()
			StationService.leave(player)
		end)
	end
end

return StationService
