-- Mog placement (MC2): which layout a mog gets, where a contestant is placed on
-- a private ring, and what happens to their old spot on every way out.

local roblox = require("@lune/roblox")

local Vector3 = roblox.Vector3

return function(t)
	local MogPlacement = t.load("src/server/MogPlacement.luau")

	local ready = { true, true }

	-- Layout ---------------------------------------------------------------------------------
	local function layout(changes)
		local facts = { warp = true, rooms = true, roomFree = true, ready = ready }
		for k, v in changes or {} do
			facts[k] = v
		end
		return MogPlacement.layout(facts)
	end
	t.equal("a free ring and two bodies: the ring", layout(), "room")
	t.equal("every ring busy: the mog is not started", layout({ roomFree = false }), "full")
	t.equal("rings switched off: in place", layout({ rooms = false }), "inPlace")
	t.equal("warping switched off: in place", layout({ warp = false }), "inPlace")
	t.equal("one dead or missing avatar: in place", layout({ ready = { true, false } }), "inPlace")
	t.equal("the other one too", layout({ ready = { false, true } }), "inPlace")

	-- Standing spot ------------------------------------------------------------------------------
	local mark1, mark2 = Vector3.new(137.4, 0.7, -20), Vector3.new(142.6, 0.7, -20)
	local at1, face1 = MogPlacement.standAt(mark1, mark2, 3, 3)
	t.check("seat 1 stands 3 studs behind its mark, away from the other", math.abs(at1.X - 134.4) < 1e-3 and math.abs(at1.Z - -20) < 1e-3)
	t.check("...at standing height above the mark", math.abs(at1.Y - 3.7) < 1e-3)
	t.check("...facing the other mark, level", math.abs(face1.X - 142.6) < 1e-3 and math.abs(face1.Y - at1.Y) < 1e-3)
	local at2, face2 = MogPlacement.standAt(mark2, mark1, 3, 3)
	t.check("seat 2 stands behind its own mark on the other side", math.abs(at2.X - 145.6) < 1e-3)
	t.check("...facing seat 1", math.abs(face2.X - 137.4) < 1e-3)
	local flat, _ = MogPlacement.standAt(Vector3.new(0, 1, 0), Vector3.new(0, 1, 0), 3, 3)
	t.check("two marks on the same spot still give a finite placement", flat.Magnitude == flat.Magnitude and flat.Z == 3)
	local diagonal, _ = MogPlacement.standAt(Vector3.new(0, 0, 0), Vector3.new(3, 5, 4), 0, 5)
	t.check("the offset ignores height: it stays level", math.abs(diagonal.Y) < 1e-6)
	t.check("...and is the asked distance", math.abs(Vector3.new(diagonal.X, 0, diagonal.Z).Magnitude - 5) < 1e-6)

	-- Rig-less opponent and overlap ------------------------------------------------------------------
	local ahead = MogPlacement.spotAhead(Vector3.new(10, 0, 10), Vector3.new(0, 0.3, -1), 6)
	t.check("the practice bot's spot is ahead of the player, level", math.abs(ahead.X - 10) < 1e-6 and math.abs(ahead.Z - 4) < 1e-6 and ahead.Y == 0)
	t.check("a player facing straight up still gets a spot", MogPlacement.spotAhead(Vector3.zero, Vector3.new(0, 1, 0), 6).Magnitude == 6)
	local apart = MogPlacement.separate(Vector3.new(0, 0, 0), Vector3.new(0.2, 0, 0), 1)
	t.check("two avatars on one spot are pulled apart", (apart - Vector3.zero).Magnitude >= 1)
	local far = Vector3.new(9, 0, 0)
	t.check("two avatars already apart stay where they are", MogPlacement.separate(Vector3.zero, far, 1) == far)

	-- The way back ----------------------------------------------------------------------------------------
	local function plan(layoutName, reason, hasSpot, bodyOk)
		return MogPlacement.returnPlan(layoutName, reason, hasSpot, bodyOk)
	end
	for _, reason in { "left", "end", "report", "error", "timeout" } do
		t.equal("a normal exit (" .. reason .. ") goes straight back", plan("room", reason, true, true), "back")
	end
	t.equal("death waits for the next spawn", plan("room", "died", true, false), "onSpawn")
	t.equal("a reset waits for the next spawn", plan("room", "removing", true, true), "onSpawn")
	t.equal("a disconnect while the avatar is gone waits too", plan("room", "left", true, false), "onSpawn")
	t.equal("nothing sits at a cabinet in a ring: a ring always sends them home", plan("room", "ingame", true, true), "back")
	t.equal("the old pad layout still leaves a player who sat at a cabinet alone", plan("pad", "ingame", true, true), "stay")
	t.equal("nothing to go back to", plan("room", "end", false, true), "stay")
	t.equal("a dead avatar never gets a ring position as its spot", plan("room", "timeout", true, false), "onSpawn")
	t.equal("in place nobody was moved, so nobody goes back", plan("inPlace", "end", true, true), "stay")
	t.equal("the stage is the tournament's own", plan("stage", "end", true, true), "stay")
	-- VR3's marks stand 3 times as far apart (stage 42, pad 18): placement only depends on the line through them.
	for _, pair in { { 79, 121 }, { 91, 109 } } do
		local m1, m2 = Vector3.new(pair[1], 2, -77), Vector3.new(pair[2], 2, -77)
		local wideAt1, wideFace1 = MogPlacement.standAt(m1, m2, 3, 3)
		local wideAt2, wideFace2 = MogPlacement.standAt(m2, m1, 3, 3)
		t.equal(("marks %d apart: contestant 1 is placed 3 behind the first mark"):format(pair[2] - pair[1]), wideAt1.X, pair[1] - 3)
		t.equal("...and contestant 2 behind the second", wideAt2.X, pair[2] + 3)
		t.check("...each faces the other mark level with themselves", wideFace1.X == pair[2] and wideFace2.X == pair[1] and wideFace1.Y == wideAt1.Y)
		t.check("...and both stay on the line through the marks", wideAt1.Z == -77 and wideAt2.Z == -77)
	end

	-- Every way out has an answer.
	for _, layoutName in { "room", "pad", "inPlace", "stage" } do
		for _, reason in { "left", "end", "report", "error", "timeout", "died", "removing", "ingame" } do
			for _, hasSpot in { true, false } do
				for _, bodyOk in { true, false } do
					local answer = plan(layoutName, reason, hasSpot, bodyOk)
					t.check(("%s/%s answers"):format(layoutName, reason), answer == "back" or answer == "onSpawn" or answer == "stay")
				end
			end
		end
	end
end
