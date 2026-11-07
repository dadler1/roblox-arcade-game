-- Runs every spec in tests/specs (*.spec.luau, layer L1) and every scenario in tests/scenarios
-- (*.scenario.luau, layer L2) with Lune:
--   lune run tests/run                    all specs and scenarios
--   lune run tests/run snake              files whose name contains "snake"
--   lune run tests/run --tag economy      files that declare t.tag("economy")
--   lune run tests/run --layer L2         files that declare t.layer("L2") (a spec is L1 and a scenario L2 unless it says otherwise)
--   lune run tests/run gift --seed 17     run every t.forSeeds loop on seed 17 only (the failing-seed rerun)
--   lune run tests/run --budget 120       override the suite time budget (seconds)
--   lune run tests/run --serial           one process, one file at a time (default: 6 child processes in parallel; --jobs N)
-- Filters combine (all must match). Exits with code 1 if anything fails.
--
-- A spec file returns function(t). The `t` API (check, equal, deepEqual, near, throws, test, tag,
-- layer, forSeeds) is documented in lib/testkit.luau. The summary lists the fifteen slowest specs,
-- and the run fails if the whole suite takes longer than Testkit.SUITE_BUDGET_SECONDS.

local datetime = require("@lune/datetime")
local fs = require("@lune/fs")
local process = require("@lune/process")
local task = require("@lune/task")

local Loader = require("./lib/loader")
local Testkit = require("./lib/testkit")

local opts, argError = Testkit.parseArgs(process.args)
if not opts then
	print("usage error: " .. tostring(argError))
	process.exit(2)
end

local function now(): number
	return datetime.now().unixTimestampMillis / 1000
end

-- Where each kind of test file lives, how it is named and which layer it is unless it declares one.
local KINDS = {
	{ dir = "tests/specs", suffix = "%.spec%.luau$", layer = "L1" },
	{ dir = "tests/scenarios", suffix = "%.scenario%.luau$", layer = "L2" },
}

local files = {} -- { name = "x.spec.luau", dir = "tests/specs" }
for _, kind in KINDS do
	if fs.isDir(kind.dir) then
		local names = {}
		for _, name in fs.readDir(kind.dir) do
			if string.match(name, kind.suffix) and (not opts.filter or string.find(name, opts.filter, 1, true)) then
				local keep = true
				if opts.tag or opts.layer then
					local tags, layer = Testkit.scanSpec(fs.readFile(kind.dir .. "/" .. name), kind.layer)
					keep = (not opts.tag or table.find(tags, opts.tag) ~= nil) and (not opts.layer or layer == opts.layer)
				end
				if keep then
					table.insert(names, name)
				end
			end
		end
		table.sort(names)
		for _, name in names do
			table.insert(files, { name = name, dir = kind.dir })
		end
	end
end

-- One test file, in this process: returns its check count, its failure lines, its printed output
-- and the seconds it took. Used by the serial run and by a worker child.
local function runFile(file)
	local name = file.name
	local stem = string.gsub(string.gsub(name, "%.spec%.luau$", ""), "%.scenario%.luau$", ".scenario")
	local run = Testkit.new({ specName = stem, seed = opts.seed })
	local started = now()
	local spec = require("./" .. string.sub(file.dir, #"tests/" + 1) .. "/" .. string.gsub(name, "%.luau$", ""))
	local ok, err = pcall(spec, run.t)
	if not ok then
		table.insert(run.failures, "crashed: " .. tostring(err))
	end
	local seconds = now() - started
	Loader.reset()
	return { name = name, stem = stem, count = run.count, failures = run.failures, seconds = seconds }
end

local function report(result)
	print(("%s %s (%d checks)"):format(if #result.failures == 0 then "PASS" else "FAIL", result.name, result.count))
	for _, f in result.failures do
		print("    x " .. f)
	end
end

-- Worker child: run exactly one file and print its result for the parent to collect. The parent owns the budget.
if opts.worker then
	for _, file in files do
		if file.name == opts.worker then
			local result = runFile(file)
			report(result)
			print(("@@RESULT %d %d %.3f"):format(result.count, #result.failures, result.seconds))
			process.exit(if #result.failures == 0 then 0 else 1)
		end
	end
	print("usage error: no test file called " .. opts.worker)
	process.exit(2)
end

-- Heaviest files first, so the last worker is not left holding a long one. Names not listed cost nothing to place.
local HEAVY = {
	"fuzz.scenario.luau",
	"tickets.scenario.luau",
	"venuev2.spec.luau",
	"mogshots.spec.luau",
	"basket.spec.luau",
	"runescape.spec.luau",
	"arcadescore3d.spec.luau",
	"levelgen.spec.luau",
	"aura.scenario.luau",
	"arcadescore.spec.luau",
	"furniture.spec.luau",
	"aurarules.spec.luau",
	"prizehall.spec.luau",
	"doorway.spec.luau",
	"roofplan.spec.luau",
}

-- Parallel run: one `lune run tests/run --worker <file>` child per file, `jobs` at a time. Returns nil
-- when it cannot (then the caller runs serially).
local function runParallel(list, jobs: number)
	local order = table.clone(list)
	local rank = {}
	for i, name in HEAVY do
		rank[name] = i
	end
	table.sort(order, function(a, b)
		local ra, rb = rank[a.name] or math.huge, rank[b.name] or math.huge
		if ra ~= rb then
			return ra < rb
		end
		return a.name < b.name
	end)
	local byName = {}
	local nextIndex, running = 1, 0
	local function work()
		while true do
			local file = order[nextIndex]
			if not file then
				break
			end
			nextIndex += 1
			local args = { "run", "tests/run", "--worker", file.name }
			if opts.seed then
				table.insert(args, "--seed")
				table.insert(args, tostring(opts.seed))
			end
			local ok, res = pcall(process.exec, "lune", args)
			local result = { file = file, lines = {}, count = 0, failed = 0, seconds = 0, ran = false }
			if ok then
				local text = res.stdout .. (if res.stderr ~= "" then "\n" .. res.stderr else "")
				for line in string.gmatch(text .. "\n", "(.-)\r?\n") do
					local count, failed, seconds = string.match(line, "^@@RESULT (%d+) (%d+) ([%d%.]+)$")
					if count then
						result.count, result.failed, result.seconds, result.ran = tonumber(count), tonumber(failed), tonumber(seconds), true
					elseif line ~= "" then
						table.insert(result.lines, line)
					end
				end
				if not result.ran then
					result.failed = 1
					table.insert(result.lines, "FAIL " .. file.name .. " (0 checks)")
					table.insert(result.lines, "    x worker exited " .. tostring(res.code) .. " without a result")
				end
			else
				result.spawnError = tostring(res)
			end
			byName[file.name] = result
		end
		running -= 1
	end
	for _ = 1, math.min(jobs, #order) do
		running += 1
		task.spawn(work)
	end
	while running > 0 do
		task.wait(0.02)
	end
	for _, file in list do
		if byName[file.name].spawnError then
			return nil
		end
	end
	return byName
end

local suiteStart = now()
local total, failed = 0, 0
local timings = {}
local function record(stem, count, failures, seconds)
	table.insert(timings, { name = stem, seconds = seconds })
	total += count
	failed += failures
end

local parallel = if opts.serial or #files < 4 then nil else runParallel(files, opts.jobs or 6)
if parallel then
	for _, file in files do
		local r = parallel[file.name]
		for _, line in r.lines do
			print(line)
		end
		local stem = string.gsub(string.gsub(file.name, "%.spec%.luau$", ""), "%.scenario%.luau$", ".scenario")
		record(stem, r.count, r.failed, r.seconds)
	end
else
	for _, file in files do
		local result = runFile(file)
		report(result)
		record(result.stem, result.count, #result.failures, result.seconds)
	end
end
local elapsed = now() - suiteStart

print(("\n%d checks, %d failed, %d spec files"):format(total, failed, #files))
table.sort(timings, function(a, b)
	return a.seconds > b.seconds
end)
local slowest = {}
for i = 1, math.min(15, #timings) do
	table.insert(slowest, ("%s %.1fs"):format(timings[i].name, timings[i].seconds))
end
print(("suite %.1fs%s; slowest: %s"):format(elapsed, if parallel then " (parallel)" else "", table.concat(slowest, ", ")))

local overBudget = Testkit.budgetMessage(elapsed, opts.budget or Testkit.SUITE_BUDGET_SECONDS)
if overBudget then
	print("FAIL " .. overBudget)
end
if failed > 0 or overBudget then
	process.exit(1)
end
