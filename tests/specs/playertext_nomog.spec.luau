-- R-0064 (card aura-arcade-name): the public name is "Aura Arcade" and no player-facing text says "mog". Every string
-- literal in src/ is read (comments are not). Internal names keep the word: ids such as "mog", instance names, remotes
-- ("MogState"), module paths and log lines that start with a tag such as "[Mog]". A "Mog" on a "Text =" line is player text.
-- src/shared/VenueText.luau holds the retired sign words as keys, so it is read apart and only its replacements are checked.

local fs = require("@lune/fs")

local RETIRED_MODULE = "src/shared/VenueText.luau"
local OLD_NAMES = { "mog arcade", "board game hangout" }
-- The forms of the word a player could read.
local FORMS = { "mog", "mogs", "mogged", "mogging", "mogger", "moggers", "moggable" }
-- Literals that are exactly an internal id or name.
local INTERNAL = { ["mog"] = true, ["Mog"] = true }

-- The string literals of a Luau source with their line numbers. Comments are skipped.
local function literals(source: string): { { text: string, line: number } }
	local out = {}
	local i, line, n = 1, 1, #source
	local function advance(to: number)
		local _, breaks = string.gsub(string.sub(source, i, to - 1), "\n", "")
		line += breaks
		i = to
	end
	while i <= n do
		local c = string.sub(source, i, i)
		local comment = string.sub(source, i, i + 1) == "--"
		local start = if comment then i + 2 else i
		local level = string.match(source, "^%[(=*)%[", start)
		if level then
			local from = start + #level + 2
			local close = string.find(source, "]" .. level .. "]", from, true) or n + 1
			if not comment then
				table.insert(out, { text = string.sub(source, from, close - 1), line = line })
			end
			advance(close + #level + 2)
		elseif comment then
			advance(string.find(source, "\n", i, true) or n + 1)
		elseif c == '"' or c == "'" or c == "`" then
			local j = i + 1
			while j <= n do
				local d = string.sub(source, j, j)
				if d == "\\" then
					j += 2
				elseif d == c then
					break
				else
					j += 1
				end
			end
			table.insert(out, { text = string.sub(source, i + 1, j - 1), line = line })
			advance(j + 1)
		else
			advance(i + 1)
		end
	end
	return out
end

-- True when the source line gives the literal to a Text property, so a player reads it.
local function isTextLine(line: string): boolean
	return string.match(line, "%f[%a]%a*Text%s*=") ~= nil
end

local function saysMog(text: string, sourceLine: string?): boolean
	local internal = INTERNAL[text] and not (text == "Mog" and sourceLine ~= nil and isTextLine(sourceLine))
	if internal or string.match(text, "^%[%a+%]") then
		return false
	end
	for word in string.gmatch(string.lower(text), "[%w_]+") do
		if table.find(FORMS, word) then
			return true
		end
	end
	return false
end

local function oldName(text: string): boolean
	local lower = string.lower(text)
	for _, name in OLD_NAMES do
		if string.find(lower, name, 1, true) then
			return true
		end
	end
	return false
end

local function sources(dir: string, out: { string })
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			sources(path, out)
		elseif string.match(name, "%.luau$") then
			table.insert(out, path)
		end
	end
	return out
end

-- A stand-in for an Instance tree: only what VenueText reads.
local function node(class: string, text: string?, children: { any }?)
	local self = { ClassName = class, Text = text, children = children or {} }
	function self:IsA(name: string)
		return self.ClassName == name
	end
	function self:GetDescendants()
		local out = {}
		local function walk(parent)
			for _, child in parent.children do
				table.insert(out, child)
				walk(child)
			end
		end
		walk(self)
		return out
	end
	return self
end

return function(t)
	-- The scanner itself.
	t.test("the scanner reads strings and skips comments", function()
		local found = literals('-- "mog"\nlocal a = "one" --[[ "mog" ]]\nlocal b = [[two]] .. `three {a}` .. \'f\\\'our\'')
		local texts = {}
		for _, entry in found do
			table.insert(texts, entry.text)
		end
		t.deepEqual("literals", texts, { "one", "two", "three {a}", "f\\'our" })
		t.equal("line of the first", found[1].line, 2)
		t.equal("line of the second", found[2].line, 3)
	end)

	t.test("the word is found in player text and not in internal names", function()
		for _, text in { "Finish 1 mog", "MOG ARENA", "Mog Arcade", "%s wins the mog!", "Mogged", "Off in mogs" } do
			t.check("player text: " .. text, saysMog(text))
		end
		for _, text in { "mog", "Mog", "MogState", "door_mog", "finishMog", "MogArena", "[Mog] report", "among us" } do
			t.check("internal or other: " .. text, not saysMog(text))
		end
		t.check("a Text label that says Mog", saysMog("Mog", 'Text = "Mog",'))
		t.check("a gui name that says Mog", not saysMog("Mog", 'Name = "Mog",'))
		t.check("a bracket that is not a log tag", saysMog("[ mog ] now"))
	end)

	t.test('no player-facing string in src says "mog" or an old game name (R-0064)', function()
		local bad = {}
		for _, path in sources("src", {}) do
			if path ~= RETIRED_MODULE then
				local source = fs.readFile(path)
				local lines = string.split(source, "\n")
				for _, entry in literals(source) do
					if saysMog(entry.text, lines[entry.line]) or oldName(entry.text) then
						table.insert(bad, ("%s:%d %q"):format(path, entry.line, entry.text))
					end
				end
			end
		end
		table.sort(bad)
		t.equal("player-facing strings with a retired word:\n" .. table.concat(bad, "\n"), #bad, 0)
	end)

	t.test('the facade sign names the game "Aura Arcade"', function()
		local plan = fs.readFile("src/shared/ArcadeDressPlan.luau")
		t.check("the facade board text", string.find(plan, 'text = "AURA ARCADE"', 1, true) ~= nil)
	end)

	-- The saved venue is not in git, so its signs keep old words until the server rewrites them at boot.
	t.test("retired sign words in a saved venue are rewritten", function()
		local VenueText = t.load(RETIRED_MODULE)
		for old, new in VenueText.Replacements do
			t.check("a replacement says no retired word: " .. new, not saysMog(new) and not oldName(new))
			t.check("no replacement chains from " .. old, VenueText.Replacements[new] == nil)
		end
		local shadow = node("TextLabel", "MOG ARCADE")
		local front = node("TextLabel", "MOG ARCADE")
		local screen = node("TextLabel", "NEXT MOG")
		local title = node("TextLabel", "MOG ARENA")
		local other = node("TextLabel", "PRIZE HALL")
		local folder = node("Folder", "MOG ARCADE") -- not a text object: left alone
		local venue = node("Folder", nil, { node("Model", nil, { shadow, front, screen, title }), other, folder })
		t.equal("labels rewritten", VenueText.refresh(venue), 4)
		t.equal("facade shadow", shadow.Text, "AURA ARCADE")
		t.equal("facade front", front.Text, "AURA ARCADE")
		t.equal("screen header", screen.Text, "NEXT BATTLE")
		t.equal("screen title", title.Text, "AURA ARENA")
		t.equal("another sign", other.Text, "PRIZE HALL")
		t.equal("a non-text object", folder.Text, "MOG ARCADE")
		t.equal("a second pass changes nothing", VenueText.refresh(venue), 0)
	end)

	t.test("Venue.ensure rewrites the saved signs before any early return", function()
		local source = fs.readFile("src/server/Venue.luau")
		local ensure = string.find(source, "function Venue.ensure()", 1, true) :: number
		local call = string.find(source, "VenueText.refresh(venue)", ensure, true)
		local early = string.find(source, "if not layoutMatches(venue)", ensure, true) :: number
		t.check("the call exists and comes first", call ~= nil and call < early)
	end)
end
