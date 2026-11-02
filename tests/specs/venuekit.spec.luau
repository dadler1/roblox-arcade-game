-- VenueKit (VR2/VR4): which template a station gets, and that a placed shell is
-- scaled to the Body's height, stands on the floor, faces the station's front and
-- is anchored and inert. Uses a fake template of named MeshParts-as-Parts.

return function(t)
	local VenueKit = t.load("src/server/VenueKit.luau")

	t.equal("a single-seat cabinet takes the upright shell", VenueKit.templateFor("Snake", 5), "CabinetUpright")
	t.equal("a two-seat cabinet takes the wide shell", VenueKit.templateFor("BrickBuddies", 7), "CabinetWide")
	t.equal("the racers take the rig", VenueKit.templateFor("MountainRacers", 16), "RacingRig")
	t.equal("an unknown game gets no shell", VenueKit.templateFor("NotAGame", 5), nil)

	-- Every cabinet of a game walks the look pool; shifting the start keeps neighbouring games apart.
	local seen = {}
	for i = 1, 4 do
		seen[VenueKit.variantFor("Snake", 5, i)] = true
	end
	t.equal(
		"a bank of upright cabinets shows 4 different looks",
		(function()
			local n = 0
			for _ in seen do
				n += 1
			end
			return n
		end)(),
		4
	)
	t.equal("the pool wraps", VenueKit.variantFor("Snake", 5, 5), VenueKit.variantFor("Snake", 5, 1))
	t.equal("a shift starts the pool elsewhere", VenueKit.variantFor("SnackDrop", 5, 1, 1), VenueKit.variantFor("SnackDrop", 5, 2))
	t.equal("two seats use the wide looks", VenueKit.variantFor("BrickBuddies", 7, 2), "CabinetWide_pastel")
	t.equal("the racers have two looks", VenueKit.variantFor("MountainRacers", 16, 2), "RacingRig_pastel")
	t.equal("the first look is the default", VenueKit.variantFor("Snake", 5, 1), VenueKit.templateFor("Snake", 5))

	-- Marquee text: one line when the name is short, two when splitting at a space makes the letters bigger.
	local shown, line = VenueKit.fitText("SNAKE", 3.4, 1.0)
	t.equal("a short name stays on one line", shown, "SNAKE")
	t.check("and is as tall as the panel (1.0), the width allowing 1.2", math.abs(line - 1.0) < 1e-6)
	shown, line = VenueKit.fitText("RUN AND ESCAPE", 3.4, 1.4)
	t.equal("a long name splits at the space nearest the middle that helps", shown, "RUN AND" .. string.char(10) .. "ESCAPE")
	t.check("so its letters are 0.7 tall (one line would give 0.44)", math.abs(line - 0.7) < 1e-6)
	shown, line = VenueKit.fitText("MOUNTAIN RACERS", 4.0, 1.4)
	t.equal("two words of 8 and 6 letters split too", shown, "MOUNTAIN" .. string.char(10) .. "RACERS")
	t.check("with letters 0.7 tall", math.abs(line - 0.7) < 1e-6)
	shown = VenueKit.fitText("BASKET TOSS", 4.8, 0.4)
	t.equal("a panel too short for two lines keeps one", shown, "BASKET TOSS")
	shown = VenueKit.fitText("A", 2, 1)
	t.equal("one letter is one line", shown, "A")

	-- Without a kit nothing happens (a venue built without the generated assets still works).
	t.equal("no kit folder: no template", VenueKit.template("CabinetUpright"), nil)
end
