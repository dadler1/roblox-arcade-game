--!nonstrict
-- A search bot for Fizz Float (tests/specs/fizzfloat.spec, tests/scenarios/fizzfloat.scenario): it taps four times a second (a fair
-- rate, under the cap), then holds and steers towards a plate, and it finds how many taps a plate needs by trying plans on a copy of
-- the state. It proves that every plate can be reached and gives the scenarios a run that scores, as { tick, bits } reports.

local Bot = {}

function Bot.new(Sim: any, C: any)
	local ACTION, LEFT, RIGHT = Sim.ACTION, Sim.LEFT, Sim.RIGHT
	local self = {}

	-- Bits for a launch aimed at plate `k`: `n` taps every 15 ticks, then steer towards the plate. `mode` 1 holds all the way, 2 holds
	-- only while low; `kd` is how hard the steering brakes.
	function self.plan(k: number, n: number, mode: number, kd: number)
		return function(s)
			if s.phase == "shake" then
				return if s.phaseTick % 15 == 0 and s.phaseTick < n * 15 then ACTION else 0
			elseif s.phase ~= "flight" then
				return 0
			end
			local P = s.world.plates[k]
			local want = (P.x - s.x) - s.vx * kd
			local bits = 0
			if want > 3 then
				bits += RIGHT
			elseif want < -3 then
				bits += LEFT
			end
			if mode == 1 or s.y > P.y - C.PlateRise - 40 then
				bits += ACTION
			end
			return bits
		end
	end

	-- Plays the launch at the start of `s` and returns whether it landed on plate `k` (the state is changed).
	function self.tryLaunch(s: any, k: number, n: number, mode: number, kd: number): boolean
		local launch = s.launch
		local p = self.plan(k, n, mode, kd)
		while s.launch == launch and s.phase ~= "score" and not s.done do
			Sim.step(s, p(s))
		end
		return s.eaten[k] == true and s.results[launch] == s.world.plates[k].v
	end

	-- The fewest taps (at four a second) that land on plate `k` from the start of a launch in `s0`, with the mode and braking that did it;
	-- nil if none does. Tried on copies. Under 5 taps (a quarter charge) no plate is in reach.
	function self.findPlan(s0: any, k: number)
		for n = 5, 12 do
			for mode = 1, 2 do
				for _, kd in { 0.35, 0.2, 0.5 } do
					if self.tryLaunch(Sim.clone(s0), k, n, mode, kd) then
						return n, mode, kd
					end
				end
			end
		end
		return nil
	end

	-- A whole run aimed at `targets` (a plate for each launch). Returns the reports the client would send, the ticks it took, the final
	-- state and its score.
	function self.run(seed: number, targets: { number })
		local s = Sim.new(seed)
		local events, last = {}, 0
		local p = function()
			return 0
		end
		local planned = 0
		while not s.done and s.tick < Sim.MaxTicks do
			if s.phase == "shake" and s.launch ~= planned then
				planned = s.launch
				local n, mode, kd = self.findPlan(s, targets[s.launch])
				if n then
					p = self.plan(targets[s.launch], n, mode, kd)
				else
					p = function()
						return 0
					end
				end
			end
			local bits = p(s)
			if bits ~= last then
				last = bits
				table.insert(events, { s.tick + 1, bits })
			end
			Sim.step(s, bits)
		end
		return { events = events, ticks = s.tick, state = s, score = Sim.result(s).score }
	end

	return self
end

return Bot
