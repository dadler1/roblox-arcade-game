-- The arcade pads keep clear of the engine's touch thumbstick (LB2, card 6af5dc0e, V7; studio run 2 section "UI audit 750x381").
-- Studio run 2 measured the thumbstick as 74 x 74 at 29,230 on 750 x 381 (it overlapped the left pad by 2590 px2 in Snack Drop and by
-- 814 px2 in Run and Escape) and as 148 x 148 at 58,788 on 1375 x 1032. For every arcade game on the four designed safe areas, no pad
-- (the keycap, which carries its word) lies in the thumbstick or in the 9 px of keep-out round it; every pad stays 44 px or more on both
-- sides, on the screen, clear of the field (a full-bleed game's field is its whole screen), the strips, the Leave key and the other pad.
-- The numbers of the audit are pinned here, never read from Config alone.

return function(t)
	t.tag("ui", "layout")
	local Layout = t.load("src/shared/ArcadeLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local H = Config.ArcadeHud

	local DEVICES = {
		{ name = "phone sideways 750x381", safe = { w = 750, h = 323 }, thumb = { x = 29, y = 230, w = 74, h = 74 } },
		{ name = "phone upright 401x778", safe = { w = 401, h = 720 }, thumb = { x = 29, y = 627, w = 74, h = 74 } },
		{ name = "tablet 1375x1032", safe = { w = 1375, h = 974 }, thumb = { x = 58, y = 788, w = 148, h = 148 } },
		{ name = "tablet upright 1032x1375", safe = { w = 1032, h = 1317 }, thumb = { x = 58, y = 1131, w = 148, h = 148 } },
	}

	local function meets(a, b)
		return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
	end
	local function overlap(a, b)
		local w = math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x)
		local h = math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y)
		return if w > 0 and h > 0 then w * h else 0
	end

	-- The audit's numbers (studio run 2): the rule's own thumbstick is the measured one, on the phone and the tablet.
	t.equal("the keep-out numbers are the audit's: 29 from the left", H.Thumb.Left, 29)
	t.equal("74 px on a phone", H.Thumb.Size, 74)
	t.check("a margin of at least 6 px round it", H.Thumb.Margin >= 6)
	for _, dev in DEVICES do
		local th = Layout.thumbstick(dev.safe)
		t.check(
			("%s: the thumbstick is where the audit found it (%d,%d %dx%d)"):format(dev.name, th.x, th.y, th.w, th.h),
			th.x == dev.thumb.x and th.y == dev.thumb.y and th.w == dev.thumb.w and th.h == dev.thumb.h
		)
		local keep = Layout.keepOut(dev.safe)
		t.check(
			dev.name .. ": the keep-out is the thumbstick and the margin",
			keep.x == th.x - H.Thumb.Margin and keep.y == th.y - H.Thumb.Margin and keep.w == th.w + 2 * H.Thumb.Margin and keep.h == th.h + 2 * H.Thumb.Margin
		)
	end

	local checked = 0
	for _, dev in DEVICES do
		local keep = Layout.keepOut(dev.safe)
		for _, game in Layout.games() do
			local L = Layout.compute(game, dev.safe)
			for _, pad in L.pads do
				checked += 1
				local tag = ("%s %s %s: "):format(dev.name, game, pad.name)
				t.equal(tag .. "overlap with the thumbstick's keep-out", overlap(pad, keep), 0)
				t.check(tag .. "the pad is 44 px or more on both sides", pad.w >= Config.UIKit.MinTap and pad.h >= Config.UIKit.MinTap)
				t.check(
					tag .. "the pad is inside the screen",
					pad.x >= L.screen.x and pad.y >= L.screen.y and pad.x + pad.w <= L.screen.x + L.screen.w and pad.y + pad.h <= L.screen.y + L.screen.h
				)
				t.check(tag .. "the pad is on the 3 px grid", (pad.x - L.screen.x) % H.AP == 0 and (pad.y - L.screen.y) % H.AP == 0)
				if not L.fullBleed then
					t.equal(tag .. "overlap with the field", overlap(pad, L.field), 0)
				end
				for _, r in L.rects do
					if
						r ~= pad
						and (
							r.kind == "bar"
							or r.kind == "tabL"
							or r.kind == "tabR"
							or r.kind == "key"
							or r.kind == "pad"
							or r.kind == "stat"
							or r.kind == "plaque"
						)
					then
						-- a full-bleed game's strips lie over its field; a pad may not lie over a strip, a stat or another pad
						t.equal(tag .. "overlap with " .. r.name, overlap(pad, r), 0)
					end
				end
				t.equal(tag .. "overlap with the Leave key's hit area", overlap(pad, L.leave.hit), 0)
			end
			if #L.pads == 2 then
				t.equal(("%s %s: the two pads share one top edge"):format(dev.name, game), L.pads[1].y, L.pads[2].y)
			end
		end
	end
	t.check("pads were checked on every device", checked >= 4 * 4)
	t.check(
		"the pad on the left of Snack Drop and Run and Escape on the phone sideways is one of them",
		Layout.compute("SnackDrop", DEVICES[1].safe).pads[1] ~= nil
	)
	for _, row in { { "SnackDrop", "PadL" }, { "RunEscape", "PadL" } } do
		local L = Layout.compute(row[1], DEVICES[1].safe)
		local pad = L.by[row[2]]
		local th = Layout.thumbstick(DEVICES[1].safe)
		t.equal(
			row[1]
				.. " "
				.. row[2]
				.. " on 750x381: no overlap with the bare thumbstick (the audit found "
				.. (if row[1] == "SnackDrop" then 2590 else 814)
				.. " px2)",
			overlap(pad, th),
			0
		)
	end
end
