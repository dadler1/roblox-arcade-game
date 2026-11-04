-- Door clearance audit (execute_luau, Edit or a playtest's Server datamodel; read-only; Daniel, 2026-11-03: doorway signs hung so low that heads hit them).
-- For every opening in the layout (gates and wall openings) it looks for parts in the tallest-avatar volume: the opening's full width, 3 studs
-- either side of the wall's centre and from CLEAR_FROM up to Config.Venue.DoorClearance studs above the floor. Each part of Workspace.Venue is
-- tested by its eight corners in the door's own frame (a part with CanQuery off, like all decor, is invisible to GetPartBoundsInBox). A part that is
-- fully transparent and not collidable, a floor-level piece (aisles, risers, the threshold line, floors, rugs) or one that stops under
-- CLEAR_FROM does not count; a wall segment beside the opening is outside the volume. "0 offenders" is the pass.
-- Pass the clearance in CLEAR (default Config.Venue.DoorClearance, 8.5 if the cached Config lacks it).

local RS = game:GetService("ReplicatedStorage")
local venue = workspace:FindFirstChild("Venue")
if not venue then
	return "no Workspace.Venue"
end
local sh = RS.Shared
local Config = require(sh.Config)
local CLEAR = (Config.Venue and Config.Venue.DoorClearance) or 8.5
local CLEAR_FROM = 1.3
local layout = require(sh.VenueLayout).get("redesign")
local openings = require(sh.VenueBlockout).openings(layout)

local parts = {}
for _, d in venue:GetDescendants() do
	if d:IsA("BasePart") and (d.CanCollide or d.Transparency < 0.95) then
		local name = d:GetFullName():gsub("^Workspace%.Venue%.", "")
		if not (name:find("^Shell%.Ground") or name:find("%.Floor") or name:find("^Aisles") or name:find("Riser") or name:find("Threshold") or name:find("^Shell%.Ceiling")) then
			table.insert(parts, { part = d, name = name })
		end
	end
end

local seen, lines, count = {}, {}, 0
for _, c in openings do
	if not seen[c.gate] and not c.gate:find("TunnelMouth", 1, true) and not c.gate:find("RimRail", 1, true) and not c.gate:find("BalconyRail", 1, true) then
		seen[c.gate] = true
		local frame = CFrame.new(c.x, 0, c.z) * CFrame.Angles(0, math.rad(c.yaw), 0) -- X across the wall, Z along it
		local halfW = (c.width - 0.2) / 2
		for _, e in parts do
			local p = e.part
			local lo, hi = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						local v = frame:PointToObjectSpace((p.CFrame * CFrame.new(sx * p.Size.X / 2, sy * p.Size.Y / 2, sz * p.Size.Z / 2)).Position)
						lo = Vector3.new(math.min(lo.X, v.X), math.min(lo.Y, v.Y), math.min(lo.Z, v.Z))
						hi = Vector3.new(math.max(hi.X, v.X), math.max(hi.Y, v.Y), math.max(hi.Z, v.Z))
					end
				end
			end
			-- inside the walk-through volume, and reaching down into it (its bottom under CLEAR, its top over CLEAR_FROM)
			if lo.X < 3 and hi.X > -3 and lo.Z < halfW - 0.05 and hi.Z > -halfW + 0.05 and lo.Y < CLEAR and hi.Y > CLEAR_FROM and lo.Y > CLEAR_FROM then -- overhead only: jambs and furniture stand on the floor
				count += 1
				table.insert(lines, ("%s: %s hangs to y=%.2f"):format(c.gate, e.name, lo.Y))
			end
		end
	end
end
return ("%d offenders at clearance %.1f\n%s"):format(count, CLEAR, table.concat(lines, "\n"))
