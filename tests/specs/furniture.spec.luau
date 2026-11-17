-- Batch 1 of the mesh and material plan, furniture (docs/mesh-replacement-plan.md F1 to F7): the plan (Shared/FurniturePlan) skins every
-- cabinet stool, the six snack-bar stools and the lobby's benches from the seat they stand on, and the dresser (server/FurnitureDress)
-- builds exactly that with a template lookup: every seat keeps its name, class, size, position, collision and attributes (the game finds
-- seats by them), the skin is anchored and inert, stands from the floor to the top of the seat, and a missing template changes nothing.
-- Fake templates stand in for the generated meshes (they live in the place, not in git).

local roblox = require("@lune/roblox")

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local LobbyPlan = t.load("src/shared/LobbyPlan.luau")
	local Plan = t.load("src/shared/FurniturePlan.luau")
	local Palette = t.load("src/shared/VenuePalette.luau")
	local Dress = t.load("src/server/FurnitureDress.luau")
	local LobbyDress = t.load("src/server/LobbyDress.luau")
	local VenueKit = t.load("src/server/VenueKit.luau")
	local VenueV2 = t.load("src/server/VenueV2.luau")

	local layout = VenueLayout.get("redesign")
	t.equal("the seat skins are off until the meshes are in the place", Config.Venue.SkinSeats, false)
	t.equal("and so is the diner counter", Config.Venue.DinerCounter, false)

	-- The plan -----------------------------------------------------------------------------------------------------------------
	local total = 0
	for _, g in Plan.CabinetGames do
		t.check(g .. " is a game of the venue", Config.GameNames[g] ~= nil)
		total += Plan.SeatsPerGame[g]
	end
	t.equal("the cabinet stools add up to 76 (69, and the west annex's 7)", total, Plan.CabinetSeatCount)
	t.equal("three looks of the arcade stool", #Plan.StoolLooks, 3)
	local seen = {}
	for i = 1, 10 do
		local look = Plan.stoolLook("Snake", i, 1)
		seen[look] = true
		t.check("neighbouring Snake stations wear different stools (" .. i .. ")", look ~= Plan.stoolLook("Snake", i + 1, 1))
	end
	t.equal(
		"a bank of ten uses all three looks",
		(function()
			local n = 0
			for _ in seen do
				n += 1
			end
			return n
		end)(),
		3
	)
	t.check("a station's two seats wear different stools", Plan.stoolLook("BrickBuddies", 3, 1) ~= Plan.stoolLook("BrickBuddies", 3, 2))
	local skin = Plan.skinFor("ArcadeStool", { name = "Seat1", x = 10, z = 20, floorY = 0, topY = 2, yaw = 30 })
	t.equal("a skin stands from the floor to the seat top", skin.height, 2)
	t.equal("and at the seat's place", skin.x * 100 + skin.z, 1020)
	local snack = Plan.snackStools({ { name = "SnackStool1", x = 1, z = 2, floorY = 0, topY = 3.4, yaw = 0 } })
	t.equal("the snack-bar skin is the diner stool", snack[1].template, "DinerStool")
	t.equal("3.4 tall", snack[1].height, 3.4)
	local benches = Plan.lobbyBenches(layout)
	t.equal("eight lobby benches", #benches, #LobbyPlan.Benches)
	for _, b in benches do
		t.equal(b.id .. " is the mall bench", b.template, "BenchB")
		t.equal(b.id .. " keeps the plan's size", b.height, LobbyPlan.Bench.height)
	end
	t.check("the part-built stool pieces are named for removal", Plan.replacedStoolPart("Stool3_Cushion") and Plan.replacedStoolPart("Stool6_Rim"))
	t.check("a SnackStool seat or pole is never removed", not Plan.replacedStoolPart("SnackStool3") and not Plan.replacedStoolPart("SnackStool3Pole"))

	-- The dresser, with fake templates ----------------------------------------------------------------------------------------------
	local OFFSET = Config.Venue.StagedOffsetX
	local root = VenueV2.build(roblox.Instance.new("Folder"), OFFSET, true)
	local function fakeTemplate(name: string, partNames: { string }, size: any): any
		local model = roblox.Instance.new("Model")
		model.Name = name
		for i, partName in partNames do
			local part = roblox.Instance.new("MeshPart")
			part.Name = partName
			part.TextureID = "rbxassetid://1"
			part.Size = roblox.Vector3.new(size[1], size[2] / #partNames, size[3])
			part.CFrame = roblox.CFrame.new(0, (i - 0.5) * size[2] / #partNames, 0)
			part.Parent = model
		end
		return model
	end
	local lobbyKit = {
		PalmPlanter = fakeTemplate("PalmPlanter", { "pot_geom", "trunk_geom", "fronds_geom" }, { 5, 5, 3.8 }),
		PalmPlanterB = fakeTemplate("PalmPlanterB", { "planter_geom", "palm_geom", "shrubs_geom" }, { 6, 6.5, 5.7 }),
		SoftServeCone = fakeTemplate("SoftServeCone", { "pedestal_geom", "cone_geom", "swirl_geom" }, { 7.5, 18, 7.5 }),
		CafeTableSet = fakeTemplate("CafeTableSet", { "table_geom", "chair left_geom", "chair right_geom" }, { 5.1, 3.2, 3 }),
		PartyBooth = fakeTemplate("PartyBooth", { "seat_geom", "backrest_geom", "table_geom", "lamp_geom" }, { 6.5, 5, 5 }),
		DinerBooth = fakeTemplate("DinerBooth", { "body_geom", "counter top_geom", "chrome edge_geom", "footrail_geom" }, { 5.5, 3.7, 4 }),
		Bench = fakeTemplate("Bench", { "cushion_geom", "frame_geom", "glow strip_geom" }, { 3.6, 2.4, 1.7 }),
		Bin = fakeTemplate("Bin", { "body_geom", "lid_geom", "rim_geom" }, { 2, 2.5, 2 }),
	}
	local ctx = { off = OFFSET, layout = layout, staged = true }
	LobbyDress.dress(root, ctx, function(name: string)
		return lobbyKit[name]
	end)
	local kit = {
		ArcadeStool = fakeTemplate("ArcadeStool", { "body_geom" }, { 1.7, 2, 1.7 }),
		ArcadeStoolB = fakeTemplate("ArcadeStoolB", { "body_geom" }, { 1.6, 2, 1.6 }),
		ArcadeStoolC = fakeTemplate("ArcadeStoolC", { "body_geom" }, { 1.9, 2, 1.9 }),
		DinerStool = fakeTemplate("DinerStool", { "body_geom" }, { 2, 3.4, 2 }),
		BenchB = fakeTemplate("BenchB", { "body_geom" }, { 5, 3.4, 2.4 }),
	}
	local function lookup(name: string): any
		return kit[name]
	end

	-- what must not change: every seat, with its name, class, size, position, collision and attributes
	local before = {}
	local seatCount = 0
	for _, d in root:GetDescendants() do
		if d:IsA("Seat") then
			seatCount += 1
			before[d] = { d.Name, d.Size, d.CFrame.Position, d.CanCollide, d:GetAttribute("SnackStool"), d.Parent.Name, d.Parent:GetAttribute("GameType") }
		end
	end
	t.equal("the staged venue has 100 seats: 76 cabinet stools, 18 board seats and 6 snack stools", seatCount, 100)
	local lobbyBefore, foodBefore = 0, 0
	for _, d in root.Lobby:GetDescendants() do
		lobbyBefore += if d:IsA("BasePart") then 1 else 0
	end
	for _, d in root.FoodCourt:GetDescendants() do
		foodBefore += if d:IsA("BasePart") then 1 else 0
	end

	local bare = Dress.dress(root, ctx, function()
		return nil
	end)
	t.equal("without the kit nothing is skinned", bare.stools + bare.snackStools + bare.benches, 0)
	t.equal("and the twelve templates the plan needs so far are named as missing (the chairs wait for their table)", #bare.missing, 12)
	for d, was in before do
		t.check(was[6] .. "/" .. was[1] .. " is untouched without the kit", d.Transparency == 0 or d:GetAttribute("SnackStool") == true)
	end

	local off = Dress.dress(root, ctx, lookup, { seats = false, diner = false })
	t.equal(
		"with both switches off nothing is dressed",
		off.stools + off.snackStools + off.benches + off.counterModules + off.dinerTables + off.boardTables + off.cafeSwaps,
		0
	)
	local result = Dress.dress(root, ctx, lookup)
	t.equal("only the seven stage 3 and 4 templates are missing", #result.missing, 7)
	t.equal("76 cabinet stools are skinned", result.stools, Plan.CabinetSeatCount)
	t.equal("6 snack-bar stools are skinned", result.snackStools, 6)
	t.equal("8 lobby benches are swapped", result.benches, 8)
	t.equal("the part-built snack stools' 24 pieces are removed", result.removed, 24)

	local moved, renamed, hiddenSeats, skinned, onFloor, topOk, inert, widest = 0, 0, 0, 0, 0, 0, 0, 0
	for d, was in before do
		if d.Name ~= was[1] or d.Parent == nil or d.Parent.Name ~= was[6] or d.Parent:GetAttribute("GameType") ~= was[7] then
			renamed += 1
		end
		if d.Size ~= was[2] or (d.CFrame.Position - was[3]).Magnitude > 1e-6 or d.CanCollide ~= was[4] or d:GetAttribute("SnackStool") ~= was[5] then
			moved += 1
		end
		local skinPart = d.Parent:FindFirstChild("SeatSkin_" .. d.Name)
		if skinPart then
			skinned += 1
			hiddenSeats += if d.Transparency == 1 then 1 else 0
			local lo, hi = VenueKit.bounds(skinPart)
			local centre = (lo + hi) / 2
			onFloor += if math.abs(lo.Y - (was[3].Y - was[2].Y / 2 - (if d:GetAttribute("SnackStool") then 3.0 else 1.2))) < 0.31 then 1 else 0
			topOk += if math.abs(hi.Y - (was[3].Y + was[2].Y / 2)) < 0.01 then 1 else 0
			t.check(
				d.Parent.Name .. "/" .. d.Name .. "'s skin stands on the seat",
				math.abs(centre.X - was[3].X) < 0.01 and math.abs(centre.Z - was[3].Z) < 0.01
			)
			local ok = true
			for _, p in skinPart:GetDescendants() do
				if p:IsA("BasePart") then
					widest = math.max(widest, p.Size.X, p.Size.Z) -- (a turned box has a bigger bounding box, so its own size is measured)
				end
				if p:IsA("BasePart") and (not p.Anchored or p.CanCollide or p.CanQuery or p.CanTouch) then
					ok = false
				end
			end
			inert += if ok then 1 else 0
		end
	end
	t.equal("every seat is still where it was, as big as it was, as solid and with its attributes", moved, 0)
	t.equal("and keeps its name and its station", renamed, 0)
	t.equal("82 seats wear a skin", skinned, 82)
	t.equal("and are invisible under it", hiddenSeats, 82)
	t.equal("every skin's top is the seat's top", topOk, 82)
	t.equal("every skin's foot is on the floor under it", onFloor, 82)
	t.equal("every skin is anchored and inert", inert, 82)
	t.check(("the widest skin is %.2f, inside a seat's 2.4 plus a hand"):format(widest), widest <= 2.6)

	-- the lobby: the mall bench stands where the old one did, and the part count falls
	local lobbyAfter, foodAfter = 0, 0
	for _, d in root.Lobby:GetDescendants() do
		lobbyAfter += if d:IsA("BasePart") then 1 else 0
	end
	for _, d in root.FoodCourt:GetDescendants() do
		foodAfter += if d:IsA("BasePart") then 1 else 0
	end
	-- (the fake BenchB has one part where the fake Bench has three)
	t.equal("the lobby lost 16 parts (8 benches of 3 parts became 8 of 1)", lobbyBefore - lobbyAfter, 16)
	t.equal("the food court lost the 24 part-built stool pieces and gained 6 skins", foodBefore - foodAfter, 24 - 6)
	local benchModels = 0
	for _, d in root.Lobby:GetDescendants() do
		if d:IsA("Model") and d:GetAttribute("Template") == "BenchB" then
			benchModels += 1
		end
		t.check("no old bench remains", not (d:IsA("Model") and d:GetAttribute("Template") == "Bench"))
	end
	t.equal("eight BenchB stamps", benchModels, 8)

	-- Stages 3 and 4: the diner and the board cafe ---------------------------------------------------------------------------------------
	local function fakeChair(name: string): any
		local m = fakeTemplate(name, { "body_geom" }, { 2.2, 3.64, 2.2 })
		m:SetAttribute("SeatTopFrac", 0.55)
		return m
	end
	kit.CounterModule = fakeTemplate("CounterModule", { "body_geom" }, { 6, 4.2, 3.5 })
	kit.SoftServeMachine = fakeTemplate("SoftServeMachine", { "body_geom" }, { 2.8, 3.6, 2.4 })
	kit.DinerTableSet = fakeTemplate("DinerTableSet", { "body_geom" }, { 9, 3.4, 9 })
	kit.DinerBoothTable = fakeTemplate("DinerBoothTable", { "body_geom" }, { 5.2, 3.05, 4.6 })
	kit.BoardTable = fakeTemplate("BoardTable", { "body_geom" }, { 3, 2.4, 3 })
	kit.PartyBoothB = fakeTemplate("PartyBoothB", { "body_geom" }, { 5.9, 6, 4.2 })
	kit.CafeTableSetB = fakeTemplate("CafeTableSetB", { "body_geom" }, { 4.8, 4.9, 4.4 })
	kit.BoardChair = fakeChair("BoardChair")
	kit.BoardChairB = fakeChair("BoardChairB")
	local tablePlace = {}
	for _, d in root:GetDescendants() do
		if d:IsA("Model") and table.find(Plan.BoardGames, d:GetAttribute("GameType")) and d:FindFirstChild("TableTop") then
			local top = d.TableTop
			tablePlace[d] = { top.Name, top.Size, top.CFrame.Position, top.CanCollide, top.Transparency, d:GetAttribute("GameType") }
		end
	end
	t.equal(
		"nine board tables in the cafe",
		(function()
			local n = 0
			for _ in tablePlace do
				n += 1
			end
			return n
		end)(),
		Plan.BoardTableCount
	)
	local foodParts = 0
	for _, d in root.FoodCourt:GetDescendants() do
		foodParts += if d:IsA("BasePart") then 1 else 0
	end
	local cafeParts = 0
	for _, d in root.BoardCafe:GetDescendants() do
		cafeParts += if d:IsA("BasePart") then 1 else 0
	end
	local full = Dress.dress(root, ctx, lookup)
	t.equal("no template is missing now", #full.missing, 0)
	t.equal("five counter modules", full.counterModules, 5)
	t.equal("the soft-serve machine", full.machine, 1)
	t.equal("four diner table sets", full.dinerTables, 4)
	t.equal("two booth tables", full.boothTables, 2)
	t.equal("four party booths and four cafe table sets are swapped for the palette-true ones", full.cafeSwaps, 8)
	local oldStamps, newBooths, newSets = 0, 0, 0
	for _, d in root.BoardCafe:GetDescendants() do
		if d:IsA("Model") then
			local tpl = d:GetAttribute("Template")
			oldStamps += if tpl == "PartyBooth" or tpl == "CafeTableSet" then 1 else 0
			newBooths += if tpl == "PartyBoothB" then 1 else 0
			newSets += if tpl == "CafeTableSetB" then 1 else 0
		end
	end
	t.equal("no old party booth or table set stamp remains", oldStamps, 0)
	t.equal("four PartyBoothB and four CafeTableSetB stand", newBooths * 10 + newSets, 44)
	t.equal("nine board tables are skinned", full.boardTables, Plan.BoardTableCount)
	t.equal("and 18 board chairs", full.boardChairs, Plan.BoardChairCount)
	-- the part-built counter, machine and table pieces are gone, the kept ones stay
	local kept = {}
	for _, d in root.FoodCourt:GetDescendants() do
		if d:IsA("BasePart") then
			kept[d.Name] = true
			t.check(d.Name .. " is not a replaced piece", not Plan.replacedCounterPart(d.Name) and not Plan.replacedTablePart(d.Name))
		end
	end
	t.check(
		"the end caps, napkins and sauce bottles stay",
		kept.Counter_CapNorth and kept.Counter_CapSouth and kept.Napkins1 and kept.SauceRed1 and kept.DTable1_Sauce
	)
	local foodAfter2 = 0
	for _, d in root.FoodCourt:GetDescendants() do
		foodAfter2 += if d:IsA("BasePart") then 1 else 0
	end
	t.check(("the food court lost parts: %d -> %d"):format(foodParts, foodAfter2), foodAfter2 < foodParts)
	-- the counter: five modules end to end along the counter's footprint, the machine at the north end on the counter top
	local C = LobbyPlan.Counter
	local zs = {}
	for _, d in root.FoodCourt.FoodCourtDress.Counter:GetChildren() do
		if string.sub(d.Name, 1, 13) == "CounterModule" then
			local lo, hi = VenueKit.bounds(d)
			table.insert(zs, (lo.Z + hi.Z) / 2)
			t.check(d.Name .. " fills the counter's depth", math.abs((hi.X - lo.X) - (C.x1 - C.x0)) < 0.01)
			t.near(d.Name .. " is a module long", hi.Z - lo.Z, (C.z1 - C.z0) / 5, 0.01)
			t.near(d.Name .. " stands as high as the counter", hi.Y, C.top, 0.01)
		end
	end
	table.sort(zs)
	t.equal("five module centres", #zs, 5)
	t.near("the first module starts at the counter's north end", zs[1], C.z0 + 3, 0.01)
	t.near("the last ends at the south end", zs[5], C.z1 - 3, 0.01)
	local machine = root.FoodCourt.FoodCourtDress.Counter:FindFirstChild("SoftServeMachine")
	local mlo, mhi = VenueKit.bounds(machine)
	t.near("the machine stands on the counter top", mlo.Y, C.top, 0.01)
	t.check("and at the north end", mhi.Z < C.z0 + 4)
	-- the board tables: TableTop and every seat unchanged; the skin's top is TableTop's top and it covers TableTop's footprint
	local boardMoved, topOk, footOk, chairTopOk, chairBad = 0, 0, 0, 0, 0
	for model, was in tablePlace do
		local top = model.TableTop
		if
			top.Name ~= was[1]
			or top.Size ~= was[2]
			or (top.CFrame.Position - was[3]).Magnitude > 1e-6
			or top.CanCollide ~= was[4]
			or model:GetAttribute("GameType") ~= was[6]
		then
			boardMoved += 1
		end
		local skin = model:FindFirstChild("TableSkin")
		if skin then
			local lo, hi = VenueKit.bounds(skin)
			-- the base reaches the underside of the TableTop (its top minus its thickness)
			topOk += if math.abs(hi.Y - (was[3].Y - was[2].Y / 2)) < 0.01 and math.abs(lo.Y) < 0.01 then 1 else 0
			local ok = model.TableTop.Transparency == 0
			local tinted = true
			for _, p in skin:GetDescendants() do
				if p:IsA("BasePart") then
					tinted = tinted and p.Color == Palette[Plan.BoardTableTint]
					ok = ok and math.max(p.Size.X, p.Size.Z) <= math.min(was[2].X, was[2].Z) and not p.CanCollide and p.Anchored
					local c = p.CFrame.Position
					ok = ok and math.abs(c.X - was[3].X) < 0.01 and math.abs(c.Z - was[3].Z) < 0.01
				end
			end
			footOk += if ok and tinted then 1 else 0
		end
		for _, seat in model:GetChildren() do
			if seat:IsA("Seat") then
				local chair = model:FindFirstChild("SeatSkin_" .. seat.Name)
				if chair then
					local lo, hi = VenueKit.bounds(chair)
					chairTopOk += if math.abs((hi.Y - lo.Y) * 0.55 - (seat.CFrame.Position.Y + seat.Size.Y / 2 - lo.Y)) < 0.02
							and math.abs(lo.Y) < 0.01
						then 1
						else 0
					chairBad += if seat.Transparency == 1 and seat:GetAttribute("SnackStool") == nil then 0 else 1
				end
			end
		end
	end
	t.equal("every TableTop keeps its name, size, place, collision and its table's game", boardMoved, 0)
	t.equal("every table base reaches the underside of its TableTop, on the floor", topOk, Plan.BoardTableCount)
	t.equal("stands centred under it inside its footprint, anchored and inert, with the TableTop still visible", footOk, Plan.BoardTableCount)
	t.equal("every chair's cushion meets its Seat's top, on the floor", chairTopOk, Plan.BoardChairCount)
	t.equal("and its Seat is invisible", chairBad, 0)
	t.near(
		"a chair at the near end of the table faces the table (turned half way round)",
		math.abs(Plan.boardChair({ name = "Seat1", seatNo = 1, x = 0, z = 4.4, floorY = 0, topY = 2 }, 0, 0).yaw),
		180,
		1e-6
	)
	t.equal("Seat2 wears the other chair", Plan.boardChair({ name = "Seat2", seatNo = 2, x = 0, z = -4.4, floorY = 0, topY = 2 }, 0, 0).template, "BoardChairB")
	-- the BoardCafe gained 9 tables and 18 chairs
	local cafeAfter = 0
	for _, d in root.BoardCafe:GetDescendants() do
		cafeAfter += if d:IsA("BasePart") then 1 else 0
	end
	t.equal("the cafe gained 27 parts and lost 20 to the one-part swaps (the old table pieces stay as invisible colliders)", cafeAfter - cafeParts, 27 - 12 - 8)
	t.check("the cafe stays inside its 300", cafeAfter <= 300)

	-- a second dress replaces, never doubles
	local again = Dress.dress(root, ctx, lookup)
	t.equal("a second dress skins the same seats", again.stools, 76)
	local skins = 0
	for _, d in root:GetDescendants() do
		skins += if d:IsA("Model") and string.sub(d.Name, 1, 9) == "SeatSkin_" then 1 else 0
	end
	t.equal("and there are still 100 seat skins: the 82 stools and the 18 board chairs", skins, 100)
end
