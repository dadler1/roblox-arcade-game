--!nonstrict
-- Live telemetry, server side (card live-telemetry, docs/cards/live-telemetry.md). Anonymous numbers about real sessions, sent
-- through Analytics.custom and so through the AnalyticsEvents whitelist: fixed words only, never a name, a UserId or free text.
-- Everything here is OFF while Config.Telemetry.Enabled is false: no event, no attribute. Telemetry never reads or writes saved
-- data and never changes a ticket, a payout or a match result.
--
-- P1 (this file, no remote):
--   * the run number of a game in a session (StationService asks runWord when a match starts);
--   * SessionEnd, once, when a player leaves (minutes, games bucket, playtime bucket);
--   * PerfPing for sampled players, at most once per Config.Telemetry.SampleSeconds, with the server's own context.

local Players = game:GetService("Players")

local Config = require(game.ReplicatedStorage.Shared.Config)
local TelemetryRules = require(game.ReplicatedStorage.Shared.TelemetryRules)
local AnalyticsEvents = require(script.Parent.AnalyticsEvents)
local Analytics = require(script.Parent.Analytics)

local Telemetry = {}

local runs: { [Player]: any } = {} -- per player: the TelemetryRules.newRuns counter of this session
local joinedAt: { [Player]: number } = {} -- os.clock() when the player arrived
local lastPing: { [Player]: number } = {} -- os.clock() of the last PerfPing
local contexts: { (Player) -> string? } = {} -- where a player is, asked in the order they were added

function Telemetry.enabled(): boolean
	return Config.Telemetry.Enabled == true
end

-- The MatchStarted field 2 word for this player and game: "run1", "run2" or "run3plus". nil while telemetry is off, so the
-- event is then logged exactly as before. `game` is the analytics game key.
function Telemetry.runWord(player: Player, game: string): string?
	if not Telemetry.enabled() then
		return nil
	end
	-- Never lets telemetry break a match start: any error means no word.
	local ok, word = pcall(function()
		if not player.Parent then
			return nil -- already gone: keep no state for them
		end
		local counter = runs[player]
		if not counter then
			counter = TelemetryRules.newRuns()
			runs[player] = counter
		end
		return counter.bump(game)
	end)
	return if ok then word else nil
end

-- A service that knows where a player is adds a reader: it returns a game type, "mog" or nil. The server decides the context;
-- a client never sends one.
function Telemetry.addContext(reader: (Player) -> string?)
	table.insert(contexts, reader)
end

-- "lobby", "mog" or a game type: the first reader that knows, else "lobby". A word outside the whitelist becomes "lobby".
function Telemetry.contextOf(player: Player): string
	for _, reader in contexts do
		local ok, word = pcall(reader, player)
		if ok and type(word) == "string" and table.find(AnalyticsEvents.FIELDS.PerfPing[1], word) then
			return word
		end
	end
	return "lobby"
end

local function bucketOf(player: Player): string
	local ok, word = pcall(Analytics.bucket, player)
	return if ok then word else "under20m"
end

-- One PerfPing pass: every sampled player who is due gets one event. `now` is os.clock(). The UserId only picks the sample and
-- is not in the event.
function Telemetry.pingAll(now: number)
	local cfg = Config.Telemetry
	if not cfg.Enabled then
		return
	end
	for _, player in Players:GetPlayers() do
		if TelemetryRules.sampled(player.UserId, cfg.SamplePercent) and TelemetryRules.due(lastPing[player], now, cfg.SampleSeconds) then
			lastPing[player] = now
			local ok, seconds = pcall(player.GetNetworkPing, player)
			local ms = TelemetryRules.pingMs(if ok then seconds else nil)
			Analytics.custom(player, "PerfPing", ms, Telemetry.contextOf(player), "unknown", TelemetryRules.pingWord(ms))
		end
	end
end

-- The session is over: one SessionEnd, then the player's state is dropped (a new session is a new counter).
local function onRemoving(player: Player)
	if Telemetry.enabled() then
		local counter = runs[player]
		local minutes = TelemetryRules.minutes(os.clock() - (joinedAt[player] or os.clock()))
		Analytics.custom(player, "SessionEnd", minutes, "unknown", TelemetryRules.gamesWord(if counter then counter.games() else 0), bucketOf(player))
	end
	runs[player] = nil
	joinedAt[player] = nil
	lastPing[player] = nil
end

function Telemetry.start()
	for _, player in Players:GetPlayers() do
		joinedAt[player] = os.clock()
	end
	Players.PlayerAdded:Connect(function(player)
		joinedAt[player] = os.clock()
	end)
	-- Started before DataService (Main.server), so the playtime bucket is read while the profile still exists.
	Players.PlayerRemoving:Connect(onRemoving)
	task.spawn(function()
		while true do
			task.wait(Config.Telemetry.SampleSeconds)
			local ok, err = pcall(Telemetry.pingAll, os.clock())
			if not ok then
				warn("[Telemetry]", err)
			end
		end
	end)
end

return Telemetry
