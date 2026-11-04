--!nonstrict
-- The dances of the Show Lounge's floor and its DJ (card dance-floor-life). Pure: pose(style, t, speed, phase) returns, for each R15
-- joint, the offset to write into that Motor6D's Transform: { rx, ry, rz (radians), px, py, pz (studs) }. client/DanceFloor turns
-- each into CFrame.new(px, py, pz) * CFrame.Angles(rx, ry, rz). Nothing here is published to Roblox: the client drives the joints
-- itself, so the dances need no animation assets and play in every place the game is copied to.
--
-- Axes are the upper torso's (the rig faces -Z, +X is the avatar's right): an arm hangs along -Y, so +rz swings the right arm out to the
-- side and -rz the left; +rx swings an arm or a leg forward; a knee bends with -rx; a nod is -rx on the neck.

local DanceMotion = {}

local TAU = math.pi * 2

-- Every dance, in the order the plan hands them out. "DJ" is only for the booth.
DanceMotion.Styles = { "bounce", "armWave", "twoStep", "discoPoint", "swayClap", "twist" }
DanceMotion.DJ = "dj"

-- The joints a pose may set (R15 Motor6D names). A pose lists only the joints it moves.
DanceMotion.Joints = {
	"Root",
	"Waist",
	"Neck",
	"LeftShoulder",
	"RightShoulder",
	"LeftElbow",
	"RightElbow",
	"LeftWrist",
	"RightWrist",
	"LeftHip",
	"RightHip",
	"LeftKnee",
	"RightKnee",
	"LeftAnkle",
	"RightAnkle",
}

-- Largest rotation any pose may ask of a joint (radians), and the largest the root may move (studs). The spec scans every style.
DanceMotion.Limits = {
	Root = 1.3,
	Waist = 0.6,
	Neck = 0.6,
	LeftShoulder = 3.3,
	RightShoulder = 3.3,
	LeftElbow = 2.4,
	RightElbow = 2.4,
	LeftWrist = 0.9,
	RightWrist = 0.9,
	LeftHip = 1.2,
	RightHip = 1.2,
	LeftKnee = 2.0,
	RightKnee = 2.0,
	LeftAnkle = 0.7,
	RightAnkle = 0.7,
}
DanceMotion.MaxRootMove = 0.7

-- One beat cycle per second at speed 1 (a half-time bounce on a 120 bpm track), so ten updates a second still draw ten poses a cycle.
DanceMotion.CycleHz = 1

local function joint(rx: number?, ry: number?, rz: number?, px: number?, py: number?, pz: number?)
	return { rx = rx or 0, ry = ry or 0, rz = rz or 0, px = px or 0, py = py or 0, pz = pz or 0 }
end

local sin, cos, abs = math.sin, math.cos, math.abs

local styles = {}

-- Knees pump, the arms swing opposite to the legs.
styles.bounce = function(w: number)
	local dip = abs(sin(w)) -- 0..1, twice a cycle
	local swing = sin(w)
	return {
		Root = joint(0, 0, 0, 0, -0.25 * dip, 0),
		LeftKnee = joint(-0.5 * dip),
		RightKnee = joint(-0.5 * dip),
		LeftHip = joint(0.25 * dip),
		RightHip = joint(0.25 * dip),
		LeftShoulder = joint(0.9 * swing + 0.5, 0, -0.25),
		RightShoulder = joint(-0.9 * swing + 0.5, 0, 0.25),
		LeftElbow = joint(1.0 + 0.3 * swing),
		RightElbow = joint(1.0 - 0.3 * swing),
		Neck = joint(-0.12 * dip),
	}
end

-- Both arms overhead, swaying from side to side.
styles.armWave = function(w: number)
	local s = sin(w)
	return {
		Root = joint(0, 0, 0.08 * s, 0.25 * s, 0, 0),
		Waist = joint(0, 0, -0.12 * s),
		LeftShoulder = joint(2.6, 0, -0.5 + 0.55 * s),
		RightShoulder = joint(2.6, 0, 0.5 + 0.55 * s),
		LeftElbow = joint(0.35 + 0.3 * sin(w * 2)),
		RightElbow = joint(0.35 - 0.3 * sin(w * 2)),
		LeftWrist = joint(0, 0, 0.5 * sin(w * 2)),
		RightWrist = joint(0, 0, -0.5 * sin(w * 2)),
		Neck = joint(0, 0, -0.1 * s),
		LeftKnee = joint(-0.2 * abs(s)),
		RightKnee = joint(-0.2 * abs(s)),
	}
end

-- Step to one side, then the other, with the opposite hip lifting and the elbows pumping.
styles.twoStep = function(w: number)
	local s = sin(w * 0.5)
	local lift = sin(w)
	return {
		Root = joint(0, 0.2 * s, 0, 0.45 * s, -0.08 * abs(lift), 0),
		LeftHip = joint(math.max(lift, 0) * 0.7),
		RightHip = joint(math.max(-lift, 0) * 0.7),
		LeftKnee = joint(-math.max(lift, 0) * 0.9),
		RightKnee = joint(-math.max(-lift, 0) * 0.9),
		LeftShoulder = joint(0.4 + 0.5 * lift, 0, -0.2),
		RightShoulder = joint(0.4 - 0.5 * lift, 0, 0.2),
		LeftElbow = joint(1.7),
		RightElbow = joint(1.7),
		Waist = joint(0, 0.15 * s),
	}
end

-- One arm points at the ceiling on every beat, the other hand rests on the hip, the hips tilt.
styles.discoPoint = function(w: number)
	local pulse = 0.5 + 0.5 * sin(w * 2) -- 0..1, two a cycle
	local tilt = sin(w)
	return {
		Root = joint(0, 0, 0.1 * tilt, 0.2 * tilt, -0.1 * pulse, 0),
		RightShoulder = joint(1.2, 0, 1.6 + 0.35 * pulse),
		RightElbow = joint(0.05),
		LeftShoulder = joint(0.2, 0, -0.35),
		LeftElbow = joint(2.1),
		Waist = joint(0, 0, -0.15 * tilt),
		Neck = joint(0, 0.25 * tilt, 0.1 * tilt),
		LeftKnee = joint(-0.25 * pulse),
		RightKnee = joint(-0.1),
		RightHip = joint(0.15),
	}
end

-- A slow sway and a clap in front of the chest on every second beat.
styles.swayClap = function(w: number)
	local s = sin(w)
	local clap = 0.5 + 0.5 * cos(w * 4) -- 1 when the hands meet
	return {
		Root = joint(0, 0, 0.07 * s, 0.3 * s, 0, 0),
		LeftShoulder = joint(1.15, 0, 0.25 * clap),
		RightShoulder = joint(1.15, 0, -0.25 * clap),
		LeftElbow = joint(1.35 + 0.25 * (1 - clap)),
		RightElbow = joint(1.35 + 0.25 * (1 - clap)),
		Waist = joint(0, 0.1 * s),
		Neck = joint(-0.08 * abs(s)),
		LeftKnee = joint(-0.15 * abs(s)),
		RightKnee = joint(-0.15 * abs(s)),
	}
end

-- Twist the hips against the shoulders with the arms swinging across.
styles.twist = function(w: number)
	local s = sin(w * 2)
	return {
		Root = joint(0, 1.0 * s, 0, 0, -0.12 * abs(s), 0),
		Waist = joint(0, -0.5 * s),
		LeftShoulder = joint(0.5, 0, -0.5 + 0.35 * s),
		RightShoulder = joint(0.5, 0, 0.5 + 0.35 * s),
		LeftElbow = joint(1.3),
		RightElbow = joint(1.3),
		LeftKnee = joint(-0.35 * abs(s)),
		RightKnee = joint(-0.35 * abs(s)),
		Neck = joint(0, 0.4 * s),
	}
end

-- The DJ: head nodding to the track, one hand scratching on the deck in front, the other arm up on the beat.
styles.dj = function(w: number)
	local nod = abs(sin(w))
	local scratch = sin(w * 4)
	return {
		Neck = joint(-0.22 * nod, 0.12 * sin(w * 0.5)),
		LeftShoulder = joint(0.85, 0, -0.12),
		LeftElbow = joint(0.75 + 0.18 * scratch),
		LeftWrist = joint(0.25 * scratch),
		RightShoulder = joint(2.35 + 0.35 * sin(w), 0, 0.35),
		RightElbow = joint(0.3),
		Root = joint(0, 0, 0.05 * sin(w), 0.1 * sin(w), -0.12 * nod, 0),
		LeftKnee = joint(-0.3 * nod),
		RightKnee = joint(-0.3 * nod),
		Waist = joint(-0.08 * nod),
	}
end

-- The pose of a dancer: `speed` is a multiplier (0.9 to 1.15) on the cycle rate and `phase` the dancer's own offset in cycles (0..1),
-- so no two dancers are in step.
function DanceMotion.pose(style: string, t: number, speed: number?, phase: number?): { [string]: any }
	local make = styles[style] or styles.bounce
	local w = TAU * (t * DanceMotion.CycleHz * (speed or 1) + (phase or 0))
	return make(w)
end

-- Is `name` a dance the client can play?
function DanceMotion.known(style: string): boolean
	return styles[style] ~= nil
end

return DanceMotion
