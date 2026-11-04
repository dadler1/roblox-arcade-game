--!nonstrict
-- The aura title ladder (card aura-battles, P1): ten rungs from Aura Farmer at 500 to Aura God at 100,000, keyed to
-- auraBest (the best shown aura ever, which only rises). The thresholds are Config.Aura.Titles; the names live here.
-- No Instances, no tickets, no prices: a title is a name and nothing more.

local Config = require(script.Parent.Config)

local AuraTitles = {}

export type Rung = { index: number, at: number, name: string }

local NAMES = {
	"Aura Farmer",
	"Aura Spark",
	"Aura Glow",
	"Aura Wave",
	"Aura Blazer",
	"Aura Star",
	"Aura Boss",
	"Aura Legend",
	"Aura Royal",
	"Aura God",
}

-- Everyone wears a title on the plate (Daniel, 2026-11-03): below the first rung it is the starter. It is not a rung (no threshold,
-- no toast, `forBest` still answers nil below 500); the server publishes it as `AuraRung` 0.
AuraTitles.Starter = { index = 0, at = 0, name = "Aura Rookie" } :: Rung

-- The fallback text if "Aura God" is ever refused by a filter or a name check.
AuraTitles.TopFallback = "Aura Legend"

local rungs: { Rung } = {}
for index, at in Config.Aura.Titles do
	table.insert(rungs, { index = index, at = at, name = NAMES[index] })
end
AuraTitles.Rungs = rungs

local function finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- The highest rung a best-ever aura has reached, or nil below the first rung (and for a bad value).
function AuraTitles.forBest(auraBest: number): Rung?
	if not finite(auraBest) then
		return nil
	end
	local found = nil
	for _, rung in rungs do
		if auraBest >= rung.at then
			found = rung
		end
	end
	return found
end

-- The title a plate shows for a published `AuraRung` (0 is the starter), or nil for anything else.
function AuraTitles.forPlate(rungIndex: any): Rung?
	if rungIndex == 0 then
		return AuraTitles.Starter
	end
	if type(rungIndex) == "number" then
		return rungs[rungIndex]
	end
	return nil
end

-- The next rung to reach, or nil at the top.
function AuraTitles.nextRung(auraBest: number): Rung?
	local reached = AuraTitles.forBest(auraBest)
	if reached == nil then
		return rungs[1]
	end
	return rungs[reached.index + 1]
end

-- How far a best-ever aura is from the next rung, from 0 to 1 (1 at the top), for the HUD bar.
function AuraTitles.progress(auraBest: number): number
	if not finite(auraBest) then
		return 0
	end
	local reached = AuraTitles.forBest(auraBest)
	local nextOne = AuraTitles.nextRung(auraBest)
	if nextOne == nil then
		return 1
	end
	local from = if reached then reached.at else 0
	return math.clamp((auraBest - from) / (nextOne.at - from), 0, 1)
end

return AuraTitles
