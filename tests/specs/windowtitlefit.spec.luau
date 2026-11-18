-- The window title's fit settles (ticket ui-wave-cheap-fixes, bot finding F2). UI.titleTab re-fits the title whenever its TextBounds change, and
-- changing the TextSize changes TextBounds, so a title right at the shrink threshold flipped 26 -> 22 -> 26 until the engine stopped it with
-- "Maximum event re-entrancy depth exceeded for TextBoundsChanged when calling fit on line 774 in Client.UI". The cause is a pixel or two of
-- rounding: the title is measured at its current size and scaled up to 26. This runs the same loop on the pure step with a text engine that
-- rounds each width to a whole pixel, over every title width, window width, inset and right reserve, and demands it settles in one step.

return function(t)
	local WindowLayout = t.load("src/shared/WindowLayout.luau")
	local FULL, SMALL = WindowLayout.TitleSize, WindowLayout.TitleSizeSmall

	-- a text engine: the width at `size` of a title that is `w26` wide at 26, rounded the way the engine rounds
	local ROUNDINGS = {
		round = function(x)
			return math.floor(x + 0.5)
		end,
		floor = math.floor,
		ceil = math.ceil,
	}

	-- steps until the size stops changing (cap 12); `oldRule` runs the pre-fix step (no hysteresis)
	local function settle(w26, contentW, inset, reserve, start, round, oldRule)
		local size = start
		for step = 1, 12 do
			local bounds = round(w26 * size / FULL)
			local nextSize
			if oldRule then
				nextSize = WindowLayout.titleSize(bounds * FULL / size, contentW, inset, reserve)
			else
				nextSize = WindowLayout.stepTitleSize(size, bounds, contentW, inset, reserve)
			end
			if nextSize == size then
				return step - 1, size
			end
			size = nextSize
		end
		return 12, size
	end

	t.test("the title fit settles in one step at every width", function()
		local worst, runs = 0, 0
		for _, contentW in { 150, 230, 291, 320, 377, 450, 600 } do
			for _, inset in { 0, 60 } do
				for _, reserve in { 0, 70 } do
					for w26 = 40, 400, 0.5 do
						for _, round in ROUNDINGS do
							for _, start in { FULL, SMALL } do
								local steps = settle(w26, contentW, inset, reserve, start, round, false)
								worst = math.max(worst, steps)
								runs += 1
							end
						end
					end
				end
			end
		end
		t.check(("never more than one change before it settles (worst %d in %d runs)"):format(worst, runs), worst <= 1)
	end)

	t.test("the old step could flip-flop forever (the bug this guards)", function()
		local flips = 0
		for _, contentW in { 230, 291, 320, 377, 450 } do
			for w26 = 40, 400, 0.5 do
				for _, round in ROUNDINGS do
					if select(1, settle(w26, contentW, 0, 0, FULL, round, true)) >= 12 then
						flips += 1
					end
				end
			end
		end
		t.check(("the pre-fix rule never settles for some widths (found %d)"):format(flips), flips > 0)
	end)

	t.test("the step still shrinks when the title is too wide and grows back when there is room", function()
		-- a 200 px title (at 26) in a 291 px window: tab end 2 + 200 + 32 = 234, cluster at 291 - 44 = 247: 234 + 8 <= 247 fits
		t.equal("fits at 26", WindowLayout.stepTitleSize(FULL, 200, 291), FULL)
		t.equal("too wide shrinks", WindowLayout.stepTitleSize(FULL, 230, 291), SMALL)
		-- the same title at 22 measures 230 * 22 / 26 = 195; the window grows to 400: plenty of room, back to 26
		t.equal("a small title grows back once the window is wide", WindowLayout.stepTitleSize(SMALL, 195, 400), FULL)
		-- right at the edge it stays small (no flip)
		t.equal("a small title right at the edge stays small", WindowLayout.stepTitleSize(SMALL, 170, 291), SMALL)
		t.check("the hysteresis is positive", WindowLayout.TitleHysteresis > 0)
	end)

	-- the client passes the step its own size: the guard is in the source, since an Instance cannot run in Lune
	t.test("UI.titleTab uses the step and keeps a depth guard", function()
		local source = require("@lune/fs").readFile("src/client/UI.luau")
		t.check("fit calls WindowLayout.stepTitleSize", source:find("WindowLayout.stepTitleSize(heading.TextSize", 1, true) ~= nil)
		t.check("fit has a depth guard", source:find("depth >= 2", 1, true) ~= nil)
		t.check("fit only writes TextSize when it changes", source:find("if size ~= heading.TextSize then", 1, true) ~= nil)
	end)
end
