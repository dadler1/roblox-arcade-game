-- The private aura rings' plan (docs/cards/aura-private-arena.md, src/shared/AuraRoomPlan): where each ring is, the
-- pool that hands them out and the budgets of what one ring is built from.

local roblox = require("@lune/roblox")

local Vector3 = roblox.Vector3

return function(t)
	local Plan = t.load("src/shared/AuraRoomPlan.luau")
	local Config = t.load("src/shared/Config.luau")
	local Palette = t.load("src/shared/VenuePalette.luau")
	local cfg = Config.AuraRooms

	-- Where ----------------------------------------------------------------------------------------------------
	t.check("rings are on the floor (y 0), out of the way of FallenPartsDestroyHeight (-500)", cfg.Origin.Y == 0)
	t.check("ring 1 is far from the venue and its staged copy (X 1000..1250) and the game spawn", cfg.Origin.X >= 3000)
	t.check("rings are farther apart than twice the stream target radius (384) plus the floor", cfg.Spacing - cfg.FloorDiameter > 2 * 384)
	t.check("the pool is small (the card allows 6)", cfg.MaxRooms >= 1 and cfg.MaxRooms <= 6)
	local lastX = Plan.origin(cfg.MaxRooms, cfg).X
	t.check("the farthest ring is a sane distance out (precision stays under a thousandth of a stud)", lastX < 20000)
	for i = 1, cfg.MaxRooms do
		local o = Plan.origin(i, cfg)
		t.check(("ring %d is at y 0 and on the line"):format(i), o.Y == 0 and o.Z == 0 and o.X == cfg.Origin.X + (i - 1) * cfg.Spacing)
		local marks = Plan.marks(i, cfg)
		t.check(
			("ring %d marks are %d apart on its X axis"):format(i, cfg.MarkSpacing),
			math.abs((marks[2] - marks[1]).Magnitude - cfg.MarkSpacing) < 1e-6 and marks[1].Z == o.Z
		)
		t.check(("ring %d marks sit inside its floor with room to stand behind them"):format(i), (marks[1] - o).Magnitude + 3 + 4 < cfg.FloorDiameter / 2)
		t.equal(("ring %d is found at its centre"):format(i), Plan.indexAt(o + Vector3.new(0, 3, 0), cfg), i)
		t.equal(("ring %d is found at its mark"):format(i), Plan.indexAt(marks[2], cfg), i)
	end
	t.equal("the arena is in no ring", Plan.indexAt(Vector3.new(100, 2, -80), cfg), nil)
	t.equal("a spot between two rings is in none", Plan.indexAt(Plan.origin(1, cfg) + Vector3.new(cfg.Spacing / 2, 3, 0), cfg), nil)
	t.equal("a point far below a ring (fallen) is in none", Plan.indexAt(Plan.origin(1, cfg) - Vector3.new(0, 200, 0), cfg), nil)
	t.check("the two marks are as far apart as the arena pad's after VR3", cfg.MarkSpacing == 18)

	-- The pool ------------------------------------------------------------------------------------------------------
	local pool = Plan.newPool(3)
	t.equal("the first claim is ring 1", pool:claim("a"), 1)
	t.equal("then ring 2", pool:claim("b"), 2)
	t.equal("then ring 3", pool:claim("c"), 3)
	t.check("the pool is full", pool:full() and pool:used() == 3)
	t.equal("a fourth claim gets nothing", pool:claim("d"), nil)
	t.check("releasing the wrong owner does nothing", not pool:release(2, "x") and pool:used() == 3)
	t.check("releasing the owner frees the ring", pool:release(2, "b") and pool:used() == 2 and not pool:full())
	t.equal("a released ring is reused before a new one", pool:claim("e"), 2)
	t.check("releasing twice is harmless", pool:release(2) and not pool:release(2))
	t.equal("the lowest free ring is handed out", pool:claim("f"), 2)
	t.equal("ownerOf names the holder", pool:ownerOf(1), "a")

	-- What one ring is built from ---------------------------------------------------------------------------------------
	local plan = Plan.build(cfg)
	t.check(("at most %d parts"):format(cfg.PartCap), #plan.parts <= cfg.PartCap)
	t.check(("at most %d lights"):format(cfg.LightCap), #plan.lights <= cfg.LightCap and #plan.lights >= 1)
	local names, marks, floor = {}, 0, nil
	for _, p in plan.parts do
		t.check("part " .. p.name .. " has a unique name", not names[p.name])
		names[p.name] = true
		t.check("part " .. p.name .. " uses a palette token", Palette.color(p.token) ~= nil)
		t.check(
			"part " .. p.name .. " is no bigger than the ring",
			p.size.X <= cfg.FloorDiameter + 1 and p.size.Y <= cfg.FloorDiameter + 1 and p.size.Z <= cfg.FloorDiameter + 1
		)
		if Palette.roleOf(p.token) == "glow" then
			t.check(
				"the glow token (Cyan) is only ever a small neon mark or lens, never a surface: " .. p.name,
				p.material == "Neon" and math.min(p.size.X, p.size.Y, p.size.Z) <= 1.7
			)
		end
		if p.mark then
			marks += 1
		end
		if p.name == "Floor" then
			floor = p
		end
	end
	t.equal("two contestant marks", marks, 2)
	t.check(
		"the floor is as wide as the config says and its top is y 0",
		floor ~= nil and floor.size.Y == cfg.FloorDiameter and math.abs(floor.pos.Y + floor.size.X / 2) < 1e-6
	)
	for _, l in plan.lights do
		t.check("light " .. l.name .. " sits on a part of the plan and uses a palette token", names[l.on] == true and Palette.color(l.token) ~= nil)
	end
	for _, token in Plan.tokens(plan) do
		t.check("token " .. token .. " exists", Palette.color(token) ~= nil)
	end
	-- The big surfaces are base tokens (docs/venue-palette.md): floor, roof and walls are never neon or identity colours.
	for _, p in plan.parts do
		if p.name == "Floor" or p.name == "Roof" or string.sub(p.name, 1, 4) == "Wall" then
			t.check(p.name .. " is a base-role token", Palette.roleOf(p.token) == "base")
		end
	end
	t.check("the wall is too tall to jump (default jump 7.2) and the roof is well above it", cfg.WallHeight >= 8 and cfg.RoofHeight > cfg.WallHeight + 10)
	-- No sky between the wall and the roof (the Studio screenshot showed a pale stripe when the wall stopped at the rim).
	for _, p in plan.parts do
		if string.sub(p.name, 1, 4) == "Wall" then
			t.check(p.name .. " reaches the roof's underside", math.abs((p.pos.Y + p.size.Y / 2) - (cfg.RoofHeight - 0.5 + cfg.WallRoofOverlap)) < 0.01)
			break
		end
	end
	t.check("the plan is the same for every ring (positions are relative)", #Plan.build(cfg).parts == #plan.parts)
end
