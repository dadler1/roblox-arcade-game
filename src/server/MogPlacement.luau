--!nonstrict
-- The decisions behind moving players for a casual mog (docs/mog-cutscene.md
-- sections 1 and 3), kept pure so Lune can test them: which layout a mog gets,
-- where a contestant is placed, and what happens to their old spot when they
-- leave. MogService does the actual moving with these answers.
--
--  * room: both players go to a private aura ring (src/server/AuraRooms), if one is free and both are in
--    shape to be moved (alive, with a body). The arena and its pad are never used for a casual mog
--    (docs/cards/aura-private-arena.md): only a tournament plays on the stage.
--  * full: rings are on but all are busy; the mog is not started and nobody is moved.
--  * inPlace: nobody is moved; the shots frame each avatar where it stands (rings switched off, or a body
--    that cannot be moved).
--  * A placement is a standing spot with the velocity cleared, never a push, so a real avatar is never
--    flung or ragdolled.
--  * Whatever way a contestant leaves, they go back to where they accepted. If their avatar is dead or being
--    replaced, the spot waits for the next spawn. A player who walked to a cabinet themselves is left sitting
--    there (never in a ring: nothing there to sit at, so a ring always sends them home).

local MogPlacement = {}

-- facts = { warp = bool (warping is allowed at all), rooms = bool (private rings are on), roomFree = bool (a ring
-- is free), ready = { bool, bool } (each contestant can be moved) }. Returns "room", "full" or "inPlace".
function MogPlacement.layout(facts: any): string
	if not facts.warp or not facts.rooms then
		return "inPlace"
	end
	if not (facts.ready[1] and facts.ready[2]) then
		return "inPlace"
	end
	return if facts.roomFree then "room" else "full"
end

-- Where a contestant is placed: `behind` studs behind their mark on the line from the other
-- mark through theirs, `lift` studs above the mark (a standing avatar's root), and facing the
-- other mark level with themselves. Returns the position and the point to face.
function MogPlacement.standAt(mark: Vector3, other: Vector3, lift: number, behind: number): (Vector3, Vector3)
	local away = Vector3.new(mark.X - other.X, 0, mark.Z - other.Z)
	away = if away.Magnitude > 0.01 then away.Unit else Vector3.new(0, 0, 1)
	local at = Vector3.new(mark.X, mark.Y + lift, mark.Z) + away * behind
	return at, Vector3.new(other.X, at.Y, other.Z)
end

-- The spot an opponent with no body (the practice bot) gets: `distance` studs ahead of the
-- player along the way they face, level with their feet.
function MogPlacement.spotAhead(from: Vector3, facing: Vector3, distance: number): Vector3
	local flat = Vector3.new(facing.X, 0, facing.Z)
	return from + (if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)) * distance
end

-- Two avatars standing on the same spot have no axis to face along: pull one aside.
function MogPlacement.separate(a: Vector3, b: Vector3, minimum: number): Vector3
	if (a - b).Magnitude < minimum then
		return a + Vector3.new(4, 0, 0)
	end
	return b
end

-- What to do about a contestant's old spot when they leave the mog.
--   layout   "room" | "inPlace" | "stage" ("pad" is the old challenge-pad layout, kept for old saves of a scenario)
--   reason   "left" | "end" | "report" | "error" | "timeout" | "died" | "removing" | "ingame"
--   hasSpot  a spot was noted when they were moved
--   bodyOk   their avatar is here and alive now
-- Returns "back" (move them now), "onSpawn" (put them there when their next avatar
-- spawns) or "stay" (nothing to do, or they sat down at a cabinet on their own).
function MogPlacement.returnPlan(layout: string, reason: string, hasSpot: boolean, bodyOk: boolean): string
	if (layout ~= "room" and layout ~= "pad") or not hasSpot then
		return "stay"
	end
	if reason == "ingame" and layout ~= "room" then
		return "stay"
	end
	if reason == "died" or reason == "removing" or not bodyOk then
		return "onSpawn"
	end
	return "back"
end

return MogPlacement
