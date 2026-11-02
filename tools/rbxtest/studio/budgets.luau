--!nonstrict
-- Budgets: counts parts, lights, GUIs and an estimate of mesh triangles under named roots, and
-- compares them with the limits in a budgets file (tests/adapters/budgets.json in the game).
--
-- Loading: self-contained, no engine global (a node only needs GetDescendants, IsA,
-- FindFirstChild, IsDescendantOf, and for triangles the Shape/ClassName members). In Studio the
-- bootstrap fetches it; a Lune spec requires it by path and passes a fake tree.
--
-- Budgets file shape:
--   { "format": "rbxtest-budgets-1", "tolerance": 0.0, "baselineTolerance": 0.05,
--     "meshTriangles": 500,                      assumed triangles per MeshPart (the engine does not say)
--     "budgets": [ { "id": "zone_parts", "path": "Zone", "exclude": [ "Zone/Stage" ],
--                    "metric": "parts", "max": 1900, "baseline": 1757 } ] }
-- Metrics: parts (BaseParts), lights (Light), guis (SurfaceGui + BillboardGui), triangles (estimate).
-- `path` and `exclude` are "/" paths below the container's root ("" is the whole root).
-- A row fails when value > max * (1 + tolerance), or when `baseline` is given and
-- value > baseline * (1 + baselineTolerance) (default: the same tolerance), which is how growth
-- since the last accepted run is caught. Accept a growth by raising the baseline in the file.

local Budgets = {}

local BLOCK_TRIANGLES = 12
local TRIANGLES = { Block = 12, Ball = 224, Cylinder = 80, Wedge = 8, CornerWedge = 8 }

local function findPath(node: any, path: string): any?
	local cursor = node
	for name in string.gmatch(path, "[^/]+") do
		cursor = cursor and cursor:FindFirstChild(name)
		if not cursor then
			return nil
		end
	end
	return cursor
end

local function excludedBy(node: any, excluded: { any }): boolean
	for _, ex in excluded do
		if node == ex or node:IsDescendantOf(ex) then
			return true
		end
	end
	return false
end

-- Triangle estimate for one part: a block-like Part is 12, a MeshPart is `perMesh`.
function Budgets.partTriangles(part: any, perMesh: number): number
	if part:IsA("MeshPart") then
		return perMesh
	end
	local okShape, shape = pcall(function()
		return part.Shape -- only a Part has one; any other BasePart raises
	end)
	if okShape and shape ~= nil then
		local name = tostring(shape):gsub("^Enum%.PartType%.", "")
		return TRIANGLES[name] or BLOCK_TRIANGLES
	end
	if part:IsA("WedgePart") or part:IsA("CornerWedgePart") then
		return 8
	end
	return BLOCK_TRIANGLES
end

-- Counts everything under one root (a path below `container`), skipping the excluded subtrees.
-- Returns { parts, lights, guis, triangles } or nil if the root is not there.
function Budgets.measure(container: any, path: string, exclude: { string }?, perMesh: number?): { [string]: number }?
	local root = if path == "" then container else findPath(container, path)
	if not root then
		return nil
	end
	local excluded = {}
	local excludePaths: { string } = exclude or {}
	for _, p in excludePaths do
		local node = findPath(container, p)
		if node then
			table.insert(excluded, node)
		end
	end
	local out = { parts = 0, lights = 0, guis = 0, triangles = 0 }
	for _, d in root:GetDescendants() do
		if not (#excluded > 0 and excludedBy(d, excluded)) then
			if d:IsA("BasePart") then
				out.parts += 1
				out.triangles += Budgets.partTriangles(d, perMesh or 500)
			elseif d:IsA("Light") then
				out.lights += 1
			elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
				out.guis += 1
			end
		end
	end
	return out
end

-- Measures every budget in the file. Returns the rows ({ id, metric, value, max, baseline, ok, detail })
-- in file order; a root that is missing is a failed row with value -1.
function Budgets.evaluate(container: any, spec: any): { any }
	local tolerance = spec.tolerance or 0
	local baselineTolerance = spec.baselineTolerance or tolerance
	local rows = {}
	local cache = {}
	for _, b in spec.budgets do
		local cacheKey = b.path .. "|" .. table.concat(b.exclude or {}, ",")
		local counts = cache[cacheKey]
		if counts == nil then
			counts = Budgets.measure(container, b.path, b.exclude, spec.meshTriangles) or false
			cache[cacheKey] = counts
		end
		local row = { id = b.id, metric = b.metric, max = b.max, baseline = b.baseline, ok = false }
		if not counts then
			row.value = -1
			row.detail = "root " .. b.path .. " is missing"
		else
			local value = counts[b.metric]
			row.value = value
			if value == nil then
				row.detail = "unknown metric " .. tostring(b.metric)
			else
				local overMax = value > b.max * (1 + tolerance)
				local overBase = b.baseline ~= nil and value > b.baseline * (1 + baselineTolerance)
				row.ok = not overMax and not overBase
				row.detail = ("%s %s = %d (max %d%s)"):format(b.id, b.metric, value, b.max, if b.baseline then ", baseline " .. b.baseline else "")
				if overMax then
					row.detail ..= " OVER BUDGET"
				elseif overBase then
					row.detail ..= " GREW past the baseline"
				end
			end
		end
		table.insert(rows, row)
	end
	return rows
end

-- The audit row for a whole file.
function Budgets.audit(id: string, container: any, spec: any)
	local rows = Budgets.evaluate(container, spec)
	local numbers = {}
	local bad = {}
	for _, r in rows do
		numbers[r.id] = r.value
		if not r.ok then
			table.insert(bad, r.detail or r.id)
		end
	end
	return {
		id = id,
		ok = #bad == 0 and #rows > 0,
		detail = if #bad == 0 then ("%d budgets within limits"):format(#rows) else table.concat(bad, "; "),
		numbers = numbers,
		rows = rows,
	}
end

return Budgets
