--!nonstrict
-- The requirements ledger (docs/product/ledger.json): schema, unique ids, every ticket cites a
-- requirement id and the pack exists, nothing is `verified` without evidence, and the product-owner
-- kit (agent, skills, preference pages, templates) is in place. Pure JSON and file checks, no game code.

local fs = require("@lune/fs")
local serde = require("@lune/serde")

local LEDGER = "docs/product/ledger.json"
local ID_PATTERN = "^R%-%d%d%d%d$"
local DATE_PATTERN = "^%d%d%d%d%-%d%d%-%d%d$"
local MAX_PREFERENCE_LINES = 120

local function isText(value)
	return type(value) == "string" and value:match("%S") ~= nil
end

local function contains(list, value)
	return table.find(list, value) ~= nil
end

local function lineCount(text)
	local n = 0
	for _ in string.gmatch(text, "[^\n]*\n") do
		n += 1
	end
	return n
end

return function(t)
	t.check(LEDGER .. " exists", fs.isFile(LEDGER))
	local ok, ledger = pcall(function()
		return serde.decode("json", fs.readFile(LEDGER))
	end)
	t.check(LEDGER .. " is valid JSON", ok)
	if not ok then
		return
	end
	t.equal("ledger schema version", ledger.schema, 1)

	local statuses, lanes = ledger.statuses, ledger.lanes
	t.check("statuses are the six agreed", #statuses == 6 and contains(statuses, "verified") and contains(statuses, "wontfix"))
	t.check("lanes are the five agreed", #lanes == 5 and contains(lanes, "ui") and contains(lanes, "process"))

	local byId, maxId = {}, 0
	for _, r in ledger.requirements do
		local id = tostring(r.id)
		t.check(id .. ": id has the form R-0001", string.match(id, ID_PATTERN) ~= nil)
		t.check(id .. ": id is unique", byId[id] == nil)
		byId[id] = r
		maxId = math.max(maxId, tonumber(string.match(id, "(%d+)$")) or 0)
	end
	t.check("nextId is above every id", type(ledger.nextId) == "number" and ledger.nextId > maxId)

	for id, r in byId do
		t.check(id .. ": has Daniel's words", isText(r.words))
		t.check(id .. ": says whether the words are verbatim", type(r.verbatim) == "boolean")
		t.check(id .. ": has a date", type(r.date) == "string" and string.match(r.date, DATE_PATTERN) ~= nil)
		t.check(id .. ": has a source", isText(r.source))
		t.check(id .. ": lane is known (" .. tostring(r.lane) .. ")", contains(lanes, r.lane))
		t.check(id .. ": status is known (" .. tostring(r.status) .. ")", contains(statuses, r.status))
		t.check(id .. ": lists are present", type(r.criteria) == "table" and type(r.tickets) == "table" and type(r.evidence) == "table")

		for i, crit in r.criteria do
			t.check(id .. ": criterion " .. i .. " has text and a check", isText(crit.text) and isText(crit.check))
		end
		if r.status ~= "new" and r.status ~= "wontfix" then
			t.check(id .. ": " .. r.status .. " has acceptance criteria", #r.criteria > 0)
		end
		if r.status == "ticketed" or r.status == "built" or r.status == "verified" then
			t.check(id .. ": " .. r.status .. " has a ticket", #r.tickets > 0)
		end
		if r.status == "wontfix" then
			t.check(id .. ": wontfix says why in notes", isText(r.notes))
		end

		-- Only the verifier lane sets `verified`, and never without evidence.
		if r.status == "verified" then
			t.check(id .. ": verified has evidence", #r.evidence > 0)
			t.check(id .. ": verified was set by the verifier lane", r.verifiedBy == "verifier")
			t.check(id .. ": verified has a date", type(r.verifiedOn) == "string" and string.match(r.verifiedOn, DATE_PATTERN) ~= nil)
			for _, path in r.evidence do
				t.check(id .. ": evidence exists (" .. tostring(path) .. ")", type(path) == "string" and fs.isFile(path))
			end
		else
			t.check(id .. ": only a verified entry carries evidence or verifiedBy", #r.evidence == 0 and r.verifiedBy == nil)
		end

		for _, path in r.supporting or {} do
			t.check(id .. ": supporting file exists (" .. tostring(path) .. ")", type(path) == "string" and fs.isFile(path))
		end
		for _, slug in r.tickets do
			local ticket = ledger.tickets[slug]
			t.check(id .. ": ticket " .. tostring(slug) .. " is defined", ticket ~= nil)
			if ticket then
				t.check(id .. ": ticket " .. slug .. " cites it back", contains(ticket.requirements, id))
			end
		end
	end

	-- Every ticket cites at least one requirement id, and its pack exists. A ticket that is not a
	-- retrofit (written after the ledger) must carry the id in its pack text.
	local ticketCount = 0
	for slug, ticket in ledger.tickets do
		ticketCount += 1
		t.check(slug .. ": ticket cites a requirement id", type(ticket.requirements) == "table" and #ticket.requirements > 0)
		t.check(slug .. ": pack exists (" .. tostring(ticket.pack) .. ")", type(ticket.pack) == "string" and fs.isFile(ticket.pack))
		local packText = if type(ticket.pack) == "string" and fs.isFile(ticket.pack) then fs.readFile(ticket.pack) else ""
		for _, id in ticket.requirements or {} do
			t.check(slug .. ": cited id " .. tostring(id) .. " is in the ledger", byId[id] ~= nil)
			if byId[id] then
				t.check(id .. ": lists ticket " .. slug, contains(byId[id].tickets, slug))
			end
			if not ticket.retrofit then
				t.check(slug .. ": pack text names " .. tostring(id), string.find(packText, id, 1, true) ~= nil)
			end
		end
	end
	t.check("the ledger has tickets (" .. ticketCount .. ")", ticketCount > 0)

	-- A requirement id written in any card pack must exist in the ledger.
	for _, name in fs.readDir("docs/cards") do
		if string.match(name, "%.md$") then
			for id in string.gmatch(fs.readFile("docs/cards/" .. name), "R%-%d%d%d%d") do
				t.check("docs/cards/" .. name .. " cites a known id " .. id, byId[id] ~= nil)
			end
		end
	end

	-- The kit around the ledger.
	for _, path in
		{
			"docs/product/README.md",
			"docs/product/progress.md",
			"docs/product/ticket-template.md",
			"docs/product/verifier-brief.md",
			".claude/agents/product-owner.md",
			".claude/skills/po-intake/SKILL.md",
			".claude/skills/po-tickets/SKILL.md",
			".claude/skills/po-dispatch/SKILL.md",
			".claude/skills/po-closeout/SKILL.md",
		}
	do
		t.check(path .. " exists", fs.isFile(path))
	end
	for _, lane in lanes do
		local path = "docs/product/preferences/" .. lane .. ".md"
		t.check(path .. " exists", fs.isFile(path))
		if fs.isFile(path) then
			local text = fs.readFile(path)
			t.check(path .. " is one page (at most " .. MAX_PREFERENCE_LINES .. " lines)", lineCount(text) <= MAX_PREFERENCE_LINES)
			t.check(path .. " says how a correction is recorded", string.find(text, "## Corrections log", 1, true) ~= nil)
			t.check(path .. " has a Brief slice for briefs", string.find(text, "## Brief slice", 1, true) ~= nil)
		end
	end
end
