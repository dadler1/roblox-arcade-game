--!nonstrict
-- The panel every game is played in: a router. The seven arcade games take the retro cabinet shell (ArcadeShell); the three board games
-- take the wooden table shell (TableShell, card ui-board-games-arcade-family, R-0040). Both keep the one API the games use: body, layout,
-- setTurn, setFooter, setStatus, addPill, flash, intro, destroy. The old cafe-table panel with its rails, player cards (avatar, name, "You"
-- tag, ring with a face) and cabinet wood is gone: Daniel decided on 2026-11-07 that a board game shows no name-and-portrait box and no
-- face in the turn ring, and the opponent's name is plain text on the table.

local ArcadeShell = require(script.Parent.ArcadeShell)
local TableShell = require(script.Parent.TableShell)

local GameShell = {}

export type Start = {
	matchId: string,
	gameType: string,
	gameName: string,
	you: number,
	names: { string },
	userIds: { number },
}

-- The seven arcade games take the retro shell; every other game (Checkers, Four in a Row, Mancala) is a table.
local ARCADE = {
	Snake = true,
	SpellVolley = true,
	BrickBuddies = true,
	BasketToss = true,
	RunEscape = true,
	MountainRacers = true,
	SnackDrop = true,
	FizzFloat = true,
	MoleMallet = true,
	BottleSplash = true,
	TowerStack = true,
	SnackTray = true,
}

function GameShell.new(parent: Instance, start: Start, onForfeit: () -> ())
	if ARCADE[start.gameType] then
		return ArcadeShell.new(parent, start, onForfeit)
	end
	return TableShell.new(parent, start, onForfeit)
end

return GameShell
