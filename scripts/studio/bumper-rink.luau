-- Puts the bumper rink (card bumper-cars, R-0044, phase P3) into the SAVED venue, from the Edit datamodel. The venue lives in the place file, not git.
--   "sync"   puts the changed scripts from the repo into Studio (Rojo is often down): fetched from the report receiver's /src route, so
--            `python scripts/studio/backup-receiver.py` must be running. Creates BumperRinkDress when it is missing.
--   "look"   read-only: what stands where the rink goes, the kit templates, counts, whether the Sky door is panelled.
--   "apply"  1. BumperRinkDress.ensure (the rink, the ServerStorage.BumperCarTemplate, the Sky door opened: attribute SkyDoorOpen, panel deleted)
--            2. DoorwayDress.dress again from the layout (the Sky door's lime frame and its BUMPER CARS / SPORTS ANNEX plates)
--            3. anchors any loose zone part (the W3 trap)
--   "remove" deletes Venue.BumperRink and the template (the attribute stays; the panel is not put back).
-- Safe to run again. Run: `return loadstring(HttpService:GetAsync("http://127.0.0.1:34891/script/bumper-rink.luau"))("look")`.
-- Modules are cloned into ServerStorage.BumperTemp with their paths patched (a plugin `require` caches until Studio restarts). Never requires
-- Net or DataService. Back up the venue first and save the place afterwards (Claude can with save_place; publishing is Daniel's).

local MODE, ARG = ...
MODE = MODE or "look"

local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local HttpService = game:GetService("HttpService")
local venue = workspace:FindFirstChild("Venue")
if not venue then
	return "no Workspace.Venue"
end

local out = {}
local function say(fmt: string, ...)
	table.insert(out, string.format(fmt, ...))
end

local PARENTS = { shared = RS.Shared, server = SSS.Server }

-- sync ----------------------------------------------------------------------------------------------------------------------------------
if MODE == "sync" then
	local changed = 0
	for path in string.gmatch(ARG or "", "[^,]+") do
		local kind, file = string.match(path, "^src/(%a+)/([%w_]+)%.luau$")
		local parent = kind and PARENTS[kind]
		if not parent then
			say("skip %s (not a shared or server module)", path)
		else
			local ok, source = pcall(HttpService.GetAsync, HttpService, "http://127.0.0.1:34891/src/" .. string.match(path, "^src/(.+)$"))
			if not ok then
				say("FAILED %s: %s", path, tostring(source))
			else
				local script = parent:FindFirstChild(file)
				if not script then
					script = Instance.new("ModuleScript")
					script.Name = file
					script.Parent = parent
					say("created %s", file)
				end
				if script.Source ~= source then
					script.Source = source
					changed += 1
				end
			end
		end
	end
	say("synced: %d scripts changed", changed)
	return table.concat(out, "\n")
end

-- helpers -------------------------------------------------------------------------------------------------------------------------------
local function counts(root: Instance): (number, number, number)
	local parts, lights, guis = 0, 0, 0
	for _, d in root:GetDescendants() do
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

local function look()
	local kit = SS:FindFirstChild("ArcadeKit")
	for _, name in { "BumperCar", "BumperPost", "BumperCorner" } do
		local t = kit and kit:FindFirstChild(name)
		local mesh = t and t:FindFirstChildWhichIsA("MeshPart", true)
		say("kit %s: %s", name, if mesh then ("MeshPart %s"):format(tostring(mesh.Size)) else "missing")
	end
	say("rink: %s; template: %s", tostring(venue:FindFirstChild("BumperRink") ~= nil), tostring(SS:FindFirstChild("BumperCarTemplate") ~= nil))
	local shell = venue:FindFirstChild("Shell")
	say("SkyDoorPanel: %s; SkyDoorOpen: %s", tostring(shell and shell:FindFirstChild("SkyDoorPanel") ~= nil), tostring(venue:GetAttribute("SkyDoorOpen")))
	say("LayoutVersion: %s", tostring(venue:GetAttribute("LayoutVersion")))
	local p, l, g = counts(venue)
	say("venue parts %d, lights %d, guis %d", p, l, g)
	-- what the floor is under the rink and the deck
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { venue }
	for _, at in { { -70, -152 }, { -70, -127 }, { -70, -110 } } do
		local hit = workspace:Raycast(Vector3.new(at[1], 30, at[2]), Vector3.new(0, -60, 0), params)
		say(
			"floor at (%d, %d): %s",
			at[1],
			at[2],
			if hit then ("%s top y %.3f"):format(hit.Instance:GetFullName():gsub("^Workspace%.Venue%.", ""), hit.Position.Y) else "nothing"
		)
	end
	return table.concat(out, "\n")
end

if MODE == "look" then
	return look()
end

-- the modules, fresh -----------------------------------------------------------------------------------------------------------------------
local TEMP = "BumperTemp"
local old = SS:FindFirstChild(TEMP)
if old then
	old:Destroy()
end
local temp = Instance.new("Folder")
temp.Name = TEMP
RS.Shared:Clone().Parent = temp
local server = Instance.new("Folder")
server.Name = "Server"
server.Parent = temp
for _, name in { "BumperRinkDress", "DoorwayDress", "SignPlate" } do
	local src = SSS.Server:FindFirstChild(name)
	if not src then
		temp:Destroy()
		return "no server module " .. name .. " (run sync first)"
	end
	src:Clone().Parent = server
end
local sharedPath = "game.ServerStorage." .. TEMP .. ".Shared"
for _, d in temp:GetDescendants() do
	if d:IsA("LuaSourceContainer") then
		local patched = string.gsub(d.Source, "game%.ReplicatedStorage%.Shared", sharedPath)
		if patched ~= d.Source then
			d.Source = patched
		end
	end
end
temp.Parent = SS

local function finish()
	temp:Destroy()
	return table.concat(out, "\n")
end

if MODE == "remove" then
	local rink = venue:FindFirstChild("BumperRink")
	if rink then
		rink:Destroy()
	end
	local template = SS:FindFirstChild("BumperCarTemplate")
	if template then
		template:Destroy()
	end
	say("removed the rink and the template")
	return finish()
end

if MODE ~= "apply" then
	temp:Destroy()
	return "MODE must be sync, look, apply or remove"
end

local before = { counts(venue) }
local Dress = require(server.BumperRinkDress)
local rink = Dress.ensure(venue)
if rink then
	local p, l, g = counts(rink)
	say(
		"1 BumperRinkDress.ensure: rink %d parts, %d lights, %d guis; template %s; SkyDoorOpen %s",
		p,
		l,
		g,
		tostring(SS:FindFirstChild("BumperCarTemplate") ~= nil),
		tostring(venue:GetAttribute("SkyDoorOpen"))
	)
else
	say("1 BumperRinkDress.ensure returned nil (switched off?)")
end

local VenueLayout = require(temp.Shared.VenueLayout)
local Config = require(temp.Shared.Config)
local layout = VenueLayout.get(Config.Venue.Layout)
local okDoor, errDoor = pcall(function()
	local _, info = require(server.DoorwayDress).dress(venue, { off = venue:GetAttribute("OffsetX") or 0, layout = layout, staged = false })
	return info
end)
local doors = venue:FindFirstChild("Doorways")
local dp, _, dg = counts(doors)
say("2 DoorwayDress ok=%s %s: %d parts, %d plates", tostring(okDoor), if okDoor then "" else tostring(errDoor), dp, dg)
for _, d in doors:GetDescendants() do
	if d:IsA("TextLabel") and (string.find(d.Text, "BUMPER", 1, true) or string.find(d.Text, "SPORTS", 1, true)) then
		say("   plate: %s = '%s'", d:GetFullName():gsub("^Workspace%.Venue%.Doorways%.", ""), d.Text)
	end
end

local anchored = 0
local zones = venue:FindFirstChild("Zones")
for _, d in if zones then zones:GetDescendants() else {} do
	if d:IsA("BasePart") and not d.Anchored then
		d.Anchored = true
		anchored += 1
	end
end
say("3 anchored %d loose zone parts", anchored)

local after = { counts(venue) }
say("venue parts %d -> %d, lights %d -> %d, guis %d -> %d", before[1], after[1], before[2], after[2], before[3], after[3])
return finish()
