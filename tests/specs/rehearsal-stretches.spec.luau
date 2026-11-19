--!nonstrict
-- The rehearsal's phase plan (tests/adapters/rehearsal.luau, Adapter.stretches): the run is split into stretches that each fit a 5 minute
-- Studio lock, mog_beats waits less than the call tool's 60 s and always files a row (a FAIL with the reason when the battle has not
-- reached its last beat), and a phase that left no part gets a FAIL row at finish. Pure logic; the engine run is the verifier's.

local fs = require("@lune/fs")
local process = require("@lune/process")

local Audit = require("../../tools/rbxtest/studio/audit")
local Core = require("../../tools/rbxtest/studio/rehearsal_core")
local Rehearsal = require("../adapters/rehearsal")

-- A beat line as the client logs it: { name, at, planned, offsetMs } captured as strings.
local function beat(name: string, planned: number, ms: number): { string }
	return { name, tostring(planned + ms / 1000), tostring(planned), ("%+d"):format(ms) }
end

local function battle(offsets: { number }?, last: string?): { { string } }
	local names =
		{ "warp", "establish", "introA", "introB", "pickSetup", "pick", "suspense", "reveal", "clash", "reaction", "reactionWash", "reset", "cannon", "winner" }
	local out = {}
	for i, name in names do
		table.insert(out, beat(name, 100 + i * 2, if offsets then offsets[i] or 0 else 12))
		if name == last then
			break
		end
	end
	return out
end

return function(t)
	t.tag("meta", "L3")

	t.test("every stretch fits the 5 minute lock with a margin", function()
		t.check("there are stretches", #Rehearsal.stretches >= 4)
		for _, stretch in Rehearsal.stretches do
			local estimate = Rehearsal.estimateSeconds(stretch)
			t.check(
				("%s: %d s estimated, at most %d"):format(stretch.id, estimate, Rehearsal.stretchLimitSeconds - Rehearsal.stretchMarginSeconds),
				estimate <= Rehearsal.stretchLimitSeconds - Rehearsal.stretchMarginSeconds
			)
		end
	end)

	t.test("every stretch is a prepare .. restore, finish bracket around a playtest and the phases are real", function()
		for _, stretch in Rehearsal.stretches do
			local steps = stretch.steps
			t.equal(stretch.id .. " starts with prepare", steps[1], "prepare")
			t.equal(stretch.id .. " plays after prepare", steps[2], "@start_play")
			t.equal(stretch.id .. " boots first in the playtest", steps[3], "boot")
			t.equal(stretch.id .. " ends with finish", steps[#steps], "finish")
			t.equal(stretch.id .. " restores before finish", steps[#steps - 1], "restore")
			t.equal(stretch.id .. " stops play before restore", steps[#steps - 2], "@stop_play")
			t.equal(stretch.id .. " attaches the client console right after boot", steps[4], "client_attach")
			t.check(stretch.id .. " names its signature phase next", steps[5] == stretch.signature)
			local firstClient
			for i, step in steps do
				local phase = Rehearsal.phases[step]
				if phase and phase.datamodel == "Client" and firstClient == nil then
					firstClient = step
				end
			end
			t.equal(stretch.id .. " the first client phase is client_attach (the console window starts at the stretch's start)", firstClient, "client_attach")
			for _, step in steps do
				local isPlay = step == "@start_play" or step == "@stop_play"
				t.check(stretch.id .. " step " .. step .. " exists", isPlay or Rehearsal.phases[step] ~= nil)
				t.check(stretch.id .. " step " .. step .. " has a time", Rehearsal.phaseSeconds[step] ~= nil)
			end
		end
	end)

	t.test("every phase of the adapter is in a stretch", function()
		local planned = {}
		for _, stretch in Rehearsal.stretches do
			for _, step in stretch.steps do
				planned[step] = true
			end
		end
		for id in Rehearsal.phases do
			t.check(id .. " is planned", planned[id] == true)
		end
	end)

	t.test("the mog phases run in order in one stretch: start, checks while it runs, beats, return", function()
		local mog
		for _, stretch in Rehearsal.stretches do
			if stretch.id == "mog" then
				mog = stretch
			end
		end
		t.check("a mog stretch exists", mog ~= nil)
		local at = {}
		for i, step in mog.steps do
			at[step] = i
		end
		t.equal("aura_checks follows mog_start", at.aura_checks, at.mog_start + 1)
		t.equal("mog_beats follows aura_checks", at.mog_beats, at.aura_checks + 1)
		t.equal("aura_return follows mog_beats", at.aura_return, at.mog_beats + 1)
		t.check("the tournament is not in the mog stretch", at.tournament_start == nil)
	end)

	t.test("no phase waits as long as the call tool allows", function()
		local expect = Rehearsal.expect
		t.check("mog_beats waits under 60 s", expect.beatWaitSeconds < 60)
		t.check("tournament_wait waits under 60 s", expect.tournamentSeconds < 60)
		t.check("the plan books mog_beats for its whole wait", Rehearsal.phaseSeconds.mog_beats >= expect.beatWaitSeconds)
		t.check("the winner moment is a final beat, the Final panel waits for Done so no end beat has to come", expect.beatFinal.winner == true)
	end)

	t.test("mog_beats: a battle that reached its last beat within 25 ms passes", function()
		local ok, detail, numbers = Rehearsal.beatsVerdict(battle(), 20)
		t.check("ok", ok)
		t.equal("beats", numbers.beats, 14)
		t.equal("worst", numbers.worstMs, 12)
		t.check("the detail lists the beats", detail:find("14 beats", 1, true) ~= nil and detail:find("winner", 1, true) ~= nil)
	end)

	t.test("mog_beats: a beat over the tolerance fails with the offsets", function()
		local offsets = {}
		offsets[9] = 33
		local ok, detail, numbers = Rehearsal.beatsVerdict(battle(offsets), 20)
		t.check("not ok", not ok)
		t.equal("worst", numbers.worstMs, 33)
		t.check("the late beat is named", detail:find("clash +33", 1, true) ~= nil)
		t.check("it is not reported as pending", numbers.pending == nil)
	end)

	t.test("mog_beats: a battle still running is a FAIL row with the reason, not silence", function()
		local ok, detail, numbers = Rehearsal.beatsVerdict(battle(nil, "cannon"), 45)
		t.check("not ok", not ok)
		t.equal("pending", numbers.pending, 1)
		t.check("it says it is still running", detail:find("still running after 45 s", 1, true) ~= nil)
		t.check("it names the last beat", detail:find("last 'cannon'", 1, true) ~= nil)
		t.check("it says to call again and why", detail:find("call mog_beats again", 1, true) ~= nil and detail:find("60 s", 1, true) ~= nil)
	end)

	t.test("mog_beats: no beat line at all is a FAIL row with the reason", function()
		local ok, detail, numbers = Rehearsal.beatsVerdict({}, 45)
		t.check("not ok", not ok)
		t.equal("pending", numbers.pending, 1)
		t.check("it says no beat line was seen", detail:find("no [MogCutscene] beat line", 1, true) ~= nil)
	end)

	t.test("mog_beats: an earlier battle's beats do not count (a rematch or an earlier mog restarts the planned times)", function()
		local early = battle()
		local run = battle(nil, "pick")
		local both = {}
		for _, b in early do
			table.insert(both, b)
		end
		for _, b in run do
			table.insert(both, b)
		end
		local last = Rehearsal.lastBeatRun(both)
		t.equal("only the second run", #last, #run)
		t.equal("it starts at warp", last[1][1], "warp")
		local ok, detail = Rehearsal.beatsVerdict(both, 30)
		t.check("the second run is still running, so FAIL pending", not ok and detail:find("still running", 1, true) ~= nil)
	end)

	t.test("mog_beats: the older end and exit beats still count as final", function()
		local beats = battle(nil, "cannon")
		table.insert(beats, beat("end", 140, 10))
		local ok = Rehearsal.beatsVerdict(beats, 30)
		t.check("a run ending with end passes", ok)
	end)

	t.test("finish: a phase of the run's stretch with no part is a FAIL row", function()
		local filed = { "prepare", "boot", "client_attach", "mog_start", "aura_checks", "aura_return", "server_console", "client_console", "restore" }
		local rows = Rehearsal.missingRows(filed)
		t.equal("one row", #rows, 1)
		t.equal("the row is mog_beats", rows[1].id, "mog_beats")
		t.check("it is a FAIL", rows[1].ok == false)
		t.check("it says what happened", rows[1].detail:find("mog_beats", 1, true) ~= nil and rows[1].detail:find("timed out", 1, true) ~= nil)
	end)

	t.test("finish: a complete stretch has no missing rows, and an unrecognised run is left alone", function()
		for _, stretch in Rehearsal.stretches do
			local filed = {}
			for _, step in stretch.steps do
				if string.sub(step, 1, 1) ~= "@" and step ~= "finish" then
					table.insert(filed, step)
				end
			end
			t.equal(stretch.id .. " complete", #Rehearsal.missingRows(filed), 0)
		end
		t.equal("a stretch's own phases are listed once, without the shared steps", #Rehearsal.ownPhases(Rehearsal.stretches[3]), 4)
	end)

	t.test("finish: missing rows use the headline row of the phase", function()
		local rows = Rehearsal.missingRows({ "prepare", "boot", "mog_start" })
		local ids = {}
		for _, row in rows do
			ids[row.id] = true
		end
		t.check("mog_beats", ids.mog_beats == true)
		t.check("aura_return is the mog_return row", ids.mog_return == true)
		t.check("the consoles keep their row ids", ids.console_server == true and ids.console_client == true)
		local world = Rehearsal.missingRows({ "prepare", "boot", "world" })
		local worldIds = {}
		for _, row in world do
			worldIds[row.id] = true
		end
		t.check("a phase without a headline row is <phase>/missing", worldIds["stations/missing"] == true and worldIds["client_world/missing"] == true)
	end)

	t.test("the skill lists the stretches and the receiver reports the phases filed", function()
		local skill = fs.readFile(".claude/skills/studio-rehearsal/SKILL.md")
		for i, stretch in Rehearsal.stretches do
			t.check(
				"the skill names stretch " .. i .. " (" .. stretch.id .. ")",
				skill:find("Stretch " .. i, 1, true) ~= nil and skill:find(stretch.title, 1, true) ~= nil
			)
		end
		t.check("the skill says call mog_beats again", skill:find("call mog_beats again", 1, true) ~= nil)
		local receiver = fs.readFile("tools/rbxtest/python/report-receiver.py")
		t.check("the receiver's table ends with the phases filed", receiver:find("Phases filed: ", 1, true) ~= nil)
		t.check("finish reads that line", fs.readFile("tests/adapters/rehearsal.luau"):find("Phases filed: ", 1, true) ~= nil)
	end)

	t.test("finish, run through the kit's core, posts the FAIL row of a phase that never filed", function()
		local posted = {}
		local summaries = 0
		local rt = {
			datamodel = function()
				return "Edit"
			end,
			time = function()
				return 1000
			end,
			clock = os.clock,
			wait = function() end,
			module = function(name)
				assert(name == "audit")
				return Audit
			end,
			adapter = function()
				return Rehearsal
			end,
			state = {},
			json = {
				encode = function()
					return ""
				end,
				decode = function()
					return {}
				end,
			},
			adapterJson = function()
				return {}
			end,
			get = function(path)
				summaries += 1
				local failing = if #posted > 0 then "| mog_beats | FAIL | phase mog_beats of the mog stretch filed no part |\n" else ""
				return "FAIL: 7 checks\n\n| Id | Result |\n"
					.. failing
					.. "\nPhases filed: prepare, boot, client_attach, mog_start, aura_checks, aura_return, server_console, client_console, restore\n"
			end,
			post = function(run, part, doc)
				table.insert(posted, { run = run, part = part, doc = doc })
				return true, "ok"
			end,
		}
		local answer = Core.run(rt, "finish", "run-1")
		t.equal("one part posted", #posted, 1)
		t.equal("as the part finish", posted[1].part, "finish")
		t.equal("with one row", #posted[1].doc.results, 1)
		t.equal("the mog_beats row", posted[1].doc.results[1].id, "mog_beats")
		t.check("the summary was read again", summaries == 2)
		t.check("the answer shows the failing row", answer:find("mog_beats", 1, true) ~= nil)
	end)
	t.test("finish: a stretch is recognised by any of its own phases, so a timed-out signature phase is still a FAIL row", function()
		for _, stretch in Rehearsal.stretches do
			local own = Rehearsal.ownPhases(stretch)
			for _, gone in own do
				-- everything of the stretch filed except `gone` (a call that timed out)
				local filed = {}
				for _, step in stretch.steps do
					if string.sub(step, 1, 1) ~= "@" and step ~= "finish" and step ~= gone then
						table.insert(filed, step)
					end
				end
				local rows = Rehearsal.missingRows(filed)
				t.equal(stretch.id .. " without " .. gone .. ": one row", #rows, 1)
				t.equal(stretch.id .. " without " .. gone .. ": its own row", rows[1].id, Rehearsal.primaryRow[gone] or (gone .. "/missing"))
				t.check(stretch.id .. " without " .. gone .. ": a FAIL", rows[1].ok == false)
			end
		end
	end)

	t.test("finish: the signature phase missing and the others missing too still names the stretch's phases", function()
		-- stretch 1 with only client_world filed: world and stations are gaps
		local rows = Rehearsal.missingRows({ "prepare", "boot", "client_attach", "client_world", "server_console", "client_console", "restore" })
		local ids = {}
		for _, row in rows do
			ids[row.id] = true
		end
		t.check("world and stations are gaps", ids["world/missing"] == true and ids["stations/missing"] == true and #rows == 2)
	end)

	t.test("finish: a run in which no phase of any stretch filed is one FAIL row, never a note only", function()
		local rows = Rehearsal.missingRows({ "prepare", "boot", "client_attach", "server_console" })
		t.equal("one row", #rows, 1)
		t.equal("its id", rows[1].id, "finish/stretch_unknown")
		t.check("a FAIL that lists what did file", rows[1].ok == false and rows[1].detail:find("prepare, boot, client_attach, server_console", 1, true) ~= nil)
		t.equal("nothing at all", Rehearsal.missingRows({})[1].id, "finish/stretch_unknown")
	end)

	t.test("the client console must have been attached before client_console", function()
		t.check("attached by client_attach: no row", Rehearsal.consoleWindowRow("client_attach") == nil)
		t.check("attached by the first client phase: no row", Rehearsal.consoleWindowRow("client_world") == nil)
		local row = Rehearsal.consoleWindowRow("client_console")
		t.check("attached by client_console itself: a FAIL console_client row", row ~= nil and row.ok == false and row.id == "console_client")
		t.check("it says to run client_attach", row.detail:find("client_attach", 1, true) ~= nil)
	end)

	t.test("the receiver's merge and table helpers pass their own selftest (newest row of an id wins, phases filed line)", function()
		local ok, res = pcall(process.exec, "python", { "tools/rbxtest/python/report-receiver.py", "selftest" })
		t.check("python ran", ok)
		if ok then
			t.check("selftest: " .. string.sub(res.stdout .. res.stderr, 1, 300), res.ok and string.find(res.stdout, "selftest passed", 1, true) ~= nil)
		end
	end)
end
