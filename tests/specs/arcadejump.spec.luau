--!nonstrict
-- The arcade pads keep clear of the engine's touch jump button (launch LS5 finding 2, cards 6aead2ec and 6af5dc0e).
-- Studio measured the jump button as 70 x 70 at 655,291 on 750 x 381 and at 306,688 on 401 x 778, and as 120 x 120 at 862,1165 on
-- 1032 x 1375 and at 1205,822 on 1375 x 1032 (screen px, so 58 px more than the arcade's safe area on top). It is hidden while a player sits
-- in a game, but the audit counts it: PadR overlapped it by 1800 px2 (1032x1375) and by 4094 px2 and 2324 px2 (1375x1032). For every arcade
-- game on the four designed safe areas no pad lies in the jump button or in the 9 px of keep-out round it, and none lies in the thumbstick's.

return function(t)
	t.tag("ui", "layout")
	local Layout = t.load("src/shared/ArcadeLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local H = Config.ArcadeHud
	local TOP = 58 -- the screen's top bar: studio rects are screen px

	local DEVICES = {
		{ name = "phone sideways 750x381", safe = { w = 750, h = 323 }, jump = { x = 655, y = 291, w = 70, h = 70 } },
		{ name = "phone upright 401x778", safe = { w = 401, h = 720 }, jump = { x = 306, y = 688, w = 70, h = 70 } },
		{ name = "tablet 1375x1032", safe = { w = 1375, h = 974 }, jump = { x = 1205, y = 822, w = 120, h = 120 } },
		{ name = "tablet upright 1032x1375", safe = { w = 1032, h = 1317 }, jump = { x = 862, y = 1165, w = 120, h = 120 } },
	}

	local function overlap(a, b)
		local w = math.min(a.x + a.w, b.x + b.w) - math.max(a.x, b.x)
		local h = math.min(a.y + a.h, b.y + b.h) - math.max(a.y, b.y)
		return if w > 0 and h > 0 then w * h else 0
	end

	t.equal("the jump button is 70 px on a phone", H.Jump.Size, 70)
	t.equal("and 120 px on a big screen", H.Jump.BigSize, 120)
	t.check("a margin of at least 6 px round it", H.Jump.Margin >= 6)
	for _, dev in DEVICES do
		local j = Layout.jumpButton(dev.safe)
		t.check(
			("%s: the jump button is where studio found it (%d,%d %dx%d)"):format(dev.name, j.x, j.y + TOP, j.w, j.h),
			j.x == dev.jump.x and j.y + TOP == dev.jump.y and j.w == dev.jump.w and j.h == dev.jump.h
		)
		local keep = Layout.jumpKeepOut(dev.safe)
		t.check(
			dev.name .. ": the keep-out is the jump button and the margin",
			keep.x == j.x - H.Jump.Margin and keep.y == j.y - H.Jump.Margin and keep.w == j.w + 2 * H.Jump.Margin and keep.h == j.h + 2 * H.Jump.Margin
		)
	end

	local checked = 0
	for _, dev in DEVICES do
		local jumpKeep = Layout.jumpKeepOut(dev.safe)
		local stickKeep = Layout.keepOut(dev.safe)
		for _, game in Layout.games() do
			local L = Layout.compute(game, dev.safe)
			for _, pad in L.pads do
				checked += 1
				local tag = ("%s %s %s: "):format(dev.name, game, pad.name)
				t.equal(tag .. "overlap with the jump button's keep-out", overlap(pad, jumpKeep), 0)
				t.equal(tag .. "overlap with the thumbstick's keep-out", overlap(pad, stickKeep), 0)
				t.check(tag .. "the pad is 44 px or more on both sides", pad.w >= Config.UIKit.MinTap and pad.h >= Config.UIKit.MinTap)
				t.check(
					tag .. "the pad is inside the screen",
					pad.x >= L.screen.x and pad.y >= L.screen.y and pad.x + pad.w <= L.screen.x + L.screen.w and pad.y + pad.h <= L.screen.y + L.screen.h
				)
				if not L.fullBleed then
					t.equal(tag .. "overlap with the field", overlap(pad, L.field), 0)
				end
				for _, r in L.rects do
					if r ~= pad and (r.kind == "bar" or r.kind == "key" or r.kind == "pad" or r.kind == "stat" or r.kind == "plaque") then
						t.equal(tag .. "overlap with " .. r.name, overlap(pad, r), 0)
					end
				end
			end
		end
	end
	t.check("the spec looked at pads", checked > 20)
end
