--!nonstrict
-- Console budget: collects the log (LogService) for a run and fails on any error or warning that is not
-- in an allowlist. Every allowlist entry must give a reason, so the noise that is accepted stays
-- documented. The matching and counting are pure and tested under Lune.
--
-- Loading: self-contained; only `Console.snapshot` and `Console.attach` use the engine (through the
-- `logService` they are given), so a spec can pass a fake.
--
-- Entry:     { message = string, kind = "Error" | "Warning" | "Info" | "Output", time = number }
-- Allowlist: [ { pattern = "Lua pattern", plain = false, kinds = { "Error", "Warning" },
--                phases = { "boot" }, reason = "why this is accepted" } ]
-- A rule with `phases` matches only entries in one of those phases (see Console.markPhases): the
-- messages before a marker line belong to the first phase, those after it to the next.

local Console = {}

-- "Enum.MessageType.MessageError" (or "MessageError", "Error") -> "Error".
function Console.kindOf(messageType: any): string
	local text = tostring(messageType)
	if string.find(text, "Error", 1, true) then
		return "Error"
	elseif string.find(text, "Warning", 1, true) then
		return "Warning"
	elseif string.find(text, "Info", 1, true) then
		return "Info"
	end
	return "Output"
end

-- The log so far as entries (LogService:GetLogHistory returns { message, messageType, timestamp }).
function Console.snapshot(logService: any): { any }
	local out = {}
	for _, item in logService:GetLogHistory() do
		table.insert(out, { message = item.message, kind = Console.kindOf(item.messageType), time = item.timestamp })
	end
	return out
end

-- Appends every later message to `sink` (a list). Returns the connection, to disconnect at the end.
function Console.attach(logService: any, sink: { any }): any
	return logService.MessageOut:Connect(function(message, messageType)
		table.insert(sink, { message = message, kind = Console.kindOf(messageType), time = os.time() })
	end)
end

-- Sets entry.phase: "pre" for entries before the first one containing `marker`, "post" after it
-- (the marker line itself is "post"). Without a marker line everything is "pre".
function Console.markPhases(entries: { any }, marker: string, names: { string }?)
	local before, after = if names then names[1] else "pre", if names then names[2] else "post"
	local seen = false
	for _, e in entries do
		if not seen and string.find(e.message, marker, 1, true) then
			seen = true
		end
		e.phase = if seen then after else before
	end
end

-- Does one rule match one entry?
function Console.matches(entry: any, rule: any): boolean
	if rule.kinds then
		if not table.find(rule.kinds, entry.kind) then
			return false
		end
	end
	if rule.phases then
		if not table.find(rule.phases, entry.phase) then
			return false
		end
	end
	return string.find(entry.message, rule.pattern, 1, rule.plain == true) ~= nil
end

-- Checks the allowlist itself: every rule needs a pattern and a reason.
function Console.validate(allowlist: { any }): { string }
	local problems = {}
	for i, rule in allowlist do
		if type(rule.pattern) ~= "string" or rule.pattern == "" then
			table.insert(problems, ("rule %d has no pattern"):format(i))
		end
		if type(rule.reason) ~= "string" or #rule.reason < 8 then
			table.insert(problems, ("rule %d (%s) has no reason"):format(i, tostring(rule.pattern)))
		end
	end
	return problems
end

-- Sorts the errors and warnings into allowed (with the rule that allowed them) and unlisted.
-- Returns { errors, warnings, allowed = { [rule index] = count }, unlisted = { entry }, unused = { rule index } }.
function Console.classify(entries: { any }, allowlist: { any }): any
	local out = { errors = 0, warnings = 0, allowed = {}, unlisted = {}, unused = {} }
	for _, e in entries do
		if e.kind == "Error" or e.kind == "Warning" then
			if e.kind == "Error" then
				out.errors += 1
			else
				out.warnings += 1
			end
			local matched = nil
			for i, rule in allowlist do
				if Console.matches(e, rule) then
					matched = i
					break
				end
			end
			if matched then
				out.allowed[matched] = (out.allowed[matched] or 0) + 1
			else
				table.insert(out.unlisted, e)
			end
		end
	end
	for i in allowlist do
		if not out.allowed[i] then
			table.insert(out.unused, i)
		end
	end
	return out
end

-- The audit row: fails on an invalid allowlist or any unlisted error or warning.
function Console.audit(id: string, entries: { any }, allowlist: { any })
	local problems = Console.validate(allowlist)
	local c = Console.classify(entries, allowlist)
	local allowedTotal = 0
	for _, n in c.allowed do
		allowedTotal += n
	end
	local detail
	if #problems > 0 then
		detail = "allowlist problems: " .. table.concat(problems, "; ")
	elseif #c.unlisted > 0 then
		local first = {}
		for i, e in c.unlisted do
			if i > 4 then
				break
			end
			table.insert(first, ("[%s] %s"):format(e.kind, string.sub(e.message, 1, 160)))
		end
		detail = ("%d unlisted: %s"):format(#c.unlisted, table.concat(first, " | "))
	else
		detail = ("%d errors and %d warnings, all on the allowlist (%d lines)"):format(c.errors, c.warnings, allowedTotal)
	end
	return {
		id = id,
		ok = #problems == 0 and #c.unlisted == 0,
		detail = detail,
		numbers = {
			lines = #entries,
			errors = c.errors,
			warnings = c.warnings,
			allowed = allowedTotal,
			unlisted = #c.unlisted,
			unusedRules = #c.unused,
		},
		unlisted = c.unlisted,
	}
end

-- Captures from entries: for every entry whose message matches `pattern`, the pattern's captures.
-- Used to read structured lines a game prints in Studio (beat logs, timings).
function Console.extract(entries: { any }, pattern: string): { { string } }
	local out = {}
	for _, e in entries do
		local caps = table.pack(string.match(e.message, pattern))
		if caps[1] ~= nil then
			table.insert(out, caps)
		end
	end
	return out
end

return Console
