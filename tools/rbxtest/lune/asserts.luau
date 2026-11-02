--!nonstrict
-- Matching helpers for scenarios: partial pattern matching for event arguments, short value
-- descriptions for failure messages, deep snapshots and diffs for "nothing changed" checks.
--
--   Asserts.matches(actual, pattern)   a pattern table matches when every key it names matches;
--                                      a function value is a predicate; any other value must be equal
--   Asserts.find(list, pattern)        the first list entry that matches
--   Asserts.count(list, pattern)       how many entries match
--   Asserts.describe(value)            a short single-line rendering
--   Asserts.snapshot(value)            a deep copy (functions and instances are kept by reference)
--   Asserts.diff(a, b)                 the first path where two snapshots differ, or nil

local Asserts = {}

function Asserts.matches(actual, pattern, depth: number?): boolean
	local level = depth or 0
	if type(pattern) == "function" then
		local ok, result = pcall(pattern, actual)
		return ok and result == true
	end
	if type(pattern) ~= "table" then
		return actual == pattern or (actual ~= actual and pattern ~= pattern)
	end
	if type(actual) ~= "table" or level > 20 then
		return false
	end
	for key, expected in pattern do
		if not Asserts.matches(actual[key], expected, level + 1) then
			return false
		end
	end
	return true
end

function Asserts.find(list, pattern)
	for _, entry in list do
		if Asserts.matches(entry, pattern) then
			return entry
		end
	end
	return nil
end

function Asserts.count(list, pattern): number
	local n = 0
	for _, entry in list do
		if Asserts.matches(entry, pattern) then
			n += 1
		end
	end
	return n
end

local function describe(value, depth: number, budget)
	local kind = type(value)
	if kind == "string" then
		if #value > 40 then
			return ("%q"):format(string.sub(value, 1, 37) .. "...")
		end
		return ("%q"):format(value)
	elseif kind == "table" then
		if getmetatable(value) ~= nil then
			return tostring(value)
		end
		if depth >= 3 then
			return "{...}"
		end
		local parts = {}
		local keys = {}
		for k in value do
			table.insert(keys, k)
		end
		table.sort(keys, function(a, b)
			if type(a) == type(b) and (type(a) == "number" or type(a) == "string") then
				return a < b
			end
			return tostring(a) < tostring(b)
		end)
		for _, k in keys do
			if budget.n <= 0 then
				table.insert(parts, "...")
				break
			end
			budget.n -= 1
			local shown = if type(k) == "string" then k else "[" .. tostring(k) .. "]"
			table.insert(parts, shown .. "=" .. describe(value[k], depth + 1, budget))
		end
		return "{" .. table.concat(parts, ", ") .. "}"
	end
	return tostring(value)
end

function Asserts.describe(value): string
	return describe(value, 0, { n = 12 })
end

function Asserts.snapshot(value, seen)
	if type(value) ~= "table" or getmetatable(value) ~= nil then
		return value
	end
	local visited = seen or {}
	if visited[value] then
		return visited[value]
	end
	local out = {}
	visited[value] = out
	for k, v in value do
		out[Asserts.snapshot(k, visited)] = Asserts.snapshot(v, visited)
	end
	return out
end

local function keyText(key): string
	return if type(key) == "string" then "." .. key else "[" .. tostring(key) .. "]"
end

function Asserts.diff(a, b, path: string?, depth: number?): string?
	local where = path or ""
	local level = depth or 0
	if a == b or (a ~= a and b ~= b) then
		return nil
	end
	if type(a) ~= "table" or type(b) ~= "table" or level > 40 then
		return (if where == "" then "<root>" else where) .. (" (%s vs %s)"):format(Asserts.describe(a), Asserts.describe(b))
	end
	local keys, seen = {}, {}
	for k in a do
		seen[k] = true
		table.insert(keys, k)
	end
	for k in b do
		if not seen[k] then
			table.insert(keys, k)
		end
	end
	table.sort(keys, function(x, y)
		if type(x) == type(y) and (type(x) == "number" or type(x) == "string") then
			return x < y
		end
		return tostring(x) < tostring(y)
	end)
	for _, k in keys do
		local found = Asserts.diff(a[k], b[k], where .. keyText(k), level + 1)
		if found then
			return found
		end
	end
	return nil
end

return Asserts
