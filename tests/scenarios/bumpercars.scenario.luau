--!nonstrict
-- Scenario: the bumper cars on the server (card bumper-cars R-0044, phase P2), with the real BumperCarService on the virtual clock and
-- the rink made of fake instances at the plan's places. Covers the Drive prompt and what it refuses (AC1), getting out onto the deck
-- (AC3), the car coming home however the drive ended and a destroyed car being rebuilt (AC7), the 5 Hz checks and the three strikes
-- (AC6), the idle release (AC8), cars that never touch avatars and avatars put off the floor (AC5), and that twenty rides change
-- nothing a player owns (AC12). Physics is not simulated: a test puts the collider where the owning client's physics would have it.

local roblox = require("@lune/roblox")
local realScenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

-- The ride is off for launch (Config.BumperCars.Enabled); these scenarios test the ride, so each world switches it on first.
local function scenario(t, name: string, options: any, run: (any) -> ())
	realScenario(t, name, options, function(w)
		Game.config(w).BumperCars.Enabled = true
		run(w)
	end)
end

return function(t)
	t.layer("L2")
	t.tag("bumper", "economy")

	-- What the no-reward scenario runs next to the rides: the services that hold tickets, aura, quests and the daily gift.
	local SERVICES = {
		"Analytics",
		"DataService",
		"QuestService",
		"StationService",
		"BoardService",
		"AuraService",
		"MogService",
		"RegularService",
		"GiftService",
		"BumperCarService",
	}

	local function options()
		return { isStudio = true, services = { PhysicsService = Game.physics() } }
	end

	-- Builds the rink, starts the service and returns the handle, the service module, the plan, the rules and the config block.
	local function boot(w, rinkOptions)
		local rink = Game.bumperRink(w, rinkOptions)
		local svc = Game.start(w, { "BumperCarService" })
		w:advance(0.1)
		return rink, svc.BumperCarService, rink.Plan, w:require("src/shared/BumperRules.luau"), Game.config(w).BumperCars
	end

	local function join(w, name: string)
		local player = w:join(name)
		w:advance(0)
		return player
	end

	local function row(service, i: number)
		return service.audit().bays[i]
	end

	-- Seats ------------------------------------------------------------------------------------------------------------------------

	scenario(t, "every bay's Drive prompt seats its player in its own car, and is off while the car is taken", options(), function(w)
		local rink, service, _, _, cfg = boot(w)
		local players = {}
		for i = 1, cfg.Cars do
			players[i] = join(w, "Driver" .. i)
			w:expect(("bay %d's prompt starts on"):format(i), rink:prompt(i).Enabled == true)
			w:expectEqual(("bay %d's prompt says Drive"):format(i), rink:prompt(i).ActionText, "Drive")
			w:expectEqual(("bay %d's prompt reaches PromptDistance"):format(i), rink:prompt(i).MaxActivationDistance, cfg.PromptDistance)
			w:expect(("bay %d's parked car is anchored"):format(i), rink:puck(i).Anchored == true)
			w:expect(("bay %d's seat is not a touch seat"):format(i), rink:seat(i).CanTouch == false)
		end
		for i = 1, cfg.Cars do
			w:expect(("firing bay %d's prompt works"):format(i), Game.drive(w, rink, players[i], i))
			w:expectEqual(("bay %d seats its player in its own car"):format(i), rink:seat(i).Occupant, Game.humanoid(w, players[i]))
			w:expectEqual(("bay %d is taken"):format(i), row(service, i).state, "taken")
			w:expect(("bay %d's prompt is off while taken"):format(i), rink:prompt(i).Enabled == false)
			w:expect(("car %d is unanchored for its driver"):format(i), rink:puck(i).Anchored == false)
			w:expectEqual(("car %d's physics belong to its driver"):format(i), rink:puck(i).NetworkOwner, players[i])
			w:expectEqual(("car %d carries its driver's id for the client"):format(i), rink:car(i):GetAttribute(cfg.DriverAttribute), players[i].UserId)
		end
		w:advance(1)
		local audit = service.audit()
		w:expect("the audit finds nothing wrong with six taken cars", audit.ok and audit.cars == cfg.Cars)
		w:expectEqual("one ride each", row(service, 6).rides, 1)

		-- A second player cannot take a taken car: the prompt is off, and even a stale trigger is refused by the server.
		local late = join(w, "Late")
		Game.standAt(w, late, rink.Plan.Bays[2].exit.x, rink.Plan.Bays[2].exit.y, rink.Plan.Bays[2].exit.z)
		w:expect("a taken bay's prompt cannot be used", rink:prompt(2):_trigger(late) == false)
		rink:prompt(2).Enabled = true
		rink:prompt(2):_trigger(late)
		w:advance(0)
		w:expectEqual("a stale trigger on a taken car seats nobody", rink:seat(2).Occupant, Game.humanoid(w, players[2]))
		w:expectEqual("...and the bay is still taken by its own driver", row(service, 2).state .. "/" .. tostring(row(service, 2).driver), "taken/Driver2")
		w:expectEqual("...and the car is still the driver's", rink:puck(2).NetworkOwner, players[2])
		w:expect("...and the late player is not seated anywhere", Game.humanoid(w, late).SeatPart == nil)
	end)

	scenario(t, "the prompt seats nobody who is far away, dead, already seated, in another car, or when the ride is switched off", options(), function(w)
		local rink, service, plan, _, cfg = boot(w)
		local ann, bea, cy, dee = join(w, "Ann"), join(w, "Bea"), join(w, "Cy"), join(w, "Dee")
		local spot = plan.Bays[1].exit

		-- Far away (the spawn is nowhere near the Sky Climb): the engine would not fire the prompt, and a late event is refused.
		w:expect("the prompt fires for a far-away player's late event", rink:prompt(1):_trigger(ann))
		w:advance(0)
		w:expectEqual("a player far from the post is not seated", rink:seat(1).Occupant, nil)
		w:expectEqual("...and the bay stays free", row(service, 1).state, "free")

		-- Dead.
		Game.standAt(w, bea, spot.x, spot.y, spot.z)
		Game.humanoid(w, bea).Health = 0
		rink:prompt(1):_trigger(bea)
		w:advance(0)
		w:expectEqual("a dead player is not seated", rink:seat(1).Occupant, nil)

		-- Already seated somewhere else (a game's seat, a couch): the ride never moves a sitter out of a match.
		w:advance(cfg.ReturnSeconds + 6) -- the dead player respawns
		local other = w.instances.new("Seat")
		other.Parent = w.workspace
		Game.standAt(w, cy, spot.x, spot.y, spot.z)
		other:Sit(Game.humanoid(w, cy))
		rink:prompt(1):_trigger(cy)
		w:advance(0)
		w:expectEqual("a player already seated is left where they are", Game.humanoid(w, cy).SeatPart, other)
		w:expectEqual("...and the car stays free", rink:seat(1).Occupant, nil)

		-- One car at a time.
		w:expect("Dee takes car 1", Game.drive(w, rink, dee, 1))
		Game.standAt(w, dee, plan.Bays[2].exit.x, plan.Bays[2].exit.y, plan.Bays[2].exit.z)
		rink:prompt(2):_trigger(dee)
		w:advance(0)
		w:expectEqual("a driver cannot take a second car", rink:seat(2).Occupant, nil)

		-- The switch: with the ride off nobody sits, even through a prompt that was still on.
		cfg.Enabled = false
		Game.standAt(w, bea, plan.Bays[3].exit.x, plan.Bays[3].exit.y, plan.Bays[3].exit.z)
		rink:prompt(3):_trigger(bea)
		w:advance(0)
		w:expectEqual("with Enabled off a prompt seats nobody", rink:seat(3).Occupant, nil)
		cfg.Enabled = true
	end)

	scenario(t, "a venue built after the service started is wired through the tags", options(), function(w)
		local cfg = Game.config(w).BumperCars
		Game.start(w, { "BumperCarService" })
		local rink = Game.bumperRink(w)
		w:advance(0.1)
		for i = 1, cfg.Cars do
			w:expect(("late-built bay %d has a Drive prompt"):format(i), rink:prompt(i) ~= nil and rink:prompt(i).Enabled == true)
		end
		local ann = join(w, "Ann")
		w:expect("a late-built bay works", Game.drive(w, rink, ann, 4) and rink:seat(4).Occupant == Game.humanoid(w, ann))
	end)

	scenario(t, "a seat that takes the player on the engine's next step still works, and one that never takes them frees the bay", options(), function(w)
		local rink, service, _, _, cfg = boot(w)
		local ann, bea = join(w, "Ann"), join(w, "Bea")
		rink:seat(1):SetAttribute("FakeSitDelay", 0.3)
		rink:seat(2):SetAttribute("FakeSitDelay", cfg.SitCheckSeconds + 5) -- the seat does not take Bea in time
		w:expect("Ann's prompt fires", Game.drive(w, rink, ann, 1))
		w:expectEqual("the bay is taken at once (the seat is not read this instant)", row(service, 1).state, "taken")
		w:advance(0.4)
		w:expectEqual("the seat took Ann on its next step", rink:seat(1).Occupant, Game.humanoid(w, ann))
		w:advance(cfg.SitCheckSeconds + 1)
		w:expectEqual("Ann is still driving after the check", row(service, 1).state, "taken")
		w:expect("Bea's prompt fires", Game.drive(w, rink, bea, 2))
		w:advance(cfg.SitCheckSeconds + 0.1)
		w:expectEqual("a seat that never took Bea frees the bay", row(service, 2).lastExit, "noseat")
		w:advance(cfg.ParkDelay + cfg.ReturnSeconds)
		w:expectEqual("...and the car comes home", row(service, 2).state, "free")
		w:expect("...with its prompt on and Bea out of the books", rink:prompt(2).Enabled == true and row(service, 2).driver == nil)
	end)

	scenario(t, "a tagged template in storage is never wired as a bay's car", options(), function(w)
		local rink = Game.bumperRink(w)
		w.collection:AddTag(rink.template, "BumperCar") -- tagged before the real cars are seen
		local svc = Game.start(w, { "BumperCarService" })
		w:advance(0.1)
		w:expectEqual("nothing was warned about a second car", #w:warnings("already has a car"), 0)
		local audit = svc.BumperCarService.audit()
		w:expect("the rink audits clean with the real cars", audit.ok and audit.cars == 6)
		local ann = join(w, "Ann")
		w:expect("bay 1 seats its real car", Game.drive(w, rink, ann, 1) and rink:seat(1).Occupant == Game.humanoid(w, ann))
	end)

	scenario(t, "with Enabled off at start every prompt stays off", options(), function(w)
		Game.config(w).BumperCars.Enabled = false
		local rink = boot(w)
		for i = 1, 6 do
			w:expect(("bay %d's prompt is off"):format(i), rink:prompt(i).Enabled == false)
		end
	end)

	-- Getting out ------------------------------------------------------------------------------------------------------------------

	scenario(t, "getting out puts the player on the deck within half a second, never on the rink floor", options(), function(w)
		local rink, service, plan, rules = boot(w)
		local ann = join(w, "Ann")
		Game.drive(w, rink, ann, 3)
		-- The avatar rides the car out over the floor, far from bay 3 (nearest to bay 6): only the exit itself can put it on bay 3's spot.
		Game.standAt(w, ann, -52, 3, -150)
		Game.moveCar(rink, 3, -52, 0.8, -150, 8, 0)
		Game.humanoid(w, ann).Sit = false -- Jump, the HUD Exit, X and gamepad B all end as this on the client
		w:advance(0.5)
		local pos = Game.position(w, ann)
		w:expectEqual("the exit lands on bay 3's deck spot (x)", pos.X, plan.Bays[3].exit.x)
		w:expectEqual("the exit lands on bay 3's deck spot (z)", pos.Z, plan.Bays[3].exit.z)
		w:expect("the exit is never over the rink", not rules.avatarOnRink(pos.X, pos.Y, pos.Z, plan))
		w:expectEqual("the seat is free", rink:seat(3).Occupant, nil)
		w:expectEqual("the bay is returning, not free", row(service, 3).state, "returning")
		w:expect("the prompt is still off while the car goes home", rink:prompt(3).Enabled == false)
		w:expectEqual("the exit is recorded", row(service, 3).lastExit, "exit")
		-- A car on its way home is not free even though its seat is empty: a stale trigger cannot sit anyone in it.
		local bea = join(w, "Bea")
		rink:prompt(3).Enabled = true
		Game.standAt(w, bea, plan.Bays[3].exit.x, plan.Bays[3].exit.y, plan.Bays[3].exit.z)
		rink:prompt(3):_trigger(bea)
		w:advance(0)
		w:expectEqual("a stale trigger on a returning car seats nobody", rink:seat(3).Occupant, nil)
		w:expectEqual("...and the bay is still returning", row(service, 3).state, "returning")
		w:expect("the car no longer lists a driver", rink:car(3):GetAttribute("BumperDriver") == nil)
	end)

	scenario(t, "however the drive ends, the car is home and the prompt is on within ParkDelay + ReturnSeconds", options(), function(w)
		local rink, service, plan, _, cfg = boot(w)
		local total = cfg.ParkDelay + cfg.ReturnSeconds
		w:expect("the parking time is 3.5 s or less", total <= 3.5)

		local function checkHome(label: string, i: number)
			local puck = rink:puck(i)
			local home = plan.Bays[i].car
			w:expectEqual(label .. ": the bay is free", row(service, i).state, "free")
			w:expect(label .. ": the prompt is on", rink:prompt(i).Enabled == true)
			w:expect(label .. ": the car is anchored again", puck.Anchored == true)
			w:expectEqual(label .. ": the physics are the server's", row(service, i).owner, "server")
			w:expect(label .. ": the car is at its bay", (puck.Position - roblox.Vector3.new(home.x, home.y, home.z)).Magnitude < 0.01)
			w:expect(label .. ": the car is solid and opaque again", puck.CanCollide == true and rink:car(i):FindFirstChild("Body").Transparency == 0)
			w:expect(label .. ": nobody is credited as driver", row(service, i).driver == nil)
		end

		-- { label, what ends the drive, whether the player is gone from the server afterwards }
		local causes = {
			{
				"a plain exit",
				function(ann)
					Game.humanoid(w, ann).Sit = false
				end,
			},
			{
				"another service unseating the player",
				function(ann)
					Game.humanoid(w, ann).Sit = false
				end,
			},
			{
				"death",
				function(ann)
					Game.humanoid(w, ann).Health = 0
				end,
			},
			{
				"a reset",
				function(ann)
					ann:LoadCharacter()
				end,
			},
			{
				"leaving the server",
				function()
					w:leave("Ann")
				end,
				true,
			},
		}
		for n, cause in causes do
			local i = (n % cfg.Cars) + 1
			local ann = join(w, "Ann")
			w:expect(cause[1] .. ": the player takes car " .. i, Game.drive(w, rink, ann, i))
			Game.moveCar(rink, i, -70, 0.8, -150, 6, 3)
			cause[2](ann)
			w:advance(cfg.ParkDelay + 0.2)
			if cause[1] == "a plain exit" or cause[1] == "another service unseating the player" then
				local pos = Game.position(w, ann)
				w:expectEqual(cause[1] .. ": the player is on the deck", pos.Z, plan.Bays[i].exit.z)
			end
			w:expectEqual(cause[1] .. ": halfway home the bay is still returning", row(service, i).state, "returning")
			w:expect(cause[1] .. ": halfway home the car is ghosted (not solid)", rink:puck(i).CanCollide == false)
			w:expect(cause[1] .. ": halfway home the body is 40% transparent", rink:car(i):FindFirstChild("Body").Transparency == cfg.GhostTransparency)
			w:advance(total - cfg.ParkDelay - 0.2 - 0.05)
			w:expectEqual(cause[1] .. ": just before the deadline the car is still on its way", row(service, i).state, "returning")
			w:advance(0.05)
			checkHome(cause[1], i)
			if not cause[3] then
				w:leave("Ann")
			end
			w:advance(1)
		end

		-- A destroyed car frees its driver and is rebuilt at its bay from the template.
		local bea = join(w, "Bea")
		local tint = roblox.Color3.new(0.6, 0.4, 1) -- car 5's own colour; the template is car 1's
		rink:car(5).Body.Color = tint
		Game.drive(w, rink, bea, 5)
		local old = rink:car(5)
		old:Destroy()
		w:advance(0.1)
		local fresh = rink:car(5)
		w:expect("a destroyed car is rebuilt", fresh ~= nil and fresh ~= old)
		w:expectEqual("the driver of a destroyed car is on the deck", Game.position(w, bea).Z, plan.Bays[5].exit.z)
		w:expect("the rebuilt car keeps the destroyed one's colour, not the template's", fresh.Body.Color == tint)
		w:expectEqual("the rebuilt car is free", row(service, 5).state, "free")
		w:expect("the rebuilt car's prompt is on", rink:prompt(5).Enabled == true)
		w:expect(
			"the rebuilt car stands at its bay",
			(rink:puck(5).Position - roblox.Vector3.new(plan.Bays[5].car.x, plan.Bays[5].car.y, plan.Bays[5].car.z)).Magnitude < 0.01
		)
		w:expect("the rebuilt car is anchored", rink:puck(5).Anchored == true)
		w:expect("the rebuilt car works", Game.drive(w, rink, bea, 5) and rink:seat(5).Occupant == Game.humanoid(w, bea))
	end)

	scenario(t, "a destroyed car with no template leaves the bay out of service and says so", options(), function(w)
		local rink, service = boot(w, { template = false })
		rink:car(2):Destroy()
		w:advance(0.1)
		w:expect("the missing car is named in the warnings", #w:warnings("bay 2 lost its car") == 1)
		w:expect("the bay's prompt is off", rink:prompt(2).Enabled == false)
		local audit = service.audit()
		w:expect("the audit reports the missing car", not audit.ok and audit.problems[1] == "bay 2 has no car")
		w:expectEqual("the other five cars are fine", audit.cars, 5)
	end)

	-- Bounds and strikes -------------------------------------------------------------------------------------------------------------

	scenario(t, "a car outside the bounds, too high, too fast or tipped is put back, and three strikes in 20 s set the driver down", options(), function(w)
		local rink, service, plan, rules, cfg = boot(w)
		local ann = join(w, "Ann")
		Game.drive(w, rink, ann, 2)
		local function drive(x, y, z, vx, vz, tilt)
			Game.moveCar(rink, 2, x, y, z, vx, vz, tilt)
		end

		-- Each kind of violation is a strike and the car is put back inside, upright and still.
		local kinds = {
			{
				"outside the rail",
				function()
					drive(-130, 0.8, -152, 5, 0)
				end,
			},
			{
				"above floor + 3",
				function()
					drive(-70, plan.FloorY + 4, -152, 5, 0)
				end,
			},
			{
				"faster than MaxSpeed x SpeedSlack",
				function()
					drive(-70, 0.8, -152, cfg.MaxSpeed * cfg.SpeedSlack + 5, 0)
				end,
			},
			{
				"tipped over",
				function()
					drive(-70, 0.8, -152, 3, 0, math.rad(80))
				end,
			},
		}
		for n, kind in kinds do
			if n > 1 then
				w:advance(11) -- a strike a long while apart never adds up
			end
			kind[2]()
			w:advance(1 / cfg.TickHz + 0.05)
			local puck = rink:puck(2)
			w:expect(kind[1] .. ": the car is put back inside the bounds", rules.inRink(puck.Position.X, puck.Position.Z, plan.Inner, 0))
			w:expect(kind[1] .. ": ...upright", rink:seat(2).CFrame.UpVector.Y > 0.99)
			w:expect(kind[1] .. ": ...the puck keeps its quarter turn (it still stands on its end)", math.abs(puck.CFrame.RightVector.Y) > 0.99)
			w:expect(kind[1] .. ": ...and still", puck.AssemblyLinearVelocity.Magnitude == 0)
			w:expect(kind[1] .. ": the server holds the car for a moment", puck.NetworkOwner == nil)
			w:expectEqual(kind[1] .. ": the driver is still in", rink:seat(2).Occupant, Game.humanoid(w, ann))
			w:advance(cfg.StrikeHoldSeconds + 0.1)
			w:expectEqual(kind[1] .. ": the driver gets the car back", rink:puck(2).NetworkOwner, ann)
			drive(-70, 0.8, -152, 4, 0) -- keep moving so the idle clock stays out of this
		end
		-- Four strikes, but 11 s apart: never three inside 20 s, so the driver is still in.
		w:expectEqual("four strikes 11 s apart do not set the driver down", rink:seat(2).Occupant, Game.humanoid(w, ann))
		w:expectEqual("no notice yet", ann:GetAttribute(cfg.NoticeAttribute), nil)

		-- Three in a row do.
		w:advance(20)
		for _ = 1, 3 do
			drive(-130, 0.8, -152, 5, 0)
			w:advance(1 / cfg.TickHz + 0.01)
		end
		w:advance(0.1)
		w:expectEqual("three strikes in 20 s set the driver down", rink:seat(2).Occupant, nil)
		w:expectEqual("the notice says strikes", ann:GetAttribute(cfg.NoticeAttribute), "strikes")
		w:expectEqual("the driver is on the deck", Game.position(w, ann).Z, plan.Bays[2].exit.z)
		w:expectEqual("the exit is recorded as strikes", row(service, 2).lastExit, "strikes")
		w:expectEqual("the last strike's reason is kept for the audit", row(service, 2).lastStrike, "outside")
		w:advance(cfg.ParkDelay + cfg.ReturnSeconds)
		w:expectEqual("the car is home", row(service, 2).state, "free")
		w:advance(cfg.NoticeSeconds)
		w:expectEqual("the notice clears itself", ann:GetAttribute(cfg.NoticeAttribute), nil)
		w:expectEqual("the toast copy is the card's", cfg.Toasts.strikes, "Car back in its bay.")
	end)

	scenario(t, "a car that stays put for IdleSeconds sets its driver down, and one that keeps creeping does not", options(), function(w)
		local rink, service, plan, _, cfg = boot(w)
		local ann, bea = join(w, "Ann"), join(w, "Bea")
		Game.drive(w, rink, ann, 1)
		Game.drive(w, rink, bea, 6)
		Game.moveCar(rink, 1, -80, 0.8, -150, 0, 0)
		Game.moveCar(rink, 6, -60, 0.8, -150, 0, 0)
		local creep = 0
		for _ = 1, 6 do
			w:advance(cfg.IdleSeconds / 6 - 0.5)
			creep += 2
			Game.moveCar(rink, 6, -60 + creep % 20, 0.8, -150, 0, 0) -- Bea keeps moving two studs
		end
		w:expectEqual("Ann is still in just before IdleSeconds", rink:seat(1).Occupant, Game.humanoid(w, ann))
		w:advance(5)
		w:expectEqual("Ann is set down once the car has not moved a stud in IdleSeconds", rink:seat(1).Occupant, nil)
		w:expectEqual("the notice says idle", ann:GetAttribute(cfg.NoticeAttribute), "idle")
		w:expectEqual("Ann is on the deck", Game.position(w, ann).Z, plan.Bays[1].exit.z)
		w:expectEqual("the exit is recorded as idle", row(service, 1).lastExit, "idle")
		w:expectEqual("Bea, who kept moving, is still driving", rink:seat(6).Occupant, Game.humanoid(w, bea))
		w:expectEqual("the toast copy is the card's", cfg.Toasts.idle, "Parked up. Hop back in!")
		w:advance(cfg.ParkDelay + cfg.ReturnSeconds)
		w:expectEqual("Ann's car is home", row(service, 1).state, "free")
		w:expect("Ann can hop back in", Game.drive(w, rink, ann, 1) and rink:seat(1).Occupant == Game.humanoid(w, ann))
	end)

	scenario(t, "a car crept a stud a minute is set down whatever the driver's pedal says, and one that is really driven is not", options(), function(w)
		local rink, service, _, _, cfg = boot(w)
		local ann, bea, cy = join(w, "Ann"), join(w, "Bea"), join(w, "Cy")
		Game.drive(w, rink, ann, 1)
		Game.drive(w, rink, bea, 5)
		Game.drive(w, rink, cy, 6)
		local x1, x5, x6 = -80, -70, -60
		Game.moveCar(rink, 1, x1, 0.8, -150, 0, 0)
		Game.moveCar(rink, 5, x5, 0.8, -150, 0, 0)
		Game.moveCar(rink, 6, x6, 0.8, -150, 0, 0)
		rink:seat(5).ThrottleFloat = 0.2 -- Bea's client claims a little throttle all the time: the server must not believe it
		rink:seat(5).SteerFloat = 0.2
		for round = 1, 3 do
			w:advance(cfg.IdleSeconds - 1)
			x1 += cfg.IdleStuds * 1.1 -- Ann and Bea creep just over a stud a minute (it resets the stand-still anchor each time)
			x5 += cfg.IdleStuds * 1.1
			x6 = -60 + (round % 2) * 10 -- Cy really drives: ten studs one way, then back (inside the rink)
			Game.moveCar(rink, 1, x1, 0.8, -150, 0, 0)
			Game.moveCar(rink, 5, x5, 0.8, -150, 0, 0)
			Game.moveCar(rink, 6, x6, 0.8, -150, 0, 0)
			w:advance(1)
		end
		w:expectEqual("Ann (creeping) is out", rink:seat(1).Occupant, nil)
		w:expectEqual("the exit is recorded as idle", row(service, 1).lastExit, "idle")
		w:expectEqual("Bea (creeping with a claimed 0.2 throttle) is out too", rink:seat(5).Occupant, nil)
		w:expectEqual("...as idle", row(service, 5).lastExit, "idle")
		w:expectEqual("Cy, who is driving ten studs a minute, is still in", rink:seat(6).Occupant, Game.humanoid(w, cy))
	end)

	-- An unseat in the same moment as the sit, and a bay that is somehow still "returning" ----------------------------------------------
	scenario(t, "a player who dies or leaves before the seat takes them never leaves the bay shut", options(), function(w)
		local rink, service, _, _, cfg = boot(w)
		local glide = cfg.ParkDelay + cfg.ReturnSeconds
		local ann, bea, cy = join(w, "Ann"), join(w, "Bea"), join(w, "Cy")
		rink:seat(1):SetAttribute("FakeSitDelay", 0.3)
		rink:seat(2):SetAttribute("FakeSitDelay", 0.3)
		rink:seat(3):SetAttribute("FakeSitDelay", 0.3)
		Game.drive(w, rink, ann, 1)
		Game.drive(w, rink, bea, 2)
		Game.drive(w, rink, cy, 3)
		w:advance(0.1)
		Game.humanoid(w, ann).Health = 0 -- dies before the seat took her
		w:leave("Cy") -- leaves before the seat took him
		w:advance(0.21) -- the seats take whoever is still there (the dead and the gone are taken too: nothing stops a late seat)
		Game.humanoid(w, bea).Sit = false -- Bea jumps out the moment after she is seated
		w:advance(0)
		w:advance(glide + cfg.ReturnSlackSeconds + 0.5)
		for i = 1, 3 do
			w:expectEqual(("bay %d is free again within the glide and its slack"):format(i), row(service, i).state, "free")
			w:expect(("bay %d's prompt is back on"):format(i), rink:prompt(i).Enabled == true)
		end
		w:expect("the audit finds nothing wrong", service.audit().ok)
		w:advance(cfg.ReturnSeconds + 6) -- Ann respawns
		w:expect("Bea can take her car again", Game.drive(w, rink, bea, 2))
		w:advance(0.4) -- seat 2 still takes its sitter 0.3 s late
		w:expectEqual("...and the seat took her", rink:seat(2).Occupant, Game.humanoid(w, bea))
	end)

	scenario(t, "a bay whose delayed park never ran is parked by the 5 Hz check and says so", options(), function(w)
		local rink, service, _, _, cfg = boot(w)
		local ann = join(w, "Ann")
		Game.drive(w, rink, ann, 1)
		w:advance(0.2)
		Game.humanoid(w, ann).Health = 0
		w:advance(0.1)
		w:expectEqual("the bay is returning", row(service, 1).state, "returning")
		-- The two delayed steps (the glide and the park) are overtaken: a changed token is how they are cancelled, so the bay is left "returning".
		service._bay(1).token += 100
		w:advance(cfg.ParkDelay + cfg.ReturnSeconds + 0.5)
		w:expectEqual("with the steps overtaken the bay is still returning", row(service, 1).state, "returning")
		w:advance(cfg.ReturnSlackSeconds + 0.5)
		w:expectEqual("the 5 Hz check parks it", row(service, 1).state, "free")
		w:expect("...with the prompt on", rink:prompt(1).Enabled == true)
		w:expectEqual("...and says so", #w:warnings("still returning"), 1)
	end)

	scenario(t, "the safety net never parks a car somebody has sat in meanwhile: it puts them out first", options(), function(w)
		local rink, service, plan, _, cfg = boot(w)
		local ann, bea = join(w, "Ann"), join(w, "Bea")
		Game.drive(w, rink, ann, 1)
		w:advance(0.2)
		Game.humanoid(w, ann).Health = 0
		w:advance(0.1)
		service._bay(1).token += 100 -- the delayed steps are overtaken, so only the safety net can park it
		local home = rink:puck(1).Position
		Game.moveCar(rink, 1, home.X + 6, home.Y, home.Z, 0, 0) -- the car is out on the floor
		Game.standAt(w, bea, plan.Bays[1].exit.x, plan.Bays[1].exit.y, plan.Bays[1].exit.z)
		rink:seat(1).Occupant = Game.humanoid(w, bea) -- Bea is somehow in the seat (the fake does not let go of her on Sit = false)
		w:advance(cfg.ParkDelay + cfg.ReturnSeconds + cfg.ReturnSlackSeconds + 1)
		w:expect("the car was not teleported home under Bea", (rink:puck(1).Position - home).Magnitude > 5)
		w:expectEqual("the bay is still returning", row(service, 1).state, "returning")
		rink:seat(1).Occupant = nil
		w:advance(1)
		w:expectEqual("once the seat is empty the net parks it", row(service, 1).state, "free")
	end)

	scenario(t, "a stale SeatWeld left by a reset is cleared when the bay parks, and does not shut the bay", options(), function(w)
		local rink, service, _, _, cfg = boot(w)
		local ann = join(w, "Ann")
		Game.drive(w, rink, ann, 1)
		w:expect("Ann's seat has its weld", rink:seat(1):FindFirstChild("SeatWeld") ~= nil)
		-- The reset: her character is destroyed while seated, and the weld stays behind pointing at a humanoid that is no longer in the world.
		local gone = Game.humanoid(w, ann)
		ann:LoadCharacter()
		w:advance(0.1)
		w:expect("the old humanoid is out of the world", not gone:IsDescendantOf(w.workspace))
		w:expectEqual("the bay is returning", row(service, 1).state, "returning")
		local weld = rink:seat(1):FindFirstChild("SeatWeld")
		if not weld then
			weld = w.instances.new("Weld")
			weld.Name = "SeatWeld"
			weld.Parent = rink:seat(1)
		end
		rink:seat(1).Occupant = gone -- the engine's own Occupant is read off the weld
		w:advance(cfg.ParkDelay + cfg.ReturnSeconds + 0.5)
		w:expectEqual("the bay is parked", row(service, 1).state, "free")
		w:expect("the stale weld was taken away by park", rink:seat(1):FindFirstChild("SeatWeld") == nil)
		-- And a live occupant's weld is never taken.
		local bea = join(w, "Bea")
		rink:seat(1).Occupant = nil
		w:expect("Bea drives", Game.drive(w, rink, bea, 1))
		w:expect("Bea's own weld is kept while she drives", rink:seat(1):FindFirstChild("SeatWeld") ~= nil)
	end)

	-- Backlog 316 (verifier rerun 1118): a sitter in a bay that is not "taken" ---------------------------------------------------------

	scenario(t, "a sitter the first unseat did not release, in a free bay, is put out, the weld taken, the dragged car parked again", options(), function(w)
		local rink, service, plan, _, cfg = boot(w)
		local ann = join(w, "Ann")
		local humanoid = Game.humanoid(w, ann)
		local seat = rink:seat(1)
		local home = rink:puck(1).Position
		-- Forced as the engine showed it: a script sat Ann in a free bay's seat, the car was dragged to her, and the Occupant handler's Sit = false did
		-- not take (the fake humanoid is not seated, so it is a no-op too): the seat still says she is in it.
		local weld = w.instances.new("Weld")
		weld.Name = "SeatWeld"
		weld.Parent = seat
		seat.Occupant = humanoid
		Game.moveCar(rink, 1, home.X + 10, home.Y, home.Z, 0, 0)
		w:advance(0.1)
		local exit4 = plan.Bays[4].exit
		Game.standAt(w, ann, exit4.x + 1, exit4.y, exit4.z) -- she is somewhere on the deck, not on the nearest exit spot
		w:expectEqual("the bay is free (nothing seated her through the prompt)", row(service, 1).state, "free")
		w:advance(cfg.FreeSitterSeconds * 0.4)
		w:expectEqual("nobody is put out the instant the seat is seen occupied", row(service, 1).evictions, 0)
		w:expect("the dragged car is not parked under her", (rink:puck(1).Position - home).Magnitude > 5)
		w:advance(cfg.FreeSitterSeconds + 0.5)
		w:expect("she was put out", row(service, 1).evictions >= 1)
		w:expect("the SeatWeld was taken away (the engine's own way out of a seat)", seat:FindFirstChild("SeatWeld") == nil)
		w:expect("her Sit is off", humanoid.Sit == false)
		w:expectEqual("she is on the nearest deck spot", Game.position(w, ann).X, exit4.x)
		w:expect("the car was not parked while she was still in the seat", (rink:puck(1).Position - home).Magnitude > 5)
		seat.Occupant = nil -- the engine clears the Occupant when the weld goes; the fake does not
		w:advance(0.5)
		w:expectEqual("with the seat empty the dragged car is parked again", row(service, 1).state, "free")
		w:expect("...at its bay", (rink:puck(1).Position - home).Magnitude < cfg.HomeTolerance)
		w:expect("...anchored, with the prompt on", rink:puck(1).Anchored == true and rink:prompt(1).Enabled == true)
		w:expect("the audit finds nothing wrong", service.audit().ok)
		w:expect("the audit shows the put-out", row(service, 1).evictions >= 1)
	end)

	scenario(t, "a sitter that never leaves a returning bay is put out again and again, and the safety net never parks the occupied car", options(), function(w)
		local rink, service, plan, _, cfg = boot(w)
		local ann, bea = join(w, "Ann"), join(w, "Bea")
		Game.drive(w, rink, ann, 1)
		w:advance(0.2)
		Game.humanoid(w, ann).Health = 0
		w:advance(0.1)
		service._bay(1).token += 100 -- the delayed steps are overtaken, so only the safety net can park this bay
		local home = rink:puck(1).Position
		Game.moveCar(rink, 1, home.X + 6, home.Y, home.Z, 0, 0)
		Game.standAt(w, bea, plan.Bays[1].exit.x, plan.Bays[1].exit.y, plan.Bays[1].exit.z)
		rink:seat(1).Occupant = Game.humanoid(w, bea) -- somebody sits and the seat does not let go
		local overdue = cfg.ParkDelay + cfg.ReturnSeconds + cfg.ReturnSlackSeconds
		w:advance(overdue + 1)
		w:expectEqual("past the net's deadline the bay is still returning", row(service, 1).state, "returning")
		w:expect("the occupied car was not parked", (rink:puck(1).Position - home).Magnitude > 5)
		w:expect("the sitter was put out more than once (the clock restarts after each)", row(service, 1).evictions >= 2)
		w:expectEqual("the net did not run its park", #w:warnings("still returning"), 0)
		rink:seat(1).Occupant = nil
		w:advance(0.5)
		w:expectEqual("once the seat is empty the net parks it", row(service, 1).state, "free")
		w:expectEqual("...and says so", #w:warnings("still returning"), 1)
		w:expect("...at home", (rink:puck(1).Position - home).Magnitude < cfg.HomeTolerance)
	end)

	scenario(t, "a car whose glide ends with somebody in its seat waits for the seat to empty, then parks", options(), function(w)
		local rink, service, _, _, cfg = boot(w)
		local ann, bea = join(w, "Ann"), join(w, "Bea")
		Game.drive(w, rink, ann, 1)
		w:advance(0.2)
		Game.humanoid(w, ann).Sit = false
		w:advance(cfg.ParkDelay - 0.5)
		local bay = service._bay(1)
		w:expectEqual("the car is on its way", bay.state, "returning")
		rink:seat(1).Occupant = Game.humanoid(w, bea) -- somebody takes the seat during the glide, and stays
		w:advance(cfg.ReturnSeconds + 0.7) -- the glide's own park step has run
		w:expectEqual("the car is not parked under her", bay.state, "returning")
		w:expect("...the glide's park is waiting for the seat", bay.parkPending == true)
		rink:seat(1).Occupant = nil
		w:advance(0.5)
		w:expectEqual("the seat is empty: parked", bay.state, "free")
		w:expect("...with nothing pending, the prompt on, the audit clean", bay.parkPending == false and rink:prompt(1).Enabled == true and service.audit().ok)
	end)

	scenario(t, "a driver is never put out of the seat she was given, and a normal exit is not counted as a put-out", options(), function(w)
		local rink, service, _, _, cfg = boot(w)
		local ann = join(w, "Ann")
		w:expect("Ann drives", Game.drive(w, rink, ann, 2))
		for second = 1, 6 do
			Game.moveCar(rink, 2, -80 + second * 3, 0.8, -150, 8, 0)
			w:advance(1)
		end
		w:expectEqual("she is still in her seat", rink:seat(2).Occupant, Game.humanoid(w, ann))
		w:expectEqual("...and the bay is still hers", row(service, 2).state, "taken")
		Game.humanoid(w, ann).Sit = false
		w:advance(cfg.ParkDelay + cfg.ReturnSeconds + 0.5)
		w:expectEqual("the exit parked the car", row(service, 2).state, "free")
		w:expectEqual("no put-out was needed", row(service, 2).evictions, 0)
	end)

	scenario(t, "the keep-out stops avatars only because RegularService puts characters in the Players group", options(), function(w)
		local physics = w.services.PhysicsService
		local rink = Game.bumperRink(w)
		Game.start(w, { "RegularService", "BumperCarService" })
		w:advance(0.1)
		local ann = join(w, "Ann")
		w:advance(0.1)
		local cfg = Game.config(w).BumperCars
		local character = ann.Character
		local parts = 0
		for _, d in character:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				w:expectEqual("a character part is in Players", d.CollisionGroup, "Players")
			end
		end
		w:expect("the character has parts to check", parts > 0)
		w:expect("Players collide with the keep-out panels", physics:CollisionGroupsAreCollidable("Players", cfg.KeepOutGroup) == true)
		w:expect("the rink is in the world", rink.folder.Parent ~= nil)
	end)

	scenario(t, "the Studio head-on test survives a car destroyed while it runs, and leaves both bays free", options(), function(w)
		local rink, service, _, _, cfg = boot(w)
		w.scheduler:delay(0.12, function()
			service.dev("destroy", nil, 1)
		end)
		local result = w:call(function()
			return service.dev("bounce")
		end)
		w:expect("the test reports the destroyed car", type(result) == "table" and type(result.error) == "string")
		w:advance(0.2)
		w:expectEqual("bay 1 is free again", row(service, 1).state, "free")
		w:expectEqual("bay 2 is free again", row(service, 2).state, "free")
		w:expect("car 1 was rebuilt", rink:car(1) ~= nil and rink:puck(1) ~= nil)
		w:expect("both prompts are on", rink:prompt(1).Enabled == true and rink:prompt(2).Enabled == true)
		w:expect("the audit finds nothing wrong", service.audit().ok)
		w:expect("the test's numbers come from Config", cfg.BounceTestGap > cfg.PuckDiameter and cfg.BounceTestSamples > 0)
	end)

	-- Backlog 314 (verifier rerun 1118): the head-on test after the cars have been ridden ------------------------------------------------------

	-- A stand-in for the engine for cars 1 and 2: from `liveAt` seconds on (virtual clock) every unanchored puck moves with its velocity, and two
	-- pucks closing on each other bounce (the velocities reverse and shrink). Before `liveAt` nothing moves, as a car whose launch was lost.
	local function engine(w, rink, liveAt: number?)
		local cfgBumper = Game.config(w).BumperCars
		local began = w.scheduler:clock()
		local last = began
		local function step()
			local now = w.scheduler:clock()
			local dt = now - last
			last = now
			local a, b = rink:puck(1), rink:puck(2)
			if not (a and b) or a.Anchored or b.Anchored or now - began < (liveAt or 0) then
				return
			end
			local va, vb = a.AssemblyLinearVelocity, b.AssemblyLinearVelocity
			local pa, pb = a.Position, b.Position
			a.Position = pa + roblox.Vector3.new(va.X * dt, 0, 0)
			b.Position = pb + roblox.Vector3.new(vb.X * dt, 0, 0)
			if b.Position.X - a.Position.X <= cfgBumper.PuckDiameter and va.X > 0 and vb.X < 0 then
				a.AssemblyLinearVelocity = roblox.Vector3.new(-cfgBumper.BumpKick * 0.6, 0, 0)
				b.AssemblyLinearVelocity = roblox.Vector3.new(cfgBumper.BumpKick * 0.6, 0, 0)
			end
		end
		for i = 1, 400 do
			w.scheduler:delay(i * 0.01, step)
		end
	end

	local function bounceOf(w, service)
		return w:call(function()
			return service.dev("bounce")
		end)
	end

	scenario(t, "the head-on test reverses two cars that were ridden, and leaves both bays free and parked", options(), function(w)
		local rink, service, _, _, cfg = boot(w)
		local ann = join(w, "Ann")
		Game.drive(w, rink, ann, 1)
		w:advance(0.5)
		Game.humanoid(w, ann).Sit = false
		w:advance(cfg.ParkDelay + cfg.ReturnSeconds + 0.5)
		w:expectEqual("car 1 is home after the ride", row(service, 1).state, "free")
		engine(w, rink)
		local result = bounceOf(w, service)
		w:expect("the test reports a reading, not an error", type(result) == "table" and result.error == nil)
		w:expect("the cars reversed", result.reversedAt ~= nil)
		w:expect("...after the contact the test computed", result.reversedAt > result.contactAt and result.reversedAt < result.contactAt + 0.3)
		w:expect("the launch took the first time", result.relaunched == nil)
		w:expect("both cars covered ground toward each other", result.movedA > 0 and result.movedB > 0)
		w:expect("the speed cap held", result.maxSpeed <= cfg.BounceTestSpeed + 1e-6)
		w:expectEqual("bay 1 is free again", row(service, 1).state, "free")
		w:expectEqual("bay 2 is free again", row(service, 2).state, "free")
		w:expect("both cars are anchored at their bays", rink:puck(1).Anchored and rink:puck(2).Anchored and service.audit().ok)
	end)

	scenario(t, "a launch that did not take is repeated once, and the reading says so", options(), function(w)
		local rink, service, _, _, cfg = boot(w)
		engine(w, rink, cfg.BounceTestSettleSeconds + cfg.BounceTestStep + 0.1) -- nothing moves until after the first sample: the first launch is lost
		local result = bounceOf(w, service)
		w:expectEqual("the launch was repeated once", result.relaunched, 1)
		w:expect("the second launch bounced", result.reversedAt ~= nil and result.error == nil)
		w:expect("the bays are put back", row(service, 1).state == "free" and row(service, 2).state == "free" and service.audit().ok)
	end)

	scenario(t, "cars that never move say so: how far they got, that the launch was repeated, and why they may not have touched", options(), function(w)
		local rink, service, _, _, cfg = boot(w)
		engine(w, rink, 99) -- the stand-in never lets a car move
		local result = bounceOf(w, service)
		w:expect("no reversal", result.reversedAt == nil and result.error == nil)
		w:expectEqual("the launch was repeated once and no more (BounceTestRelaunches)", result.relaunched, cfg.BounceTestRelaunches)
		w:expect("the reading has how far each car got (none)", result.movedA == 0 and result.movedB == 0)
		w:expect("and a cause or the words 'no cause found'", type(result.noContact) == "string")
		w:expect("the bays are still put back", row(service, 1).state == "free" and row(service, 2).state == "free" and service.audit().ok)
	end)

	scenario(t, "a ghosted car, a car still moving and a stale seat weld are cleared before the head-on test starts", options(), function(w)
		local rink, service, _, _, cfg = boot(w)
		local puck = rink:puck(1)
		local bay = service._bay(1)
		bay.saved = { [puck] = { canCollide = true, transparency = 0 } } -- left ghosted: unghost restores it
		puck.CanCollide = false
		puck.AssemblyLinearVelocity = roblox.Vector3.new(7, 0, 0)
		engine(w, rink)
		local result = bounceOf(w, service)
		w:expect("the car that was left ghosted is solid again and bounced", puck.CanCollide == true and result.reversedAt ~= nil)
		w:expect("the test's numbers come from Config", cfg.BounceTestSettleSeconds > 0 and cfg.BounceTestRelaunches >= 0)
	end)

	-- Avatars and collisions ---------------------------------------------------------------------------------------------------------

	scenario(t, "cars never collide with avatars or regulars, and every car part is in the car group", options(), function(w)
		local physics = w.services.PhysicsService
		local rink, _, _, _, cfg = boot(w)
		local g = cfg.CollisionGroup
		w:expect("the group is registered", physics.groups[g] == true)
		w:expect("cars collide with each other", physics:CollisionGroupsAreCollidable(g, g) == true)
		w:expect("cars do not collide with Players", physics:CollisionGroupsAreCollidable(g, "Players") == false)
		w:expect("cars do not collide with Regulars", physics:CollisionGroupsAreCollidable(g, "Regulars") == false)
		w:expect("cars collide with the floor and the rail (Default)", physics:CollisionGroupsAreCollidable(g, "Default") == true)
		for i = 1, cfg.Cars do
			for _, d in rink:car(i):GetDescendants() do
				if d:IsA("BasePart") then
					w:expectEqual(("car %d's %s is in the car group"):format(i, d.Name), d.CollisionGroup, g)
				end
			end
		end
		local extra = w.instances.new("Part")
		extra.Parent = rink:car(1)
		w:expectEqual("a part added to a car joins the group", extra.CollisionGroup, g)
	end)

	scenario(
		t,
		"an avatar standing over the rink is put on the deck within a second, and drivers and walkers on the deck are left alone",
		options(),
		function(w)
			local rink, _, plan, rules = boot(w)
			local ann, bea, cy = join(w, "Ann"), join(w, "Bea"), join(w, "Cy")
			Game.standAt(w, ann, -70, 3.5, -150) -- on the floor, no car
			Game.standAt(w, bea, -93, 6.5, -152) -- on the rail's top
			Game.standAt(w, cy, -70, 3.5, -126) -- on the deck
			w:advance(1)
			for _, who in { ann, bea } do
				local p = Game.position(w, who)
				w:expect(who.Name .. " is off the rink", not rules.avatarOnRink(p.X, p.Y, p.Z, plan))
				w:expect(who.Name .. " is on the deck", p.Z >= plan.Deck.minZ and p.Z <= plan.Deck.maxZ)
			end
			local p = Game.position(w, cy)
			w:expect("the walker on the deck is not moved", p.X == -70 and p.Z == -126)

			-- A driver rides over the floor and stays there.
			Game.drive(w, rink, cy, 4)
			Game.standAt(w, cy, -66, 3, -150)
			Game.moveCar(rink, 4, -66, 0.8, -150, 5, 0)
			w:advance(2)
			w:expect("a driver over the floor is not moved", Game.position(w, cy).Z == -150 and rink:seat(4).Occupant == Game.humanoid(w, cy))
		end
	)

	scenario(t, "a stranger who sits in a car without the prompt is put out and the car stays free", options(), function(w)
		local rink, service, plan = boot(w)
		local ann = join(w, "Ann")
		Game.standAt(w, ann, plan.Bays[1].exit.x, plan.Bays[1].exit.y, plan.Bays[1].exit.z)
		rink:seat(1):Sit(Game.humanoid(w, ann)) -- some other script or a touch
		w:advance(0.5)
		w:expectEqual("the stranger is out of the seat", rink:seat(1).Occupant, nil)
		w:expectEqual("the bay stays free", row(service, 1).state, "free")
		w:expect("the prompt is still on", rink:prompt(1).Enabled == true)
		w:expect(
			"the car never left home",
			(rink:puck(1).Position - roblox.Vector3.new(plan.Bays[1].car.x, plan.Bays[1].car.y, plan.Bays[1].car.z)).Magnitude < 0.01
		)
		w:expect("the stranger is on the deck", Game.position(w, ann).Z >= plan.Deck.minZ)
	end)

	scenario(t, "the audit finds a bay whose prompt, car or anchoring is wrong", options(), function(w)
		local rink, service = boot(w)
		w:expect("a healthy rink audits clean", service.audit().ok)
		rink:prompt(3).Enabled = false
		rink:puck(4).Anchored = false
		rink:puck(5).CollisionGroup = "Default"
		local audit = service.audit()
		w:expect("three problems are found", not audit.ok and #audit.problems == 3)
		local text = table.concat(audit.problems, "; ")
		w:expect("a prompt that is off on a free bay is named", string.find(text, "bay 3 prompt is false", 1, true) ~= nil)
		w:expect("a parked car that is not anchored is named", string.find(text, "parked car 4 is not anchored", 1, true) ~= nil)
		w:expect("a car outside the group is named", string.find(text, "car 5 is in collision group Default", 1, true) ~= nil)
	end)

	-- Nothing to earn ------------------------------------------------------------------------------------------------------------------

	scenario(t, "twenty rides leave a rider exactly as a player who stood still (tickets, aura, quests, gift, passive ledger)", options(), function(w)
		Game.arena(w)
		local rink = Game.bumperRink(w)
		local svc = Game.start(w, SERVICES)
		local cfg = Game.config(w).BumperCars
		-- Both join in the same instant, so their passive windows open together and the comparison is exact.
		local ann = w:join("Ann", { userId = 11 })
		local bea = w:join("Bea", { userId = 12 })
		w:advance(1)
		for _, who in { ann, bea } do
			w:fire(who, "MogBlocked", {})
		end
		w:advance(0.25)

		-- Every ticket change goes through DataService.addTickets: count the calls per player while the rides run.
		local calls = { [ann] = 0, [bea] = 0 }
		local original = svc.DataService.addTickets
		svc.DataService.addTickets = function(player, ...)
			if calls[player] ~= nil then
				calls[player] += 1
			end
			return original(player, ...)
		end

		local pa, pb = Game.profile(w, ann), Game.profile(w, bea)
		local before = {
			tickets = pa.tickets,
			passive = pa.auraPassive,
			flex = pa.flex,
		}
		w:expectEqual("both start equal", pa.tickets, pb.tickets)

		for n = 1, 20 do
			local i = (n % cfg.Cars) + 1
			w:expect(("ride %d starts"):format(n), Game.drive(w, rink, ann, i))
			-- drive about, bump (a velocity flip) and strike now and then
			for step = 1, 4 do
				Game.moveCar(rink, i, -80 + step * 6, 0.8, -150, if step % 2 == 0 then 12 else -12, 0)
				w:advance(0.5)
			end
			if n % 5 == 0 then
				Game.moveCar(rink, i, -140, 0.8, -150, 0, 0) -- a strike
				w:advance(0.4)
			end
			Game.humanoid(w, ann).Sit = false
			w:advance(cfg.ParkDelay + cfg.ReturnSeconds + 0.5)
			w:expectEqual(("ride %d ends with the car home"):format(n), row(svc.BumperCarService, i).state, "free")
		end
		w:advance(60) -- two more passive ticks for both

		w:expectEqual("the rider's tickets are the stander's", pa.tickets, pb.tickets)
		w:expectEqual("...and unchanged from the start", pa.tickets, before.tickets)
		w:expectEqual("the rider's Flex is the stander's", pa.flex, pb.flex)
		w:expectEqual("the passive ledger is the stander's", pa.auraPassive, pb.auraPassive)
		w:expectEqual("the passive daily window is the stander's (earned)", pa.auraPassiveToday.earned, pb.auraPassiveToday.earned)
		w:expectEqual("the passive daily window is the stander's (t)", pa.auraPassiveToday.t, pb.auraPassiveToday.t)
		w:expect("the passive ledger did tick for both (the comparison is not empty)", pb.auraPassive > before.passive)
		w:expectEqual("the shown Aura attribute is the stander's", ann:GetAttribute("Aura"), bea:GetAttribute("Aura"))
		t.deepEqual("the quest board is the stander's", pa.quests, pb.quests)
		t.deepEqual("the daily gift is the stander's", pa.gift, pb.gift)
		w:expectEqual("no ticket call was made for the rider", calls[ann], calls[bea])
		w:expect(
			"the rides happened (the cars were taken twenty times in all)",
			(function()
				local rides = 0
				for _, r in svc.BumperCarService.audit().bays do
					rides += r.rides or 0
				end
				return rides == 20
			end)()
		)
		-- The whole saved profile, field by field, apart from the identity (name, id) and nothing else.
		local ignore = { userId = true, name = true, displayName = true }
		local function strip(p)
			local copy = {}
			for k, v in p do
				if not ignore[k] then
					copy[k] = v
				end
			end
			return copy
		end
		t.deepEqual("the whole profile of the rider equals the stander's", strip(pa), strip(pb))
	end)
end
