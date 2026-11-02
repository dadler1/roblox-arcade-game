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

local MAX_LINE = 200

-- "2026-11-02-153012": a run id from an epoch time (UTC), sortable and safe as a folder name.
function Core.runId(epoch: number, dateFn: ((string, number) -> string)?): string
	local fmt = dateFn or os.date
	return fmt("!%Y-%m-%d-%H%M%S", epoch)
end

local function clip(text: string): string
	text = string.gsub(text, "[\r\n]+", " ")
	if #text > MAX_LINE then
		return string.sub(text, 1, MAX_LINE) .. "..."
	end
	return text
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
			if posted then "" else " (REPORT NOT SAVED: " .. tostring(message) .. ")"
		),
	}
	for _, r in results do
		table.insert(lines, clip(("%s %s: %s"):format(if r.ok then "ok  " else "FAIL", r.id, r.detail or "")))
	end
	for _, n in notes do
		table.insert(lines, clip("note: " .. n))
	end
	return table.concat(lines, "\n")
end

return Core
