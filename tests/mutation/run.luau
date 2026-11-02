--!nonstrict
-- Mutation sanity for the L2 scenarios (see tests/mutation/README.md):
--   lune run tests/mutation/run              every mutation in tests/mutation/mutations.luau
--   lune run tests/mutation/run shop         only mutations whose id contains "shop"
--
-- Works on a throwaway copy of src/, tests/ and tools/ in the system temp folder, so the working
-- tree (and a running Rojo sync) is never touched. For each mutation it first checks that the
-- scenario file passes unmutated, then applies the one-line change, runs that scenario file and
-- requires it to fail with the named scenario among the failures. Exits 1 if a mutation survives.

local datetime = require("@lune/datetime")
local fs = require("@lune/fs")
local process = require("@lune/process")

local mutations = require("./mutations")

local filter = process.args[1]

local function now(): number
	return datetime.now().unixTimestampMillis / 1000
end

local temp = process.env.TEMP or process.env.TMPDIR or "/tmp"
temp = string.gsub(temp, "\\", "/")
local root = ("%s/rbx-mutation-%d"):format(temp, math.floor(now()))
fs.writeDir(root)
for _, dir in { "src", "tests", "tools" } do
	fs.copy(dir, root .. "/" .. dir)
end

local function cleanup()
	pcall(fs.removeDir, root)
end

-- Runs one scenario file in the copy; returns exit ok and the combined output.
local function run(filterName: string): (boolean, string)
	local result = process.exec("lune", { "run", "tests/run", filterName }, { cwd = root })
	return result.ok, result.stdout .. result.stderr
end

local function countPlain(text: string, needle: string): number
	local count, at = 0, 1
	while true do
		local from, to = string.find(text, needle, at, true)
		if not from then
			return count
		end
		count += 1
		at = to + 1
	end
end

local baselines: { [string]: boolean } = {}
local rows = {}
local survivors = 0
local problems = 0

for _, mutation in mutations do
	if not filter or string.find(mutation.id, filter, 1, true) then
		local row = { id = mutation.id, caughtBy = mutation.caughtBy, status = "?", seconds = 0 }
		table.insert(rows, row)
		local started = now()
		local path = root .. "/" .. mutation.file
		local original = fs.readFile(path)
		if countPlain(original, mutation.find) ~= 1 then
			row.status = "STALE (the find text occurs " .. countPlain(original, mutation.find) .. " times)"
			problems += 1
		else
			if baselines[mutation.runs] == nil then
				local ok = run(mutation.runs)
				baselines[mutation.runs] = ok
			end
			if not baselines[mutation.runs] then
				row.status = "BASELINE FAILS (" .. mutation.runs .. " fails unmutated)"
				problems += 1
			else
				local start, finish = string.find(original, mutation.find, 1, true)
				local mutated = string.sub(original, 1, start - 1) .. mutation.replace .. string.sub(original, finish + 1)
				fs.writeFile(path, mutated)
				local ok, output = run(mutation.runs)
				fs.writeFile(path, original) -- back to the original, always, before anything else
				if ok then
					row.status = "SURVIVED (the scenarios still pass)"
					survivors += 1
				elseif string.find(output, "[" .. mutation.caughtBy, 1, true) then
					row.status = "caught"
					for line in string.gmatch(output, "[^\r\n]+") do
						if string.find(line, "[" .. mutation.caughtBy, 1, true) then
							row.detail = string.sub(string.gsub(line, "^%s*x %[[^%]]*%]%s*", ""), 1, 90)
							break
						end
					end
				else
					row.status = "FAILED, BUT NOT BY THE NAMED SCENARIO"
					survivors += 1
				end
			end
		end
		row.seconds = now() - started
	end
end

cleanup()

print("")
print(("%-26s %-44s %s"):format("mutation", "status", "seconds"))
for _, row in rows do
	print(("%-26s %-44s %.1f"):format(row.id, row.status, row.seconds))
	if row.detail then
		print("    first failing check: " .. row.detail)
	end
end
print("")
print(("%d mutations, %d survived or were caught by the wrong scenario, %d could not run"):format(#rows, survivors, problems))
if survivors > 0 or problems > 0 then
	process.exit(1)
end
