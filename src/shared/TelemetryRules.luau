--!nonstrict
-- Live telemetry, the pure rules (card live-telemetry, docs/cards/live-telemetry.md): who is sampled, the run number of a game
-- inside a session, and the fixed-word buckets that telemetry events carry. No instances and no services, so Lune can test it.
-- Telemetry events hold only words from AnalyticsEvents.FIELDS: never a name, a UserId, an item id or free text.

local Config = require(script.Parent.Config)

local TelemetryRules = {}

local function cfgOf(cfg: any?): any
	return cfg or Config.Telemetry
end

-- "under30" for the first band the value is below, else "<last>plus" (for example "300plus"). `bands` is ascending.
local function band(value: number, bands: { number }, plusName: string): string
	for _, limit in bands do
		if value < limit then
			return "under" .. limit
		end
	end
	return plusName
end

-- Deterministic sample: the same player is always in or out. The id is used here and never logged or stored.
function TelemetryRules.sampled(userId: number, percent: number): boolean
	if type(userId) ~= "number" or type(percent) ~= "number" then
		return false
	end
	return userId % 100 < percent
end

-- The player attribute value for a sampled player, or nil: 2 = device and perf (SamplePercent), 1 = device only (DevicePercent).
-- Nothing is set while Enabled is false.
function TelemetryRules.level(userId: number, cfg: any?): number?
	local c = cfgOf(cfg)
	if not c.Enabled then
		return nil
	end
	if TelemetryRules.sampled(userId, c.SamplePercent) then
		return 2
	end
	if TelemetryRules.sampled(userId, c.DevicePercent) then
		return 1
	end
	return nil
end

-- A game's run number in this session as a word: "run1", "run2" or "run3plus".
function TelemetryRules.runWord(run: number): string
	if run <= 1 then
		return "run1"
	elseif run == 2 then
		return "run2"
	end
	return "run3plus"
end

-- Games started in a session as a word: "g0", "g1", "g2to4" or "g5plus" (GamesBands = { 1, 2, 5 }).
function TelemetryRules.gamesWord(games: number, cfg: any?): string
	local bands = cfgOf(cfg).GamesBands
	if games < bands[1] then
		return "g0"
	elseif games < bands[2] then
		return "g1"
	elseif games < bands[3] then
		return "g2to4"
	end
	return "g5plus"
end

-- One player's run counter. `bump(game)` counts a started game and returns the run word for it; `games()` is how many games
-- started in all. A new session is a new counter (the caller drops the old one when the player leaves).
function TelemetryRules.newRuns()
	local perGame: { [string]: number } = {}
	local total = 0
	local runs = {}
	function runs.bump(game: string): string
		total += 1
		perGame[game] = (perGame[game] or 0) + 1
		return TelemetryRules.runWord(perGame[game])
	end
	function runs.games(): number
		return total
	end
	return runs
end

-- Server-measured ping in milliseconds: seconds from Player:GetNetworkPing times 1000, rounded, clamped to 0 to PingMaxMs.
-- NaN and a missing value count as 0.
function TelemetryRules.pingMs(seconds: number?, cfg: any?): number
	local ms = if type(seconds) == "number" and seconds == seconds then seconds * 1000 else 0
	return math.clamp(math.floor(ms + 0.5), 0, cfgOf(cfg).PingMaxMs)
end

-- "under80", "under150", "under300" or "300plus" (PingBandsMs).
function TelemetryRules.pingWord(ms: number, cfg: any?): string
	local bands = cfgOf(cfg).PingBandsMs
	return band(ms, bands, bands[#bands] .. "plus")
end

-- Is a periodic event due? `last` is the clock of the previous one (nil for none), `gap` the least seconds between two.
function TelemetryRules.due(last: number?, now: number, gap: number): boolean
	return last == nil or now - last >= gap
end

-- Whole minutes of a session (at least 0), for the SessionEnd value.
function TelemetryRules.minutes(seconds: number): number
	if type(seconds) ~= "number" or seconds ~= seconds or seconds < 0 then
		return 0
	end
	return math.floor(seconds / 60)
end

return TelemetryRules
