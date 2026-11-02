-- tools/rbxtest is the reusable testing kit and must not name this game: no game, station or
-- character names anywhere under it, except in the explicit forbidden-words list in its README
-- (which is how a new game learns what to replace). This spec greps every file and file name.

local fs = require("@lune/fs")

local KIT = "tools/rbxtest"
local README = KIT .. "/README.md"
local LIST_START = "<!-- forbidden-words:start -->"
local LIST_END = "<!-- forbidden-words:end -->"

-- This game's identifiers (case-sensitive). A new game replaces this list with its own.
local FORBIDDEN = { "Mog", "Arcade", "Snake", "Tournament", "Regular", "Hangout", "Snack", "Bagel" }

local function findForbidden(text: string): { string }
	local found = {}
	for _, word in FORBIDDEN do
		if string.find(text, word, 1, true) then
			table.insert(found, word)
		end
	end
	return found
end

-- The text with the README's explicit forbidden-words list cut out.
local function withoutList(text: string): string
	local from = string.find(text, LIST_START, 1, true)
	local to = string.find(text, LIST_END, 1, true)
	if from and to and to > from then
		return string.sub(text, 1, from - 1) .. string.sub(text, to + #LIST_END)
	end
	return text
end

local function walk(dir: string, visit: (path: string, isDir: boolean) -> ())
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			visit(path, true)
			walk(path, visit)
		else
			visit(path, false)
		end
	end
end

return function(t)
	t.tag("meta")

	-- The scanner itself.
	do
		t.deepEqual("a clean text has nothing", findForbidden("scheduler, fakes, scenario DSL"), {})
		t.deepEqual("a game name is found", findForbidden("run the Tournament scenario"), { "Tournament" })
		t.deepEqual("matching is case-sensitive", findForbidden("a regular expression, a snake_case name"), {})
		local text = "intro\n" .. LIST_START .. "\nMog, Arcade\n" .. LIST_END .. "\noutro"
		t.equal("the explicit list is cut out of the README", withoutList(text), "intro\n\noutro")
		t.deepEqual("and only the list is excused", findForbidden(withoutList(text .. " Snake")), { "Snake" })
	end

	t.check("the kit folder exists", fs.isDir(KIT))
	t.check("the kit README exists", fs.isFile(README))
	local readme = fs.readFile(README)
	t.check(
		"the README has the explicit forbidden-words list",
		string.find(readme, LIST_START, 1, true) ~= nil and string.find(readme, LIST_END, 1, true) ~= nil
	)
	local listed = string.sub(readme, (string.find(readme, LIST_START, 1, true) or 1), (string.find(readme, LIST_END, 1, true) or 1))
	for _, word in FORBIDDEN do
		t.check("the README lists " .. word, string.find(listed, word, 1, true) ~= nil)
	end

	local scanned = 0
	walk(KIT, function(path, isDir)
		for _, word in findForbidden(path) do
			t.check(("%s: the name mentions %s"):format(path, word), false)
		end
		if not isDir then
			scanned += 1
			local text = fs.readFile(path)
			if path == README then
				text = withoutList(text)
			end
			for _, word in findForbidden(text) do
				t.check(("%s mentions %s (kit files stay game-neutral)"):format(path, word), false)
			end
		end
	end)
	t.check(("scanned the kit files (%d)"):format(scanned), scanned >= 3)
end
