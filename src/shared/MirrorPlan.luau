--!nonstrict
-- The scoreboard mirrors of the Mog Arena (docs/arcade-redesign.md, stage VR8): the arena's four-faced scoreboard and its
-- three ribbons show what the big screen shows (the title, the countdown to the next mog and the bracket). The big screen
-- is Screen.Display.ScreenGui, whose labels TournamentService fills in; client/ScreenMirrors copies their text onto the
-- mirror parts on this client only. Pure, so Lune can test it:
--
--   MirrorPlan.faces(size, count)   which faces of a mirror part carry a gui (the two or four vertical faces)
--   MirrorPlan.layout(kind)         the labels of a "board" face or a "ribbon" face: name -> { x, y, w, h, c, font size }
--   MirrorPlan.ribbonText(texts)    the one line a ribbon shows from the big screen's labels
--   MirrorPlan.canvas(w, h)         the canvas size in pixels of a face `w` x `h` studs

local MirrorPlan = {}

MirrorPlan.PixelsPerStud = 20
-- The big screen's labels a mirror copies (TournamentService fills these; Venue.mogScreenGui builds them).
MirrorPlan.Sources = { "Title", "TimerHeader", "Timer", "Bracket1", "Bracket2", "Bracket3" }

-- Which faces of a part of `size` carry a gui: 4 -> the four vertical faces; 2 -> the two vertical faces across the
-- part's thin horizontal axis (a ribbon is a thin slab, long on one axis).
function MirrorPlan.faces(size: Vector3, count: number): { string }
	if count >= 4 then
		return { "Front", "Back", "Left", "Right" }
	end
	return if size.X < size.Z then { "Left", "Right" } else { "Front", "Back" }
end

-- The studs a face is wide: a face looks along its normal, so Front/Back are as wide as X, Left/Right as wide as Z.
function MirrorPlan.faceWidth(size: Vector3, face: string): number
	return if face == "Front" or face == "Back" then size.X else size.Z
end

function MirrorPlan.kindOf(size: Vector3, face: string): string
	return if MirrorPlan.faceWidth(size, face) / size.Y > 6 then "ribbon" else "board"
end

function MirrorPlan.canvas(width: number, height: number): Vector2
	return Vector2.new(math.floor(width * MirrorPlan.PixelsPerStud), math.floor(height * MirrorPlan.PixelsPerStud))
end

-- Label boxes in 0..1 of the face: a board has the title over a timer on the left and the bracket on the right; a ribbon
-- is one line. `c` is a VenuePalette token.
local BOARD = {
	Title = { x = 0.05, y = 0.04, w = 0.9, h = 0.2, c = "Magenta" },
	TimerHeader = { x = 0.04, y = 0.3, w = 0.36, h = 0.14, c = "Peach" },
	Timer = { x = 0.04, y = 0.45, w = 0.36, h = 0.42, c = "Pearl" },
	Bracket1 = { x = 0.45, y = 0.32, w = 0.52, h = 0.17, c = "Pearl" },
	Bracket2 = { x = 0.45, y = 0.52, w = 0.52, h = 0.17, c = "Pearl" },
	Bracket3 = { x = 0.45, y = 0.72, w = 0.52, h = 0.17, c = "Sun" },
}
local RIBBON = {
	Line = { x = 0.01, y = 0.08, w = 0.98, h = 0.84, c = "Pearl" },
}

function MirrorPlan.layout(kind: string)
	return if kind == "ribbon" then RIBBON else BOARD
end

-- The ribbon's one line: "NEXT BATTLE  02:15  |  Semi 1: A v B  |  Semi 2: C v D  |  Final: TBD". `texts` is the big screen's
-- label text by name; a missing label is left out.
function MirrorPlan.ribbonText(texts: { [string]: string }): string
	local parts = {}
	local clock = {}
	for _, name in { "TimerHeader", "Timer" } do
		if texts[name] and texts[name] ~= "" then
			table.insert(clock, texts[name])
		end
	end
	if #clock > 0 then
		table.insert(parts, table.concat(clock, "  "))
	end
	for _, name in { "Bracket1", "Bracket2", "Bracket3" } do
		if texts[name] and texts[name] ~= "" then
			table.insert(parts, texts[name])
		end
	end
	return table.concat(parts, "   |   ")
end

return MirrorPlan
