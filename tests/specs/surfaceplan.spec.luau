-- Batch 1 of the mesh and material plan (docs/mesh-replacement-plan.md): every zone's floor, every solid wall, the ground, the
-- columns and the stage decks get a real MaterialVariant from a plan that stays inside the 10-variant cap and the palette; the
-- dresser (server/SurfaceDress) applies exactly the plan, skips (and says so) what is missing from MaterialService, changes no
-- name, collision or position, and the entrance tunnel's pylon and pilasters stay inside the footprints of what they replace.

local roblox = require("@lune/roblox")

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local Palette = t.load("src/shared/VenuePalette.luau")
	local Zones = t.load("src/shared/ZoneAesthetics.luau")
	local Plan = t.load("src/shared/SurfacePlan.luau")
	local Dress = t.load("src/server/SurfaceDress.luau")
	local VenueV2 = t.load("src/server/VenueV2.luau")

	local layout = VenueLayout.get("redesign")
	local BASES = {
		Plastic = true,
		SmoothPlastic = true,
		Wood = true,
		WoodPlanks = true,
		Marble = true,
		Concrete = true,
		Brick = true,
		Carpet = true,
		CeramicTiles = true,
		Plaster = true,
		Rubber = true,
		Metal = true,
		Fabric = true,
		Granite = true,
	}

	t.equal("the surface materials are off until the variants are in the place", Config.Venue.SurfaceMaterials, false)

	-- The variants --------------------------------------------------------------------------------------------------
	local count = 0
	for name, v in Plan.Variants do
		count += 1
		t.check(name .. " names a base material a part can carry", BASES[v.base] == true)
	end
	t.check(("%d variants and %d reserved stay at the cap of %d"):format(count, #Plan.Reserved, Plan.MaxVariants), count + #Plan.Reserved <= Plan.MaxVariants)
	t.check("LaneWood and StadiumTier are declared (VR8)", Plan.Variants.LaneWood ~= nil and Plan.Variants.StadiumTier ~= nil)
	t.equal("the Sports Court floor is lane wood", Plan.classify("Floor", "BO_SportsCourt").variant, "LaneWood")
	t.equal("a bowl tier is stadium tier", Plan.classify("WestTier2Piece", "Bowl").variant, "StadiumTier")
	for _, v in Plan.variantsUsed() do
		t.check("the plan only asks for the declared variant " .. v, Plan.Variants[v] ~= nil)
	end

	-- Every zone has a floor, and every tint is a palette token ------------------------------------------------------------
	local function tokenOk(name: string, surface: boolean): boolean
		local role = Palette.roleOf(name)
		return role ~= nil and (not surface or Palette.isSurface(name))
	end
	for zone in Zones.Zones do
		local look = Plan.classify("FloorPiece", "BO_" .. zone)
		t.check(zone .. " has a floor variant", look ~= nil and Plan.Variants[look.variant] ~= nil)
		if look then
			t.check(
				zone .. "'s floor tint " .. tostring(look.tint) .. " is a surface token (base or soft surface)",
				look.tint ~= nil and tokenOk(look.tint, true)
			)
		end
		local marker = Plan.classify("Floor", "BO_" .. zone)
		t.check(zone .. "'s floor marker gets the same look", marker ~= nil and look ~= nil and marker.variant == look.variant)
	end
	t.equal("the lobby is terrazzo", Plan.classify("FloorPiece", "BO_Lobby").variant, "Terrazzo")
	t.equal("the food court is tile", Plan.classify("FloorPiece", "BO_FoodCourt").variant, "DinerTile")
	t.equal("the cafe is planks", Plan.classify("FloorPiece", "BO_BoardCafe").variant, "CafePlanks")
	t.equal("the Arcade is carpet", Plan.classify("FloorPiece", "BO_Arcade").variant, "ArcadeCarpet")
	t.equal("the Arcade's tint is its own floor token", Plan.classify("FloorPiece", "BO_Arcade").tint, Palette.Floors.Arcade)
	t.equal("the Video Alley is rubber", Plan.classify("FloorPiece", "BO_VideoAlley").variant, "BlackRubber")
	t.equal("the ground is carpet in Ink", Plan.classify("GroundPiece", "Shell").tint, "Ink")
	t.equal("a Floor part outside a zone is left alone", Plan.classify("Floor", "Decor"), nil)

	-- Walls, columns, stage decks -----------------------------------------------------------------------------------------
	t.equal("a solid wall is a wall panel", Plan.classify("Wall_ShellLobby_3", "Shell").variant, "WallPanel")
	t.equal("a wall keeps the colour its builder gave it", Plan.classify("Wall_ShellLobby_3", "Shell").tint, nil)
	t.equal("a rail is left alone", Plan.classify("Wall_RimRail_2", "Shell"), nil)
	t.equal("glass is left alone", Plan.classify("Wall_PartyGlass_5", "Shell"), nil)
	t.equal("the dome's translucent ring is left alone", Plan.classify("Wall_DomeRing_1", "BO_MogArena"), nil)
	t.equal("a column is brushed metal", Plan.classify("DomeColumn_1", "Columns").variant, "BrushedMetal")
	t.equal("the annex floor wears the Sports Court's lane wood (R-0026)", Plan.FloorVariant.WestAnnex, Plan.FloorVariant.SportsCourt)
	t.equal("...in the same tint", Plan.FloorTint.WestAnnex, Plan.FloorTint.SportsCourt)
	-- The room grade too (R-0026 review of W1, card 8ca707): the annex repeats the Sports Court's numbers, so a retune of one must move the other.
	do
		local tints = Config.ArcadeLook.RoomTints
		local court, annex = tints.SportsCourt, tints.WestAnnex
		t.check("the annex and the Sports Court both have a room tint", court ~= nil and annex ~= nil)
		t.check(
			"the annex grade is the Sports Court's (ambient, outdoor ambient, brightness)",
			court ~= nil
				and annex ~= nil
				and court.Ambient == annex.Ambient
				and court.OutdoorAmbient == annex.OutdoorAmbient
				and court.Brightness == annex.Brightness
		)
	end
	t.equal("the arena's stage deck is stage gloss", Plan.classify("DeckPiece", "Stage").variant, "StageGloss")
	t.equal("the arena's mouth ramp is rubber", Plan.classify("MouthRamp", "Bowl").variant, "BlackRubber")
	t.equal("a chair is not a surface", Plan.classify("SeatBase", "Checkers_1"), nil)
	for _, group in { Plan.Named } do
		for parent, named in group do
			for name, hit in named do
				t.check(parent .. "." .. name .. " uses a declared variant and a palette tint", Plan.Variants[hit[1]] ~= nil and tokenOk(hit[2], true))
			end
		end
	end
	for _, token in { Plan.GroundTint, Plan.ColumnTint, Plan.StageTint, Plan.RampTint } do
		t.check("the tint " .. token .. " is a surface token", tokenOk(token, true))
	end
	for name, style in Plan.PartStyles do
		t.check("the tunnel style " .. name .. " names a palette tint", Palette.roleOf(style.tint) ~= nil)
		t.check("the tunnel style " .. name .. " with a variant names a declared one", style.variant == nil or Plan.Variants[style.variant] ~= nil)
		if style.neon then
			t.check("a neon tunnel part is a small accent token (never a surface role)", not Palette.isSurface(style.tint))
		end
	end

	t.equal("the lobby's grout lines are replaced by the terrazzo", Plan.replacedBy("Grout14"), "Terrazzo")
	t.equal("the food court's checker squares are replaced by the tile", Plan.replacedBy("Checker_3_4"), "DinerTile")
	t.equal("a runner edge is not replaced", Plan.replacedBy("Line1_West"), nil)
	t.equal("a light wall colour is kept", Plan.wallTint(Palette.Blush), nil)
	t.equal("the dark Wall navy is lifted one step to Trim", Plan.wallTint(Palette.Wall), "Trim")

	-- The tunnel: the pylon stays inside the totem box, the pilasters stay near their columns --------------------------------------
	local pylon = Plan.pylon(82, 121, 0, 10)
	t.check(("the pylon is %d parts, about the plan's eight"):format(#pylon), #pylon >= 6 and #pylon <= 10)
	local topY = 0
	for _, p in pylon do
		t.check(p.name .. " fits the totem's 3 x 3 footprint", p.d <= 3.0 + 1e-9)
		t.check(p.name .. " is on the floor or above it", p.y - p.h / 2 >= -1e-9)
		topY = math.max(topY, p.y + p.h / 2)
	end
	t.check("the pylon is not taller than the box it replaces", topY <= 10 + 1e-6)
	local pil = Plan.pilaster("TunnelPilaster_1", 85, 109, 0, 3, 16)
	t.equal("a pilaster adds a plinth, a band and a capital", #pil, 3)
	for _, p in pil do
		t.check(p.name .. " stays under the pilaster's 16 height", p.y + p.h / 2 <= 16 + 1e-6)
	end

	-- The dresser on the built venue -------------------------------------------------------------------------------------------------
	local OFFSET = Config.Venue.StagedOffsetX
	local root = VenueV2.build(roblox.Instance.new("Folder"), OFFSET, true)
	local function describeVenue(): any
		local plainFloors, plainWalls, partsBefore, names = 0, 0, 0, {}
		for _, d in root:GetDescendants() do
			if d:IsA("BasePart") then
				partsBefore += 1
				table.insert(names, d.Name)
			end
		end
		return { parts = partsBefore }
	end
	local before = describeVenue()
	local positions = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			positions[d] = { d.CFrame.Position, d.Size, d.CanCollide, d.Name }
		end
	end
	local ctx = { off = OFFSET, layout = layout, staged = true }
	-- two stand-ins for the dressing's redundant parts, so the removal is checked without building the lobby
	local fakeDress = roblox.Instance.new("Model")
	fakeDress.Name = "FakeDress"
	fakeDress.Parent = root
	for _, name in { "Grout14", "Checker_2_2", "Line1_West" } do
		local part = roblox.Instance.new("Part")
		part.Name = name
		part.Parent = fakeDress
	end

	local none = Dress.dress(root, ctx, function()
		return false
	end)
	t.equal("with no variants nothing is applied", next(none.applied), nil)
	t.check("and every variant the plan needs is named as missing", #none.missing >= 6)
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "FloorPiece" then
			t.check("a floor keeps its plain look when its variant is missing", d.MaterialVariant == "")
			break
		end
	end

	local result = Dress.dress(root, ctx, function()
		return true
	end)
	t.equal("with every variant nothing is skipped", result.skipped, 0)
	t.equal("the grout line and the checker square are removed", result.removed, 2)
	t.check("and the runner edge stays", fakeDress:FindFirstChild("Line1_West") ~= nil and fakeDress:FindFirstChild("Grout14") == nil)
	fakeDress:Destroy()
	t.equal("and none is missing", #result.missing, 0)
	local floors, grounds, walls, plainFloor, plainGround, plainWall, wrongBase = 0, 0, 0, 0, 0, 0, 0
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and not d:IsA("MeshPart") then
			local look = Plan.classify(d.Name, d.Parent and d.Parent.Name)
			if look then
				if d.MaterialVariant ~= look.variant then
					if look.kind == "floor" then
						plainFloor += 1
					elseif look.kind == "ground" then
						plainGround += 1
					elseif look.kind == "wall" then
						plainWall += 1
					end
				end
				if d.Material ~= roblox.Enum.Material[Plan.Variants[look.variant].base] then
					wrongBase += 1
				end
				if look.tint and d.Color ~= Palette[look.tint] then
					wrongBase += 1
				end
				floors += if look.kind == "floor" then 1 else 0
				grounds += if look.kind == "ground" then 1 else 0
				walls += if look.kind == "wall" then 1 else 0
			end
		end
	end
	t.check(("%d floor parts, %d ground parts and %d wall slabs are dressed"):format(floors, grounds, walls), floors > 200 and grounds > 100 and walls > 80)
	t.equal("no floor part keeps the plain look", plainFloor, 0)
	t.equal("no ground part keeps the plain look", plainGround, 0)
	t.equal("no solid wall keeps the plain look", plainWall, 0)
	t.equal("every dressed part carries the variant's base material and the planned tint", wrongBase, 0)
	t.check(
		"the variants applied are all declared",
		(function()
			for v in result.applied do
				if Plan.Variants[v] == nil then
					return false
				end
			end
			return true
		end)()
	)

	-- Nothing the game finds moves or changes: names, collision, sizes and positions of every part that existed before
	local changed = 0
	for d, was in positions do
		if d.Parent ~= nil and d.Name ~= "Landmark_TunnelTotem" then
			if (d.CFrame.Position - was[1]).Magnitude > 1e-6 or d.Size ~= was[2] or d.CanCollide ~= was[3] or d.Name ~= was[4] then
				changed += 1
			end
		end
	end
	t.equal("no part moved, resized, renamed or changed its collision", changed, 0)

	-- The tunnel dressing: one Model, the plan's parts, the totem box stays solid but invisible; a second dress replaces the first
	local dressModel = root:FindFirstChild("SurfaceDress")
	t.check("the tunnel parts are one Model called SurfaceDress", dressModel ~= nil and dressModel.ClassName == "Model")
	local built = 0
	local collide = 0
	for _, d in dressModel:GetDescendants() do
		if d:IsA("BasePart") then
			built += 1
			collide += if d.CanCollide or d.CanQuery or d.CanTouch then 1 else 0
		end
	end
	t.equal("it holds exactly the planned parts", built, result.tunnel)
	t.equal("and they are all decor: no collision, no query, no touch", collide, 0)
	t.equal("the pylon and two pilasters make 8 + 3 + 3 parts", result.tunnel, 14)
	local totem = root.Zones.BO_EntranceTunnel:FindFirstChild("Landmark_TunnelTotem")
	t.check("the grey totem box is invisible but still solid", totem ~= nil and totem.Transparency == 1 and totem.CanCollide == true)
	local again = Dress.dress(root, ctx, function()
		return true
	end)
	local models = 0
	for _, c in root:GetChildren() do
		models += if c.Name == "SurfaceDress" then 1 else 0
	end
	t.equal("a second dress replaces the first", models, 1)
	t.equal("and gives the same numbers", again.tunnel, result.tunnel)
	t.check("the venue grew by only the tunnel parts", describeVenue().parts == before.parts + result.tunnel)
	t.check("the none run left the redundant parts alone", none.removed == 0)
end
