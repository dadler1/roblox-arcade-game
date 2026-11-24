--!nonstrict
-- Live telemetry, the pure rules (card live-telemetry, docs/cards/live-telemetry.md): who is sampled, the run number of a game
-- inside a session, and the fixed-word buckets that telemetry events carry. No instances and no services, so Lune can test it.
-- Telemetry events hold only words from AnalyticsEvents.FIELDS: never a name, a UserId, an item id or free text.

local Config = require(script.Parent.Config)
local HudStepAside = require(script.Parent.HudStepAside)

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

-- P2: the client report ---------------------------------------------------------------------------------------------------
-- A report is a flat table. The server never trusts a class or a context word from it: it reclassifies the device from the raw
-- booleans and sizes and decides the context itself.
local DEVICE_BOOLS = { touch = true, kb = true, pad = true, tv = true }
local DEVICE_NUMBERS = { w = true, h = true }
local PERF_NUMBERS = { fps = true, low = true, mem = true }

local function finite(v: any): boolean
	return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge
end

-- Checks and clamps one report. Returns true, kind ("device" or "perf"), a clean copy; or false, a reason word. The reasons are the
-- drop counters of the receiver: "shape" (not a flat table), "keys" (too many), "key" (unknown or not a string), "type" (a string,
-- a nested table, NaN or infinity), "missing", "mixed" (device and perf keys together), "low" (low above fps).
function TelemetryRules.validate(report: any, cfg: any?): (boolean, string, any?)
	local c = cfgOf(cfg)
	if type(report) ~= "table" or getmetatable(report) ~= nil then
		return false, "shape"
	end
	local count, device, perf = 0, 0, 0
	local clean = {}
	for key, value in report do
		count += 1
		if count > c.MaxKeys then
			return false, "keys"
		end
		if type(key) ~= "string" then
			return false, "key"
		end
		if DEVICE_BOOLS[key] then
			if type(value) ~= "boolean" then
				return false, "type"
			end
			device += 1
		elseif DEVICE_NUMBERS[key] then
			if not finite(value) then
				return false, "type"
			end
			device += 1
		elseif PERF_NUMBERS[key] then
			if not finite(value) then
				return false, "type"
			end
			perf += 1
		else
			return false, "key"
		end
		clean[key] = value
	end
	if device > 0 and perf > 0 then
		return false, "mixed"
	end
	if device > 0 then
		if clean.w == nil or clean.h == nil then
			return false, "missing"
		end
		clean.touch, clean.kb, clean.pad, clean.tv = clean.touch == true, clean.kb == true, clean.pad == true, clean.tv == true
		clean.w = math.clamp(math.floor(clean.w + 0.5), c.SizeMin, c.SizeMax)
		clean.h = math.clamp(math.floor(clean.h + 0.5), c.SizeMin, c.SizeMax)
		return true, "device", clean
	end
	if perf > 0 then
		if clean.fps == nil or clean.low == nil or clean.mem == nil then
			return false, "missing"
		end
		if clean.low > clean.fps then
			return false, "low"
		end
		clean.fps = math.clamp(math.floor(clean.fps + 0.5), c.FpsMin, c.FpsMax)
		clean.low = math.clamp(math.floor(clean.low + 0.5), c.FpsMin, c.FpsMax)
		clean.mem = math.clamp(math.floor(clean.mem + 0.5), c.MemMinMb, c.MemMaxMb)
		return true, "perf", clean
	end
	return false, "missing"
end

-- Is this a real screen size? A client's camera can report 1 x 1 (or 0 x 0) for its first frames; a device report sent then would
-- be logged as a phone. Both sides must reach SizeMin, the same floor the server clamps to.
function TelemetryRules.viewportReady(w: number, h: number, cfg: any?): boolean
	local min = cfgOf(cfg).SizeMin
	return finite(w) and finite(h) and w >= min and h >= min
end

-- "console" (ten-foot interface), "phone" (touch, no keyboard, short side under HudStepAside.PhoneShortSide), "tablet" (the same,
-- larger) or "desktop". `clean` is a device report from validate.
function TelemetryRules.deviceClass(clean: any): string
	if clean.tv then
		return "console"
	end
	if clean.touch and not clean.kb then
		return if math.min(clean.w, clean.h) < HudStepAside.PhoneShortSide then "phone" else "tablet"
	end
	return "desktop"
end

-- "touch", "keyboard" or "gamepad": the main input of a device report.
function TelemetryRules.inputWord(clean: any): string
	if clean.tv then
		return "gamepad"
	elseif clean.touch and not clean.kb then
		return "touch"
	elseif clean.kb then
		return "keyboard"
	elseif clean.pad then
		return "gamepad"
	end
	return "keyboard"
end

-- The short side of the screen as a word: "under400" ... "1100plus" (ScreenBands).
function TelemetryRules.screenWord(shortSide: number, cfg: any?): string
	local bands = cfgOf(cfg).ScreenBands
	return band(shortSide, bands, bands[#bands] .. "plus")
end

-- The low fps as a word: "under20", "under30", "under45" or "45plus" (FpsBands).
function TelemetryRules.fpsWord(fps: number, cfg: any?): string
	local bands = cfgOf(cfg).FpsBands
	return band(fps, bands, bands[#bands] .. "plus")
end

-- Memory in MB as a word: "under700" ... "2000plus" (MemoryBandsMb).
function TelemetryRules.memWord(mb: number, cfg: any?): string
	local bands = cfgOf(cfg).MemoryBandsMb
	return band(mb, bands, bands[#bands] .. "plus")
end

-- The collector's frame counter: which bucket a frame of `ms` milliseconds falls in (1 to #FrameEdgesMs + 1).
function TelemetryRules.frameBucket(ms: number, cfg: any?): number
	local edges = cfgOf(cfg).FrameEdgesMs
	for i, edge in edges do
		if ms < edge then
			return i
		end
	end
	return #edges + 1
end

-- The "low" fps from the frame buckets: the slowest LowShare of frames, each counted at the slow edge of its bucket (the last bucket at
-- FrameCapMs). `counts[i]` is the frames in bucket i. No frames gives nil.
function TelemetryRules.lowFps(counts: { number }, cfg: any?): number?
	local c = cfgOf(cfg)
	local total = 0
	for i = 1, #c.FrameEdgesMs + 1 do
		total += counts[i] or 0
	end
	if total == 0 then
		return nil
	end
	local want = math.max(1, math.ceil(total * c.LowShare))
	local seen = 0
	for i = #c.FrameEdgesMs + 1, 1, -1 do
		seen += counts[i] or 0
		if seen >= want then
			local ms = c.FrameEdgesMs[i] or c.FrameCapMs
			return math.max(c.FpsMin, math.floor(1000 / ms))
		end
	end
	return nil
end

return TelemetryRules
