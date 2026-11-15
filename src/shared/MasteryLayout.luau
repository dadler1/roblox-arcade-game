--!nonstrict
-- The Mastery window (R-0048 P4, docs/ui/progression-without-a-wall.md): the numbers client/MasteryMenu builds from, pure so a Lune
-- spec holds them at the three devices. A rail of rows on the left (Trophies first, then one row per game, then Aura) and a pane on the
-- right: a header with the level plate, the XP bar, five medal sockets and the title chips. The rail scrolls vertically when its rows do
-- not fit (4 fit at phone landscape); every tap target is 44 px or more with 8 px between.

local Config = require(script.Parent.Config)

local MasteryLayout = {}

MasteryLayout.RowH = 44 -- a rail row (a tap target)
MasteryLayout.Gap = 8 -- between rows, tiles, sockets
MasteryLayout.Margin = 12 -- round the body
MasteryLayout.RailW = 176
MasteryLayout.BarH = 28 -- the XP bar
MasteryLayout.PlateH = 62 -- the header with the level plate
MasteryLayout.Socket = 44 -- a medal socket (a square, never under the tap size)
MasteryLayout.Chip = 44 -- a title chip's height (it is a button)
MasteryLayout.TrackW = 6 -- the rail's scroll track, drawn so the scroll is visible
MasteryLayout.TitleBody = 52 -- WindowLayout.BodyTop: where the body starts under the title row

-- Every string the Mastery window prints besides game names, level numbers and the title texts (fixed developer text from
-- MasteryRules.titleName and AuraTitles). A spec scans them for the banned words and the length.
MasteryLayout.Copy = {
	title = "Mastery",
	trophies = "Trophies",
	aura = "Aura",
	total = "Total",
	level = "Level",
	noTitle = "No title",
	empty = "Finish a game to earn XP",
	xp = "XP",
	starter = "Aura Rookie",
}

-- The rail's entries in order: "Trophies", every game of Config.Mastery.Tracks, then "Aura".
function MasteryLayout.rail(): { string }
	local out = { "Trophies" }
	for _, track in Config.Mastery.Tracks do
		table.insert(out, track)
	end
	table.insert(out, "Aura")
	return out
end

-- The window for a safe-area size: 92% x 88%, capped at 690 x 284 at its best (phone landscape is the binding case), and from it the
-- body, the rail, the pane and how many rail rows are visible at once.
function MasteryLayout.window(size: Vector2): any
	local w = math.min(690, math.floor(size.X * 0.92))
	local h = math.min(math.max(284, math.floor(size.Y * 0.5)), math.floor(size.Y * 0.88))
	local bodyH = h - MasteryLayout.TitleBody - MasteryLayout.Margin
	local railW = math.min(MasteryLayout.RailW, math.floor(w * 0.3))
	local paneW = w - railW - MasteryLayout.Margin * 3
	local step = MasteryLayout.RowH + MasteryLayout.Gap
	local visible = math.max(1, math.floor((bodyH + MasteryLayout.Gap) / step))
	return { w = w, h = h, bodyH = bodyH, railW = railW, paneW = paneW, visibleRows = math.min(visible, #MasteryLayout.rail()), step = step }
end

-- The pane's stacked heights (header, bar, sockets, chips, three gaps): what must fit in the body.
function MasteryLayout.paneNeeds(): number
	return MasteryLayout.PlateH + MasteryLayout.BarH + MasteryLayout.Socket + MasteryLayout.Chip + MasteryLayout.Gap * 3
end

-- Level text for a plate: the full number in the window, "99+" on a narrow card above 99.
function MasteryLayout.levelText(level: number, narrow: boolean?): string
	if narrow and level > 99 then
		return "99+"
	end
	return tostring(level)
end

return MasteryLayout
