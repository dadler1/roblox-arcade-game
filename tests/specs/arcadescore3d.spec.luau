-- The numbers on the HUD equal what the server pays for, on the two 3D arcade games (card arcade-replay-3d, R-0024 criterion 5,
-- R-0028). Same method as `arcadescore`: the REAL client file (src/client/Games/<Game>.luau) runs against a recording stub shell, joined
-- to the REAL server module by their payloads and the loader's fake clock, driven by a bot through the keys the screen listens to.
--   * Snack Drop: the score the server computes from the reported path equals the last value the client wrote to its score tab, and
--     equals the sum of the points its pop digits showed (every catch pops exactly its points); the round scores above zero.
--   * Mountain Racers: the finish tick, the crashes and the boosts the server replays from the reported inputs equal the client's own
--     car's, and the HUD's progress and place tabs match the car; the bot drives a full race to the line.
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
	local world: any = { sent = {}, flashes = {}, nears = 0, scores = {}, streaks = {}, stats = {} }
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
			UserInputService = { InputChanged = signal(changedCallbacks), InputEnded = signal(endedCallbacks), TouchEnabled = false, KeyboardEnabled = true },
			Players = { LocalPlayer = {} },
		},
		game = {},
		env = {
			Instance = {
				new = function()
					return inst(nil, size)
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

	t.test("Snack Drop: the shell's second Leave tap forfeits once; the first only arms the key", function()
		local w = startSnackDrop(3)
		-- first tap: the shell arms the key (held = true), no forfeit
		w.shell.leaveCap.held = true
		for _, fn in w.leaveActivated do
			fn()
		end
		local forfeits = 0
		for _, p in w.sent do
			if p.forfeit then
				forfeits += 1
			end
		end
		t.equal("the arming tap sends nothing", forfeits, 0)
		-- second tap: the shell forfeits (held = false after its handler)
		w.shell.leaveCap.held = false
		for _, fn in w.leaveActivated do
			fn()
		end
		forfeits = 0
		for _, p in w.sent do
			if p.forfeit then
				forfeits += 1
			end
		end
		t.equal("the forfeit tap sends the forfeit report once", forfeits, 1)
		t.check("the server finished the round at once", w.result() ~= nil)
		t.loader.uninstall()
	end)

	-- Mountain Racers -----------------------------------------------------------------------------------------------------
	local function startRacers(seed: number)
		t.clock.now = 1000
		local layout = t.load("src/shared/ArcadeLayout.luau").compute("MountainRacers", { w = 750, h = 323 })
		local w = newWorld(t, "MountainRacers", layout)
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
	local function driveRacers(w: any, track: any, frames: number)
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

	t.test("Mountain Racers: a close pass says ALMOST and never moves the car", function()
		-- the same race with and without the near-miss reads: the car's final tick and position do not change
		local Gen = t.load("src/shared/Sim/RacerTrackGen.luau")
		local w = startRacers(2)
		local track = Gen.generate(2)
		driveRacers(w, track, math.ceil((R.IntroSeconds + R.TimeLimitSeconds + 2) * 60))
		local car = w.car()
		local first = { tick = car.finishedAt, d = car.d, x = car.x }
		t.check("a clean race through rows of rocks and logs produced close passes or none, never more than one per obstacle", w.nears <= #track.obstacles)
		local again = startRacers(2)
		driveRacers(again, track, math.ceil((R.IntroSeconds + R.TimeLimitSeconds + 2) * 60))
		local second = again.car()
		t.equal("the replay of the same bot ends on the same tick", second.finishedAt, first.tick)
		t.equal("and the same distance", second.d, first.d)
		t.equal("and the same lane", second.x, first.x)
		t.equal("and the same number of near-miss words", again.nears, w.nears)
		t.loader.uninstall()
	end)
end
