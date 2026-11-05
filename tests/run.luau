-- Runs every spec in tests/specs (*.spec.luau, layer L1) and every scenario in tests/scenarios
-- (*.scenario.luau, layer L2) with Lune:
--   lune run tests/run                    all specs and scenarios
--   lune run tests/run snake              files whose name contains "snake"
--   lune run tests/run --tag economy      files that declare t.tag("economy")
--   lune run tests/run --layer L2         files that declare t.layer("L2") (a spec is L1 and a scenario L2 unless it says otherwise)
--   lune run tests/run gift --seed 17     run every t.forSeeds loop on seed 17 only (the failing-seed rerun)
--   lune run tests/run --budget 120       override the suite time budget (seconds)
-- Filters combine (all must match). Exits with code 1 if anything fails.
--
-- A spec file returns function(t). The `t` API (check, equal, deepEqual, near, throws, test, tag,
-- layer, forSeeds) is documented in lib/testkit.luau. The summary lists the fifteen slowest specs,
-- and the run fails if the whole suite takes longer than Testkit.SUITE_BUDGET_SECONDS.

local datetime = require("@lune/datetime")
local fs = require("@lune/fs")
local process = require("@lune/process")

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

local suiteStart = now()
local total, failed = 0, 0
local timings = {}
for _, file in files do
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
	table.insert(timings, { name = stem, seconds = seconds })
	total += run.count
	failed += #run.failures
	print(("%s %s (%d checks)"):format(if #run.failures == 0 then "PASS" else "FAIL", name, run.count))
	for _, f in run.failures do
		print("    x " .. f)
	end
	Loader.reset()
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
print(("suite %.1fs; slowest: %s"):format(elapsed, table.concat(slowest, ", ")))

local overBudget = Testkit.budgetMessage(elapsed, opts.budget or Testkit.SUITE_BUDGET_SECONDS)
if overBudget then
	print("FAIL " .. overBudget)
end
if failed > 0 or overBudget then
	process.exit(1)
end
