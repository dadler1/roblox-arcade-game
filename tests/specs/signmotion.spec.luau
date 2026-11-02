-- The Arcade signs' bulb chaser (Shared/SignMotion, run by client/ArcadeSigns): every third bulb is lit and the pattern
-- steps along 4 to 10 times a second, only near the camera and only at graphics quality 4 or above; the loop is one
-- shared loop at 10 Hz or less; a still sign writes nothing.

local roblox = require("@lune/roblox")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local Motion = t.load("src/shared/SignMotion.luau")
	local cfg = Config.ArcadeSigns

	t.equal("the tag is ArcadeSign", cfg.Tag, "ArcadeSign")
	t.check("the update loop is 10 Hz or less", cfg.UpdateHz <= 10 and Motion.interval(cfg) >= 0.1)
	t.check("the chase is 4 to 10 steps a second", cfg.ChaseHz >= 4 and cfg.ChaseHz <= 10)
	t.check("the range is 80 studs", cfg.Range == 80)
	t.equal("a faster setting is held to 10 updates a second", Motion.interval({ UpdateHz = 60 }), 0.1)
	t.equal("a chase setting is held between 4 and 10", Motion.step(1, { ChaseHz = 1 }), 4)
	t.equal("and 10", Motion.step(1, { ChaseHz = 99 }), 10)
	t.equal("the chaser steps ChaseHz times a second", Motion.step(2, cfg), 2 * cfg.ChaseHz)

	-- every third bulb, moving by one each step
	for step = 0, 5 do
		local lit = 0
		for index = 1, 30 do
			if Motion.lit(index, step, cfg.Period) then
				lit += 1
			end
		end
		t.equal("a third of 30 bulbs are lit at step " .. step, lit, 10)
	end
	t.check("the lit bulb moves one place a step", Motion.lit(3, 0, 3) and Motion.lit(2, 1, 3) and Motion.lit(1, 2, 3))

	-- quality
	t.check("automatic quality animates", Motion.animates(0, cfg))
	t.check("level 4 and above animate", Motion.animates(4, cfg) and Motion.animates(10, cfg))
	t.check("level 3 and below do not", not Motion.animates(3, cfg) and not Motion.animates(1, cfg))

	-- the dim colour
	local on = roblox.Color3.new(1, 0.5, 0.2)
	local off = Motion.dimmed(on, cfg)
	t.check("a dim bulb is a quarter of a lit one", math.abs(off.R - cfg.Dim) < 1e-6 and math.abs(off.G - 0.5 * cfg.Dim) < 1e-6)

	-- the loop body
	local function sign(at: number, count: number): any
		local bulbs = {}
		for i = 1, count do
			bulbs[i] = { part = { Color = on }, index = i, on = on, off = off }
		end
		return { center = roblox.Vector3.new(at, 0, 0), bulbs = bulbs }
	end
	local near, far = sign(10, 9), sign(200, 9)
	local camera = roblox.Vector3.new(0, 5, 0)
	local function litCount(s: any): number
		local n = 0
		for _, b in s.bulbs do
			if b.part.Color == b.on then
				n += 1
			end
		end
		return n
	end
	t.equal("a first update writes the sign in range only", Motion.stepSigns({ near, far }, 1.0, camera, cfg, true), 2) -- the far one goes to rest
	t.equal("the near sign shows a third lit", litCount(near), 3)
	t.equal("the far sign rests with every bulb on", litCount(far), 9)
	t.equal("the same step writes nothing", Motion.stepSigns({ near, far }, 1.0, camera, cfg, true), 0)
	local before = {}
	for i, b in near.bulbs do
		before[i] = b.part.Color == b.on
	end
	t.equal("the next step rewrites the near sign only", Motion.stepSigns({ near, far }, 1.0 + 1 / cfg.ChaseHz, camera, cfg, true), 1)
	local moved = false
	for i, b in near.bulbs do
		moved = moved or (b.part.Color == b.on) ~= before[i]
	end
	t.check("and the lit bulbs moved", moved)
	t.equal("a sign out of quality goes to rest", Motion.stepSigns({ near }, 5, camera, cfg, false), 1)
	t.equal("and is steady", litCount(near), 9)
	t.equal("a camera that comes close wakes the far sign", Motion.stepSigns({ far }, 6, roblox.Vector3.new(190, 5, 0), cfg, true), 1)
	t.equal("with a third lit", litCount(far), 3)
	t.check("a sign exactly 80 studs away still chases", Motion.stepSigns({ sign(80, 3) }, 7, roblox.Vector3.new(0, 0, 0), cfg, true) == 1)
end
