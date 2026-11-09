--!nonstrict
-- The multi-agent coordination kit: the Python tools exist, the protocol doc
-- exists, and CLAUDE.md and every agent file point at it. The tools test
-- themselves: python scripts/agent-claims.py selftest and commit-lock.py selftest.

local fs = require("@lune/fs")

local DOC = "docs/agent-coordination.md"
local AGENT_DIR = ".claude/agents"

return function(t)
	for _, path in { "scripts/agent-claims.py", "scripts/commit-lock.py" } do
		t.check(path .. " exists", fs.isFile(path))
		if fs.isFile(path) then
			t.check(path .. " has a selftest", fs.readFile(path):find("selftest", 1, true) ~= nil)
		end
	end

	t.check(DOC .. " exists", fs.isFile(DOC))
	if fs.isFile(DOC) then
		local doc = fs.readFile(DOC)
		for _, word in { "agent-claims.py", "commit-lock.py", "studio-lock.py", "SendMessage" } do
			t.check(DOC .. " mentions " .. word, doc:find(word, 1, true) ~= nil)
		end
	end

	t.check("CLAUDE.md has a Working together section", fs.readFile("CLAUDE.md"):find("**Working together**", 1, true) ~= nil)
	t.check("CLAUDE.md points at " .. DOC, fs.readFile("CLAUDE.md"):find(DOC, 1, true) ~= nil)

	for _, name in fs.readDir(AGENT_DIR) do
		-- mockjudge.md is the lean judge (no project context, Read and Write only, never edits the tree): exempt.
		if name:match("%.md$") and name ~= "mockjudge.md" then
			t.check(name .. " mentions " .. DOC, fs.readFile(AGENT_DIR .. "/" .. name):find(DOC, 1, true) ~= nil)
		end
	end

	local ignore = fs.readFile(".gitignore")
	t.check(
		".gitignore covers the claims and commit lock files",
		ignore:find(".agent-claims.json", 1, true) ~= nil and ignore:find(".commit-lock", 1, true) ~= nil
	)
end
