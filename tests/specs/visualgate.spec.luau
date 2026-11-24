--!nonstrict
-- The visual release gate, page half (R-0055, VG3): scripts/visual-gate.py files captures and writes docs/releases/<label>/review.html.
-- It tests itself (`python scripts/visual-gate.py selftest`: a baseline and a second set with one moved button, the page's look list,
-- the embedded pictures, the contact sheet); this spec runs that and checks the docs carry the "run the gate before a publish" line.

local fs = require("@lune/fs")
local process = require("@lune/process")

local function read(path: string): string
	return (string.gsub(fs.readFile(path), "\r\n", "\n"))
end

return function(t)
	t.tag("docs", "process")

	t.check("scripts/visual-gate.py exists", fs.isFile("scripts/visual-gate.py"))
	t.test("visual-gate selftest passes", function()
		local ok, res = pcall(process.exec, "python", { "scripts/visual-gate.py", "selftest" })
		t.check("python ran the selftest", ok)
		if ok then
			t.check(
				"visual-gate selftest: " .. string.sub(res.stdout .. res.stderr, 1, 400),
				res.ok and string.find(res.stdout, "selftest passed", 1, true) ~= nil
			)
		end
	end)
	for _, doc in { "docs/launch-checklist.md", "docs/workflow.md" } do
		t.check(
			doc .. " says to run the visual release gate before a publish",
			string.find(read(doc), "run the visual release gate and open the page", 1, true) ~= nil
		)
	end
	t.check("docs/releases/README.md exists", fs.isFile("docs/releases/README.md"))
end
