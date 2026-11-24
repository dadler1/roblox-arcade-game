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
--
-- P2 (one remote, TelemetryReport; off until Config.Telemetry.ClientReports is true, which waits for Daniel to sign
-- docs/review-policy-telemetry.md): a sampled client sends one device report and then a perf report a minute. onReport checks and
-- clamps each (TelemetryRules.validate), decides the context itself and logs DeviceInfo, PerfFps and PerfMemory as fixed words. A
-- report that fails any check is dropped and counted in Telemetry.drops(); nothing is logged, nothing is replied.

local Players = game:GetService("Players")

local Config = require(game.ReplicatedStorage.Shared.Config)
local TelemetryRules = require(game.ReplicatedStorage.Shared.TelemetryRules)
local AnalyticsEvents = require(script.Parent.AnalyticsEvents)
local Analytics = require(script.Parent.Analytics)
local Net = require(game.ReplicatedStorage.Shared.Net)
local RemoteGuard = require(script.Parent.RemoteGuard)

local Telemetry = {}

local runs: { [Player]: any } = {} -- per player: the TelemetryRules.newRuns counter of this session
local joinedAt: { [Player]: number } = {} -- os.clock() when the player arrived
local lastPing: { [Player]: number } = {} -- os.clock() of the last PerfPing
local contexts: { (Player) -> string? } = {} -- where a player is, asked in the order they were added
local reportState: { [Player]: { device: string?, accepted: number, lastPerf: number? } } = {} -- P2: per player, this session
local dropCounts: { [string]: number } = {} -- P2: reports dropped, by reason
local accepted = { device = 0, perf = 0 }
local reportLimiter = RemoteGuard.limiter(Config.RemoteGuard.TelemetryReport)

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

-- The device class a sampled client reported this session ("phone", "tablet", "desktop" or "console"), else "unknown".
function Telemetry.deviceOf(player: Player): string
	local state = reportState[player]
	return if state and state.device then state.device else "unknown"
end

-- The attribute a sampled client reads: 2 = device and perf, 1 = device only. Set only while the client report is on.
local function setAttribute(player: Player)
	local cfg = Config.Telemetry
	if cfg.Enabled and cfg.ClientReports then
		player:SetAttribute("Telemetry", TelemetryRules.level(player.UserId))
	end
end

local function drop(reason: string): boolean
	dropCounts[reason] = (dropCounts[reason] or 0) + 1
	return false
end

-- Reports dropped so far, by reason (a copy), and reports accepted by kind. For the dev console and the specs.
function Telemetry.drops(): { [string]: number }
	return table.clone(dropCounts)
end
function Telemetry.acceptedCounts(): { [string]: number }
	return table.clone(accepted)
end

-- One TelemetryReport from a client. `now` is os.clock(). Returns true when it was logged. Every failure is a drop with a reason; the
-- client gets no reply and cannot tell. The UserId only picks the sample and is in no event.
function Telemetry.onReport(player: Player, report: any, now: number): boolean
	local cfg = Config.Telemetry
	if not (cfg.Enabled and cfg.ClientReports) then
		return drop("off")
	end
	local level = TelemetryRules.level(player.UserId)
	if level == nil then
		return drop("unsampled")
	end
	if not player.Parent then
		return drop("gone") -- a report that arrives after PlayerRemoving must not make state nobody clears
	end
	if not reportLimiter:allow(player, now) then
		return drop("flood")
	end
	local state = reportState[player]
	if not state then
		state = { device = nil, accepted = 0, lastPerf = nil }
		reportState[player] = state
	end
	local ok, kind, clean = TelemetryRules.validate(report)
	if not ok then
		return drop(kind)
	end
	if state.accepted >= cfg.MaxReportsPerSession then
		return drop("cap")
	end
	if kind == "device" then
		if state.device then
			return drop("secondDevice")
		end
		local class = TelemetryRules.deviceClass(clean)
		state.device = class
		state.accepted += 1
		accepted.device += 1
		local short = math.min(clean.w, clean.h)
		Analytics.custom(player, "DeviceInfo", short, class, TelemetryRules.inputWord(clean), TelemetryRules.screenWord(short))
		return true
	end
	if level < 2 then
		return drop("deviceOnly")
	end
	if not TelemetryRules.due(state.lastPerf, now, cfg.MinGapSeconds) then
		return drop("tooSoon")
	end
	state.lastPerf = now
	state.accepted += 1
	accepted.perf += 1
	local context, device = Telemetry.contextOf(player), Telemetry.deviceOf(player)
	Analytics.custom(player, "PerfFps", clean.fps, context, device, TelemetryRules.fpsWord(clean.low))
	Analytics.custom(player, "PerfMemory", clean.mem, context, device, TelemetryRules.memWord(clean.mem))
	return true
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
			Analytics.custom(player, "PerfPing", ms, Telemetry.contextOf(player), Telemetry.deviceOf(player), TelemetryRules.pingWord(ms))
		end
	end
end

-- The session is over: one SessionEnd, then the player's state is dropped (a new session is a new counter).
local function onRemoving(player: Player)
	if Telemetry.enabled() then
		local counter = runs[player]
		local minutes = TelemetryRules.minutes(os.clock() - (joinedAt[player] or os.clock()))
		Analytics.custom(
			player,
			"SessionEnd",
			minutes,
			Telemetry.deviceOf(player),
			TelemetryRules.gamesWord(if counter then counter.games() else 0),
			bucketOf(player)
		)
	end
	runs[player] = nil
	joinedAt[player] = nil
	lastPing[player] = nil
	reportState[player] = nil
	reportLimiter:clear(player)
end

function Telemetry.start()
	for _, player in Players:GetPlayers() do
		joinedAt[player] = os.clock()
		setAttribute(player)
	end
	Players.PlayerAdded:Connect(function(player)
		joinedAt[player] = os.clock()
		setAttribute(player)
	end)
	Net.event("TelemetryReport").OnServerEvent:Connect(function(player, report)
		-- Never lets a bad report raise: telemetry has no say in play.
		local ok, err = pcall(Telemetry.onReport, player, report, os.clock())
		if not ok then
			drop("error")
			warn("[Telemetry]", err)
		end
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
