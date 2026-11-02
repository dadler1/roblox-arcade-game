-- The mutation list (tests/mutation/mutations.luau) must stay in step with the code it mutates:
-- every `find` text occurs exactly once in its file, the scenario file it runs exists, and the
-- scenario it expects to fail is really named in that file. A stale entry would otherwise report
-- "survived" or "not found" only when someone next runs the (slow) mutation runner.

local fs = require("@lune/fs")
local mutations = require("../mutation/mutations")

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

return function(t)
	t.tag("meta", "mutation")

	t.check("there are at least eight mutations", #mutations >= 8)
	local ids = {}
	for _, m in mutations do
		t.check(("mutation id %s is unique"):format(m.id), not ids[m.id])
		ids[m.id] = true
		t.check(("%s has a bug description"):format(m.id), type(m.bug) == "string" and #m.bug > 10)
		t.check(("%s changes the text (find ~= replace)"):format(m.id), m.find ~= m.replace)

		t.check(("%s: %s exists"):format(m.id, m.file), fs.isFile(m.file))
		if fs.isFile(m.file) then
			t.equal(("%s: its find text occurs once in %s"):format(m.id, m.file), countPlain(fs.readFile(m.file), m.find), 1)
		end

		local scenarioFile = "tests/scenarios/" .. m.runs .. ".luau"
		t.check(("%s: %s exists"):format(m.id, scenarioFile), fs.isFile(scenarioFile))
		if fs.isFile(scenarioFile) then
			t.check(("%s: the scenario file names '%s'"):format(m.id, m.caughtBy), countPlain(fs.readFile(scenarioFile), m.caughtBy) >= 1)
		end
	end
end
