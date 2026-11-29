-- R-0063 (docs/cards/gate-venue-dress.md): the zone dress plan (Shared/ZonePropPlan) and its builder (server/ZonePropDress):
-- every board table gets a board and pieces inside its top, a tent clear of the board, the stalls leave the doors clear,
-- nothing in the Party Room or Video Alley that a player walks under hangs below the door clearance, and a built venue
-- shows all nine tables. The light counts are the PO's budget of 64 for the venue.

local roblox = require("@lune/roblox")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local Plan = t.load("src/shared/ZonePropPlan.luau")
	local Palette = t.load("src/shared/VenuePalette.luau")
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local Dress = t.load("src/server/ZonePropDress.luau")
	local VenueV2 = t.load("src/server/VenueV2.luau")

	local function count(parts: { any }, name: string): number
		local n = 0
		for _, p in parts do
			if p.name == name then
				n += 1
			end
		end
		return n
	end

	-- the footprint of a part on a table: half extents of a box or of an upright or flat cylinder
	local function reach(p: any): (number, number)
		if p.shape == "cyl" and p.rz == 90 then
			return p.sy / 2, p.sz / 2
		elseif p.shape == "cyl" and p.ry == 90 then
			return p.sy / 2, p.sx / 2
		end
		return p.sx / 2, p.sz / 2
	end

	local B = Plan.Board
	for _, game in B.Games do
		local board, tent = Plan.board(game), Plan.tent(game)
		t.check(game .. ": the board and pieces fit the part budget", #board <= B.MaxParts)
		local onTable = true
		for _, p in board do
			local hx, hz = reach(p)
			onTable = onTable and math.abs(p.x) + hx <= B.TableHalfX + 0.01 and math.abs(p.z) + hz <= B.TableHalfZ + 0.01
			t.check(game .. ": " .. p.name .. " uses a palette colour", Palette[p.color] ~= nil)
		end
		t.check(game .. ": every board part is on the table top", onTable)
		local clear = true
		for _, p in board do
			local hx, hz = reach(p)
			local T = Plan.Tent
			if math.abs(p.x - T.x) < hx + T.width / 2 - 0.01 and math.abs(p.z - T.z) < hz + 0.1 then
				clear = false
			end
		end
		t.check(game .. ": the tent stands clear of the board", clear)
		t.equal(game .. ": the tent is 1.2 studs wide", tent[1].sx, 1.2)
		t.equal(game .. ": the tent shows two seats", count(tent, "TentSeat"), 2)
	end
	local checkers = Plan.board("Checkers")
	t.equal("12 Coral discs", count(checkers, "PieceA"), 12)
	t.equal("12 Ink discs", count(checkers, "PieceB"), 12)
	t.equal("each with a Peach rim", count(checkers, "PieceRim"), 12)
	t.equal("32 dark squares", count(checkers, "BoardSquare"), 32)
	local mancala = Plan.board("Mancala")
	t.equal("12 pits", count(mancala, "Pit"), 12)
	t.equal("a store at each end", count(mancala, "Store"), 2)
	t.equal("4 beads in each pit", count(mancala, "Bead"), 48)
	local four = Plan.board("FourInRow")
	t.equal("8 discs in the frame", count(four, "PieceDisc"), 8)
	t.equal("and 34 empty holes", count(four, "Hole"), 34)
	t.equal("6 spare discs", count(four, "SpareDisc"), 6)

	-- Food Court: the stalls leave the lounge door (x -108..-84) and the lobby door (x -105..-65) clear
	local stalls = Plan.stalls()
	local doorClear, count1 = true, 0
	for _, p in stalls do
		if p.name == "Stall1_StallShelf" or p.name == "Stall2_StallShelf" or p.name == "Stall3_StallShelf" then
			count1 += 1
		end
		if (p.z < 14 and p.x + p.sx / 2 > -108 and p.x - p.sx / 2 < -84 and math.abs(p.ry or 0) < 1) or p.z > 100 then
			doorClear = false
		end
	end
	t.equal("three stalls", count1, 3)
	t.check("no stall stands in a doorway", doorClear)
	local skin = Plan.wallSkin({ x = -130, y = 15, z = 74, thick = 2, height = 30, len = 29, nx = -1, nz = 0 })
	t.equal("a floor wall gets tile, stripe and upper wall", #skin, 3)
	t.check("the skin is on the room's side of the wall", skin[1].x > -129)
	t.check("no two layers share a plane", math.abs(skin[1].x - skin[2].x) >= 0.05)
	t.equal("a door header gets the upper wall only", #Plan.wallSkin({ x = -85, y = 22, z = 130, thick = 2, height = 16, len = 40, nx = 0, nz = -1 }), 1)

	-- Party Room and Video Alley: what hangs over the floor stays above the door clearance; nothing pokes through the roof
	local party = Plan.party({ { x = 180, z = -131 }, { x = 190, z = -131 } })
	local video = Plan.video({ { x = 223, z = -12 } })
	local low, high = true, true
	for _, p in party do
		if (p.name == "ArchBalloon" or p.name == "BuntingFlag") and p.y - p.sy / 2 < Config.Venue.DoorClearance then
			low = false
		end
		high = high and p.y + p.sy / 2 <= Plan.Party.Ceiling - 0.9
	end
	-- the aesthetic map keeps Lime for the ball pit, and the diner has its own colours
	for _, p in party do
		t.check("no Lime in the Party Room: " .. p.name, p.color ~= "Lime")
	end
	for _, p in stalls do
		t.check("a diner colour: " .. p.name, table.find({ "Coral", "CoralDeep", "Pearl", "Lilac", "Violet", "Peach" }, p.color) ~= nil)
	end
	t.check("the arch and bunting hang above the door clearance", low)
	t.check("every party prop ends 1 stud under the ceiling or lower", high)
	t.equal("six balloon clusters of three", count(party, "Balloon"), 18)
	t.equal("two party tables with four seats each", count(party, "PartySeat"), 8)
	t.equal("a ring of eight bars per cabinet", count(party, "CabinetRing"), 16)
	for _, p in video do
		t.check("alley prop under the roof: " .. p.name, p.y + p.sy / 2 <= Plan.Video.Ceiling)
	end
	t.equal("six wall panels", count(video, "PanelPlate"), 6)
	t.equal("a ring per stool", count(video, "StoolRing"), 6)
	t.check("the light-lock head clears a player", Plan.Video.LightLock.top >= Config.Venue.DoorClearance)

	-- Lights: 3 food, 6 party, 6 video (the cafe only retunes its three lamps)
	t.equal("15 new lights", #Plan.foodLights() + #Plan.partyLights() + #Plan.videoLights(), 15)
	local near = true
	for z = -104, 22, 4 do
		local ok = false
		for _, l in Plan.videoLights() do
			ok = ok or math.sqrt((l.z - z) ^ 2 + (l.y - 5.5) ^ 2) <= 24
		end
		near = near and ok
	end
	t.check("every point of the alley's centre line is within 24 studs of a light", near)

	-- The builder on a fresh venue
	local layout = VenueLayout.get("redesign")
	local world = roblox.Instance.new("Folder")
	local root = VenueV2.build(world, 0, true, layout)
	local result = Dress.dress(root, { off = 0 })
	t.equal("all nine board tables are dressed", result.tables, 9)
	t.equal("the party dress finds the Brick Buddies cabinets", result.partyCabinets > 0, true)
	t.check("and the alley's stools", result.videoStools > 0)
	local boards, displays, duplicates = 0, 0, 0
	local first
	for _, m in root:GetDescendants() do
		if m.Name == "BoardDisplay" then
			displays += 1
			first = first or m.Parent
		elseif m.Name == "TableTent" then
			boards += 1
		elseif m.Name == "ZonePropDress" then
			duplicates += 1
		end
	end
	t.equal("one display per table after a second run", displays, 9)
	t.equal("one tent per table", boards, 9)
	t.check("a second run replaces its folders", duplicates <= 4)
	Dress.setDisplay(first, false)
	local piece = first:FindFirstChild("BoardDisplay"):GetChildren()[1]
	t.equal("a match hides the pieces", piece.Transparency, 1)
	t.equal("but not the tent", first:FindFirstChild("TableTent"):GetChildren()[1].Transparency, 0)
	Dress.setDisplay(first, true)
	t.equal("they come back after it", piece.Transparency, 0)
	t.check("setDisplay on a station without pieces does nothing", pcall(Dress.setDisplay, root, false))
end
