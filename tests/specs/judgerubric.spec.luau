-- Judge v2 (R-0042, docs/product/judge-v2.md): every line of both UI rubrics says how it is decided. A line is tagged [M] (measured by a rule of
-- scripts/mockjudge/run.mjs, named M1 to M9) or [J] (judged pairwise against an anchor; it needs a checklist in scripts/mockjudge/checklist.json).
-- This spec only reads files (no browser, no Chrome), so it stays fast; the script itself is exercised by `node scripts/mockjudge/plant.mjs`.

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")

local RUBRICS = {
	{ name = "hangout", file = "docs/product/hangout-ui-rubric.md", prefix = "H", count = 12 },
	{ name = "arcade", file = "docs/product/arcade-retro-rubric.md", prefix = "A", count = 15 },
}
local RULE_IDS = { "M1", "M2", "M3", "M4", "M5", "M6", "M7", "M8", "M9" }

local function read(path: string): string
	return (string.gsub(fs.readFile(path), "\r\n", "\n"))
end

-- The rubric's table rows: id -> { tag = "M" | "J" | nil, rules = { "M1", ... } }
local function rubricRows(text: string, prefix: string): { [string]: { tag: string?, rules: { string } } }
	local rows = {}
	for line in string.gmatch(text, "[^\n]+") do
		local cells = string.split(line, " | ")
		local id = string.match(cells[1], "^| (" .. prefix .. "%d+)$")
		if id then
			local cell = cells[3] or ""
			local tag = string.match(cell, "^%[([MJ])%]")
			local rules = {}
			for rule in string.gmatch(cell, "M%d+") do
				table.insert(rules, rule)
			end
			rows[id] = { tag = tag, rules = rules }
		end
	end
	return rows
end

return function(t)
	t.tag("docs", "process")
	local run = read("scripts/mockjudge/run.mjs")
	local checklist = serde.decode("json", fs.readFile("scripts/mockjudge/checklist.json"))

	-- run.mjs implements M1 to M9 -----------------------------------------------------------------------------------------
	t.test("run.mjs implements every rule M1 to M9", function()
		for _, rule in RULE_IDS do
			t.check(rule .. " is in the RULES table", string.find(run, "\n\t" .. rule .. ': "', 1, true) ~= nil)
			t.check(rule .. " has a section in the in-page audit", string.find(run, "// " .. rule .. " ", 1, true) ~= nil)
		end
		t.check(
			"the audit exits 1 on a FAIL and 2 when it cannot run",
			string.find(run, "process.exitCode = failed.length", 1, true) ~= nil and string.find(run, "Chrome not found", 1, true) ~= nil
		)
		t.check("UNKNOWN is its own status for contrast over an image", string.find(run, "UNKNOWN", 1, true) ~= nil)
	end)

	-- both rubrics are tagged ----------------------------------------------------------------------------------------------
	for _, rubric in RUBRICS do
		t.test(rubric.name .. " rubric: every line is tagged M or J", function()
			local rows = rubricRows(read(rubric.file), rubric.prefix)
			local found = 0
			for i = 1, rubric.count do
				local id = rubric.prefix .. i
				local row = rows[id]
				t.check(id .. " exists in the rubric", row ~= nil)
				if row then
					found += 1
					t.check(id .. " is tagged [M] or [J] in the Decided by column", row.tag ~= nil)
					if row.tag == "M" then
						t.check(id .. " [M] names at least one script rule", #row.rules > 0)
						for _, rule in row.rules do
							t.check(
								id .. " names " .. rule .. " which run.mjs implements",
								table.find(RULE_IDS, rule) ~= nil and string.find(run, "\n\t" .. rule .. ': "', 1, true) ~= nil
							)
						end
					elseif row.tag == "J" then
						t.check(id .. " [J] names no script rule", #row.rules == 0)
						local lines = checklist.rubrics[rubric.name].lines
						t.check(id .. " [J] has a checklist with questions in checklist.json", lines[id] ~= nil and #lines[id].questions > 0)
					end
				end
			end
			t.equal("every line of the rubric was read", found, rubric.count)
			local extra = 0
			for _ in rows do
				extra += 1
			end
			t.equal("the rubric has no line this spec does not know", extra, rubric.count)
		end)
	end

	t.test("checklist.json has no entry for a measured or unknown line", function()
		for _, rubric in RUBRICS do
			local rows = rubricRows(read(rubric.file), rubric.prefix)
			for id in checklist.rubrics[rubric.name].lines do
				t.check(id .. " in the checklist is a [J] line", rows[id] ~= nil and rows[id].tag == "J")
			end
		end
	end)

	-- the protocol and the calibration exist -------------------------------------------------------------------------------
	t.test("docs/product/judge-v2.md describes the protocol", function()
		t.check("the protocol file exists", fs.isFile("docs/product/judge-v2.md"))
		local doc = read("docs/product/judge-v2.md")
		for _, phrase in { "pairwise", "anchor", "Sonnet", "both orders", "FACTS", "median", "plant.mjs", "run.mjs" } do
			t.check("judge-v2.md mentions " .. phrase, string.find(doc, phrase, 1, true) ~= nil)
		end
		t.equal("three judges in the checklist", checklist.judges, 3)
	end)

	t.test("the calibration pieces exist", function()
		for _, path in
			{
				"scripts/mockjudge/plant.mjs",
				"scripts/mockjudge/fixtures/good.html",
				"scripts/mockjudge/brief.mjs",
				"scripts/mockjudge/aggregate.mjs",
				"scripts/mockjudge/README.md",
				"scripts/mockjudge/sample.mjs",
				"scripts/mockjudge/selftest.mjs",
				"scripts/mockjudge/fixtures/adapter-with-data-frame.html",
				".claude/agents/mockjudge.md",
				"scripts/mockjudge/anchors/README.md",
				"scripts/mockjudge/anchors/arcade-snake-750x381.png",
				"scripts/mockjudge/anchors/wheel-reveal-750x381.jpg",
				"docs/reviews/judge-v2-calibration.md",
			}
		do
			t.check(path .. " exists", fs.isFile(path))
		end
		local plant = read("scripts/mockjudge/plant.mjs")
		for _, defect in
			{
				"overlap",
				"offcentre-icon-6px",
				"small-text-12px",
				"tap-36px",
				"flat-button",
				"no-label",
				"fully-clipped",
				"low-opacity",
				"own-text-vs-icon",
				"tap-just-under-44",
				"self-exempt-share",
				"skip-hides-text",
				"svg-small-text",
				"svg-dim-text",
				"input-dim-text",
				"sibling-parity",
			}
		do
			t.check("plant.mjs plants " .. defect, string.find(plant, 'name: "' .. defect .. '"', 1, true) ~= nil)
		end
		local cal = read("docs/reviews/judge-v2-calibration.md")
		t.check("the calibration record has a caught/missed table", string.find(cal, "CAUGHT", 1, true) ~= nil and string.find(cal, "false", 1, true) ~= nil)
	end)

	-- the planted-defect check runs on every commit (scripts/check.sh) and the signal cleanup is probed ------------------------------
	t.test("check.sh runs the planted-defect page and plant.mjs probes the signal cleanup", function()
		local checkSh = read("scripts/check.sh")
		t.check("check.sh runs plant.mjs --quick", string.find(checkSh, "scripts/mockjudge/plant.mjs --quick", 1, true) ~= nil)
		t.check(
			"a planted defect that is not reported fails check.sh",
			string.find(checkSh, "planted-defect", 1, true) ~= nil and string.find(checkSh, "failed=1", 1, true) ~= nil
		)
		local plant = read("scripts/mockjudge/plant.mjs")
		t.check("plant.mjs probes SIGINT and SIGTERM cleanup", string.find(plant, '"SIGINT", "SIGTERM"', 1, true) ~= nil)
		t.check("plant.mjs has the quick mode", string.find(plant, '"--quick"', 1, true) ~= nil)
	end)

	-- the browserless self-test of the judge tooling (aggregate majority, brief anchors and note, sample ties, out folder ownership)
	t.test("selftest.mjs passes (no browser)", function()
		local ok, res = pcall(process.exec, "node", { "scripts/mockjudge/selftest.mjs" })
		t.check("node ran the self-test", ok)
		if ok then
			t.check("the self-test passed: " .. string.sub(res.stdout .. res.stderr, 1, 300), res.ok)
		end
	end)
end
