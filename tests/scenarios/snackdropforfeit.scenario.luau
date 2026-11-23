--!nonstrict
-- Scenario: leaving Snack Drop mid-round (card a5a6c5). The Leave tap sends a forfeit; the server finishes the run at once. The
-- movement the client had not sent yet must travel WITH the forfeit, or the server replays the last quarter second as standing
-- still and the player loses a catch. This runs the real StationService and Snack Drop module on the virtual clock: a bot walks
-- to the first snack and arrives just as it lands; the catch counts only if the last samples reach the server before it finishes.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local V2 = roblox.Vector2
local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("stations", "security", "replay")

	local function boot(w)
		Game.start(w, { "Analytics", "DataService", "StationService", "BoardService", "QuestService" })
		return Game.config(w)
	end

	-- What the server's replay makes of a path: catches and stuns when it is replayed with the shared sim.
	local function replay(Sim, C, schedule, samples, upTo: number)
		local times, points = { 0 }, { V2.new(0, C.StartZ) }
		for _, s in samples do
			if s[1] <= upTo then
				table.insert(times, s[1])
				table.insert(points, V2.new(s[2], s[3]))
			end
		end
		local evaluator = Sim.evaluator(schedule, function(time)
			if time <= times[1] then
				return points[1]
			end
			for i = 2, #times do
				if time <= times[i] then
					local a = (time - times[i - 1]) / math.max(times[i] - times[i - 1], 1e-6)
					return points[i - 1]:Lerp(points[i], a)
				end
			end
			return points[#points]
		end)
		evaluator:advance(upTo)
		return evaluator.result
	end

	-- A path that arrives at a snack exactly as it lands. It is kept only if the whole path catches a snack with no stun and the
	-- path cut 0.3 s earlier (what a bare forfeit leaves the server with) catches nothing. Returns the samples, or nil.
	local function plan(Sim, C, schedule)
		local from = V2.new(0, C.StartZ)
		for _, s in schedule.snacks do
			local land = Sim.landTime(s.t, s.speed)
			local to = V2.new(s.x, s.z)
			local d = (to - from).Magnitude
			local moveSeconds = d / C.PlayerSpeed
			if d >= 4.5 and moveSeconds + 0.5 <= land and land < 25 then
				local startMoving = land - moveSeconds
				local samples = {}
				for i = 1, math.ceil((land + 0.05) / 0.1) do
					local time = i * 0.1
					local travelled = math.min(d, C.PlayerSpeed * math.max(0, time - startMoving))
					local at = from + (to - from).Unit * travelled
					table.insert(samples, { time, at.X, at.Y })
				end
				local endTime = samples[#samples][1]
				local full = replay(Sim, C, schedule, samples, endTime)
				local cut = replay(Sim, C, schedule, samples, endTime - 0.3)
				if full.caught >= 1 and full.stuns == 0 then
					-- the bare forfeit: the server holds the last accepted point to the end time
					local held = {}
					for _, p in samples do
						if p[1] <= endTime - 0.3 then
							table.insert(held, p)
						end
					end
					table.insert(held, { endTime, held[#held][2], held[#held][3] })
					local bare = replay(Sim, C, schedule, held, endTime)
					if bare.caught == 0 and cut.caught == 0 then
						return samples
					end
				end
			end
		end
		return nil
	end

	local function scoreOf(result): number
		return if result and result.best then result.best.score else 0
	end

	-- Plays one round for `name` and leaves at the end of the path. With `flush` the last samples ride with the forfeit, as the
	-- client now sends them; without it the server only gets the forfeit. Returns the match result.
	local function leaveAfterPath(w, Config, station, name: string, userId: number, flush: boolean)
		local Sim = w:require("src/shared/Sim/SnackDrop.luau")
		local C = Config.SnackDrop
		math.randomseed(77) -- the server picks the round's seed with math.random; a fixed one keeps the bot's path the same in every run
		local player = Game.join(w, name, { userId = userId })
		Game.sit(w, player, station, 1)
		local state = w:lastEvent(player, "MatchState")
		w:expect(name .. ": the match sent its seed", state ~= nil and type(state.args[2]) == "table" and type(state.args[2].seed) == "number")
		local samples = plan(Sim, C, Sim.schedule(state.args[2].seed))
		w:expect(name .. ": a path that catches a snack only with its last samples exists", samples ~= nil)
		if not samples then
			return nil
		end
		local endTime = samples[#samples][1]
		-- The client sent everything up to 0.3 s ago; the rest is still pending when the player taps Leave.
		local sent, pending = {}, {}
		for _, s in samples do
			table.insert(if s[1] <= endTime - 0.3 then sent else pending, s)
		end
		w:advance(C.IntroSeconds + endTime)
		Game.move(w, player, { samples = sent })
		local payload = { forfeit = true }
		if flush then
			payload.samples = pending
		end
		Game.move(w, player, payload)
		w:advance(0)
		return Game.lastResult(w, player)
	end

	scenario(t, "samples sent with the forfeit count; without them the last catch is lost", { isStudio = true }, function(w)
		local Config = boot(w)
		local withFlush = leaveAfterPath(w, Config, Game.station(w, "SnackDrop", "SnackDrop_1"), "Ann", 1, true)
		local without = leaveAfterPath(w, Config, Game.station(w, "SnackDrop", "SnackDrop_2"), "Bea", 2, false)
		w:expect("both got a result", withFlush ~= nil and without ~= nil)
		if not (withFlush and without) then
			return
		end
		w:expect("the forfeit with its samples caught the snack", scoreOf(withFlush) >= Config.SnackDrop.SnackPoints)
		w:expect("a bare forfeit lost it (this is why the client must flush)", scoreOf(without) < scoreOf(withFlush))
		w:expect("no handler raised", #w.scheduler.errors == 0)
	end)

	scenario(t, "a forfeit that carries forged samples ends the round cleanly", { isStudio = true }, function(w)
		local Config = boot(w)
		local station = Game.station(w, "SnackDrop", "SnackDrop_1")
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.sit(w, ann, station, 1)
		w:advance(Config.SnackDrop.IntroSeconds + 5)
		-- A teleport and a future time inside the forfeit are held to the same limits as in any batch.
		Game.move(w, ann, { forfeit = true, samples = { { 4.9, 18, -11 }, { 400, 0, 0 }, { 5, 0 / 0, 0 } } })
		w:advance(0)
		local result = Game.lastResult(w, ann)
		w:expect("the round ended with a result", result ~= nil)
		w:expect("no handler raised", #w.scheduler.errors == 0)
	end)

	-- The client wiring cannot run here (no engine), so the source is checked: the Leave callback in Main must take the game's
	-- pending samples and send them in the forfeit, and Snack Drop must offer them.
	t.test("the Leave callback sends the pending samples with the forfeit", function()
		local main = fs.readFile("src/client/Main.client.luau")
		local game = fs.readFile("src/client/Games/SnackDrop.luau")
		t.check("Main asks the game for its pending samples", string.find(main, "takePending", 1, true) ~= nil)
		t.check("Main puts them in the forfeit message", string.find(main, "payload.samples = pending", 1, true) ~= nil)
		t.check("Snack Drop offers takePending", string.find(game, "takePending = function", 1, true) ~= nil)
	end)
end
