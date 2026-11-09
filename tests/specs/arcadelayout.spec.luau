-- The retro arcade geometry (shared/ArcadeLayout, card arcade-hud-juice, R-0033 and R-0024): for every arcade game on the three
-- designed devices the screen is 85 to 96 percent of the view, everything sits on the 3 px grid, nothing overlaps (a stat or the
-- Leave key lies inside its strip; a strip never lies on the field; only the full-bleed Snack Drop has its top bar over its
-- field), the least gap is 6 px, the top strip holds at most 3 elements, pads are one size and sit on the stage, the play field
-- keeps the card pack's minimum (to the 3 px grid), and the judge's round-4 defects stay fixed.

return function(t)
	t.tag("ui", "layout")
	local Layout = t.load("src/shared/ArcadeLayout.luau")
	local GameLayout = t.load("src/shared/GameLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local H = Config.ArcadeHud

	local DEVICES = {
		{ name = "phone sideways", safe = { w = 750, h = 323 }, mode = "short", minShare = 0.88 },
		{ name = "phone upright", safe = { w = 401, h = 720 }, mode = "narrow", minShare = 0.88 },
		{ name = "tablet", safe = { w = 1375, h = 974 }, mode = "wide", minShare = 0.92 },
		{ name = "tablet upright", safe = { w = 1032, h = 1317 }, mode = "tall", minShare = 0.92 },
	}

	local function inside(inner, outer)
		return inner.x >= outer.x and inner.y >= outer.y and inner.x + inner.w <= outer.x + outer.w and inner.y + inner.h <= outer.y + outer.h
	end
	local function gap(a, b)
		local dx = math.max(0, math.max(a.x - (b.x + b.w), b.x - (a.x + a.w)))
		local dy = math.max(0, math.max(a.y - (b.y + b.h), b.y - (a.y + a.h)))
		return math.max(dx, dy)
	end

	-- The strip is 13 art pixels tall, the height of the strip and tab pictures: changing Bar breaks the art, the icons and the digits.
	local Data = t.load("src/client/GameAssetData.luau")
	t.equal("a strip is 13 AP (39 px)", H.Bar, 13 * H.AP)
	for _, name in { "barTop", "barBottom", "tabTopL", "tabTopR", "tabBottomL", "tabBottomR" } do
		t.equal(name .. " picture is as tall as a strip", Data.Images[name].size[2], H.Bar)
	end
	t.check("a stat (7 AP icon, 8 AP digits) and its baseline fit inside a strip", H.TextY + 8 * H.AP <= H.Bar + H.AP and H.TextY + 7 * H.AP <= H.Bar)
	t.equal("Leave sits in the strip with 3 px above", 3 + H.Key + 3, H.Bar)

	t.equal("seven arcade games are laid out", #Layout.games(), 7)
	for _, dev in DEVICES do
		for _, game in Layout.games() do
			local tag = ("%s on %s: "):format(game, dev.name)
			local L = Layout.compute(game, dev.safe)
			t.equal(tag .. "the mode", L.mode, dev.mode)
			t.check(tag .. "the screen is " .. dev.minShare * 100 .. " percent of the view or more", L.screenShare >= dev.minShare and L.screenShare <= 0.985)
			t.check(
				tag .. "the screen is inside the safe area",
				L.screen.x >= 0 and L.screen.y >= 0 and L.screen.x + L.screen.w <= dev.safe.w and L.screen.y + L.screen.h <= dev.safe.h
			)
			t.check(tag .. "the field is inside the screen", inside(L.field, L.screen))
			-- grid: every rect except the screen itself is a multiple of 3 from the screen's corner
			local offGrid = {}
			for _, r in L.rects do
				local rx, ry = r.x - L.screen.x, r.y - L.screen.y
				if rx % 3 ~= 0 or ry % 3 ~= 0 or r.w % 3 ~= 0 or r.h % 3 ~= 0 then
					table.insert(offGrid, r.name)
				end
			end
			t.equal(tag .. "no element is off the 3 px grid", table.concat(offGrid, ","), "")
			-- the play field keeps the card pack's minimum to within the grid rounding
			local min = GameLayout.MinPlay[game]
			if min then
				local want = min[if dev.mode == "tall" then "narrow" else dev.mode]
				t.check(
					tag .. "the field keeps the play minimum (to the grid)",
					L.field.w >= want[1] - 2 and L.field.h >= want[2] - 2 or L.field.w == L.screen.w
				)
			end
			-- overlaps
			local leaves, bars = {}, {}
			for _, r in L.rects do
				if r.kind == "stat" or r.kind == "key" or r.kind == "pad" then
					table.insert(leaves, r)
				elseif r.kind == "bar" or r.kind == "tabL" or r.kind == "tabR" then
					table.insert(bars, r)
				end
			end
			t.check(tag .. "the screen has a field", L.field.w > 0)
			local overlaps, minGap = {}, 999
			for i = 1, #leaves do
				for j = i + 1, #leaves do
					if Layout.intersects(leaves[i], leaves[j]) then
						table.insert(overlaps, leaves[i].name .. "/" .. leaves[j].name)
					else
						minGap = math.min(minGap, gap(leaves[i], leaves[j]))
					end
				end
			end
			for i = 1, #bars do
				for j = i + 1, #bars do
					if Layout.intersects(bars[i], bars[j]) then
						table.insert(overlaps, bars[i].name .. "/" .. bars[j].name)
					end
				end
			end
			for _, bar in bars do
				if Layout.intersects(bar, L.field) and not L.fullBleed then
					table.insert(overlaps, bar.name .. "/Field")
				end -- a strip may sit flush on the field (Basket Toss): that gap is 0 by design
				for _, leaf in leaves do
					if leaf.kind == "pad" and Layout.intersects(bar, leaf) then
						table.insert(overlaps, bar.name .. "/" .. leaf.name)
					end
					if leaf.kind ~= "pad" and Layout.intersects(bar, leaf) and not inside(leaf, bar) then
						table.insert(overlaps, bar.name .. " cuts " .. leaf.name)
					end
				end
			end
			for _, leaf in leaves do
				if leaf.kind == "pad" and Layout.intersects(leaf, L.field) and not L.fullBleed then
					table.insert(overlaps, leaf.name .. "/Field (pads sit on the stage)")
				end
				if leaf.kind ~= "pad" and Layout.intersects(leaf, L.field) and not L.fullBleed then
					local home = false
					for _, bar in bars do
						home = home or inside(leaf, bar)
					end
					if not home then
						table.insert(overlaps, leaf.name .. " lies on the field")
					end
				end
			end
			t.equal(tag .. "no overlaps", table.concat(overlaps, ", "), "")
			t.check(tag .. "the smallest gap is 6 px or more (" .. minGap .. ")", minGap >= 6)
			-- the top strip: at most 3 elements, Leave included, and Leave is a 33 px key with a 45 px hit area
			local top = 0
			for _, r in L.rects do
				if r.edge == "top" and (r.kind == "stat" or r.kind == "key") then
					top += 1
				end
			end
			t.check(tag .. "at most 3 elements in the top strip (" .. top .. ")", top <= 3)
			t.equal(tag .. "Leave is 33 wide", L.leave.w, H.Key)
			for _, strip in L.strips do
				t.equal(tag .. strip.name .. " is a whole strip tall", strip.h, H.Bar)
			end
			for _, slot in L.slots do
				t.check(tag .. slot.name .. " fits its strip", slot.h <= H.Bar - H.TextY)
			end
			t.equal(tag .. "its hit area is 45", L.leave.hit.w, H.KeyHit)
			t.check(
				tag .. "the hit area stays on the screen (6 px may reach into the frame)",
				L.leave.hit.x >= L.screen.x and L.leave.hit.x + L.leave.hit.w <= L.screen.x + L.screen.w and L.leave.hit.y >= L.screen.y - 6
			)
			for _, pad in L.pads do
				t.check(tag .. pad.name .. " is the one keycap size", pad.w == H.PadW and pad.h == H.PadH)
			end
			-- the intro card and the flash ribbon stay on the screen
			t.check(tag .. "the intro card is on the screen", inside(L.intro, L.screen))
			t.check(tag .. "the flash ribbon is on the screen", inside(L.flash, L.screen))
		end
	end

	-- F8 (arcade-polish-overlays): the Leave hit is at least MinTap px ON THE GLASS, whatever the stage's UIScale (the portrait tablet
	-- 1032 x 1375 draws the 1375 x 974 layout at 0.75: a 45 px hit read 33 px). The drawn key stays 33 px.
	t.equal("the hit area is 45 at scale 1", Layout.hitSize(1), H.KeyHit)
	t.equal("the hit area is 45 when the stage is scaled up", Layout.hitSize(1.25), H.KeyHit)
	t.equal("the hit area is 59 design px at scale 0.75", Layout.hitSize(0.75), 59)
	t.equal("the hit area is 88 design px at the smallest scale 0.5", Layout.hitSize(Config.GameShell.MinScale), 88)
	for _, scale in { 1, 1.25, 1032 / 1375, 0.6, Config.GameShell.MinScale } do
		for _, dev in DEVICES do
			for _, game in Layout.games() do
				local tag = ("%s on %s at scale %.2f: "):format(game, dev.name, scale)
				local L = Layout.compute(game, dev.safe, scale)
				local hit = L.leave.hit
				t.check(
					tag .. "Leave hit is 44 px or more on the glass",
					hit.w * scale >= Config.UIKit.MinTap - 1e-9 and hit.h * scale >= Config.UIKit.MinTap - 1e-9
				)
				t.equal(tag .. "the key is still drawn 33 px", L.leave.w, H.Key)
				t.check(
					tag .. "the hit covers the key",
					hit.x <= L.leave.x and hit.y <= L.leave.y and hit.x + hit.w >= L.leave.x + L.leave.w and hit.y + hit.h >= L.leave.y + L.leave.h
				)
				t.check(
					tag .. "the hit stays on the screen (6 px may reach into the frame above)",
					hit.x >= L.screen.x and hit.x + hit.w <= L.screen.x + L.screen.w and hit.y >= L.screen.y - 6
				)
			end
		end
	end

	-- F1 (arcade-polish-overlays): the tournament banner shrinks into a chip in a free corner while a game is open. The chip slot never
	-- touches a stat, a strip tab, a pad, the Leave hit, the intro card or the play field.
	do
		local CHIP_DEVICES = { { name = "tablet upright (1375 x 974 at 0.75)", safe = { w = 1375, h = 974 }, scale = 1032 / 1375 } }
		for _, dev in DEVICES do
			table.insert(CHIP_DEVICES, { name = dev.name, safe = dev.safe, scale = 1 })
		end
		for _, dev in CHIP_DEVICES do
			for _, game in Layout.games() do
				local tag = ("%s on %s: chip "):format(game, dev.name)
				local L = Layout.compute(game, dev.safe, dev.scale)
				local chip = L.chip
				t.check(tag .. "exists", chip ~= nil)
				if chip then
					t.check(tag .. "is at least " .. H.ChipMinW .. " px wide and at most " .. H.ChipMaxW, chip.w >= H.ChipMinW and chip.w <= H.ChipMaxW)
					t.check(tag .. "is inside the screen", inside(chip, L.screen))
					t.check(tag .. "sits in the top strip's row or just under the strip", chip.y == L.screen.y + 3 or chip.y == L.screen.y + H.Bar + H.Gap)
					t.check(
						tag .. "is on the 3 px grid",
						(chip.x - L.screen.x) % 3 == 0 and (chip.y - L.screen.y) % 3 == 0 and chip.w % 3 == 0 and chip.h % 3 == 0
					)
					t.check(tag .. "is clear of the Leave hit", not Layout.intersects(chip, L.leave.hit))
					t.check(tag .. "is clear of the intro card", not Layout.intersects(chip, L.intro))
					t.check(
						tag .. "is " .. H.ChipFieldGap .. " px or more from the play field",
						L.fullBleed or (not Layout.intersects(chip, L.field) and gap(chip, L.field) >= H.ChipFieldGap)
					)
					if L.fullBleed then
						t.check(tag .. "stays above where play starts", chip.y + chip.h <= L.safeTop)
					end
					for _, r in L.rects do
						if r.kind == "tabL" or r.kind == "tabR" then
							t.check(tag .. "is clear of " .. r.name, not Layout.intersects(chip, r))
						end
						if r.kind == "stat" or r.kind == "pad" then
							t.check(tag .. "is clear of " .. r.name .. " by the strip gap", not Layout.intersects(chip, r) and gap(chip, r) >= H.Gap)
						end
					end
				end
			end
		end
	end

	-- The round-4 defects, one by one.
	local snack = Layout.compute("SnackDrop", { w = 750, h = 323 })
	t.equal("Snack Drop is full-bleed: the field is the whole screen (width)", snack.field.w, snack.screen.w)
	t.equal("Snack Drop is full-bleed (height)", snack.field.h, snack.screen.h)
	t.equal("Snack Drop's screen is 708 wide on a phone held sideways", snack.screen.w, 708)
	t.equal("Snack Drop's screen is 309 tall", snack.screen.h, 309)
	t.check("Snack Drop's pad is at the left edge of the screen", snack.by.PadL.x - snack.screen.x <= 12)
	t.check("Snack Drop's pad clears the bottom tabs by 6 px", snack.by.PadL.y + snack.by.PadL.h + 6 <= snack.by.BottomTabL.y)
	t.equal("Snack Drop tells the game where play starts below the top bar", snack.safeTop, snack.screen.y + H.Bar)

	local bagel = Layout.compute("SpellVolley", { w = 750, h = 323 })
	t.equal("Bagel Tennis shows no stat in the top strip", #(function()
		local n = {}
		for _, s in bagel.slots do
			if s.edge == "top" then
				table.insert(n, s)
			end
		end
		return n
	end)(), 0)
	t.equal("Bagel Tennis's top-right tab holds the X alone (45 wide)", bagel.by.TopTabR.w, 45)
	t.check("Bagel Tennis scores are the bottom tabs", bagel.by["Stat:mine"].edge == "bottom" and bagel.by["Stat:theirs"].edge == "bottom")
	t.check("the table frame is used for Bagel Tennis", bagel.frameKind == "table" and bagel.frame.image == "frameTable")

	local basket = Layout.compute("BasketToss", { w = 750, h = 323 })
	t.equal("Basket Toss's bar sits flush on the field's top edge", basket.by.TopBar.y + basket.by.TopBar.h, basket.field.y)
	t.equal("a hoop machine frames Basket Toss", basket.frameKind, "hoop")
	t.equal("a racing rig frames Mountain Racers", Layout.compute("MountainRacers", { w = 750, h = 323 }).frameKind, "rig")
	t.equal("Mountain Racers' screen is 708 x 303 on a phone held sideways", Layout.compute("MountainRacers", { w = 750, h = 323 }).screen.h, 303)

	-- Streak display only where the brief names it: the layout has a streak slot exactly for those games.
	for _, game in Layout.games() do
		local L = Layout.compute(game, { w = 750, h = 323 })
		t.equal(game .. ": a streak slot exists exactly where Config names the game", L.by["Stat:streak"] ~= nil, Config.ArcadeHud.Streak.Games[game] == true)
	end

	-- F3 (arcade-polish-fieldsize): a screen of any shape gets a design of its own, never the landscape image scaled.
	local function design(w: number, h: number)
		local d, scale = Layout.designFor(w, h)
		return d.w, d.h, scale
	end
	local dw, dh, ds = design(750, 323)
	t.check("phone sideways keeps its one design (750 x 323 at scale 1)", dw == 750 and dh == 323 and ds == 1)
	dw, dh, ds = design(401, 720)
	t.check("phone upright 401 x 720 is its own design at scale 1", dw == 401 and dh == 720 and ds == 1)
	dw, dh, ds = design(1375, 974)
	t.check("tablet 1375 x 974 is its own design at scale 1", dw == 1375 and dh == 974 and ds == 1)
	dw, dh, ds = design(1032, 1317)
	t.check("tablet upright 1032 x 1317 is its own design at scale 1 (not the landscape image at 0.75)", dw == 1032 and dh == 1317 and ds == 1)
	dw, dh, ds = design(412, 857)
	t.check(
		"a taller phone (412 x 857) keeps the 401 wide design and gets a taller one",
		dw >= 401 and dh > 720 and math.abs(dw * ds - 412) < 1 and math.abs(dh * ds - 857) < 1
	)
	dw, dh, ds = design(768, 966)
	t.check(
		"an iPad upright (768 x 966) is a tall design scaled to fit, filling the view",
		Layout.modeOf({ w = dw, h = dh }) == "tall" and math.abs(dw * ds - 768) < 1 and math.abs(dh * ds - 966) < 1
	)
	dw, dh, ds = design(1024, 768)
	t.check(
		"a 1024 x 768 landscape tablet is a wide design scaled to fit, filling the view",
		Layout.modeOf({ w = dw, h = dh }) == "wide" and ds < 1 and math.abs(dw * ds - 1024) < 1.5
	)
	-- (a screen too short for the design scales the design down rather than overflow it)
	do
		local d2, s2 = Layout.designFor(1920, 600)
		t.check("a short wide window scales the design down to fit its height", d2.h * s2 <= 601 and s2 < 1 and Layout.modeOf(d2) ~= "short")
	end
	t.equal("a wide tall screen is the tall mode", Layout.modeOf({ w = 1032, h = 1317 }), "tall")
	t.equal("a wide landscape screen is the wide mode", Layout.modeOf({ w = 1375, h = 974 }), "wide")
	t.equal("a phone upright is the narrow mode (never tall)", Layout.modeOf({ w = 401, h = 1200 }), "narrow")

	-- The field is the largest of its own shape that fits, on the grid, never under the play minimum, and the same shape as the minimum.
	-- `FIELD_SHARE` is the table the card pack records: field and screen share of the safe area, per game and device.
	local GROWN = { { 401, 720 }, { 1375, 974 }, { 1032, 1317 } }
	for _, d in GROWN do
		for _, game in Layout.games() do
			local L = Layout.compute(game, { w = d[1], h = d[2] })
			local tag = ("%s %dx%d: "):format(game, d[1], d[2])
			local minW, minH = Layout.fieldSize(game, L.mode)
			if minW and not L.fullBleed then
				t.check(tag .. "the field is never under the minimum", L.field.w >= minW and L.field.h >= minH)
				t.check(tag .. "the field keeps the minimum's shape", math.abs(L.field.w / L.field.h - minW / minH) < 0.02)
			end
			if not L.fullBleed then
				t.check(tag .. "the field starts clear of the tournament chip's row", L.field.y - L.screen.y >= 3 + H.Key + H.ChipFieldGap)
				if L.mode ~= "narrow" then -- (the phone upright's field is the screen's width: its bevel hangs into the frame, as designed)
					t.check(
						tag .. "the field is within the screen with its bevel clear",
						L.field.x - L.screen.x >= 3 and L.screen.x + L.screen.w - L.field.x - L.field.w >= 3
					)
				end
			end
			for _, band in { { "marquee", L.marquee }, { "deck", L.deck } } do
				local r = band[2]
				if r then
					t.check(tag .. band[1] .. " is inside the screen", inside(r, L.screen))
					t.check(tag .. band[1] .. " is off the field", not Layout.intersects(r, L.field))
					t.check(
						tag .. band[1] .. " is on the 3 px grid",
						(r.x - L.screen.x) % 3 == 0 and (r.y - L.screen.y) % 3 == 0 and r.w % 3 == 0 and r.h % 3 == 0
					)
					t.check(tag .. band[1] .. " is at least 60 px tall", r.h >= 60)
					for _, strip in L.strips do
						t.check(tag .. band[1] .. " is off the strip " .. strip.name, not Layout.intersects(r, strip))
					end
				end
			end
			if L.deck then
				for _, pad in L.pads do
					t.check(tag .. pad.name .. " sits on the deck", inside(pad, L.deck))
				end
			end
		end
	end
	-- Snake draws a whole number of art pixels per cell on a bigger screen (its wall is 12 px per 300 px of field, rounded).
	for _, d in { { 1375, 974 }, { 1032, 1317 } } do
		local L = Layout.compute("Snake", { w = d[1], h = d[2] })
		local wall = 12 * math.max(1, math.floor(L.field.w / 300 + 0.5))
		local cell = (L.field.w - 2 * wall) / Config.Snake.GridSize
		t.equal(("Snake %dx%d: the field is square"):format(d[1], d[2]), L.field.w, L.field.h)
		t.check(("Snake %dx%d: a cell is a whole number of 3 px art pixels (%s)"):format(d[1], d[2], tostring(cell)), cell % 3 == 0 and cell >= 21)
	end
	-- The phone upright and the tablet upright show the marquee and the deck for every game that has room (all but the full-bleed Snack Drop).
	for _, d in { { 401, 720 }, { 1032, 1317 } } do
		for _, game in Layout.games() do
			local L = Layout.compute(game, { w = d[1], h = d[2] })
			if game ~= "SnackDrop" then
				t.check(("%s %dx%d: has a marquee and a deck"):format(game, d[1], d[2]), L.marquee ~= nil and L.deck ~= nil)
			end
		end
	end
	-- Brick Buddies on a wide landscape tablet leaves the side columns its plaques hang in.
	do
		local L = Layout.compute("BrickBuddies", { w = 1375, h = 974 })
		local BrickHud = t.load("src/shared/BrickHud.luau")
		t.check("Brick Buddies on the tablet leaves a column for each plaque", L.field.x - L.screen.x >= BrickHud.PlaqueW + 12)
	end

	-- The two measures Daniel set on 2026-11-07 (R-0033 criterion 9), computed by the layout for every game on every device:
	--   (1) screenShare: the lit game screen (frame, strips, marquee, deck) over the game's ScreenGui, at least ScreenShareMin on all four devices;
	--   (2) fieldFill: how much of the screen's SHORTER side the play field spans (the field's width on a screen held upright, its height on one
	--       held sideways), at least FieldFillMin on all four devices (R-0041 added the phone sideways: Run and Escape's 453 x 255 field is
	--       82.5 percent of its 309 px screen, the one cell there under the target) WHERE THE GAME ALLOWS.
	-- Where a game cannot, ALLOW holds the reason and the number it reaches; the floor is that number rounded down, so the field cannot shrink
	-- unseen, and an entry whose game now reaches FieldFillMin must be removed.
	do
		local FILL = H.FieldFillMin
		local ALLOW = {
			["BasketToss@wide"] = {
				decided = "Daniel, 2026-11-07",
				floor = 0.82,
				why = "the field is 1.67 wide against a 1.39 screen: width-limited at 1326 of 1332 px, so 795 of 960 px tall (82.8%)",
			},
			["RunEscape@wide"] = {
				decided = "Daniel, 2026-11-07",
				floor = 0.77,
				why = "the field is 1.78 wide against a 1.39 screen: width-limited at 1326 of 1332 px, so 744 of 960 px tall (77.5%)",
			},
			["MountainRacers@wide"] = {
				decided = "Daniel, 2026-11-07",
				floor = 0.82,
				why = "the pad row (66 px) and the tournament chip's clear (66 px) come out of the height: 783 of 954 px (82.1%); pads beside the field would cost width (1080 x 675, 70%)",
			},
			["BrickBuddies@wide"] = {
				decided = "Daniel, 2026-11-07",
				floor = 0.84,
				why = "the LEVEL and BRICKS plaques need a 126 px column each side (BrickHud.plaqueAt): width 1080, so 810 of 960 px (84.4%)",
			},
			["RunEscape@short"] = {
				decided = "Daniel, 2026-11-07",
				floor = 0.82,
				why = "the designed phone layout: a 453 x 255 field in a 708 x 309 screen (82.5%); the pads, their words and the stat decals fill the side columns",
			},
		}
		-- the guard: nil when a cell is fine, else why not (a function, so the mutation below can run it on a halved field)
		local function verdict(L, key)
			if L.screenShare < H.ScreenShareMin then
				return ("screen share %.3f is under %.2f"):format(L.screenShare, H.ScreenShareMin)
			end
			local allow = ALLOW[key]
			if L.fieldFill >= FILL then
				return if allow then "reaches the target now: remove it from ALLOW" else nil
			end
			if allow and L.fieldFill >= allow.floor then
				return nil
			end
			return ("field fill %.3f is under %.2f%s"):format(L.fieldFill, FILL, if allow then " (floor " .. allow.floor .. ")" else "")
		end
		for _, dev in DEVICES do
			for _, game in Layout.games() do
				local L = Layout.compute(game, dev.safe)
				local key = game .. "@" .. dev.mode
				local why = verdict(L, key)
				t.check(
					("%s on %s: screen share %.3f, field fill %.3f%s%s"):format(
						game,
						dev.name,
						L.screenShare,
						L.fieldFill,
						if ALLOW[key] then " (allowed: " .. ALLOW[key].why .. ")" else "",
						if why then " FAIL: " .. why else ""
					),
					why == nil
				)
				-- the mutation: the same cell with the field halved must fail the guard (so the guard is not vacuous)
				if not L.fullBleed then
					local halved = table.clone(L)
					halved.field = { x = L.field.x, y = L.field.y, w = L.field.w / 2, h = L.field.h / 2 }
					halved.fieldFill = Layout.fieldFill(halved.field, halved.screen)
					t.check(game .. " on " .. dev.name .. ": a halved field fails the guard", verdict(halved, key) ~= nil)
				end
			end
		end
		-- every allow-list entry names a real cell that is under the target and carries Daniel's decision
		for key, entry in ALLOW do
			t.check("the allow-list entry " .. key .. " records who decided it", string.find(entry.decided or "", "Daniel", 1, true) ~= nil)
			local game, mode = string.match(key, "^(%w+)@(%w+)$")
			local seen = false
			for _, dev in DEVICES do
				if dev.mode == mode and Layout.compute(game, dev.safe).fieldFill < FILL then
					seen = true
				end
			end
			t.check("the allow-list entry " .. key .. " is a real cell under the target", seen)
		end
		-- Snake's wall is one shared rule: the layout and the game read it from ArcadeLayout.snakeWall
		t.equal("Snake's wall is 12 px at 300 px of field", Layout.snakeWall(300), 12)
		t.equal("Snake's wall is 36 px at 882 px of field", Layout.snakeWall(882), 36)
		local snakeSource = require("@lune/fs").readFile("src/client/Games/Snake.luau")
		t.check("Games/Snake.luau reads the wall from ArcadeLayout.snakeWall", string.find(snakeSource, "ArcadeLayout.snakeWall(fieldW)", 1, true) ~= nil)
	end
end
