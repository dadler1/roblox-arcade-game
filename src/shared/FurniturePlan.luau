--!nonstrict
-- Where the generated furniture goes (docs/mesh-replacement-plan.md, batch 1, F1 to F7): plain data and pure functions, so Lune can
-- test them; src/server/FurnitureDress turns them into skins and stamps (the VenueKit.skin pattern: a station's seat or table keeps its
-- name, tags, attributes, size and prompt, and the mesh is an anchored, non-colliding visual standing on it).
--
-- Stage 2 (this file so far): the 69 cabinet stools (`ArcadeStool` in three looks), the six SnackStool seats (`DinerStool`) and the
-- lobby's eight benches (`BenchB`, in the mall palette; the Arcade, photo corner and Prize Hall keep their neon `Bench`).
-- Later stages add the diner counter, the diner tables and the board tables and chairs.
--
-- Everything is measured from the seat the skin goes on: a seat descriptor is { name, x, z, floorY, topY, yaw }, the seat's own
-- position, the floor under it and the top of its cushion; the skin is scaled to stand exactly from the floor to that top, so a
-- player who sits on the (invisible) Seat sits on the (visible) cushion.

local LobbyPlan = require(script.Parent:FindFirstChild("LobbyPlan") or game.ReplicatedStorage.Shared.LobbyPlan)

local FurniturePlan = {}

-- The games whose stations have a plain stool seat (Venue.cabinet, racingRig, airHockeyTable, hoopGame): 69 seats in all.
FurniturePlan.CabinetGames = { "Snake", "SnackDrop", "RunEscape", "BrickBuddies", "MountainRacers", "SpellVolley", "BasketToss" }
FurniturePlan.SeatsPerGame = { Snake = 10, SnackDrop = 9, RunEscape = 13, BrickBuddies = 20, MountainRacers = 8, SpellVolley = 6, BasketToss = 3 }
FurniturePlan.CabinetSeatCount = 69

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

return FurniturePlan
