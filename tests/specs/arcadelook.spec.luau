-- Arcade look (AO1): which upgrade steps a saved Arcade still needs, the
-- palette, and the inside-the-Arcade rule behind the client-side darkness.

return function(t)
	local ArcadeUpgrade = t.load("src/server/ArcadeUpgrade.luau")
	local ArcadeLook = t.load("src/shared/ArcadeLook.luau")
	local VenueStyle = t.load("src/shared/VenueStyle.luau")
	local Config = t.load("src/shared/Config.luau")

	-- The step list.
	local latest = ArcadeUpgrade.LATEST
	local fresh = ArcadeUpgrade.stepsFrom(0)
	t.equal("a venue saved before the overhaul runs every step", #fresh, latest)
	for i, id in fresh do
		t.equal("steps run in order: " .. i, id, i)
	end
	t.equal("an up-to-date Arcade runs nothing", #ArcadeUpgrade.stepsFrom(latest), 0)
	t.equal("a newer build's version runs nothing", #ArcadeUpgrade.stepsFrom(latest + 5), 0)
	t.equal("a missing version counts as 0", #ArcadeUpgrade.stepsFrom(nil), latest)
	t.equal("a junk version counts as 0", #ArcadeUpgrade.stepsFrom("two"), latest)
	t.equal("a negative version counts as 0", #ArcadeUpgrade.stepsFrom(-3), latest)
	t.equal("NaN counts as 0", #ArcadeUpgrade.stepsFrom(0 / 0), latest)
	local second = ArcadeUpgrade.stepsFrom(0)
	t.equal("the same input gives the same list", table.concat(second, ","), table.concat(fresh, ","))

	-- The floor LEDs: even dashes round the loop, always on a leg, none past a corner.
	local loop = { { 72, 84 }, { 168, 84 }, { 168, -120 }, { 72, -120 } }
	local dashes = ArcadeUpgrade.ledDashes(loop, 25, 12)
	t.equal("24 floor LED dashes round the main loop", #dashes, 24)
	local onLeg = true
	for _, d in dashes do
		local onX = (d.z == 84 or d.z == -120) and d.x >= 72 and d.x <= 168
		local onZ = (d.x == 72 or d.x == 168) and d.z >= -120 and d.z <= 84
		if d.alongX then
			onLeg = onLeg and onX and d.x - 6 >= 72 - 1e-6 and d.x + 6 <= 168 + 1e-6
		else
			onLeg = onLeg and onZ and d.z - 6 >= -120 - 1e-6 and d.z + 6 <= 84 + 1e-6
		end
	end
	t.check("every dash sits on a leg and stays inside its corners", onLeg)
	t.equal("a loop of two far corners still works", #ArcadeUpgrade.ledDashes({ { 0, 0 }, { 100, 0 } }, 25, 12) > 0, true)
	t.equal("the same loop gives the same dashes", #ArcadeUpgrade.ledDashes(loop, 25, 12), #dashes)

	-- The palette: dark surfaces really are dark, neon really is bright, and the
	-- tokens the overhaul names all exist.
	local function luminance(c)
		return 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B
	end
	for _, name in { "Carpet", "Wall", "Body", "Trim" } do
		t.check(name .. " is a dark surface", VenueStyle[name] ~= nil and luminance(VenueStyle[name]) < 0.2)
	end
	for _, name in { "Magenta", "Cyan", "Purple", "Orange", "Lime", "Sun", "Gold" } do
		t.check(name .. " is a bright accent", VenueStyle[name] ~= nil and luminance(VenueStyle[name]) > 0.3)
	end
	t.check("the carpet is the darkest floor", luminance(VenueStyle.Carpet) <= luminance(VenueStyle.Wall))

	-- Inside the Arcade, with a margin so the edge never flickers.
	local b = Config.ArcadeLook.Bounds
	local m = Config.ArcadeLook.Margin
	local cx, cz = (b.x0 + b.x1) / 2, (b.z0 + b.z1) / 2
	t.check("the middle of the Arcade is inside", ArcadeLook.inside(false, cx, cz))
	t.check("the lobby is outside", not ArcadeLook.inside(false, 24, 132))
	t.check("the café is outside", not ArcadeLook.inside(false, -130, 40))
	t.check("walking in turns it on at the edge", ArcadeLook.inside(false, b.x0 + 0.5, cz))
	t.check("just outside the edge stays off", not ArcadeLook.inside(false, b.x0 - 0.5, cz))
	t.check("just outside the edge stays on once inside", ArcadeLook.inside(true, b.x0 - m + 0.5, cz))
	t.check("past the margin it turns off", not ArcadeLook.inside(true, b.x0 - m - 0.5, cz))
	t.check("the corner behaves the same", ArcadeLook.inside(true, b.x1 + m - 0.5, b.z1 + m - 0.5) and not ArcadeLook.inside(false, b.x1 + 0.5, b.z1 + 0.5))
	-- The venue's default ambient (130, 120, 130) has a luminance of about 0.5.
	t.check("the tint is darker than the venue's default ambient", luminance(Config.ArcadeLook.Ambient) < 0.45)
	t.check("the tint fades over a positive time", Config.ArcadeLook.FadeSeconds > 0 and Config.ArcadeLook.CheckSeconds > 0)

	-- The Prize Hall's room tint (Daniel, 2026-11-02): dark like the Arcade, a touch warmer.
	local hall = Config.ArcadeLook.RoomTints.PrizeHall
	t.check("the hall's tint is darker than the venue's default ambient too", luminance(hall.Ambient) < 0.45)
	t.check(
		"the hall's tint is warmer than the Arcade's (more red against blue)",
		hall.Ambient.R - hall.Ambient.B > Config.ArcadeLook.Ambient.R - Config.ArcadeLook.Ambient.B
	)
	t.check("the hall's brightness is close to the Arcade's", math.abs(hall.Brightness - Config.ArcadeLook.Brightness) <= 0.2)
	t.check("no room is bright: nothing is cut out of the look", #Config.ArcadeLook.Exclude == 0)

	-- Leaving a room (the live config has no Rooms, so a hall-shaped room is swapped in for these cases).
	local savedRooms = Config.ArcadeLook.Rooms
	local box = { x0 = 0, x1 = 40, z0 = 0, z1 = 40 }
	Config.ArcadeLook.Rooms = { PrizeHall = { Shape = box, Ambient = hall.Ambient, OutdoorAmbient = hall.OutdoorAmbient, Brightness = hall.Brightness } }
	t.equal("deep inside the room is the room", ArcadeLook.room(nil, 20, 20), "PrizeHall")
	t.equal("a player in the room stays in it up to its edge", ArcadeLook.room("PrizeHall", 39.5, 20), "PrizeHall")
	t.equal("just past the edge the room is left (nil: the plain arcade look)", ArcadeLook.room("PrizeHall", 40.5, 20), nil)
	t.equal("a player outside needs a clear step in before the room tint starts", ArcadeLook.room(nil, 39.5, 20), nil)
	-- Walking from the room straight out of the Arcade: `inside` goes false, so the client never asks for a room at all.
	local b = Config.ArcadeLook.Bounds
	t.check(
		"past the Arcade's edge plus its margin `inside` is false whatever room it was in",
		not ArcadeLook.inside(true, b.x0 - Config.ArcadeLook.Margin - 1, (b.z0 + b.z1) / 2)
	)
	Config.ArcadeLook.Rooms = savedRooms
end
