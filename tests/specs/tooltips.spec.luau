-- Tooltip lister (lesson (b), docs/quality-lessons.md 2026-11-04: "the hover tooltips just repeat the label and run off the screen").
-- The rule: a tooltip exists only when it tells the player something the visible label does not. Nothing scanned for tooltips before, so
-- this spec lists every place in src that can make one and fails when a new one appears without a reviewed entry:
--   * the door name pill: Config.Doors.Labels[id] (shown on hover and press-and-hold) or a `label` passed to Doors.add;
--   * a Roblox Tool's hover text: `.ToolTip = `;
--   * any other `ToolTip` or `Tooltip` word in code (a new hover widget).
-- It checks the words, not the screen: that a tooltip stays inside the viewport on all three devices and is absent on touch is a Studio
-- check (the ui-reviewer rubric lines R5 and R10).

local fs = require("@lune/fs")

-- Files that may name a tooltip in code, each with why. A new file needs a line here, so a reviewer sees it and asks whether the tooltip
-- says more than the label.
local REVIEWED: { [string]: string } = {
	-- UNREVIEWED against the lesson: Tool.Name is "<snack> (<uses>)" and ToolTip is "<snack>", so the hover text repeats the label without
	-- the count. Open item in docs/reviews/offline-tooling-docs-build.md; a builder card drops it or makes it say more (what the snack does).
	["src/server/SnackService.luau"] = "Backpack hover text of a snack Tool (repeats the name: open item)",
}

local function read(path: string): string
	return (string.gsub(fs.readFile(path), "\r\n", "\n"))
end

-- The code of a line: everything before a `--` comment (a `--` inside a string is rare enough here to ignore).
local function codeOf(line: string): string
	local cut = string.find(line, "--", 1, true)
	return if cut then string.sub(line, 1, cut - 1) else line
end

local function luauFiles(dir: string, out: { string })
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			luauFiles(path, out)
		elseif string.match(name, "%.luau$") then
			table.insert(out, path)
		end
	end
end

-- Lower case letters and digits only, so "Spin!" and "spin" compare equal.
local function plain(text: string): string
	return (string.gsub(string.lower(text), "[^%w]", ""))
end

return function(t)
	t.tag("ui", "lessons")
	local Config = t.load("src/shared/Config.luau")
	local Doors = Config.Doors

	t.test("every door name pill says more than the word under the door", function()
		local known = {}
		for _, id in Doors.Order do
			known[id] = true
		end
		local listed = 0
		for id, label in Doors.Labels do
			listed += 1
			t.check("Labels." .. id .. " names a door that exists", known[id] == true)
			t.check("Labels." .. id .. " is a non-empty string", type(label) == "string" and #label > 0)
			t.check(
				("Labels.%s (%q) is not the door's own word (%q)"):format(id, tostring(label), tostring(Doors.Words[id])),
				plain(tostring(label)) ~= plain(tostring(Doors.Words[id] or ""))
			)
		end
		-- The list is empty today on purpose (Daniel, 2026-11-03: every label that repeated the word was noise). A new entry is allowed,
		-- but it is a change a reviewer must see, so the count is pinned.
		t.equal("Config.Doors.Labels entries (empty on purpose; raise this number only with a label that says more than the word)", listed, 0)
		for _, id in Doors.Order do
			t.check("door " .. id .. " has its word under it", type(Doors.Words[id]) == "string" and #Doors.Words[id] > 0)
		end
	end)

	t.test("no door is added with a label of its own", function()
		local files: { string } = {}
		luauFiles("src/client", files)
		for _, path in files do
			local n = 0
			for line in string.gmatch(read(path), "[^\n]+") do
				n += 1
				local code = codeOf(line)
				if string.find(code, "Doors.add(", 1, true) and string.find(code, "label", 1, true) then
					t.check(path .. ":" .. n .. " passes a label to Doors.add: a tooltip must say more than the word, add it to Config.Doors.Labels", false)
				end
			end
		end
		t.check(
			"Door.luau reads the label only from Config.Doors.Labels or opts.label",
			string.find(read("src/client/Door.luau"), "D.Labels[opts.id] or opts.label", 1, true) ~= nil
		)
	end)

	t.test("the tooltip lister: every file that names a tooltip in code is reviewed", function()
		local files: { string } = {}
		luauFiles("src", files)
		local found: { [string]: number } = {}
		for _, path in files do
			local n = 0
			for line in string.gmatch(read(path), "[^\n]+") do
				if string.find(string.lower(codeOf(line)), "tooltip", 1, true) then
					n += 1
				end
			end
			if n > 0 then
				found[path] = n
			end
		end
		for path, n in found do
			t.check(
				("%s names a tooltip %d time(s) and is not in REVIEWED: say in the card why it tells the player more than the label, then add it here"):format(
					path,
					n
				),
				REVIEWED[path] ~= nil
			)
		end
		for path in REVIEWED do
			t.check(path .. " is in REVIEWED but no longer names a tooltip: remove the entry", found[path] ~= nil)
		end
		t.check("the lister reads the source (src has Luau files)", #files > 100)
	end)

	t.test("a Tool tooltip is set from one place", function()
		local tool = read("src/server/SnackService.luau")
		local count = 0
		for _ in string.gmatch(tool, "%.ToolTip%s*=") do
			count += 1
		end
		t.equal("SnackService sets ToolTip once", count, 1)
	end)
end
