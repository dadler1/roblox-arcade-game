-- The score on the HUD equals the score the server pays for (card arcade-replay-2d, R-0024 criterion 5, R-0028).
-- Snake, Basket Toss and Run and Escape run on the player's device; the server replays what the client reports and decides the
-- score. The `replaycontract` spec pins the lines of the client files that send and step. This spec runs the REAL client file
-- (src/client/Games/<Game>.luau) against a stub shell and the real server module, with the loader's fake clock:
--   * a scripted bot plays one scoring round through the keys or the pointer the screen listens to (the file's own input code),
--   * every payload the client sends goes straight to the server module's `input`, and every state the server sends goes to the
--     client's `onState`, in the order and at the time they happened,
--   * at the end the score the server computed is compared with the last value the client wrote to its score tab.
-- A change to a presentation file that moves a send, a tick tag, a grace window or the time base of a shot shows up here as a
-- different score or a different payload, which `replaycontract` alone cannot see (it pins text, not behaviour).
-- The stand-ins (UI, GameHud, GameFx, Sfx) record nothing about looks; they only let the file mount.

local Enum = require("@lune/roblox").Enum
local Vector2 = require("@lune/roblox").Vector2
local Vector3 = require("@lune/roblox").Vector3
local UDim2 = require("@lune/roblox").UDim2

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
			elseif key == "FindFirstChild" or key == "FindFirstChildOfClass" then
				return function()
					return nil
				end
			end
			return sink
		end,
	})
end

-- One world per run: fake services that keep the callbacks the screens connect, the stand-in modules, the shell and ctx.
local function newWorld(t: any, gameName: string, fieldW: number, fieldH: number)
	local frameCallbacks, changedCallbacks, endedCallbacks, panelBegan = {}, {}, {}, {}
	local bound: { [string]: any } = {}
	local world: any = { events = {}, sent = {}, flashes = {}, nears = 0, scores = {}, streaks = {}, stats = {} }
	local function noop() end
	local stubs = {
		UI = {
			make = function(_, props)
				return inst(props, Vector2.new(fieldW, fieldH))
			end,
			reducedMotion = function()
				return false
			end,
		},
		Sfx = { play = noop },
		GameFx = {
			tween = noop,
			word = function()
				return inst()
			end,
			nudge = noop,
			sound = noop,
			pop = noop,
			burst = noop,
			steps = noop,
		},
		GameHud = {
			sprite = function(_, _, _, props)
				return inst(props)
			end,
			setSprite = noop,
			digits = function()
				return { frame = inst(), slots = { inst(), inst(), inst() } }
			end,
			setDigits = noop,
			text = function()
				return { front = inst({ Position = UDim2.new() }), shadow = inst({ Position = UDim2.new() }), set = noop }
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
		},
		game = {},
		env = {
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
	local panel = inst({ InputBegan = signal(panelBegan) }, Vector2.new(fieldW + 100, fieldH + 100))
	local body = inst(nil, Vector2.new(fieldW, fieldH))
	local shell = {
		layout = { field = { x = 100, y = 40, w = fieldW, h = fieldH } },
		body = body,
		panel = panel,
		pads = { L = { hit = inst() }, R = { hit = inst() } },
		start = { gameType = gameName },
	}
	function shell.setStat(_, key, value)
		world.stats[key] = value
	end
	function shell.score(_, points)
		table.insert(world.scores, points)
	end
	function shell.streak(_, count)
		table.insert(world.streaks, count)
	end
	function shell.nearMiss()
		world.nears += 1
		table.insert(world.events, "near")
	end
	function shell.flash(_, word)
		table.insert(world.flashes, word)
		table.insert(world.events, "flash:" .. string.lower(word))
	end
	function shell.intro() end
	world.shell = shell
	world.bound = bound
	world.panelBegan = panelBegan
	world.endedCallbacks = endedCallbacks
	world.changedCallbacks = changedCallbacks
	-- one rendered frame: the clock moves, every RenderStepped callback runs
	function world.frame()
		t.clock.now += DT
		for _, fn in table.clone(frameCallbacks) do
			fn(DT)
		end
	end
	return world
end

local function key(code: any): any
	return { KeyCode = code, UserInputType = Enum.UserInputType.Keyboard }
end

return function(t)
	t.tag("replay")
	local Config = t.load("src/shared/Config.luau")

	-- Snake ---------------------------------------------------------------------------------------------------------------
	-- Starts a Snake round: the real server module and the real client file, joined by their payloads.
	local function startSnake(seed: number)
		math.randomseed(seed)
		t.clock.now = 1000
		local w = newWorld(t, "Snake", 306, 306)
		local Sim = t.load("src/shared/Sim/Snake.luau")
		local clientState
		local capturing = false
		local realNew = Sim.new
		Sim.new = function(s)
			local state = realNew(s)
			if capturing then
				clientState = state
			end
			return state
		end
		local Server = t.load("src/server/Games/Snake.luau")
		local Client = t.load("src/client/Games/Snake.luau")
		local result
		local handle
		local serverCtx = {
			send = function(_, data)
				capturing = true
				handle.onState(data)
				capturing = false
			end,
			finish = function(r)
				result = r
			end,
		}
		local server = Server.new(serverCtx)
		handle = Client.mount(w.shell, {
			send = function(payload)
				table.insert(w.sent, payload)
				if payload.done ~= nil then
					table.insert(w.events, "send:done")
				end
				server:input(1, payload)
			end,
		})
		server:start()
		function w.state()
			return clientState
		end
		function w.result()
			return result
		end
		function w.steer(dir)
			local codes = { U = Enum.KeyCode.Up, D = Enum.KeyCode.Down, L = Enum.KeyCode.Left, R = Enum.KeyCode.Right }
			w.bound.SnakeSteer(nil, Enum.UserInputState.Begin, key(codes[dir]))
		end
		w.Sim = Sim
		w.handle = handle
		return w
	end

	-- A direction that does not kill the snake, preferring the fruit; nil when every way kills it.
	local function safeToward(Sim: any, s: any): string?
		local n = s.n
		local hx, hy = (s.body[1] - 1) % n, (s.body[1] - 1) // n
		local fx, fy = (s.fruitCell - 1) % n, (s.fruitCell - 1) // n
		local order = {}
		for _, d in { "R", "L", "D", "U" } do
			table.insert(order, d)
		end
		table.sort(order, function(a, b)
			local function score(d)
				local v = Sim.DIRS[d]
				return math.abs(hx + v[1] - fx) + math.abs(hy + v[2] - fy)
			end
			return score(a) < score(b)
		end)
		for _, d in order do
			if Sim.canTurn(s.dir, d) or d == s.dir then
				local v = Sim.DIRS[d]
				local nx, ny = hx + v[1], hy + v[2]
				local cell = ny * n + nx + 1
				local free = nx >= 0 and nx < n and ny >= 0 and ny < n
				for k = 1, #s.body - 1 do
					if s.body[k] == cell then
						free = false
					end
				end
				if free then
					return d
				end
			end
		end
		return nil
	end

	t.test("Snake: the fruit on the tab is the fruit the server pays for", function()
		local won = false
		for seed = 1, 12 do
			local w = startSnake(seed)
			local suicide = false
			for _ = 1, 60 * 60 do
				w.frame()
				local s = w.state()
				if s and not s.dead then
					if s.fruit >= 4 then
						suicide = true
					end
					-- 4 fruit are enough: from then on it drives straight into the wall, so the round ends
					local d = if suicide then nil else safeToward(w.Sim, s)
					if d and d ~= s.dir and w.Sim.canTurn(s.dir, d) then
						w.steer(d)
					end
				end
				if w.result() then
					break
				end
			end
			local result = w.result()
			if result and w.state().fruit >= 3 then
				won = true
				t.equal(("seed %d: the server pays the fruit the tab shows"):format(seed), result.fruit, w.stats.score)
				t.check("the tab shows 3 fruit or more", w.stats.score >= 3)
				t.check("every fruit was a scoring event with a pop", #w.scores == w.stats.score)
				t.check("the chain flame was raised", #w.streaks > 0)
				break
			end
			t.loader.uninstall()
		end
		t.check("a seed gave a round of 3 fruit or more", won)
		t.loader.uninstall()
	end)

	t.test("Snake: a late turn that saves a crash does not announce one; a turn after the grace window is too late", function()
		-- 1) on the way to the right wall the snake dies, a turn inside the grace window saves it
		local w = startSnake(3)
		local saved = false
		for _ = 1, 60 * 20 do
			w.frame()
			local s = w.state()
			if s and s.dead and not saved then
				saved = true
				-- the crash was seen right after its step: turn up or down at once, inside the window
				local turn = if w.Sim.canTurn(s.dir, "U") then "U" else "D"
				w.steer(turn)
				t.check("the late turn brought the snake back to life", not w.state().dead)
				local crashWords = 0
				for _, word in w.flashes do
					if string.lower(word) == "crashed!" or string.lower(word) == "new best!" then
						crashWords += 1
					end
				end
				t.equal("no crash word yet", crashWords, 0)
				t.check("the save is a near miss", w.nears >= 1)
				break
			end
		end
		t.check("the snake reached the wall", saved)
		-- 2) it goes on, and the real crash (up to the top wall) is announced once, after the done report
		for _ = 1, 60 * 30 do
			w.frame()
			if w.result() then
				break
			end
		end
		local crashed = 0
		for _, word in w.flashes do
			if string.lower(word) == "crashed!" then
				crashed += 1
			end
		end
		t.equal("the final crash is announced once", crashed, 1)
		local doneAt, flashAt
		for i, e in w.events do
			if e == "send:done" then
				doneAt = doneAt or i
			elseif e == "flash:crashed!" then
				flashAt = flashAt or i
			end
		end
		t.check("the crash word came after the done report", doneAt ~= nil and flashAt ~= nil and doneAt < flashAt)
		t.loader.uninstall()

		-- 3) a turn after the grace window is too late: the round is already over
		local late = startSnake(3)
		local dead = false
		for _ = 1, 60 * 20 do
			late.frame()
			local s = late.state()
			if s and s.dead then
				dead = true
				for _ = 1, 8 do -- 8 frames, 0.13 s: past 0.45 of a 0.16 s step
					late.frame()
				end
				late.steer(if late.Sim.canTurn(s.dir, "U") then "U" else "D")
				break
			end
		end
		t.check("the second snake reached the wall", dead)
		t.check("a turn 8 frames after the crash did not bring it back", late.state().dead)
		t.check("the round ended with a done report", late.result() ~= nil)
		t.loader.uninstall()
	end)

	-- Basket Toss ---------------------------------------------------------------------------------------------------------
	t.test("Basket Toss: the points on the tab are the points the server pays for, and each shot is tagged with the time it left", function()
		t.clock.now = 1000
		math.randomseed(11)
		local w = newWorld(t, "BasketToss", 453, 270)
		local Sim = t.load("src/shared/Sim/BasketToss.luau")
		local Server = t.load("src/server/Games/BasketToss.luau")
		local Client = t.load("src/client/Games/BasketToss.luau")
		local C = Config.BasketToss
		local result, handle
		local server = Server.new({
			send = function(_, data)
				handle.onState(data)
			end,
			finish = function(r)
				result = r
			end,
		})
		local expectedTimes = {}
		handle = Client.mount(w.shell, {
			send = function(payload)
				table.insert(w.sent, payload)
				if payload.shot then
					table.insert(w.events, "shot")
				end
				server:input(1, payload)
			end,
		})
		server:start()
		local startAt = server.startAt
		local press = { UserInputType = Enum.UserInputType.MouseButton1, Position = Vector3.new(0, 0, 0) }
		local holding = 0 -- frames left on the charge; 0 = idle
		local releaseAt = nil
		for _ = 1, 60 * 60 do
			w.frame()
			local now = t.clock.now
			local rt = now - startAt
			if holding > 0 then
				holding -= 1
				if holding == 0 then
					for _, fn in table.clone(w.endedCallbacks) do
						fn(press)
					end
				end
			elseif rt > 0.2 and rt < C.RoundSeconds - 3 and rt >= server.game.readyAt + 0.05 and releaseAt == nil then
				-- aim and hold so the shot goes in, found by trying the sim at the time the ball would leave
				local g = server.game
				local spot = g.spots[g.spot]
				local found
				for aim10 = 150, 700, 5 do
					local aim = aim10 / 10
					for n = 8, 70, 2 do
						local power = Sim.meter(n * DT)
						local tr = rt + DT + n * DT
						if Sim.fly(tr, spot.x, spot.y, aim, power, Sim.windAt(spot, tr)).made then
							found = { aim = aim, n = n, tr = tr }
							break
						end
					end
					if found then
						break
					end
				end
				if found then
					-- the pointer is where the aim direction points from the ball
					local a = math.rad(found.aim)
					local fromX, fromY = (spot.x / C.CourtWidth) * 453, (1 - spot.y / C.CourtHeight) * 270
					press.Position = Vector3.new(fromX + math.cos(a) * 50, fromY - math.sin(a) * 50, 0)
					for _, fn in table.clone(w.panelBegan) do
						fn(press)
					end
					holding = found.n + 1
					table.insert(expectedTimes, found.tr)
				end
			end
			if result then
				break
			end
		end
		t.check("the round ended with a result", result ~= nil)
		t.check("3 baskets or more went in", result ~= nil and result.baskets >= 3)
		if result then
			t.equal("the server's score is the score on the tab", result.score, w.stats.score)
			t.equal("every basket was a scoring event with a pop", #w.scores, result.baskets)
		end
		local shots = {}
		for _, payload in w.sent do
			if payload.shot then
				table.insert(shots, payload.shot)
			end
		end
		t.check("the client reported the shots it took", #shots >= 3 and #shots == #expectedTimes)
		for i, shot in shots do
			t.check(
				("shot %d is tagged with the time it left (%.3f, expected %.3f)"):format(i, shot[1], expectedTimes[i] or -1),
				math.abs(shot[1] - (expectedTimes[i] or -9)) < 1e-6
			)
		end
		t.loader.uninstall()
	end)

	-- Run and Escape ------------------------------------------------------------------------------------------------------
	local function startRun(seed: number)
		t.clock.now = 1000
		local w = newWorld(t, "RunEscape", 453, 255)
		local Sim = t.load("src/shared/Sim/RunEscape.luau")
		local Gen = t.load("src/shared/Sim/RunEscapeGen.luau")
		local clientState
		local capturing = false
		local realNew = Sim.new
		Sim.new = function(level)
			local s = realNew(level)
			if capturing then
				clientState = s
			end
			return s
		end
		local Server = t.load("src/server/Games/RunEscape.luau")
		local Client = t.load("src/client/Games/RunEscape.luau")
		local result, handle
		local server = Server.new({
			seed = seed,
			send = function(_, data)
				capturing = true
				handle.onState(data)
				capturing = false
			end,
			finish = function(r)
				result = r
			end,
		})
		handle = Client.mount(w.shell, {
			seed = seed,
			send = function(payload)
				table.insert(w.sent, payload)
				server:input(1, payload)
			end,
		})
		server:start()
		w.state = function()
			return clientState
		end
		w.result = function()
			return result
		end
		w.Sim = Sim
		w.level = server.level
		w.Gen = Gen
		w.server = server
		function w.press(code, down)
			w.bound.RunEscapeKeys(nil, if down then Enum.UserInputState.Begin else Enum.UserInputState.End, key(code))
		end
		return w
	end

	t.test("Run and Escape: the score on the tab is the score the server pays for, and the inputs are tagged as pressed", function()
		local ok = false
		for seed = 1, 6 do
			local w = startRun(seed)
			local K = Enum.KeyCode
			local jumpOn, fireOn = {}, {} -- the frames the bot held each key
			local f = 0
			while not w.result() and f < 60 * 100 do
				f += 1
				-- jump 20 frames of every 55, fire a tap every 130 frames
				local phase = f % 55
				if phase == 1 then
					w.press(K.Space, true)
				elseif phase == 21 then
					w.press(K.Space, false)
				end
				if f % 130 == 5 then
					w.press(K.F, true)
				elseif f % 130 == 6 then
					w.press(K.F, false)
				end
				w.frame()
			end
			local result = w.result()
			if result and result.score > 0 then
				ok = true
				t.equal(("seed %d: the server's score is the score on the tab"):format(seed), result.score, w.stats.score)
				t.check("the run scored tokens", result.points > 0)
				local sent = 0
				for _, payload in w.sent do
					for _, e in payload.inputs or {} do
						sent += 1
						t.check("an input is { tick, bits } with bits 0 to 15", e[1] >= 1 and e[2] >= 0 and e[2] <= 15)
					end
				end
				t.check("the inputs were reported (at least the jumps)", sent >= 10)
				-- Rebuild the bits in force at every tick from the reports and compare them with what the bot held: a bit may only be on
				-- inside the bot's window (give or take 2 ticks), whatever the latches and the tags did.
				local startAt = w.server.startAt
				local function tickOf(frame: number): number
					return math.floor((1000 + frame * DT - startAt) * 60 + 1e-6)
				end
				local events = {}
				for _, payload in w.sent do
					for _, e in payload.inputs or {} do
						table.insert(events, e)
					end
				end
				local function bitsAt(tick: number): number
					local bits = 0
					for _, e in events do
						if e[1] <= tick then
							bits = e[2]
						end
					end
					return bits
				end
				local function inWindow(tick: number, list: { any }): boolean
					for _, win in list do
						if tick >= win[1] - 2 and tick <= win[2] + 2 then
							return true
						end
					end
					return false
				end
				local jumpWindows, fireWindows = {}, {}
				for fr = 1, f do
					if fr % 55 == 1 then
						table.insert(jumpWindows, { tickOf(fr), tickOf(fr + 20) })
					end
					if fr % 130 == 5 then
						table.insert(fireWindows, { tickOf(fr), tickOf(fr + 1) })
					end
				end
				local badJump, badFire, held = 0, 0, 0
				for tick = 1, math.min(tickOf(f), Config.RunEscape.RoundSeconds * 60) do
					local bits = bitsAt(tick)
					if bits % 2 == 1 then
						held += 1
						if not inWindow(tick, jumpWindows) then
							badJump += 1
						end
					end
					-- (a tap during the intro is latched until the first tick, as the file always did)
					if tick > 3 and (bits // 2) % 2 == 1 and not inWindow(tick, fireWindows) then
						badFire += 1
					end
				end
				t.equal("the jump bit was never on while the key was up", badJump, 0)
				t.equal("the fire bit was never on outside a tap", badFire, 0)
				t.check("the jump bit was on while the key was down", held >= 100)
				break
			end
			t.loader.uninstall()
		end
		t.check("a seed gave a run that scored", ok)
		t.loader.uninstall()
	end)

	t.test("Run and Escape: after the exit the tab shows tokens plus the time bonus, as Results does", function()
		local w = startRun(2)
		local f = 0
		local moved = false
		while not w.result() and f < 60 * 100 do
			f += 1
			w.frame()
			local s = w.state()
			if s and not moved and s.tick > 120 then
				moved = true
				s.x = w.level.door - 1 -- through the exit on the next ticks (the server replays inputs, so only the tab is compared here)
			end
			if s and s.finishedAt then
				break
			end
		end
		local s = w.state()
		t.check("the exit was reached", s ~= nil and s.finishedAt ~= nil)
		if s and s.finishedAt then
			w.frame()
			local bonus = w.Sim.bonus(s)
			t.check("there is a time bonus", bonus > 0)
			t.equal("the tab shows tokens plus the bonus", w.stats.score, s.points + bonus)
		end
		t.loader.uninstall()
	end)
end
