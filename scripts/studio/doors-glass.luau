-- Doorway signs and readable glass for the SAVED venue (execute_luau, datamodel_type "Edit"; Daniel, 2026-11-03: the redesigned venue is so dark
-- that players cannot tell where a doorway is, and the glass panes are so clear that players walk into them). The venue lives in the place
-- file, not git; the code that builds the same things is src/server/DoorwayDress.luau (neon frames on the gates that had none and a neon sign
-- over each doorway naming the room beyond, from src/shared/DoorwayPlan.luau) and src/server/GlassDress.luau (a frosted tint on the Glass
-- material, a lit edge on every pane, a band and mullions on the tall ones). A rebuild with Config.Venue.DressDoorways and DressGlass on makes
-- the same parts; this applies them to Workspace.Venue as it stands.
--
-- MODE
--   "apply"   dress Workspace.Venue (Venue/Doorways and Venue/GlassTrim are replaced if they exist, so it can be run again) and return the counts
--   "check"   read-only: counts of the trim, doorway plates, venue parts, lights and SurfaceGuis (budgets: parts 5,000, lights 64, guis 114)
--   "remove"  delete Venue/Doorways and Venue/GlassTrim (the panes keep their new tint: restore a backup to undo that, scripts/studio/README.md)
-- Run 2026-11-03: see docs/reviews/doors-glass-code.md for the numbers. Back up first and save and publish the place afterwards (Claude cannot).
-- The modules are cloned fresh into a temp folder (a plugin `require` is cached until Studio restarts) and the cached Config is brought up to
-- the fresh one, as in vr9-cutover.luau.

local MODE = "apply"

local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local venue = workspace:FindFirstChild("Venue")
if not venue then
	return "no Workspace.Venue"
end

local function counts(root)
	local parts, lights, guis = 0, 0, 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
		elseif d:IsA("Light") then
			lights += 1
		elseif d:IsA("SurfaceGui") then
			guis += 1
		end
	end
	return parts, lights, guis
end

local function describe(prefix)
	local parts, lights, guis = counts(venue)
	local trim, doors = venue:FindFirstChild("GlassTrim"), venue:FindFirstChild("Doorways")
	local trimParts = if trim then #trim:GetDescendants() else 0
	local doorParts, doorGuis = 0, 0
	if doors then
		for _, d in doors:GetDescendants() do
			if d:IsA("BasePart") then
				doorParts += 1
			elseif d:IsA("SurfaceGui") then
				doorGuis += 1
			end
		end
	end
	return ("%s: venue parts=%d lights=%d guis=%d; GlassTrim %d parts; Doorways %d parts, %d plates"):format(prefix, parts, lights, guis, trimParts, doorParts, doorGuis)
end

if MODE == "check" then
	return describe("check")
elseif MODE == "remove" then
	for _, name in { "Doorways", "GlassTrim" } do
		local f = venue:FindFirstChild(name)
		if f then
			f:Destroy()
		end
	end
	return describe("removed")
end

local old = SS:FindFirstChild("DoorsGlassTemp")
if old then
	old:Destroy()
end
local temp = Instance.new("Folder")
temp.Name = "DoorsGlassTemp"
temp.Parent = SS
local server, sh = SSS.Server, RS.Shared
for _, source in
	{
		server.DoorwayDress,
		server.GlassDress,
		server.SignPlate,
		sh.DoorwayPlan,
		sh.VenueBlockout,
		sh.VenueLayout,
		sh.VenuePalette,
		sh.ZoneAesthetics,
		sh.SignStyle,
		sh.Config,
	}
do
	source:Clone().Parent = temp
end

local Config = require(sh.Config)
local fresh = require(temp.Config)
local function sync(a, b)
	for k, v in b do
		if type(v) == "table" and type(a[k]) == "table" then
			sync(a[k], v)
		elseif type(v) ~= "function" and a[k] ~= v then
			a[k] = v
		end
	end
end
sync(Config, fresh)

local VenueLayout = require(temp.VenueLayout)
local layout = VenueLayout.get("redesign")
local before = describe("before")
local ok, err = pcall(function()
	local glass = require(temp.GlassDress).dress(venue)
	local _, door = require(temp.DoorwayDress).dress(venue, { off = venue:GetAttribute("OffsetX") or 0, layout = layout, staged = false })
	return glass, door
end)
local after = describe("after")
temp:Destroy()
return ("apply ok=%s err=%s\n%s\n%s"):format(tostring(ok), tostring(err), before, after)
