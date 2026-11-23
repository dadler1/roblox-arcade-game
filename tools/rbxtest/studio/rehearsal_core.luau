--!nonstrict
-- The sequence runner. A game's adapter (tests/adapters/rehearsal.luau) lists named phases; each phase
-- says which datamodel it runs in (Edit, Server or Client) and holds a function. An agent runs one phase
-- per execute_luau call through the bootstrap; this core runs it, collects its rows, posts them to the
-- receiver as one JSON part, and returns a short text for the agent.
--
-- Loading: self-contained and engine-free; everything it needs comes from `rt`, built by the
-- bootstrap (or by a spec):
--   rt.datamodel()            "Edit" | "Server" | "Client"
--   rt.time()                 epoch seconds (os.time); rt.clock() is the high-resolution clock (os.clock)
--   rt.wait(seconds)          task.wait
--   rt.module(name)           a kit module (audit, contract, ...)
--   rt.adapter()              the game's adapter table: { phases = { [id] = { datamodel, run } } }
--   rt.post(run, part, tbl)   sends a JSON part to the receiver; returns ok, message
--   rt.get(path)              GET against the receiver; returns the body text
--   rt.adapterJson(name)      a JSON file of the game's adapter, decoded
--   rt.state                  a table that survives between phases in the same datamodel
--   rt.json.encode/decode     HttpService JSON
--
-- A phase function receives `ctx`:
--   ctx.check(id, ok, detail, numbers)   record a row
--   ctx.add(row)                         record a row built by a kit audit ({ id, ok, detail, numbers, ... })
--   ctx.use(name)                        a kit module
--   ctx.adapterJson(name)                a JSON file of the adapter (contract.json, budgets.json), decoded
--   ctx.state, ctx.run, ctx.wait, ctx.waitFor(fn, timeout, interval) -> bool, ctx.get(path), ctx.json
--   ctx.note(text)                       a line returned to the agent but not recorded as a check
--   ctx.rt                               the runtime itself, for the adapter's engine access

local Core = {}

-- A line of the answer is at most this wide; a longer one is split on a space into continuation lines (no text is cut off).
local LINE_WIDTH = 300
local CONTINUE = "     | "
-- How far back from the width limit the splitter looks for a space.
local SPLIT_LOOKBACK = 60

-- "2026-11-02-153012": a run id from an epoch time (UTC), sortable and safe as a folder name.
function Core.runId(epoch: number, dateFn: ((string, number) -> string)?): string
	local fmt = dateFn or os.date
	return fmt("!%Y-%m-%d-%H%M%S", epoch)
end

-- One text as one or more lines, each at most `width` characters (continuation lines start with CONTINUE and are within
-- `width` too). Line breaks inside the text become spaces. A break falls on a space when one is near the limit. Joining the
-- lines again (the continuation prefix removed, a single space for each break) gives back the text.
function Core.splitLine(text: string, width: number?): { string }
	local limit = width or LINE_WIDTH
	text = string.gsub(text, "[\r\n]+", " ")
	local lines = {}
	local first = true
	local rest = text
	while true do
		local room = if first then limit else limit - #CONTINUE
		if #rest <= room then
			table.insert(lines, (if first then "" else CONTINUE) .. rest)
			break
		end
		local cut = room
		local from = math.max(1, room - SPLIT_LOOKBACK)
		for i = room, from, -1 do
			if string.sub(rest, i, i) == " " then
				cut = i
				break
			end
		end
		local piece = string.sub(rest, 1, cut)
		rest = string.sub(rest, cut + 1)
		if cut < room or string.sub(piece, -1) == " " then
			piece = string.gsub(piece, " +$", "")
		end
		table.insert(lines, (if first then "" else CONTINUE) .. piece)
		first = false
	end
	return lines
end

-- The line that carries a whole part in the answer: `PART <run> <part> <json>`. `python scripts/rig/run.py ingest <file>` files it
-- as the receiver would have (the playtest datamodels cannot use HTTP in this Studio setup).
function Core.partLine(run: string, part: string, body: string): string
	return ("PART %s %s %s"):format(run, part, body)
end

-- Runs one phase. Returns the text for the agent.
function Core.run(rt: any, phaseId: string, runId: string?): string
	local Audit = rt.module("audit")
	local adapter = rt.adapter()
	local phase = adapter.phases and adapter.phases[phaseId]
	if not phase then
		local names = {}
		for name in adapter.phases or {} do
			table.insert(names, name)
		end
		table.sort(names)
		return ("no phase %s (phases: %s)"):format(tostring(phaseId), table.concat(names, ", "))
	end
	local dm = rt.datamodel()
	if phase.datamodel ~= dm then
		return ("phase %s runs in the %s datamodel, not %s"):format(phaseId, phase.datamodel, dm)
	end

	local run = runId
	if run == nil or run == "" or run == "new" then
		run = Core.runId(rt.time())
	end
	local results, notes = {}, {}
	local ctx
	ctx = {
		rt = rt,
		run = run,
		phase = phaseId,
		datamodel = dm,
		state = rt.state,
		json = rt.json,
		wait = rt.wait,
		use = rt.module,
		get = rt.get,
		adapterJson = rt.adapterJson,
		check = function(id: string, ok: boolean, detail: string?, numbers: { [string]: number }?)
			table.insert(results, Audit.result(id, ok, detail, numbers))
		end,
		add = function(row: any)
			table.insert(results, row)
		end,
		note = function(text: string)
			table.insert(notes, text)
		end,
		waitFor = function(fn: () -> any, timeout: number, interval: number?): boolean
			local waited = 0
			local step = interval or 0.25
			while waited < timeout do
				if fn() then
					return true
				end
				rt.wait(step)
				waited += step
			end
			return fn() and true or false
		end,
	}

	local startedAt = rt.time()
	local began = rt.clock()
	local ok, err = xpcall(phase.run, function(e)
		return tostring(e) .. "\n" .. debug.traceback()
	end, ctx)
	if not ok then
		table.insert(results, Audit.result(phaseId .. "/error", false, "phase raised: " .. tostring(err)))
	end
	local finishedAt = startedAt + math.max(0, math.floor(rt.clock() - began + 0.5))
	local doc = Audit.report({ phase = phaseId, datamodel = dm, run = run }, results, startedAt, finishedAt)
	doc.seconds = math.floor((rt.clock() - began) * 10 + 0.5) / 10

	local posted, message = true, "not posted (phase has no report)"
	if phase.report ~= false then
		posted, message = rt.post(run, phaseId, Audit.sanitize(doc))
	end

	local lines = {
		("run=%s phase=%s datamodel=%s %d/%d ok, %.1f s%s"):format(
			run,
			phaseId,
			dm,
			doc.summary.passed,
			doc.summary.total,
			doc.seconds,
			if posted then "" else " (REPORT NOT SAVED: " .. tostring(message) .. "; the PART line below carries it)"
		),
	}
	for _, r in results do
		for _, piece in Core.splitLine(("%s %s: %s"):format(if r.ok then "ok  " else "FAIL", r.id, r.detail or "")) do
			table.insert(lines, piece)
		end
	end
	for _, n in notes do
		for _, piece in Core.splitLine("note: " .. n) do
			table.insert(lines, piece)
		end
	end
	-- A playtest datamodel cannot reach the receiver: a Client part goes through a relay that the Server datamodel then posts over
	-- HTTP, and that post fails here too. So the answer carries the part itself, and the session files it with `run.py ingest`.
	if phase.report ~= false and dm ~= "Edit" and (dm == "Client" or not posted) and rt.json and rt.json.encode then
		table.insert(lines, Core.partLine(run, phaseId, rt.json.encode(Audit.sanitize(doc))))
	end
	return table.concat(lines, "\n")
end

return Core
