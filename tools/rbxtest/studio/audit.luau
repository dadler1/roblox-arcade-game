--!nonstrict
-- The audit framework: register named audits, run them, and collect `{ id, ok, detail, numbers }`
-- rows into one JSON-encodable result with a summary and timing.
--
-- Loading: self-contained. In Studio it is fetched by the bootstrap (loadstring from the receiver);
-- under Lune a spec requires it by path. It touches no engine global.
--
--   local suite = Audit.new({ clock = os.clock })
--   suite:register("stations", function(ctx) return Audit.result("stations", true, "59 stations", { stations = 59 }) end)
--   local results = suite:run()             -- every audit, in registration order
--   local report = Audit.report(meta, results, startedAt, finishedAt)
--   local json = HttpService:JSONEncode(Audit.sanitize(report))
--
-- An audit function may return a result table, or `ok, detail, numbers`. An audit that raises is
-- recorded as a failure with the error text, so one broken audit never hides the others.

local Audit = {}
Audit.__index = Audit

local MAX_DEPTH = 6
local MAX_STRING = 600

-- One result row. `numbers` is a flat table of name -> number.
function Audit.result(id: string, ok: boolean, detail: string?, numbers: { [string]: number }?)
	return { id = id, ok = ok == true, detail = detail or "", numbers = numbers or {} }
end

-- Turns any value into something JSONEncode accepts: NaN and infinity become strings, functions and
-- userdata become their tostring, long strings are cut, depth is capped, keys become strings if the
-- table mixes them. Arrays stay arrays.
function Audit.sanitize(value: any, depth: number?): any
	local d = depth or 0
	local kind = type(value)
	if kind == "number" then
		if value ~= value then
			return "NaN"
		elseif value == math.huge then
			return "inf"
		elseif value == -math.huge then
			return "-inf"
		end
		return value
	elseif kind == "string" then
		if #value > MAX_STRING then
			return string.sub(value, 1, MAX_STRING) .. "..."
		end
		return value
	elseif kind == "boolean" or kind == "nil" then
		return value
	elseif kind == "table" then
		if d >= MAX_DEPTH then
			return "<deep>"
		end
		local count, maxIndex = 0, 0
		for k in value do
			count += 1
			if type(k) == "number" and k > maxIndex and k == math.floor(k) then
				maxIndex = k
			end
		end
		local out = {}
		if count == #value then
			for i, v in value do
				out[i] = Audit.sanitize(v, d + 1)
			end
		else
			for k, v in value do
				out[tostring(k)] = Audit.sanitize(v, d + 1)
			end
		end
		return out
	end
	return tostring(value)
end

function Audit.new(options: { clock: (() -> number)? }?)
	local self = setmetatable({}, Audit)
	self._clock = (options and options.clock) or os.clock
	self._order = {}
	self._fns = {}
	return self
end

function Audit:register(id: string, fn: (any) -> ...any)
	assert(type(id) == "string" and id ~= "", "an audit needs an id")
	assert(self._fns[id] == nil, "audit registered twice: " .. id)
	assert(type(fn) == "function", "an audit needs a function")
	table.insert(self._order, id)
	self._fns[id] = fn
end

function Audit:ids(): { string }
	return table.clone(self._order)
end

-- Runs one audit and shapes whatever it returned into a row (with `seconds`).
function Audit:runOne(id: string, ctx: any?)
	local fn = self._fns[id]
	if not fn then
		return Audit.result(id, false, "no such audit")
	end
	local started = self._clock()
	local packed = table.pack(pcall(fn, ctx))
	local row
	if not packed[1] then
		row = Audit.result(id, false, "error: " .. tostring(packed[2]))
	elseif type(packed[2]) == "table" then
		local r = packed[2]
		row = Audit.result(r.id or id, r.ok, r.detail, r.numbers)
		for k, v in r do
			if row[k] == nil then
				row[k] = v
			end
		end
	else
		row = Audit.result(id, packed[2] == true, if type(packed[3]) == "string" then packed[3] else "", if type(packed[4]) == "table" then packed[4] else nil)
	end
	row.seconds = math.floor((self._clock() - started) * 1000 + 0.5) / 1000
	return row
end

-- Runs the named audits (all of them when `ids` is nil), in order.
function Audit:run(ids: { string }?, ctx: any?)
	local results = {}
	for _, id in ids or self._order do
		table.insert(results, self:runOne(id, ctx))
	end
	return results
end

function Audit.summarize(results: { any })
	local failed = {}
	for _, r in results do
		if not r.ok then
			table.insert(failed, r.id)
		end
	end
	return {
		total = #results,
		passed = #results - #failed,
		failed = #failed,
		failedIds = failed,
		ok = #results > 0 and #failed == 0,
	}
end

-- The document a phase sends to the receiver.
function Audit.report(meta: { [string]: any }, results: { any }, startedAt: number, finishedAt: number)
	local doc = {}
	for k, v in meta do
		doc[k] = v
	end
	doc.format = "rbxtest-phase-1"
	doc.startedAt = startedAt
	doc.finishedAt = finishedAt
	doc.seconds = math.floor((finishedAt - startedAt) * 10 + 0.5) / 10
	doc.results = results
	doc.summary = Audit.summarize(results)
	return doc
end

-- A short text table, one line per result.
function Audit.lines(results: { any }): string
	local out = {}
	for _, r in results do
		table.insert(out, ("%s %s: %s"):format(if r.ok then "ok  " else "FAIL", r.id, r.detail or ""))
	end
	return table.concat(out, "\n")
end

return Audit
