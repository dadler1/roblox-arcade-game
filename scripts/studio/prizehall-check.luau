-- VR5 (docs/arcade-redesign.md): read-only numbers for the staged Prize Hall, photo corner and ticket mascot.
-- Run with execute_luau (Edit datamodel) after `venue-v2.luau` has built Workspace.VenueV2 with DRESS_PRIZEHALL on:
--   local HttpService = game:GetService("HttpService")  (with scripts/studio/backup-receiver.py running)
--   return loadstring(HttpService:GetAsync("http://127.0.0.1:34891/script/prizehall-check.luau"))()
-- It lists: part, light and SurfaceGui counts (the Arcade without the arena, and the whole venue), the dressing's parts
-- by group, the names and the prompt the wheel's client code finds, the six claw slots (and a search of every
-- SurfaceGui text and every name for "claw" and "soon"), what collides, and the measured size of every placed mesh.

local root = workspace:FindFirstChild("VenueV2")
if not root then
	return "no Workspace.VenueV2: build it first (scripts/studio/venue-v2.luau)"
end
local out = {}
local function add(line)
	table.insert(out, line)
end

local arcade = root.Arcade
local arena = arcade:FindFirstChild("MogArena_Staged")
local function count(inst, skipArena)
	local parts, lights, guis = 0, 0, 0
	for _, d in inst:GetDescendants() do
		if not (skipArena and arena and d:IsDescendantOf(arena)) then
			if d:IsA("BasePart") then
				parts += 1
			elseif d:IsA("Light") then
				lights += 1
			elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
				guis += 1
			end
		end
	end
	return parts, lights, guis
end
local p, l, g = count(arcade, true)
add(("Arcade without the arena: %d parts (budget 1,900), %d lights (18), %d SurfaceGui/BillboardGui"):format(p, l, g))
p, l, g = count(root, false)
add(("whole venue: %d parts, %d lights, %d SurfaceGui/BillboardGui (budget 90)"):format(p, l, g))

local dress = arcade:FindFirstChild("PrizeHallDress")
local corner = arcade:FindFirstChild("PrizeHall") and arcade.PrizeHall:FindFirstChild("PrizeCorner")
if not dress or not corner then
	add("MISSING: PrizeHallDress or PrizeHall.PrizeCorner")
	return table.concat(out, "\n")
end
local dp, dl, dg = count(dress, false)
local cp, cl, cg = count(corner, false)
add(("PrizeHallDress: %d parts, %d lights, %d guis; PrizeCorner (the wheel): %d parts, %d lights, %d guis; together %d parts, %d lights, %d guis"):format(dp, dl, dg, cp, cl, cg, dp + cp, dl + cl, dg + cg))
local byGroup = {}
for _, group in dress:GetChildren() do
	local n = count(group, false)
	table.insert(byGroup, group.Name .. "=" .. n)
end
table.sort(byGroup)
add("groups: " .. table.concat(byGroup, " "))

-- Names and tags the client finds
local CollectionService = game:GetService("CollectionService")
local wheelTag = "VenueWheel"
local promptPart = corner:FindFirstChild("WheelPromptPart")
local prompt = promptPart and promptPart:FindFirstChild("WheelPrompt")
add(
	("wheel: Wheel=%s PrimaryPart=%s Rim=%s Pointer=%s Glow=%s WheelPromptPart=%s WheelPrompt=%s (%s / %s) Sign=%s WheelVersion=%s"):format(
		tostring(corner:FindFirstChild("Wheel") ~= nil),
		tostring(corner:FindFirstChild("Wheel") and corner.Wheel.PrimaryPart ~= nil),
		tostring(corner:FindFirstChild("Wheel") and corner.Wheel:FindFirstChild("Rim") ~= nil),
		tostring(corner:FindFirstChild("Pointer") ~= nil),
		tostring(corner:FindFirstChild("Glow") ~= nil),
		tostring(promptPart ~= nil),
		tostring(prompt ~= nil),
		prompt and prompt.ActionText or "-",
		prompt and prompt.ObjectText or "-",
		tostring(corner:FindFirstChild("Sign") ~= nil),
		tostring(corner:GetAttribute("WheelVersion"))
	)
)
add(("wheel tag: tagged now=%s (must be false while staged), CutoverTag=%s"):format(tostring(CollectionService:HasTag(corner, wheelTag)), tostring(corner:GetAttribute("CutoverTag"))))
local hub = corner.Wheel.Hub
add(("wheel disc centre (layout coordinates) = (%.2f, %.2f, %.2f); prompt part at (%.2f, %.2f, %.2f)"):format(hub.Position.X - 1000, hub.Position.Y, hub.Position.Z - 0.9, promptPart.Position.X - 1000, promptPart.Position.Y, promptPart.Position.Z))
local live = 0
for _, d in workspace:GetDescendants() do
	if d:IsA("Model") and CollectionService:HasTag(d, wheelTag) then
		live += 1
	end
end
add(("models in the workspace carrying the VenueWheel tag right now: %d (the live lobby's wheel only)"):format(live))

-- The claw reserve
local hall = arcade.PrizeHall
local slots, claws = 0, {}
for _, d in hall:GetChildren() do
	if string.sub(d.Name, 1, 13) == "Reserved_Claw" then
		slots += 1
		table.insert(claws, d.Name)
	end
end
add(("claw slots: %d named Reserved_Claw_* in Arcade.PrizeHall (%s)"):format(slots, table.concat(claws, ",")))
local benches = 0
for _, d in dress:GetDescendants() do
	if d:IsA("Model") and string.sub(d.Name, 1, 10) == "ClawBench_" then
		benches += 1
	end
end
add(("benches on the claw slots: %d"):format(benches))
local words = { "claw", "soon", "coming", "jackpot" }
local hits = {}
local texts = 0
for _, d in root:GetDescendants() do
	if d:IsA("TextLabel") then
		texts += 1
		for _, w in words do
			if string.find(string.lower(d.Text), w, 1, true) then
				table.insert(hits, d:GetFullName() .. ' says "' .. d.Text .. '"')
			end
		end
	end
	if d:IsA("Model") or d:IsA("BasePart") then
		local lower = string.lower(d.Name)
		if string.find(lower, "claw", 1, true) and string.sub(d.Name, 1, 13) ~= "Reserved_Claw" and string.sub(d.Name, 1, 10) ~= "ClawBench_" then
			table.insert(hits, d:GetFullName() .. " is named like a claw prop")
		end
	end
	if d:IsA("Model") and d:GetAttribute("Template") and string.find(string.lower(d:GetAttribute("Template")), "claw", 1, true) then
		table.insert(hits, d:GetFullName() .. " is a claw template")
	end
end
add(("search of %d TextLabels and every name for claw / soon / coming / jackpot: %d hits%s"):format(texts, #hits, if #hits > 0 then " -> " .. table.concat(hits, "; ") else ""))
add(("texts built by the dressing: %s"):format((function()
	local list = {}
	for _, d in dress:GetDescendants() do
		if d:IsA("TextLabel") and d.Name == "Text" then
			table.insert(list, d.Text)
		end
	end
	for _, d in corner:GetDescendants() do
		if d:IsA("TextLabel") and d.Name == "Text" then
			table.insert(list, d.Text)
		end
	end
	table.sort(list)
	return table.concat(list, " | ")
end)()))

-- What collides, is queried or is unanchored in the dressing
local solid, loose = {}, 0
for _, d in dress:GetDescendants() do
	if d:IsA("BasePart") then
		if d.CanCollide then
			table.insert(solid, d.Name)
		end
		if d.CanQuery or not d.Anchored then
			loose += 1
		end
	end
end
table.sort(solid)
add(("colliding parts in the dressing: %d (%s); queried or unanchored: %d"):format(#solid, table.concat(solid, ", "), loose))

-- Every placed mesh: its template, scaled size and flat-footprint centre
local meshes = {}
for _, d in dress:GetDescendants() do
	if d:IsA("Model") and d:GetAttribute("Template") then
		local cf, size = d:GetBoundingBox()
		table.insert(meshes, ("%s [%s] %.1f x %.1f x %.1f at (%.1f, %.1f)"):format(d.Name, d:GetAttribute("Template"), size.X, size.Y, size.Z, cf.Position.X - 1000, cf.Position.Z))
	end
end
table.sort(meshes)
add("placed meshes (bounding box in world axes):\n  " .. table.concat(meshes, "\n  "))

-- Sign panels found by rays
local panels = {}
for _, d in dress:GetDescendants() do
	if d:IsA("Part") and d.Name == "SignPanel" then
		local label = d:FindFirstChildWhichIsA("TextLabel", true)
		table.insert(panels, ("%s on %s (%.1f x %.1f)"):format(label and label.Text or "?", d.Parent.Name, d.Size.X, d.Size.Y))
	end
end
table.sort(panels)
add(("sign panels placed on generated meshes: %d (%s)"):format(#panels, table.concat(panels, "; ")))
return table.concat(out, "\n")
