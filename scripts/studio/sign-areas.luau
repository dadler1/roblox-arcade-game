-- Signs on generated meshes (docs/quality-lessons.md, sign rows): measures the mesh's own blank sign area, so the sign
-- plate can fill it exactly. Paste into execute_luau (Edit datamodel) after scripts/studio/venue-v2.luau built
-- Workspace.VenueV2. For every Shell / PrizeCounter / PhotoBooth model that has a sign panel (MarqueePanel or
-- SignPanel, as of the last build) it flood-fills outward from the panel's centre over the mesh's front surface (a
-- 0.06 stud grid of rays; a cell belongs to the area if it hits the same part, within 16 degrees of the centre's
-- normal, and its depth differs from its neighbour's by under 0.03), and prints the area as fractions of the shell's
-- width and height (what SignAreas in Shared/SignStyle holds): { cx, cy, w, h } with cx across from the shell's
-- centre (+-0.5 = its edges), cy up from its bottom (0..1), w and h the area's size.
-- Set ONLY to a look name or model name to measure one, or leave nil for every distinct look.

local ONLY = nil
local STEP = 0.06
local REACH = 3.2 -- studs searched each way from the panel's centre

local root = workspace:FindFirstChild("VenueV2")
if not root then
	return "no Workspace.VenueV2"
end

local function extents(model, frame)
	local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "MarqueePanel" and d.Name ~= "SignPanel" then
			local half = d.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local p = frame:PointToObjectSpace(d.CFrame:PointToWorldSpace(Vector3.new(half.X * sx, half.Y * sy, half.Z * sz)))
						lo = Vector3.new(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
						hi = Vector3.new(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
					end
				end
			end
		end
	end
	return lo, hi
end

local function measure(panel, shell)
	local cf = panel.CFrame
	local n, right, up = cf.LookVector, cf.RightVector, cf.UpVector
	local touched = {}
	for _, d in shell:GetDescendants() do
		if d:IsA("BasePart") and d ~= panel then
			d.CanQuery = true
			table.insert(touched, d)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { shell }
	local cells = math.floor(REACH / STEP)
	local function cast(i, j)
		local o = cf.Position + right * (i * STEP) + up * (j * STEP) + n * 4
		local hit = workspace:Raycast(o, -n * 8, params)
		return hit and { d = (hit.Position - o).Magnitude, part = hit.Instance, dot = hit.Normal:Dot(n) } or nil
	end
	local centre = cast(0, 0)
	if not centre then
		for _, p in touched do p.CanQuery = false end
		return nil
	end
	local grid = {}
	local function key(i, j) return i * 4096 + j end
	grid[key(0, 0)] = centre
	local inside = { [key(0, 0)] = true }
	local queue, head = { { 0, 0 } }, 1
	local i0, i1, j0, j1 = 0, 0, 0, 0
	while head <= #queue do
		local i, j = queue[head][1], queue[head][2]
		head += 1
		local from = grid[key(i, j)]
		for _, dir in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local a, b = i + dir[1], j + dir[2]
			local k = key(a, b)
			if not inside[k] and math.abs(a) <= cells and math.abs(b) <= cells then
				local c = grid[k] or cast(a, b)
				grid[k] = c
				if c and c.part == centre.part and c.dot > 0.96 and math.abs(c.d - from.d) < 0.03 then
					inside[k] = true
					table.insert(queue, { a, b })
					i0, i1, j0, j1 = math.min(i0, a), math.max(i1, a), math.min(j0, b), math.max(j1, b)
				end
			end
		end
	end
	for _, p in touched do p.CanQuery = false end
	-- the area's centre and size in the panel's plane, then as fractions of the shell
	local cu, cv = (i0 + i1) / 2 * STEP, (j0 + j1) / 2 * STEP
	local w, h = (i1 - i0 + 1) * STEP, (j1 - j0 + 1) * STEP
	-- area filled share of its bounding box (1 = a rectangle; about 0.9 = rounded corners)
	local cellsIn = 0
	for _ in inside do cellsIn += 1 end
	local fill = cellsIn / ((i1 - i0 + 1) * (j1 - j0 + 1))
	local nH = Vector3.new(n.X, 0, n.Z).Unit
	local shellCentre = shell:GetBoundingBox().Position
	local frame = CFrame.lookAt(shellCentre, shellCentre - nH)
	local lo, hi = extents(shell, frame)
	local areaCentre = cf.Position + right * cu + up * cv
	local local_ = frame:PointToObjectSpace(areaCentre)
	local size = hi - lo
	return {
		w = w, h = h, fill = fill, depth = centre.d,
		cx = (local_.X - (lo.X + hi.X) / 2) / size.X, cy = (local_.Y - lo.Y) / size.Y,
		fw = w / size.X, fh = h / size.Y, shellW = size.X, shellH = size.Y, tilt = math.deg(math.acos(math.clamp(n.Y, -1, 1))),
	}
end

local out, done = {}, {}
for _, d in root:GetDescendants() do
	if (d.Name == "MarqueePanel" or d.Name == "SignPanel") and d.Parent:IsA("Model") then
		local shell = d.Parent
		local id = shell:GetAttribute("Look") or shell:GetAttribute("Template") or shell.Name
		if shell.Name:match("^PrizeCounter") then id = "PrizeCounter" end
		if (not ONLY or ONLY == id or ONLY == shell.Name) and not done[id] then
			done[id] = true
			local m = measure(d, shell)
			table.insert(out, m and string.format(
				"%-22s area %.2f x %.2f studs (shell %.1f x %.1f), fill %.2f, tilt %.0f deg | cx=%.3f cy=%.3f fw=%.3f fh=%.3f",
				id, m.w, m.h, m.shellW, m.shellH, m.fill, m.tilt, m.cx, m.cy, m.fw, m.fh
			) or (id .. ": no surface under the panel's centre"))
		end
	end
end
table.sort(out)
return table.concat(out, "\n")
