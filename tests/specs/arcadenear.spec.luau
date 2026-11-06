-- The near-miss rules of the two 3D arcade games (card arcade-replay-3d, R-0033, R-0024): "ALMOST!" on Mountain Racers and "WHOOSH!" on
-- Snack Drop say a hair's breadth was left, never that something was hit; the functions are pure, so a near miss cannot reach a sim.

return function(t)
	local Near = t.load("src/shared/ArcadeNear.luau")
	local Config = t.load("src/shared/Config.luau")
	local C = Config.MountainRacers
	local S = Config.SnackDrop
	local RT = Config.ArcadeHud.Tuning.MountainRacers
	local ST = Config.ArcadeHud.Tuning.SnackDrop
	local hw = C.CarHalfWidth

	t.test("a rock passed by a hair is ALMOST", function()
		local rock = { "rock", 500, 0, 2 }
		-- the car's edge is 0.5 from the rock's edge
		t.check("0.5 clear is a near miss", Near.racerPass(rock, 2 + hw + 0.5, hw, RT.NearMargin))
		t.check("touching the rock's edge exactly is a near miss (0 clear)", Near.racerPass(rock, 2 + hw, hw, RT.NearMargin))
		t.check("a whole car's width clear is not", not Near.racerPass(rock, 2 + hw + 3, hw, RT.NearMargin))
		t.check("overlapping the rock is a hit, not a near miss", not Near.racerPass(rock, 0, hw, RT.NearMargin))
		t.check("the other side counts too", Near.racerPass(rock, -(2 + hw + 0.5), hw, RT.NearMargin))
	end)

	t.test("a log passed beside its end is ALMOST", function()
		local log = { "log", 700, -12, -4 }
		t.check("0.6 clear of the log's right end is a near miss", Near.racerPass(log, -4 + hw + 0.6, hw, RT.NearMargin))
		t.check("far past the end is not", not Near.racerPass(log, -4 + hw + 5, hw, RT.NearMargin))
		t.check("under the log's span is not a near miss", not Near.racerPass(log, -8, hw, RT.NearMargin))
		t.check("a car straddling the log's end is a hit, not a near miss", not Near.racerPass(log, -4, hw, RT.NearMargin))
	end)

	t.test("strips, bumps and ramps are not dangers", function()
		for _, kind in { "boost", "bump", "ramp" } do
			t.check(kind .. " says nothing", not Near.racerPass({ kind, 100, -3, 3, 20 }, 3 + hw + 0.2, hw, RT.NearMargin))
		end
	end)

	t.test("the margin is the line", function()
		local rock = { "rock", 500, 0, 2 }
		t.check("just inside the margin", Near.racerPass(rock, 2 + hw + RT.NearMargin - 0.01, hw, RT.NearMargin))
		t.check("just outside the margin", not Near.racerPass(rock, 2 + hw + RT.NearMargin + 0.01, hw, RT.NearMargin))
	end)

	t.test("a ball or a mower that just misses you says WHOOSH", function()
		t.check("a ball just outside the stun radius", Near.whoosh(S.HazardRadius + 0.4, S.HazardRadius, ST.WhooshMargin))
		t.check("a ball on the player stuns, so no word", not Near.whoosh(S.HazardRadius - 0.1, S.HazardRadius, ST.WhooshMargin))
		t.check("the stun radius itself stuns (the sim uses <=)", not Near.whoosh(S.HazardRadius, S.HazardRadius, ST.WhooshMargin))
		t.check("a ball far away says nothing", not Near.whoosh(S.HazardRadius + ST.WhooshMargin + 0.5, S.HazardRadius, ST.WhooshMargin))
		t.check("a mower just outside its radius", Near.whoosh(S.MowerRadius + 1, S.MowerRadius, ST.WhooshMargin))
		t.check("a mower inside its radius stuns", not Near.whoosh(S.MowerRadius - 0.5, S.MowerRadius, ST.WhooshMargin))
	end)

	t.test("the rules never mention the sims' own functions (a near miss cannot move a step)", function()
		local fs = require("@lune/fs")
		local source = fs.readFile("src/shared/ArcadeNear.luau")
		for _, banned in { "Sim.step", "Sim.new", "require(" } do
			t.check("ArcadeNear does not use " .. banned, not string.find(string.gsub(source, "%-%-[^\n]*", ""), banned, 1, true))
		end
	end)
end
