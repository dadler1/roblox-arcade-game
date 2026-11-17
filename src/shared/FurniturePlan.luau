--!nonstrict
-- Where the generated furniture goes (docs/mesh-replacement-plan.md, batch 1, F1 to F7): plain data and pure functions, so Lune can
-- test them; src/server/FurnitureDress turns them into skins and stamps (the VenueKit.skin pattern: a station's seat or table keeps its
-- name, tags, attributes, size and prompt, and the mesh is an anchored, non-colliding visual standing on it).
--
-- Stage 2 (this file so far): the 76 cabinet stools (`ArcadeStool` in three looks), the six SnackStool seats (`DinerStool`) and the
-- lobby's eight benches (`BenchB`, in the mall palette; the Arcade, photo corner and Prize Hall keep their neon `Bench`).
-- Later stages add the diner counter, the diner tables and the board tables and chairs.
--
-- Everything is measured from the seat the skin goes on: a seat descriptor is { name, x, z, floorY, topY, yaw }, the seat's own
-- position, the floor under it and the top of its cushion; the skin is scaled to stand exactly from the floor to that top, so a
-- player who sits on the (invisible) Seat sits on the (visible) cushion.

local LobbyPlan = require(script.Parent:FindFirstChild("LobbyPlan") or game.ReplicatedStorage.Shared.LobbyPlan)

local FurniturePlan = {}

-- The games whose stations have a plain stool seat (Venue.cabinet, racingRig, airHockeyTable, hoopGame): 76 seats in all (R-0026: the west annex adds 3 Basket Toss and 2 Bagel Tennis stations).
FurniturePlan.CabinetGames = { "Snake", "SnackDrop", "RunEscape", "BrickBuddies", "MountainRacers", "SpellVolley", "BasketToss" }
FurniturePlan.SeatsPerGame = { Snake = 10, SnackDrop = 9, RunEscape = 13, BrickBuddies = 20, MountainRacers = 8, SpellVolley = 10, BasketToss = 6 }
FurniturePlan.CabinetSeatCount = 76

-- Three looks, so a bank of stools is not a row of clones (quality lesson 12): the template names in ServerStorage.ArcadeKit.
FurniturePlan.StoolLooks = { "ArcadeStool", "ArcadeStoolB", "ArcadeStoolC" }
FurniturePlan.LookShift = { Snake = 0, SnackDrop = 1, RunEscape = 2, BrickBuddies = 0, MountainRacers = 1, SpellVolley = 2, BasketToss = 0 }
FurniturePlan.DinerStool = "DinerStool"
FurniturePlan.BenchTemplate = "BenchB"

-- Which look the `seatNo`th seat of the `index`th station of a game wears: neighbours differ, the games start at different looks.
function FurniturePlan.stoolLook(gameType: string, index: number, seatNo: number?): string
	local looks = FurniturePlan.StoolLooks
	return looks[((index or 1) + (seatNo or 1) - 2 + (FurniturePlan.LookShift[gameType] or 0)) % #looks + 1]
end

-- One skin on a seat: { template, x, y (the floor), z, yaw (degrees), height (floor to cushion top) }.
function FurniturePlan.skinFor(template: string, seat: any): any
	return { template = template, name = seat.name, x = seat.x, y = seat.floorY, z = seat.z, yaw = seat.yaw or 0, height = seat.topY - seat.floorY }
end

-- The skins of every cabinet stool: `seats` = { { name, game, index (the station's number), seatNo, x, z, floorY, topY, yaw } }.
function FurniturePlan.arcadeStools(seats: { any }): { any }
	local out = {}
	for _, s in seats do
		local skin = FurniturePlan.skinFor(FurniturePlan.stoolLook(s.game, s.index, s.seatNo), s)
		skin.station = s.station
		table.insert(out, skin)
	end
	return out
end

-- The skins of the six snack-bar stools: `seats` = { { name, x, z, floorY, topY, yaw } }.
function FurniturePlan.snackStools(seats: { any }): { any }
	local out = {}
	for _, s in seats do
		table.insert(out, FurniturePlan.skinFor(FurniturePlan.DinerStool, s))
	end
	return out
end

-- The lobby's benches that wear the mall-palette `BenchB`: the lobby plan's `Bench` stamps, same place, yaw and size.
-- Returns { { id (the plan's name, "Bench1"), template, x, z (layout coordinates), yaw, height, maxWidth } }.
function FurniturePlan.lobbyBenches(layout: any): { any }
	local plan = LobbyPlan.build(layout)
	local cfg = LobbyPlan.Bench
	local out = {}
	for _, m in plan.meshes do
		if m.template == cfg.template and m.zone == "Lobby" then
			table.insert(
				out,
				{ id = m.id, template = FurniturePlan.BenchTemplate, x = m.x, z = m.z, y = m.y, yaw = m.yaw, height = m.height, maxWidth = cfg.width }
			)
		end
	end
	return out
end

-- The pieces the part-built snack stools had, dropped once their skins stand: "Stool<n>_Base", "_Pole", "_Cushion" and "_Rim" in the
-- lobby dressing (24 parts), never the hidden SnackStool seats and their poles.
function FurniturePlan.replacedStoolPart(name: string): boolean
	return string.match(name, "^Stool%d+_Base$") ~= nil
		or string.match(name, "^Stool%d+_Pole$") ~= nil
		or string.match(name, "^Stool%d+_Cushion$") ~= nil
		or string.match(name, "^Stool%d+_Rim$") ~= nil
end

-- Stage 3: the diner ------------------------------------------------------------------------------------------------------------
-- The snack counter is five generated modules end to end (the generator makes one short cabinet well and a whole counter badly:
-- it came out as a booth twice), the soft-serve machine on top at the north end, four table sets and two booth tables. The kept parts
-- (the SnackCounter collider, the end caps, the napkins and sauce bottles) stay; the part-built body, stripe, seams, edge, top, footrail,
-- machine and table pieces are dropped once their meshes stand.
FurniturePlan.CounterModule = "CounterModule"
FurniturePlan.SoftServe = "SoftServeMachine"
FurniturePlan.DinerTableSet = "DinerTableSet"
FurniturePlan.DinerBoothTable = "DinerBoothTable"
FurniturePlan.ModuleLength = 6 -- studs of counter per module (five make the 30-long counter)

-- The counter's modules and machine, in layout coordinates: modules = { { id, template, x, z, yaw, fit = { length, height, depth } } },
-- machine = { template, x, y (the counter top), z, yaw, fit = { w, h, d } }. A module's long axis is its X, its front -Z; a yaw of -90 turns the
-- front to the stools (-X) and the length along z.
function FurniturePlan.counter(): any
	local C = LobbyPlan.Counter
	local len = C.z1 - C.z0
	local count = math.floor(len / FurniturePlan.ModuleLength + 0.5)
	local modules = {}
	for k = 1, count do
		table.insert(modules, {
			id = "CounterModule" .. k,
			template = FurniturePlan.CounterModule,
			x = (C.x0 + C.x1) / 2,
			z = C.z0 + (k - 0.5) * len / count,
			yaw = -90,
			fit = { length = len / count, height = C.top, depth = C.x1 - C.x0 },
		})
	end
	local machine = { template = FurniturePlan.SoftServe, x = -47.4, y = C.top, z = C.z0 + 1.6, yaw = -90, fit = { w = 2.4, h = 3.6, d = 2.8 } }
	return { modules = modules, machine = machine, count = count }
end

-- The part-built pieces of the counter the modules and the machine replace.
function FurniturePlan.replacedCounterPart(name: string): boolean
	return name == "Counter_Body"
		or name == "Counter_Stripe"
		or name == "Counter_Edge"
		or name == "Counter_Top"
		or name == "Counter_Footrail"
		or string.match(name, "^Counter_Seam%d+$") ~= nil
		or name == "Machine_Body"
		or name == "Machine_Top"
		or name == "Machine_Spout"
end

-- The four round diner table sets and the two booth tables: { id, template, x, z, yaw, height, maxWidth }.
function FurniturePlan.dinerTables(): { any }
	local out = {}
	for n, t in LobbyPlan.DinerTables do
		table.insert(out, {
			id = "DinerTableSet" .. n,
			n = n,
			template = FurniturePlan.DinerTableSet,
			x = t[1],
			z = t[2],
			yaw = n * 25,
			height = 3.4,
			maxWidth = 9.2,
		})
	end
	return out
end

-- A booth table is fitted to the part-built table's footprint (5.2 across x 4.6 deep, top 3.05 high).
FurniturePlan.BoothTableFit = { w = 5.2, h = 3.05, d = 4.6 }
function FurniturePlan.boothTables(): { any }
	local out = {}
	for n, b in LobbyPlan.Booths do
		table.insert(
			out,
			{ id = "DinerBoothTable" .. n, n = n, template = FurniturePlan.DinerBoothTable, x = b.x, z = b.z, yaw = 0, fit = FurniturePlan.BoothTableFit }
		)
	end
	return out
end

-- Which part-built pieces a diner table set or booth table replaces (by the plan's names; the sauce bottles and napkins stay).
function FurniturePlan.replacedTablePart(name: string): boolean
	return string.match(name, "^DTable%d+_Top$") ~= nil
		or string.match(name, "^DTable%d+_Edge$") ~= nil
		or string.match(name, "^DTable%d+_Post$") ~= nil
		or string.match(name, "^DTable%d+_Base$") ~= nil
		or string.match(name, "^DTable%d+_Stool%d$") ~= nil
		or string.match(name, "^DTable%d+_StoolPole%d$") ~= nil
		or string.match(name, "^BoothTable%d+$") ~= nil
		or string.match(name, "^BoothTableEdge%d+$") ~= nil
		or string.match(name, "^BoothTablePost%d+$") ~= nil
end

-- The cafe's palette fix (batch 1, F6b): the generated party booths and cafe table sets of VR6 were checked against the unified palette and
-- the ones that fail are re-rolled as single-part meshes in it (`PartyBoothB`, `CafeTableSetB`). The swap keeps the lobby plan's place, yaw and
-- size; a booth is fitted to its footprint (the generator ignores proportions), a table set is scaled uniformly.
FurniturePlan.PartyBoothHeight = 4.6 -- the generated booth is 4 tall by 5.4 deep; the old stamp was 6 tall
FurniturePlan.CafeSwaps = { PartyBooth = "PartyBoothB", CafeTableSet = "CafeTableSetB" }
function FurniturePlan.cafeSwaps(layout: any): { any }
	local plan = LobbyPlan.build(layout)
	local out = {}
	for _, m in plan.meshes do
		local template = FurniturePlan.CafeSwaps[m.template]
		if template and m.zone == "BoardCafe" then
			local k = LobbyPlan.Kit[m.template]
			local entry = { id = m.id, from = m.template, template = template, x = m.x, z = m.z, y = m.y, yaw = m.yaw, height = m.height, maxWidth = k.w }
			if m.template == "PartyBooth" then
				entry.fit = { w = k.w, h = FurniturePlan.PartyBoothHeight, d = k.d }
			end
			table.insert(out, entry)
		end
	end
	return out
end

-- Stage 4: the board cafe ---------------------------------------------------------------------------------------------------------
-- The nine board tables and their 18 chairs are stations: the table's TableTop and the seats keep their names, sizes, places, tags and
-- prompts (the game's boards and pieces sit on TableTop), and a generated table and chair stand on them as skins. The table skin is fitted
-- to the TableTop's footprint and height (its top is flat, so the boards sit on it), the chair skin to the seat's top and turned to face the
-- table.
FurniturePlan.BoardGames = { "Checkers", "Mancala", "FourInRow" }
FurniturePlan.BoardTable = "BoardTable"
FurniturePlan.BoardTableTint = "Rosewood" -- the generated base came out orchid pink in all three rolls: its texture is dropped and the mesh is painted in this palette token instead of a fourth roll
FurniturePlan.BoardChairs = { "BoardChair", "BoardChairB" } -- one per side: Seat1 Sun, Seat2 Coral
FurniturePlan.BoardTableCount = 9
FurniturePlan.BoardChairCount = 18

-- One board table: `t` = { x, z, floorY, topY, thick, sx, sz, yaw } (the TableTop's centre, the floor under it, its top, thickness and size).
-- The generator makes a wide table badly (it comes out nearly square and the wrong colour), so the generated piece is the table's BASE, a
-- turned pedestal with a foot and a mounting plate, standing from the floor to the underside of the kept TableTop; the TableTop stays the
-- visible rosewood slab (the boards and pieces sit on it) and the old leg goes invisible. Returns the skin.
function FurniturePlan.boardTable(t: any): any
	local maxWidth = math.min(t.sx, t.sz) * 0.7
	return {
		template = FurniturePlan.BoardTable,
		tint = FurniturePlan.BoardTableTint,
		x = t.x,
		y = t.floorY,
		z = t.z,
		yaw = t.yaw or 0,
		height = t.topY - (t.thick or 0.4) - t.floorY,
		maxWidth = maxWidth,
	}
end

-- One chair for `seat` = { name, seatNo, x, z, floorY, topY } at a table whose centre is (tx, tz): the template of its side, turned to face the table.
function FurniturePlan.boardChair(seat: any, tx: number, tz: number): any
	local template = FurniturePlan.BoardChairs[((seat.seatNo or 1) - 1) % #FurniturePlan.BoardChairs + 1]
	local yaw = math.deg(math.atan2(tx - seat.x, tz - seat.z)) -- +Z of the skin's frame toward the table
	return { template = template, name = seat.name, x = seat.x, y = seat.floorY, z = seat.z, yaw = yaw, height = seat.topY - seat.floorY }
end

return FurniturePlan
