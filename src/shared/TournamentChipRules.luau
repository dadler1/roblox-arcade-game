--!nonstrict
-- What the Aura Tournament banner shows while an arcade game screen may be open (client/Tournament; tests/specs/tournamentchip.spec).
-- The shell reserves a slot (ArcadeShell's TournamentChipSlot, geometry in ArcadeLayout). Pure rules, so Lune tests them:
--   "chip"   a game is open and its slot has room: the one-line chip in the slot;
--   "hidden" a game is open but there is no room (or nothing to say): nothing, until the game closes;
--   "banner" no game is open (the slot is gone: Leave, round end, a new match, a character reset all destroy the shell): the normal banner.

local TournamentChipRules = {}

-- slotLive: the slot exists and is in the game; slotVisible: the shell found room for a chip; phase: "idle", "signup", "results"...
function TournamentChipRules.mode(slotLive: boolean, slotVisible: boolean, phase: string, joined: boolean, status: string?): string
	if not slotLive then
		return "banner"
	end
	if not slotVisible or (phase ~= "signup" and not joined and not status) then
		return "hidden"
	end
	return "chip"
end

-- Whether the banner must step aside: a challenge card (client/Mog) is a decision with a clock on it, and the results card is the
-- screen's one thing to read (card ed225d: the banner used to draw over it, and 2 px over its Close at 401x778). Either one hides the
-- banner and the chip until it is gone. The clash overlay (MogHud) is a third: its round pill sits at the top centre and its own Leave
-- at the top left, so the banner (and its second Leave) lay over them at 1032x1375 (launch-ls2-ls4-studio finding 2).
function TournamentChipRules.steppedAside(challengeCard: boolean, resultsCard: boolean, clashHud: boolean?): boolean
	return challengeCard or resultsCard or clashHud == true
end

-- The chip's one line: short, because the corner is about 100 px wide. `left` is the clock text ("24:50").
function TournamentChipRules.line(phase: string, joined: boolean, left: string, status: string?): string
	if phase == "signup" then
		return if joined then ("In! %s"):format(left) else ("Aura %s"):format(left)
	end
	return status or "Aura Tournament"
end

return TournamentChipRules
