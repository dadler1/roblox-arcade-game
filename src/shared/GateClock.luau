--!nonstrict
-- The still clock of the visual release gate (R-0058, docs/releases/README.md). Studio's gate mode (DevCommands "gate") sets
-- ReplicatedStorage.GateMode. The venue's idle motions and the arena clock then read one fixed moment, so two captures of one build
-- match. Without the attribute every value is the live one. The attribute only exists in a Studio playtest.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GateClock = {}

local STILL_TIME = 0 -- the moment the motions show (seconds on their own clock)
local STILL_COUNTDOWN = "2:00" -- the text a running countdown shows

function GateClock.frozen(): boolean
	-- a test fake of the service can lack the method
	return ReplicatedStorage.GetAttribute ~= nil and ReplicatedStorage:GetAttribute("GateMode") == true
end

-- `time()` for a motion that only draws.
function GateClock.now(): number
	return if GateClock.frozen() then STILL_TIME else time()
end

-- A screen's timer text: a running countdown ("1:35") stands still, any other text ("GG", "--:--") passes through.
function GateClock.countdown(text: string): string
	return if GateClock.frozen() and string.match(text, "^%d+:%d%d$") then STILL_COUNTDOWN else text
end

return GateClock
