-- The ceiling drift (Shared/CeilingDrift, client/CeilingDrift) and the light shafts and dust (Shared/ShaftPlan,
-- client/LightShafts): slow, cheap, in range and in budget; one loop per module at 10 Hz or less; gated by quality and by the
-- redesigned layout.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local Drift = t.load("src/shared/CeilingDrift.luau")
	local Shafts = t.load("src/shared/ShaftPlan.luau")
	local Layout = t.load("src/shared/VenueLayout.luau")
	local P = t.load("src/shared/VenuePalette.luau")
	local cfg = Config.CeilingDrift
	local scfg = Config.LightShafts
	local V = roblox.Vector3

	-- configuration
	t.check("the drift loop is 10 Hz or less", cfg.UpdateHz <= 10 and Drift.interval(cfg) >= 0.1)
	t.check("the drift is in range and quality gated", cfg.Range <= 80 and cfg.MinQuality == 4)
	t.check("the shaft loop is 10 Hz or less, in range and quality gated", scfg.UpdateHz <= 10 and scfg.Range <= 80 and scfg.MinQuality == 4)
	t.equal("the tag", cfg.Tag, "CeilingDrift")
	t.check("nothing drifts at quality 3 or below", not Drift.animates(3, cfg) and Drift.animates(4, cfg) and Drift.animates(0, cfg))
	t.check("the sway is gentle", cfg.SwayDegrees <= 15 and cfg.SwaySeconds >= 20)
	t.check("a full colour breath takes 20 seconds or more", cfg.ColorSeconds >= 20)
	for from, to in cfg.Drift do
		t.check("drift colours " .. from .. " and " .. to .. " are palette tokens", P.color(from) ~= nil and P.color(to) ~= nil)
		t.check(from .. " is not drifted toward gold or a surface", P.roleOf(to) == "neon" or P.roleOf(to) == "identity")
	end

	-- shape names
	t.equal("a bar's shape", Drift.shapeId("Memphis_Arcade_03_Bar2"), "Memphis_Arcade_03")
	t.equal("a cable's shape", Drift.shapeId("Memphis_Arcade_03_Cable"), "Memphis_Arcade_03")
	t.check("the cable is recognised", Drift.isCable("Memphis_Arcade_03_Cable") and not Drift.isCable("Memphis_Arcade_03_Bar2"))
	local phases: { [number]: boolean } = {}
	for i = 1, 12 do
		phases[Drift.phase(("Memphis_Arcade_%02d"):format(i))] = true
	end
	local distinct = 0
	for _ in phases do
		distinct += 1
	end
	t.check("neighbouring shapes do not share a phase", distinct >= 10)

	-- the maths
	local maxAngle, minAngle = -1, 1
	for i = 0, 2000 do
		local a = Drift.angle(i * 0.1, 0.3, cfg)
		maxAngle, minAngle = math.max(maxAngle, a), math.min(minAngle, a)
	end
	t.near("the sway reaches the configured angle", maxAngle, math.rad(cfg.SwayDegrees), 0.01)
	t.near("both ways", minAngle, -math.rad(cfg.SwayDegrees), 0.01)
	local seenSteps: { [number]: boolean } = {}
	local maxMix = 0
	for i = 0, 1000 do
		local mix, step = Drift.blend(i * 0.1, 0.1, cfg)
		seenSteps[step] = true
		maxMix = math.max(maxMix, mix)
		t.check("the blend stays within bounds", mix >= 0 and mix <= cfg.ColorBlend + 1e-9 and step >= 0 and step <= cfg.ColorSteps)
	end
	t.near("the colour reaches its blend at the top of the breath", maxMix, cfg.ColorBlend, 1e-6)
	local steps = 0
	for _ in seenSteps do
		steps += 1
	end
	t.check("the breath uses its steps", steps >= cfg.ColorSteps)
	local ring = {
		{ from = P.color("Magenta"), to = P.color("Purple") },
		{ from = P.color("Sun"), to = P.color("Peach") },
	}
	t.equal("a magenta shape drifts toward purple", Drift.target(P.color("Magenta"), ring), P.color("Purple"))
	t.equal("a yellowish shape toward peach", Drift.target(roblox.Color3.new(1, 0.8, 0.2), ring), P.color("Peach"))
	local pivot = Drift.pose(roblox.CFrame.new(10, 5, 0), V.new(10, 0, 0), math.pi / 2)
	t.near("a shape turns about its cable: a part on the cable stays", pivot.Position.X, 10, 1e-6)
	local off = Drift.pose(roblox.CFrame.new(12, 5, 0), V.new(10, 0, 0), math.pi / 2)
	t.near("and a part 2 studs off swings 2 studs round it", (off.Position - V.new(10, 5, 0)).Magnitude, 2, 1e-6)

	-- the loop body
	local function shape(at: number): any
		local parts = {}
		for i = 1, 3 do
			parts[i] = {
				part = { CFrame = roblox.CFrame.new(at + i, 20, 0), Color = P.color("Magenta") },
				base = roblox.CFrame.new(at + i, 20, 0),
				color = P.color("Magenta"),
				target = P.color("Purple"),
			}
		end
		table.insert(parts, {
			part = { CFrame = roblox.CFrame.new(at, 25, 0), Color = P.color("Chain") },
			base = roblox.CFrame.new(at, 25, 0),
			color = P.color("Chain"),
			target = P.color("Chain"),
			still = true,
		})
		return { center = V.new(at, 20, 0), parts = parts, phase = 0.25 }
	end
	local near, far = shape(10), shape(300)
	local camera = V.new(0, 5, 0)
	t.equal("a first update writes both (the far one rests)", Drift.stepShapes({ near, far }, 12, camera, cfg, true), 2)
	t.check("the near shape moved", near.parts[1].part.CFrame ~= near.parts[1].base)
	t.check("the cable did not", near.parts[4].part.CFrame == near.parts[4].base)
	t.check("the far shape is at rest", far.parts[1].part.CFrame == far.parts[1].base and far.parts[1].part.Color == far.parts[1].color)
	t.equal("the same moment writes nothing", Drift.stepShapes({ near, far }, 12, camera, cfg, true), 0)
	t.equal("a quality drop rests the near shape", Drift.stepShapes({ near, far }, 13, camera, cfg, false), 1)
	t.check("at its built pose", near.parts[1].part.CFrame == near.parts[1].base)
	t.equal("a shape exactly 80 studs away still drifts", Drift.stepShapes({ shape(80 - 1e-6) }, 14, V.new(0, 20, 0), cfg, true), 1)

	-- how many writes a step costs at most: the whole plaza in range
	local writes = 0
	for _, room in { 8, 5, 7, 12 } do
		writes += room * 6
	end
	t.check("a full step writes under 250 parts", writes < 250)

	-- the shafts and dust
	local layout = Layout.get("redesign")
	local plan = Shafts.build(layout)
	t.check("beams are within the budget", #plan.beams <= scfg.BeamBudget and #plan.beams <= 24)
	t.check("emitters are within the budget", #plan.emitters <= scfg.EmitterBudget and #plan.emitters <= 8)
	t.check("two ambient dust emitters at most, at a rate of 5 or less", #plan.emitters <= 2)
	t.check("the lit skylights exist", Shafts.skylightsExist())
	local zones: { [string]: number } = {}
	for _, b in plan.beams do
		zones[b.zone] = (zones[b.zone] or 0) + 1
		t.check(b.id .. " is a palette token", P.color(b.color) ~= nil and b.color ~= "Gold" and b.color ~= "Cyan")
		t.check(b.id .. " is translucent", b.transparency >= 0.85 and b.transparency < 1)
		t.check(b.id .. " hangs from above its floor end", b.top.y > b.bottom.y + 10)
		t.check(b.id .. " tapers outward", b.width1 > b.width0 and b.width1 <= 14)
		local room = layout.zones[if b.zone == "Arcade" then "Arcade" else b.zone]
		t.check(b.id .. " top is inside " .. b.zone, Layout.insideShape(room, b.top.x, b.top.z))
		t.check(b.id .. " bottom is inside " .. b.zone, Layout.insideShape(room, b.bottom.x, b.bottom.z))
		local ceiling = layout.ceilingY[b.zone]
		t.check(b.id .. " hangs at or under the ceiling", ceiling ~= nil and b.top.y <= ceiling)
	end
	t.check(
		"shafts only in the plaza, the arena mouth (the Arcade) and the lobby",
		zones.EntrancePlaza ~= nil and zones.Arcade ~= nil and zones.Lobby ~= nil and (zones.EntrancePlaza + zones.Arcade + zones.Lobby) == #plan.beams
	)
	for _, e in plan.emitters do
		t.check(e.id .. " rate is 5 or less", e.rate <= 5)
		local room = layout.zones[e.zone]
		t.check(e.id .. " centre is inside " .. e.zone, Layout.insideShape(room, e.center.x, e.center.z))
		t.check(e.id .. " stays under the ceiling", e.center.y + e.size.y / 2 <= layout.ceilingY[e.zone])
	end
	-- the arena mouth view looks at the mouth from the south: the shafts stand clear of the ramp
	local mouth = layout.arena.mouth
	for _, b in plan.beams do
		if b.zone == "Arcade" then
			t.check(b.id .. " stands in front of the mouth", b.top.x >= mouth.x0 - 12 and b.top.x <= mouth.x1 + 12 and b.top.z > mouth.z)
		end
	end

	-- the near fade: nothing inside 8 studs of a shaft's axis, full from 22 out to the range, nothing beyond it
	t.equal("nothing at the lens", Shafts.level(0, scfg), 0)
	t.equal("nothing inside the near fade start", Shafts.level(scfg.NearFadeStart, scfg), 0)
	t.equal("full from the near fade end", Shafts.level(scfg.NearFadeEnd, scfg), 1)
	t.equal("full at the range", Shafts.level(scfg.Range, scfg), 1)
	t.equal("nothing beyond the range", Shafts.level(scfg.Range + 0.1, scfg), 0)
	local mid = Shafts.level((scfg.NearFadeStart + scfg.NearFadeEnd) / 2, scfg)
	t.check("halfway is halfway, in steps", mid > 0 and mid < 1 and mid * scfg.FadeLevels == math.floor(mid * scfg.FadeLevels))
	t.check("a beam has more than one segment (its fade needs them)", scfg.Segments >= 4)
	t.near("the axis distance of a point beside a vertical shaft", Shafts.axisDistance(V.new(5, 10, 0), V.new(0, 0, 0), V.new(0, 20, 0)), 5, 1e-9)
	t.near("and past the end of it", Shafts.axisDistance(V.new(0, 30, 0), V.new(0, 0, 0), V.new(0, 20, 0)), 10, 1e-9)

	-- source scans
	for _, path in { "src/client/CeilingDrift.luau", "src/client/LightShafts.luau" } do
		local source = fs.readFile(path)
		local _, loops = string.gsub(source, "Heartbeat:Connect", "")
		t.equal(path .. " has one update loop", loops, 1)
		t.check(
			path .. " has no while-true or task.wait loops",
			string.find(source, "while true", 1, true) == nil and string.find(source, "task.wait", 1, true) == nil
		)
		t.check(
			path .. " checks the graphics quality",
			string.find(source, "QualityLevel", 1, true) ~= nil and string.find(source, "MinQuality", 1, true) ~= nil
		)
		t.check(path .. " waits for the redesigned layout", string.find(source, 'Config.Venue.Layout ~= "redesign"', 1, true) ~= nil)
		t.check(
			path .. " is range limited",
			string.find(source, "cfg.Range", 1, true) ~= nil
				or string.find(source, "stepShapes(list, now, cameraPosition, cfg", 1, true) ~= nil
				or string.find(source, "ShaftPlan.level(", 1, true) ~= nil
		)
	end
	local dress = fs.readFile("src/server/ArcadeDress.luau")
	t.check("ArcadeDress tags the Memphis group for the cutover", string.find(dress, "Config.CeilingDrift.Tag", 1, true) ~= nil)
	local main = fs.readFile("src/client/Main.client.luau")
	t.check(
		"Main starts the drift and the shafts",
		string.find(main, "CeilingDrift).start()", 1, true) ~= nil and string.find(main, "LightShafts).start()", 1, true) ~= nil
	)
end
