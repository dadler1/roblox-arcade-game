--!nonstrict
-- The art of the board games' table, drawn in code (card ui-board-games-arcade-family, R-0040; Daniel, 2026-11-08: "art is drawn in code,
-- no outside assets"): glossy keys (Leave, Done), the square turn ring with its bulbs, seconds and hourglass, the plaque, the top strip
-- the table props (a seed dish, a pair of dice) and Checkers' captured tally. Everything is a rectangle on the 3 px grid in the arcade palette:
-- stepped corners, a lit top and left edge, a shaded bottom and right edge, no round shapes, no rounded corners or engine outlines, no pictures.
-- client/TableShell places these from shared/TableLayout; this file only BUILDS (motion is the shell's: press, ring updates).

local Config = require(game.ReplicatedStorage.Shared.Config)
local ArcadePalette = require(game.ReplicatedStorage.Shared.ArcadePalette)
local LayerReasons = require(game.ReplicatedStorage.Shared.LayerReasons)
local GameArt = require(script.Parent.GameArt)
local GameHud = require(script.Parent.GameHud)
local UI = require(script.Parent.UI)

local TableArt = {}

local P = ArcadePalette
local H = Config.ArcadeHud
local T = H.Table

local function snap3(v: number): number
	return math.floor(v / 3) * 3
end

-- One filled rectangle, in px from `parent`'s corner.
local function box(parent: Instance, x: number, y: number, w: number, h: number, color: Color3, z: number, name: string?, transparency: number?): Frame
	local part = UI.make("Frame", {
		Name = name or "Block",
		BackgroundColor3 = color,
		BackgroundTransparency = transparency or 0,
		BorderSizePixel = 0,
		Active = false,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h),
		ZIndex = z,
		Parent = parent,
	})
	-- the rectangles of one drawn object lie over each other on purpose; each part says why (shared/LayerReasons, card e5454e)
	part:SetAttribute("IntendedOverlap", LayerReasons.reasonFor(name or "Block"))
	return part
end
TableArt.box = box

-- The glyphs, in 3 px steps of 6 px blocks: a 15 x 15 X (Leave) and a 24 x 18 tick (Done).
local X_CELLS = { { 0, 0 }, { 1, 1 }, { 2, 2 }, { 3, 3 }, { 3, 0 }, { 2, 1 }, { 1, 2 }, { 0, 3 } } -- in steps of 3 px, blocks 6 px
local TICK_CELLS = { { 0, 2 }, { 1, 3 }, { 2, 4 }, { 3, 3 }, { 4, 2 }, { 5, 1 }, { 6, 0 } }
function TableArt.glyph(parent: Instance, kind: string, x: number, y: number, color: Color3, z: number)
	local cells = if kind == "x" then X_CELLS else TICK_CELLS
	for _, c in cells do
		box(parent, x + c[1] * 3, y + c[2] * 3, 6, 6, color, z, "Pixel")
	end
end

-- An octagon disc (a piece, a seed, a die's pip is a box instead): a plus of two rectangles with the corners cut, a darker twin 3 px
-- lower for its edge, and a small highlight. `s` is its size; the cut is a fifth of it.
function TableArt.disc(parent: Instance, x: number, y: number, s: number, color: Color3, dark: Color3, z: number, alpha: number?)
	local c = math.max(3, snap3(s * 0.2))
	local function shape(oy: number, col: Color3, zz: number)
		box(parent, x + c, y + oy, s - 2 * c, s, col, zz, "Disc", alpha)
		box(parent, x, y + oy + c, s, s - 2 * c, col, zz, "Disc", alpha)
	end
	shape(3, dark, z)
	shape(0, color, z + 1)
	local g = math.max(3, snap3(s * 0.16))
	box(parent, x + math.max(3, snap3(s * 0.24)), y + math.max(3, snap3(s * 0.2)), g, g, P.Paper, z + 2, "Shine", 0.45 + (alpha or 0) * 0.5)
end

-- A keycap: a Peach-lipped face over a base that peeks out below, a lit top-left and a shaded bottom-right edge, and a gloss line. The
-- face drops `PressDrop` px when pressed (`cap.press(true)`), so the base is hidden and the key reads as pushed in. Returns
-- { holder, face, body, bodyW, bodyH, press }. opts: body, base, shade (colours), baseH (6 or 9), z.
function TableArt.cap(parent: Instance, rect: { x: number, y: number, w: number, h: number }, name: string, opts: any)
	local z, baseH = opts.z, opts.baseH
	local holder = UI.make("Frame", {
		Name = name,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(rect.x, rect.y),
		Size = UDim2.fromOffset(rect.w, rect.h),
		ZIndex = z,
		Parent = parent,
	})
	local fw, fh = rect.w, rect.h - baseH
	box(holder, 0, baseH, fw, fh, opts.base, z, "Base")
	local face = box(holder, 0, 0, fw, fh, P.Peach, z + 1, "Face")
	local bodyW, bodyH = fw - 6, fh - 6
	local body = box(face, 3, 3, bodyW, bodyH, opts.body, z + 2, "Body")
	box(body, 0, 0, bodyW, 3, P.Paper, z + 3, "Gloss", 0.5) -- the lit top edge
	box(body, 0, 3, 3, bodyH - 3, P.Paper, z + 3, "Gloss", 0.7) -- the lit left edge
	box(body, 0, bodyH - 3, bodyW, 3, opts.shade, z + 3, "Shade") -- the shaded bottom edge
	box(body, bodyW - 3, 0, 3, bodyH - 3, opts.shade, z + 3, "Shade") -- the shaded right edge
	local cap = { holder = holder, face = face, body = body, bodyW = bodyW, bodyH = bodyH, z = z + 4 }
	function cap.press(down: boolean)
		face.Position = UDim2.fromOffset(0, if down then H.PressDrop else 0)
	end
	return cap
end

-- Leave: the red 33 px key with a 15 px X. (The hit area is the shell's invisible button.)
function TableArt.leaveKey(parent: Instance, rect: any, z: number)
	local cap = TableArt.cap(parent, rect, "Leave", { body = P.Red, base = P.Brown, shade = P.mix("Red", "Void", 0.4), baseH = 6, z = z })
	TableArt.glyph(cap.body, "x", math.floor((cap.bodyW - 15) / 6) * 3, math.floor((cap.bodyH - 15) / 6) * 3, P.Paper, cap.z)
	return cap
end

-- Done: the 105 x 60 pad with a tick and the word DONE. `cap.set(enabled)`: green and lit while a jump can end, Plum and dim after.
function TableArt.donePad(parent: Instance, rect: any, word: string, z: number)
	local cap = TableArt.cap(parent, rect, "Done", { body = P.Lime, base = P.Forest, shade = P.Forest, baseH = 9, z = z })
	local ticks = UI.make(
		"Frame",
		{ Name = "Tick", BackgroundTransparency = 1, Position = UDim2.fromOffset(9, 12), Size = UDim2.fromOffset(24, 18), ZIndex = cap.z, Parent = cap.body }
	)
	TableArt.glyph(ticks, "tick", 0, 0, P.Void, cap.z)
	local label = UI.make("TextLabel", {
		Name = "Word",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(36, 12),
		Size = UDim2.fromOffset(60, H.TextSize),
		Font = Enum.Font.Arcade,
		TextSize = H.TextSize,
		TextColor3 = P.Void,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = word,
		ZIndex = cap.z,
		Parent = cap.body,
	})
	local dim = P.mix("Steel", "Paper", 0.35) -- 5.9:1 on Plum
	function cap.set(enabled: boolean)
		cap.body.BackgroundColor3 = if enabled then P.Lime else P.Plum
		cap.face.BackgroundColor3 = if enabled then P.Peach else P.Steel
		for _, d in ticks:GetChildren() do
			d.BackgroundColor3 = if enabled then P.Void else dim
		end
		label.TextColor3 = if enabled then P.Void else dim
		for _, d in cap.body:GetChildren() do
			if d.Name == "Shade" then
				d.BackgroundColor3 = if enabled then P.Forest else P.Night
			end
		end
		cap.holder:FindFirstChild("Base").BackgroundColor3 = if enabled then P.Forest else P.Night
	end
	cap.set(true)
	return cap
end

-- The turn ring: a Void square with 12 square bulbs round it (6 px, at the corners and two along each side), a 39 px fill in the mover's
-- colour and, inside it, the seconds ("18s") on your turn or an hourglass on theirs. No face, no portrait. Returns { frame, set }.
-- set{ visible, yours, seat (1 or 2), lit, urgent, seconds }: the first `lit` bulbs are Sun, or Red once urgent (the last RingRedAt).
local RING_SPOTS = {}
do
	local s = 15 -- bulb pitch: 4 bulbs a side, corners shared
	for i = 0, 3 do
		table.insert(RING_SPOTS, { i * s, 0 })
	end
	for i = 1, 3 do
		table.insert(RING_SPOTS, { 3 * s, i * s })
	end
	for i = 1, 3 do
		table.insert(RING_SPOTS, { 3 * s - i * s, 3 * s })
	end
	for i = 1, 2 do
		table.insert(RING_SPOTS, { 0, 3 * s - i * s })
	end
end
local HOURGLASS_ROWS = { 15, 12, 9, 6, 3, 6, 9, 12, 15 } -- widths, one 3 px row each

function TableArt.ring(parent: Instance, x: number, y: number, z: number)
	local size = T.Ring
	local holder = UI.make("Frame", {
		Name = "TurnRing",
		BackgroundColor3 = P.Void,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size),
		ZIndex = z,
		Parent = parent,
	})
	local fill = box(holder, 6, 6, 39, 39, P.Red, z + 1, "Fill")
	local bulbs = {}
	for i, spot in RING_SPOTS do
		bulbs[i] = box(holder, spot[1], spot[2], 6, 6, P.Plum, z + 2, "Bulb" .. i)
	end
	local seconds = UI.make("TextLabel", {
		Name = "Seconds",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Font = Enum.Font.Arcade,
		TextSize = T.SecondsSize,
		TextColor3 = P.Void,
		TextXAlignment = Enum.TextXAlignment.Center,
		TextYAlignment = Enum.TextYAlignment.Center,
		Text = "",
		ZIndex = z + 3,
		Parent = fill,
	})
	local glass = UI.make("Frame", {
		Name = "Hourglass",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 6),
		Size = UDim2.fromOffset(15, 27),
		ZIndex = z + 3,
		Visible = false,
		Parent = fill,
	})
	for r, w in HOURGLASS_ROWS do
		box(glass, (15 - w) / 2, (r - 1) * 3, w, 3, P.Paper, z + 3, "Sand")
	end
	local ring = { frame = holder, lit = -1, urgent = false }
	function ring.set(state: any)
		holder.Visible = state.visible == true
		local seat = state.seat or 1
		fill.BackgroundColor3 = if seat == 2 then P.Blue else P.Red
		local ink = if seat == 2 then P.Paper else P.Void
		seconds.TextColor3 = ink
		seconds.Visible = state.yours == true and state.seconds ~= nil
		glass.Visible = state.yours ~= true
		if state.seconds ~= nil then
			seconds.Text = tostring(state.seconds) .. "s"
		end
		local lit = if state.yours then (state.lit or 0) else 0
		for i, b in bulbs do
			b.BackgroundColor3 = if i <= lit then (if state.urgent then P.Red else P.Sun) else P.Plum
		end
		ring.lit, ring.urgent = lit, state.urgent == true
	end
	return ring
end

-- The game's name plaque (upright tables where room is spare): a Plum sign with a Peach lip and a Brown base, a row of bulbs along the
-- top and bottom (Sun and Orange), the name in the one text size.
function TableArt.plaque(parent: Instance, rect: any, text: string, z: number)
	local holder = UI.make("Frame", {
		Name = "Plaque",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(rect.x, rect.y),
		Size = UDim2.fromOffset(rect.w, rect.h),
		ZIndex = z,
		Parent = parent,
	})
	box(holder, 0, 0, rect.w, rect.h, P.Peach, z, "Lip")
	box(holder, 0, rect.h - 6, rect.w, 6, P.Brown, z + 1, "Base")
	box(holder, 3, 3, rect.w - 6, rect.h - 9, P.Plum, z + 1, "Body")
	box(holder, 3, 3, rect.w - 6, 3, P.Paper, z + 2, "Gloss", 0.65)
	local n = math.floor((rect.w - 24) / 24) + 1
	local x0 = math.floor((rect.w - (n - 1) * 24) / 2) - 3
	for _, yy in { 9, rect.h - 21 } do
		for i = 0, n - 1 do
			box(holder, x0 + i * 24, yy, 6, 6, if i % 2 == 0 then P.Sun else P.Orange, z + 2, "Bulb")
		end
	end
	local word = GameHud.text(holder, text, { x = 0, y = (rect.h - 6 - H.TextSize) / 2, w = rect.w, h = H.TextSize }, P.Paper, "Center")
	word.front.ZIndex, word.shadow.ZIndex = z + 4, z + 3
	return holder
end

-- The top strip of an upright table: a Plum bar with a Peach lip and a Brown base, the opponent's name and Leave sit on it.
function TableArt.strip(parent: Instance, rect: any, z: number)
	local holder = UI.make("Frame", {
		Name = "TopStrip",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(rect.x, rect.y),
		Size = UDim2.fromOffset(rect.w, rect.h),
		ZIndex = z,
		Parent = parent,
	})
	box(holder, 0, 0, rect.w, rect.h, P.Peach, z, "Lip")
	box(holder, 0, rect.h - 6, rect.w, 6, P.Brown, z + 1, "Base")
	box(holder, 3, 3, rect.w - 6, rect.h - 9, P.Plum, z + 1, "Body")
	box(holder, 3, 3, rect.w - 6, 3, P.Paper, z + 2, "Gloss", 0.65)
	return holder
end

-- Props -----------------------------------------------------------------------------------------------------------------

-- A carved Mancala pit (or store) inside `parent` (the pit's button): a Sun rim that shows on a pit you can play or that just moved, a
-- dark well with stepped corners, a Void shadow along the top and left and a lit lip along the bottom and right. `tint` colours the
-- well a little (a store takes its owner's colour). Returns { setRim(on) }. The seeds are laid over it by the game (layers above z + 3).
function TableArt.pit(parent: Instance, w: number, h: number, tint: Color3?, z: number)
	local c = math.min(9, snap3(math.min(w, h) / 6))
	local function shape(inset: number, color: Color3, zz: number, name: string)
		local iw, ih = w - 2 * inset, h - 2 * inset
		return { box(parent, inset + c, inset, iw - 2 * c, ih, color, zz, name), box(parent, inset, inset + c, iw, ih - 2 * c, color, zz, name) }
	end
	local rim = shape(0, P.Sun, z, "Rim")
	for _, r in rim do
		r.Visible = false
	end
	local well = P.mix("Brown", "Void", 0.6)
	if tint then
		well = well:Lerp(tint, 0.22)
	end
	shape(3, well, z + 1, "Well")
	local lip = P.mix("Brown", "Peach", 0.45)
	box(parent, 3 + c, 3, w - 6 - 2 * c, 3, P.Void, z + 2, "Shadow")
	box(parent, 3, 3 + c, 3, h - 6 - 2 * c, P.Void, z + 2, "Shadow")
	box(parent, 3 + c, h - 6, w - 6 - 2 * c, 3, lip, z + 2, "Lip")
	box(parent, w - 6, 3 + c, 3, h - 6 - 2 * c, lip, z + 2, "Lip")
	return {
		setRim = function(on: boolean)
			for _, r in rim do
				r.Visible = on
			end
		end,
	}
end

-- A dark well set into the felt with a lit lip (bottom and right) and a Void shadow (top and left).
local function well(parent: Instance, x: number, y: number, w: number, h: number, z: number)
	box(parent, x, y, w, h, P.Void, z, "Well", 0.45)
	box(parent, x, y, w, 3, P.Void, z + 1, "WellShadow")
	box(parent, x, y, 3, h, P.Void, z + 1, "WellShadow")
	box(parent, x, y + h - 3, w, 3, P.Peach, z + 1, "WellLip", 0.7)
	box(parent, x + w - 3, y, 3, h, P.Peach, z + 1, "WellLip", 0.7)
end

-- Checkers' captured tally (card gate-game-screens, R-0062): a well with the word and, for each colour, the board's own piece on a
-- light square and the number of those pieces taken. `rect` is TableLayout.tally's; the first pair is the opponent's colour (you took
-- them), the second yours. Returns { set(theirs, yours) }.
function TableArt.tally(parent: Instance, rect: any, you: number, label: string, z: number)
	local holder = UI.make("Frame", {
		Name = "CapturedTally",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(rect.x, rect.y),
		Size = UDim2.fromOffset(rect.w, rect.h),
		ZIndex = z,
		Parent = parent,
	})
	holder:SetAttribute("IntendedOverlap", "the captured tally: its word, discs and numbers on their well")
	well(holder, 0, 0, rect.w, rect.h, z)
	local word = GameHud.text(holder, label, { x = 0, y = 6, w = rect.w, h = H.TextSize }, P.Paper, "Center")
	word.front.ZIndex, word.shadow.ZIndex = z + 6, z + 5
	local wide = rect.shape == "wide"
	local pairsShown = {}
	for i, seat in { 3 - you, you } do
		local piece = if seat == 1 then "manRed" else "manDark"
		local function sprite(name: string, art: string, layer: number)
			return GameArt.sprite(holder, "boards", art, { Name = name .. i, Size = UDim2.fromOffset(27, 27), ZIndex = layer })
		end
		local digits = GameHud.digits(holder, 0, 0, 2)
		digits.frame.ZIndex = z + 5
		for _, slot in digits.slots do
			slot.ZIndex = z + 5
		end
		pairsShown[i] = { square = sprite("Square", "tileLight", z + 2), piece = sprite("Taken", piece, z + 5), digits = digits }
	end
	local tally = {}
	function tally.set(theirs: number, yours: number)
		local counts = { theirs, yours }
		-- each pair is the piece (27), 6 px and its digits (18 each); what is drawn is centred in the well, side by side or in two rows
		local widths = {}
		for i, count in counts do
			widths[i] = 33 + #tostring(count) * 18
		end
		local x = math.floor((rect.w - widths[1] - 18 - widths[2]) / 2)
		for i, pair in pairsShown do
			local px = if wide then x else math.floor((rect.w - widths[i]) / 2)
			local py = if wide then 33 else 34 + (i - 1) * 30
			pair.square.Position = UDim2.fromOffset(px, py)
			pair.piece.Position = UDim2.fromOffset(px, py)
			pair.digits.frame.Position = UDim2.fromOffset(px + 33, py + 1)
			GameHud.setDigits(pair.digits, counts[i])
			x += widths[i] + 18
		end
	end
	tally.set(0, 0)
	return tally
end

-- The seed dish (Mancala): a stepped Brown bowl with a heap of seeds in the board's four colours.
function TableArt.dish(parent: Instance, rect: any, z: number): boolean
	local side = snap3(math.min(rect.w - 12, rect.h - 12, 126))
	if side < 54 then
		return false
	end
	local x, y = rect.x + snap3((rect.w - side) / 2), rect.y + snap3((rect.h - side) / 2)
	local c = snap3(side * 0.22)
	box(parent, x + c, y, side - 2 * c, side, P.Brown, z, "Bowl")
	box(parent, x, y + c, side, side - 2 * c, P.Brown, z, "Bowl")
	local inner = side - 12
	local ic = snap3(inner * 0.22)
	box(parent, x + 6 + ic, y + 6, inner - 2 * ic, inner, P.Void, z + 1, "BowlWell", 0.35)
	box(parent, x + 6, y + 6 + ic, inner, inner - 2 * ic, P.Void, z + 1, "BowlWell", 0.35)
	local seed = snap3(math.max(9, inner / 4))
	local seeds = { P.Cyan, P.Lime, P.Sun, P.Pink }
	local origin = snap3(inner / 2 - seed * 1.5)
	-- seven seeds in a heap: the 3 x 3 grid without two opposite corners
	for k, cell in { { 1, 0 }, { 0, 1 }, { 1, 1 }, { 2, 1 }, { 0, 2 }, { 1, 2 }, { 2, 2 } } do
		TableArt.disc(parent, x + 6 + origin + cell[1] * (seed + 3), y + 9 + origin + cell[2] * (seed + 3), seed, seeds[k % 4 + 1], P.Void, z + 2, 0.1)
	end
	return true
end

-- A pair of dice: two Paper cubes with a Steel shade on their bottom and right, pips in Void.
function TableArt.dice(parent: Instance, rect: any, z: number): boolean
	local s = snap3(math.min((rect.w - 12) / 2.4, rect.h - 12, 54))
	if s < 30 then
		return false
	end
	local gap = snap3(s / 3)
	local x, y = rect.x + snap3((rect.w - (2 * s + gap)) / 2), rect.y + snap3((rect.h - s) / 2)
	local pips = { { { 1, 1 } }, { { 0, 0 }, { 1, 1 }, { 2, 2 } } } -- a one and a three on a 3 x 3 grid
	for d = 0, 1 do
		local dx = x + d * (s + gap)
		local dy = y + (if d == 1 then 3 else 0)
		box(parent, dx, dy + 3, s, s, P.Steel, z, "Die")
		box(parent, dx, dy, s, s, P.Paper, z + 1, "Die", 0.1)
		box(parent, dx, dy + s - 3, s, 3, P.Steel, z + 2, "DieShade")
		box(parent, dx + s - 3, dy, 3, s, P.Steel, z + 2, "DieShade")
		local pip = math.max(3, snap3(s / 6))
		local cell = (s - 6) / 3
		for _, p in pips[d + 1] do
			box(parent, dx + 3 + snap3(p[1] * cell + (cell - pip) / 2), dy + 3 + snap3(p[2] * cell + (cell - pip) / 2), pip, pip, P.Void, z + 3, "Pip")
		end
	end
	return true
end

return TableArt
