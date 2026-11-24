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
MasteryLayout.PlateH = 44 -- the header row with the game name and level
MasteryLayout.Socket = 44 -- a medal socket's height (a tap-size square; the level number sits beside the medal inside it)
MasteryLayout.SocketW = 62 -- a socket's width: the medal icon (22 at x 6) and the level number
MasteryLayout.NumberBox = 32 -- the level number's box inside a socket: three digits at 16 px ("120" is about 27)
MasteryLayout.StripRowW = 170 -- a rail row in the narrow strip: "Mountain Racers" at 20 px with its padding
MasteryLayout.Chip = 44 -- a title chip's height (it is a button; a long name wraps to two lines)
MasteryLayout.TrackW = 6 -- the rail's scroll track, drawn so the scroll is visible
MasteryLayout.TitleBody = 52 -- WindowLayout.BodyTop: where the body starts under the title row
MasteryLayout.WindowPad = 12 -- UI.window's cabinet panel pads its content by this on every side
MasteryLayout.NarrowBelow = 520 -- a window narrower than this puts the rail on top as a horizontal strip
MasteryLayout.RailRowsWanted = 7 -- a tall wide window is sized for this many rail rows (the rest scroll), not for the whole screen
MasteryLayout.CueW = 32 -- the narrow strip's scroll cue: a fade and a chevron over its right end while there is more to the right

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
	loading = "Loading",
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

-- The window for a safe-area size: 92% of the width, at most 690, and from it the body (what is left under the title row and inside
-- the window's own padding), the rail and the pane. A wide window (phone landscape, tablet) has the rail at the left and shows 4
-- rows at 750x381 (it scrolls); a narrow one (phone upright) has the rail as a horizontal strip over the pane.
function MasteryLayout.window(size: Vector2): any
	local w = math.min(690, math.floor(size.X * 0.92))
	local h = math.min(math.max(284, math.floor(size.Y * 0.5)), math.floor(size.Y * 0.88))
	local step = MasteryLayout.RowH + MasteryLayout.Gap
	if w >= MasteryLayout.NarrowBelow then
		-- A tall screen (a tablet held upright, 1032 x 1375) used to get a window half the screen high, a 582 px pane round 200 px of
		-- content. The window is as tall as its content wants (the tallest pane, or RailRowsWanted rail rows) and never taller than before.
		local want = MasteryLayout.TitleBody
			+ 2 * MasteryLayout.WindowPad
			+ math.max(MasteryLayout.paneNeeds(), MasteryLayout.RailRowsWanted * step - MasteryLayout.Gap)
		h = math.min(h, math.max(284, want))
	end
	local bodyH = h - MasteryLayout.TitleBody - MasteryLayout.WindowPad * 2
	local bodyW = w - MasteryLayout.WindowPad * 2
	if w < MasteryLayout.NarrowBelow then
		local railH = MasteryLayout.RowH + MasteryLayout.TrackW
		return {
			mode = "narrow",
			w = w,
			h = h,
			bodyW = bodyW,
			bodyH = bodyH,
			railW = bodyW,
			railH = railH,
			paneW = bodyW,
			paneH = bodyH - railH - MasteryLayout.Gap,
			visibleRows = 3,
			stripShown = MasteryLayout.stripShown(bodyW),
			cue = MasteryLayout.stripShown(bodyW) < #MasteryLayout.rail(),
			step = step,
		}
	end
	local railW = math.min(MasteryLayout.RailW, math.floor(bodyW * 0.3))
	local visible = math.max(1, math.floor((bodyH + MasteryLayout.Gap) / step))
	return {
		mode = "wide",
		w = w,
		h = h,
		bodyW = bodyW,
		bodyH = bodyH,
		railW = railW,
		railH = bodyH,
		paneW = bodyW - railW - MasteryLayout.Margin,
		paneH = bodyH,
		visibleRows = math.min(visible, #MasteryLayout.rail()),
		step = step,
	}
end

-- How many strip rows (a fraction: the last one peeks in) show across a strip `railW` px wide.
function MasteryLayout.stripShown(railW: number): number
	return (railW + MasteryLayout.Gap) / (MasteryLayout.StripRowW + MasteryLayout.Gap)
end

-- Whether the strip still has rows beyond its right edge (the cue shows): `canvasX` is how far it is scrolled, `canvasW` the width of all
-- its rows and `viewW` the width of the strip.
function MasteryLayout.cueVisible(canvasX: number, canvasW: number, viewW: number): boolean
	return canvasW - viewW - canvasX > 1
end

-- The tallest pane (the Trophies pane: header, trails, the "No title" chip, the title chips, three gaps): what must fit in paneH.
function MasteryLayout.paneNeeds(): number
	return MasteryLayout.PlateH + MasteryLayout.Socket + MasteryLayout.Chip * 2 + MasteryLayout.Gap * 3
end

-- The widest row of sockets: Config.Mastery.Badges of them, SocketW wide with a Gap between.
function MasteryLayout.socketRowW(count: number): number
	return count * MasteryLayout.SocketW + (count - 1) * MasteryLayout.Gap
end

-- Level text for a plate: the full number in the window, "99+" on a narrow card above 99.
function MasteryLayout.levelText(level: number, narrow: boolean?): string
	if narrow and level > 99 then
		return "99+"
	end
	return tostring(level)
end

return MasteryLayout
