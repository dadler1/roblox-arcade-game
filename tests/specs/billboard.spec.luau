-- Billboard sprites of the two 3D arcade games (card arcade-replay-3d, R-0033): the projection of a world point to the screen, the
-- whole-number sprite steps, the depth order, and the camera fit that keeps Snack Drop's arena below the shell's top bar and clear of
-- its move keycap on the three designed devices. Pure arithmetic (shared/Billboard); the engine draws the same camera.

return function(t)
	t.tag("ui", "layout")
	local Billboard = t.load("src/shared/Billboard.luau")
	local Layout = t.load("src/shared/ArcadeLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local C = Config.SnackDrop
	local T = Config.ArcadeHud.Tuning.SnackDrop

	-- A camera at the origin looking down -z, 90 degrees tall in a 200 x 100 view: f = 50 px per unit at depth 1
	local function straight()
		return Billboard.camera({ 0, 0, 0 }, { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, -1 }, 90, 200, 100)
	end

	t.test("a point ahead lands where perspective puts it", function()
		local cam = straight()
		local x, y, depth, pps = Billboard.project(cam, 0, 0, -10)
		t.check("dead ahead is the centre x", math.abs(x - 100) < 1e-9)
		t.check("dead ahead is the centre y", math.abs(y - 50) < 1e-9)
		t.equal("depth is the distance along the look vector", depth, 10)
		t.check("px per unit falls with depth", math.abs(pps - 5) < 1e-9)
		local rx, ry = Billboard.project(cam, 10, 10, -10)
		t.check("a point right of the axis lands right", math.abs(rx - 150) < 1e-9)
		t.check("a point above the axis lands higher on screen", math.abs(ry - 0) < 1e-9)
		local nx = Billboard.project(cam, 0, 0, 5)
		t.equal("a point behind the camera is not drawn", nx, nil)
		local close = Billboard.project(cam, 0, 0, -0.2)
		t.equal("a point nearer than the near limit is not drawn", close, nil)
	end)

	t.test("sprites step in whole numbers, half for a far thing, none for a speck", function()
		t.equal("a thing as wide as its sprite is 1x", Billboard.scale(24, 24, 3), 1)
		t.equal("twice as wide is 2x", Billboard.scale(47, 24, 3), 2)
		t.equal("the step is capped", Billboard.scale(400, 24, 3), 3)
		t.equal("a far thing is half size", Billboard.scale(12, 24, 3), 0.5)
		t.equal("a speck is not drawn", Billboard.scale(5, 24, 3), 0)
		for px = 1, 300 do
			local k = Billboard.scale(px, 21, 3)
			t.check(("px %d gives a legal step"):format(px), k == 0 or k == 0.5 or k == 1 or k == 2 or k == 3)
		end
	end)

	t.test("nearer sprites draw over farther ones", function()
		t.check("a nearer sprite has the higher ZIndex", Billboard.zIndex(10) > Billboard.zIndex(60))
		t.check("the ZIndex stays in range", Billboard.zIndex(0) <= 999 and Billboard.zIndex(1e6) >= 1)
	end)

	-- The fit: for each device, Snack Drop's arena sits in the play region the game computes (below safeTop, clear of the keycap and the
	-- bottom tab), so no snack, shadow or the player is under the HUD.
	t.test("the arena fits the play region on every device", function()
		local devices = { { 750, 323 }, { 401, 720 }, { 1375, 974 } }
		local points = {}
		for _, sx in { -1, 1 } do
			table.insert(points, { sx * (C.HalfWidth + 4), 0, C.HalfDepth + 3 })
			table.insert(points, { sx * (C.HalfWidth + 4), 0, -C.HalfDepth - 3 })
			table.insert(points, { sx * (C.HalfWidth + 4), 3, -C.HalfDepth - 3 })
		end
		for _, dev in devices do
			local L = Layout.compute("SnackDrop", { w = dev[1], h = dev[2] })
			local field = L.field
			local pad = L.pads[1]
			-- the game's own region (Billboard.snackRegion is what SnackDrop.luau calls)
			local region = Billboard.snackRegion(L, T)
			local top, w, h = region.y, region.w, region.h
			t.check(dev[1] .. ": the region starts below safeTop", region.y >= L.safeTop - field.y)
			t.check(dev[1] .. ": the region is clear of the keycap", region.x >= pad.x - field.x + pad.w or region.y + region.h <= pad.y - field.y)
			t.check(dev[1] .. ": the region is inside the field", region.x >= 0 and region.x + region.w <= field.w and region.y + region.h <= field.h)
			local fit = Billboard.fitArena(w, h, T.Fov, T.Pitch, points, 3)
			local name = ("%dx%d"):format(dev[1], dev[2])
			t.check(name .. ": the arena fits the region", fit ~= nil)
			if fit then
				t.check(name .. ": inside on the left", fit.minX >= 3 - 0.5)
				t.check(name .. ": inside on the right", fit.maxX <= w - 3 + 0.5)
				t.check(name .. ": below the top bar", fit.minY >= 3 - 0.5)
				t.check(name .. ": above the keycap or the tab", fit.maxY <= h - 3 + 0.5)
				t.check(name .. ": the region itself is below safeTop", top + 3 >= L.safeTop - field.y)
				t.check(
					name .. ": the arena is not tiny (it uses at least 70 percent of one side)",
					(fit.maxX - fit.minX) >= 0.7 * (w - 6) or (fit.maxY - fit.minY) >= 0.7 * (h - 6)
				)
				-- the floor corners are real: the near-left floor corner is left of the near-right one, and nearer corners are lower
				local cam = fit.cam
				local lx, ly = Billboard.project(cam, -C.HalfWidth, 0, C.HalfDepth)
				local rx = Billboard.project(cam, C.HalfWidth, 0, C.HalfDepth)
				local _, fy = Billboard.project(cam, 0, 0, -C.HalfDepth)
				t.check(name .. ": the floor's left edge is left of its right edge", lx < rx)
				t.check(name .. ": the near edge is lower on screen than the far edge", ly > fy)
			end
		end
	end)

	t.test("a fit that cannot hold the points returns nil", function()
		local far = { { -1e6, 0, 0 }, { 1e6, 0, 0 } }
		t.equal("a huge spread does not fit a small view", Billboard.fitArena(100, 100, 48, 44.5, far, 3), nil)
	end)

	-- Card 05a4d7: the shelf plan is pure, and Snack Drop builds from it (no second copy of the numbers).
	do
		local S = Billboard.Shelf
		local plan = Billboard.shelfPlan(0, 200, 401)
		t.equal("200 px of room is 3 rows (one per 60 px)", plan.rows, 3)
		t.equal("a 401 px field holds 6 snacks a row", plan.count, 6)
		t.equal("instances are rows times (shelf, lip and the snacks)", plan.instances, 3 * (S.Parts + 6))
		t.equal("119 px of room is 1 row", Billboard.shelfPlan(0, 119, 401).rows, 1)
		t.equal("no room is no shelves", Billboard.shelfPlan(100, 100, 401).instances, 0)
		t.equal("a negative room is no shelves", Billboard.shelfPlan(200, 100, 401).rows, 0)
		t.equal("never more than MaxRows", Billboard.shelfPlan(0, 5000, 401).rows, S.MaxRows)
		t.equal("the most a 1032 px field makes", Billboard.shelfInstancesMax(1032), S.MaxRows * (S.Parts + (1032 - 24) // 54))
		t.check("a 1375 px field makes 60 to 90 shelf instances", Billboard.shelfInstancesMax(1375) >= 60 and Billboard.shelfInstancesMax(1375) <= 90)
		local game = require("@lune/fs").readFile("src/client/Games/SnackDrop.luau")
		t.check("Snack Drop builds its shelves from the plan", game:find("Billboard.shelfPlan(top, bottom, fieldW)", 1, true) ~= nil)
		t.check(
			"Snack Drop keeps no literal shelf step",
			game:find("i * 54", 1, true) == nil and game:find("// 54", 1, true) == nil and game:find("// 60", 1, true) == nil
		)
	end
end
