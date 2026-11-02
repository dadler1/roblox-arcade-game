--!nonstrict
-- Scenario 6b: RegularService's aisle graph against a grid world. The service links aisle corners
-- only where a body-sized sweep along the leg is clear (legClear), then keeps the biggest
-- connected group and drops the rest with a warning. Here the workspace queries are answered by a
-- box world (tools/rbxtest/lune/gridworld.luau), so an aisle that is walled off, or a wall that
-- is taken away, can be tested without Studio.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("regulars", "venue")

	-- The active layout's aisle corners, as RegularService builds them.
	local function corners(w)
		local Config = Game.config(w)
		local VenueLayout = w:require("src/shared/VenueLayout.luau")
		return (VenueLayout.aisleNodes(VenueLayout.get(Config.Venue.Layout), Config.Regulars.LinkDistance)), Config
	end

	-- Four thin walls round a point, close enough to box it in.
	local function wallIn(world, x: number, z: number, reach: number?)
		local r = reach or 7
		local t0 = 0.5
		return {
			world:addBox(x - r - t0, z - r - t0, x + r + t0, z - r + t0, { name = "WallS" }),
			world:addBox(x - r - t0, z + r - t0, x + r + t0, z + r + t0, { name = "WallN" }),
			world:addBox(x - r - t0, z - r, x - r + t0, z + r, { name = "WallW" }),
			world:addBox(x + r - t0, z - r, x + r + t0, z + r, { name = "WallE" }),
		}
	end

	local function boot(w)
		Game.arena(w)
		return Game.start(w, { "Analytics", "DataService", "QuestService", "MogService", "RegularService" })
	end

	scenario(t, "with open floor every aisle corner is linked and six regulars are built", { isStudio = true }, function(w)
		w:gridWorld()
		local svc = boot(w)
		w:advance(1)
		w:expectEqual("six regulars", svc.RegularService.count(), 6)
		w:expectEqual("no corner was dropped", #w:warnings("cut off"), 0)
		local folder = w.workspace:FindFirstChild("Regulars")
		w:expect("they live in Workspace.Regulars", folder ~= nil and #folder:GetChildren() == 6)
		for _, rig in folder:GetChildren() do
			w:expect(rig.Name .. " is marked as a regular", rig:GetAttribute("Regular") == true and rig:GetAttribute("RegularId") < 0)
			w:expect(rig.Name .. " has a mog prompt", rig.HumanoidRootPart:FindFirstChild("MogPrompt") ~= nil)
		end
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "a corner boxed in by walls is dropped, and nobody is placed on it", { isStudio = true }, function(w)
		local nodes = corners(w)
		w:expect("the layout has aisle corners", #nodes > 6)
		local world = w:gridWorld()
		local pick = nodes[math.ceil(#nodes / 2)]
		wallIn(world, pick[1], pick[2])
		local svc = boot(w)
		w:advance(1)
		local warned = w:warnings("aisle corners are cut off")
		w:expectEqual("one warning names the dropped corners", #warned, 1)
		w:expect("it counts one corner of the whole", string.find(warned[1], ("1 of %d"):format(#nodes), 1, true) ~= nil)
		w:expectEqual("the regulars are still built", svc.RegularService.count(), 6)
		-- Nobody starts on the boxed-in corner.
		local near = 0
		for _, rig in w.workspace.Regulars:GetChildren() do
			local p = rig.HumanoidRootPart.Position
			if math.abs(p.X - pick[1]) < 3 and math.abs(p.Z - pick[2]) < 3 then
				near += 1
			end
		end
		w:expectEqual("no regular stands on it", near, 0)
	end)

	scenario(t, "taking the wall away restores the corner", { isStudio = true }, function(w)
		local nodes = corners(w)
		local world = w:gridWorld()
		local pick = nodes[2]
		local walls = wallIn(world, pick[1], pick[2])
		for _, wall in walls do
			world:remove(wall)
		end
		boot(w)
		w:advance(1)
		w:expectEqual("with the wall gone nothing is dropped", #w:warnings("cut off"), 0)
	end)

	scenario(t, "a wall that does not reach the sweep height does not block an aisle", { isStudio = true }, function(w)
		local nodes = corners(w)
		local world = w:gridWorld()
		local pick = nodes[2]
		-- Knee-high rails: the 4-stud body sweep at 3.5 studs passes over their top.
		for _, part in wallIn(world, pick[1], pick[2]) do
			part.CanCollide = true
		end
		for _, box in world.boxes do
			box.y1 = 1
		end
		boot(w)
		w:advance(1)
		w:expectEqual("low walls cut nothing off", #w:warnings("cut off"), 0)
	end)

	scenario(t, "a wall that does not collide is stepped through", { isStudio = true }, function(w)
		local nodes = corners(w)
		local world = w:gridWorld()
		local pick = nodes[2]
		-- legClear keeps casting past a hit with CanCollide off (a decal-like part).
		for _, part in wallIn(world, pick[1], pick[2]) do
			part.CanCollide = false
		end
		boot(w)
		w:advance(1)
		w:expectEqual("non-colliding parts cut nothing off", #w:warnings("cut off"), 0)
	end)
end
