--!nonstrict
-- Geometry and controls of the Snack Tray Tilt screen (R-0073; docs/ui/snack-tray-tilt.md), pure so a Lune spec can assert them. The
-- tray is a square of 8 x 8 cells, centred in the arcade shell's play field; a cell is a whole number of art pixels (AP) so the pixel
-- art stays on one grid. The two pads are the shell's own PadL and PadR (ArcadeLayout.Games.SnackTray); this module says which
-- direction each one means for each player, and how a seat turns the tray round. Nothing here touches the engine.

local Config = require(script.Parent.Config)

local TrayTiltLayout = {}

local MARGIN = 6 -- px kept clear round the tray

-- Where the tray goes in a field of w x h px: { cell, size, x, y, ap } (x, y is the tray's top-left corner).
function TrayTiltLayout.compute(w: number, h: number, ap: number?)
	local step = ap or 3
	local cells = Config.SnackTray.Size
	local avail = math.min(w, h) - 2 * MARGIN
	local cell = math.max(step, avail // cells // step * step)
	local size = cell * cells
	return { cell = cell, size = size, x = (w - size) // 2, y = (h - size) // 2, ap = step }
end

-- A sim point (cells, y down) on this player's screen, in cells. Seat 1 sees the tray as the sim has it; seat 2 sits at the far end
-- and sees it turned half a round, so both axes are mirrored (the screen itself is not rotated).
function TrayTiltLayout.toScreen(you: number, x: number, y: number): (number, number)
	if you == 2 then
		return Config.SnackTray.Size - x, Config.SnackTray.Size - y
	end
	return x, y
end

-- What a pad does, for a player: the tilt (-1, 0 or 1) of the left pad ("L") and the right pad ("R"). Player 1 tilts along x, so the pads
-- are LEFT and RIGHT. Player 2 tilts along y and the pads are UP (the left pad) and DOWN (the right pad): UP is the way the snacks slide
-- up THEIR screen, which is +y in the sim because their view is turned.
function TrayTiltLayout.padDir(you: number, side: string): number
	if you == 2 then
		return if side == "L" then 1 else -1
	end
	return if side == "L" then -1 else 1
end

-- The key names of a player's two tilts: A and D for player 1, W and S for player 2 (arrow keys do the same).
local KEYS = {
	[1] = { A = -1, D = 1, Left = -1, Right = 1 },
	[2] = { W = 1, S = -1, Up = 1, Down = -1 },
}

function TrayTiltLayout.keyDir(you: number, keyName: string): number?
	local keys = KEYS[you]
	return keys and keys[keyName] or nil
end

-- The role of a seat: its word, the axis it tilts and the word of each pad. Player 1 is SIDES, player 2 is ENDS.
function TrayTiltLayout.role(you: number)
	if you == 2 then
		return { word = "ENDS", axis = 2, left = "UP", right = "DOWN", rotation = 90 }
	end
	return { word = "SIDES", axis = 1, left = "LEFT", right = "RIGHT", rotation = 0 }
end

return TrayTiltLayout
