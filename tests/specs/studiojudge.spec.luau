--!nonstrict
-- The visual release gate, judge half (R-0055, VG2): scripts/mockjudge/studio-audit.mjs runs the [M] rules on the measured rects of
-- a Studio capture (scripts/studio/gate-measure.luau) and feeds the same brief.mjs, aggregate.mjs and `mockjudge` agent as an HTML
-- mockup. It tests itself (`node scripts/mockjudge/studio-audit.mjs selftest`: a clean shot, a planted off-centre panel, overlap,
-- small text, a small tap target, a bad gap, a layer, the audit files, the verdict rule and brief.mjs reading the audit); this spec
-- runs that and checks the pieces exist. The judging itself (the Sonnet agents) cannot run offline.

local fs = require("@lune/fs")
local process = require("@lune/process")

return function(t)
	t.tag("docs", "process")

	for _, f in { "scripts/mockjudge/studio-audit.mjs", "scripts/studio/gate-measure.luau" } do
		t.check(f .. " exists", fs.isFile(f))
	end
	t.test("studio-audit selftest passes", function()
		local ok, res = pcall(process.exec, "node", { "scripts/mockjudge/studio-audit.mjs", "selftest" })
		t.check("node ran the selftest", ok)
		if ok then
			t.check(
				"studio-audit selftest: " .. string.sub(res.stdout .. res.stderr, 1, 400),
				res.ok and string.find(res.stdout, "selftest passed", 1, true) ~= nil
			)
		end
	end)
end
