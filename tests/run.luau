-- Runs every spec in tests/specs with Lune:
--   lune run tests/run            (all specs)
--   lune run tests/run snake      (specs whose file name contains "snake")
--
-- A spec file returns function(t) and calls t.check(name, condition) or
-- t.equal(name, actual, expected). Exits with code 1 if anything fails.

local fs = require("@lune/fs")
local process = require("@lune/process")

local Loader = require("./lib/loader")

local filter = process.args[1]
local files = {}
for _, name in fs.readDir("tests/specs") do
	if string.match(name, "%.spec%.luau$") and (not filter or string.find(name, filter, 1, true)) then
		table.insert(files, name)
	end
end
table.sort(files)

local total, failed = 0, 0
for _, name in files do
	local spec = require("./specs/" .. string.gsub(name, "%.luau$", ""))
	local fileFailures = {}
	local count = 0
	local t = {
		check = function(label: string, condition: any)
			count += 1
			if not condition then
				table.insert(fileFailures, label)
			end
		end,
		equal = function(label: string, actual: any, expected: any)
			count += 1
			if actual ~= expected then
				table.insert(fileFailures, ("%s (got %s, expected %s)"):format(label, tostring(actual), tostring(expected)))
			end
		end,
		load = Loader.require,
		clock = Loader.clock,
		Vector2 = Loader.Vector2,
		Random = Loader.Random,
	}
	local ok, err = pcall(spec, t)
	if not ok then
		table.insert(fileFailures, "crashed: " .. tostring(err))
	end
	total += count
	failed += #fileFailures
	print(("%s %s (%d checks)"):format(if #fileFailures == 0 then "PASS" else "FAIL", name, count))
	for _, f in fileFailures do
		print("    x " .. f)
	end
	Loader.reset()
end

print(("\n%d checks, %d failed, %d spec files"):format(total, failed, #files))
if failed > 0 then
	process.exit(1)
end
