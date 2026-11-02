--!nonstrict
-- The cabinet high-score boards. Personal bests live in the profile
-- (`bests`); the server's best-of-today is in memory; the all-time top lists
-- are one OrderedDataStore per game, named through DataService.storeName so
-- Studio playtests write to test boards. Only scores the server validated
-- (StationService passes the replayed or simulated result) are recorded, and
-- a score pays no tickets. All-time reads are cached and writes are throttled
-- per game to stay inside data store limits.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local UserService = game:GetService("UserService")

local Shared = game.ReplicatedStorage.Shared
local BestScores = require(Shared.BestScores)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local DataService = require(script.Parent.DataService)

local BoardService = {}

local cfg = Config.BestScores

local stores: { [string]: OrderedDataStore } = {}
local allTime: { [string]: { { name: string, score: number } } } = {} -- the cached all-time top lists
local pending: { [string]: { [number]: number } } = {} -- game -> userId -> best score waiting to be written
local names: { [number]: string } = {}
local today = BestScores.newToday(os.time())
local writeThrottle = BestScores.newThrottle(cfg.WriteGapSeconds)
local dirty = false -- the boards changed since the last broadcast

local BoardData = Net.event("BoardData")

local function isBoardGame(game: string): boolean
	return table.find(cfg.Games, game) ~= nil
end

local function storeFor(game: string): OrderedDataStore?
	if stores[game] then
		return stores[game]
	end
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore(DataService.storeName("Board_" .. game))
	end)
	if ok then
		stores[game] = store
		return store
	end
	return nil
end

-- Display names for user ids, cached. Falls back to "Player".
local function resolveNames(userIds: { number })
	local missing = {}
	for _, id in userIds do
		if not names[id] then
			table.insert(missing, id)
		end
	end
	if #missing == 0 then
		return
	end
	local ok, infos = pcall(function()
		return UserService:GetUserInfosByUserIdsAsync(missing)
	end)
	if ok then
		for _, info in infos do
			names[info.Id] = info.DisplayName
		end
	end
end

-- The payload for clients: the top rows of every board.
local function snapshot(): { [string]: any }
	BestScores.rollover(today, os.time())
	local data = {}
	for _, game in cfg.Games do
		data[game] = {
			today = BestScores.top(today.games[game], cfg.TopCount),
			allTime = allTime[game] or {},
		}
	end
	return data
end

local function broadcast()
	dirty = false
	BoardData:FireAllClients(snapshot())
end

-- Reads every all-time board (at most once a RefreshSeconds).
local function refresh()
	for _, game in cfg.Games do
		local store = storeFor(game)
		if store then
			local ok, page = pcall(function()
				return store:GetSortedAsync(false, cfg.TopCount):GetCurrentPage()
			end)
			if ok then
				local ids = {}
				for _, row in page do
					table.insert(ids, tonumber(row.key) :: number)
				end
				resolveNames(ids)
				local rows = {}
				for _, row in page do
					local id = tonumber(row.key)
					table.insert(rows, { name = names[id] or "Player", score = row.value })
				end
				if HttpService:JSONEncode(rows) ~= HttpService:JSONEncode(allTime[game] or {}) then
					allTime[game] = rows
					dirty = true
				end
			else
				warn("[BoardService] could not read the", game, "board:", page)
			end
		end
	end
end

-- Writes the pending personal bests, at most one batch per game per gap.
local function flush(force: boolean?)
	for game, waiting in pending do
		local store = storeFor(game)
		if store and next(waiting) and (force or BestScores.ready(writeThrottle, game, os.clock())) then
			BestScores.mark(writeThrottle, game, os.clock())
			for userId, score in waiting do
				local ok, err = pcall(function()
					store:UpdateAsync(tostring(userId), function(old)
						return math.max(type(old) == "number" and old or 0, score)
					end)
				end)
				if ok then
					-- A better score queued while this one was in flight stays queued.
					if waiting[userId] == score then
						waiting[userId] = nil
					end
				else
					warn("[BoardService] could not write the", game, "board:", err)
				end
			end
		end
	end
end

-- Records a finished run. `score` must be one the server computed or replayed.
-- Returns { score, previous } when it is a new personal best, else nil.
function BoardService.record(player: Player, game: string, score: number): { score: number, previous: number? }?
	if not isBoardGame(game) or type(score) ~= "number" or score ~= score or score <= 0 or score == math.huge then
		return nil
	end
	local profile = DataService.get(player)
	if not profile then
		return nil
	end
	score = math.floor(score)
	names[player.UserId] = player.DisplayName
	if BestScores.addToday(today, os.time(), game, player.UserId, player.DisplayName, score, cfg.TopCount) then
		dirty = true
	end
	if type(profile.bests) ~= "table" then
		profile.bests = {}
	end
	local previous = profile.bests[game]
	if not BestScores.isPersonalBest(previous, score) then
		return nil
	end
	profile.bests[game] = score
	DataService.push(player)
	-- Temporary profiles are never saved, so they don't enter the all-time board.
	if DataService.canSave(player) then
		pending[game] = pending[game] or {}
		pending[game][player.UserId] = score
	end
	return { score = score, previous = if type(previous) == "number" then previous else nil }
end

function BoardService.start()
	task.spawn(function()
		while true do
			refresh()
			task.wait(cfg.RefreshSeconds)
		end
	end)
	task.spawn(function()
		local sinceBroadcast = 0
		while true do
			task.wait(1)
			if BestScores.rollover(today, os.time()) then
				dirty = true -- a new UTC day: the Today boards are empty
			end
			flush()
			sinceBroadcast += 1
			if dirty and sinceBroadcast >= cfg.BroadcastSeconds then
				sinceBroadcast = 0
				broadcast()
			end
		end
	end)
	-- Bests still waiting for their write are saved before the server closes.
	game:BindToClose(function()
		flush(true)
	end)
	-- A player who joins sees the boards at once.
	Players.PlayerAdded:Connect(function(player)
		BoardData:FireClient(player, snapshot())
	end)
end

return BoardService
