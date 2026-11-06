-- The numbers on the HUD equal what the server pays for, on the two 3D arcade games (card arcade-replay-3d, R-0024 criterion 5,
-- R-0028). Same method as `arcadescore`: the REAL client file (src/client/Games/<Game>.luau) runs against a recording stub shell, joined
-- to the REAL server module by their payloads and the loader's fake clock, driven by a bot through the keys the screen listens to.
--   * Snack Drop: the score the server computes from the reported path equals the last value the client wrote to its score tab, and
--     equals the sum of the points its pop digits showed (every catch pops exactly its points); the round scores above zero.
--   * Mountain Racers: after EVERY report the server's car is the client's (tick, lane, distance), and at the end the finish tick, the
--     crashes and the boosts the server replays from the reported inputs equal the client's own car's; the HUD's progress and place
--     tabs match the car; the bot drives a full race to the line. The live part count of the road stays bounded.
-- A change to a presentation file that moves a send, a tick tag or the time base shows up here, which `replaycontract` (it pins text)
-- cannot see. The stand-ins record nothing about looks; they only let the file mount.

local roblox = require("@lune/roblox")
local Enum = roblox.Enum
local Vector2 = roblox.Vector2

local DT = 1 / 60

-- A permissive stand-in for any property or method the screens touch.
local sink
sink = setmetatable({}, {
	__index = function()
		return sink
	end,
	__call = function()
		return sink
	end,
})

local function signal(list: { any })
	return {
		Connect = function(_, fn)
			table.insert(list, fn)
			return {
				Disconnect = function()
					local at = table.find(list, fn)
					if at then
						table.remove(list, at)
					end
				end,
			}
		end,
	}
end

local function inst(props: any?, size: any?): any
	local self = {
		Visible = true,
		AbsolutePosition = Vector2.new(0, 0),
		AbsoluteSize = size or Vector2.new(100, 100),
		ImageTransparency = 0,
	}
	if props then
		for k, v in props do
			self[k] = v
		end
	end
	local attributes = {}
	return setmetatable(self, {
		__index = function(_, key)
			if key == "SetAttribute" then
				return function(_, name, value)
					attributes[name] = value
				end
			elseif key == "GetAttribute" then
				return function(_, name)
					return attributes[name]
				end
			elseif key == "IsDescendantOf" then
				return function()
					return true
				end
			elseif key == "FindFirstChild" or key == "FindFirstChildOfClass" or key == "GetDescendants" or key == "GetChildren" then
				return function()
					return nil
				end
			end
			return sink
		end,
	})
end

local function key(code: any): any
	return { KeyCode = code, UserInputType = Enum.UserInputType.Keyboard }
end

-- One world per run: fake services that keep the callbacks the screens connect, the stand-in modules, the shell.
local function newWorld(t: any, gameName: string, layout: any)
	local frameCallbacks, changedCallbacks, endedCallbacks, panelBegan, leaveActivated = {}, {}, {}, {}, {}
	local bound: { [string]: any } = {}
	local world: any = { sent = {}, flashes = {}, nears = 0, scores = {}, streaks = {}, stats = {}, deferred = {}, instances = {}, syncs = 0, sends = 0 }
	local focusCallbacks = {}
	local function noop() end
	local size = Vector2.new(layout.field.w, layout.field.h)
	local stubs = {
		UI = {
			make = function(_, props)
				return inst(props, size)
			end,
			reducedMotion = function()
				return false
			end,
		},
		Sfx = { play = noop },
		GameFx = { tween = noop, word = noop, nudge = noop, sound = noop, pop = noop, burst = noop, steps = noop },
		GameHud = {
			sprite = function(_, _, _, props)
				return inst(props)
			end,
			setSprite = noop,
		},
		GameAssets = {
			spriteSize = function()
				return Vector2.new(24, 24)
			end,
		},
	}
	t.loader.install({
		services = {
			RunService = { RenderStepped = signal(frameCallbacks) },
			ContextActionService = {
				BindActionAtPriority = function(_, name, fn)
					bound[name] = fn
				end,
				UnbindAction = function(_, name)
					bound[name] = nil
				end,
			},
			UserInputService = {
				InputChanged = signal(changedCallbacks),
				InputEnded = signal(endedCallbacks),
				WindowFocusReleased = signal(focusCallbacks),
				TouchEnabled = false,
				KeyboardEnabled = true,
			},
			Players = { LocalPlayer = {} },
		},
		game = {},
		env = {
			-- every instance is remembered, so a spec can count the parts that are alive (not destroyed, under the WorldModel)
			Instance = {
				new = function(class)
					local node = inst({
						ClassName = class,
						Destroy = function(self)
							self.__dead = true
						end,
					}, size)
					table.insert(world.instances, node)
					return node
				end,
			},
			task = {
				spawn = noop,
				delay = noop,
				wait = function()
					return 0
				end,
				defer = function(fn)
					table.insert(world.deferred, fn)
				end,
			},
			require = function(target)
				local path = target.__path
				local name = string.match(path, "([^/]+)$")
				if string.sub(path, 1, 11) == "src/client/" and stubs[name] then
					return stubs[name]
				end
				return t.loader.require(rawget(target, "__file"))
			end,
		},
	})
	local shell = {
		layout = layout,
		body = inst(nil, size),
		panel = inst({ InputBegan = signal(panelBegan) }, Vector2.new(layout.safe.w, layout.safe.h)),
		pads = { L = { hit = inst() }, R = { hit = inst() } },
		leaveButton = { Activated = signal(leaveActivated) },
		leaveCap = { held = false },
		start = { gameType = gameName },
	}
	function shell.setStat(_, name, value)
		world.stats[name] = value
	end
	function shell.score(_, points)
		table.insert(world.scores, points)
	end
	function shell.streak(_, count)
		table.insert(world.streaks, count)
	end
	function shell.nearMiss()
		world.nears += 1
	end
	function shell.flash(_, word)
		table.insert(world.flashes, word)
	end
	function shell.intro() end
	world.shell = shell
	world.bound = bound
	world.leaveActivated = leaveActivated
	world.focusCallbacks = focusCallbacks
	-- the parts alive in the arena or on the road: not destroyed, and under the WorldModel
	function world.liveParts(): number
		local n = 0
		for _, node in world.instances do
			local class = rawget(node, "ClassName")
			if class == "Part" or class == "WedgePart" then
				local p, alive = rawget(node, "Parent"), false
				while p do
					if rawget(p, "__dead") then
						break
					end
					if rawget(p, "ClassName") == "WorldModel" then
						alive = true
						break
					end
					p = rawget(p, "Parent")
				end
				if alive and not rawget(node, "__dead") then
					n += 1
				end
			end
		end
		return n
	end
	function world.frame()
		t.clock.now += DT
		for _, fn in table.clone(frameCallbacks) do
			fn(DT)
		end
	end
	return world
end

return function(t)
	t.tag("replay")
	local Config = t.load("src/shared/Config.luau")
	local C = Config.SnackDrop
	local R = Config.MountainRacers

	-- Snack Drop ----------------------------------------------------------------------------------------------------------
	local function startSnackDrop(seed: number)
		math.randomseed(seed)
		t.clock.now = 1000
		local layout = t.load("src/shared/ArcadeLayout.luau").compute("SnackDrop", { w = 750, h = 323 })
		local w = newWorld(t, "SnackDrop", layout)
		local Server = t.load("src/server/Games/SnackDrop.luau")
		local Client = t.load("src/client/Games/SnackDrop.luau")
		local result
		local handle
		local serverCtx = {
			send = function(_, data)
				handle.onState(data)
			end,
			finish = function(r)
				result = r
			end,
		}
		local server = Server.new(serverCtx)
		handle = Client.mount(w.shell, {
			send = function(payload)
				table.insert(w.sent, payload)
				server:input(1, payload)
			end,
		})
		server:start()
		w.server = server
		function w.result()
			return result
		end
		w.handle = handle
		return w
	end

	-- A bot: walks (through the keys the screen binds) to where the next uncaught snack lands.
	local function driveSnackDrop(w: any, Sim: any, frames: number)
		local schedule = w.server.schedule
		local pos = Vector2.new(0, C.StartZ)
		local codes = { Up = Enum.KeyCode.Up, Down = Enum.KeyCode.Down, Left = Enum.KeyCode.Left, Right = Enum.KeyCode.Right }
		local down = {}
		local function setKey(name: string, on: boolean)
			if (down[name] == true) ~= on then
				down[name] = on
				w.bound.SnackDropMove(nil, if on then Enum.UserInputState.Begin else Enum.UserInputState.End, key(codes[name]))
			end
		end
		local nextSnack = 1
		for _ = 1, frames do
			local now = t.clock.now - w.server.startAt
			-- the next snack that has not landed yet
			while nextSnack <= #schedule.snacks and Sim.landTime(schedule.snacks[nextSnack].t, schedule.snacks[nextSnack].speed) < now - 0.1 do
				nextSnack += 1
			end
			local target = if schedule.snacks[nextSnack] and now >= 0 then Vector2.new(schedule.snacks[nextSnack].x, schedule.snacks[nextSnack].z) else pos
			local delta = target - pos
			setKey("Left", delta.X < -0.3)
			setKey("Right", delta.X > 0.3)
			setKey("Up", delta.Y < -0.3)
			setKey("Down", delta.Y > 0.3)
			-- the bot mirrors the client's own step (the same speed over the same frame)
			if now >= 0 and now < C.RoundSeconds and delta.Magnitude > 0.3 then
				local dir = Vector2.new((if down.Right then 1 else 0) - (if down.Left then 1 else 0), (if down.Down then 1 else 0) - (if down.Up then 1 else 0))
				if dir.Magnitude > 1 then
					dir = dir.Unit
				end
				pos = Sim.clampToFloor(pos + dir * C.PlayerSpeed * DT)
			end
			w.frame()
		end
	end

	t.test("Snack Drop: the score on the tab is the score the server pays for", function()
		local best
		for seed = 1, 6 do
			local w = startSnackDrop(seed)
			local Sim = t.load("src/shared/Sim/SnackDrop.luau")
			driveSnackDrop(w, Sim, math.ceil((C.IntroSeconds + C.RoundSeconds + 1) * 60))
			local result = w.result()
			t.check(("seed %d: the server finished the round"):format(seed), result ~= nil)
			if result then
				t.equal(("seed %d: the tab shows the server's score"):format(seed), w.stats.score, result.score)
				local popped = 0
				for _, points in w.scores do
					popped += points
				end
				t.equal(("seed %d: the pop digits add up to the score"):format(seed), popped, result.score)
				t.check(("seed %d: the sim's catches are 10 or 50 points each"):format(seed), result.score % C.SnackPoints == 0)
				if result.score > 0 and not best then
					best = { seed = seed, score = result.score, caught = result.caught, streaks = w.streaks, nears = w.nears }
				end
				-- the grace: a round that ended on the clock reported its last samples and then done
				local last = w.sent[#w.sent]
				t.check(("seed %d: the round ends with the done report"):format(seed), last ~= nil and last.done == true)
				local forfeits = 0
				for _, p in w.sent do
					if p.forfeit then
						forfeits += 1
					end
				end
				t.equal(("seed %d: a round played to the end sends no forfeit"):format(seed), forfeits, 0)
			end
			t.loader.uninstall()
		end
		t.check("at least one round scored above zero", best ~= nil)
		if best then
			t.check("a round with catches in a row lit the flame (the streak rose past 1)", #best.streaks > 0)
		end
	end)

	-- The shell's Leave key arms on the first tap (held = true) and lets go on the confirming tap. The game reads that AFTER both handlers
	-- of the key have run, whichever runs first: the deferred check proves it in both orders.
	for _, shellFirst in { true, false } do
		t.test(
			"Snack Drop: Leave forfeits once, on the confirming tap, with the " .. (if shellFirst then "shell's" else "game's") .. " handler first",
			function()
				local w = startSnackDrop(3)
				local gameHandler = w.leaveActivated[1]
				local presses = 0
				local function shellHandler()
					presses += 1
					w.shell.leaveCap.held = presses % 2 == 1
				end
				local function tap()
					if shellFirst then
						shellHandler()
						gameHandler()
					else
						gameHandler()
						shellHandler()
					end
					for _, fn in table.clone(w.deferred) do
						fn()
					end
					table.clear(w.deferred)
				end
				local function forfeits(): number
					local n = 0
					for _, p in w.sent do
						if p.forfeit then
							n += 1
						end
					end
					return n
				end
				tap()
				t.equal("the arming tap sends nothing", forfeits(), 0)
				tap()
				t.equal("the confirming tap sends the forfeit report once", forfeits(), 1)
				t.check("the server finished the round at once", w.result() ~= nil)
				tap()
				tap()
				t.equal("a later arm and confirm sends no second report", forfeits(), 1)
				t.loader.uninstall()
			end
		)
	end

	t.test("Snack Drop: losing the window's focus lets go of the keys", function()
		local w = startSnackDrop(2)
		local Sim = t.load("src/shared/Sim/SnackDrop.luau")
		-- walk right for a while, lose focus, and the catcher stops: the keys are let go of
		w.bound.SnackDropMove(nil, Enum.UserInputState.Begin, key(Enum.KeyCode.Right))
		for _ = 1, 60 * 5 do
			w.frame()
		end
		local before = #w.sent
		for _, fn in w.focusCallbacks do
			fn()
		end
		local lastBefore = w.sent[#w.sent]
		for _ = 1, 60 * 3 do
			w.frame()
		end
		local xs = {}
		for i = before + 1, #w.sent do
			for _, sample in w.sent[i].samples or {} do
				table.insert(xs, sample[2])
			end
		end
		local still = true
		for i = #xs - 4, #xs do
			if math.abs(xs[i] - xs[#xs]) > 1e-6 then
				still = false
			end
		end
		t.check("the last samples after the focus loss are all in one place", #xs > 10 and still)
		t.check("the catcher had moved before the loss", xs[1] ~= nil and math.abs(xs[1] - 0) > 1e-6)
		t.check("the report before it existed", lastBefore ~= nil)
		t.check("the sim helper is loaded", Sim ~= nil)
		t.loader.uninstall()
	end)

	-- Mountain Racers -----------------------------------------------------------------------------------------------------
	local function startRacers(seed: number, tuning: any?)
		t.clock.now = 1000
		local layout = t.load("src/shared/ArcadeLayout.luau").compute("MountainRacers", { w = 750, h = 323 })
		local w = newWorld(t, "MountainRacers", layout)
		for k, v in tuning or {} do
			t.load("src/shared/Config.luau").ArcadeHud.Tuning.MountainRacers[k] = v
		end
		local Sim = t.load("src/shared/Sim/Racer.luau")
		local clientCar
		local capturing = false
		local realNew = Sim.new
		Sim.new = function(track)
			local car = realNew(track)
			if capturing then
				clientCar = car
			end
			return car
		end
		local Server = t.load("src/server/Games/MountainRacers.luau")
		local Client = t.load("src/client/Games/MountainRacers.luau")
		local result
		local handle
		local server = Server.new({
			players = { 1 },
			seed = seed,
			send = function(_, data)
				capturing = true
				handle.onState(data)
				capturing = false
			end,
			frame = function() end,
			finish = function(r)
				result = r
			end,
		})
		handle = Client.mount(w.shell, {
			you = 1,
			names = { "Racer" },
			seed = seed,
			send = function(payload)
				table.insert(w.sent, payload)
				server:input(1, payload)
				-- after every report the server's car is where the client's car is (the tick, the lane, the distance)
				local mine, theirs = clientCar, server.cars[1]
				if mine then
					w.sends += 1
					if theirs.tick == mine.tick and theirs.x == mine.x and theirs.d == mine.d then
						w.syncs += 1
					end
				end
			end,
		})
		server:start()
		w.server = server
		function w.car()
			return clientCar
		end
		function w.result()
			return result
		end
		w.Sim = Sim
		w.handle = handle
		return w
	end

	-- A bot that keeps to a lane the next rows leave free and steers with the keys the screen binds.
	local function driveRacers(w: any, track: any, frames: number, onFrame: (() -> ())?)
		local codes = { Left = Enum.KeyCode.Left, Right = Enum.KeyCode.Right }
		local down = {}
		local function setKey(name: string, on: boolean)
			if (down[name] == true) ~= on then
				down[name] = on
				w.bound.RacerKeys(nil, if on then Enum.UserInputState.Begin else Enum.UserInputState.End, key(codes[name]))
			end
		end
		local hw = R.CarHalfWidth
		local lanes = { 0, -3, 3, -6, 6, -9, 9 }
		local function blocked(x: number, d0: number, d1: number): boolean
			for _, o in track.obstacles do
				if o[2] >= d0 and o[2] <= d1 then
					if o[1] == "rock" and math.abs(x - o[3]) < o[4] + hw + 0.9 then
						return true
					elseif o[1] == "log" and x + hw + 0.9 > o[3] and x - hw - 0.9 < o[4] then
						return true
					end
				end
			end
			return false
		end
		for _ = 1, frames do
			local c = w.car()
			if c and not c.finishedAt then
				local target = c.x
				for _, lane in lanes do
					if not blocked(lane, c.d - 4, c.d + 70) then
						target = lane
						break
					end
				end
				-- keep the lane nearest the car among the free ones
				local bestLane, bestGap = target, math.huge
				for _, lane in lanes do
					if not blocked(lane, c.d - 4, c.d + 70) and math.abs(lane - c.x) < bestGap then
						bestLane, bestGap = lane, math.abs(lane - c.x)
					end
				end
				setKey("Left", c.x > bestLane + 0.7)
				setKey("Right", c.x < bestLane - 0.7)
			end
			w.frame()
			if onFrame then
				onFrame()
			end
			if c and c.finishedAt and w.result() == nil then
				-- the client has sent its last report; the server ends the race
				w.server:finish()
			end
		end
	end

	t.test("Mountain Racers: the finish, the crashes and the boosts the server replays are the car's own", function()
		local Gen = t.load("src/shared/Sim/RacerTrackGen.luau")
		for _, seed in { 1, 2, 3 } do
			local w = startRacers(seed)
			local track = Gen.generate(seed)
			driveRacers(w, track, math.ceil((R.IntroSeconds + R.TimeLimitSeconds + 2) * 60))
			local result = w.result()
			local car = w.car()
			t.check(("seed %d: the client built its car"):format(seed), car ~= nil)
			t.check(("seed %d: the server ended the race"):format(seed), result ~= nil)
			if car and result then
				t.check(("seed %d: the car reached the line"):format(seed), car.finishedAt ~= nil)
				t.equal(("seed %d: the finish tick is the server's"):format(seed), result.times[1], car.finishedAt)
				t.check(("seed %d: there were many reports"):format(seed), w.sends > 100)
				t.equal(("seed %d: after every report the server's car is the client's (tick, lane, distance)"):format(seed), w.syncs, w.sends)
				local theirs = w.server.cars[1]
				t.equal(("seed %d: the server's car ends on the client's lane"):format(seed), theirs.x, car.x)
				t.equal(("seed %d: the server's car ends at the client's distance"):format(seed), theirs.d, car.d)
				t.equal(("seed %d: the server's car ends at the client's speed"):format(seed), theirs.speed, car.speed)
				t.equal(("seed %d: the crashes are the server's"):format(seed), result.crashes[1], car.crashes)
				t.equal(("seed %d: the boosts are the server's"):format(seed), result.boosts[1], car.boosts)
				t.equal(("seed %d: the one racer places first"):format(seed), result.places[1], 1)
				t.equal(("seed %d: the place tab shows first"):format(seed), w.stats.place, 1)
				t.check(("seed %d: the progress tab reached the line"):format(seed), w.stats.progress ~= nil and w.stats.progress >= 0.99)
			end
			t.loader.uninstall()
		end
	end)

	t.test("Mountain Racers: only the road near the car exists as parts", function()
		local Gen = t.load("src/shared/Sim/RacerTrackGen.luau")
		local seed = 2
		local track = Gen.generate(seed)
		-- the whole mountain at once (the window made as long as the road): what the first build held
		local full = startRacers(seed, { TrackAhead = 1e9, TrackBehind = 1e9 })
		local fullParts = full.liveParts()
		t.loader.uninstall()
		-- the window the game uses, over a whole race
		local w = startRacers(seed)
		local start = w.liveParts()
		local most, least, samples = start, start, 0
		driveRacers(w, track, math.ceil((R.IntroSeconds + R.TimeLimitSeconds + 2) * 60), function()
			samples += 1
			if samples % 30 == 0 then
				local n = w.liveParts()
				most, least = math.max(most, n), math.min(least, n)
			end
		end)
		t.check(("the whole road is more than 700 parts (%d), the old cost"):format(fullParts), fullParts > 700)
		t.check(("the live parts never exceed 320 over a whole race (most %d, fewest %d, at the start %d)"):format(most, least, start), most <= 320)
		t.check("the live parts are fewer than a third of the whole road", most * 3 < fullParts)
		t.check("the road is there all the time (never fewer than 40 parts)", least >= 40)
		t.check("the race still finished", w.car() ~= nil and w.car().finishedAt ~= nil)
		t.check("ALMOST! came at most once per obstacle", w.nears <= #track.obstacles)
		t.equal("and after every report the server's car was the client's", w.syncs, w.sends)
		t.loader.uninstall()
	end)
end
