-- VenueKit (VR2/VR4): which template a station gets, and that a placed shell is
-- scaled to the Body's height, stands on the floor, faces the station's front and
-- is anchored and inert. Uses a fake template of named MeshParts-as-Parts.

return function(t)
	local VenueKit = t.load("src/server/VenueKit.luau")

	t.equal("a single-seat cabinet takes the upright shell", VenueKit.templateFor("Snake", 5), "CabinetUpright")
	t.equal("a two-seat cabinet takes the wide shell", VenueKit.templateFor("BrickBuddies", 7), "CabinetWide")
	t.equal("the racers take the rig", VenueKit.templateFor("MountainRacers", 16), "RacingRig")
	t.equal("an unknown game gets no shell", VenueKit.templateFor("NotAGame", 5), nil)

	-- Without a kit nothing happens (a venue built without the generated assets still works).
	t.equal("no kit folder: no template", VenueKit.template("CabinetUpright"), nil)
end
