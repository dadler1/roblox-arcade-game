--!nonstrict
-- The playtest rig's shared module (R-0054, docs/cards/playtest-rig.md): the pure parts (the seed model, the bot's detectors, the
-- findings format) that tests/specs/rig.spec.luau proves in Lune, and `Rig.run`, the entry the Studio calls use to run a phase of
-- one of the rig's adapters (rig_l5, rig_bot) or of the rehearsal through the kit's phase runner. Installed into
-- ReplicatedStorage.RbxtestKit by scripts/rig/install.luau (Edit datamodel) and served to it by the receiver's /adapter route.
-- No engine global is used outside `Rig.run`, so a Lune spec can load the file.
--
-- In a playtest (Server or Client datamodel):
--   return require(game.ReplicatedStorage.RbxtestKit.rig_common:Clone()).run("bot", "bot_open", "<run id>")
-- Options for a phase (the seeds, the sizes) go in `shared.rbxtest.state.options` before the call; see the adapters.

local Rig = {}

-- The seed model ----------------------------------------------------------------------------------------------------------------

-- xorshift32: the same seed gives the same numbers in Lune and in the engine (no Random.new, whose stream may change).
function Rig.prng(seed: number)
	local state = bit32.band(math.floor(seed) * 2654435761 + 12345, 0xFFFFFFFF)
	if state == 0 then
		state = 0x9E3779B9
	end
	local self = {}
	function self.next(): number -- 0 <= x < 1
		state = bit32.bxor(state, bit32.lshift(state, 13))
		state = bit32.bxor(state, bit32.rshift(state, 17))
		state = bit32.bxor(state, bit32.lshift(state, 5))
		state = bit32.band(state, 0xFFFFFFFF)
		return state / 4294967296
	end
	function self.int(low: number, high: number): number
		return low + math.floor(self.next() * (high - low + 1))
	end
	function self.pick(list: { any }): any
		return list[self.int(1, #list)]
	end
	for _ = 1, 4 do
		self.next() -- the first values of a small seed are alike: skip them
	end
	return self
end

Rig.PROFILES = { "new", "mid", "rich" }
Rig.PROFILE_TICKETS = { new = 20, mid = 300, rich = 3000 }

-- A seed's loop: the start (profile), the stations in order, how long each is played, and the tail (spin, goals, gift, a battle).
-- `games` lists the solo cabinet types the bot may play (the rig adapter passes the game's own list). Pure and deterministic.
function Rig.plan(seed: number, games: { string })
	local rng = Rig.prng(seed)
	local plan = { seed = seed, profile = Rig.PROFILES[(seed - 1) % #Rig.PROFILES + 1], steps = {} }
	plan.tickets = Rig.PROFILE_TICKETS[plan.profile]
	local count = rng.int(2, 3)
	local pool = table.clone(games)
	for _ = 1, count do
		local index = rng.int(1, #pool)
		local game = table.remove(pool, index)
		table.insert(plan.steps, { kind = "play", game = game, seconds = rng.int(3, 7), noise = rng.int(1, 9999) })
		if #pool == 0 then
			break
		end
	end
	if rng.next() < 0.5 then
		table.insert(plan.steps, { kind = "spin", wheel = rng.pick({ "Basic", "Basic", "Epic" }) })
	else
		table.insert(plan.steps, { kind = "spin", wheel = "Basic" })
	end
	table.insert(plan.steps, { kind = "goals" })
	table.insert(plan.steps, { kind = "gift" })
	table.insert(plan.steps, { kind = "menus", names = { "wheels", "shop", "customize", "emotes", "help" } })
	if seed % 2 == 0 then
		table.insert(plan.steps, { kind = "mog" })
	end
	return plan
end

-- Seeds from text: "1-5", "1,3,7", "4".
function Rig.parseSeeds(text: string): { number }
	local out = {}
	for part in string.gmatch(text, "[^,%s]+") do
		local low, high = string.match(part, "^(%d+)%-(%d+)$")
		local single = tonumber(part)
		if low and high then
			for n = tonumber(low) :: number, tonumber(high) :: number do
				table.insert(out, n)
			end
		elseif single then
			table.insert(out, single)
		end
	end
	return out
end

-- The detectors (each returns a list of { kind, severity, detail } or nothing) ---------------------------------------------------

Rig.STUCK_SECONDS = 20
Rig.CENTRE_TOLERANCE = 8 -- px: a window's centre against the screen's, a label's against its button's

-- No progress for STUCK_SECONDS.
function Rig.detectStuck(step: string, lastProgressAt: number, now: number, limit: number?)
	local waited = now - lastProgressAt
	if waited > (limit or Rig.STUCK_SECONDS) then
		return { { kind = "stuck", severity = "major", detail = ("no progress for %.0f s at step %s"):format(waited, step) } }
	end
	return {}
end

-- A player who should be free to move: not seated, alive, can walk. `state` = { seated, health, walkSpeed, platformStand, inGame, expectSeated }
function Rig.detectSoftlock(step: string, state: any)
	local out = {}
	if state.expectSeated == false and state.seated then
		table.insert(out, { kind = "softlock", severity = "blocker", detail = ("still seated after %s"):format(step) })
	end
	if state.expectSeated == false and state.inGame then
		table.insert(out, { kind = "softlock", severity = "blocker", detail = ("InGame stays set after %s"):format(step) })
	end
	if state.expectSeated == true and not state.seated then
		table.insert(out, { kind = "softlock", severity = "major", detail = ("not seated at step %s"):format(step) })
	end
	if (state.health or 1) <= 0 or (state.walkSpeed or 16) <= 0 or state.platformStand then
		table.insert(out, {
			kind = "softlock",
			severity = "blocker",
			detail = ("the character cannot move after %s (health %s, WalkSpeed %s)"):format(step, tostring(state.health), tostring(state.walkSpeed)),
		})
	end
	return out
end

-- A visible window with nothing to read or see. panel = { name, w, h, texts, images, buttons }: how many visible, non-empty
-- TextLabels/TextButtons, how many visible ImageLabels, how many visible buttons inside it.
function Rig.detectEmptyPanel(panel: any)
	if panel.w < 120 or panel.h < 50 then -- a banner is about 440 x 75: the first Studio run's empty banner was under the old 80 px floor
		return {}
	end
	if (panel.texts or 0) == 0 and (panel.images or 0) == 0 then
		return { { kind = "empty-panel", severity = "major", detail = ("%s (%dx%d) has no text and no image"):format(panel.name, panel.w, panel.h) } }
	end
	if (panel.texts or 0) + (panel.images or 0) + (panel.buttons or 0) <= 1 and panel.w * panel.h > 40000 then
		return { { kind = "empty-panel", severity = "minor", detail = ("%s (%dx%d) shows one element in a large panel"):format(panel.name, panel.w, panel.h) } }
	end
	return {}
end

-- Off-centre by the numbers. rects = { { name, kind = "window"|"label", cx, cy, w, h, parentCx, parentCy } } in screen px;
-- a window is checked horizontally against `viewport.x / 2`, a label (text in its button) in both directions against its parent.
function Rig.detectOffCentre(rects: { any }, viewport: { x: number, y: number }, tolerance: number?)
	local tol = tolerance or Rig.CENTRE_TOLERANCE
	local out = {}
	for _, r in rects do
		if r.kind == "window" then
			local off = r.cx - viewport.x / 2
			if math.abs(off) > tol then
				table.insert(out, {
					kind = "off-centre",
					severity = "major",
					detail = ("window %s is %.0f px %s of the screen's centre"):format(r.name, math.abs(off), if off < 0 then "left" else "right"),
				})
			end
		elseif r.kind == "label" and r.parentCx then
			local dx, dy = r.cx - r.parentCx, r.cy - r.parentCy
			if math.abs(dx) > tol or math.abs(dy) > tol then
				table.insert(out, {
					kind = "off-centre",
					severity = "minor",
					detail = ("label %s is %.0f px across and %.0f px down from the centre of its parent"):format(r.name, dx, dy),
				})
			end
		end
	end
	return out
end

-- Console lines that are not on the allowlist; `entries` = { { message, kind } }, `classify` the kit's Console.classify.
function Rig.detectConsole(entries: { any }, allowlist: { any }, classify: (any, any) -> any)
	local verdict = classify(entries, allowlist)
	local out = {}
	for _, e in verdict.unlisted or {} do
		table.insert(
			out,
			{ kind = "console", severity = if e.kind == "Error" then "major" else "minor", detail = (e.kind .. ": " .. tostring(e.message)):sub(1, 220) }
		)
	end
	return out
end

-- Findings ----------------------------------------------------------------------------------------------------------------------

-- One finding as a report row (the kit's { id, ok, detail, numbers } plus the fields the bot report reads).
function Rig.finding(seed: number, n: number, found: any, step: string, shot: any?)
	return {
		id = ("bot-%d-%d"):format(seed, n),
		ok = false,
		detail = ("%s %s [%s]: %s"):format(found.severity, found.kind, step, found.detail),
		numbers = {},
		seed = seed,
		step = step,
		kind = found.kind,
		severity = found.severity,
		shot = shot,
	}
end

-- The seeds' summary rows: one per seed, ok when it ran to its end with no finding above "minor"... plus `crashed` for an error.
function Rig.seedRow(seed: number, plan: any, findings: number, steps: number, seconds: number, crashed: string?)
	return {
		id = ("bot-seed-%d"):format(seed),
		ok = crashed == nil,
		detail = ("seed %d profile %s, %d steps, %d findings, %.0f s%s"):format(
			seed,
			plan.profile,
			steps,
			findings,
			seconds,
			if crashed then (", CRASHED: " .. crashed) else ""
		),
		numbers = { seed = seed, steps = steps, findings = findings, seconds = seconds },
	}
end

-- The bot report from a run's rows: { crashes, findings by kind, text }. Pure; scripts/rig/run.py renders the same layout.
function Rig.summarize(rows: { any })
	local seeds, findings, crashes = 0, {}, 0
	local byKind = {}
	for _, r in rows do
		if string.find(r.id, "^bot%-seed%-") then
			seeds += 1
			if not r.ok then
				crashes += 1
			end
		elseif r.kind then
			table.insert(findings, r)
			byKind[r.kind] = (byKind[r.kind] or 0) + 1
		end
	end
	return { seeds = seeds, crashes = crashes, findings = #findings, byKind = byKind }
end

-- Phase entry (Studio only) --------------------------------------------------------------------------------------------------------

-- Runs one phase of an adapter ("rehearsal", "l5" or "bot") through the kit's phase runner. The bootstrap's `rt.adapter()` is
-- replaced for the call, so the rehearsal's own phases keep working unchanged.
--
-- The playtest datamodels cannot use HTTP in this Studio setup (the Assistant HTTP permissions are not configured there, 2026-11-17: only
-- Edit may call the receiver), so no phase can post its part. `rt.post` is wrapped: every part is kept in `rt.state.parts`, and the
-- text this function returns ends with one `PART <run> <part> <json>` line per part filed since the last call. The session saves the
-- answer to a file and `python scripts/rig/run.py ingest <file>` files the parts exactly as the receiver would have.
function Rig.run(suite: string, phase: string, runId: string?, options: any?)
	local kit = game:GetService("ReplicatedStorage"):WaitForChild("RbxtestKit")
	local boot = require(kit.bootstrap:Clone())
	local rt = shared.rbxtest
	rt.state.options = options or rt.state.options or {}
	local names = { rehearsal = "rehearsal", l5 = "rig_l5", bot = "rig_bot" }
	local module = names[suite]
	assert(module, "unknown suite " .. tostring(suite))
	rt.adapter = function()
		return require(kit:FindFirstChild(module):Clone())
	end
	local original = rt.post
	rt.post = function(run, part, value)
		local ok, message = original(run, part, value)
		rt.state.parts = rt.state.parts or {}
		rt.state.parts[part] = { run = run, body = rt.json.encode(value) }
		return ok, message
	end
	local text = boot(phase, runId)
	local lines = { text }
	for part, entry in rt.state.parts or {} do
		-- The kit's phase runner already ends a playtest answer with the PART line of its own part; add one only when it did not.
		if not string.find(text, ("PART %s %s "):format(entry.run, part), 1, true) then
			table.insert(lines, ("PART %s %s %s"):format(entry.run, part, entry.body))
		end
	end
	rt.state.parts = {}
	return table.concat(lines, "\n")
end

return Rig
