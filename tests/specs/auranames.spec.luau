-- The aura rename (card aura-battles, phase P0): no text a player can read says "mog" any more. Every string literal in src/ is
-- scanned (comments, log lines, asserts and exact id literals such as "mog" are not player text). The internal names stay on
-- purpose (module names, remotes, tags, saved keys, instance names): see the KEEP list in docs/cards/aura-battles.md.

local fs = require("@lune/fs")

-- Files whose rename is applied by the session that holds them (docs/agent-coordination.md); each is removed from this list in
-- the commit that renames its text. A pending file that is already clean fails the spec ("remove it from PENDING"), so the list cannot go stale.
local PENDING = {}

-- Holds the retired sign words as lookup keys, to rewrite signs in a saved venue; playertext_nomog.spec checks its values.
local RETIRED_WORDS = "src/shared/VenueText.luau"

-- Lines that are log or assert text for developers, not player text.
local DEV_CALLS = { "warn(", "print(", "assert(", "error(" }

local ID_LINES = { 'Name = "Mog"', "Modal.watch(", '"Mog" ..' }

local function isKnownId(line: string): boolean
	for _, pattern in ID_LINES do
		if string.find(line, pattern, 1, true) then
			return true
		end
	end
	return false
end

local function isWordChar(c: string): boolean
	return c ~= "" and string.match(c, "[%w_]") ~= nil
end

-- True when `text` holds the word mog, mogs, mogged or mogging (not MogService, door_mog, Mogul).
local function hasMogWord(text: string): boolean
	local lower = string.lower(text)
	local from = 1
	while true do
		local s, e = string.find(lower, "mog", from, true)
		if not s then
			return false
		end
		if not isWordChar(string.sub(lower, s - 1, s - 1)) then
			for _, suffix in { "", "s", "ged", "ging" } do
				local after = string.sub(lower, e + 1, e + #suffix)
				if after == suffix and not isWordChar(string.sub(lower, e + #suffix + 1, e + #suffix + 1)) then
					return true
				end
			end
		end
		from = e + 1
	end
end

-- The string literals of one line, outside comments. `state.block` carries an open --[[ comment across lines.
local function literalsOf(line: string, state: { block: boolean }): { string }
	local out = {}
	local i, n = 1, #line
	while i <= n do
		if state.block then
			local close = string.find(line, "]]", i, true)
			if not close then
				return out
			end
			state.block = false
			i = close + 2
		else
			local c = string.sub(line, i, i)
			if c == "-" and string.sub(line, i, i + 1) == "--" then
				if string.sub(line, i, i + 3) == "--[[" then
					state.block = true
					i += 4
				else
					return out
				end
			elseif c == '"' or c == "'" then
				local j = i + 1
				while j <= n do
					local d = string.sub(line, j, j)
					if d == "\\" then
						j += 2
					elseif d == c then
						break
					else
						j += 1
					end
				end
				table.insert(out, string.sub(line, i + 1, j - 1))
				i = j + 1
			else
				i += 1
			end
		end
	end
	return out
end

local function luauFiles(dir: string, found: { string })
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			luauFiles(path, found)
		elseif string.sub(name, -5) == ".luau" then
			table.insert(found, path)
		end
	end
end

-- The player-facing "mog" literals of one source text, as { { line = n, text = literal } }.
local function offenders(source: string): { { line: number, text: string } }
	local found = {}
	local state = { block = false }
	local n = 0
	for line in string.gmatch(source .. "\n", "([^\n]*)\n") do
		n += 1
		local dev = false
		for _, call in DEV_CALLS do
			if string.find(line, call, 1, true) then
				dev = true
			end
		end
		for _, literal in literalsOf(line, state) do
			-- A lowercase "mog" is an id (a context, a kind). A capital "Mog" is text unless the line is one of the known ids
			-- (a gui name, the Modal watcher, a station group name); "Mog" as a button or menu title is the bug this finds.
			local isId = literal == "mog" or (literal == "Mog" and isKnownId(line))
			if not dev and not isId and hasMogWord(literal) then
				table.insert(found, { line = n, text = literal })
			end
		end
	end
	return found
end

return function(t)
	-- the scanner itself
	t.check("the word is found", hasMogWord("wants to mog"))
	t.check("the plural and the verb forms are found", hasMogWord("Mogs are with friends") and hasMogWord("the mogged one") and hasMogWord("mogging"))
	t.check("identifiers are not the word", not hasMogWord("MogService") and not hasMogWord("door_mog") and not hasMogWord("MogChallengePad"))
	t.check("text with no mog is clean", not hasMogWord("Aura battle") and not hasMogWord("Flex"))
	local state = { block = false }
	t.equal("a comment hides its quotes", #literalsOf('local x = 1 -- "mog now"', state), 0)
	t.equal("an escaped quote stays inside the literal", literalsOf([[print("a \"mog\" b")]], { block = false })[1], [[a \"mog\" b]])
	t.equal("two literals on a line", #literalsOf([[f("a", 'b')]], { block = false }), 2)
	t.equal("an id literal is skipped, a sentence is flagged", #offenders('Doors.add("mog", {})\nlocal s = "Mog arena"\n'), 1)
	t.equal("a log line is skipped", #offenders('warn("[MogService] mog loop failed:", err)\n'), 0)

	-- the rename: every file under src/ is clean except the pending ones
	local files = {}
	luauFiles("src", files)
	table.sort(files)
	t.check("the scan sees the source tree", #files > 100)
	local pending = {}
	for _, path in PENDING do
		pending[path] = true
	end
	for _, path in files do
		if not pending[path] and path ~= RETIRED_WORDS then
			local found = offenders(fs.readFile(path))
			for _, o in found do
				t.check(('%s:%d reads aura, not mog: "%s"'):format(path, o.line, o.text), false)
			end
		end
	end
	for _, path in PENDING do
		t.check(path .. " still has player text to rename (else remove it from PENDING)", #offenders(fs.readFile(path)) > 0)
	end
	t.check("the facade reads AURA ARCADE", string.find(fs.readFile("src/shared/ArcadeDressPlan.luau"), 'text = "AURA ARCADE"', 1, true) ~= nil)
	-- The saved slot keys stay; what the player reads is the round-win flourish label.
	local MogMoves = t.load("src/shared/MogMoves.luau")
	t.equal("the saved slot keys are unchanged", table.concat(MogMoves.Slots, ","), "Aura,Disrespect,Goofy,Signature")
	local mogSource = fs.readFile("src/client/Mog.luau")
	t.check(
		"the slots read as the round flourishes and the finisher",
		string.find(mogSource, 'Aura = "Round 1 win", Disrespect = "Round 2 win", Goofy = "Round 3 win", Signature = "Finisher"', 1, true) ~= nil
	)

	-- AC16 (R-0043 P8): no rock-paper-scissors path is reachable. None of these names may appear in the shipped source, and the
	-- switch that kept the old loop running is gone from Config.
	local Config = t.load("src/shared/Config.luau")
	t.equal("Config.AuraClash.Enabled is gone", Config.AuraClash.Enabled, nil)
	for _, retired in { "PickSeconds", "PickGraceSeconds", "KeyPoseSeconds", "LegacyPanelForStage" } do
		t.equal("Config.Mog and Config.MogCutscene no longer carry " .. retired, Config.Mog[retired] == nil and Config.MogCutscene[retired] == nil, true)
	end
	for _, retired in { "ClashSeconds", "SuspenseSeconds" } do
		t.equal("Config.MogCutscene no longer carries " .. retired, Config.MogCutscene[retired], nil)
	end
	local DEAD = {
		"MogRules",
		"lowerErrorWins",
		"flourishWinner",
		"RegularRules.choose",
		"signatureOn",
		"AuraClash.Enabled",
		"MogMoves.beats",
		"MogMoves.Order",
		"MogMoves.Moves",
		"readsPlayed",
		"PickGraceSeconds",
		"LegacyPanelForStage",
	}
	local hits = {}
	for _, path in files do
		local source = fs.readFile(path)
		for _, name in DEAD do
			if string.find(source, name, 1, true) then
				table.insert(hits, path .. " mentions the retired " .. name)
			end
		end
	end
	t.equal("no shipped file mentions a retired rock-paper-scissors name: " .. table.concat(hits, "; "), #hits, 0)
end
