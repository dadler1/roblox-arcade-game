-- The test API behind tests/run.luau: builds the `t` object a spec receives and
-- parses the runner's command line. It lives in its own module so a spec can
-- build a nested run (Testkit.new) and assert on the failures it records
-- without failing the suite itself (see tests/specs/testkit.spec.luau).
--
-- t.check / t.equal            the original two assertions
-- t.deepEqual(label, a, b)     tables compared by value; a failure names the path, e.g. .rows[2].name
-- t.near(label, a, b, eps)     |a - b| <= eps
-- t.throws(label, fn, pattern?) fn must raise an error (matching the Lua pattern, if given)
-- t.test(name, fn)             a named block: failures and crashes inside report "[name] ..."
-- t.tag("a", "b")              declares the spec's tags (a top-level line, literal strings: the
--                              runner also reads them from the source for --tag)
-- t.layer("L2")                declares the spec's layer (default L1)
-- t.forSeeds(label, n, fn)     runs fn(seed, rng) for seeds 1..n (or one seed with --seed N);
--                              stops at the first failing seed and prints a command that reruns it.
--                              Returns how many seeds ran. t.singleSeed is true under --seed, so
--                              checks that aggregate over all seeds can be skipped then.

local Loader = require("./loader")

local Testkit = {}

-- The whole suite must finish inside this many seconds (tests/run.luau fails the run otherwise).
Testkit.SUITE_BUDGET_SECONDS = 90

local MAX_DEPTH = 40

local function describe(value: any): string
	if type(value) == "string" then
		return ("%q"):format(value)
	elseif type(value) == "table" then
		return "{table}"
	end
	return tostring(value)
end

local function keyPath(key: any): string
	if type(key) == "number" then
		return "[" .. tostring(key) .. "]"
	elseif type(key) == "string" and string.match(key, "^[%a_][%w_]*$") then
		return "." .. key
	end
	return "[" .. describe(key) .. "]"
end

local function sortedKeys(tbl: any): { any }
	local keys = {}
	for key in tbl do
		table.insert(keys, key)
	end
	table.sort(keys, function(a, b)
		local ta, tb = type(a), type(b)
		if ta ~= tb then
			return ta < tb
		elseif ta == "number" or ta == "string" then
			return a < b
		end
		return tostring(a) < tostring(b)
	end)
	return keys
end

-- The first difference between two values, as (path, reason), or nil when they match.
local function firstDifference(a: any, b: any, path: string, depth: number): (string?, string?)
	if a == b or (a ~= a and b ~= b) then
		return nil, nil
	end
	if type(a) ~= type(b) then
		return path, ("got %s (%s), expected %s (%s)"):format(describe(a), type(a), describe(b), type(b))
	end
	if type(a) ~= "table" then
		return path, ("got %s, expected %s"):format(describe(a), describe(b))
	end
	if depth > MAX_DEPTH then
		return path, "nested too deep to compare"
	end
	local seen = {}
	for _, key in sortedKeys(a) do
		seen[key] = true
		if b[key] == nil then
			return path .. keyPath(key), ("unexpected value %s"):format(describe(a[key]))
		end
		local where, why = firstDifference(a[key], b[key], path .. keyPath(key), depth + 1)
		if where then
			return where, why
		end
	end
	for _, key in sortedKeys(b) do
		if not seen[key] then
			return path .. keyPath(key), ("missing, expected %s"):format(describe(b[key]))
		end
	end
	return nil, nil
end

Testkit.firstDifference = function(a: any, b: any): (string?, string?)
	return firstDifference(a, b, "", 0)
end

-- The command that reruns one spec on one seed.
function Testkit.rerunCommand(specName: string?, seed: number): string
	return ("lune run tests/run%s --seed %d"):format(if specName and specName ~= "" then " " .. specName else "", seed)
end

-- A new run: `run.t` is what a spec gets; run.count and run.failures collect the results.
function Testkit.new(options: { specName: string?, seed: number? }?)
	local opts = options or {}
	local run = {
		count = 0,
		failures = {} :: { string },
		tags = {} :: { string },
		layer = "L1",
		seedsRun = 0,
	}
	local blocks: { string } = {}

	local function fail(message: string)
		if #blocks > 0 then
			message = "[" .. table.concat(blocks, " > ") .. "] " .. message
		end
		table.insert(run.failures, message)
	end

	local t = {
		load = Loader.require,
		loader = Loader, -- install / uninstall for L2 worlds (tools/rbxtest/lune/scenario.luau)
		clock = Loader.clock,
		Vector2 = Loader.Vector2,
		Random = Loader.Random,
		singleSeed = opts.seed ~= nil,
	}

	function t.check(label: string, condition: any)
		run.count += 1
		if not condition then
			fail(label)
		end
	end

	function t.equal(label: string, actual: any, expected: any)
		run.count += 1
		if actual ~= expected then
			fail(("%s (got %s, expected %s)"):format(label, tostring(actual), tostring(expected)))
		end
	end

	function t.deepEqual(label: string, actual: any, expected: any)
		run.count += 1
		local path, why = firstDifference(actual, expected, "", 0)
		if path then
			fail(("%s (at %s: %s)"):format(label, if path == "" then "<root>" else path, why :: string))
		end
	end

	function t.near(label: string, actual: number, expected: number, eps: number)
		run.count += 1
		local ok = type(actual) == "number" and type(expected) == "number" and math.abs(actual - expected) <= eps
		if not ok then
			fail(("%s (got %s, expected %s +/- %s)"):format(label, tostring(actual), tostring(expected), tostring(eps)))
		end
	end

	function t.throws(label: string, fn: () -> (), pattern: string?)
		run.count += 1
		local ok, err = pcall(fn)
		if ok then
			fail(label .. " (expected an error, none was raised)")
		elseif pattern and not string.find(tostring(err), pattern) then
			fail(("%s (error %q does not match %q)"):format(label, tostring(err), pattern))
		end
	end

	function t.test(name: string, fn: () -> ())
		table.insert(blocks, name)
		local ok, err = pcall(fn)
		if not ok then
			fail("crashed: " .. tostring(err))
		end
		table.remove(blocks)
	end

	function t.tag(...: string)
		for _, name in { ... } do
			if not table.find(run.tags, name) then
				table.insert(run.tags, name)
			end
		end
	end

	function t.layer(name: string)
		run.layer = name
	end

	function t.forSeeds(label: string, count: number, fn: (seed: number, rng: any) -> ()): number
		local first, last = 1, count
		if opts.seed then
			first, last = opts.seed, opts.seed
		end
		local ran = 0
		for seed = first, last do
			local failuresBefore = #run.failures
			local ok, err = pcall(fn, seed, Loader.Random.new(seed))
			ran += 1
			if not ok then
				fail(("%s: seed %d crashed: %s"):format(label, seed, tostring(err)))
			end
			if #run.failures > failuresBefore then
				fail(("%s: seed %d failed. Rerun it with: %s"):format(label, seed, Testkit.rerunCommand(opts.specName, seed)))
				break
			end
		end
		run.seedsRun += ran
		return ran
	end

	run.t = t
	return run
end

-- Reads the tags and layer a spec declares from its source (top-level `t.tag("a")` and
-- `t.layer("L2")` lines), so the runner can filter without running the spec. `defaultLayer` is the
-- layer of a file that declares none (L1 for specs, L2 for scenarios).
function Testkit.scanSpec(source: string, defaultLayer: string?): ({ string }, string)
	local tags, layer = {}, defaultLayer or "L1"
	for line in string.gmatch(source, "[^\r\n]+") do
		local args = string.match(line, "^%s*t%.tag%((.*)%)")
		if args then
			for name in string.gmatch(args, '"([^"]*)"') do
				table.insert(tags, name)
			end
		end
		local declared = string.match(line, '^%s*t%.layer%(%s*"([%w_]+)"%s*%)')
		if declared then
			layer = declared
		end
	end
	return tags, layer
end

export type Options = {
	filter: string?,
	tag: string?,
	layer: string?,
	seed: number?,
	budget: number?,
	serial: boolean?,
	jobs: number?,
	worker: string?,
}

-- Command line: `[filter] [--tag name] [--layer L1] [--seed N] [--budget seconds] [--serial] [--jobs N]`.
-- (`--worker <file name>` is internal: the parallel runner runs one test file per child process.)
-- Returns the options, or nil and a message.
function Testkit.parseArgs(args: { string }): (Options?, string?)
	local opts: Options = {}
	local i = 1
	while i <= #args do
		local arg = args[i]
		local name, inline = string.match(arg, "^(%-%-[%w%-]+)=(.*)$")
		name = name or arg
		local function value(): string?
			if inline then
				return inline
			end
			i += 1
			return args[i]
		end
		if name == "--tag" then
			opts.tag = value()
			if not opts.tag then
				return nil, "--tag needs a name"
			end
		elseif name == "--layer" then
			local layer = value()
			if not layer then
				return nil, "--layer needs a name such as L1"
			end
			opts.layer = string.upper(layer)
		elseif name == "--serial" then
			opts.serial = true
		elseif name == "--worker" then
			opts.worker = value()
			if not opts.worker then
				return nil, "--worker needs a file name"
			end
		elseif name == "--seed" or name == "--budget" or name == "--jobs" then
			local number = tonumber(value())
			if not number then
				return nil, name .. " needs a number"
			end
			if name == "--seed" then
				opts.seed = math.floor(number)
			elseif name == "--jobs" then
				opts.jobs = math.max(1, math.floor(number))
			else
				opts.budget = number
			end
		elseif string.sub(name, 1, 2) == "--" then
			return nil, "unknown flag " .. name
		elseif opts.filter then
			return nil, "only one file filter is allowed (got " .. opts.filter .. " and " .. arg .. ")"
		else
			opts.filter = arg
		end
		i += 1
	end
	return opts, nil
end

-- A message when the suite ran past its budget, else nil.
function Testkit.budgetMessage(elapsed: number, budget: number): string?
	if elapsed > budget then
		return ("suite time budget exceeded: %.1fs > %ds. Speed up the slowest specs or lower their seed counts."):format(elapsed, budget)
	end
	return nil
end

return Testkit
