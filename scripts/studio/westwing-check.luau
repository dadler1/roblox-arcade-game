-- VR7 (docs/arcade-redesign.md): the numbers of the staged west wing. Paste into execute_luau (Edit datamodel) after
-- scripts/studio/venue-v2.luau built Workspace.VenueV2 with Config.Venue.DressWestWing on. Returns ONE string:
--   * parts, lights and SurfaceGuis per room (Show Lounge, Jam Rooms, Sky Climb, Back Hall) and in the Landmarks folder, against the plan's
--     budgets, and the whole venue's guis and lights
--   * the engine's jump numbers (StarterPlayer.CharacterJumpHeight, Workspace.Gravity, the walk speed) against Shared/SkyClimbPlan.Jump
--   * the Sky Climb measured from the BUILT parts: the number of steps, every step's top, the widest edge-to-edge gap and the tallest rise,
--     and the perch deck's top (the plan's numbers are asserted in tests/specs/skyclimb.spec.luau; this proves the build matches)
--   * the ArcadeKit templates of batch 3 (parts, size, Tris) and which are missing
--   * visible Landmark_* blockout boxes that nothing dresses

local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local root = workspace:FindFirstChild("VenueV2")
if not root then
	return "no Workspace.VenueV2: run scripts/studio/venue-v2.luau first"
end
local off = root:GetAttribute("OffsetX") or 1000
local out = {}

local function count(container: Instance?): (number, number, number)
	local parts, lights, guis = 0, 0, 0
	for _, d in if container then container:GetDescendants() else {} do
		if d:IsA("BasePart") then
			parts += 1
		elseif d:IsA("Light") then
			lights += 1
		elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
			guis += 1
		end
	end
	return parts, lights, guis
end

local budgets = { ShowLounge = { 380, 4 }, JamRooms = { 200, 2 }, SkyClimb = { 210, 2 }, BackHall = { 60, 1 } }
local totalParts, totalLights, totalGuis = 0, 0, 0
for _, zone in { "ShowLounge", "JamRooms", "SkyClimb", "BackHall" } do
	local f = root:FindFirstChild(zone)
	local dress = f and f:FindFirstChild(zone .. "Dress")
	local p, l, g = count(dress)
	totalParts += p
	totalLights += l
	totalGuis += g
	table.insert(out, ("%s dressing: %d parts (budget %d), %d lights (%d), %d SurfaceGuis"):format(zone, p, budgets[zone][1], l, budgets[zone][2], g))
end
local fp, fl, fg = count(root:FindFirstChild("FoodCourt"))
local cp, cl, cg = count(root:FindFirstChild("BoardCafe"))
table.insert(
	out,
	("the four rooms: %d parts of 850 and %d lights of 9; with the food court's %d parts / %d lights and the cafe's %d / %d the west wing's dressing is %d parts (budget 1,400) and %d lights (18)"):format(
		totalParts,
		totalLights,
		fp,
		fl,
		cp,
		cl,
		totalParts + fp + cp,
		totalLights + fl + cl
	)
)
local lp, ll, lg = count(root:FindFirstChild("Landmarks"))
table.insert(out, ("Landmarks folder: %d parts (budget 90), %d lights, %d SurfaceGuis"):format(lp, ll, lg))
local vp, vl, vg = count(root)
table.insert(out, ("whole staged venue: %d parts (budget 5,000), %d lights (64), %d SurfaceGuis (90)"):format(vp, vl, vg))
table.insert(
	out,
	("the whole west wing folders as they stand (dress plus blockout extras): ShowLounge %d, JamRooms %d, SkyClimb %d, BackHall %d"):format(
		(count(root:FindFirstChild("ShowLounge"))),
		(count(root:FindFirstChild("JamRooms"))),
		(count(root:FindFirstChild("SkyClimb"))),
		(count(root:FindFirstChild("BackHall")))
	)
)

-- The jump the climb is checked against.
table.insert(
	out,
	("engine: Workspace.Gravity %.1f (plan 196.2), StarterPlayer CharacterJumpHeight %.2f (plan 7.2), CharacterUseJumpPower %s, CharacterJumpPower %.0f, CharacterWalkSpeed %.0f (Config 16)"):format(
		workspace.Gravity,
		StarterPlayer.CharacterJumpHeight,
		tostring(StarterPlayer.CharacterUseJumpPower),
		StarterPlayer.CharacterJumpPower,
		StarterPlayer.CharacterWalkSpeed
	)
)

-- The built climb.
local climb = root:FindFirstChild("SkyClimb") and root.SkyClimb:FindFirstChild("SkyClimbDress")
if climb then
	local steps = {}
	local perch, pad
	for _, d in climb:GetDescendants() do
		if d:IsA("BasePart") then
			local n = d:GetAttribute("Step")
			if n then
				steps[n] = d
			elseif d.Name == "Perch" then
				perch = d
			elseif d.Name == "StartPad" then
				pad = d
			end
		end
	end
	local function topOf(p: BasePart): number -- a cylinder stands on its X axis (the part's Size.X is its height)
		return p.Position.Y + (if p:IsA("Part") and p.Shape == Enum.PartType.Cylinder then p.Size.X else p.Size.Y) / 2
	end
	local function corners(p: BasePart): { Vector2 }
		local out2 = {}
		for _, sx in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local w = p.CFrame:PointToWorldSpace(Vector3.new(sx * p.Size.X / 2, 0, sz * p.Size.Z / 2))
				table.insert(out2, Vector2.new(w.X, w.Z))
			end
		end
		return { out2[1], out2[3], out2[4], out2[2] }
	end
	local function dist(a: { Vector2 }, b: { Vector2 }): number
		local best = math.huge
		local function seg(p: Vector2, s: Vector2, e: Vector2): number
			local d = e - s
			local t = math.clamp((p - s):Dot(d) / math.max(d:Dot(d), 1e-9), 0, 1)
			return (p - (s + d * t)).Magnitude
		end
		for i = 1, 4 do
			for j = 1, 4 do
				best = math.min(best, seg(a[i], b[j], b[j % 4 + 1]), seg(b[j], a[i], a[i % 4 + 1]))
			end
		end
		return best
	end
	local H, G, V = StarterPlayer.CharacterJumpHeight, workspace.Gravity, StarterPlayer.CharacterWalkSpeed
	local count2, worstGap, worstRise, worstShare, prev = 0, 0, 0, 0, pad
	local line = {}
	for i = 1, 40 do
		local s = steps[i]
		if not s then
			break
		end
		count2 += 1
		local topPrev = if prev then topOf(prev) else 0
		local top = topOf(s)
		local gap = if prev then dist(corners(prev), corners(s)) else 0
		local rise = top - topPrev
		local reach = V * (math.sqrt(2 * H / G) + math.sqrt(2 * math.max(H - rise, 0) / G))
		worstGap, worstRise = math.max(worstGap, gap), math.max(worstRise, rise)
		worstShare = math.max(worstShare, gap / reach)
		table.insert(line, ("%d:%.1f"):format(i, top))
		prev = s
	end
	local perchTop = if perch then topOf(perch) else 0
	table.insert(
		out,
		("Sky Climb built: %d steps (tops %s), pad %s, perch deck top %.1f; widest gap %.2f studs, tallest rise %.2f, the tightest link uses %.0f%% of its reach (safe: 50%%)"):format(
			count2,
			table.concat(line, " "),
			tostring(pad ~= nil),
			perchTop,
			worstGap,
			worstRise,
			worstShare * 100
		)
	)
else
	table.insert(out, "no SkyClimb/SkyClimbDress")
end

-- The batch 3 templates.
local kit = ServerStorage:FindFirstChild("ArcadeKit")
local names = {
	"DJBooth",
	"SpeakerStack",
	"Amp",
	"Keytar",
	"DrumKit",
	"LoungeCouch",
	"LoungePouf",
	"CRTCluster",
	"Beanbag",
	"BalloonCluster",
	"CrateStack",
	"ShelvingUnit",
	"BallRack",
	"CloudPuff",
	"WaterFountain",
}
local rows, missing = {}, {}
for _, n in names do
	local m = kit and kit:FindFirstChild(n)
	if m then
		local _, size = m:GetBoundingBox()
		local tris = 0
		for _, d in m:GetDescendants() do
			if d:IsA("MeshPart") then
				tris += d:GetAttribute("Tris") or 0
			end
		end
		table.insert(rows, ("%s %.2fx%.2fx%.2f %d tris"):format(n, size.X, size.Y, size.Z, tris))
	else
		table.insert(missing, n)
	end
end
table.insert(out, "templates: " .. table.concat(rows, "; "))
table.insert(out, "missing templates: " .. (if #missing == 0 then "none" else table.concat(missing, ", ")))

-- Landmark boxes nothing dresses.
local boxes = {}
for _, d in root:GetDescendants() do
	if
		d:IsA("BasePart")
		and string.sub(d.Name, 1, 9) == "Landmark_"
		and d.Transparency < 0.9
		and not d:IsA("MeshPart")
		and d:GetAttribute("DressedBy") == nil
	then
		table.insert(boxes, d.Name)
	end
end
table.insert(out, ("visible blockout landmarks nothing dresses: %d %s"):format(#boxes, table.concat(boxes, " ")))
return table.concat(out, "\n")
