--!nonstrict
-- The Aura track of the Mastery list (R-0048 P3): the aura title ladder shown as one more track beside the games, read through
-- this thin adapter so Mastery never edits or calls into the aura code. It only READS AuraTitles (a name list keyed to the
-- best-ever aura) and takes the number as an argument; it writes nothing, grants nothing and is not wired into MogService,
-- AuraService or either aura ledger. The rungs, thresholds and plate text stay exactly as AuraTitles has them (AC5).

local AuraTitles = require(script.Parent.AuraTitles)

local MasteryAura = {}

export type Rung = { index: number, at: number, name: string, reached: boolean }
export type Track = {
	id: string,
	name: string,
	level: number, -- rungs reached (0 below the first)
	levels: number, -- rungs in the ladder
	fraction: number, -- 0 to 1 toward the next rung (1 at the top)
	auraBest: number,
	rungs: { Rung },
}

-- The Aura track for a best-ever aura (a bad value reads as none reached).
function MasteryAura.track(auraBest: any): Track
	local best = if type(auraBest) == "number" and auraBest == auraBest and auraBest > 0 then auraBest else 0
	local reached = AuraTitles.forBest(best)
	local rungs = {}
	for _, rung in AuraTitles.Rungs do
		table.insert(rungs, { index = rung.index, at = rung.at, name = rung.name, reached = reached ~= nil and rung.index <= reached.index })
	end
	return {
		id = "Aura",
		name = "Aura",
		level = if reached then reached.index else 0,
		levels = #rungs,
		fraction = AuraTitles.progress(best),
		auraBest = best,
		rungs = rungs,
	}
end

return MasteryAura
