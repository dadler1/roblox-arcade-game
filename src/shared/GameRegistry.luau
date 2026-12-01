--!nonstrict
-- One row for each game: what kind of game it is and how it pays. The server reads the row to pick the payout path
-- (StationService.payout), the specs read it to check that every game has its parts. The name and the seat count stay in
-- Config (GameNames, SeatsRequired), so there is one source for each fact; the accessors below read them from there.
--
-- kind:   "turn" (two players, turn by turn), "solo" (one player on a cabinet), "race" (a lobby of 1 to 4), "coop" (two players, one score).
-- payout: "match" (Config.Payouts[id] win, draw and forfeitWin), "pooled" (a solo cabinet that draws from the shared arcade pool),
--         "places" (Config.Payouts[id].places for each finishing place), "levels" (Config.Payouts[id].perLevel),
--         "waves" (Config.Payouts[id].perWave, at most maxTickets: Bottle Splash Team),
--         "floors" (Config.Payouts[id].perTenFloors for each 10 floors, at most maxTickets: Tower Stack Together).
--
-- A new solo game: one row here, one entry in server/GamePayouts, a server module that extends server/SoloReplay, a client screen
-- and a Sim module, plus the rows the checklist names (docs/ui/new-arcade-game-checklist.md).

local Config = require(script.Parent.Config)

local GameRegistry = {}

export type Descriptor = { id: string, kind: string, payout: string }

GameRegistry.games = {
	{ id = "Checkers", kind = "turn", payout = "match" },
	{ id = "Mancala", kind = "turn", payout = "match" },
	{ id = "FourInRow", kind = "turn", payout = "match" },
	{ id = "SpellVolley", kind = "turn", payout = "match" },
	{ id = "BrickBuddies", kind = "coop", payout = "levels" },
	{ id = "BottleSplash", kind = "coop", payout = "waves" },
	{ id = "TowerStack", kind = "coop", payout = "floors" },
	{ id = "SnackTray", kind = "coop", payout = "trays" },
	{ id = "Snake", kind = "solo", payout = "pooled" },
	{ id = "SnackDrop", kind = "solo", payout = "pooled" },
	{ id = "BasketToss", kind = "solo", payout = "pooled" },
	{ id = "RunEscape", kind = "solo", payout = "pooled" },
	{ id = "FizzFloat", kind = "solo", payout = "pooled" },
	{ id = "MoleMallet", kind = "solo", payout = "pooled" },
	{ id = "MountainRacers", kind = "race", payout = "places" },
} :: { Descriptor }

local byId: { [string]: Descriptor } = {}
for _, row in GameRegistry.games do
	byId[row.id] = row
end

-- The row for a game, or nil for an id that is not a game.
function GameRegistry.get(id: string): Descriptor?
	return byId[id]
end

-- The player-facing name (Config.GameNames) and the seats a match needs (Config.SeatsRequired).
function GameRegistry.name(id: string): string?
	return Config.GameNames[id]
end

function GameRegistry.seats(id: string): number
	return Config.SeatsRequired[id] or 2
end

return GameRegistry
