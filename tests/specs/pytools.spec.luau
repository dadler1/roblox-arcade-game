--!nonstrict
-- The PO / verifier Python tools: scripts/studio/sync-to-head.py (brings Studio's scripts to git HEAD through the
-- backup receiver's /src route) and scripts/po/closeout-drafts.py (drafts close-out Backlog cards from a verifier
-- report). Both test themselves (`python <script> selftest`: a temp git repo, a local fake receiver, and the report
-- fixtures in tests/fixtures/closeout/); this spec runs those and checks the docs point at the tools.
-- The real HTTP push into an open Studio place cannot run offline: only a verifier run proves it.

local fs = require("@lune/fs")
local process = require("@lune/process")

local function read(path: string): string
	return (string.gsub(fs.readFile(path), "\r\n", "\n"))
end

local function mentions(path: string, word: string): boolean
	return fs.isFile(path) and string.find(read(path), word, 1, true) ~= nil
end

return function(t)
	t.tag("docs", "process")

	for _, tool in { "scripts/studio/sync-to-head.py", "scripts/po/closeout-drafts.py" } do
		t.check(tool .. " exists", fs.isFile(tool))
		t.test(tool .. " selftest passes", function()
			local ok, res = pcall(process.exec, "python", { tool, "selftest" })
			t.check("python ran the selftest", ok)
			if ok then
				t.check(
					tool .. " selftest: " .. string.sub(res.stdout .. res.stderr, 1, 300),
					res.ok and string.find(res.stdout, "selftest passed", 1, true) ~= nil
				)
			end
		end)
	end

	t.test("closeout-drafts runs on the real reports without error and prints drafts only", function()
		for _, report in { "docs/reviews/1118-rerun-verify.md", "docs/reviews/bumper-fixes-verify.md" } do
			if fs.isFile(report) then
				local ok, res = pcall(process.exec, "python", { "scripts/po/closeout-drafts.py", report })
				t.check("ran on " .. report, ok)
				if ok then
					t.check(report .. " gives drafts: " .. string.sub(res.stderr, 1, 200), res.ok and string.find(res.stdout, "DRAFTS ONLY", 1, true) ~= nil)
				end
			end
		end
	end)

	t.check("the fixtures exist", fs.isFile("tests/fixtures/closeout/1118-rerun-verify.md") and fs.isFile("tests/fixtures/closeout/bumper-fixes-verify.md"))
	t.check("scripts/studio/README.md documents sync-to-head.py", mentions("scripts/studio/README.md", "sync-to-head.py"))
	t.check("docs/product/verifier-brief.md names sync-to-head.py", mentions("docs/product/verifier-brief.md", "sync-to-head.py"))
	t.check("docs/product/README.md documents closeout-drafts.py", mentions("docs/product/README.md", "closeout-drafts.py"))
	t.check("the po-closeout skill says to run closeout-drafts.py", mentions(".claude/skills/po-closeout/SKILL.md", "closeout-drafts.py"))
end
