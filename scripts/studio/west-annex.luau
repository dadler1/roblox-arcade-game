-- Phase W3 of docs/cards/remove-west-wing-annex.md (R-0026): the Studio edit of the SAVED venue (execute_luau, datamodel_type "Edit").
-- The venue lives in the place file, not git, so the code of W1 (layout, plates) and W2 (WestAnnexBuild) has to be applied to it by hand:
--   MODE "look"   read-only: what the saved place holds in the west wing, the Sky Climb and the doorway plates, what the delete and the build
--                 would touch, what the doorway dress would make (into a detached folder), a probe that the Studio can create the annex's
--                 instance classes. Changes nothing.
--   MODE "apply"  1. deletes the Show Lounge's stage (DJ booth, speakers), dance floor, seating (couches), terrace (couches, deck, lamp), the
--                    Wayfinding blades (old Jam / Sky plates) and the arch's SHOW LOUNGE plate; the Jam Rooms' three rooms (instruments) and
--                    hall; the Sky Climb's Tower (shaft, perch, beacon), Climb (steps) and Foot (plaza, fountain); the two blockout landmark
--                    stand-ins (Proscenium, GuitarSign) in Zones
--                 2. rebuilds the floors of BO_ShowLounge (now x -240..-128) and builds BO_WestAnnex (the layout's polygons; the annex wears the
--                    Sports Court's floor look)
--                 3. WestAnnexBuild.ensure: the five stations (with the ArcadeKit shells), two benches, the bin, AnnexWest, the Jam gap fill,
--                    the Sky door panel
--                 4. dresses the doorways again from the layout (DoorwayDress: six frames, the annex's plates, no SHOW LOUNGE / JAM ROOMS / SKY CLIMB)
--                 5. sets Workspace.Venue LayoutVersion to 3
--   Safe to run again: every step does nothing when it is already done.
-- Why grey: the kit shells put 54,542 mesh triangles into the annex (BasketToss 11,958 each, SpellVolley 9,670 each), which took the budget row
-- streamed_skyfloor_r160 to 268,452 (cap 250,000; the bumper rink needs room under it). A rebuilt venue builds the stations grey too (live equals git).
-- Pass "dress" as the second argument to put the kit shells on them.
-- Pass the mode: `return loadstring(HttpService:GetAsync("http://127.0.0.1:34891/script/west-annex.luau"))("look")`.
-- The modules are cloned into ServerStorage.WestAnnexTemp (the whole Shared folder and the server modules the build needs, their paths patched
-- to the clone), because a plugin `require` caches a module until Studio restarts. Never requires Net or DataService.
-- Back up the venue first (scripts/studio/README.md) and save the place afterwards (Claude can with save_place; publishing is Daniel's).

local MODE, STYLE = ...
MODE = MODE or "look"
local DRESS = STYLE == "dress" -- the ArcadeKit shells on the annex stations; default is the grey shell the live Venue.ensure builds (see "Why grey" below)

local RS, SSS, SS = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService"), game:GetService("ServerStorage")
local MaterialService = game:GetService("MaterialService")
local venue = workspace:FindFirstChild("Venue")
if not venue then
	return "no Workspace.Venue"
end

local TEMP = "WestAnnexTemp"
local SERVER_MODULES = { "Venue", "ArcadeUpgrade", "QuestBoardBuild", "BallPitBuild", "WestAnnexBuild", "VenueKit", "SignPlate", "DoorwayDress" }
local OLD_NAMES = { "SHOW LOUNGE", "JAM ROOMS", "SKY CLIMB" }

-- (path under Workspace.Venue, what it is) for the delete
local DELETES = {
	{ "ShowLounge/ShowLoungeDress/Stage", "stage, DJ booth, speakers, 2 lights" },
	{ "ShowLounge/ShowLoungeDress/DanceFloor", "dance floor, disco ball, 1 light" },
	{ "ShowLounge/ShowLoungeDress/Seating", "lounge couches, poufs, bay table" },
	{ "ShowLounge/ShowLoungeDress/Terrace", "terrace deck, couches, lamp, 1 light (stood in the annex)" },
	{ "ShowLounge/ShowLoungeDress/Wayfinding", "Jam and Sky blade signs, 2 plates" },
	{ "ShowLounge/ShowLoungeDress/Arch/ArchPlateHost", "the arch's SHOW LOUNGE plate" },
	{ "JamRooms/JamRoomsDress/Room1", "Jam room 1 instruments" },
	{ "JamRooms/JamRoomsDress/Room2", "Jam room 2 instruments" },
	{ "JamRooms/JamRoomsDress/Room3", "Jam room 3 instruments" },
	{ "JamRooms/JamRoomsDress/Hall", "Jam hall, guitar sign, 2 lights" },
	{ "SkyClimb/SkyClimbDress/Tower", "Sky Climb shaft, perch, beacon, 1 light" },
	{ "SkyClimb/SkyClimbDress/Climb", "Sky Climb steps" },
	{ "SkyClimb/SkyClimbDress/Foot", "Sky Climb plaza, fountain, 1 light" },
	{ "Zones/BO_ShowLounge/Landmark_Proscenium", "blockout stand-in" },
	{ "Zones/BO_JamRooms/Landmark_GuitarSign", "blockout stand-in" },
}

local function find(path: string): Instance?
	local node: Instance? = venue
	for name in string.gmatch(path, "[^/]+") do
		node = node and node:FindFirstChild(name)
	end
	return node
end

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

-- the plates (SurfaceGui text) that read one of the old room names
local function oldPlates(): { string }
	local hits = {}
	for _, d in venue:GetDescendants() do
		if d:IsA("TextLabel") or d:IsA("TextButton") then
			local text = string.upper(d.Text)
			for _, n in OLD_NAMES do
				if string.find(text, n, 1, true) then
					table.insert(hits, (d:GetFullName():gsub("^Workspace%.Venue%.", "")) .. " = '" .. d.Text .. "'")
					break
				end
			end
		end
	end
	return hits
end

-- the modules, fresh ---------------------------------------------------------------------------------------------------------------
local function makeTemp(): Folder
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
	for _, name in SERVER_MODULES do
		local src = SSS.Server:FindFirstChild(name)
		if not src then
			error("no server module " .. name)
		end
		src:Clone().Parent = server
	end
	local sharedPath = "game.ServerStorage." .. TEMP .. ".Shared"
	for _, d in temp:GetDescendants() do
		if d:IsA("LuaSourceContainer") then
			local s = d.Source
			local patched = string.gsub(s, "game%.ReplicatedStorage%.Shared", sharedPath)
			if patched ~= s then
				d.Source = patched
			end
		end
	end
	temp.Parent = SS
	return temp
end

local temp = makeTemp()
local shared, server = temp.Shared, temp.Server
local Config = require(shared.Config)
local VenueLayout = require(shared.VenueLayout)
local VenueBlockout = require(shared.VenueBlockout)
local SurfacePlan = require(shared.SurfacePlan)
local Palette = require(shared.VenuePalette)
local DoorwayPlan = require(shared.DoorwayPlan)
local layout = VenueLayout.get("redesign")

local out = {}
local function say(...)
	table.insert(out, string.format(...))
end

local function finish()
	temp:Destroy()
	return table.concat(out, "\n")
end

-- floors ---------------------------------------------------------------------------------------------------------------------------
local function slabTriangle(parent: Instance, name: string, a: Vector3, b: Vector3, c: Vector3, thickness: number): { Instance }
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local made = {}
	local function wedge(size: Vector3, cf: CFrame)
		local w = Instance.new("WedgePart")
		w.Name = name
		w.Anchored = true
		w.Size = size
		w.CFrame = cf
		w.Parent = parent
		table.insert(made, w)
	end
	wedge(Vector3.new(thickness, height, math.abs(ab:Dot(back))), CFrame.fromMatrix((a + b) / 2, right, up, back))
	wedge(Vector3.new(thickness, height, math.abs(ac:Dot(back))), CFrame.fromMatrix((a + c) / 2, -right, up, -back))
	return made
end

local function inside(poly: { any }, x: number, z: number): boolean
	local c = false
	local j = #poly
	for i = 1, #poly do
		local xi, zi, xj, zj = poly[i][1], poly[i][2], poly[j][1], poly[j][2]
		if (zi > z) ~= (zj > z) and x < (xj - xi) * (z - zi) / (zj - zi) + xi then
			c = not c
		end
		j = i
	end
	return c
end

local function edgeDistance(poly: { any }, x: number, z: number): number
	local best = math.huge
	local j = #poly
	for i = 1, #poly do
		local ax, az, bx, bz = poly[j][1], poly[j][2], poly[i][1], poly[i][2]
		local dx, dz = bx - ax, bz - az
		local t = math.clamp(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0, 1)
		best = math.min(best, math.sqrt((x - (ax + t * dx)) ^ 2 + (z - (az + t * dz)) ^ 2))
		j = i
	end
	return best
end

local function innerPoint(poly: { any }): (number, number)
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, p in poly do
		x0, x1, z0, z1 = math.min(x0, p[1]), math.max(x1, p[1]), math.min(z0, p[2]), math.max(z1, p[2])
	end
	local bx, bz, bd = (x0 + x1) / 2, (z0 + z1) / 2, -1
	for x = x0, x1, 2 do
		for z = z0, z1, 2 do
			if inside(poly, x, z) then
				local d = edgeDistance(poly, x, z)
				if d > bd then
					bx, bz, bd = x, z, d
				end
			end
		end
	end
	return bx, bz
end

-- the look a floor piece wears (Material, MaterialVariant, Color), copied from a piece already in the place
local function lookOf(piece: BasePart?): { material: Enum.Material, variant: string, color: Color3 }?
	if not piece then
		return nil
	end
	return { material = piece.Material, variant = piece.MaterialVariant, color = piece.Color }
end

local function floorModel(zone: string, look: any, model: Model, markerTemplate: BasePart?)
	local poly = VenueBlockout.zonePolygons(layout)[zone]
	local triangles = VenueBlockout.triangulate(poly, {})
	local trench = VenueBlockout.trench(layout)
	if trench and VenueBlockout.rectTouches(poly, trench.cut) then
		triangles = VenueBlockout.carve(triangles, { trench.cut })
	end
	local lift = VenueLayout.floorY(layout, zone)
	local nested = VenueBlockout.nestedZones(layout)[zone]
	local top = if lift > 0 then lift elseif nested then 0.1 else 0
	local thickness = if lift > 0 then lift + 0.05 elseif nested then 0.1 else 0.5
	local n = 0
	for _, t in triangles do
		local pts = {}
		for i = 1, 3 do
			pts[i] = Vector3.new(t[i][1], top - thickness / 2, t[i][2])
		end
		local tri = ("%.4f,%.4f,%.4f,%.4f,%.4f,%.4f"):format(pts[1].X, pts[1].Z, pts[2].X, pts[2].Z, pts[3].X, pts[3].Z)
		for _, w in slabTriangle(model, "FloorPiece", pts[1], pts[2], pts[3], thickness) do
			w:SetAttribute("Tri", tri)
			w.Material = look.material
			if look.variant ~= "" then
				w.MaterialVariant = look.variant
			end
			w.Color = look.color
			n += 1
		end
	end
	local mx, mz = innerPoint(poly)
	local marker = markerTemplate and markerTemplate:Clone() or Instance.new("Part")
	marker.Name = "Floor"
	marker.Anchored = true
	marker.Transparency = 1
	marker.CanCollide = false
	marker.Color = look.color
	marker.CFrame = CFrame.new(mx, top - 0.1, mz)
	marker.Parent = model
	return n, mx, mz
end

-- LOOK -----------------------------------------------------------------------------------------------------------------------------
local function look()
	say(
		"LayoutVersion attr=%s (code expects %d); Layout attr=%s; fresh VenueLayout.version=%d",
		tostring(venue:GetAttribute("LayoutVersion")),
		layout.version,
		tostring(venue:GetAttribute("Layout")),
		layout.version
	)
	local okReal, realVersion = pcall(function()
		return require(RS.Shared.VenueLayout).version
	end)
	say(
		"cached (plugin) VenueLayout.version=%s: %s",
		tostring(realVersion),
		if okReal and realVersion == layout.version then "fresh" else "STALE (the script uses clones, so this does not matter)"
	)
	local vp, vl, vg = counts(venue)
	say("venue now: parts=%d lights=%d guis=%d", vp, vl, vg)
	say("-- delete targets")
	local dp, dl, dg = 0, 0, 0
	for _, d in DELETES do
		local inst = find(d[1])
		if inst then
			local p, l, g = counts(inst)
			if inst:IsA("BasePart") then
				p += 1
			end
			dp, dl, dg = dp + p, dl + l, dg + g
			say("  PRESENT %s: parts=%d lights=%d guis=%d (%s)", d[1], p, l, g, d[2])
		else
			say("  gone    %s", d[1])
		end
	end
	say("  delete total: parts=%d lights=%d guis=%d", dp, dl, dg)
	say("-- plates reading an old name")
	for _, h in oldPlates() do
		say("  %s", h)
	end
	say("-- annex pieces already in the place")
	for _, slot in layout.stations do
		if slot.zone == "WestAnnex" then
			say("  %s: %s", slot.name, tostring(venue:FindFirstChild(slot.name, true) ~= nil))
		end
	end
	local shell = venue:FindFirstChild("Shell")
	for _, n in { "Wall_AnnexWest_1", "JamGapFill", "SkyDoorPanel" } do
		say("  Shell/%s: %s", n, tostring(shell and shell:FindFirstChild(n) ~= nil))
	end
	say("  Arcade/WestAnnex: %s; Zones/BO_WestAnnex: %s", tostring(find("Arcade/WestAnnex") ~= nil), tostring(find("Zones/BO_WestAnnex") ~= nil))
	say("-- zones")
	local polys = VenueBlockout.zonePolygons(layout)
	local nested = VenueBlockout.nestedZones(layout)
	for _, z in { "ShowLounge", "WestAnnex", "JamRooms" } do
		local pts = {}
		for _, p in polys[z] or {} do
			table.insert(pts, ("(%g,%g)"):format(p[1], p[2]))
		end
		say("  %s: poly %s nested=%s floorY=%s", z, table.concat(pts, " "), tostring(nested[z]), tostring(VenueLayout.floorY(layout, z)))
	end
	say("-- doorways")
	local doors = find("Doorways")
	local frames = {}
	for _, c in if doors then doors:GetChildren() else {} do
		if string.sub(c.Name, 1, 6) == "Frame_" then
			table.insert(frames, c.Name)
		end
	end
	table.sort(frames)
	if doors then
		local p, _, g = counts(doors)
		say("  saved: %d children, %d parts, %d plates; frames %s", #doors:GetChildren(), p, g, table.concat(frames, ","))
	end
	local plan = DoorwayPlan.build(layout)
	local dry = Instance.new("Folder")
	local okDress, _, info = pcall(function()
		return require(server.DoorwayDress).dress(dry, { off = 0, layout = layout, staged = false })
	end)
	if okDress then
		local f = dry:FindFirstChild("Doorways")
		local fp, _, fg = counts(f)
		local names = {}
		for _, c in f:GetChildren() do
			if string.sub(c.Name, 1, 6) == "Frame_" then
				table.insert(names, c.Name)
			end
		end
		table.sort(names)
		say("  would make: %d frames, %d signs planned; %d parts, %d plates; frames %s", #plan.frames, #plan.signs, fp, fg, table.concat(names, ","))
	else
		say("  DoorwayDress dry run failed: %s", tostring(_))
	end
	dry:Destroy()
	say("-- missing required paths (VenueBlockout.requiredPaths)")
	local missing = {}
	for _, p in VenueBlockout.requiredPaths(layout, false) do
		if not find(p) then
			table.insert(missing, p)
		end
	end
	say("  %d missing: %s", #missing, table.concat(missing, ", "))
	say("-- probe: Studio can create the annex's classes")
	local okProbe, errProbe = pcall(function()
		local f = Instance.new("Folder")
		local part = Instance.new("Part")
		part.Parent = f
		local seat = Instance.new("Seat")
		seat:SetAttribute("CouchSeat", true)
		seat.Parent = f
		local pp = Instance.new("ProximityPrompt")
		pp.Parent = seat
		local w = Instance.new("WedgePart")
		w.Parent = f
		f.Parent = SS
		f:Destroy()
	end)
	say("  probe ok=%s %s", tostring(okProbe), tostring(errProbe))
	return finish()
end

-- APPLY ----------------------------------------------------------------------------------------------------------------------------
local function apply()
	local before = { counts(venue) }
	-- 1. deletes
	local deleted = {}
	local dparts, dlights = 0, 0
	for _, d in DELETES do
		local inst = find(d[1])
		if inst then
			local p, l = counts(inst)
			if inst:IsA("BasePart") then
				p += 1
			end
			dparts += p
			dlights += l
			inst:Destroy()
			table.insert(deleted, d[1])
		end
	end
	say("1 deleted %d of %d targets (%d parts, %d lights): %s", #deleted, #DELETES, dparts, dlights, table.concat(deleted, ", "))

	-- 2. floors: BO_ShowLounge now x -240..-128, BO_WestAnnex new (the Sports Court's floor look)
	local zones = venue:FindFirstChild("Zones")
	local annexModel = zones and zones:FindFirstChild("BO_WestAnnex")
	if zones and not annexModel then
		local lounge = zones:FindFirstChild("BO_ShowLounge")
		local court = zones:FindFirstChild("BO_SportsCourt")
		local loungeLook, markerTemplate
		for _, c in lounge:GetChildren() do
			if c.Name == "FloorPiece" and not loungeLook then
				loungeLook = lookOf(c)
			elseif c.Name == "Floor" then
				markerTemplate = c
			end
		end
		local courtPiece = court and court:FindFirstChild("FloorPiece")
		local annexLook = lookOf(courtPiece)
		if loungeLook and annexLook and markerTemplate then
			local template = markerTemplate:Clone()
			for _, c in lounge:GetChildren() do
				if c.Name == "FloorPiece" or c.Name == "Floor" then
					c:Destroy()
				end
			end
			local n1, x1, z1 = floorModel("ShowLounge", loungeLook, lounge, template)
			annexModel = Instance.new("Model")
			annexModel.Name = "BO_WestAnnex"
			annexModel:SetAttribute("Zone", "WestAnnex")
			local n2, x2, z2 = floorModel("WestAnnex", annexLook, annexModel, template)
			annexModel.Parent = zones
			template:Destroy()
			say(
				"2 floors: BO_ShowLounge rebuilt %d wedges (marker %.0f,%.0f); BO_WestAnnex built %d wedges (marker %.0f,%.0f) in %s / %s",
				n1,
				x1,
				z1,
				n2,
				x2,
				z2,
				annexLook.material.Name,
				annexLook.variant
			)
		else
			say(
				"2 floors SKIPPED: no template piece (lounge %s, court %s, marker %s)",
				tostring(loungeLook ~= nil),
				tostring(annexLook ~= nil),
				tostring(markerTemplate ~= nil)
			)
		end
	else
		say("2 floors: BO_WestAnnex already there")
	end

	-- 3. the annex
	local VenueModule = require(server.Venue)
	local WestAnnexBuild = require(server.WestAnnexBuild)
	local VenueKit = require(server.VenueKit)
	local added = WestAnnexBuild.ensure(venue, VenueModule, if DRESS then { dress = { dress = VenueKit.dress, skin = VenueKit.skin } } else nil)
	if added then
		say(
			"3 WestAnnexBuild.ensure: stations=%d props=%d wall=%s jamFill=%s skyPanel=%s",
			added.stations,
			added.props,
			tostring(added.wall),
			tostring(added.jamFill),
			tostring(added.skyPanel)
		)
	else
		say("3 WestAnnexBuild.ensure returned nil (no Arcade folder or no annex in the layout)")
	end

	-- 4. doorways
	local doors = find("Doorways")
	if doors and doors:FindFirstChild("Frame_WestAnnex") and #oldPlates() == 0 then
		say("4 doorways already dressed")
	else
		local ok, err = pcall(function()
			local _, info = require(server.DoorwayDress).dress(venue, { off = venue:GetAttribute("OffsetX") or 0, layout = layout, staged = false })
			return info
		end)
		local f = find("Doorways")
		local p, _, g = counts(f)
		say("4 DoorwayDress ok=%s %s: %d parts, %d plates", tostring(ok), if ok then "" else tostring(err), p, g)
	end

	-- 4b. zone floors that are not anchored (found at W3: the whole of Zones/BO_SportsCourt was saved unanchored, so in a playtest its invisible
	-- Floor marker fell out of the world after about 3.5 s and the rehearsal's contract row failed on Zones/BO_SportsCourt/Floor)
	local anchored = 0
	for _, d in if zones then zones:GetDescendants() else {} do
		if d:IsA("BasePart") and not d.Anchored then
			d.Anchored = true
			anchored += 1
		end
	end
	say("4b anchored %d zone parts that were loose", anchored)

	-- 5. the version
	venue:SetAttribute("LayoutVersion", layout.version)
	say("5 LayoutVersion = %s", tostring(venue:GetAttribute("LayoutVersion")))

	local after = { counts(venue) }
	say("venue parts %d -> %d, lights %d -> %d, guis %d -> %d", before[1], after[1], before[2], after[2], before[3], after[3])
	say("plates reading an old name now: %d %s", #oldPlates(), table.concat(oldPlates(), "; "))
	return finish()
end

if MODE == "look" then
	return look()
elseif MODE == "apply" then
	return apply()
end
temp:Destroy()
return "MODE must be look or apply"
