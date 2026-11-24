--!nonstrict
-- The visual release gate (R-0055): scripts/visual-diff.py compares two golden shot sets and tests/golden-shots.json
-- lists the shots. The Python tool tests itself (`python scripts/visual-diff.py selftest`: a baseline, a second set with no
-- change, a moved button, JPEG noise, a mask, new/removed/resized shots, and the shot list's shape); this spec runs it.
-- The Studio half (the captures) cannot run offline: docs/reviews/visual-release-gate-build.md has the run.

local fs = require("@lune/fs")
local process = require("@lune/process")

return function(t)
	t.tag("docs", "process")

	t.check("scripts/visual-diff.py exists", fs.isFile("scripts/visual-diff.py"))
	t.check("tests/golden-shots.json exists", fs.isFile("tests/golden-shots.json"))
	t.test("visual-diff selftest passes", function()
		local ok, res = pcall(process.exec, "python", { "scripts/visual-diff.py", "selftest" })
		t.check("python ran the selftest", ok)
		if ok then
			t.check(
				"visual-diff selftest: " .. string.sub(res.stdout .. res.stderr, 1, 400),
				res.ok and string.find(res.stdout, "selftest passed", 1, true) ~= nil
			)
		end
	end)
end
