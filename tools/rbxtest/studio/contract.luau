--!nonstrict
-- Contract diff: compares a world against a contract file (tests/adapters/contract.json in the
-- game) that lists, per layout version, what must exist: names, attributes, tag counts and counts
-- grouped by an attribute (stations by game type, for example).
--
-- Loading: self-contained; no engine global is touched. In Studio the bootstrap fetches it; a Lune
-- spec requires it by path and passes a fake tree. A "node" only needs the Instance members used
-- below: Name, FindFirstChild, GetDescendants, GetAttribute, IsDescendantOf.
--
-- Contract shape (see templates/contract.schema.json):
--   { "format": "rbxtest-contract-1",
--     "versionAttribute": "LayoutVersion",
--     "layouts": { "2": { "name": "...", "root": "Venue",   (optional "walkTargets" are for the game's reachability audit, not read here)
--         "attributes": { "LayoutVersion": 2 },
--         "paths": [ "Zones/Lobby", ... ],              relative to the root, "/" separated
--         "tags": { "StationTag": { "count": 59, "groupBy": "GameType", "groups": { "TypeA": 9, ... } } } } } }
--
-- env: { container = the node that holds the root (workspace), getTagged = function(tag) -> { node } }

local Contract = {}

-- Follows "A/B/C" from `node`; nil if any step is missing.
function Contract.findPath(node: any, path: string): any?
	local cursor = node
	for name in string.gmatch(path, "[^/]+") do
		cursor = cursor and cursor:FindFirstChild(name)
		if not cursor then
			return nil
		end
	end
	return cursor
end

-- Which layout entry applies: the stored version attribute on the root decides, else `fallbackKey`.
function Contract.pick(contract: any, rootNode: any?, fallbackKey: string?): (string?, any?)
	local attribute = contract.versionAttribute or "LayoutVersion"
	local stored = rootNode and rootNode:GetAttribute(attribute)
	local key = if stored ~= nil then tostring(stored) else fallbackKey
	if key and contract.layouts[key] then
		return key, contract.layouts[key]
	end
	return key, nil
end

-- Returns the findings (an empty list means the world matches) and the counts that were compared.
-- Each finding is { kind, subject, expected, actual }.
function Contract.diff(contract: any, env: any, fallbackKey: string?): ({ any }, { [string]: number })
	local findings = {}
	local numbers = { pathsRequired = 0, pathsMissing = 0, tagsChecked = 0, tagMismatches = 0 }
	local function add(kind: string, subject: string, expected: any, actual: any)
		table.insert(findings, { kind = kind, subject = subject, expected = expected, actual = actual })
	end

	-- The root is looked up by the first layout that names one; every layout of a contract shares it.
	local anyLayout
	for _, layout in contract.layouts do
		anyLayout = layout
		break
	end
	local rootName = anyLayout and anyLayout.root or "Venue"
	local root = env.container:FindFirstChild(rootName)
	local key, layout = Contract.pick(contract, root, fallbackKey)
	if not root then
		add("root", rootName, "present", "missing")
		return findings, numbers
	end
	if not layout then
		add("version", tostring(key), "a layout listed in the contract", "not listed")
		return findings, numbers
	end

	for name, expected in layout.attributes or {} do
		local actual = root:GetAttribute(name)
		if actual ~= expected then
			add("attribute", rootName .. "." .. name, expected, actual)
		end
	end

	for _, path in layout.paths or {} do
		numbers.pathsRequired += 1
		if not Contract.findPath(root, path) then
			numbers.pathsMissing += 1
			add("path", path, "present", "missing")
		end
	end

	for tag, want in layout.tags or {} do
		numbers.tagsChecked += 1
		local inside = {}
		for _, node in env.getTagged(tag) do
			if node == root or node:IsDescendantOf(root) then
				table.insert(inside, node)
			end
		end
		if want.count ~= nil and #inside ~= want.count then
			numbers.tagMismatches += 1
			add("tag", tag, want.count, #inside)
		end
		if want.groupBy then
			local actual = {}
			for _, node in inside do
				local group = tostring(node:GetAttribute(want.groupBy))
				actual[group] = (actual[group] or 0) + 1
			end
			for group, count in want.groups or {} do
				if (actual[group] or 0) ~= count then
					numbers.tagMismatches += 1
					add("group", tag .. "/" .. group, count, actual[group] or 0)
				end
			end
			for group, count in actual do
				if (want.groups or {})[group] == nil then
					numbers.tagMismatches += 1
					add("group", tag .. "/" .. group, 0, count)
				end
			end
		end
	end
	return findings, numbers
end

-- A one-line description of the first few findings.
function Contract.describe(findings: { any }, limit: number?): string
	if #findings == 0 then
		return "the world matches the contract"
	end
	local parts = {}
	for i, f in findings do
		if i > (limit or 6) then
			table.insert(parts, ("and %d more"):format(#findings - (limit or 6)))
			break
		end
		table.insert(parts, ("%s %s: expected %s, got %s"):format(f.kind, f.subject, tostring(f.expected), tostring(f.actual)))
	end
	return table.concat(parts, "; ")
end

-- The audit row.
function Contract.audit(id: string, contract: any, env: any, fallbackKey: string?)
	local findings, numbers = Contract.diff(contract, env, fallbackKey)
	return {
		id = id,
		ok = #findings == 0,
		detail = Contract.describe(findings),
		numbers = numbers,
		findings = findings,
	}
end

-- The parts under `root` that are not anchored, as paths relative to it ("BO_SportsCourt/Floor"), sorted. A floor, a marker or a zone
-- part that is saved unanchored falls out of the world in a playtest (the Sports Court at annex W3, card 7a7693). A node counts as a part
-- when it has a boolean `Anchored`; `root` itself is not counted.
function Contract.unanchored(root: any): { string }
	local out = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.Anchored ~= true then
			local names = { d.Name }
			local cursor = d.Parent
			while cursor and cursor ~= root do
				table.insert(names, 1, cursor.Name)
				cursor = cursor.Parent
			end
			table.insert(out, table.concat(names, "/"))
		end
	end
	table.sort(out)
	return out
end

-- The audit row for it: every part under `root` (a node, or nil when the world has none) must be anchored. `label` names the root in the text.
function Contract.anchoredAudit(id: string, root: any?, label: string)
	if not root then
		return { id = id, ok = false, detail = "no " .. label, numbers = { loose = 0 } }
	end
	local loose = Contract.unanchored(root)
	local shown = {}
	for i = 1, math.min(#loose, 6) do
		table.insert(shown, loose[i])
	end
	local more = if #loose > 6 then (" and %d more"):format(#loose - 6) else ""
	return {
		id = id,
		ok = #loose == 0,
		detail = if #loose == 0
			then "every part under " .. label .. " is anchored"
			else ("%d unanchored under %s: %s%s (a saved zone part must be anchored: it falls out of the world in a playtest)"):format(
				#loose,
				label,
				table.concat(shown, ", "),
				more
			),
		numbers = { loose = #loose },
	}
end

return Contract
