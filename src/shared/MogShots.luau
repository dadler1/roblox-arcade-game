--!nonstrict
-- The camera shots of the mog cutscene as data (docs/mog-cutscene.md section 3),
-- plus the pure maths that turns a shot into a camera pose. The client's
-- CameraDirector plays them; the Lune spec samples every shot for comfort
-- (turn rate, field of view, anchors, a Calm entry) without needing Studio.
--
-- Shots are written in the *pair frame*: a CFrame at the midpoint of the two
-- marks at chest height, +X from seat 1 to seat 2, +Y up and +Z toward the
-- audience. The pad, the stage and the in-place fallback all reuse the same
-- shots, so rebuilding the arena can't break them (only `spot:` anchors read
-- the arena's CameraSpot_* parts, and a missing spot falls back to a wide
-- pose in the pair frame).
--
-- Anchors a shot's `from`, `to` and `look` may use (with a stud offset):
--   pair                    the midpoint, in the pair frame
--   me, them                the local player / the opponent (their own frame)
--   seat1, seat2            the challenger / the one challenged (own frame)
--   winner, loser           by the read or match result (own frame)
--   double                  the stunt double (or a point above the pair)
--   spot:<CameraSpot name>  an arena camera spot, offset in the spot's frame
-- An *avatar* frame (me, them, seatN, winner, loser) has +X pointing toward the
-- avatar's opponent, so the same offsets work for both seats: for seat 2 the
-- offset's X is mirrored and the camera stays on the audience side.
--
-- Comfort, enforced by the spec and again at run time by the director:
-- no roll, turning at most Config.MogCutscene.MaxTurnDegPerSec, a field of view
-- change of at most MaxFovChangeDeg per shot, shake only in Full mode.

local Config = require(game.ReplicatedStorage.Shared.Config)

local MogShots = {}

-- The beat the Timing Clash sweep plays in (one slow drift; see the "sweep" shot).
MogShots.SweepBeat = "sweep"
local DRIFT = Config.AuraClash.Showcase.SweepDriftDistance

export type Ref = { anchor: string, offset: Vector3 }

export type Shot = {
	id: string,
	beat: string?, -- the beat this shot plays in; nil for a shot that only exists as a Calm replacement
	from: Ref,
	to: Ref?, -- nil: the shot does not move
	look: Ref,
	fov: { number }, -- { from, to }
	seconds: number,
	ease: { string }, -- { style, direction }
	shake: number?, -- 0 to Config.MogCutscene.MaxShake; Full mode only
	calm: string, -- id of a still shot to cut to in Calm mode, or "hold" (keep the previous framing)
	cut: boolean?, -- a hard cut; otherwise a short blend from the previous shot
	variant: string?, -- "portrait" | "singles"
	replaces: string?, -- a variant shot stands in for this id
	role: string?, -- "winner" | "other": only the winner's client (or everyone else's) plays it
	calmOnly: boolean?, -- generated: the still end pose a moving shot's Calm entry points at
}

MogShots.Anchors = { "pair", "me", "them", "seat1", "seat2", "winner", "loser", "double" }
MogShots.SpotNames = { "Wide", "StageFront", "PadSide", "Reverse" } -- the arena's CameraSpot_* parts
MogShots.EaseStyles = { "Linear", "Sine", "Quad", "Back" }
MogShots.EaseDirections = { "In", "Out", "InOut" }

-- The beats every set that plays a whole mog must cover.
MogShots.CasualBeats = {
	"warp",
	"establish",
	"introA",
	"introB",
	"pickSetup",
	"pick",
	"suspense",
	"reveal",
	"clash",
	"reaction",
	"reactionWash",
	"reset",
	"cannon",
	"winner",
	"end",
}

-- Easing ---------------------------------------------------------------------
-- The same curves as Roblox's TweenService styles, so the maths is pure and the
-- spec and the client agree to the digit.

local BACK = 1.70158

function MogShots.ease(style: string, direction: string, a: number): number
	a = math.clamp(a, 0, 1)
	local function curveIn(x: number): number
		if style == "Sine" then
			return 1 - math.cos(x * math.pi / 2)
		elseif style == "Quad" then
			return x * x
		elseif style == "Back" then
			return x * x * ((BACK + 1) * x - BACK)
		end
		return x
	end
	if direction == "In" then
		return curveIn(a)
	elseif direction == "Out" then
		return 1 - curveIn(1 - a)
	end
	-- InOut: the In curve for the first half, mirrored for the second.
	if a < 0.5 then
		return curveIn(a * 2) / 2
	end
	return 1 - curveIn((1 - a) * 2) / 2
end

-- Data helpers -----------------------------------------------------------------

local function P(anchor: string, x: number?, y: number?, z: number?): Ref
	return { anchor = anchor, offset = Vector3.new(x or 0, y or 0, z or 0) }
end

local function same(a: Ref?, b: Ref?): boolean
	return a == nil or b == nil or (a.anchor == b.anchor and a.offset == b.offset)
end

-- A shot that does not move, turn its field of view or shake.
function MogShots.isStill(shot: Shot): boolean
	return same(shot.from, shot.to) and shot.fov[1] == shot.fov[2] and (shot.shake or 0) == 0
end

-- The shot sets ---------------------------------------------------------------------

local FACE = 0.9 -- the face is this far above the chest-height anchor

-- A close-up on one avatar, 30 degrees off the face axis toward the audience.
local function closeFrom(distance: number): Ref
	local a = math.rad(30)
	return P("", distance * math.cos(a), FACE, distance * math.sin(a))
end

local function onSeat(seat: string, ref: Ref): Ref
	return { anchor = seat, offset = ref.offset }
end

-- The two-shots from suspense to the clash look a little above the chest so the heads sit low enough on
-- the screen for the signs that hang over them (a lantern, pips and two callouts, about 140 px) to fit
-- under the top bar on a phone held sideways (UI review of MC3/MC4).
local REVEAL_LOOK = P("pair", 0, 1.8, 0)
-- The sweep looks a little lower than the reveal: the meter block takes the bottom of a short landscape phone, so the avatars ride higher
-- (feet above the block, heads still clear of Leave and Report) and the pet's reach no longer costs them the lane beside the block.
local SWEEP_LOOK = P("pair", 0, Config.AuraClash.UI.SweepLookY, 0)

-- Over-the-shoulder: 5 behind me, 2.5 to my right (the audience side), 3 up.
local PICK_FROM = P("me", -5, 3, 2.5)
local PICK_TO = P("me", -5.5, 3, 2.5)
local PICK_LOOK = P("them", 0, 0, 0)

local casual: { Shot } = {
	-- 1. Warp: a hold at the start of the establishing shot while the screen fades.
	{
		id = "warp",
		beat = "warp",
		from = P("pair", 0, 8, 24),
		look = P("pair", 0, 1, 0),
		fov = { 60, 60 },
		seconds = 1.2,
		ease = { "Linear", "In" },
		calm = "warp",
		cut = true,
	},
	-- 2. Establishing: a dolly in from high and wide.
	{
		id = "establish",
		beat = "establish",
		from = P("pair", 0, 8, 24),
		to = P("pair", 0, 5, 16),
		look = P("pair", 0, 1, 0),
		fov = { 60, 55 },
		seconds = 1.2,
		ease = { "Sine", "InOut" },
		calm = "end",
	},
	-- 3 and 4. Close-ups on the challenger, then the one challenged: a push-in.
	{
		id = "introSeat1",
		beat = "introA",
		from = onSeat("seat1", closeFrom(6)),
		to = onSeat("seat1", closeFrom(4.5)),
		look = P("seat1", 0, FACE, 0),
		fov = { 50, 45 },
		seconds = 1.4,
		ease = { "Quad", "Out" },
		calm = "auto",
		cut = true,
	},
	{
		id = "introSeat2",
		beat = "introB",
		from = onSeat("seat2", closeFrom(6)),
		to = onSeat("seat2", closeFrom(4.5)),
		look = P("seat2", 0, FACE, 0),
		fov = { 50, 45 },
		seconds = 1.4,
		ease = { "Quad", "Out" },
		calm = "auto",
		cut = true,
	},
	-- 5 and 6. Pick: over the shoulder, then a slow push while the ring runs down.
	{
		id = "pickSetup",
		beat = "pickSetup",
		from = PICK_FROM,
		look = PICK_LOOK,
		fov = { 62, 62 },
		seconds = 0.4,
		ease = { "Quad", "Out" },
		calm = "pickSetup",
	},
	{
		id = "pick",
		beat = "pick",
		from = PICK_FROM,
		to = PICK_TO,
		look = PICK_LOOK,
		fov = { 62, 62 },
		seconds = 4,
		ease = { "Linear", "In" },
		calm = "pickSetup",
	},
	-- The pick shot for a phone held upright: higher and closer so three pedestals fit across the width.
	{
		id = "pickPortrait",
		beat = "pick",
		from = P("me", -4, 5.5, 1.2),
		to = P("me", -4.4, 5.5, 1.2),
		look = P("them", 0, -1.5, 0),
		fov = { 70, 70 },
		seconds = 4,
		ease = { "Linear", "In" },
		calm = "auto", -- Calm keeps the upright framing too, so the three pedestals still fit across the width
		variant = "portrait",
		replaces = "pick",
	},
	-- 7. Suspense: a hard cut to a profile two-shot, pushing in.
	{
		id = "suspense",
		beat = "suspense",
		from = P("pair", 0, 3.5, 11),
		to = P("pair", 0, 3.5, 9.5),
		look = REVEAL_LOOK,
		fov = { 50, 50 },
		seconds = 0.6,
		ease = { "Quad", "In" },
		calm = "reveal",
		cut = true,
	},
	-- 8. Reveal: the key pose lands at 0.45 s, then a punch-in over 0.15 s and a hold.
	{
		id = "reveal",
		beat = "reveal",
		from = P("pair", 0, 3.5, 9.5),
		look = REVEAL_LOOK,
		fov = { 50, 50 },
		seconds = 0.45,
		ease = { "Linear", "In" },
		calm = "reveal",
	},
	{
		id = "revealPunch",
		beat = "reveal",
		from = P("pair", 0, 3.5, 9.5),
		look = REVEAL_LOOK,
		fov = { 50, 42 },
		seconds = 0.15,
		ease = { "Back", "Out" },
		calm = "reveal",
	},
	{
		id = "revealHold",
		beat = "reveal",
		from = P("pair", 0, 3.5, 9.5),
		look = REVEAL_LOOK,
		fov = { 42, 42 },
		seconds = 0.9,
		ease = { "Linear", "In" },
		calm = "reveal",
	},
	-- 8b. Clash: the same framing with a small shake (Full mode only).
	{
		id = "clash",
		beat = "clash",
		from = P("pair", 0, 3.5, 9.5),
		look = REVEAL_LOOK,
		fov = { 42, 42 },
		seconds = 1.2,
		ease = { "Linear", "In" },
		shake = 0.2,
		calm = "reveal",
	},
	-- 9. Reaction: a medium shot of the read winner with a slow orbit. The loser is never in close-up.
	{
		id = "reaction",
		beat = "reaction",
		from = P("winner", 5 * math.cos(math.rad(40)), FACE, 5 * math.sin(math.rad(40))),
		to = P("winner", 5 * math.cos(math.rad(50)), FACE, 5 * math.sin(math.rad(50))),
		look = P("winner", 0, FACE, 0),
		fov = { 50, 50 },
		seconds = 1,
		ease = { "Sine", "InOut" },
		calm = "auto",
		cut = true,
	},
	-- A wash: both shrug, so a two-shot.
	{
		id = "reactionWash",
		beat = "reactionWash",
		from = P("pair", 0, 2, 9),
		look = P("pair", 0, 0, 0),
		fov = { 52, 52 },
		seconds = 1,
		ease = { "Linear", "In" },
		calm = "reactionWash",
		cut = true,
	},
	-- 10. Back to pick.
	{
		id = "reset",
		beat = "reset",
		from = PICK_FROM,
		look = PICK_LOOK,
		fov = { 62, 62 },
		seconds = 0.6,
		ease = { "Quad", "Out" },
		calm = "reset",
	},
	-- 10b. Sweep (aura timing clash, R-0043 P4): a slow rise of the two-shot (a crane, so the pair-fit never moves) over the whole stop window while the
	-- overlay stays fixed. The camera rises about 1.6 studs; it never pushes in or changes its field of view; Calm cuts to the still end pose, Off
	-- never plays it (MogShots.sweepShot). Not in CasualBeats: only a Timing Clash plays it.
	{
		id = "sweep",
		beat = MogShots.SweepBeat,
		from = P("pair", 0, 3.5 - DRIFT / 2, 11),
		to = P("pair", 0, 3.5 + DRIFT / 2, 11),
		look = SWEEP_LOOK,
		fov = { 52, 52 },
		seconds = Config.AuraClash.StopWindowSeconds,
		ease = { "Sine", "InOut" },
		calm = "auto",
	},
	-- 11. Cannon: a static wide side shot; the double leaves the top of the frame, so no tracking.
	{
		id = "cannon",
		beat = "cannon",
		from = P("pair", 0, 6, 20),
		look = P("pair", 0, 8, 0),
		fov = { 60, 60 },
		seconds = 1.8,
		ease = { "Linear", "In" },
		calm = "cannon",
		cut = true,
	},
	-- 12. Winner moment: the winner's client orbits 30 degrees; the other client gets a "good game" two-shot.
	{
		id = "winnerMoment",
		beat = "winner",
		from = P("winner", 7 * math.cos(math.rad(25)), FACE, 7 * math.sin(math.rad(25))),
		to = P("winner", 5.5 * math.cos(math.rad(55)), FACE, 5.5 * math.sin(math.rad(55))),
		look = P("winner", 0, 0.5, 0),
		fov = { 55, 48 },
		seconds = 2.5,
		ease = { "Sine", "InOut" },
		calm = "auto",
		cut = true,
		role = "winner",
	},
	{
		id = "goodGame",
		beat = "winner",
		from = P("pair", 0, 4, 13),
		look = P("pair", 0, 0, 0),
		fov = { 55, 55 },
		seconds = 2.5,
		ease = { "Linear", "In" },
		calm = "goodGame",
		cut = true,
		role = "other",
	},
	-- 13. End and rematch: the wide shot, held while the end pedestals are up.
	{
		id = "end",
		beat = "end",
		from = P("pair", 0, 5, 16),
		look = P("pair", 0, 1, 0),
		fov = { 55, 55 },
		seconds = 8,
		ease = { "Linear", "In" },
		calm = "end",
	},
}

-- Copies a shot with some fields changed.
local function with(shot: Shot, changes: { [string]: any }): Shot
	local copy = table.clone(shot)
	for k, v in changes do
		copy[k] = v
	end
	return copy
end

local function find(list: { Shot }, id: string): Shot
	for _, shot in list do
		if shot.id == id then
			return shot
		end
	end
	error("no shot " .. id)
end

-- Portrait: on a phone held upright the frame is narrow (horizontal field of view about 40 degrees), so the
-- two-shots of avatars 5.2 studs apart pull back and widen or they would cut an avatar off. Each one stands in
-- for the landscape shot with the same beat and length; Calm gets the still end pose (never a punch-in).
local function uprightVariant(id: string, base: string, changes: { [string]: any })
	local shot = with(find(casual, base), changes)
	shot.id, shot.variant, shot.replaces = id, "portrait", base
	table.insert(casual, shot)
end
uprightVariant("suspensePortrait", "suspense", { from = P("pair", 0, 3.5, 15), to = P("pair", 0, 3.5, 13.5), fov = { 66, 66 }, calm = "auto" })
uprightVariant("revealPortrait", "reveal", { from = P("pair", 0, 3.5, 14), fov = { 66, 66 }, calm = "revealPortrait" })
uprightVariant("revealPunchPortrait", "revealPunch", { from = P("pair", 0, 3.5, 14), fov = { 66, 60 }, calm = "revealPortrait" })
uprightVariant("revealHoldPortrait", "revealHold", { from = P("pair", 0, 3.5, 14), fov = { 60, 60 }, calm = "revealPortrait" })
uprightVariant("clashPortrait", "clash", { from = P("pair", 0, 3.5, 14), fov = { 60, 60 }, calm = "revealPortrait" })
uprightVariant(
	"sweepPortrait",
	"sweep",
	{ from = P("pair", 0, 3.5 - DRIFT / 2, 14), to = P("pair", 0, 3.5 + DRIFT / 2, 14), look = REVEAL_LOOK, fov = { 70, 70 }, calm = "auto" }
)
uprightVariant("reactionWashPortrait", "reactionWash", { from = P("pair", 0, 2, 13), fov = { 62, 62 }, calm = "reactionWashPortrait" })
-- the two-shot the other client sees when the match is decided: at 55 degrees an upright phone could not fit two contestants 18 apart
uprightVariant("goodGamePortrait", "goodGame", { from = P("pair", 0, 4, 13), fov = { 70, 70 }, calm = "auto" })

-- The short intro (after a player's first mog this session): one two-shot in place of beats 2 to 4.
local introShort: Shot = {
	id = "introShort",
	beat = "introShort",
	from = P("pair", 0, 6, 18),
	to = P("pair", 0, 4.5, 14),
	look = P("pair", 0, 0.5, 0),
	fov = { 58, 52 },
	seconds = 1.5,
	ease = { "Sine", "InOut" },
	calm = "auto",
	cut = true,
}

-- The set for a mog with a short intro.
local casualShort: { Shot } = {}
for _, shot in casual do
	if shot.beat ~= "establish" and shot.beat ~= "introA" and shot.beat ~= "introB" then
		table.insert(casualShort, shot)
	end
	if shot.beat == "warp" then
		table.insert(casualShort, introShort)
	end
end

-- The in-place fallback: nobody moves, so every shot frames one avatar where it stands
-- and the two-shots become alternating cuts.
local singles: { Shot } = {}
local function single(shot: Shot)
	table.insert(singles, shot)
end
for _, shot in casual do
	local beat = shot.beat
	local upright = shot.variant == "portrait" and shot.id ~= "pickPortrait"
	if upright then
		continue -- one avatar per frame already fits an upright phone
	end
	if beat == "warp" then
		-- Nobody is moved, so there is nothing to fade; the short intro is a close-up on the challenger.
		single(with(find(casual, "introSeat1"), { id = "introShort", beat = "introShort", seconds = 1.5, variant = "singles" }))
		continue
	elseif beat == "establish" then
		single({
			id = "establish",
			beat = "establish",
			from = P("me", 6, 2, 9),
			to = P("me", 5, 1.5, 7),
			look = P("me", 0, 0.5, 0),
			fov = { 60, 55 },
			seconds = 1.2,
			ease = { "Sine", "InOut" },
			calm = "auto",
			variant = "singles",
			cut = true,
		})
	elseif beat == "suspense" then
		single({
			id = "suspense",
			beat = "suspense",
			from = P("me", -6, 3, 4),
			to = P("me", -5.5, 3, 3.5),
			look = P("them", 0, 0, 0),
			fov = { 50, 50 },
			seconds = 0.6,
			ease = { "Quad", "In" },
			calm = "auto",
			variant = "singles",
			cut = true,
		})
	elseif shot.id == "reveal" then
		single({
			id = "reveal",
			beat = "reveal",
			from = P("seat1", 4, 1.5, 4),
			look = P("seat1", 0, FACE, 0),
			fov = { 50, 50 },
			seconds = 0.75,
			ease = { "Linear", "In" },
			calm = "reveal",
			variant = "singles",
			cut = true,
		})
	elseif shot.id == "revealPunch" then
		single({
			id = "revealB",
			beat = "reveal",
			from = P("seat2", 4, 1.5, 4),
			look = P("seat2", 0, FACE, 0),
			fov = { 50, 46 },
			seconds = 0.75,
			ease = { "Quad", "Out" },
			calm = "reveal",
			variant = "singles",
			cut = true,
		})
	elseif shot.id == "revealHold" then
		continue
	elseif beat == "clash" then
		single({
			id = "clash",
			beat = "clash",
			from = P("seat1", 4, 1.5, 4),
			look = P("seat1", 0, FACE, 0),
			fov = { 46, 46 },
			seconds = 0.6,
			ease = { "Linear", "In" },
			shake = 0.2,
			calm = "reveal",
			variant = "singles",
			cut = true,
		})
		single({
			id = "clashB",
			beat = "clash",
			from = P("seat2", 4, 1.5, 4),
			look = P("seat2", 0, FACE, 0),
			fov = { 46, 46 },
			seconds = 0.6,
			ease = { "Linear", "In" },
			shake = 0.2,
			calm = "reveal",
			variant = "singles",
			cut = true,
		})
	elseif beat == "reactionWash" then
		single({
			id = "reactionWash",
			beat = "reactionWash",
			from = P("seat1", 4, 1.5, 4),
			look = P("seat1", 0, FACE, 0),
			fov = { 52, 52 },
			seconds = 0.5,
			ease = { "Linear", "In" },
			calm = "reactionWash",
			variant = "singles",
			cut = true,
		})
		single({
			id = "reactionWashB",
			beat = "reactionWash",
			from = P("seat2", 4, 1.5, 4),
			look = P("seat2", 0, FACE, 0),
			fov = { 52, 52 },
			seconds = 0.5,
			ease = { "Linear", "In" },
			calm = "reactionWash",
			variant = "singles",
			cut = true,
		})
	elseif beat == MogShots.SweepBeat then
		-- In place the avatars are far apart: drift over my shoulder toward them, as the pick shot does.
		single({
			id = "sweep",
			beat = MogShots.SweepBeat,
			from = P("me", -5, 3, 2.5 - DRIFT / 2),
			to = P("me", -5, 3, 2.5 + DRIFT / 2),
			look = PICK_LOOK,
			fov = { 62, 62 },
			seconds = shot.seconds,
			ease = shot.ease,
			calm = "auto",
			variant = "singles",
		})
	elseif beat == "cannon" then
		single({
			id = "cannon",
			beat = "cannon",
			from = P("loser", 0, 6, 20),
			look = P("loser", 0, 8, 0),
			fov = { 60, 60 },
			seconds = 1.8,
			ease = { "Linear", "In" },
			calm = "cannon",
			variant = "singles",
			cut = true,
		})
	elseif shot.id == "goodGame" then
		single({
			id = "goodGame",
			beat = "winner",
			from = P("me", 5, 2, 8),
			look = P("me", 0, 0.5, 0),
			fov = { 55, 55 },
			seconds = 2.5,
			ease = { "Linear", "In" },
			calm = "goodGame",
			variant = "singles",
			cut = true,
			role = "other",
		})
	elseif beat == "end" then
		single({
			id = "end",
			beat = "end",
			from = P("me", 6, 2.5, 9),
			look = P("me", 0, 0.5, 0),
			fov = { 55, 55 },
			seconds = 8,
			ease = { "Linear", "In" },
			calm = "end",
			variant = "singles",
		})
	else
		single(shot)
	end
end

-- The stage version: the same reads, with a walk-out, a reverse-angle opening
-- and a versus two-shot from the arena's camera spots, a longer winner moment
-- and a crane for the champion. (The cutscene for it ships in card MC6.)
local stage: { Shot } = {}
local function stageShot(shot: Shot)
	table.insert(stage, shot)
end
stageShot({
	id = "walkOut",
	beat = "warp",
	from = P("pair", 0, 6, 18),
	to = P("pair", 0, 5, 15),
	look = P("pair", 0, 1, 0),
	fov = { 58, 55 },
	seconds = 1.5,
	ease = { "Sine", "InOut" },
	calm = "auto",
	cut = true,
})
stageShot({
	id = "stageBack",
	beat = "establish",
	from = P("spot:Reverse", 0, 0, 0),
	to = P("spot:Reverse", 0, 0, -2),
	look = P("pair", 0, 2, 0),
	fov = { 55, 52 },
	seconds = 2,
	ease = { "Sine", "InOut" },
	calm = "auto",
	cut = true,
})
stageShot(find(casual, "introSeat1"))
stageShot(find(casual, "introSeat2"))
stageShot({
	id = "versus",
	beat = "introB",
	from = P("spot:StageFront", 0, 0, 0),
	look = P("pair", 0, 1, 0),
	fov = { 50, 50 },
	seconds = 1.2,
	ease = { "Linear", "In" },
	calm = "versus",
	cut = true,
})
for _, id in
	{
		"pickSetup",
		"pick",
		"pickPortrait",
		"suspense",
		"suspensePortrait",
		"reveal",
		"revealPunch",
		"revealHold",
		"revealPortrait",
		"revealPunchPortrait",
		"revealHoldPortrait",
		"clash",
		"clashPortrait",
		"reaction",
		"reactionWash",
		"reactionWashPortrait",
		"reset",
		"sweep",
		"sweepPortrait",
		"cannon",
	}
do
	stageShot(find(casual, id))
end
stageShot(with(find(casual, "winnerMoment"), { seconds = 4 }))
stageShot(with(find(casual, "goodGame"), { seconds = 4 }))
stageShot({
	id = "championCrane",
	beat = "champion",
	from = P("spot:StageFront", 0, 0, 0),
	to = P("spot:Wide", 0, 0, 0),
	look = P("pair", 0, 4, 0),
	fov = { 55, 58 },
	seconds = 5,
	ease = { "Sine", "InOut" },
	calm = "auto",
	cut = true,
})
stageShot(with(find(casual, "end"), { seconds = 5 }))

-- What a nearby player who opts to Watch sees: shots from the arena's own spots.
local spectator: { Shot } = {
	{
		id = "watchWide",
		beat = "watchWide",
		from = P("spot:Wide", 0, 0, 0),
		look = P("pair", 0, 1, 0),
		fov = { 60, 60 },
		seconds = 6,
		ease = { "Linear", "In" },
		calm = "watchWide",
		cut = true,
	},
	{
		id = "watchPad",
		beat = "watchPad",
		from = P("spot:PadSide", 0, 0, 0),
		to = P("spot:PadSide", 0, 0, -1.5),
		look = P("pair", 0, 0.5, 0),
		fov = { 55, 52 },
		seconds = 6,
		ease = { "Sine", "InOut" },
		calm = "auto",
		cut = true,
	},
	{
		id = "watchPair",
		beat = "watchPair",
		from = P("pair", 0, 6, 20),
		to = P("pair", 0, 5, 17),
		look = P("pair", 0, 1, 0),
		fov = { 58, 54 },
		seconds = 6,
		ease = { "Sine", "InOut" },
		calm = "auto",
		cut = true,
	},
	{
		id = "watchCannon",
		beat = "watchCannon",
		from = P("pair", 0, 6, 26),
		look = P("double", 0, 0, 0),
		fov = { 60, 60 },
		seconds = 1.8,
		ease = { "Linear", "In" },
		calm = "watchCannon",
		cut = true,
	},
}

-- Fills in the "auto" Calm entries: a still shot made from the moving shot's end pose.
local function finish(list: { Shot }): { Shot }
	local out: { Shot } = {}
	local extra: { Shot } = {}
	for _, shot in list do
		local copy = table.clone(shot)
		if copy.calm == "auto" then
			local id = copy.id .. "Calm"
			copy.calm = id
			table.insert(extra, {
				id = id,
				from = copy.to or copy.from,
				look = copy.look,
				fov = { copy.fov[2], copy.fov[2] },
				seconds = copy.seconds,
				ease = { "Linear", "In" },
				calm = id,
				cut = true,
				calmOnly = true,
				variant = copy.variant,
				role = copy.role,
			})
		end
		table.insert(out, copy)
	end
	for _, shot in extra do
		table.insert(out, shot)
	end
	return out
end

MogShots.Sets = {
	casual = finish(casual),
	casualShort = finish(casualShort),
	stage = finish(stage),
	singles = finish(singles),
	spectator = finish(spectator),
} :: { [string]: { Shot } }

MogShots.SetIds = { "casual", "casualShort", "stage", "singles", "spectator" }

function MogShots.get(setId: string, id: string): Shot?
	local list = MogShots.Sets[setId]
	if list then
		for _, shot in list do
			if shot.id == id then
				return shot
			end
		end
	end
	return nil
end

-- The shots to play for a beat, in order. `options.portrait` swaps in the
-- portrait variant of a shot that has one; `options.role` ("winner" | "other")
-- picks between role-specific shots. Shots that exist only as Calm stills are
-- never returned.
function MogShots.shotsFor(setId: string, beat: string, options: { portrait: boolean?, role: string? }?): { Shot }
	local list = MogShots.Sets[setId]
	local out: { Shot } = {}
	if not list then
		return out
	end
	local portrait = options ~= nil and options.portrait == true
	local role = options and options.role
	local replaced = {} -- ids a portrait variant stands in for
	for _, shot in list do
		if shot.variant == "portrait" and shot.replaces then
			replaced[shot.replaces] = true
		end
	end
	for _, shot in list do
		if shot.beat == beat and not shot.calmOnly then
			local wanted = true
			if shot.variant == "portrait" then
				wanted = portrait
			elseif portrait and replaced[shot.id] then
				wanted = false
			end
			if shot.role and role and shot.role ~= role then
				wanted = false
			end
			if wanted then
				table.insert(out, shot)
			end
		end
	end
	return out
end

-- How long a beat lasts in a set: the sum of its shots.
function MogShots.beatSeconds(setId: string, beat: string, options: { portrait: boolean?, role: string? }?): number
	local total = 0
	for _, shot in MogShots.shotsFor(setId, beat, options) do
		total += shot.seconds
	end
	return total
end

-- The distinct beat names a set plays.
function MogShots.beats(setId: string): { string }
	local seen, out = {}, {}
	for _, shot in MogShots.Sets[setId] or {} do
		if shot.beat and not seen[shot.beat] then
			seen[shot.beat] = true
			table.insert(out, shot.beat)
		end
	end
	return out
end

-- The sweep shot a camera mode plays (R-0043 P4): Full drifts, Calm cuts to a still framing and Off plays nothing (the
-- player's own camera stays). `options` is as for shotsFor.
function MogShots.sweepShot(setId: string, mode: string, options: { portrait: boolean?, role: string? }?): Shot?
	if mode == "Off" then
		return nil
	end
	local drift = MogShots.shotsFor(setId, MogShots.SweepBeat, options)[1]
	if drift == nil or mode == "Full" then
		return drift
	end
	return MogShots.calmShot(setId, drift)
end

-- The still shot Calm mode cuts to for this shot, or nil for "hold".
function MogShots.calmShot(setId: string, shot: Shot): Shot?
	if shot.calm == "hold" then
		return nil
	end
	return MogShots.get(setId, shot.calm)
end

-- Geometry ----------------------------------------------------------------------------------

export type Context = {
	pair: CFrame,
	chest: { Vector3 }, -- chest-height position of seat 1 and seat 2
	seat: number, -- the local player's seat, 1 or 2
	winnerSeat: number?,
	spots: { [string]: CFrame }, -- CameraSpot_<name> frames (position and the way it looks)
	double: Vector3?,
	maxDistance: number?, -- the farthest the fit may pull back (nil: Config.MogCutscene.MaxPairDistance)
	margin: number?, -- room either side of a chest for the fit (nil: PairMargin; a clash passes ClashPairMargin)
	pet: { reach: number, depth: number }?, -- a worn pet's bounds (MogShots.petBounds), held in frame too; a clash passes them
	aspect: number?, -- the screen's width over height; the pair fit uses it (nil: 16:9 landscape, 401:778 for a portrait variant)
}

-- Builds the shot context. `marks` are the two floor marks (Vector3, seat 1
-- then seat 2); `options` may carry `seat`, `winnerSeat`, `spots` and `double`.
function MogShots.context(
	marks: { Vector3 },
	options: {
		seat: number?,
		winnerSeat: number?,
		spots: { [string]: CFrame }?,
		double: Vector3?,
		aspect: number?,
		margin: number?,
		pet: { reach: number, depth: number }?,
		maxDistance: number?,
	}?
): Context
	local lift = Vector3.new(0, Config.MogCutscene.ChestHeight, 0)
	local c1, c2 = marks[1] + lift, marks[2] + lift
	local across = Vector3.new(c2.X - c1.X, 0, c2.Z - c1.Z)
	local x = if across.Magnitude > 0.01 then across.Unit else Vector3.new(1, 0, 0)
	local y = Vector3.new(0, 1, 0)
	local z = x:Cross(y) -- toward the audience
	local opt = options or {}
	return {
		pair = CFrame.fromMatrix((c1 + c2) / 2, x, y, z),
		chest = { c1, c2 },
		seat = opt.seat or 1,
		winnerSeat = opt.winnerSeat,
		spots = opt.spots or {},
		double = opt.double,
		aspect = opt.aspect,
		margin = opt.margin,
		pet = opt.pet,
		maxDistance = opt.maxDistance,
	}
end

-- The origin, rotation and mirror flag of an anchor.
local function anchorFrame(anchor: string, ctx: Context): (Vector3, CFrame, boolean)
	local seatOf = nil
	if anchor == "me" then
		seatOf = ctx.seat
	elseif anchor == "them" then
		seatOf = 3 - ctx.seat
	elseif anchor == "seat1" then
		seatOf = 1
	elseif anchor == "seat2" then
		seatOf = 2
	elseif anchor == "winner" then
		seatOf = ctx.winnerSeat or 1
	elseif anchor == "loser" then
		seatOf = 3 - (ctx.winnerSeat or 1)
	end
	if seatOf then
		return ctx.chest[seatOf], ctx.pair, seatOf == 2
	elseif anchor == "double" then
		return ctx.double or (ctx.pair.Position + Vector3.new(0, 12, 0)), ctx.pair, false
	elseif string.sub(anchor, 1, 5) == "spot:" then
		local spot = ctx.spots[string.sub(anchor, 6)]
		if spot then
			return spot.Position, spot, false
		end
		-- No such spot in this arena: a wide pose in the pair frame, so a shot never breaks.
		return ctx.pair.Position + ctx.pair:VectorToWorldSpace(Vector3.new(0, 8, 20)), ctx.pair, false
	end
	return ctx.pair.Position, ctx.pair, false
end

function MogShots.anchorPoint(ref: Ref, ctx: Context): Vector3
	local origin, rotation, mirror = anchorFrame(ref.anchor, ctx)
	local o = ref.offset
	return origin + rotation:VectorToWorldSpace(Vector3.new(if mirror then -o.X else o.X, o.Y, o.Z))
end

-- True for an anchor name a shot may use.
function MogShots.validAnchor(anchor: string): boolean
	if table.find(MogShots.Anchors, anchor) then
		return true
	end
	return string.sub(anchor, 1, 5) == "spot:" and table.find(MogShots.SpotNames, string.sub(anchor, 6)) ~= nil
end

export type Pose = { position: Vector3, look: Vector3, fov: number, shake: number }

-- How far from the pair a two-shot has to stand for both avatars to fit across the frame. The shots are
-- written for avatars a few studs apart (a pad); contestants on the stage or a wide pad stand much
-- farther apart, so a shot written in the pair frame pulls back as far as the pair needs, with the
-- narrowest field of view it uses, a body's half width of margin and the frame's aspect (16:9 for a
-- landscape screen, the upright phone's 401:778 for a portrait variant). It never pulls back past
-- Config.MogCutscene.MaxPairDistance (an upright phone cannot fit two contestants far apart: the
-- singles are the way to see each of them), and a shot already farther back than that stays as written.
MogShots.LandscapeAspect = 16 / 9
MogShots.PortraitAspect = 401 / 778
MogShots.PairMargin = 1.5
-- The Timing Clash is the cosmetics showcase: a back item or a pet beside the body must stay in frame too (a Context's `margin`).
MogShots.ClashPairMargin = Config.AuraClash.UI.PairMargin

-- A worn pet, for the pair fit: it hovers at PetMotion.Home (X to its owner's right, Z behind: with the avatars facing each other
-- behind is the outer side), is `PetHalfWidth` wide to each side and strays `PetWander` on a hop or a lap. `reach` is how far
-- beyond its owner's chest its edge lies on the outer side; `depth` is how much nearer the camera it can stand than its owner (the
-- right hand of the avatar on the camera's side), which is what pushes it out of the frame on a close shot.
function MogShots.petBounds(): { reach: number, depth: number }
	local ui = Config.AuraClash.UI
	local home = if Config.PetMotion and Config.PetMotion.Home then Config.PetMotion.Home else Vector3.new(3, 1, 2)
	return { reach = math.abs(home.Z) + ui.PetHalfWidth + ui.PetWander, depth = math.abs(home.X) }
end

-- The fit margin of a clash for a screen's aspect (width over height): the body's own margin (a back item, a hat's brim). A Context
-- for a clash also carries the pet's bounds (`pet`), so the fit holds a hopping pet in frame too.
function MogShots.clashMargin(aspect: number?): number
	return if aspect ~= nil and aspect < 1 then Config.AuraClash.UI.PairMarginUpright else MogShots.ClashPairMargin
end

-- Both avatars (a body's half width, PairMargin, either side of its chest) are inside the frame when the angle
-- from the look direction to the farther edge of the avatar is at most half the horizontal field of view.
local function fits(distance: number, span: number, half: number, margin: number?, pet: { reach: number, depth: number }?): boolean
	local angle = math.atan2(span / 2, distance) + math.atan2(margin or MogShots.PairMargin, math.sqrt(distance * distance + span * span / 4))
	if angle > half then
		return false
	end
	if pet then
		-- the pet's outer edge, `pet.depth` nearer the camera than the chest line
		local near = math.max(distance - pet.depth, 0.5)
		-- (a little slack: the camera looks down at the pair, so the true depth along the view is a few percent shorter than the flat one)
		return math.atan2(span / 2 + pet.reach, near) <= half - Config.AuraClash.UI.PetSlackRadians
	end
	return true
end

function MogShots.pairDistance(
	distance: number,
	fov: number,
	span: number,
	aspect: number,
	margin: number?,
	cap: number?,
	pet: { reach: number, depth: number }?
): number
	local half = math.atan(math.tan(math.rad(fov) / 2) * aspect)
	local limit = math.max(distance, cap or Config.MogCutscene.MaxPairDistance)
	if fits(distance, span, half, margin, pet) then
		return distance
	end
	local lo, hi = distance, limit
	if not fits(hi, span, half, margin, pet) then
		return limit -- too wide to fit even at the cap
	end
	for _ = 1, 24 do
		local mid = (lo + hi) / 2
		if fits(mid, span, half, margin, pet) then
			hi = mid
		else
			lo = mid
		end
	end
	return hi
end

local function fitted(ref: Ref, shot: Shot, ctx: Context): Ref
	if ref.anchor ~= "pair" or ref.offset.Z <= 0 then
		return ref
	end
	local span = (ctx.chest[2] - ctx.chest[1]).Magnitude
	local aspect = ctx.aspect or (if shot.variant == "portrait" then MogShots.PortraitAspect else MogShots.LandscapeAspect)
	local fov = math.min(shot.fov[1], shot.fov[2]) - (if shot.ease[1] == "Back" then 2 else 0) -- a Back ease overshoots the field of view a little
	local z = MogShots.pairDistance(ref.offset.Z, fov, span, aspect, ctx.margin, ctx.maxDistance, ctx.pet)
	return if z == ref.offset.Z then ref else { anchor = ref.anchor, offset = Vector3.new(ref.offset.X, ref.offset.Y, z) }
end

-- The camera pose of a shot `t` seconds in.
function MogShots.pose(shot: Shot, t: number, ctx: Context): Pose
	local alpha = if shot.seconds > 0 then math.clamp(t / shot.seconds, 0, 1) else 1
	local k = MogShots.ease(shot.ease[1], shot.ease[2], alpha)
	local p0 = MogShots.anchorPoint(fitted(shot.from, shot, ctx), ctx)
	local p1 = if shot.to then MogShots.anchorPoint(fitted(shot.to, shot, ctx), ctx) else p0
	return {
		position = p0:Lerp(p1, k),
		look = MogShots.anchorPoint(shot.look, ctx),
		fov = shot.fov[1] + (shot.fov[2] - shot.fov[1]) * k,
		shake = shot.shake or 0,
	}
end

-- Turns `from` toward `to` (both unit vectors) by at most `maxRadians`, with no roll.
function MogShots.limitTurn(from: Vector3, to: Vector3, maxRadians: number): Vector3
	local dot = math.clamp(from:Dot(to), -1, 1)
	local angle = math.acos(dot)
	if angle <= maxRadians then
		return to
	end
	local perp = to - from * dot
	if perp.Magnitude < 1e-4 then
		perp = from:Cross(Vector3.new(0, 1, 0))
		if perp.Magnitude < 1e-4 then
			perp = from:Cross(Vector3.new(1, 0, 0))
		end
	end
	perp = perp.Unit
	return (from * math.cos(maxRadians) + perp * math.sin(maxRadians)).Unit
end

return MogShots
