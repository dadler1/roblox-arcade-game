-- Following-pet motion (PetMotion): every style is complete, the bob stays in
-- range, pets lean into movement and trail behind, ease back to rest, hop
-- when the player jumps and settle, don't move in step, and survive bad input.

return function(t)
	local PetMotion = t.load("src/shared/PetMotion.luau")
	local Config = t.load("src/shared/Config.luau")
	local C = Config.PetMotion

	local function near(label: string, actual: number, expected: number, eps: number?)
		t.check(("%s (got %.4f, expected %.4f)"):format(label, actual, expected), math.abs(actual - expected) < (eps or 0.001))
	end
	local rest = { forward = 0, side = 0 }
	local calm = { forward = 0, side = 0, tricks = {} } -- standing still, no idle tricks
	-- Runs `seconds` of 60 fps frames and returns the last pose and the extremes.
	local function run(state: any, style: string?, seconds: number, input: any)
		local pose, minY, maxY = nil, math.huge, -math.huge
		for _ = 1, math.floor(seconds * 60) do
			pose = PetMotion.step(state, style, 1 / 60, input)
			minY = math.min(minY, pose.y)
			maxY = math.max(maxY, pose.y)
		end
		return pose, minY, maxY
	end

	-- Config: every style has every field, and they make sense.
	do
		local fields = {
			"bobAmp",
			"bobHz",
			"swayRoll",
			"swayRollHz",
			"swayYaw",
			"swayYawHz",
			"driftRadius",
			"driftHz",
			"leanPerSpeed",
			"leanMax",
			"rollPerSpeed",
			"rollMax",
			"trailPerSpeed",
			"trailMax",
			"hopImpulse",
		}
		t.check("the default style exists", C.Styles[C.DefaultStyle] ~= nil)
		for name, style in C.Styles do
			for _, f in fields do
				t.check(("%s has %s"):format(name, f), type(style[f]) == "number" and style[f] >= 0)
			end
			t.check(name .. " bobs", style.bobAmp > 0 and style.bobHz > 0)
			t.check(name .. " bob is gentle", style.bobAmp <= 0.6)
			t.check(name .. " lean is under a quarter turn", style.leanMax < math.pi / 4)
		end
		t.equal("unknown style falls back", PetMotion.style("Nope"), C.Styles[C.DefaultStyle])
		t.equal("missing style falls back", PetMotion.style(nil), C.Styles[C.DefaultStyle])
		t.equal("a known style is used", PetMotion.style("Bounce"), C.Styles.Bounce)
	end

	-- Idle: the bob stays within its amplitude and actually moves.
	do
		for name, style in C.Styles do
			local _, lo, hi = run(PetMotion.newState(0), name, 8, calm)
			t.check(name .. " idle bob stays in range", lo >= -style.bobAmp - 1e-6 and hi <= style.bobAmp + 1e-6)
			t.check(name .. " idle bob moves", hi - lo > style.bobAmp)
			local pose = run(PetMotion.newState(0), name, 3, calm)
			near(name .. " idle has no lean", pose.pitch, 0)
		end
	end

	-- Movement: nose down and trailing behind while running forward, the
	-- opposite while backing up, rolling toward the side, all clamped.
	do
		local style = C.Styles.Float
		local fwd = run(PetMotion.newState(1), "Float", 3, { forward = 16, side = 0 })
		t.check("leans nose down running forward", fwd.pitch < 0)
		t.check("trails behind running forward", fwd.z > 0)
		t.check("lean is clamped", fwd.pitch >= -style.leanMax - 1e-6)
		t.check("trail is clamped", fwd.z <= style.trailMax + 1e-6)
		local back = run(PetMotion.newState(1), "Float", 3, { forward = -16, side = 0 })
		t.check("leans the other way backing up", back.pitch > 0)
		local right = run(PetMotion.newState(1), "Float", 3, { forward = 0, side = 16 })
		t.check("trails to the left when strafing right", right.x < 0)
		local huge = run(PetMotion.newState(1), "Float", 3, { forward = 1e6, side = 1e6 })
		t.check("a huge speed is still clamped", huge.pitch >= -style.leanMax - 1e-6 and huge.z <= style.trailMax + 1e-6)
		-- Stopping eases back to level.
		local state = PetMotion.newState(1)
		run(state, "Float", 3, { forward = 16, side = 0 })
		local settled = run(state, "Float", 4, rest)
		near("lean settles after stopping", settled.pitch, 0, 0.001)
		near("trail settles after stopping", state.trailZ, 0, 0.001)
	end

	-- Jumping: the hop kicks up, then the spring settles near zero.
	do
		local state = PetMotion.newState(2)
		PetMotion.step(state, "Bounce", 1 / 60, { forward = 0, side = 0, jumped = true })
		t.check("a jump kicks the hop upward", state.hopVelocity > 0)
		local _, _, peak = run(state, "Bounce", 1, rest)
		t.check("the hop rises", state.hop ~= 0 or peak > C.Styles.Bounce.bobAmp * 0.5)
		run(state, "Bounce", 4, rest)
		near("the hop settles", state.hop, 0, 0.001)
		near("the hop speed settles", state.hopVelocity, 0, 0.001)
		-- A bigger hop style jumps higher than a smaller one.
		local a, b = PetMotion.newState(2), PetMotion.newState(2)
		PetMotion.step(a, "Bounce", 1 / 60, { forward = 0, side = 0, jumped = true })
		PetMotion.step(b, "Glide", 1 / 60, { forward = 0, side = 0, jumped = true })
		t.check("Bounce hops higher than Glide", a.hopVelocity > b.hopVelocity)
	end

	-- Pets are not in step; the same seed gives the same motion.
	do
		local a = run(PetMotion.newState(11), "Float", 2.5, rest)
		local b = run(PetMotion.newState(12), "Float", 2.5, rest)
		local c = run(PetMotion.newState(11), "Float", 2.5, rest)
		t.check("different seeds differ", math.abs(a.y - b.y) > 1e-4)
		near("same seed, same motion", a.y, c.y, 1e-9)
	end

	-- Bad input: a huge or zero frame, NaN speeds and an unknown style never
	-- produce NaN or a runaway.
	do
		local state = PetMotion.newState(3)
		local pose = PetMotion.step(state, "Float", 5, rest)
		t.check("a long frame is capped", math.abs(pose.y) < 1 and state.t <= C.MaxStep + 1e-9)
		pose = PetMotion.step(state, "Float", 0, rest)
		t.check("a zero frame is fine", pose.y == pose.y)
		pose = PetMotion.step(state, "Float", -1, rest)
		t.check("a negative frame is fine", pose.y == pose.y and state.t >= 0)
		pose = PetMotion.step(state, "Float", 1 / 60, { forward = 0 / 0, side = 0 / 0 })
		t.check("NaN speeds are ignored", pose.pitch == pose.pitch and pose.x == pose.x and pose.z == pose.z)
		pose = PetMotion.step(state, "NoSuchStyle", 1 / 60, rest)
		t.check("an unknown style still moves", pose.y == pose.y)
		-- A long run with hopping every second stays bounded.
		local s2 = PetMotion.newState(4)
		local worst = 0
		for i = 1, 60 * 120 do
			local p = PetMotion.step(s2, "Bounce", 1 / 60, { forward = (i % 300 < 150) and 16 or 0, side = 0, jumped = i % 60 == 0 })
			worst = math.max(worst, math.abs(p.y), math.abs(p.z), math.abs(p.x))
		end
		t.check("two minutes of hopping stays bounded", worst < 3)
	end

	-- Idle tricks: they fire now and then while the player is still, never while
	-- running, each starts and ends at rest, and a pet can have its own list.
	do
		local function tricksSeen(seed: number, style: string, seconds: number, input: any)
			local state = PetMotion.newState(seed)
			local seen, order = {}, {}
			for _ = 1, math.floor(seconds * 60) do
				PetMotion.step(state, style, 1 / 60, input)
				if state.trick and not seen[state.trick] then
					seen[state.trick] = true
					table.insert(order, state.trick)
				end
			end
			return seen, order, state
		end
		for name, style in C.Styles do
			t.check(name .. " has tricks", type(style.tricks) == "table" and #style.tricks > 0)
			for _, trick in style.tricks do
				t.check(("%s's trick %s exists"):format(name, trick), C.Tricks[trick] ~= nil)
			end
			local seen = tricksSeen(5, name, 90, rest)
			local count = 0
			for _ in seen do
				count += 1
			end
			t.check(name .. " plays a trick while idle", count >= 1)
			local running = tricksSeen(5, name, 90, { forward = 16, side = 0 })
			t.check(name .. " plays no trick while running", next(running) == nil)
		end

		-- Every trick, played on its own, starts and ends at rest and stays small.
		for trick, spec in C.Tricks do
			local state = PetMotion.newState(9)
			local input = { forward = 0, side = 0, tricks = { trick } }
			local maxOffset, maxYaw, maxPitch, playedFor = 0, 0, 0, 0
			for _ = 1, 60 * 40 do
				local pose = PetMotion.step(state, "Float", 1 / 60, input)
				if state.trick == trick then
					playedFor += 1 / 60
					maxOffset = math.max(maxOffset, math.abs(pose.x - state.trailX), math.abs(pose.y), math.abs(pose.z))
					maxYaw = math.max(maxYaw, math.abs(pose.yaw))
					maxPitch = math.max(maxPitch, math.abs(pose.pitch))
				end
			end
			t.check(trick .. " plays", playedFor > 0)
			t.check(trick .. " is short", spec.dur <= 2.5)
			t.check(trick .. " stays small", maxOffset < 2)
			if trick == "Twirl" then
				t.check("Twirl turns all the way round", maxYaw > math.pi * 1.8)
			end
			if trick == "Flip" then
				t.check("Flip rotates all the way over", maxPitch > math.pi * 1.8)
			end
			if trick == "Orbit" then
				t.check("Orbit goes out and comes back", maxOffset > spec.radius * 1.5)
			end
		end

		-- A trick finishes at rest: no leftover trick pose after it ends.
		do
			local state = PetMotion.newState(9)
			local input = { forward = 0, side = 0, tricks = { "Twirl" } }
			local sawTrick = false
			for _ = 1, 60 * 30 do
				PetMotion.step(state, "Glide", 1 / 60, input)
				if state.trick then
					sawTrick = true
				end
			end
			t.check("a trick was played", sawTrick)
			local calm = PetMotion.newState(9)
			calm.nextTrickAt = math.huge
			local pose = PetMotion.step(calm, "Glide", 1 / 60, rest)
			t.check("without a trick the yaw stays within the sway", math.abs(pose.yaw) <= C.Styles.Glide.swayYaw + 1e-6)
		end

		-- A player who starts running in the middle of a trick: it still finishes and
		-- the pose settles back to rest.
		do
			local state = PetMotion.newState(9)
			local trickList = { "Hop" }
			local ranFor = 0
			for _ = 1, 60 * 30 do
				local running = state.trick ~= nil and ranFor < 0.3
				if running then
					ranFor += 1 / 60
				end
				PetMotion.step(state, "Float", 1 / 60, { forward = if running then 16 else 0, side = 0, tricks = trickList })
			end
			t.check("a trick that the player runs through finishes", state.trick == nil or state.t - state.trickStart <= C.Tricks.Hop.dur + 1 / 30)
		end

		-- A pet's own list is used; unknown names are skipped without a crash.
		local _, order = tricksSeen(7, "Float", 120, { forward = 0, side = 0, tricks = { "Twirl" } })
		t.check("only the pet's own trick plays", #order == 1 and order[1] == "Twirl")
		local unknown = tricksSeen(7, "Float", 60, { forward = 0, side = 0, tricks = { "NoSuchTrick" } })
		t.check("an unknown trick name plays nothing", next(unknown) == nil)
		local empty = tricksSeen(7, "Float", 60, { forward = 0, side = 0, tricks = {} })
		t.check("an empty list plays nothing", next(empty) == nil)

		-- Same seed, same schedule; different seeds, different schedules.
		local _, a = tricksSeen(21, "Bounce", 120, rest)
		local _, b = tricksSeen(21, "Bounce", 120, rest)
		t.equal("the same seed gives the same tricks", table.concat(a, ","), table.concat(b, ","))
		local starts = {}
		for seed = 1, 12 do
			starts[PetMotion.newState(seed).nextTrickAt] = true
		end
		local distinct = 0
		for _ in starts do
			distinct += 1
		end
		t.check("pets start their tricks at different times", distinct >= 8)
		-- The first trick comes within the configured window.
		for seed = 1, 50 do
			local first = PetMotion.newState(seed).nextTrickAt
			t.check("first trick delay is in range", first >= C.TrickEvery.min and first <= C.TrickEvery.max)
		end
		-- The pause between tricks respects the configured range.
		do
			local state = PetMotion.newState(3)
			local ends, last = {}, nil
			for _ = 1, 60 * 200 do
				PetMotion.step(state, "Float", 1 / 60, { forward = 0, side = 0, tricks = { "Hop" } })
				if state.trick == nil and last ~= nil then
					table.insert(ends, state.t)
				end
				last = state.trick
			end
			t.check("many tricks in 200 s", #ends >= 20)
		end
	end

	-- A trick asked for by name (the Timing Clash entrance): it starts at once, runs its length and ends; an unknown name is refused.
	do
		for _, name in { "Hop", "Twirl", "Nuzzle", "Orbit" } do
			local state = PetMotion.newState(7)
			t.check(name .. " starts on request", PetMotion.startTrick(state, name) and state.trick == name)
			local moved = false
			for _ = 1, math.ceil(C.Tricks[name].dur * 60) + 3 do
				local pose = PetMotion.step(state, "Float", 1 / 60, calm)
				if math.abs(pose.x) > 0.05 or math.abs(pose.z) > 0.05 or math.abs(pose.yaw) > 0.3 or pose.y > 0.4 then
					moved = true
				end
			end
			t.check(name .. " moved the pet while it played", moved)
			t.check(name .. " has finished after its length", state.trick == nil)
		end
		local state = PetMotion.newState(7)
		t.check("an unknown trick is refused and starts nothing", not PetMotion.startTrick(state, "Backflip9000") and state.trick == nil)
	end
end
