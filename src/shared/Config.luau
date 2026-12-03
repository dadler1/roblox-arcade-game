--!nonstrict
-- Tunable values for Board Game Hangout. Everything marked "starting value"
-- in the design doc lives here so playtest tuning never touches game code.

local VenueLayout = require(script.Parent.VenueLayout)
local Palette = require(script.Parent.VenuePalette)

local Config = {}

-- Which layout (Shared/VenueLayout) the code reads its zone rectangles, regulars' aisles and
-- dark-look bounds from. "redesign" since the VR9 cutover (2026-11-03: the staged venue is the live Workspace.Venue, LayoutVersion 2);
-- the old layout stays in VenueLayout as "current" for the specs and for a restore of the old place.
Config.Venue = {
	Layout = "redesign",
	WheelTag = "VenueWheel", -- on Lobby.PrizeCorner (the wheel's model), so clients find it under streaming
	ClawTag = "PrizeClaw", -- on each claw cabinet model in the Prize Hall (R-0074): the client opens Prize Claws from its prompt
	ChallengePadTag = "MogChallengePad", -- on the arena's ChallengePad group
	StationTag = "GameStation", -- what StationService registers; the staged venue is built without it
	-- The redesign's grey blockout (VenueV2): built beside the live venue until the VR9 cutover.
	StagedFolder = "VenueV2", -- Workspace.VenueV2
	StagedOffsetX = 1000, -- studs on X from its final place, clear of the live venue
	CeilingTransparency = 0, -- the Ceiling_* slabs of every zone (VenueV2.buildCeilings); 0.85 let the real sky and sun show through the roof
	DoorClearance = 8.5, -- studs above the floor: nothing in a doorway (sign, header, lintel, frame) hangs lower than this, so the tallest avatars (about 5.5 studs, 7.5 with tall accessories, plus a margin) walk through without contact
	DressDoorways = false, -- VenueV2 builds the doorway wayfinding: a lit neon frame on the gates that had none and a neon sign above each doorway naming the room beyond (DoorwayDress, from Shared/DoorwayPlan; 2026-11-03)
	DressGlass = false, -- VenueV2 trims every glass pane so it reads as glass: a lit cyan edge, a frosted band and chrome mullions on the tall ones (GlassDress; 2026-11-03)
	Glass = { -- how a glass pane looks (VenueV2 walls and GlassDress): a frosted tint on the Glass material, half see-through
		Tint = "LilacDeep", -- a VenuePalette token
		Material = "Glass",
		Transparency = 0.5, -- a tall pane (a storefront, the party room's glass); it was 0.6 on SmoothPlastic and vanished in the dark
		RailTransparency = 0.55, -- a rail (the arena rim and balcony)
		TallFrom = 6, -- a pane this tall or taller gets a band and mullions, not only the edge
		EdgeThickness = 0.25, -- the lit edge along a pane's top
		BandAt = 2.9, -- studs above the pane's bottom (the kick plate's top is 1 above the floor): the band spans about 3.4 to 4.5 above the floor
		BandHeight = 1.1,
		BandTransparency = 0.2,
		MullionWidth = 0.5,
		MullionSpacing = 8, -- studs between mullions at most
	},
	DressStations = false, -- VenueV2 dresses its stations with the ArcadeKit shells (VenueKit); off until the kit is ready
	DressArena = false, -- VenueV2 dresses the Mog Arena as a film set (ArenaDress, from the ArcadeKit meshes); off until the kit is ready
	DressArcade = false, -- VenueV2 dresses the Arcade floor: facade arch, section blades, joystick, Memphis shapes, loop LEDs, gold path, benches and bins (ArcadeDress); off until the kit is ready
	DressPrizeHall = false, -- VenueV2 dresses the Prize Hall, the photo corner and the ticket mascot: wheel dais, prize counter and shelves, ticket muncher, claw-slot benches, photo booths (PrizeHallDress); off until the kit is ready
	DressLobby = false, -- VenueV2 dresses the lobby promenade, the food court and the board cafe: terrazzo, palms, storefront gates, skylights, the diner counter and cone, the cafe's rugs and dice (LobbyDress); off until the kit is ready
	DressWestWing = false, -- VenueV2 dresses the Sky Climb atrium (the Show Lounge and the Jam Rooms went in R-0026) (tower, beacon, spiral climb, fountain, clouds), the Back Hall and the last blockout landmarks of other rooms (WestWingDress, from Shared/WestWingPlan and SkyClimbPlan); off until the kit is ready
	SkyClimbTower = false, -- retired (R-0026 slice, bumper-cars P0, Daniel 2026-11-13): WestWingDress leaves out the Sky Climb tower, its spiral climb and the plaza with the fountain, so the atrium is free for the bumper rink; true builds them again (SkyClimbPlan.withoutTower). The saved place still holds the old tower until the Studio phase deletes it
	SurfaceMaterials = false, -- VenueV2 gives its floors, walls, columns and stage decks real MaterialVariants and dresses the entrance tunnel's pylon and pilasters (SurfaceDress, from Shared/SurfacePlan); off until the materials are in the place
	SkinSeats = false, -- VenueV2 puts generated stools, the snack-bar stools and the lobby benches on its seats (FurnitureDress, from Shared/FurniturePlan; the seats keep their names, tags and prompts); later stages add the board tables and chairs; off until the meshes are in the place
	DinerCounter = false, -- VenueV2 builds the snack counter from generated modules, the soft-serve machine, the diner's table sets and booth tables, and the cafe's palette-true party booths and table sets (FurnitureDress, from Shared/FurniturePlan); off until the meshes are in the place
	-- Heights of the blockout's doors and rails (docs/venue-layout-v2.md; walls and ceilings carry their own).
	Heights = {
		Door = 14, -- an inner door's opening, when the gate gives no top
		Rail = 3.5, -- glass rails on the rim and the mouth
		BalconyRail = 2.5, -- the balcony's rail (top 18.5)
	},
}

-- Studio-only PREVIEW of the redesigned venue (so it can be playtested before the VR9 cutover): when the place carries the
-- attribute PreviewRedesign = true on ReplicatedStorage AND this is a Studio session, the layout is "redesign" (server and client
-- read the same attribute) and server/DevCommands runs the cutover in the playtest copy when the first player is ready. Nothing is
-- saved: the playtest's changes vanish when it stops. A published game is never in Studio, so the attribute does nothing there.
-- Turn it on and off with scripts/studio/preview-redesign.luau (docs/studio-gotchas.md).
do
	local ok, on = pcall(function()
		return game:GetService("RunService"):IsStudio() and game:GetService("ReplicatedStorage"):GetAttribute("PreviewRedesign") == true
	end)
	if ok and on then
		Config.Venue.Layout = "redesign"
	end
end
-- A world can pin the layout with the ReplicatedStorage attribute VenueLayout ("current" or "redesign"): the Lune scenarios pin the old
-- one because their fake arcade is the old venue's shape. A published place never sets it, so the default above stands.
do
	local ok, pinned = pcall(function()
		return game:GetService("ReplicatedStorage"):GetAttribute("VenueLayout")
	end)
	if ok and (pinned == "current" or pinned == "redesign") then
		Config.Venue.Layout = pinned
	end
end

-- The Mog Arena's crowd (VR3): static fans built into the staged arena (Shared/CrowdPlan places them,
-- server/ArenaDress builds them) and animated on the client only (client/ArenaCrowd, Shared/CrowdMotion).
-- The crowd has its own part budget, counted apart from the arena's 500.
Config.ArenaCrowd = {
	Budget = 160, -- MeshParts at most: anchored, no collision, not queried, no lights
	Tag = "ArenaCrowd", -- on the Model that holds the fans (a CutoverTag while the arena is staged)
	Templates = { "CrowdFanA", "CrowdFanB" }, -- ArcadeKit meshes, one MeshPart each
	Height = 3.9, -- studs a fan stands with its arms up (before its own 0.92 to 1.08 scale)
	YawJitter = 0, -- degrees either way a fan may turn off the focus point (0: every fan faces the middle of the stage; Daniel, 2026-11-02, fans must not look off-centre)
	MinSpacing = 2.4, -- studs between fans in a row; the plan widens it until the crowd fits the budget
	BalconyMax = 36, -- fans on the balcony, in one row along its inner rail
	BalconyMinStep = 5.5,
	PaletteSize = 8, -- tints (VenueStyle neon colours and two pale ones)
	-- Client animation.
	UpdateHz = 10, -- one shared update loop, never faster than 10 per second
	Range = 80, -- studs from the camera: farther fans stay still
	MinQuality = 4, -- nothing animates at graphics quality level 3 or below (0 is Automatic)
	BobHz = 1.3,
	BobHeight = 0.18,
	SwayDeg = 3,
	CheerJump = 2.2, -- studs a fan jumps at a full cheer
	CheerHz = 2.4,
	CheerStretch = 0.1, -- arms up: the fan grows this much taller at the top of a jump
	CheerAttack = 0.2,
	CheerRelease = 0.8,
	WaveSeconds = 0.9, -- a cheer takes this long to travel from the stage to the far side
}

-- The Arcade's hanging signs (VR4 follow-up): a marquee bulb border that chases on the client only
-- (client/ArcadeSigns, Shared/SignMotion). Static bulbs are built into the staged venue by server/ArcadeDress.
Config.ArcadeSigns = {
	Tag = "ArcadeSign", -- on each sign's Model (a CutoverTag while the venue is staged)
	UpdateHz = 10, -- one shared update loop, never faster than 10 per second
	ChaseHz = 5, -- steps of the chaser per second (kept between 4 and 10)
	Period = 3, -- every third bulb is lit
	Range = 80, -- studs from the camera: farther signs show their bulbs steady
	MinQuality = 4, -- nothing animates at graphics quality level 3 or below (0 is Automatic)
	Dim = 0.25, -- an unlit bulb's brightness as a fraction of a lit one
	Disabled = { SportsCourt = true }, -- signs not built, by name without spaces; delete the entry (or set it false) to bring one back
}

-- The living venue (VR8). Every loop below is client-only, runs at 10 Hz or less, touches only things within Range studs
-- of the camera and does nothing at graphics quality level 3 or below (0 is Automatic and counts as high). All of it waits
-- for the redesigned layout (Config.Venue.Layout == "redesign", set at the VR9 cutover), so the staged copy stays inert.

-- Attract mode: an idle cabinet's screen plays a loop of its game (Shared/AttractPlan, client/ArcadeAttract). A pool of
-- SurfaceGuis is moved onto the nearest idle screens; nobody pays for 44 guis at once.
Config.ArcadeAttract = {
	Enabled = true,
	UpdateHz = 10, -- one shared loop, never faster than 10 per second
	Fps = 6, -- scene steps a second (kept between 4 and 10); PRESS START blinks at Fps / 4
	Range = 60, -- studs from the camera: a farther screen stays dark
	MinQuality = 4,
	MaxScreens = 6, -- pooled SurfaceGuis alive at once (the budget for client-made guis is in docs/arcade-redesign.md section 5)
	Text = "PRESS START",
}

-- Ceiling drift: the Arcade's Memphis neon shapes turn slowly on their cables and breathe between two neighbouring palette
-- colours (Shared/CeilingDrift, client/CeilingDrift). Cheap: a few CFrame writes per step for the shapes in range only.
Config.CeilingDrift = {
	Tag = "CeilingDrift", -- on the Memphis Model (a CutoverTag while the venue is staged)
	UpdateHz = 5, -- one shared loop, never faster than 10 per second; the motion is slow, so 5 steps a second is smooth enough
	Range = 80, -- studs from the camera: a farther shape rests
	MinQuality = 4,
	SwayDegrees = 12, -- how far a shape turns either side of where the builder left it
	SwaySeconds = 28, -- one full sway
	ColorSeconds = 24, -- one full colour breath
	ColorBlend = 0.4, -- how much of the neighbouring colour a shape reaches at the top of the breath
	ColorSteps = 12, -- the colour is written in this many steps per breath, so a still colour costs nothing
	Drift = { Magenta = "Purple", Purple = "Magenta", Peach = "Pink", Sun = "Peach", Lime = "Sun" }, -- each Memphis colour drifts toward its neighbour (palette tokens)
}

-- Light shafts and dust (Shared/ShaftPlan, client/LightShafts): soft translucent beams under the plaza's ceiling, in front
-- of the arena mouth and under the lobby's skylights, with a few dust motes in two of them. All local to the client, made
-- when the redesigned layout is live; switched off beyond Range and at graphics quality 3 or below.
Config.LightShafts = {
	Enabled = true,
	UpdateHz = 2, -- the loop only switches shafts on and off as the camera comes and goes
	Range = 80,
	MinQuality = 4,
	NearFadeStart = 12, -- studs from a shaft's axis inside which it is not drawn
	NearFadeEnd = 34, -- and from which it is drawn in full
	FadeLevels = 4, -- the fade is this many steps
	Segments = 10, -- along a beam: its fade needs more than one (a beam with one segment ignores the middle of its Transparency)
	BeamBudget = 12, -- the venue's cap is 24 (docs/arcade-redesign.md section 5)
	EmitterBudget = 2, -- the venue's cap is 8: two ambient dust emitters, rate 5 or less
	DustTexture = "rbxasset://textures/particles/sparkles_main.dds",
}

-- Sound beds (Shared/AudioBeds, client/AmbientAudio): one quiet looping ambience per zone family, crossfaded by where the
-- camera is, ducked under the game's own sounds. Sound ids are in client/Sfx.luau (Sfx.Beds); the loudness of each bed in
-- decibels is in Shared/AudioBeds. One client audio manager, one loop at 10 Hz or less.
Config.VenueAudio = {
	Enabled = true,
	UpdateHz = 10,
	MaxBeds = 3, -- sounds playing at once (the budget: at most 3 beds + 1 SoundGroup, nothing else is made)
	LowQualityBeds = 1, -- at graphics quality 3 or below only the bed of the zone you stand in
	MinQuality = 4,
	FadeDistance = 30, -- studs from a zone's edge over which its bed fades in as you approach
	HandOverDistance = 6, -- studs into a room inside a bigger one (the Prize Hall in the Arcade) over which its bed takes over
	MinWeight = 0.02, -- a bed fainter than this is not started
	FadeInSeconds = 2.5, -- a bed rises from silence over this long when you enter its zone (no sudden start)
	FadeOutSeconds = 3.5,
	ReleaseSeconds = 1, -- a bed silent this long is stopped and destroyed
	GroupDb = 0, -- the SoundGroup's own level; the player's Roblox master volume applies on top
	SfxDuckDb = 6, -- the beds dip this far while the game's sound effects play
	SfxHoldSeconds = 1.2,
	ShowDuckDb = 12, -- and this far during a mog show
	ShowSeconds = 20, -- how long a MogShow message keeps the show duck on
	DuckAttackSeconds = 0.15,
	DuckReleaseSeconds = 1.5, -- slow, so the beds never pump
	OffAttribute = "AmbienceOff", -- LocalPlayer attribute: true silences the beds (client/PlayerSettings sets it while Ambience is 0, R-0083)
}

-- Scoreboard mirrors: the arena's four-faced scoreboard and three ribbons copy the big screen's labels (Shared/MirrorPlan,
-- client/ScreenMirrors). Event-driven text; the loop only creates and removes the guis as the camera comes and goes.
Config.ScreenMirrors = {
	Tag = "ScreenMirror", -- on each mirror part (a CutoverTag while the arena is staged)
	UpdateHz = 2,
	Range = 80, -- studs from the camera: a mirror farther than this has no gui
	MinQuality = 4,
}

-- Soft-launch cap (card 76c422; docs/arcade-plan.md 3c: "launch cap of 12"). Daniel sets the same number as Max Players in the place
-- settings (card 108). The code reads this value only in plans and docs. Raise it after the soft-launch gates pass.
Config.MaxPlayers = 12
Config.CopiesPerGame = 3

Config.Movement = {
	WalkSpeed = 16,
	SprintSpeed = 26, -- while holding Shift
	SprintButtonGap = 12, -- px between the touch Sprint button and the jump button below it
}

-- The Party Room's ball pit (card ball-pit, R-0045): free play, no tickets, no throwing, no remote. The geometry (centre, size) is
-- VenueLayout's `ballPit`; the maths is Shared/BallPitPlan (the pit, wading) and Shared/BallPitSim (landings, bounce, throttle).
-- The balls and the splash are built on each client only (client/BallPit). Colours are VenuePalette token names (partyBay + Lime).
Config.BallPit = {
	Enabled = false, -- R-0075: off for launch ("does not look like a real ball pit"); true brings the pit back. False builds no pit, starts no service and no client code
	Tag = "BallPit", -- on the Model Workspace.Venue.BallPit, so clients find it under streaming
	KerbHeight = 1.0,
	KerbWidth = 1.0,
	SurfaceY = 0.8, -- the top of the bed: the opaque surface that hides a wading avatar's legs
	CornerPadDiameter = 1.6,
	BalloonHeight = 4.0, -- the re-hung balloon bunch (D2); hangs from the party room's ceiling, bottom at 15 or higher
	SignBottomY = 15, -- the world sign (D4) is not built yet; nothing may hang lower than this over the pit
	ShallowBand = 1.5, -- studs from the inner edge over which the sink ramps from 0 to SinkDepth
	SinkDepth = 1.6,
	MinHipHeight = 0.5,
	SinkTweenSeconds = 0.25,
	RiseFactor = 3, -- the sink recovers this many times faster than it deepens, so wading out never stalls on the kerb
	WadeSpeedMultiplier = 0.75,
	RestoreTeleportStuds = 20, -- a move this long in one frame restores height and speed at once
	LooseBalls = 36, -- per client; the server builds none
	BallDiameter = 0.9,
	Seed = 45,
	LandSpeed = 16, -- studs/s of fall that count as a landing
	SettleSpeed = 2,
	FullSplashSpeed = 50,
	SplashRadius = 4,
	BounceHeight = 2.2,
	SettleSeconds = 1.2,
	CharacterCooldown = 0.6,
	MaxBurstsPerSecond = 3,
	MaxSoundsPerSecond = 3,
	ParticlesPerBurst = 12,
	MinParticles = 6,
	ParticleLifetime = 0.6,
	MaxLiveParticles = 48,
	HearRadius = 45,
	Volume = 0.5,
	SoundName = "BrickPop", -- an existing Sfx name (D5 fallback: a cartoon pop, lower); a PitSplash sound is Daniel's to audition
	SoundPitch = 0.7,
	FarRadius = 120,
	FarUpdateHz = 10,
	Colours = { "Orange", "Sun", "Magenta", "Lime" }, -- palette token names; partyBay's palette plus Lime (D3)
	KerbColour = "Wall",
	KerbLineColour = "Orange",
	MaxParts = 30, -- the whole Venue/BallPit model
	VisitPollSeconds = 2, -- the server's analytics poll (BallPitVisit once per session, BallPitSeconds on leave)
	StormPlayers = 24, -- the Studio storm hook (workspace attribute BallPitStorm): fake landers
}

-- A Play Again on the results panel only seats a player who is still next to
-- that cabinet, and only for a short while after the result.
Config.PlayAgain = {
	Seconds = 20,
	MaxDistance = 12, -- studs from the seat
	EjectWaitSeconds = 1, -- how long to wait for a seat to finish seating before throwing the occupant out
}

-- "Play again together" (R-0082, docs/cards/play-with-friends.md D4 to D9): after a finished two-human match both results cards
-- offer a consent vote. Both yes inside the window seats the pair again in the same seats; any no, a walk away or the window
-- ending closes it. The window is a server cap and is never shown as a number. A rematch pays through recordPair as any match.
Config.PlayTogether = {
	Enabled = true,
	Seconds = 12, -- the vote window (server only; no countdown on the card)
	MaxDistance = 12, -- studs from the player's old seat
	MaxVotes = 4, -- PlayTogether calls a player may send in one vote; more are ignored
	CheckSeconds = 0.5, -- how often the server checks distance, seats and the window while a vote is open
	-- The games that offer it with two humans (D1). Not after a forfeit, a partner who left, a bot, Mountain Racers or an aura battle.
	Games = {
		Checkers = true,
		Mancala = true,
		FourInRow = true,
		SpellVolley = true,
		BrickBuddies = true,
		BottleSplash = true,
		TowerStack = true,
		SnackTray = true,
	},
}

-- Invite on the results card (R-0082 D3): the Roblox invite prompt after a tap only, never by itself, with no custom message and no
-- reward. CanSendGameInviteAsync runs in a pcall and is cached; false or an error hides the button with no message.
Config.Invite = {
	Enabled = true,
	CooldownSeconds = 10, -- the button rests this long after a tap
	CheckCacheSeconds = 300, -- how long one CanSendGameInviteAsync answer is used
	LaunchData = "results", -- the fixed tag a join from the invite carries (JoinedFromInvite analytics; never an inviter id)
	PromptHoldMaxSeconds = 60, -- the results card waits for the open prompt at most this long (a lost close event cannot hold it for ever)
}

-- The first-session hint (client/FirstHint): a beam and an arrow to the nearest
-- free solo cabinet, then, once, to a regular for a tutorial mog. Only games
-- that start at once (one seat, no lobby).
Config.FirstSteps = {
	Games = { "Snake", "SnackDrop", "BasketToss", "RunEscape" },
	RetargetSeconds = 1,
	BeamWidth = 0.8, -- studs
	ArrowBob = 0.6, -- studs the arrow moves up and down
	MaxWidth = 360, -- px, the hint line
	-- The pitch (Config.Tournament.Pitch) fills the hint line for a new player's first seconds.
	PitchSeconds = 6, -- seconds it shows (only counted while the hint is on screen)
	PitchMaxWidth = 480, -- px, the hint line while the pitch shows
	-- The tutorial mog: Regulars keys with a habit that is easy to learn. The nearest free one is
	-- pointed at; if none is free the arrow points at the arena's challenge pad.
	TutorialRegulars = { "PixelPete" },
	ArenaHintSeconds = 120, -- seconds on screen before the arena hint gives up (about a first minute plus a spare)
	-- The claw stage (R-0076): after the first match the line shows this claw's price and the player's balance; the arrow
	-- goes to the nearest cabinet of this tier (a Config.Wheels id) once the player can pay, else to a guide cabinet.
	ClawWheel = "Basic",
}

Config.GameNames = {
	Checkers = "Checkers",
	Mancala = "Mancala",
	FourInRow = "Four in a Row",
	Snake = "Snake",
	SpellVolley = "Bagel Tennis",
	BrickBuddies = "Brick Buddies",
	SnackDrop = "Snack Drop",
	BasketToss = "Basket Toss",
	RunEscape = "Run and Escape",
	MountainRacers = "Mountain Racers",
	FizzFloat = "Fizz Float",
	MoleMallet = "Mole Mallet",
	BottleSplash = "Bottle Splash",
	TowerStack = "Tower Stack",
	SnackTray = "Snack Tray Tilt",
}

-- Seats needed before a match starts.
Config.SeatsRequired = {
	Checkers = 2,
	Mancala = 2,
	FourInRow = 2,
	Snake = 1,
	SpellVolley = 2,
	BrickBuddies = 2,
	SnackDrop = 1,
	BasketToss = 1,
	RunEscape = 1,
	MountainRacers = 4, -- up to 4; the race starts after a join countdown (Config.LobbySeconds)
	FizzFloat = 1,
	MoleMallet = 1,
	BottleSplash = 2,
	TowerStack = 2,
	SnackTray = 2,
}

-- Stations that start with whoever has sat down once a join countdown ends
-- (or when every seat fills), instead of waiting for every seat.
Config.LobbySeconds = {
	MountainRacers = 10,
}

-- Saving and the session lock (DataService, SessionLock).
Config.Data = {
	AutosaveSeconds = 60, -- also the session-lock heartbeat
	LockStaleSeconds = 180, -- another server's lock older than this can be taken over
	LockWaitSeconds = 30, -- a joining server retries a held lock this long, then kicks
	LockRetrySeconds = 3,
	MaxReceipts = 50, -- processed purchase ids kept per player
	ShutdownSaveSeconds = 25, -- BindToClose budget
	StudioStoreSuffix = "_studio", -- Studio playtests use "PlayerData_studio", not the live store
	UseLiveStoreInStudio = false, -- true only for a deliberate migration test against the live save
}

-- The game UI kit (client/UI: chunkyButton, pill, countdown, bezel).
Config.UIKit = {
	ButtonRadius = 16,
	PopScale = 0.94, -- a pressed button shrinks to this...
	PopDownSeconds = 0.08, -- ...in this long
	PopUpSeconds = 0.12, -- and springs back in this long
	MinTap = 44, -- px: the smallest button side on a phone
	MinText = 16, -- px: the smallest text
	TouchJumpZone = { w = 120, h = 120 }, -- px: the bottom-right corner the Roblox jump button covers on a phone; a button keeps TouchJumpGap clear of it (R-0079)
	TouchJumpGap = 8, -- px
	StubReadable = 20, -- px: a ticket chip's number never shrinks below this; a longer number is shortened instead (12,450 -> 12.4K)
	CompactHeight = 500, -- px: a screen shorter than this gives a one-player game the room
	CountdownSeconds = 1, -- per number
	CountdownGoSeconds = 0.6, -- how long GO! stays
	CountdownPop = 1.5, -- each number starts this big and settles
	PillHeight = 36, -- px
	-- The arcade kit (client/UIArcade, shared/ArcadeKit; card KIT2)
	BulbSize = 6, -- px: a marquee or panel bulb
	MarqueeBulbs = 12, -- bulbs along a cabinet panel's title plate
	ChaseSeconds = 0.6, -- one lap of lit bulbs
	FlySeconds = 0.5, -- one earned-ticket stub, from the card to the counter
	FlyStagger = 0.04, -- between stubs
	FlyMax = 8, -- stubs for any one gain
	TicketsPerStub = 3, -- one stub per this many tickets earned
	HeroMinShare = 0.2, -- a surface's hero covers at least this share of its panel
	CountUpSeconds = 0.4, -- a counter counting to a new value
	SwellScale = 1.08, -- a ticket stub swells to this when tickets land (R-0060: at 1.08 it never reaches the + beside it)...
	SwellSeconds = 0.18, -- ...and settles in this long
	RaysSeconds = 1.2, -- a reveal's rays fade out over this long
	PlateHeight = 52, -- px: a cabinet panel's marquee title plate = CloseLayout.plateHeight() (the 44 px X plus 4 px above and below; was 48, X 2 px from the top)
	-- Ticket stub sizes: W x H, number size, icon size.
	Stubs = {
		hud = { w = 136, h = 44, font = 26, icon = 26 }, -- Daniel, 2026-11-03: shorter; the aura chip under it is the same size
		hudTablet = { w = 170, h = 55, font = 32, icon = 32 }, -- the same readout on a tablet: hud x Doors.TabletReadoutScale (1.25), rounded (T5, UI-05)
		title = { w = 112, h = 36, font = 22, icon = 22 },
		mini = { w = 88, h = 30, font = 18, icon = 18 },
		micro = { w = 76, h = 28, font = 18, icon = 18 }, -- a wheel cabinet's cost on a phone held sideways (R-0056: four cabinets)
		big = { w = 200, h = 72, font = 48, icon = 40 },
	},
}

-- Sizes of the menu screens that the UI review (docs/reviews/ui-review-2026-11-07.md) found below the minimums. Every control
-- here is at least Config.UIKit.MinTap on both axes and every text at least Config.UIKit.MinText; tests/specs/menulayout.spec.luau
-- asserts both from these numbers, so a later change cannot shrink them.
Config.MenuLayout = {
	BackWidth = 96, -- px: the Prizes screen's Back button (height is the title row, MinTap)
	PerkLegendToken = 26, -- px: the perk legend disc; its glyph label is floor(26 * 0.64) = 16 px, the glyph's own text size
	-- The Shop and the Goals window take the height of their content (R-0061; docs/ui/gate-panel-fixes.md, shared/WindowLayout).
	ShopStackBelow = 500, -- px: a screen narrower than this puts the Buy button under the pack's name, across the row
	ShopMaxW = 520, -- px: the Shop window's largest width
	ShopRow = 72, -- px: a pack row with Buy at the right
	ShopRowStacked = 128, -- px: a pack row with Buy under the name
	ShopRowMin = 60, -- px: the least a row shrinks to on a very short screen
	ShopBuyW = 144, -- px: Buy beside the name ("Buy R$ 150" on one line)
	ShopFooterH = 44, -- px: the footer line
	ShopMessageH = 60, -- px: the message of a restricted or unavailable shop
	-- The locked, loading and error Goals window: its width and its icon (the "wide" numbers are for a tablet or desktop).
	GoalsEmpty = { w = 420, wideW = 480, icon = 64, wideIcon = 96 },
	PerkLegendRow = 28, -- px: the legend row (the disc and the word "Perks")
	SnackRowHeight = 64, -- px: a Snack Bar row; with 8 px padding the Buy button is 48 px tall
	SnackRowPad = 8, -- px
	SnackBuyWidth = 0.32, -- of the row's inner width: 102 px on the narrowest phone
	SnackTile = 44, -- px: a snack's round art tile in the Snack Bar (its drawn icon is SnackIcon inside it)
	SnackIcon = 34, -- px
	SnackHintHeight = 40, -- px: two lines of 16 px text (the hint wraps on a phone)
	SnackHintGap = 6, -- px: under the hint
	QuestRewardColumn = 64, -- px: the Quests row's reward column ("+4 ✓", "🎟 3"), right-aligned at the row's edge
	QuestGoWidth = 80, -- px: the Quests row's Go button (the drawn pointer and the word "Go", one chunky secondary button)
	QuestStatusGap = 12, -- px: between the status column ("Done!", "1 / 2") and the reward column
	QuestStatusWidth = 60, -- px: the status label ("Done!" at 16 px is about 40 px wide)
}

-- Ticket T6 (ui-art-and-content, R-0039): How to Play tiles with the cabinet's art, lists that show whole rows, the Style chips.
-- Pure numbers read by shared/ListSnap (tests/specs/listsnap.spec.luau); Menus.openHowToPlay builds from them. Text is 16 px everywhere.
Config.HowToPlayUI = {
	Gap = 8, -- px: between tiles, and between the viewport and the More button
	Pad = 8, -- px: inside a tile
	PlateGap = 8, -- px: between the art plate and the words (row tiles); between the plate and the name (stacked tiles)
	LineGap = 4, -- px: between the name and the player count
	MoreHeight = 44, -- px: the "More games" / "Back to top" button
	NameLines = 2, -- tile names wrap to this many lines ("Mountain Racers" on a 160 px tile)
	TextSize = 16,
	Row = { tileH = 76, plate = 56, sprite = 44 }, -- phone held sideways and wide screens: art left of the words (wide tiles are 84 high)
	RowWide = { tileH = 84, plate = 56, sprite = 44 },
	Stack = { tileH = 112, plate = 52, sprite = 40 }, -- phone held upright: art above the words
	Columns = { short = 3, narrow = 2, wide = 4 },
	Window = { short = Vector2.new(520, 560), narrow = Vector2.new(520, 720), wide = Vector2.new(694, 560) }, -- widest and tallest (a window shrinks to fit its rows)
}

-- Lists that settle on a whole row (shared/ListSnap): a released scroll glides to a row top in SettleSeconds.
Config.UIKit.ListSnap = {
	SettleSeconds = 0.12,
	IdleSeconds = 0.15, -- the list must be still this long (no finger or mouse button down) before it settles
	SnackStep = 72, -- Snack Bar row (64) plus gap (8)
}

-- The HUD's menu dock (HudLayout, client/Main; card HUD1): Spin!, Customize, Emotes
-- and How to Play. A short screen gets a 2x2 icon grid under the ticket counter, a
-- narrow one an icon column, a wide one a captioned column. Nothing is scaled.
-- The earned-today bar under the ticket readout (R-0048 P4, docs/ui/progression-without-a-wall.md): as wide as the pill and the "+",
-- as tall as the readout, `gap` under it. DoorLayout.readout places it and moves the aura +N slot below it. The words
-- ("Today 45/90") are `text` px; the ticket disc beside them (the done tick once today is full) is `icon` px (LB2).
-- The bar (R-0060, docs/ui/gate-hud-fixes.md): gap is the one gap of the ticket cluster (pill to "+", pill to bar); the fill sits
-- `inset` px inside the bar with no inner track box, and the icon and words are one centred group `iconGap` apart.
Config.UIKit.PoolBar = { gap = 8, inset = 4, radius = 12, fillRadius = 8, icon = 24, iconTablet = 28, iconGap = 8, text = 20, textTablet = 26 }

Config.Hud = {
	DockOrder = { "Spin", "Customize", "Emotes", "HowToPlay" },
	NarrowWidth = 600, -- px: narrower than this (and not short) is a phone held upright
	CompactCell = 46, -- px: a compact grid cell
	CompactTop = 72, -- px: below the ticket counter (12-60)
	CompactLeft = 12,
	NarrowCell = 56, -- px: a narrow column cell
	WideSize = Vector2.new(148, 52), -- px: a wide column button
	Gap = 8,
	TouchBottomReserve = 190, -- px: kept free at the bottom of a touch screen (the thumb zone)
	MouseBottom = 12,
	ResultsSeconds = 8, -- the results card closes itself after this long
	ResultsShiftCompact = 16, -- px: the results card sits this far right of centre on a short screen (C1)
	SpinBulbs = 10, -- dashes in the Spin! ring: one per 5 earned tickets toward the Basic Wheel
}

-- The HUD doors (DoorLayout, client/Doors; docs/ui/hud-doors.md): filled sticker art with a word under it. Style, Arena and Help
-- sit in a row in the top-right corner (no Emotes door: pets only, R-0070); Gift, Goals and Spin! sit big at the bottom, inside the thumb zones. Phone =
-- landscape and portrait, Tablet = wide screens.
Config.Doors = {
	Order = { "style", "mog", "help", "gift", "goals", "spin" },
	Top = { "style", "mog", "help" }, -- the top-right row, from the corner inward
	BottomLeft = { "gift", "goals" }, -- the bottom-left column, from the bottom up: Gift, with Goals stacked above it (Daniel, 2026-11-03), at the thumbstick zone's edge
	BottomRight = { "spin" }, -- ...and Spin! at the jump zone's edge
	Kind = { spin = "primary", gift = "big", goals = "big" }, -- the other doors are top-row size
	Margin = 12, -- px from the right edge
	ReadoutBottom = 64, -- px: rows whose top is above this share the line with the ticket readout and the shop +
	LeftBound = 206, -- px: a top door never starts left of this (the ticket readout and the shop + end at 200)
	-- The word under every door (Daniel, 2026-11-03: some had one and some did not). It sits at the bottom of the door's box.
	Words = { spin = "Claw!", style = "Pets", emotes = "Emotes", gift = "Gift", goals = "Goals", mog = "Battle", help = "Help" }, -- "Battle" (Daniel, 2026-11-03): "Arena" was ambiguous
	-- The name a door shows on hover and press-and-hold, only where it says more than the word under the door (Daniel, 2026-11-03:
	-- "How to play" under "Help" and "Aura Arena" under "Battle" were noise, and the pill ran off the screen at the bottom). Empty
	-- on purpose: a door with no entry has no tooltip, and a touch hold on it still taps.
	Labels = {},
	-- Per device: hit box w x h, art box and sticker px, word box height and font (the word is the box's last line, so
	-- doors sharing an edge share a baseline); the big doors (Gift, Goals: bw x bh, bArt, bSticker, bWordH, bFont); Spin!
	-- the primary door (pw x ph, pArt, pSticker, pWordH, pFont, dash ring radius and dash size); badge px; gap and top of the
	-- top row; inset = how far Gift and Goals stay in from the left on a touch screen (the thumbstick zone; also Spin!'s
	-- fallback from the right on a window too narrow for a door column),
	-- bottomMargin = their gap above the bottom edge.
	Phone = {
		w = 56,
		h = 64,
		art = 44,
		sticker = 40,
		wordH = 18,
		font = 16,
		bw = 72,
		bh = 86,
		bArt = 62,
		bSticker = 56,
		bWordH = 20,
		bFont = 20,
		pw = 108,
		ph = 122,
		pArt = 90,
		pSticker = 56,
		pWordH = 22,
		pFont = 20,
		ringRadius = 40,
		dashW = 6,
		dashL = 12,
		tagH = 24, -- the Spin! meter tag: height, icon and text size
		tagIcon = 16,
		tagText = 16,
		badge = 24,
		gap = 8,
		top = 12, -- = the ticket readout's top (TicketPosition.Y)
		inset = 200,
		bottomMargin = 12,
	},
	Tablet = {
		w = 80,
		h = 92,
		art = 64,
		sticker = 56,
		wordH = 24,
		font = 20,
		bw = 104,
		bh = 124,
		bArt = 88,
		bSticker = 80,
		bWordH = 26,
		bFont = 26,
		pw = 150,
		ph = 164,
		pArt = 128,
		pSticker = 74,
		pWordH = 28,
		pFont = 26,
		ringRadius = 54,
		dashW = 7,
		dashL = 16,
		tagH = 28,
		tagIcon = 20,
		tagText = 20,
		badge = 28,
		gap = 12,
		top = 12,
		inset = 245, -- = the ticket cluster's right edge, so Gift and Goals start on it (R-0060)
		bottomMargin = 16,
		touchBottomMargin = 90, -- on a touch screen with the big jump button (ArcadeHud.Thumb.BigFrom): the doors' bottom is the Jump's
	},
	-- Spin!'s halo while a spin is affordable: a disc behind the wheel that grows from PulseSmall to PulseBig of the art box and fades
	-- (PulseFaint to PulseSoft transparency) and back every PulseSeconds (0.6 Hz: calm, nothing quick). Never with reduced motion.
	PulseSeconds = 1.6,
	PulseSmall = 0.9,
	PulseBig = 1.18,
	PulseFaint = 0.88,
	PulseSoft = 0.68,
	TickShare = 0.85, -- a "tick" badge's drawn check is this share of the badge across
	RingDegrees = 18, -- the 10 dashes start this far right of the top, so none sits under the wheel's pointer
	PressScale = 0.88, -- the art squashes to this when pressed...
	PressDrop = 2, -- ...and drops this many px
	HoverScale = 1.08,
	HoverTilt = -6, -- degrees
	HoldSeconds = 0.45, -- a touch held this long shows the door's name and cancels the tap
	HoverLabelSeconds = 0.3, -- a mouse resting this long shows the name
	LabelStaySeconds = 1.5, -- the name stays this long after release
	TapVolume = 0.3,
	DropSeconds = 0.18, -- doors drop in when you return to the lobby...
	DropStagger = 0.04, -- ...staggered from the corner
	DropFrom = 16, -- px above their place
	HopCooldownSeconds = 120, -- each of Gift and Goals hops (3 times, 6 px) at most this often
	TicketPosition = Vector2.new(12, 12), -- the ticket readout
	PlusSize = Vector2.new(44, 44), -- the shop "+": a gold cap as tall as the readout, docked just right of it
	PlusGap = Config.UIKit.PoolBar.gap, -- px between the readout and the +, the same gap as under the readout (R-0060)
	PlusPosition = Vector2.new(12 + Config.UIKit.Stubs.hud.w + Config.UIKit.PoolBar.gap, 12), -- = TicketPosition.X + Stubs.hud.w + PlusGap
	-- The + is drawn (two crossed bars, each with a dark outline bar behind), centred on its button by construction (R-0060: the font's
	-- "+" sat off centre). length x thickness of a white bar; the outline bar is `outline` px bigger on every side.
	PlusMark = {
		phone = { length = 22, thickness = 8, corner = 3, outline = 3, outlineCorner = 6 },
		tablet = { length = 27, thickness = 9, corner = 3, outline = 3, outlineCorner = 6 },
	},
	-- The Spin! meter tag (R-0060: "50/50" meant nothing): what is still to EARN for the Basic Wheel, or that it is ready.
	SpinTag = { Earn = "Earn %d", Ready = "Ready!", Gap = 4, Pad = 8, AboveWord = 4 },
	-- On a tablet the readout and the "+" are bigger, as the doors are (T5, UI-05, docs/ui/hud-doors.md "Declared sizes"): the readout is
	-- Stubs.hudTablet (170 x 55 = hud x 1.25), the "+" is as tall as it (55 x 55) with a 42 px plus. Phone numbers above never change.
	TabletReadoutScale = 1.25, -- the least a tablet readout grows against the phone one (spec: hudTablet is at least this)
	TabletPlusSize = Vector2.new(55, 55),
	NoticeGap = 8, -- px: a hint line or toast keeps this clear of the bottom-left column (DoorLayout.roomAbove)
	NoticeMinHeight = 36, -- px: the least a hint line is drawn (two lines of 16 px text); under it the line waits
	NoticeMinWidth = 240, -- px: the least a centred notice is drawn; narrower (a 626 px wide window beside the readout) it moves to the band right of the readout (DoorLayout.bandRight)
	ChipGap = 8, -- px: the aura +N slot under the readout (Config.Aura.Chip.Pos is the phone value of this)
	SpinOverBig = 1.3, -- Spin! is at least this much wider and taller than the Goals and Gift column on every device (it stays the main door)
	TabletOverPhone = 1.25, -- every tablet door is at least this much bigger than its phone size, each way
}

-- Analytics events (Analytics, AnalyticsEvents). Never sent from Studio.
Config.Analytics = {
	Enabled = true,
	StudioLog = false, -- print each event to the Studio output
	DebugBufferSize = 50, -- events kept for DevCommands("events")
	PlaytimeBuckets = { 20 * 60, 60 * 60, 5 * 60 * 60 }, -- seconds: under20m / under1h / under5h / 5hPlus
}

-- Live telemetry (card live-telemetry, docs/cards/live-telemetry.md). P1 is server only: the run number in MatchStarted, SessionEnd and
-- PerfPing. Every flag is OFF until Daniel turns it on. Fields are fixed words only (see AnalyticsEvents.FIELDS and TelemetryRules).
Config.Telemetry = {
	Enabled = false, -- master switch: false logs no telemetry event and sets no player attribute
	SamplePercent = 1, -- UserId % 100 < this selects a player for PerfPing (and, in P2, the perf report); the id is never logged
	DevicePercent = 1, -- P2: the share that sends the one-time device report
	ClientReports = false, -- P2: the sampled client report. Stays false until Daniel signs docs/review-policy-telemetry.md
	SampleSeconds = 60, -- least seconds between two PerfPing events for one player
	MinGapSeconds = 50, -- P2: least seconds between two client perf reports
	MaxReportsPerSession = 180, -- P2: reports the server accepts from one player in one session
	MaxKeys = 6, -- P2: keys in one report
	PingMaxMs = 2000, -- PerfPing values are clamped to 0 to this
	FpsBands = { 20, 30, 45 }, -- P2: under20 / under30 / under45 / 45plus
	MemoryBandsMb = { 700, 1200, 2000 }, -- P2: under700 / under1200 / under2000 / 2000plus
	PingBandsMs = { 80, 150, 300 }, -- under80 / under150 / under300 / 300plus
	ScreenBands = { 400, 600, 800, 1100 }, -- P2: under400 / under600 / under800 / under1100 / 1100plus
	GamesBands = { 1, 2, 5 }, -- games started in a session: g0 / g1 / g2to4 / g5plus
	-- P2: the server clamps what a client reports to these ranges and still logs it (a lie inside them cannot be told from the truth)
	FpsMin = 1,
	FpsMax = 240,
	MemMinMb = 50,
	MemMaxMb = 16000,
	SizeMin = 200, -- a screen width or height in px
	SizeMax = 8000,
	-- P2: the client counts every frame into one of these buckets (upper edges in ms; the last bucket is slower than the last edge), then the
	-- slowest LowShare of frames gives the "low" fps. FrameCapMs stands for the frames in the last bucket.
	FrameEdgesMs = { 17, 20, 25, 34, 50, 100 },
	FrameCapMs = 200,
	LowShare = 0.05,
	ViewportWaitSeconds = 10, -- the client waits this long for a real screen size before it sends its one device report (a client starts with a 1 x 1 view)
}

Config.BoardGames = {
	TurnSeconds = 30,
	TimeoutsToForfeit = 2,
	CheckersDrawMoves = 40, -- turns in a row with no capture or crowning
}

-- Studio-only bot seat (LB1, DevCommands "botseat"): a scripted opponent for solo tests of the turn-based board games.
Config.DevBot = {
	MoveSeconds = 0.8, -- the bot waits this long before each move
	Name = "Practice Bot",
	Games = { Checkers = true, FourInRow = true, Mancala = true }, -- the TurnGame games
}

-- Ticket payouts. win / forfeitWin / draw are per player. Board wins raised about 45% (R-0047, decided 2026-11-13: 7/7/9/6 to
-- 10/10/13/9) so social games earn; forfeitWin, draw and every cap are unchanged (docs/reviews/economy-board-payouts.md).
Config.Payouts = {
	Checkers = { win = 10, forfeitWin = 1, draw = 2 },
	Mancala = { win = 10, forfeitWin = 1, draw = 2 },
	FourInRow = { win = 13, forfeitWin = 2, draw = 3 },
	SpellVolley = { win = 9, forfeitWin = 1 },
	Snake = { fruitPerTicket = 2 },
	-- Paid per level cleared, so dying on level 1 pays nothing.
	BrickBuddies = { perLevel = 2 },
	SnackDrop = { pointsPerTicket = 50 },
	BasketToss = { pointsPerTicket = 3 },
	RunEscape = { pointsPerTicket = 6 },
	-- Fizz Float (R-0027, FF-1): pays through the shared arcade pool (ArcadePool.Share.FizzFloat).
	FizzFloat = { pointsPerTicket = 8 },
	-- Mole Mallet (R-0073): 1 ticket per 5 boops (a gold mole is 3), at most 50 boops count in a round; pays through the shared pool.
	MoleMallet = { boopsPerTicket = 5, maxBoops = 50 },
	-- Bottle Splash Team (R-0073, co-op): 1 ticket per wave of 8 splashes, at most 4 a round, for both players (a pair round pays through
	-- payMatch: VersusDailyCap and CoopSteps; one player alone is practice, paid from CoopPractice).
	BottleSplash = { perWave = 1, maxTickets = 4 },
	-- Tower Stack Together (R-0073, co-op): 1 ticket for each 10 floors of the shared tower, at most 6, for both players (a pair round
	-- pays through payMatch: VersusDailyCap and CoopSteps; one player alone is practice, paid from CoopPractice).
	TowerStack = { perTenFloors = 1, maxTickets = 6 },
	-- Snack Tray Tilt (R-0073): 1 ticket for each tray the pair serves (a round serves at most Config.SnackTray.MaxTrays).
	SnackTray = { perTray = 1 },
	-- By finishing place; a solo practice run pays `practice` per finish (its daily share is ArcadePool.Share).
	MountainRacers = { places = { 8, 4, 3, 1 }, practice = 1 },
	-- Tickets one player can earn in a day from matches with other players:
	-- board games, Mountain Racers races and Brick Buddies (the window starts
	-- at the first payout). Stops two colluding accounts trading wins.
	VersusDailyCap = 60,
}

-- Shared arcade pool (R-0048 P2, decided 2026-11-13; docs/reviews/progression-without-a-wall-economy.md). The solo cabinets
-- (Snake, Snack Drop, Basket Toss, Run and Escape, Mountain Racers practice, Fizz Float when it ships) draw from ONE pool of
-- `Daily` tickets per UTC day: 7 x 90 = 630 a week, the old sum of the per-game caps. Each game pays full rate for its first
-- `Share` tickets of the day, then TaperRate of the wanted amount (rounded down, at least 1 per paying play, so play never
-- pays 0 while the pool has room). Versus (VersusDailyCap) stays a separate daily cap outside the pool. Window "day" is the
-- only mode; no weekly window exists. Edit these numbers only with an economy-analyst run (tests/specs/economy.spec).
-- Co-op practice (R-0073, docs/reviews/coop-games-economy.md finding 5): one player alone in a co-op game earns the co-op tickets
-- divided by `divisor`, rounded down, from the pool key CoopPractice (Share 10). WaitSeconds is how long a lone player waits
-- for a partner before the practice round starts.
Config.Payouts.CoopPractice = { divisor = 2 }
-- WaitSeconds: how long a lone player waits before a practice round. Games: the co-op games that can be played by one player
-- (a game lists itself here when its own rules allow a lone player; Brick Buddies' paddles do not). MinInputs (pair rounds too, not only practice): valid inputs the
-- server must count from a player in a round before that player is paid (the idle-partner gate).
Config.CoopPractice = { WaitSeconds = 20, Games = { TowerStack = true, BottleSplash = true, SnackTray = true }, MinInputs = 3 }

Config.Payouts.ArcadePool = {
	Window = "day",
	Daily = 90,
	TaperRate = 0.5,
	Share = { Snake = 20, SnackDrop = 20, BasketToss = 20, RunEscape = 20, MountainRacersPractice = 10, FizzFloat = 20, MoleMallet = 20, CoopPractice = 10 },
}

-- Mastery (R-0048 P3, decided 2026-11-13; src/shared/MasteryRules, docs/cards/progression-without-a-wall.md): one uncapped
-- level track per game, filled by XP from every counted finish. It pays prestige only: badges, titles and trail milestones.
-- Never tickets, never aura, never sold, never a gameplay edge. XP is 10 a minute of match time (600 s counted at most),
-- +5 for a win, a podium place or a personal best, halved from the 6th match against the same opponent in 24 h, and a daily
-- ceiling (DailyXpFull, then DailyXpFactor of the rest, never 0) so a script cannot reach level 50 in two days.
-- Level n costs min(LevelBase + LevelStep * (n - 1), LevelMaxCost) XP (level 3 = 450 XP in all, level 50 = 27,250). The Aura
-- track is the aura title ladder read through MasteryAura; it is not stored here.
Config.Mastery = {
	Tracks = {
		"Snake",
		"SnackDrop",
		"BasketToss",
		"RunEscape",
		"MountainRacers",
		"Checkers",
		"Mancala",
		"FourInRow",
		"SpellVolley",
		"BrickBuddies",
		"FizzFloat",
		"MoleMallet",
		"BottleSplash",
		"SnackTray",
		"TowerStack",
	},
	XpPerMinute = 10,
	MaxCountedSeconds = 600,
	BonusXp = 5,
	RepeatAfter = 5,
	RepeatFactor = 0.5,
	LevelBase = 100,
	LevelStep = 50,
	LevelMaxCost = 600,
	Badges = { 3, 10, 20, 35, 50 }, -- levels in a game that earn its badge
	Titles = { { level = 10, word = "Ace" }, { level = 50, word = "Master" } }, -- "<Game> Ace", "<Game> Master": fixed developer text
	Trails = { 25, 60, 120 }, -- milestones in total levels across every game
	DailyXpFull = 1500,
	DailyXpFactor = 0.25,
	MaxXp = 100000000, -- a saved track above this is a damaged save
	MaxTitleId = 40, -- longest title id a client may send or a save may hold
	MaxTrackIdLength = 24,
	MaxSavedTracks = 24, -- tracks kept from a save, known or not: a newer build's track survives an older server
}

-- The cabinet high-score boards (server/BoardService, client/Boards). Scores
-- are celebration only: they pay no tickets.
Config.BestScores = {
	Games = { "Snake", "SnackDrop", "BasketToss", "RunEscape", "FizzFloat", "MoleMallet", "BottleSplash", "SnackTray", "TowerStack" },
	Units = {
		Snake = "fruit",
		SnackDrop = "points",
		BasketToss = "points",
		RunEscape = "points",
		FizzFloat = "points",
		MoleMallet = "points",
		BottleSplash = "waves",
		SnackTray = "trays",
		TowerStack = "floors",
	},
	TopCount = 10, -- rows kept and sent for each board
	BoardRows = 5, -- rows drawn on a cabinet board: big enough to read from where players stand
	RotateSeconds = 8, -- an untouched board flips between Today and All-time this often
	IdleSeconds = 20, -- ...once nobody has tapped its tabs for this long
	RefreshSeconds = 60, -- the all-time lists are read at most this often
	WriteGapSeconds = 6, -- at most one all-time write batch per game in this time
	BroadcastSeconds = 10, -- changed boards go to players at most this often
}

-- The score boards that hang in the world (client/Boards over the score cabinets, client/TableBoards over the air hockey
-- tables; shared/ScoreboardPlan, docs/cards/scoreboards-all.md). Client-made and only near the camera: the guis counted
-- here are on top of the venue's own (venue_guis stays 114). Nothing exists at graphics quality 3 or below.
Config.Scoreboards = {
	Range = 50, -- studs from the camera: a score cabinet farther than this has no board
	MaxStationBoards = 6, -- cabinet boards alive at once (1 gui each), nearest first
	TableRange = 60, -- studs: an air hockey table farther than this has no live board
	MaxTableBoards = 3, -- live table boards alive at once (4 guis each: one per face)
	UpdateHz = 2, -- the one loop that makes and removes boards
	MinQuality = 4, -- graphics quality level needed (Automatic counts as high)
	GameOverSeconds = 8, -- a finished match's result stays on the table board this long
}

-- A new player's one-time welcome grant, given when their profile is first
-- created (and by the dev resetProfile). 40 (R-0076, Daniel 2026-12-02): a new player reaches the
-- first Basic Claw (50) by minute 8; it stays below the Basic cost, so it is never a free spin.
Config.StartingTickets = 40

-- Repeat matches against the same opponent within 24 hours.
Config.DiminishingReturns = {
	WindowSeconds = 24 * 60 * 60,
	-- { upTo = matches already played before this one + 1, multiplier }
	Steps = {
		{ upTo = 3, multiplier = 1 },
		{ upTo = 6, multiplier = 0.5 },
		{ upTo = math.huge, multiplier = 0 },
	},
	-- Games of kind "coop" (shared/GameRegistry) use these steps for the same partner: friends cooperate, so 6 full, 4 half (R-0073).
	CoopSteps = {
		{ upTo = 6, multiplier = 1 },
		{ upTo = 10, multiplier = 0.5 },
		{ upTo = math.huge, multiplier = 0 },
	},
}

Config.SnakeCapWindowSeconds = 24 * 60 * 60

Config.Snake = {
	GridSize = 15, -- 75% of the original 20
	StartInterval = 0.16, -- seconds per step
	SpeedUpEvery = 5, -- fruit
	SpeedUpFactor = 0.9,
	MinInterval = 0.06,
}

Config.SpellVolley = {
	Width = 160,
	Height = 100,
	PaddleHeight = 20,
	PaddleInset = 8,
	PaddleSpeed = 140, -- units per second, server cap on paddle movement
	BallRadius = 2.5,
	StartSpeed = 70,
	SpeedUpPerReturn = 1.06,
	PointsToWin = 3,
	ServeDelay = 1.2,
}

Config.BrickBuddies = {
	Width = 160,
	Height = 120,
	PaddleWidth = 19.5, -- 75% of the original 26
	WideMultiplier = 1.5,
	WideSeconds = 10,
	SpecialBricksMin = 1,
	SpecialBricksMax = 2,
	PaddleY = 112,
	PaddleSpeed = 180,
	BallRadius = 2.5,
	StartSpeed = 75,
	LevelSpeedUp = 1.1,
	BrickTop = 12,
	-- { columns, rows, brick height } per level: a few big bricks first,
	-- then more and smaller ones. Levels past the end reuse the last entry.
	LevelLayouts = {
		{ 4, 2, 9 },
		{ 5, 3, 8 },
		{ 6, 4, 7 },
		{ 8, 5, 6.5 },
		{ 10, 6, 6 },
	},
	BrickFill = 0.75, -- chance each brick cell is filled from level 2 on (level 1 is full)
	LaunchDelay = 1.5,
}

-- Snack Drop: catch falling snacks, dodge bowling balls and mowers.
-- Distances are studs on the play floor (x across, z toward the camera).
Config.SnackDrop = {
	RoundSeconds = 55,
	IntroSeconds = 4, -- instruction card and countdown before the round
	HalfWidth = 18,
	HalfDepth = 11,
	StartZ = 6,
	PlayerSpeed = 16,
	DropHeight = 22,
	CatchHeight = 2.5,
	CatchRadius = 2.4,
	GroundGraceSeconds = 0.75, -- a missed snack rests on the floor this long and can still be picked up
	HazardRadius = 1.9,
	MowerRadius = 2.2,
	StunSeconds = 1.2,
	ProtectSeconds = 1.0, -- no new stun right after one ends
	SnackPoints = 10,
	GoldenPoints = 50,
	GoldenChance = 0.06,
	-- Stages: { starts at (s), snack interval (s), snack fall speed, hazard interval (s), mowers, mower speed }
	Stages = {
		{ 0, 0.85, 14, 6.0, 1, 6 },
		{ 18, 0.72, 16.1, 5.0, 1, 8 },
		{ 38, 0.58, 19.0, 4.0, 2, 10 },
	},
	HazardSpeedFactor = 2.1, -- bowling balls fall this much faster than snacks
	HazardMinOffset = 4, -- never aimed closer than this to where you stood
	HazardMaxOffset = 9,
}

-- Basket Toss: aim, hold to charge, release to shoot. A side-on court in
-- court units: x across (0..CourtWidth), y up from the floor.
Config.BasketToss = {
	RoundSeconds = 45,
	IntroSeconds = 4,
	CourtWidth = 100,
	CourtHeight = 60,
	Gravity = 60,
	MinSpeed = 50, -- launch speed at 0% power
	MaxSpeed = 90, -- launch speed at 100% power
	MinAngle = 15, -- degrees above horizontal
	MaxAngle = 70,
	MeterRiseSeconds = 1.0, -- the power meter fills in this long, then drains, and repeats
	HoopX = 84, -- centre of the rim when it isn't moving
	RimY = 32,
	RimRadius = 4.5, -- half the rim's width
	RimThickness = 0.5,
	BallRadius = 1.8,
	Bounce = 0.6, -- speed kept off the rim and backboard
	BackboardGap = 3.5, -- from the back of the rim
	BackboardBelow = 3,
	BackboardAbove = 12,
	SpotMinDistance = 28, -- throwing spots, measured from the hoop
	SpotMaxDistance = 68,
	FarDistance = 55, -- baskets from this far are worth FarPoints
	SpotMinHeight = 6, -- release height; higher spots stand on a step
	SpotMaxHeight = 12,
	Points = 2,
	FarPoints = 3,
	FireStreak = 3, -- baskets in a row to catch fire
	FireMultiplier = 2, -- while on fire, until the next miss
	-- Stages: { starts at (s), hoop sway (units), sway period (s), max wind (units/s^2) }
	-- Each stage lasts a whole number of sway periods so the hoop never jumps.
	Stages = {
		{ 0, 0, 1, 0 },
		{ 15, 5, 3.75, 0 },
		{ 30, 7, 2.5, 8 },
	},
	MaxShots = 80,
}

-- Run and Escape: an auto-running side-scroller. Units are blocks: x to the
-- right, y up, the floor at y = 0. Each round's course is built from a seed by Shared.Sim.RunEscapeGen (chunks cut from Shared.Sim.RunEscapeLevel).
Config.RunEscape = {
	RoundSeconds = 75,
	IntroSeconds = 4,
	TickRate = 60, -- the run is simulated in fixed ticks
	RunSpeed = 8,
	SlowSpeed = 5, -- holding left
	FastSpeed = 10.5, -- holding right
	Gravity = 40,
	HoldGravity = 22, -- while jump is held on the way up, for a higher jump
	JumpSpeed = 15,
	JumpHoldSeconds = 0.3,
	CoyoteSeconds = 0.08, -- can still jump just after running off an edge
	JumpBufferSeconds = 0.1, -- a jump pressed just before landing still counts
	Width = 0.8,
	Height = 1.6,
	StunSeconds = 1,
	Knockback = 1.5,
	SafeSeconds = 1.5, -- after a stun ends, bots can't stun you again for this long
	RespawnSafeSeconds = 1,
	FireCooldown = 0.45,
	ShotSpeed = 24,
	ShotSeconds = 0.7,
	FallY = -4, -- below this you've fallen into a pit
	TokenPoints = { 1, 2, 3, 4 }, -- bronze, silver, gold, rainbow
	BonusPerSecond = 1, -- for each whole second left at the exit doors
	MaxEvents = 4000,
	-- Each round's course is built from a seed (Sim/RunEscapeGen).
	Gen = {
		-- A level has MinChunks..MaxChunks chunks, start and exit included.
		MinChunks = 9,
		MaxChunks = 11,
		TierAt = { 1, 1, 2, 2, 2, 3, 3, 3, 3 }, -- difficulty tier of the 1st, 2nd... chunk after the start
		MaxRetries = 8,
		DoorMin = 360, -- the exit doors' distance: about 45-56 s at the default run speed
		DoorMax = 450,
		TokenPointsMin = 60, -- a level's tokens are worth this much at most/least (the hand-made course: 84)
		TokenPointsMax = 90,
		ReachMargin = 0.85, -- reachable() uses this share of a jump's distance
		HeightMargin = 0.9, -- ...and this share of its height
	},
}

-- Fizz Float (R-0027, FF-1): a one-seat cabinet. Shake a soda can, pop off in a bubble, hold to float, steer and land on snack plates.
-- Units are world pixels of a 450 x 270 field (y down, 3 px = one art pixel), simulated in fixed ticks by Shared.Sim.FizzFloat, which
-- the client predicts and the server replays from the match seed (inputs are { tick, bits }: 1 = shake/hold, 2 = left, 4 = right).
Config.FizzFloat = {
	Launches = 3,
	IntroSeconds = 4, -- the shell's 3, 2, 1, Go over this long
	TickRate = 60,
	ShakeSeconds = 3, -- a shake phase ends by itself after this long
	StopGapSeconds = 0.7, -- ...or this long after the last tap, once at least one tap counted
	FlightMaxSeconds = 12,
	ScoreSeconds = 1.5, -- the pause after a landing, before the next can
	PowerPerTap = 0.05, -- charge added by one counted tap (20 taps fill the tube)
	MaxTapsPerSecond = 7, -- counted taps in any one second; the rest add nothing
	BubbleSeconds = 1.6, -- air in the bubble (hold spends it)
	BounceBubbleSeconds = 0.6, -- air in the small bubble a jelly pad gives
	MaxBounces = 2, -- jelly pad bounces in one launch
	FloatArmSeconds = 0.3, -- after launch the bubble ignores the key, so tapping through the launch cannot pop it
	PlateValues = { 5, 5, 10, 20, 30, 50 }, -- left to right; a plate pays once a run
	FullTableBonus = 10, -- when all three launches land on a plate
	MaxEvents = 600,
	-- The world.
	WorldW = 450,
	WorldH = 270,
	GroundY = 237, -- top of the counter
	StartX = 36, -- where each can stands
	PlateX = { 96, 156, 216, 318, 366, 414 },
	PlateY = { 237, 237, 201, 237, 162, 111 }, -- the counter, or a shelf
	PlateHalf = 18, -- half the width of the landing area of a plate (12 art pixels)
	PlateRise = 12, -- how far above its base the plate is landed on
	PadX = { 261, 366 }, -- jelly pads (the counter)
	PadHalf = 18,
	PadRise = 15,
	JitterPlate = 18, -- the seed moves each plate by up to this many px left or right (whole art pixels); big enough that a recorded run does not solve other seeds
	JitterPad = 21,
	WallMargin = 6,
	CeilingY = 75, -- the highest the can may rise (its base): the top 36 px of the field hold the rack and the tube
	-- The physics.
	Gravity = 500,
	SpeedMin = 40, -- launch speed with no charge
	SpeedMax = 420, -- launch speed with a full tube
	LaunchAngle = 65, -- degrees above the horizon
	Lift = 0.9, -- share of gravity the bubble takes away
	MaxFallInBubble = 60, -- the bubble never falls faster than this
	Steer = 320, -- sideways acceleration while steering in a bubble
	Drag = 1.2, -- per second, sideways, in a bubble
	BounceSpeed = 230,
}

-- Bottle Splash Team (R-0073): two players at squirters, two belts of bottles. Blue bottles are player 1's, orange are player 2's, gold
-- bottles need both players within GoldWindow seconds. A splash is 1 toward the wave, a double is 2; a wave is WaveSplashes; a round is
-- Waves waves or RoundSeconds. A miss costs nothing. The client sends { id, t } (t is round time); the server judges every tap itself.
-- Belt times are seconds: a bottle spawns at the belt's start and crosses in BeltSeconds.
-- Snack Tray Tilt (R-0073, docs/cards/game-snack-tray-tilt.md): co-op tilting. Units are cells of an 8 x 8 tray. Accel is cells a second
-- squared at full tilt and Drag the share of speed lost a second, so a snack tops out near Accel / Drag. Response is how much each snack
-- answers the tilt (donut, cookie, gummy). A snack within PullRadius of its own hole is drawn in gently (Pull) and drops in when it is
-- within FitRadius and slower than FitSpeed. It is lost beyond EdgeFall cells past an edge. A tray puts points Margin cells from the edge,
-- MinSep apart, a snack MinTravel from its own hole. Bot is the practice helper (it looks Every seconds; Gain, Cruise and Dead shape
-- its push). MaxTrays caps a round; IdleEndSeconds and MaxSeconds end a parked or endless round.
Config.SnackTray = {
	Size = 8,
	Snacks = 3,
	Lives = 3,
	Step = 1 / 30,
	SendEvery = 1 / 15,
	IntroSeconds = 3,
	Accel = 7,
	Drag = 1.1,
	Response = { 1.0, 0.8, 1.2 },
	Pull = 5,
	PullRadius = 1.1,
	FitRadius = 0.7,
	FitSpeed = 3.5,
	EdgeFall = 0.25,
	Margin = 1.2,
	MinSep = 1.8,
	MinTravel = 2.4,
	MaxTrays = 20,
	IdleEndSeconds = 45,
	MaxSeconds = 600,
	Bot = { Every = 0.3, Gain = 1.5, Cruise = 2.5, Dead = 0.5 },
}

Config.BottleSplash = {
	RoundSeconds = 90,
	IntroSeconds = 4, -- the shell's 3, 2, 1, Go over this long
	Waves = 4,
	WaveSplashes = 8,
	BeltSeconds = 5.0,
	FirstAt = 0.8, -- the first bottle spawns this far into the round
	LaneGap = 1.8, -- seconds between two bottles on one belt, each jittered by JitterLow..JitterHigh
	JitterLow = 0.9,
	JitterHigh = 1.2,
	GoldChance = 0.2,
	EdgeSlack = 0.02, -- a bottle can be tapped from this far along the belt (share of its length) to this far from the end
	GoldWindow = 0.5, -- seconds between the two taps of a double
	LagSlack = 0.2, -- the server judges the window this much wider than the screen, for lag
	MinTapGap = 0.07, -- the server drops a tap closer than this to the player's last accepted one
	MaxTaps = 300, -- accepted taps from one player in a round
	TimeSlack = 0.5, -- a tap may be stamped this far ahead of the server clock
	PastSlack = 1.0, -- and this far behind it
	GraceSeconds = 0.3,
	LastSeconds = 5, -- the water bar blinks in the last seconds
	Segments = 18, -- segments of the water bar (5 s each)
	Visible = 5, -- bottles on a belt at once on a wide field
}

-- Tower Stack Together (R-0073): two players take turns (1, 2, 1) to drop a swinging block on one tower. The round runs in ticks (TickRate
-- a second); the client sends the tick of a drop and the server accepts it from PastTicks behind to SlackTicks ahead of its own clock, on that
-- player's turn only. Units are across the field (the middle is 0): a block is BlockW wide and swings Amp either side of the middle. A drop
-- within PerfectUnits of the top block's middle is perfect (the gauge falls PerfectDown steps, the block grows back GrowBack, up to BlockW);
-- more than GoodFrac of a block out raises the gauge one step for each StepFrac more (at most MaxUp); the overhang is chopped (never under
-- MinW). The tower settles to within Drift of the middle. A block beside the tower, or a gauge of Gauge steps, topples it. There is no timer:
-- IdleSeconds is only the least wait before a stuck round ends (nobody is blamed).
Config.TowerStack = {
	TickRate = 30,
	IntroSeconds = 4, -- the shell's 3, 2, 1, Go over this long
	FirstTicks = 15, -- the first block enters this far into the round
	NextTicks = 12, -- a block enters this long after the last drop
	MaxRoundSeconds = 600,
	IdleSeconds = 45,
	ToppleSeconds = 1.0, -- the topple shows this long before the card
	MaxFloors = 60, -- 6 tickets; the round ends here
	Gauge = 12,
	PerfectDown = 3,
	PerfectUnits = 4,
	GrowBack = 8,
	BlockW = 40,
	MinW = 24,
	Amp = 48,
	Drift = 10,
	GoodFrac = 0.3,
	StepFrac = 0.25,
	MaxUp = 4,
	RampSeconds = 0.6, -- a new block eases up to full speed over this long
	Omega0 = 1.6, -- radians a second of the first block
	OmegaStep = 0.05,
	OmegaMax = 3.2,
	SlackTicks = 15, -- a drop may be stamped this far ahead of the server clock
	PastTicks = 30, -- and this far behind it
	MaxDrops = 120, -- accepted drops from one player in a round
}

-- Mole Mallet (R-0073): a one-seat cabinet. Nine holes in a 3 x 3 grid; moles (1 boop), gold moles (3) and sleepy cats (end the combo,
-- no points lost) rise from the round seed. The client plays the round with Shared.Sim.MoleMallet and reports each tap as { t, hole };
-- the server replays the taps against the same schedule and pays for the score it computes itself. Times are seconds into the round.
Config.MoleMallet = {
	RoundSeconds = 45,
	IntroSeconds = 4, -- the shell's 3, 2, 1, Go over this long
	Holes = 9,
	FirstAt = 0.8, -- the first mole rises this far into the round
	StartGap = 1.0, -- seconds between two risers at the start (and EndGap at the end; the gap shrinks in a straight line), each jittered by JitterLow..JitterHigh
	EndGap = 0.45,
	JitterLow = 0.85,
	JitterHigh = 1.15,
	StartUp = 1.5, -- seconds a riser stays up at the start (EndUp at the end)
	EndUp = 0.8,
	RestSeconds = 0.25, -- a hole is empty this long between two risers
	RiseSeconds = 0.2, -- the rise and the sink on the screen (looks only)
	GoldenChance = 0.08,
	CatChance = 0.12,
	MolePoints = 1,
	GoldenPoints = 3,
	ComboEvery = 3, -- the combo number steps up every this many boops in a row
	MinTapGap = 0.07, -- the server drops a tap closer than this to the last accepted one (about 14 taps a second)
	MaxTaps = 400, -- accepted taps in a round (a fast hand makes about 200)
	MaxBatch = 100, -- entries read from one message
	TimeSlack = 1.0, -- a tap may be stamped this far ahead of the server clock
	GraceSeconds = 0.5, -- extra round time replayed for taps still in flight when the round ends
	LastSeconds = 5, -- the time bar blinks in the last seconds
	Segments = 15, -- segments of the time bar (3 s each)
}

-- Mountain Racers: a downhill car race. Distances are track units: d along
-- the road from the start, x across it (0 is the middle). Each race's track
-- is built from a seed by Shared.Sim.RacerTrackGen; Shared.Sim.RacerTrack is
-- the hand-made fallback.
Config.MountainRacers = {
	IntroSeconds = 4, -- 3-2-1-GO
	TimeLimitSeconds = 100, -- racers still on the road then don't finish
	TickRate = 60,
	BaseSpeed = 40,
	MaxSpeed = 65,
	RampDistance = 2000, -- speed rises from Base to Max over this distance
	SpeedEase = 40, -- units/s^2 toward the target speed
	SteerSpeed = 18,
	SteerAccel = 90, -- how fast steering reaches full sideways speed
	AirSteer = 0.4, -- share of steering while airborne
	CarHalfWidth = 1.2,
	CarHalfLength = 2,
	CrashSeconds = 1.8,
	CrashSafeSeconds = 1, -- no second crash right after recovering
	RecoverSpeedShare = 0.5, -- of BaseSpeed, when a crash ends
	BoostMultiplier = 1.3,
	BoostSeconds = 2,
	BumpHopSeconds = 0.35,
	BumpSpeedShare = 0.85, -- speed kept over a bump
	RampAirSeconds = 0.9,
	MaxEvents = 4000,
	-- Each race's track is built from a seed (Sim/RacerTrackGen).
	Gen = {
		TargetSeconds = 70, -- a clean run takes this long (the road is as long as that needs)
		EasyDistance = 600, -- only the easy kinds before this distance
		StartGap = 200, -- clear road before the first row
		FinishStraight = 260, -- clear road, two boost strips and a rock before the line
		MinRowGap = 90, -- rows of obstacles are at least this far apart
		RowGapExtra = 40, -- up to this much more
		PassMargin = 1.0, -- free road beyond the car's width in every row
		Weights = {
			easy = { rock_single = 3, rock_pair = 2, log_gap = 3, bump_row = 2, boost_edge = 2 },
			hard = { rock_pair = 1, log_gap = 1, log_two_gaps = 3, narrow_pass = 2, slalom = 2, ramp_log = 2, boost_between = 2, bump_row = 1, boost_edge = 1 },
		},
	},
}

-- How big worn hats and back items are (WearScale). Head and torso sizes are the
-- default R15 avatar's, in studs.
Config.Wear = {
	DefaultHeadWidth = 1.2,
	DefaultTorsoHeight = 1.6,
	BodyMin = 0.5, -- a wearer's head or torso is clamped to this range of the default
	BodyMax = 3,
	HatFootprint = 1.4, -- a hat is brought up to this many head widths wide...
	HatHeight = 1.5, -- ...but never taller than this many
	HatFitMin = 0.6, -- the readability boost stays between these
	HatFitMax = 1.6,
	BackLongest = 1.7, -- a back item is brought up to this many studs on its longest side
	BackFitMax = 1.4,
	BackMaxLongest = 2.25, -- a back item longer than this many studs is scaled DOWN to it (1.41 torso heights; the audit limit is BackLongest * BackFitMax / DefaultTorsoHeight = 1.49)
	BackFitMin = 0.5, -- the shrink never goes below this
	BackSaneLongest = 8, -- a longest side above this many studs is a bad measurement or asset (a stray part): the item stays at 1 and the audit names it
	PrimitiveHat = Vector3.new(1.7, 0.9, 1.7), -- fallback shapes, before WearScale
	PrimitiveBack = Vector3.new(1.4, 1.6, 0.5),
	RefitDelay = 0.15, -- seconds to wait after a scale change before re-fitting
}

-- How a following pet moves (PetMotion). A pet model can pick a style with the
-- attribute PetStyle and float higher with PetHover (studs). Angles in radians,
-- speeds in studs per second, relative to the player's facing.
Config.PetMotion = {
	DefaultStyle = "Float",
	Home = Vector3.new(3, 1, 2), -- where the pet hovers, relative to the player's root part
	MaxHover = 3, -- the most a model's PetHover attribute can lift it (studs)
	PositionResponsiveness = 18, -- how tightly the pet's physics follows the anchor
	OrientationResponsiveness = 45, -- high enough that quick wiggles and nods show
	MaxStep = 0.1, -- longest frame the motion integrates in one go (seconds)
	LeanResponse = 7, -- how fast the pet's lean and trail catch up (per second)
	Hop = { Stiffness = 140, Damping = 9 }, -- the springy bounce after the player jumps
	IdleSpeed = 2, -- under this many studs per second the player counts as idle
	TrickEvery = { min = 3, max = 6 }, -- seconds between idle tricks
	-- Cute idle tricks a pet plays now and then while its player stands still.
	-- Each style lists the tricks it uses; a pet model can pick its own with the
	-- attribute PetTricks (names separated by commas).
	Tricks = {
		Wiggle = { dur = 1.3, roll = 0.4, hz = 3.5 }, -- a happy shake
		Twirl = { dur = 1.1, hop = 0.35 }, -- one full spin with a little lift
		Hop = { dur = 1.2, height = 0.55, hops = 2 }, -- two quick hops
		Nod = { dur = 1.4, pitch = 0.3, nods = 2 }, -- a "yes" nod
		Nuzzle = { dur = 2.2, toward = 1.3, bob = 0.12 }, -- floats over to its player and back
		Flip = { dur = 1.0, hop = 0.5 }, -- a forward flip, for the bolder pets
		Orbit = { dur = 1.8, radius = 0.9 }, -- a quick lap around its spot, for the bolder pets
	},
	Styles = {
		-- A slow bob and sway, leaning into the player's movement.
		Float = {
			bobAmp = 0.22,
			bobHz = 0.55,
			swayRoll = 0.07,
			swayRollHz = 0.4,
			swayYaw = 0.12,
			swayYawHz = 0.3,
			driftRadius = 0,
			driftHz = 0,
			leanPerSpeed = 0.012,
			leanMax = 0.25,
			rollPerSpeed = 0.01,
			rollMax = 0.2,
			trailPerSpeed = 0.03,
			trailMax = 0.7,
			tricks = { "Wiggle", "Nod" },
			hopImpulse = 3,
		},
		-- A hoppy pet: quicker, bigger bobs and a bigger hop.
		Bounce = {
			bobAmp = 0.38,
			bobHz = 1.15,
			swayRoll = 0.1,
			swayRollHz = 1.1,
			swayYaw = 0.08,
			swayYawHz = 0.6,
			driftRadius = 0,
			driftHz = 0,
			leanPerSpeed = 0.014,
			leanMax = 0.3,
			rollPerSpeed = 0.012,
			rollMax = 0.25,
			trailPerSpeed = 0.02,
			trailMax = 0.5,
			tricks = { "Hop", "Twirl" },
			hopImpulse = 6,
		},
		-- A lazy drift in a small circle, like a jellyfish or a cloud.
		Glide = {
			bobAmp = 0.3,
			bobHz = 0.35,
			swayRoll = 0.05,
			swayRollHz = 0.25,
			swayYaw = 0.2,
			swayYawHz = 0.2,
			driftRadius = 0.4,
			driftHz = 0.18,
			leanPerSpeed = 0.01,
			leanMax = 0.2,
			rollPerSpeed = 0.008,
			rollMax = 0.15,
			trailPerSpeed = 0.04,
			trailMax = 0.9,
			tricks = { "Nuzzle", "Twirl" },
			hopImpulse = 2,
		},
	},
}

-- Particle effects on cosmetics (CosmeticFx): the most an emitter may emit per
-- second by rarity (Common none, Rare a gentle sparkle, Epic subtle, Legendary an
-- aura) and the longest a particle may live. One emitter per item, no lights.
Config.CosmeticFx = {
	MaxRate = { Common = 0, Rare = 3, Epic = 5, Legendary = 10 },
	MaxLifetime = 4,
}

-- Cosmetic perks (PerkRules, server/PerkService; card cosmetic-perks). A pet, hat or back item may carry
-- one perk (`perk` on its Catalog entry, a key of Kinds). Value is flat per kind and the same at every
-- rarity; a kind counts once however many worn items carry it. Perks work only in the `contexts` a kind
-- lists and never in NeverContexts (anything against a person, any mog or tournament, any race). They
-- never change a score, a payout, a wheel's odds or a match. `enabled = false` kinds are designed but wait
-- for their card or for a feature that doesn't exist yet (emoteSlot needs a favourites bar, which the Emotes
-- menu doesn't have; outfitSlot, photoPlus and djRequest need their features); items for them stay untagged.
Config.Perks = {
	ToastSeconds = 4, -- the first-equip toast, once per kind per session
	WalkCap = 0.06, -- the most a walk perk may add (a share of walk and sprint speed)
	NeverContexts = { "versus", "coop", "race", "mog", "tournament", "off" },
	Contexts = { "hub", "seated", "solo", "game", "versus", "coop", "race", "mog", "tournament", "off" },
	-- Words no perk copy may use (trends brief: nothing new, limited, timed or power-flavoured).
	BannedWords = { "new", "limited", "last chance", "power", "boost", "lose", "expires", "timer" },
	-- Shown in this order in the rack.
	Order = { "walk", "arcadeBonus", "questSwap", "friendFinder", "emoteSlot", "outfitSlot", "fastReveal", "photoPlus", "giftShield", "djRequest" },
	-- Why a worn perk is paused, by the player's context.
	OffReasons = {
		seated = "Off while seated",
		game = "Off in games",
		versus = "Off against players",
		coop = "Off against players",
		race = "Off in races",
		mog = "Off in aura battles",
		tournament = "Off in tournaments",
		off = "Off",
	},
	-- value: walk is a share of speed; fastReveal is the share of the reveal time that stays; the rest are counts.
	-- short is the hold label and the rack line; line is the reveal line; toast is the first-equip toast (<= 6 words).
	Kinds = {
		walk = {
			enabled = true,
			contexts = { "hub" },
			value = 0.06,
			icon = "footprints",
			short = "Walk faster",
			line = "Walk faster in the lobby",
			toast = "Walk faster in the lobby",
		},
		arcadeBonus = {
			enabled = false,
			contexts = { "solo" },
			value = 1,
			icon = "ticket",
			short = "+1 solo ticket",
			line = "+1 ticket per solo run",
			toast = "+1 ticket per solo run",
		},
		questSwap = {
			enabled = false,
			contexts = { "hub" },
			value = 1,
			icon = "swap",
			short = "+1 quest swap",
			line = "+1 quest swap a day",
			toast = "+1 quest swap a day",
		},
		friendFinder = {
			enabled = true,
			contexts = { "hub" },
			value = 1,
			icon = "pin",
			short = "Find friends",
			line = "Friends show at the edge",
			toast = "Friends show at the edge",
		},
		emoteSlot = {
			enabled = false,
			contexts = { "hub" },
			value = 1,
			icon = "emote",
			short = "+1 emote slot",
			line = "One more favourite emote",
			toast = "One more favourite emote",
		},
		outfitSlot = {
			enabled = false,
			contexts = { "hub" },
			value = 1,
			icon = "hanger",
			short = "+1 outfit slot",
			line = "One more saved outfit",
			toast = "One more saved outfit",
		},
		fastReveal = {
			enabled = true,
			contexts = { "hub" },
			value = 0.6,
			icon = "bolt",
			short = "Quicker reveals",
			line = "Prize reveals play quicker",
			toast = "Prize reveals play quicker",
		},
		photoPlus = {
			enabled = false,
			contexts = { "hub" },
			value = 1,
			icon = "frame",
			short = "+1 photo frame",
			line = "One more photo frame",
			toast = "One more photo frame",
		},
		giftShield = {
			enabled = false,
			contexts = { "hub" },
			value = 1,
			icon = "shield",
			short = "Gift streak shield",
			line = "A missed day keeps your streak",
			toast = "A missed day keeps your streak",
		},
		djRequest = {
			enabled = false,
			contexts = { "hub" },
			value = 1,
			icon = "note",
			short = "+1 song request",
			line = "One more song request a day",
			toast = "One more song request a day",
		},
	},
	-- Friend pins (friendFinder): friends only, in the hub, drawn at the screen edge.
	FriendPins = { Max = 6, EdgeMargin = 28, Size = 28, TouchBottom = 190 },
}

Config.Rarities = { "Common", "Rare", "Epic", "Legendary" }

-- The rarity colours are the palette's semantic group (docs/venue-palette.md, "UI"): fixed meanings that never paint a
-- surface; checked for contrast on the UI panel in tests/specs/venuepalette.spec.luau.
Config.RarityColors = {
	Common = Palette.Semantic.Common,
	Rare = Palette.Semantic.Rare,
	Epic = Palette.Semantic.Epic,
	Legendary = Palette.Semantic.Legendary,
}

-- The prize tiles' shimmer in the spin menu (card wheel-prize-shimmer, R-0051; shared/PrizeShimmer, client/PrizeShimmerDriver).
-- Flash-safe by rule: at most MaxFlashesPerSecond (3) peaks a second per tile (ring breath, ring glint and each star count
-- one each), ring and stars only, a rise from rest to peak of at least RampMin of a cycle, and a spec asserts it (prizeshimmer).
-- Per tier: period (seconds a cycle), peak (ring breath towards cream, 0..RingPeakCap), glint (0 none, else the glint band's
-- strength, 0..RingPeakCap), width (half the band, as a share of the gradient), stars (offsets in cycles), starPeak (alpha),
-- glintColor (the band and the stars' tint; the ring breath goes to Cream).
-- phaseShift (optional, cycles: offsets all of a tier's tiles so tiers do not peak together).
-- starScale (optional, default 1, at most StarScaleCap): the tier's stars are this much bigger than StarSize says (Common, card 310: its star was faint at 15 fps).
Config.PrizeShimmer = {
	MaxFlashesPerSecond = 3,
	ShippedCeiling = 2.5, -- the shipped tiers keep this margin under the 3
	TickHz = 30,
	MaxAnimated = 64, -- most tiles the driver animates at once: the wide list is 12 row chips and about 16 face chips a cabinet (the spin screen's are paused)
	RampMin = 0.25, -- rest to peak takes at least this share of a cycle
	RingPeakCap = 0.6,
	StarPeakCap = 0.8,
	StrokeBright = 0.7, -- the animated ring's base brightness, above any breath or glint so a gradient can only dim it
	Cream = Color3.fromRGB(255, 246, 222),
	StarSize = { Min = 8, Max = 14, Share = 0.34 }, -- a star's px: Share of the disc, between Min and Max
	StarScaleCap = 1.5, -- a tier's starScale never goes over this (a star stays a glint, not a patch)
	StarRadius = 0.8, -- of the disc's radius, from the centre
	StarAngles = { 45, 225 }, -- degrees clockwise from the top
	PollSeconds = 1, -- how often the driver re-reads reduced motion
	-- "Visible" as the spec measures it (PrizeShimmer.visibility): the tile's lead twinkle (its first star) sampled at SampleHz
	-- frames a second, the rate the playtest rig films at. Every tier must clear these floors.
	Visible = {
		SampleHz = 15,
		MinAlpha = 0.2, -- a star counts as visible on screen at or above this alpha
		MinAmplitude = 0.35, -- peak minus rest of the lead twinkle
		MinShare = 0.25, -- share of the time the lead twinkle is visible
		MinRunFrames = 6, -- longest unbroken run of visible frames (at 15 fps: 0.4 s)
		MaxStepShare = 0.35, -- most a frame may move, as a share of the amplitude: a fade, never a pop
	},
	Tiers = {
		-- R-0051 (verifier 2026-11-18): the ring alone was not visible on Common and Rare, so each now carries one faint star (a
		-- lower peak and a slower cycle than Epic and Legendary, so rarer is still stronger) and a stronger ring breath. The four periods
		-- (4.8, 3.6, 2.4, 1.8) are all multiples of 1.2 s, so the whole venue's pattern repeats every 14.4 s and the spec sees all of it;
		-- phaseShift (cycles, optional, default 0) offsets a tier's tiles together so the tiers' peaks do not line up (spec S4).
		Common = {
			period = 4.8,
			phaseShift = 1 / 12,
			peak = 0.20,
			glint = 0,
			width = 0,
			stars = { 0.5 },
			starPeak = 0.5, -- card 310 (verifier 2026-11-18): 0.40 at the base size was faint at 15 fps; a little under Rare's 0.55, a bigger star
			starScale = 1.25,
			glintColor = Color3.fromRGB(255, 246, 222),
		},
		Rare = {
			period = 3.6,
			phaseShift = 1 / 12,
			peak = 0.30,
			glint = 0.45,
			width = 0.09,
			stars = { 0.5 },
			starPeak = 0.55,
			glintColor = Color3.fromRGB(226, 242, 255),
		},
		Epic = { period = 2.4, peak = 0.45, glint = 0.55, width = 0.12, stars = { 0.5 }, starPeak = 0.7, glintColor = Color3.fromRGB(238, 228, 255) },
		Legendary = {
			period = 1.8,
			peak = 0.6,
			glint = 0.6,
			width = 0.15,
			stars = { 1 / 3, 2 / 3 },
			starPeak = 0.8,
			glintColor = Color3.fromRGB(255, 240, 190),
		},
	},
}

Config.DuplicateRefunds = {
	Common = 5,
	Rare = 15,
	Epic = 40,
	Legendary = 100,
}

-- The spin menu's wheel drawing (WheelArt).
Config.WheelArt = {
	Segments = 8,
	Turns = 5, -- full turns before it stops
	SliversPerWedge = 12, -- radial slivers that fill one wedge
	RimThickness = 12, -- pixels
	HubNameMinWheel = 260, -- px: the wheel name shows in the hub only on a wheel this wide
	MiniSlivers = 3, -- slivers per wedge on a small wheel (UI.wheelArt), so a card's wheel stays under 40 instances
	SmallWheel = 200, -- px: a wheel under this draws MiniSlivers and square rim bulbs
	-- A wheel's tier changes only its rim and bulbs, never its wedges.
	Tiers = {
		basic = { bulbs = 8, rim = "chrome" },
		epic = { bulbs = 12, rim = "pink" },
		super = { bulbs = 16, rim = "double" },
	},
}

-- The prize wheel menu's spin and reveal (client/WheelMenu, shared/WheelArt; card wheel-engaging). The stop is
-- computed: it sits inside the rolled rarity's arc, at least EdgeDegrees from a higher arc, and the last
-- QuietDegrees of travel cross only that rarity or lower ones (no near miss). Speed only falls after the wind-up.
-- The claw reveal (R-0074, slice A): the times of the claw's steps in seconds, at perk factor 1 (client/ClawArt draws them,
-- shared/ClawReveal holds the timeline). The claw always grabs and lifts: no step is longer for a rarer prize, and the Legendary extra
-- starts only after the capsule shows its colour. Grid units are 1/200 of the claw box.
Config.ClawReveal = {
	MoveSeconds = 0.6,
	DropSeconds = 0.55, -- the claw going down onto the capsule (a step of the claw, never a capsule falling)
	GrabSeconds = 0.3,
	LiftSeconds = 0.65,
	CarrySeconds = 0.35,
	CrackSeconds = 0.35,
	PopSeconds = 0.45,
	AnticipationSeconds = 0.12, -- the first part of the crack: the capsule squashes before it opens
	LightDelaySeconds = 0.1, -- the capsule starts to light this long after the lift starts (1.55 s from the start)
	LightSeconds = 0.4,
	LegendaryExtraSeconds = 1.6, -- gold rays and sparks between the crack and the pop
	SkipAfterSeconds = 1.0, -- the Skip button shows from here
	HoldSeconds = 0.8, -- reduced motion: one still frame this long, then the card
	MaxSeconds = 5.0, -- claw steps plus RevealGuardSeconds, at perk factor 1, for Common, Rare and Epic
	LegendaryMaxSeconds = 6.5,
	MaxFlashesPerSecond = 3,
	FlashSeconds = 0.3, -- one pulse (fade in, fade out)
	FlashMinGap = 0.34,
	FlashPulses = { Common = 1, Rare = 1, Epic = 2, Legendary = 3 },
	FlashPeak = { Common = 0.28, Rare = 0.34, Epic = 0.4, Legendary = 0.45 }, -- peak alpha: never above 0.5, never white
	PileCapsules = 12,
	PileRows = { 3, 4, 5 }, -- capsules in each row, top row first
	PileRowY = { 113, 134, 155 }, -- grid units
	PileSpacing = 29,
	CapsuleSize = 28, -- grid units
	MaxConfetti = 15, -- pieces in the pool (the burst of Config.WheelSpin.Burst is capped to keep the box under MaxInstances)
	MaxInstances = 220, -- the claw box at its busiest
	Grid = 200,
	RestHubY = 52,
	RailY = 30,
	GrabDepth = 22, -- the hub stops this far above the capsule centre
	CarryY = 92, -- where the lit capsule is shown (grid units)
	PetY = 96,
	ProngOpen = 34, -- degrees
	ProngClosed = 4,
	ProngRest = 12,
	PartLift = 18, -- the dome rises, the base sinks (grid units)
	PartSink = 12,
	RayCount = 10,
	RayTurnDegrees = 24, -- a second
	-- Names of client/Sfx (R-0080): the claw's own clips. Pop stays the Collect clip.
	Sounds = { Grab = "ClawGrab", Motor = "ClawMotor", Crack = "CapsuleCrack", Pop = "Collect", Epic = "RewardBig", Legendary = "LegendaryStinger" },
	-- The volume of each cue (all at or under Config.Sound.BaseVolume). The motor is the quiet bed of the claw.
	Volumes = { Motor = 0.35, Grab = 0.5, Crack = 0.5, Pop = 0.5, Epic = 0.55, Legendary = 0.6 },
	MotorFadeSeconds = 0.15, -- Skip or close stops the motor within this long
	GrabSoundDelay = 0.13, -- the grab clip starts this long (at perk factor 1) into the grab step, when the prongs meet
}

-- Sound (R-0080, client/Sfx, shared/SoundMix, shared/ResultSounds): one volume ceiling, a small pitch change on repeats, three
-- SoundGroups for the settings panel (R-0083), the Results sounds and the pet and close sounds. Every volume is at or under BaseVolume.
Config.Sound = {
	BaseVolume = 0.6,
	MinGap = 0.05, -- the same sound is not replayed faster than this
	PitchJitter = 0.06, -- a sound with no caller pitch plays at 1 plus or minus this
	RiseStep = 0.02, -- `opts.rise`: each quick repeat is this much higher
	RiseMaxSteps = 10,
	RiseResetSeconds = 0.8, -- a pause this long starts the rise again at 1
	Groups = { Music = 1, Sfx = 1, Ambience = 1 }, -- the default volume of each SoundGroup (the player's own setting is R-0083)
	StandIns = {}, -- name -> existing Sfx name, for a sound that has no id yet (WinJingle and LoseSting have ids since 2026-12-01)
	Results = { WinVolume = 0.5, LoseVolume = 0.35, TickVolume = 0.25, TickEvery = 3, CatchVolume = 0.5 },
	EquipVolume = 0.5,
	CloseVolume = 0.5, -- UI.closeButton and a pet take-off (UiBack)
	TapVolume = 0.4, -- UiTap: a choice in a menu
}

Config.WheelSpin = {
	SpinSeconds = 3.2, -- the spin itself (the quicker-reveal perk shortens it)
	Pegs = 24, -- pegs on the rim; a tick and a flapper kick for each one the pointer passes
	EdgeDegrees = 4,
	WedgeDegrees = 22, -- the classic wheel: every rarity's arc is cut into wedges of about this size (Daniel 2026-11-02)
	ChipMinDegrees = 14, -- a wedge narrower than this carries no prize on the wheel (the strip beside it shows it)
	RevealGuardSeconds = 0.5, -- the reveal's buttons ignore taps this long
	Burst = { Common = 8, Rare = 16, Epic = 28, Legendary = 40 }, -- pieces of the reveal burst, by rarity
	MessageSeconds = 3, -- a notice in the title plate stays this long
}

-- Limits on remotes a client fires (server/RemoteGuard; security audit M1 and M2, cards 6bf58e and dea276).
-- A bucket starts full, holds Burst calls and refills PerSecond calls each second. A call with no token left is dropped.
Config.RemoteGuard = {
	MatchInput = { PerSecond = 30, Burst = 120 }, -- reliable inputs: a turn, a samples batch (4 to 10 a second), a forfeit. The burst covers a 10 s network stall, when queued messages arrive together
	ArcadeInput = { PerSecond = 70, Burst = 90 }, -- live paddle input: the client sends 30 a second (GameShell.ArcadeSendHz); the bucket also holds a sender at 60 frames a second (LB4)
	Equip = { PerSecond = 4, Burst = 8 }, -- Equip toggles an item and rebuilds it on the character: a tap, not a stream
	EquipAnalytics = { PerSecond = 0.1, Burst = 3 }, -- the equip events a player can log: 3 at once, then one every 10 s (the custom-event budget is shared)
	MaxPayloadValues = 1200, -- a MatchInput or ArcadeInput table holds at most this many values in all, nested ones too
	MaxPayloadDepth = 4, -- and nests at most this deep
	PetMilestoneClaim = { PerSecond = 1, Burst = 4 }, -- PetMilestoneClaim (R-0084): one tap a goal; 4 goals can be ready at once, so the burst is 4. Calls over it get no answer
	PityTarget = { PerSecond = 2, Burst = 4 }, -- SetPityTarget (fair-claws): a tap in the picker, not a stream; calls over it get no answer
	TelemetryReport = { PerSecond = 0.2, Burst = 4 }, -- a sampled client sends 1 report a minute (live telemetry P2); this cheap bucket runs after the flag and sample checks and before the shape checks
}

-- The game shell (client/GameShell, shared/GameLayout, shared/LeaveConfirm; card games-ui-overhaul, slice GS0).
Config.GameShell = {
	ConfirmSeconds = 3, -- Leave, once tapped, waits this long for a second tap (D4: two taps)
	ConfirmGuard = 0.4, -- a second tap sooner than this is ignored: a double tap is not a confirm
	UrgentSeconds = 5, -- the turn ring goes red and ticks in the last seconds of your own turn
	MaxFlashHz = 3, -- nothing on a game screen blinks faster (WCAG 2.3.1)
	ArcadeSendHz = 30, -- live arcade input (ctx.sendArcade) goes out at most this often; the server allows more (RemoteGuard.ArcadeInput)
	TurnBulbs = 10, -- bulbs in a turn ring
	TrailDots = 8, -- pooled trail dots per ball
	PanelRadius = 16, -- the tablet's cabinet panel
	DimTransparency = 0.3, -- the card of the side that is not on turn
	HintLift = 0.4, -- the board games' hint text is Muted lifted this far towards Text: Muted alone reads 4.3:1 (4.5:1 is the minimum)
	-- The sizes the layout is drawn for (GameLayout); any other screen scales the whole panel to fit, between these limits.
	Design = { short = Vector2.new(750, 323), narrow = Vector2.new(401, 720), wide = Vector2.new(1375, 974) },
	MinScale = 0.5,
	MaxScale = 1.25,
	IntroHoldSeconds = 1.2, -- the plate or card with no countdown holds this long
	FlashSeconds = 0.9, -- a flash word (Point!, Faster!) stays this long
}

-- The retro arcade screens (card arcade-hud-juice, requirement R-0033; docs/ui/arcade-hud-juice.md): one art pixel (AP) is 3 px,
-- every position and size is a multiple of it. One text size for every game and device. Presentation only: no payout reads these.
Config.ArcadeHud = {
	AP = 3,
	Bar = 39, -- a strip is 13 AP tall
	Key = 33, -- the Leave keycap, drawn 33 x 33
	KeyHit = 45, -- its invisible hit area (grows to MinTap on screen when the stage is scaled down)
	-- The arcade's Leave key (R-0041, UI-40): a 42 px keycap drawn from rectangles in its own 48 x 48 corner tab (3 px margin on every side).
	-- `Key` stays 33: the board games' table and the tournament chip's height still read it.
	LeaveKey = 42,
	LeaveTab = 48,
	ChipH = 33, -- the tournament chip's slot height, and the clear above a grown field (3 + ChipH + ChipFieldGap)
	-- Words on the status icons (R-0041, UI-38) and the bands of the phone upright (UI-37): every size is a multiple of 3 px.
	WordW = 18, -- px one letter of a word takes at TextSize (6 art pixels, like a digit)
	WordGap = 6, -- between a stat's word and its number
	WallDim = 0.60, -- Brick Buddies' wall outside the field is dimmed by this much Void (UI-39): the field is the brightest thing
	PadKey = { W = 111, H = 84 }, -- a pad that names itself (BLAST, JUMP, LEFT, RIGHT, MOVE): icon over word; beside the field on the phone sideways
	Band = {
		PlateH = 54, -- the title plate of a marquee: 3 px rules above and below, the title in cream
		CellW = 117, -- a how-to cell (the intro card's picture and its word)
		CellH = 60,
		CellGap = 9,
		KeyW = 240, -- a thumb key in the deck is at most this wide (it fills the half of the screen on the phone upright: 180)
		KeyH = 102,
		MeterH = 96, -- Basket Toss's wide POWER meter plate
		SegW = 24, -- one of its segments
		SegH = 30,
		PlaqueH = 120, -- Bagel Tennis's scoreboard plaque in the deck
		Edge = 9, -- the room a band panel keeps from the screen's edge and from the next panel
		PurposeMin = 0.40, -- the share of marquee plus deck that carries controls or how-to content on the phone upright
	},
	-- The drawn keycaps (palette names mixed toward Void or Paper): the pad is teal, Leave is red; light and dark are the bevel.
	KeyColors = {
		pad = {
			up = { "Cyan", "Void", 0.62 },
			hover = { "Cyan", "Void", 0.55 },
			down = { "Cyan", "Void", 0.72 },
			light = { "Cyan", "Paper", 0.4 },
			dark = { "Cyan", "Void", 0.8 },
		},
		leave = {
			up = { "Red", "Void", 0.22 },
			hover = { "Red", "Void", 0.14 },
			down = { "Red", "Void", 0.38 },
			light = { "Red", "Paper", 0.45 },
			dark = { "Red", "Void", 0.62 },
		},
	},
	ChipMinW = 90, -- the tournament chip's slot in the top strip: narrower than this and no chip shows while the game is open
	ChipMaxW = 156,
	ChipFieldGap = 30, -- the chip stays this far from the field: Basket Toss's rim hangs 26 px out of its field
	-- The grown layouts (card arcade-polish-fieldsize; shared/ArcadeLayout, docs/ui/arcade-hud-juice.md section 9). Presentation only.
	Tall = { W = 1032, H = 1317, Ratio = 1.12 }, -- the portrait tablet's design (1375 less the 58 px top bar), and how much taller than wide a wide screen is upright
	PadRow = 66, -- a pad row under the field: the pad (60) and 6 px
	Edge = 3, -- the bevel that rims a field is drawn this far outside it: the field keeps this clear of the screen's edge
	BandMin = 60, -- a marquee or deck is drawn only where the room above or below the field is this tall or more
	ScreenShareMin = 0.85, -- Daniel, 2026-11-07: the lit game screen is at least this share of the view (the game's ScreenGui) on every device
	FieldFillMin = 0.85, -- and the play field spans at least this share of the screen's shorter side, where the game allows (shared/ArcadeLayout.fieldFill) -- (the allow-list of the cells under it, each with Daniel's decision, is ALLOW in tests/specs/arcadelayout.spec.luau)
	SnakeWall = { BlockPx = 12, PerPx = 300 }, -- Snake's wall: one block of BlockPx per PerPx of field (rounded, at least one); Snake and ArcadeLayout.grow both read it
	Gap = 9, -- between elements in a strip, and the least gap between any two elements
	Inset = 6, -- a strip's padding
	TextY = 9, -- icons and digits start this far below a strip's top
	PadW = 105, -- every move or action pad is one keycap size
	PadH = 60,
	PadInset = 6,
	-- The engine's touch thumbstick (LB2, card 6af5dc0e, studio run 2: 74 x 74 at 29,230 on 750 x 381 and 148 x 148 at 58,788 on 1375 x 1032),
	-- measured from the safe area's left and bottom edges: it is drawn 2 x as big on a screen whose shorter side is BigFrom px or more. No
	-- pad, and no word on a pad, lies inside it or inside the Margin around it (shared/ArcadeLayout.keepOut). It is a control of its own.
	Thumb = { Left = 29, Bottom = 19, Size = 74, Margin = 9, BigFrom = 700 },
	-- The engine's touch jump button, measured in studio (launch LS5 finding 2): from the safe area's right and bottom edges, 70 px on a
	-- phone and 120 px on a screen at or over Thumb.BigFrom. It is hidden while a player sits in a game, but it is a control of its own
	-- (a pad must not lie in it or in the Margin round it; shared/ArcadeLayout.jumpKeepOut).
	Jump = { Size = 70, Right = 25, Bottom = 20, BigSize = 120, BigRight = 50, BigBottom = 90, Margin = 9 },
	MaxDigits = 3, -- a stat shows at most 3 characters, no leading zeros
	TextSize = 24, -- the one text size (Arcade font, 21 px glyph) of every word on an arcade screen
	TextShadow = 3, -- the hard shadow of a word or digit
	IntroW = 360,
	IntroH = 198,
	Pictos = 3, -- up to 3 pictograms on an intro card, 8 words in all
	RingBulbs = 12, -- the turn ring: a square frame of square bulbs
	RingRedAt = 3, -- the last bulbs turn red and stay steady
	PopSteps = 6, -- pop digits rise in this many steps
	PopRise = 27, -- px a pop digit rises
	PopSeconds = 0.6,
	WordSeconds = 1.0, -- a starburst callout stays this long
	NudgePx = 3, -- the field shifts this far on a hit and settles
	NudgeSeconds = 0.12,
	IntroBulbHz = 1.25, -- the intro card's bulbs chase at this rate (under MaxFlashHz)
	StageBudget = 600, -- the most instances one stage may make (a checkered tile loses its alternate cells beyond this)
	GuiImageBudget = 700, -- the most ImageLabel and ImageButton instances the whole Game gui holds (stage plus HUD, pads, field); studio measured 654 at most (card 6af5dc86)
	PressDrop = 6, -- a pressed keycap's face drops 2 AP
	-- The board games' table (card ui-board-games-arcade-family, R-0040; shared/TableLayout, client/TableShell; mockup
	-- docs/ui/ui-board-games-arcade-family.html). A wooden table rim round a felt, the lit board in the middle, the same keys, ring and
	-- text size as the arcade. Every number is a multiple of 3 unless it comes from the engine.
	Table = {
		Rim = 6, -- the wood rim: 3 Brown outside, 3 Peach inside; the felt starts here
		Lip = 3, -- the board's Peach lip and, outside it, its Void shadow (3 px each)
		BevelBig = 6, -- the bevel of a board this wide or wider (BevelBigFrom) or of a Checkers cell 100 px or wider
		BevelBigFrom = 600,
		BevelSmall = 3,
		Ring = 51, -- the turn ring's size
		TextGap = 12, -- between a text and the board
		CharW = 14, -- px an Arcade character takes at TextSize (the audit's text-fit rule)
		LineH = 24, -- one line of text
		Pad = { short = 12, narrow = 12, wide = 24, tall = 24 }, -- the side columns' inset from the safe area's edge
		StripH = 39, -- the top strip of an upright table (one Bar)
		GroupTop = 57, -- the upright column starts below the strip
		PlaqueH = 60, -- the game's name plaque, drawn only where this much and a gap are spare
		LeaveWordW = 72, -- the word LEAVE (5 characters, 70 px) under or beside the key
		LeaveKeyX = 51, -- a landscape table's Leave key sits this far left of the pad: centred over the right-aligned word
		VsW = 168, -- the opponent's name box (13 characters)
		TurnW = 168, -- the turn words' box in a column layout
		HintW = 600, -- the hint's width on the upright tablet; the board's width elsewhere
		LandLow = 525, -- the tablet's low left text (the opponent's name) and one-line hint sit here: mid-height, above the notch
		DoneY = 507, -- Checkers' Done pad on the tablet held sideways
		MancalaHint = 420,
		-- The engine's own touch controls (Roblox draws a thumbstick bottom left, jump and sprint bottom right). Measured from the
		-- review's 1375x1032 shots; the table is notched round them 9 px wider (Gap) and the upright phone keeps a band of art only.
		NotchLeft = { w = 219, h = 219 },
		NotchRight = { w = 209, h = 270 },
		ZoneLeft = { w = 210, h = 210 },
		ZoneRight = { w = 200, h = 260 },
		PhoneBottomBand = 150, -- the upright phone: thumbstick 150x150 and jump 130x150 (assumed until Studio measures)
		PhoneZoneRight = 130,
		TabletBottomBand = 210,
		ArtMin = 60, -- a free gap this wide and tall is filled with a table prop
		ArtMaxEmpty = 150, -- no square larger than this is empty of art (a free gap counts as filled)
		-- The board sizes (w, h in px) per device: the mockup's numbers, all multiples of 3. Four in a Row on the tablet held sideways is
		-- 0.79 of the height, the most the notches allow (declared in the mockup as data-min-fill). Mancala there is a 2:1 board.
		Boards = {
			Checkers = { short = { 288, 288 }, narrow = { 384, 384 }, wide = { 912, 912 }, tall = { 888, 888 } },
			FourInRow = { short = { 336, 288 }, narrow = { 378, 324 }, wide = { 903, 774 }, tall = { 882, 756 } },
			Mancala = { short = { 512, 288 }, narrow = { 384, 264 }, wide = { 1176, 588 }, tall = { 1008, 720 } },
		},
		SecondsSize = 18, -- the seconds in the ring are drawn this size ("18s")
	},
	-- Streak and combo display (Daniel, 2026-11-04: only the games that suit it). `Tiers` are the streak lengths at which the
	-- flame plate flashes and ComboUp plays; a miss after `BreakAt` or more in a row plays ComboBreak once.
	Streak = {
		Games = { Snake = true, SnackDrop = true, BasketToss = true, RunEscape = true, BrickBuddies = true, MoleMallet = true },
		ShowFrom = 2, -- the flame shows from this streak
		Tiers = { 3, 5, 8, 12, 20 },
		BreakAt = 3,
	},
	-- The near-miss word each game may show (CLOSE!, WHOOSH!...) and the named sound of its scoring event.
	Events = {
		Snake = { near = "CLOSE!", score = "Crunch" },
		SnackDrop = { near = "WHOOSH!", score = "Collect" },
		BasketToss = { near = "SO CLOSE!", score = "Point" },
		RunEscape = { near = "PHEW!", score = "Collect" },
		MountainRacers = { near = "ALMOST!", score = "Collect" },
		BrickBuddies = { near = "SAVED!", score = "BrickPop" },
		SpellVolley = { near = "SMASH!", score = "PaddleHit" },
		FizzFloat = { near = "BOING!", score = "Collect" },
		MoleMallet = { near = "CLOSE!", score = "Collect" },
		BottleSplash = { near = "CLOSE!", score = "Collect" },
		TowerStack = { near = "CLOSE!", score = "Collect" },
		SnackTray = { near = "CLOSE!", score = "Collect" },
	},
	-- Feel of the juice on the three client-replay games (card arcade-replay-2d). Presentation only: none of these is read by a sim,
	-- a server module or a payout, and `replaycontract` does not hash this table.
	Tuning = {
		Snake = {
			ChainSteps = 14, -- a fruit eaten within this many steps of the last one keeps the chain going
			SqueezeSeconds = 3, -- the least time between two "close" words for squeezing past the body
		},
		RunEscape = {
			PhewGap = 1.0, -- blocks: sliding under a crusher or over a bot with less than this to spare is a close call
			PhewSeconds = 1.5, -- the least time between two "phew" words
			BlinkStep = 5, -- the safe runner's blink toggles this many times a second (2.5 Hz, under the flash limit)
			CoinFrameHz = 5, -- the coin turns and the rainbow token changes colour this many times a second
			CullMargin = 3, -- blocks beyond the window's edges that are still placed each frame
		},
		-- The two 3D games (card arcade-replay-3d). Billboard sprites step 1x, 2x, 3x of their art pixels (shared/Billboard).
		MountainRacers = {
			NearMargin = 1.4, -- track units: clearing a rock or a log by less than this is a close call
			NearSeconds = 1.2, -- the least time between two "almost" words
			TrackAhead = 360, -- units of road kept as parts ahead of the car (the rest of the mountain is built as the car comes)
			TrackBehind = 60, -- and behind it
			RenderDepth = 190, -- units ahead of the car that a rock, post or banner sprite is placed
			TreeDepth = 130, -- units ahead that a pine is placed
			DimDepth = 70, -- a pine farther than this is the dim sprite
			HorizonShare = 0.3, -- the horizon's height in the field, as a share of it
			MaxScale = 3, -- the biggest sprite step
			CarShow = 3, -- a car sprite is sized as a car this many half-widths wide (3 = 3.6 units): the cars read at a glance
			PineShow = 6, -- a pine sprite is sized as a tree this many units wide
			SpeedLines = 8, -- lines streaking in while boosting (none under reduced motion)
		},
		SnackDrop = {
			WhooshMargin = 1.6, -- world units: a ball landing or a mower passing this much outside its stun radius is a close call
			WhooshSeconds = 1.5, -- the least time between two "whoosh" words
			Pitch = 52, -- the fixed camera's pitch down, degrees (the old camera was 44.5; steeper makes the floor fill more of the view)
			Fov = 48,
			MaxScale = 3,
			BlinkStep = 5, -- a snack resting on the floor blinks this many times a second (2.5 Hz, under the flash limit)
			FitMargin = 6, -- px kept clear round the arena in its view
			PadGap = 9, -- px between the move keycap and the arena
		},
	},
	-- The sounds this ticket names; until Daniel approves a library id they play the existing sound in `fallback`.
	NewSounds = {
		ComboUp = "LevelUp",
		ComboBreak = "Denied",
		NearMiss = "WallBounce",
		Swish = "Point",
		Boost = "Collect",
		Fanfare = "LevelUp",
	},
}

-- The prize wheel in the lobby turns when anyone in the server spins (at most
-- once per MinSeconds); it never shows who spun or what they won.
Config.VenueWheel = {
	MinSeconds = 20, -- the hero claw dips at most this often
	CelebrateSeconds = 5, -- gold flash and winner sign after a Legendary win
}

-- The claws of the Prize Hall (R-0074, slice C; shared/ClawHallPlan, server/ClawHallBuild, client/VenueWheel). The hero claw on the dais
-- dips and lifts a capsule when anyone plays (no name, no prize) and flashes gold with the winner's name after a Legendary win.
Config.VenueClaw = {
	Version = 1, -- the PrizeCorner's ClawVersion attribute: bumped when the build changes
	DipSeconds = 2.4, -- one dip: down, grab, lift
	DipDepth = 4.0, -- studs the head goes down
	DownShare = 0.4, -- of the dip: going down
	HoldShare = 0.1, -- of the dip: closing on the capsule
	GoldPulses = 3, -- gold flashes of the hero after a Legendary win (at most MaxFlashHz a second)
	MaxFlashHz = 3,
	PromptReach = 12, -- studs: how far from a claw its prompt shows
}

-- The prize showcase beside the Prize Hall wheel (shared/WheelShowcase, server/WheelShowcaseService): four pedestals,
-- one real prize per rarity, swapped every RotateSeconds when nobody is near, turning for players within TurnRadius.
Config.WheelShowcase = {
	RotateSeconds = 600,
	QuietRadius = 30, -- studs: a swap waits until nobody is this close to the dais
	TurnRadius = 60, -- studs: the prizes turn only for a player this near (and never under reduced motion)
	TurnDegreesPerSecond = 20,
	MaxModelParts = 6, -- a prize with more parts than this is skipped
	PreferKind = "Pet",
	-- Prizes left off the pedestals until their meshes are confirmed to load for players: in Studio the Claw Crab and Gumball Snail
	-- meshes did not render (2026-11-02), which would leave an empty pedestal.
	Skip = { ClawCrab = true, GumballSnail = true },
	ModelHeight = 2.7, -- studs: a prize is scaled to fit this tall and ModelWidth wide
	ModelWidth = 2.9,
	TickSeconds = 5, -- how often the server checks whether a swap is due
}

-- Wheel odds are percentages per rarity. A wheel can only be spun while every
-- rarity it gives odds to has at least one prize (WheelRules.available).
Config.Wheels = {
	{
		id = "Basic",
		name = "Basic Claw",
		cost = 50,
		odds = { Common = 70, Rare = 25, Epic = 4.5, Legendary = 0.5 },
	},
	{
		id = "Epic",
		name = "Epic Claw",
		cost = 100,
		odds = { Common = 40, Rare = 40, Epic = 17, Legendary = 3 },
	},
	{
		id = "SuperEpic",
		name = "Super Epic Claw",
		cost = 250,
		odds = { Common = 10, Rare = 40, Epic = 38, Legendary = 12 },
	},
}

-- The current season. Its items are catalog entries with
-- season = Config.Season.id. Change both when a season rotates. There is no
-- seasonal wheel until A3c brings it back as a ticket wheel.
-- cost is in tickets. 150 sits between the Epic and Super Epic wheels
-- (docs/reviews/season-wheel-price-economy.md). Daniel must confirm the price.
Config.Season = {
	id = "Season1",
	name = "Season 1 Claw",
	cost = 150,
	odds = { Common = 40, Rare = 35, Epic = 20, Legendary = 5 },
	-- The season is closed until Daniel decides where its cabinet stands. WheelRules.find returns the season wheel only when
	-- this is true, so a client cannot fire SpinWheel with the season id before the season opens.
	Open = false,
}

-- Toasts (R-0079, docs/ui/readable-text.md): the pure rules are in shared/ToastQueue. Text is never under UIKit.MinText.
Config.Toast = {
	MaxWidth = 520, -- px
	WidthFraction = 0.8, -- of the screen width (ToastQueue.width, used by Doors.toastRect)
	BaseSeconds = 3, -- a toast stays this long...
	FreeChars = 40, -- ...plus PerCharSeconds for each character above this many
	PerCharSeconds = 0.05,
	MaxWaiting = 2, -- toasts that wait for the one showing; a third drops the oldest
	MaxLines = 4, -- at the smallest text size; a 120 character toast on a narrow phone needs 4
	PadY = 8,
	Heights = { 40, 56, 72, 80 }, -- px: the box takes the smallest of these that holds its lines; 80 is the banner cap
	MaxTextSize = 20,
	Em = 0.55, -- a character's width in text sizes (a wide estimate, as WheelLayout.Goal)
	FadeSeconds = 0.12, -- out, then in, when a queued toast takes the spot
	UrgentFadeSeconds = 0.08,
	Radius = 12,
	PadX = 8, -- px: the side padding of the box and the gap round the icon
	IconSize = 28, -- px
	BoxTransparency = 0.02, -- nearly solid: a world sign must not show through
	MaxLines20 = 3, -- lines at the 20 px size before the text drops to the smallest size
	Unbounded = 10000, -- px: a height with no limit, for measuring text
	Stroke = 2,
}

-- The Pet Book (the old Style menu; card pet-book, R-0070, docs/ui/pet-book.md; rules in shared/PetBook, layout in StyleMenuLayout).
-- Every number and word of the book that is not a palette token or the window family's own. The total of pets is never here: it is read
-- from the Catalog. The source words are the only place the book says where a pet comes from; a pet with no current source shows "?",
-- never "limited" or a date. T8 (claw machine) changes `wheels` to the claw word by this one key.
Config.PetBook = {
	PillWidth = 176, -- px: the count pill in the title row (star, "148 of 148", ticket cell, 12 px padding a side); right-aligned beside the Hide aura chip
	CardHeight = 136, -- px: 4 + art 76 + name 32 + aura row 20 + 4; the same for an owned card and a dark one
	CompactCardHeight = 112, -- px: 4 + art 52 + name 32 + aura row 20 + 4; on a short screen (phone held sideways) so 2 whole rows show at 750x323
	CompactArtSize = 52, -- px: the art on a compact card
	Gap = 8, -- px between cards (and between rows)
	Overscan = 1, -- rows above and below the view whose icons load
	BuildBatch = 30, -- cards built a frame, the visible rows first
	EquipTimeout = 3, -- seconds a card waits for the profile push after a tap before it shows its old state again
	IconBudgetPhone = 25, -- icon ids set when the book opens on a phone held sideways, at most
	InstancesPerCard = 12, -- a card has at most this many instances (placeholder, status mark and all)
	ArtSize = 76, -- px
	NameHeight = 32, -- px: two lines of 16
	FadeHeight = 24, -- px: the soft fade over the bottom edge of the grid while there is more to scroll
	NamePad = 2, -- px: the name's side padding on a card, so a long name keeps two lines at 16 px (R-0079)
	RateHeight = 20, -- px
	GemSize = 22, -- px: the rarity shape on the art's top-left corner
	SourceMarkSize = 28, -- px
	TagSeconds = 2, -- the source tag stays this long after a tap on a dark card
	ShakePx = 4, -- the soft knock of a dark card
	ShakeSeconds = 0.26,
	NoVolume = 0.4, -- the dark card's WallBounce is soft (a harsh buzz is wrong for a child tapping a gap)
	NewRingSeconds = 1.2, -- the white ring on a pet won this session pulses twice in this long, then stays
	DimPending = 0.18, -- a card waiting for the push shows at 82 percent (this much transparent)
	RateFormat = "%.1f/min", -- "1.2/min": one decimal and a unit
	EmptyLine = "No pets yet", -- an empty Mine (a fixture profile): one line and the Wheels button
	EmptyButton = "Claws",
	SlotLift = 0.18, -- how far a dark card's face is lifted from the card violet towards white, so the Ink shape reads at 3:1
	SourceWords = { wheels = "Prize claws", starter = "Free pet", unknown = "?" }, -- the season word is Config.Season.name
	-- Milestones (card pet-book-milestones, R-0084; numbers from docs/reviews/pet-book-milestones-economy.md): one-time ticket goals by
	-- distinct pets owned, claimed with a button per goal in the book (shared/PetMilestones, server/PetMilestoneService). Ids are stable
	-- and never reused: a changed threshold keeps its id, so a claimed goal stays claimed. Every `pets` value stays at least 10 under the
	-- Pet Book total (148); no goal at the full count. 390 tickets in all, once a profile.
	Milestones = {
		{ id = "m10", pets = 10, tickets = 30 },
		{ id = "m25", pets = 25, tickets = 60 },
		{ id = "m50", pets = 50, tickets = 100 },
		{ id = "m100", pets = 100, tickets = 200 },
	},
	MilestoneWords = { claim = "Claim", refusedFew = "Need more pets", refusedBusy = "Try again" }, -- the only words the goal rack adds
	MilestoneToast = "+%d", -- the reward toast; the ticket icon carries the unit
	ClaimTimeout = 3, -- seconds a pending Claim waits for the server's answer before it is ready again (with "Try again")
	RefusedSeconds = 2, -- the refusal tag stays this long over its stub
	StampSeconds = 0.25, -- the medallion's stamp into the tick
	FlightSeconds = 0.6, -- each claimed ticket's flight to the HUD ticket corner
	FlightStagger = 0.08,
	FlightCount = 3,
	FlightSize = 24, -- px
	FlightTarget = { x = 40, y = 22 }, -- px from the top-left of the safe area: the HUD ticket readout's icon
	ToastSeconds = 1.6,
	PendingTransparency = 0.18, -- a pending stub shows at 82 percent (the same as DimPending)
	RackWidth = 108, -- px: the goal rack's column beside the cards (phone held sideways and tablet)
	StubHeight = 52, -- px: a stub on a phone (half a compact card row: 52 + 8 + 52 = 112)
	TagTilt = -4, -- degrees: the refusal tag
}

-- Wins announced to the whole server. Only Legendary: Epic wins are common
-- enough that announcing them would advertise a paid random item. A rarity in
-- this list is announced only from a claw that gives it at most
-- Config.AnnounceMaxOdds percent (WheelRules.shouldAnnounce), and a pick-meter
-- prize is never announced (card fair-claws, R-0048).
Config.AnnounceRarities = { Legendary = true }

-- Percent: the highest odds of a rarity at which a win of it is still announced. 3 keeps the Basic (0.5) and Epic (3) claws and
-- stops the Super Epic (12) and season (5) claws. The Epic claw sits exactly on the limit: a spec row pins it.
Config.AnnounceMaxOdds = 3

-- The pick meter (card fair-claws, R-0048 criterion 3; numbers from docs/reviews/fair-claws-economy.md, Daniel 2026-12-02). A player
-- picks one Legendary pet they do not own. Each ticket spent on a ticket claw adds PointsPerTicket points and each counted finished
-- game adds PlayPoints, at most PlayDailyCap a UTC day. The claw play that brings the points to MeterSize gives the pick, at the normal
-- price; the rest stays. Rules in shared/PityRules; the word "pity" never shows to a player. No Robux product adds points.
Config.Pity = {
	MeterSize = 4000,
	PointsPerTicket = 1,
	PlayPoints = 10,
	PlayDailyCap = 60,
	TargetRarity = "Legendary",
	PickGapSeconds = 1, -- seconds between two SetPityTarget calls
	MaxTargetId = 64, -- characters: a longer item id is refused unread
	NoticeGapSeconds = 3, -- a refused pick sends at most one toast in this long
	PausedAttribute = "PityPaused", -- a player attribute, true on a temporary profile: the meter shows Copy.Paused
	-- The meter on screen (docs/ui/fair-claws.md). px.
	UI = {
		CapsuleW = 280, -- the meter in the window header (phone held sideways, tablet)
		CapsuleMinW = 220, -- narrower than this, the meter is a block above the claws instead (phone held upright)
		CapsuleH = 44,
		Disc = 36,
		ButtonW = 88,
		BarH = 24,
		HeaderGap = 16, -- the meter keeps this far from the title tab and from the Plus
		BlockH = 68,
		BlockGap = 12, -- between the block and the first claw
		BlockHWide = 76, -- the block on a tablet or desktop, with its larger Pick / Change button
		ButtonWWide = 112,
		ButtonHWide = 52,
		CardGapWide = 12, -- between the claw cards side by side on a tablet (4 x 225 + 3 x 12 = 936)
		CardShortH = 202, -- a claw card on a phone held sideways (docs/ui/fair-claws.md, number 2)
		MeterPadY = 3, -- above and below inside the block and the odds list's card: room for a two-line state line
		LineH = 20, -- the state line with a pet's name (one line, cut with "...")
		LineTwoH = 34, -- the state line with a sentence: it wraps to two lines of 16 px on a phone held upright
		LuckH = 40, -- the claw card's luck line: two lines of 16 px
		StickerH = 36, -- the luck sticker on a phone held sideways: two lines of 16 px on the cabinet art
		DimOdds = 0.5, -- text transparency of the rarity rows while this play gives the pick
		CardMeterH = 76, -- the meter card on top of the Prizes & odds list
		TileW = 94,
		TileH = 100,
		TileArt = 52,
		TopRow = 44,
		ClearW = 104,
		CountW = 64,
		WaitSeconds = 3, -- a pick waits this long for the profile push before it shows the old state again
		FillSeconds = 0.5,
	},
	-- Every word a player reads about the meter. %s numbers come from this table and Config.Wheels at run time.
	Copy = {
		Luck = "About %s tickets for a Legendary by luck alone",
		RuleRows = {
			"Pick a Legendary pet.",
			"Each ticket you spend on a claw adds %s point.",
			"Each finished game adds %s points, up to %s a day.",
			"The play that reaches %s points gives your pick. Before that, the odds above apply.",
		},
		ThisPlay = "This play: %s 100%%.",
		OddsLater = "The odds below apply from the next play.", -- under the 100% line on the Prizes & odds list
		LuckShort = "About\n%s", -- the claw card on a phone held sideways: a sticker on the cabinet art (text budget)
		ThisPlayShort = "This play\n100%", -- shown as it is (no :format), so one percent sign
		Pick = "Pick",
		Change = "Change",
		Clear = "Clear",
		PickerTitle = "Pick a pet",
		YourPick = "Your pick",
		NoPick = "No pick yet",
		PickLine = "Pick a Legendary pet.",
		FullLine = "Meter full. Pick a Legendary pet.",
		AllFound = "All Legendary pets found.",
		Paused = "Meter paused.",
		RefusedPet = "Pick another pet.",
		RefusedWait = "Try again in a moment.",
		Bar = "%s / %s",
	},
}

-- Odds in each wheel's "Prizes & odds" list are rounded to this many decimal
-- places below their first non-zero digit (Roblox's paid-random-items rule
-- asks for at least 4), e.g. 4.375% and 0.0625%.
Config.OddsPlaces = 4

-- R-0066: the launch switch for aura battles. false hides every way into a battle (the HUD door, the Challenge button, the
-- regulars' battle prompt, the tournament sign-up, the battle quest goal, the battle hints and the How to play page). The
-- server refuses every remote and entry function that starts or accepts a battle. All battle code stays; set true to bring
-- battles back. The aura score, the aura chip and the pet's passive aura do not depend on it.
Config.AuraBattles = {
	Live = false,
}

-- Aura battles (MogService, MogFlow; the match rules are Config.AuraClash). The challenge flow, the cartoon cannon, the warp and
-- the cutscene lengths.
Config.Mog = {
	MoveSeconds = 1.5, -- every move animation is cut to this length, free or paid
	MaxClones = 6, -- stunt doubles alive at once, across the whole server
	-- Challenges (MogFlow). Every mog is opt-in each time.
	ChallengeSeconds = 15, -- how long a challenge waits for an answer
	DeclineCooldownSeconds = 600, -- after a decline, that pair can't challenge again
	TimeoutCooldownSeconds = 60, -- after no answer, that pair waits this long
	ChallengeGapSeconds = 4, -- least gap between two challenges from one player (any target)
	MaxChallengesPerWindow = 5, -- challenges one player may send per window
	ChallengeWindowSeconds = 60,
	FriendsOnly = true, -- casual challenges go to friends until an age signal exists (docs/review-policy-mog.md, finding 4)
	StudioSkipsFriendsOnly = true, -- so two test clients can play each other in Studio
	MaxBlockedIds = 500, -- block-list entries a client may report
	FriendCacheSeconds = 300, -- how long a friend check is remembered
	ChallengeCallGapSeconds = 1, -- least gap between two challenge calls from one player
	BlockedGapSeconds = 0.2, -- least gap between two block-list reports
	-- Reveal and cartoon launch.
	CannonLoadSeconds = 0.6, -- the stunt double sits in the cannon this long
	CloneSeconds = 0.9, -- then flies this long before it pops into confetti
	CannonSpeed = 140, -- studs per second, straight up
	CannonSideSpeed = 40, -- studs per second, away from the winner
	CannonSpin = 8, -- radians per second of comic spin
	-- Remote throttles: least seconds between two calls from one player.
	RespondGapSeconds = 0.3,
	SettingGapSeconds = 0.5,
	MoveSetLogGapSeconds = 10, -- least gap between two MogMoveSet analytics events from one player (the shared 120 + 20 x CCU a minute budget)
	SkipGapSeconds = 0.3,
	RematchGapSeconds = 0.3,
	-- Reports: preset reasons only (no free text), for someone from the last mog.
	ReportWindowSeconds = 180,
	ReportGapSeconds = 5,
	ReportVoidsPerWindow = 2, -- reports from one player that may end a mog with no result in one window (security audit M3, LB4); a later report is still filed, the mog carries on
	ReportVoidWindowSeconds = 86400, -- one day
	ReportReasons = { "Rude", "Cheating", "Other" },
	-- server/ReportLog (gate G21): filed reports go to this DataStore, one key per UTC day, so they can be read later.
	ReportLog = { Store = "PlayerReports", MaxPerDay = 500, WriteGapSeconds = 7, RetrySeconds = 60, ShutdownSeconds = 10 },
}

-- The mog as a directed cutscene (docs/mog-cutscene.md): the camera comfort
-- limits that MogShots and the client CameraDirector keep, and (MogTimeline) the
-- length of every beat. Beat lengths are what the server schedules; the client
-- plays the shot for each beat against the same server times.
Config.MogCutscene = {
	-- Camera comfort. Turning, field of view and shake stay under these in every mode.
	MaxTurnDegPerSec = 90, -- the camera never turns faster than this, blends and cuts aside
	MaxFovChangeDeg = 15, -- most a single shot may change the field of view
	FovMin = 30,
	FovMax = 80,
	MaxShake = 0.3, -- trauma a shot may ask for (0 to 1 scale, kept low)
	ShakeAmplitude = 0.8, -- studs of camera offset at full trauma (translation only, never roll)
	ShakeDecayPerSec = 1.5,
	DefaultFov = 70, -- Roblox's default, restored when the cutscene ends
	DefaultMode = "Full", -- "Full" | "Calm" | "Off"; Reduced Motion picks "Calm"
	BlendInSeconds = 0.5, -- from the live camera into the first shot
	BlendOutSeconds = 0.4, -- from the last shot to a pose behind the player, then Custom
	ShotBlendSeconds = 0.3, -- between two shots unless the second is a hard cut
	RenderStepOffset = 1, -- bound at Camera + this, so the director runs after the default camera
	WatchdogSeconds = 8, -- no server message this long past the expected next beat: restore the camera and leave
	OcclusionPadding = 0.6, -- studs the camera stays in front of a wall that blocks the view
	MinCameraDistance = 1.5, -- studs, the closest the occlusion pull-in goes to the look point
	ChestHeight = 4.5, -- studs above a mark: the pair frame sits at this height
	MaxPairDistance = 40, -- studs: the most a two-shot pulls back to fit contestants far apart (MogShots.pairDistance)
	MarkTopOffset = 0.05, -- half the thickness of a floor mark (its Position is its middle)
	BehindDistance = 12.5, -- the blend-out ends this far behind the player (the default Custom distance)
	SpectatorRange = 120, -- studs: MogShow reaches players this close to the pair
	-- Beat lengths in seconds (MogTimeline; the shots for each beat in MogShots add up to the same).
	WarpSeconds = 1.2, -- beat 1: fade out, move both players onto the pad, fade in
	WarpFadeSeconds = 0.3, -- the warp itself happens this long into the beat, behind the fade
	EstablishSeconds = 1.2,
	CloseUpSeconds = 1.4, -- each of the two close-ups
	ShortIntroSeconds = 1.5, -- one two-shot in place of beats 2 to 4, after a player's first mog this session
	StageWalkSeconds = 1.5, -- tournament: walk to the marks
	StageBackSeconds = 2, -- tournament: the reverse-angle opening
	StageVersusSeconds = 1.2, -- tournament: the versus two-shot
	StageCutscene = false, -- tournament matches use the stage opening (card MC6 turns this on)
	FirstReadDelaySeconds = 1, -- a match with no intro (a tournament, for now) opens its first round this long after it starts
	PickSetupSeconds = 0.4, -- before the first round: the camera settles after the intro
	EarlyCloseSeconds = 0.4, -- a round closes this long after the second stop (Config.AuraClash.EarlyCloseSeconds)
	RevealLeadSeconds = 0.15, -- the round result goes out when a round resolves; its reveal beat is planned this long after, so every client has the plan before the beat is due (a beat planned in the past can only start late)
	RevealBeatSeconds = 1.5, -- the reveal beat (Config.Mog.MoveSeconds); MogShots keeps a beat of this length
	ReactionSeconds = 1, -- the length of MogShots' reaction beats
	BackToPickSeconds = 0.6, -- the length of MogShots' reset beat
	CannonSeconds = 1.8,
	WinnerSeconds = 2.5,
	StageWinnerSeconds = 4,
	ForfeitEndSeconds = 2.5, -- the one who stayed after a leave
	RematchSeconds = 8, -- the Rematch and Done buttons stay up this long; both say yes or both go back
	SkipBlendSeconds = 0.3, -- a skip jumps to this long before the next beat
	CeilingSeconds = 53, -- the longest a battle can run, intro to winner moment, over every run of up to MaxRounds rounds (mogtimeline.spec plays them all)
	-- The warp onto the challenge pad (MogService).
	WarpEnabled = true, -- false: casual mogs are played where the players stand (the in-place layout)
	WarpBehindStuds = 3, -- both are placed this far behind their marks; the client walks them on
	StreamTimeoutSeconds = 1, -- most the server waits for the pad to stream in before it moves a player
	ReturnPendingSeconds = 15, -- a player who died or respawned is put back at their old spot if they spawn within this
	PracticeBotDistance = 6, -- studs in front of the player where the practice bot's mark goes
	-- The client's scripted mog (MogCutscene, MogStage).
	HideGuis = { "Hud", "Tournament", "FirstHint", "Seat", "Menus" }, -- screens that step aside for a contestant during a mog (toasts stay: report receipts)
	ExitFadeSeconds = 0.3, -- the fade out and in when the way home leaves a private aura ring (Full mode only; Calm and reduced motion cut)
	WalkOnDelaySeconds = 0.1, -- after the warp, the client walks its own avatar onto its mark
	NameMax = 14, -- characters of a display name shown on a sign
	SignPopSeconds = 0.25, -- a sign or pip pops in (Full mode only)
	SignSeconds = 1.4, -- how long a callout sign stays before it fades
	SignFadeSeconds = 0.25,
	PlaqueSeconds = 1.4, -- the name plaque during an intro close-up
}

-- The aura battle Timing Clash (R-0043, docs/cards/aura-timing-clash-spec.md; rules in ClashRules). A best-of-3 where both
-- players stop a sweeping meter as near the centre as they can. It replaced the rock-paper-scissors reads in P8.
Config.AuraClash = {
	RoundsToWin = 2, -- best of 3
	MaxRounds = 5, -- washes included; then the leader wins, level is a draw
	HalfPeriods = { 1.0, 0.85, 0.75 }, -- seconds per end-to-end pass for the 1st, 2nd and 3rd-and-later decided round (a wash replays the same speed)
	GetReadySeconds = 0.8, -- round open to sweep start
	StopWindowSeconds = 3.0, -- sweep start to window close
	EarlyCloseSeconds = Config.MogCutscene.EarlyCloseSeconds, -- a round closes this long after the second stop
	RevealSeconds = 1.6, -- the round result beat
	BackToReadySeconds = 0.6,
	MissedOff = 100, -- points off for a missing or late stop (the worst score)
	PerfectWindow = 3, -- points off (0 to 100) that count as Perfect: a flourish only, never a point or a tiebreak
	CentreBand = 15, -- the gold band, display only
	MaxCompensationSeconds = 0.12, -- most latency the server takes off a stop (half the ping, clamped)
	StopGapSeconds = 0.1, -- remote throttle between two stops from one player
	EarlyRetrySeconds = 0.02, -- after a stop refused as too early (not spent) the next may come this soon, not at once
	-- NPC timing error in seconds (RegularRules.stopPlan, P3): Normal(bias, sd), or a miss with probability `miss`.
	Levels = {
		Rookie = { sd = 0.085, bias = 0.015, miss = 0.04 },
		Regular = { sd = 0.055, bias = 0, miss = 0.02 },
		Sharp = { sd = 0.038, bias = 0, miss = 0.01 },
		Ace = { sd = 0.026, bias = 0, miss = 0.005 },
	},
	CrossingWeights = { 0.7, 0.3 }, -- an NPC aims at the 1st or the 2nd centre crossing
	-- Bracket seats an NPC fills by number of humans signed up; an Ace never fills one.
	TournamentFill = {
		[1] = { "Regular", "Regular", "Sharp" },
		[2] = { "Regular", "Sharp" },
		[3] = { "Sharp" },
	},
	SetBonus = 0.25, -- share of a casual battle's base aura added for a worn complete set (passive ledger, after the repeat factor)
	SetsLive = false, -- pets only (R-0070): hats and back items are retired, so no set completes (CosmeticSets) and the set bonus pays 0
	-- The perfect-window perk. Presentation only (Daniel, D1 = A, 2026-11-12): it changes what is celebrated as Perfect, never a result.
	Perk = {
		PerksLive = false, -- true only after docs/review-policy-aura.md has a signed "Timing Clash perk" section
		PerkCap = 0.05, -- most the perfect window widens, relative
		RarityRank = { Common = 0, Rare = 1, Epic = 2, Legendary = 3 }, -- widen = PerkCap * mean rank / 3
		ScoresOutcome = false, -- no scoring function may read the perk
		DisplayCompare = "raw", -- Perfect is shown on the raw |x| * 100 against (PerfectWindow + 0.5) * (1 + widen), so the integer score never hides the perk
	},
	FlagPerfectRate = 0.8, -- telemetry review flag (no automatic penalty) at this perfect rate ...
	FlagRounds = 30, -- ... over this many rounds
	-- Presentation beats (ClashShowcase, P4): an effect never outlasts the fixed beat it plays on, so richer gear never
	-- lengthens anything. Nothing plays in the sweep.
	Showcase = {
		EntranceSeconds = Config.MogCutscene.CloseUpSeconds, -- an intro close-up (name plaque, back item, pet, set sign)
		RoundResultSeconds = Config.Mog.MoveSeconds, -- the round-win flourish
		FinisherSeconds = Config.MogCutscene.WinnerSeconds, -- the match finisher before the cannon
		MaxBurst = 24, -- particles in one burst of a world effect (a confetti pop); a sustained emitter is held to CosmeticFx.MaxRate for its rarity
		RimPulseSeconds = 1.2, -- the private ring's neon rim pulses this long on a round win (there is no crowd in a ring)
		SweepDriftDistance = 1.6, -- studs the sweep camera rises over the stop window (about half a stud a second; height only, so the two-shot fit never changes)
	},
	-- The set bonus is shown to the player before a battle (the Aura Battles menu and the challenge cards) and in the match
	-- result (ClashLayout.setBonusLine, R-0043 P6, policy PA-3 footnote). This must stay true while the set bonus pays: a spec scans
	-- the client for the line, so the bonus can never pay unseen (P5 hand-off, Backlog card "R-0043 P5 follow-ups").
	DisclosureShown = true,
	-- The battle overlay (ClashLayout, ClashMeter; docs/ui/aura-timing-clash-overlay.md). Design pixels: a tablet draws the overlay
	-- at TabletScale, so a tablet pixel is that much bigger. Compact is the short screen (a phone held sideways), Roomy the rest.
	UI = {
		BlockWidth = 380, -- the meter block, centred; on a narrow screen it is the width less the side margins
		SideMargin = 12,
		Margin = 8, -- the block's distance from the bottom, and the top row's from the top
		TopRow = 8,
		StackedScoreRow = 60, -- a narrow screen puts the round pill on its own row under Leave and Report
		StackWidth = 560, -- narrower than this (design px) stacks the top row
		TabletMinSide = 600, -- a screen whose short side is at least this is a tablet: the overlay draws at TabletScale
		TabletScale = 1.25,
		Compact = { stop = 44, track = 22, bulb = 8, lamp = 24 },
		Roomy = { stop = 56, track = 28, bulb = 10, lamp = 32 },
		ClockGap = 4, -- clock bulbs to the track
		StopGap = 8, -- the meter group to Stop
		LampGap = 4, -- a lock lamp to the track's end
		NeedleWidth = 10,
		TrackPad = 8, -- the room at the track's ends: the needle never touches the ring
		Bulbs = 20, -- the clock; lit = ceil(Bulbs x seconds left / the stop window), the last HotBulbs Coral
		HotBulbs = 5,
		ReadyLamps = 3, -- the start lamps of the ready state, lit one by one over GetReadySeconds
		SideButton = Vector2.new(112, 44), -- Leave, Report and Skip
		RibbonH = 44,
		RibbonGap = 12, -- a ribbon's distance above the block
		PerfectRibbonWidth = 200,
		VerdictRibbonWidth = 240,
		MaxBlockShare = 0.25, -- the block and its margin take at most this share of the view height on a phone held sideways
		PlateSeconds = 0.25, -- result plates and ribbons pop in (Full mode; Calm and reduced motion cut)
		PairMargin = 4.0, -- studs either side of an avatar's chest that must stay in frame in a clash: a back item, a pet (it hops), a hat's brim
		SweepLookY = -0.2, -- studs above the pair centre the landscape sweep looks at (the reveal looks at 1.8): lifts the avatars clear of the meter block
		PetSlackRadians = 0.025, -- the pet's fit keeps this much angle (about 1.4 degrees) inside the edge of the frame
		PetHalfWidth = 1.5, -- studs: half the width of the widest pet body (the bunny), for the pair fit
		PetWander = 0.9, -- studs a pet strays from its home on a hop, an Orbit lap or a trail (PetMotion.Tricks.Orbit.radius, Glide drift)
		PairMarginUpright = 6.5, -- the same on a screen taller than wide, where a stand a stud off-centre costs a fifth of the width
		MaxPairDistance = 60, -- a clash's two-shot may pull back this far (the cutscene's 40 is too short for an upright phone with the avatars 18 apart)
		LockedDim = 0.35, -- the clock and the track dim this much once you have locked
	},
}

-- Private aura rings (docs/cards/aura-private-arena.md, src/shared/AuraRoomPlan, src/server/AuraRooms): a casual aura
-- battle is played in a small ring far from the venue and the arena stays empty unless a tournament is running.
-- A stand-in idles where the player stood (Config.AuraStandIn). `Enabled = false` is the kill switch: casual battles
-- are played in place (nobody is moved, no ring, no stand-in) and the arena is still empty.
Config.AuraRooms = {
	Enabled = true,
	MaxRooms = 6, -- rings, claimed server-side one per battle (a rematch keeps its ring); all busy: the battle is refused with a notice
	Origin = Vector3.new(6000, 0, 0), -- ring 1's centre; y 0 (FallenPartsDestroyHeight is -500). Far beyond the stream radius, outside Workspace.Venue
	Spacing = 1000, -- studs between ring centres along X
	FolderName = "AuraRooms", -- Workspace.AuraRooms holds the rings that have been built (lazily, one per claimed index)
	FloorDiameter = 96,
	MarkSpacing = 18, -- the two marks, the arena's pad spacing (VR3, 3x)
	MarkTopY = 0.17, -- a contestant mark's top above the floor
	WallSegments = 16,
	WallHeight = 9, -- the neon rim round the wall: too tall to jump (Roblox's default jump is 7.2); the cameras sit inside it
	WallRoofOverlap = 0.25, -- the wall itself runs this far into the roof disc, so no sky shows between them
	RoofHeight = 24,
	LightBrightness = 2,
	LightRange = 36,
	PartCap = 70, -- parts per ring at most (the Aura rings budget row)
	LightCap = 3, -- lights per ring at most
	StrandMargin = 12, -- studs beyond the floor's edge that still count as being in a ring
	BelowFloor = -20, -- a position this far under the floor is not in the ring (it fell: Roblox will remove it)
	AboveFloor = 80,
	-- Never trapped.
	SweepSeconds = 1, -- the sweep looks at every ring this often
	StrandGraceSeconds = 3, -- a player in a ring with no live battle this long is returned
	MaxSessionSeconds = 300, -- a battle past this ends with no result and both go home (renewed by a rematch)
	MaxRingSeconds = 1200, -- ...and no ring is held longer than this in all, rematches or not (a pair cannot sit on a ring)
	TimeoutRetrySeconds = 5, -- a timeout that did not end the battle is tried again this often
	ReturnStreamSeconds = 1, -- most the server waits for the return spot to stream in before it moves a player
}

-- The idle stand-in (src/shared/AuraStandIn, src/server/AuraRooms).
Config.AuraStandIn = {
	Enabled = true,
	MaxActive = 12, -- two per ring at most
	SeatStepOutStuds = 3, -- a seated player's stand-in (and return spot) is this far in front of the seat
	FolderName = "AuraStandIns",
	IdleAnimation = "rbxassetid://507766666", -- R15 idle, used when the avatar's own Animate values cannot be read
	OrphanGraceSeconds = 3, -- a stand-in nothing holds is removed after this long
}

-- Aura (docs/cards/aura-battles.md, src/shared/AuraRules, src/shared/AuraTitles). Shown aura is the battle ledger
-- (whole aura, the only stakeable pool) plus the passive ledger (milli-aura, never taken). Every daily cap is a
-- rolling window from the first grant (AuraRules.grantCapped). The combined ceiling is BattleDailyCap + Passive.DailyCap.
-- Do not raise a cap without re-running the economy sim (docs/reviews/aura-battles-economy.md).
Config.Aura = {
	StartAura = 10, -- a new profile's battle ledger
	WindowSeconds = 86400, -- every daily record
	-- Battle base by outcome, times the repeat factor for the nth finished battle against one opponent in the window.
	WinBase = 10,
	DrawBase = 3,
	LossBase = 2,
	RepeatFactors = { 1, 0.5, 0 },
	-- The take: all of these read the loser's BATTLE ledger.
	TakePercent = 0.10,
	-- Publish gate G1 (docs/review-policy-aura.md, PA-2.1): a take between players stays off until the challenge card shows the
	-- stake line before Send and before Accept. Phase P3 turned it on in the same commit that ships that text (client/Mog: the line
	-- above the Challenge buttons, on the incoming and the outgoing card).
	TakeLive = true,
	TakeMax = 50,
	StakeLine = "Friends only. The winner takes up to %d%% of the loser's battle aura (max %d).", -- shown before a challenge is sent or accepted (policy PA-2.1); hidden while TakePercent is 0
	RematchTakeHint = "Winner may take aura", -- second line under the Rematch pedestal while a rematch could still move aura (policy PA-2.4); the stake line's short form
	RematchNoTakeHint = "(no take today)", -- ...and while it cannot: the pedestal reads "Rematch (no take today)"
	TakeMinLoserAura = 50, -- a loser under this has nothing taken
	FloorShareOfBest = 0.5,
	FloorMin = 50, -- a take never leaves the loser under max(FloorMin, FloorShareOfBest * best battle aura)
	LoserTakesPerDay = 3, -- takes from one victim per window
	PairTakesPerDay = 1, -- takes by one winner from one victim per window
	BattleDailyCap = 100, -- base + takes + tournament placings per window
	TournamentDailyCap = 60, -- the tournament part of the battle cap
	MaxPairRecords = 64, -- per-opponent records kept in a profile (the newest stay)
	Placings = { 25, 15, 10 }, -- champion, finalist, semi-finalist
	-- Passive tick for the worn pet, Hat and Back, by rarity (Animation and Emote add nothing). R-0067 (pets earn the aura, economy
	-- option E, docs/reviews/pet-aura-economy.md): the worn pet earns most; each OTHER owned pet adds Collection by rarity, at most
	-- CollectionMax a tick in all. Ticks: 0.2 bare, 0.6 starter pet worn, 0.9 Legendary worn, 1.1 at the most.
	Passive = {
		TickSeconds = 30,
		Base = 0.2,
		Pet = { Common = 0.4, Rare = 0.5, Epic = 0.6, Legendary = 0.7 },
		Gear = { Common = 0, Rare = 0, Epic = 0, Legendary = 0 }, -- Hat and Back, one each. 0: pets only (R-0070), gear adds no aura (was 0.05)
		Collection = { Common = 0.01, Rare = 0.01, Epic = 0.01, Legendary = 0.01 }, -- each owned pet that is not worn
		CollectionMax = 0.1, -- the collection part of one tick stops here
		StarterPet = "DicePup", -- every profile that owns no pet gets this one, worn when its Pet slot is empty (ProfileSchema)
		DailyCap = 100,
		StoreScale = 1000, -- milli-aura per aura: the saved passive ledger is an integer
	},
	-- A regular NPC's pool: a server-only number, never shown. Regulars never take.
	Regulars = { PoolMin = 100, PoolMax = 300, Floor = 50, RefillAmount = 10, RefillSeconds = 600, TakesPerDay = 3 },
	Titles = { 200, 400, 800, 1400, 2400, 4000, 9200, 15200, 24000, 40000 }, -- AuraTitles keys these to auraBest (R-0067: lowered while battles are off, Daniel 2026-11-30)
	Tiers = { -- the plate colour and flame size by shown aura (index 1 to 5)
		{ min = 0, name = "Mist" },
		{ min = 100, name = "Cyan" },
		{ min = 500, name = "Lime" },
		{ min = 2000, name = "Purple" },
		{ min = 10000, name = "Magenta" },
	},
	Format = { { at = 1000, suffix = "K" }, { at = 1000000, suffix = "M" }, { at = 1000000000, suffix = "B" } }, -- 999 / 1.2K / 12K / 1.2M
	Board = { Key = "auraBestBattle", Top = 10, Shown = 5, OptInOnly = true, WriteEverySeconds = 300, ReadEverySeconds = 60, RowLive = false }, -- RowLive: the "On board" switch in the Aura menu; off until the hall of fame (P7) exists and Daniel has confirmed the opt-in
	HintSlots = { "Pet", "Hat", "Back" }, -- the only Customize cards that say "Adds aura"
	ModelAttribute = "AuraValue", -- a model's own number (a regular NPC, a stand-in frozen at the pre-battle score); beats the Player attribute
	-- The plate over a head (client/AuraTags, AuraLayout). Pixel sized. M6 (own head and scale) was measured in Studio on 2026-11-03
	-- at 750x381: head top 156 px, 22.0 px per stud at the default zoom. M1 to M5 (the engine's own name tag) could NOT be measured:
	-- a playtest draws no engine name tag for cloned characters or for your own, so those numbers are the design's assumptions and the
	-- plate is built to fail safe (see docs/ui/aura-battles.md, "Measured and not measured").
	Tag = {
		Shapes = { full = { w = 208, h = 72 }, plain = { w = 136, h = 40 }, compact = { w = 96, h = 36 } }, -- the plate; "full" has the title row (large lettering above the score)
		Gap = 4, -- px between the plate and the name tag below it
		Spacer = 40, -- px: the default name tag's visible height (M2, assumed)
		Foot = 4, -- px below an NPC's or your own plate (an NPC's NameTag top is the anchor)
		YBase = 2.0, -- studs above the head top where the engine's name tag anchors (M1, assumed)
		OwnYBase = 0.6, -- studs above your own head top (the engine draws no tag for yourself)
		NpcY = 3.55, -- studs above a regular's head centre: the top edge of its NameTag (2.6 + 1.9 / 2, RegularService)
		HeadStuds = 1.1, -- a default head's height in studs, to scale the offsets with HeadScale and BodyHeightScale
		MaxDistance = 80, -- no plate beyond this
		NameTagDistance = 100, -- the engine draws name tags this far (Humanoid.NameDisplayDistance): they block plates up to here
		NpcDistance = 35, -- a regular's NameTag shows to here
		TitleRange = 20, -- the title row only within this (and never on your own plate on a short screen)
		CompactRange = 40, -- beyond this only the compact shape
		OwnTitleMinViewport = 420, -- px: under this height your own plate drops its title row
		Pool = 8, -- plates alive at once
		DeclutterHz = 4,
		Hysteresis = 0.5, -- seconds a plate that left the screen waits before it comes back
		FadeSeconds = 0.15,
		TopMargin = 8, -- px a plate stays inside the top of the screen
		OffQualityMax = 3, -- graphics quality 1 to 3 shows only your own plate
		NameCharPx = 8, -- the engine name tag's width per character (M5, assumed; 10 hid too many plates) ...
		NameMaxPx = 200, -- ... capped here ...
		NamePadPx = 16, -- ... plus this
		TitleText = 30, -- the title: large lettering on top, in the rung's colour, the most visible thing on the plate
		TitleRow = 34,
		TitleLift = 0.3, -- how far the title's colour is lifted towards white, so a dark rung still reads on a dark room
		NumberText = 22, -- the score sits below the title in its own text, smaller
		NumberTextCompact = 20,
		NumberRow = 26,
		Word = { Text = 16, Tilt = 5 }, -- the small cartoon word "AURA" after the score: size (16 is the smallest text, UIKit.MinText; it was 13: LB2, studio run 2) and lean in degrees
		Icon = 20, -- the drawn aura sparkle before the score (px); IconCompact on the compact plate
		IconCompact = 15,
		Outline = 2, -- px of dark outline on the title, the score and the word
		BandAlpha = 0.4, -- the dark soft band behind the text (transparency at its centre; its ends fade out)
		GlowAlpha = 0.5, -- the tier-coloured glow behind it (transparency at its centre); OwnGlowAlpha on your own plate
		OwnGlowAlpha = 0.36,
		FlameSizes = { 20, 22, 24, 26, 28 }, -- by tier 1 to 5 (the old chip's sizes; unused by the plate)
		ShieldSize = 18,
		ModelFolders = { "AuraStandIns", "Regulars" }, -- where models carrying `AuraValue` live
	},
	-- Where the +N pulse and the title popover rest (client/AuraChip): under the ticket readout. The chip itself is gone, the plate over
	-- the head shows the aura (Daniel, 2026-11-03).
	Chip = {
		Pos = Vector2.new(12, 12 + Config.UIKit.Stubs.hud.h + Config.UIKit.PoolBar.gap + Config.UIKit.Stubs.hud.h + 8), -- = Doors.TicketPosition, under the readout and the earned-today bar (DoorLayout.readout), one 8 px gap each
		MaxWidth = 220, -- px: a long title name stops here (it clears the top doors upright)
	},
	-- The resting aura pill under the earned-today bar (R-0067, docs/ui/pet-aura.md): the ticket readout's stub size (DoorLayout.readout), a
	-- cyan outline, the flame and the number as one centred group. AuraLayout.restPill places it; the +N pulse drops into it.
	RestPill = { Gap = 6, Flame = 22, FlameTablet = 28, Text = 20, TextTablet = 26 },
	-- The Hide aura chip in the Customize (Style) header (R-0067): words from this content width, else the eyeOff icon alone (44 px).
	HideChip = { WideFrom = 560, Width = 150, Off = "Hide aura", On = "Hidden", TimeoutSeconds = 3 },
	-- The "+N" pulse in the slot under the ticket readout: silent, whole aura only, once a minute at most.
	Pulse = {
		MinSeconds = 60,
		MinWhole = 1,
		HoldSeconds = 0.7,
		FadeIn = 0.15,
		FadeOut = 0.25,
		Rise = 8, -- px it drifts up while it shows
		SlotHeight = 28,
		PadX = 12,
		Gap = 6,
		FlameSize = 18,
		Text = 16,
	},
	-- Aura toasts (4 words or fewer): max 340 wide on a phone so they stay clear of the chip and the doors.
	Toast = {
		MaxWidth = 340,
		Height = 52,
		PadX = 16,
		Icon = 28,
		IconGap = 12,
		Text = 22,
		Seconds = 3,
		PopSeconds = 0.28,
		Tilt = 0, -- degrees; a tilt put the ribbon 2 px from the tournament banner, so it stays level
		Shards = 14,
		ShardSeconds = 0.6,
		ShardReach = 46,
	},
}

-- The world signs of an aura battle (MogSigns, MogPedestals): where they hang and the screen area they stay inside. (The pick
-- pedestals that shared this table were retired with rock-paper-scissors in R-0043 P8.)
Config.MogStage = {
	HeadTop = 5.8, -- studs above the floor mark: the sign block over a head (lantern and pips at the bottom, callouts above)
	PlaqueHeight = 3.6, -- the name plaque sits low in the close-up
	PairSignHeight = 9.4, -- signs that belong to both avatars hang over the pair (pinned under the top bar)
	SafeTop = 66, -- px: signs stay under Roblox's top bar (58) and its 8 px gap
	SafeSide = 8, -- px from the left and right edges
	PairBand = 52, -- px reserved under the top bar for the pair sign while it shows
	LockedGlyph = "star", -- the icon inside a lantern when its player has locked in (not colour only)
}

-- NPC regulars (RegularService, RegularRules, Regulars): named arcade
-- characters that wander the aisles, play cabinets, always accept a mog and
-- have a learnable habit. They are server-built rigs, not Players, so they
-- never count toward the player cap.
Config.Regulars = {
	MaxAnimated = 4, -- walking or animating at once; the rest stand still (mobile performance)
	TickSeconds = 0.25,
	WalkSpeed = 10,
	IdleMin = 3, -- seconds standing around between trips
	IdleMax = 8,
	PlayMin = 8, -- seconds spent at a cabinet
	PlayMax = 18,
	PlayChance = 0.65, -- a trip goes to a cabinet this often, else to an aisle corner
	SignatureChance = 0.2, -- chance an idle spell shows the signature emote
	CheerChance = 0.5, -- at a cabinet, how often a cheer follows a gap
	CheerGapMin = 3, -- seconds between possible cheers at a cabinet
	CheerGapMax = 7,
	AfterMogSeconds = 3, -- a regular stands still this long after a mog (the cannon launch)
	ArriveDistance = 3, -- studs from a waypoint that counts as there
	LegTimeoutSeconds = 12, -- a leg this slow means the regular is stuck: snap to the waypoint
	LinkDistance = 52, -- aisle corners further apart than this are not linked
	SpotSideOffset = 1.4, -- studs beside a cabinet's edge where a regular stands
	SpotFrontOffset = 3.2, -- studs in front of the cabinet face
	PlayGames = { "Snake", "RunEscape", "SnackDrop", "BrickBuddies" },
	-- Challenging a regular: close by, and spaced out per player.
	PromptDistance = 12,
	NameTagStuds = Vector2.new(6, 1.9), -- the floating name tag, in studs
	NameTagDistance = 35, -- studs it stays visible
	ChallengeRange = 24,
	ChallengeGapSeconds = 3,
	-- Stock R15 animations (same placeholders as MogMoves) and the default face.
	IdleAnimation = "rbxassetid://507766666",
	WalkAnimation = "rbxassetid://507777826",
	Face = 144075659,
	-- Aisle corners (x, z) are set below, from the active layout.
}
-- Regulars walk straight legs between corners that can see each other; this is not full
-- pathfinding. The corners come from the active layout (Config.Venue.Layout); a layout built
-- from aisles has every leg cut to LinkDistance or less, and "current" is the hand-placed list.
Config.Regulars.Aisles = VenueLayout.aisleNodes(VenueLayout.get(Config.Venue.Layout), Config.Regulars.LinkDistance)

-- Mog tournaments (TournamentRules, TournamentService): optional, every
-- 10-15 minutes. A 2-minute sign-up at the arena podium, then a 4-player
-- single-elimination bracket on the main stage; NPC regulars fill empty seats.
-- Nobody is forced in. Rewards are fixed Flex points (never tickets, never
-- random, nothing staked), capped per day.
Config.Tournament = {
	Size = 4, -- seats in the bracket (two semi-finals, a final)
	FirstSignupDelay = 120, -- seconds after the server starts until the first sign-up
	IntervalMin = 600, -- seconds from the end of one tournament to the next sign-up
	IntervalMax = 900,
	SignupSeconds = 120,
	FullStartSeconds = 10, -- when four players have signed up, the window closes after this
	MinEntrants = 1, -- a tournament needs this many players (NPCs fill the rest)
	BracketIntroSeconds = 6, -- from the bracket being set to the first match
	BreakSeconds = 8, -- between played matches
	SimSeconds = 4, -- after a match between two regulars (settled instantly, shown on the screen)
	MatchTimeoutSeconds = 150, -- a played match this slow is settled by a seeded coin
	StartRetrySeconds = 10, -- how long a match call waits for a contestant who is busy
	ResultsSeconds = 25, -- the champion banner stays on the screen this long
	JoinGapSeconds = 1, -- least gap between two sign-up calls from one player
	PromptDistance = 10,
	CardSeconds = 12, -- the full sign-up card stays this long, then shrinks to a one-line pill
	BannerTop = 128, -- the banner's top edge in pixels: below the toasts and the first-steps hint
	-- Aura by placing (the same numbers as Config.Aura.Placings, which AuraService pays from). The daily limits are
	-- Config.Aura.TournamentDailyCap (inside BattleDailyCap).
	Flex = { champion = 25, finalist = 15, semi = 10 },
	Pitch = "Play, win, aura up!", -- the in-game line (decided 2026-11-02, to fit the HUD word budget); the long pitch stays the public one
}

-- The Arcade's client-side darkness (ArcadeLook): the lighting while a player
-- stands inside Bounds, faded over FadeSeconds. Outside, the lighting is
-- whatever the venue set. Margin keeps the edge from flickering.
--
-- Exclude lists rooms inside Bounds that keep the venue's own (bright) lighting: none today. Rooms are rooms inside
-- Bounds that wear the dark look with their own tint (Daniel 2026-11-02: the Prize Hall joins the neon arcade, dark,
-- a touch warmer: coral and honey neon instead of the Arcade's violet). Each is { Shape, Ambient, OutdoorAmbient,
-- Brightness }; the shape comes from the layout (`arcadeRooms`), the tint from the table below. Same fade, same margin.
local arcadeLayout = VenueLayout.get(Config.Venue.Layout)
local ARCADE_AMBIENT = Palette.Trim:Lerp(Palette.Violet, 0.5) -- the Arcade's dark violet (about 62, 49, 100)
-- A room's tint: a base colour leaning toward a palette token by `amount`, at `brightness`. Lighting only: no token here
-- ever paints a surface (cyan is a hint of light in the Raceway, never a colour of its walls).
local function tint(base: Color3, token: Color3, amount: number, brightness: number)
	local colour = base:Lerp(token, amount)
	return { Ambient = colour, OutdoorAmbient = colour, Brightness = brightness }
end
-- One entry per zone grade of docs/venue-aesthetic-map.md that has a look of its own (ZoneAesthetics.Zones[zone].grade). The
-- night family stays dark and within 0.2 of the Arcade's 1.3 except the Sports Court (the brightest of the night family),
-- the Retro Corner (the cosiest, lowest) and the Video Alley (black light, near black); the daylight family (the cafe and
-- the food court) stays warm and bright but under the Lobby's own lighting (the venue's: ambient about (130, 120, 130), 2.0).
local roomTints = {
	PrizeHall = { -- darkWarm
		Ambient = Palette.Plum:Lerp(Palette.Coral, 0.2), -- warmer than the Arcade's: red over blue, a little more light (about 94, 50, 71)
		OutdoorAmbient = Palette.Plum:Lerp(Palette.Coral, 0.2),
		Brightness = 1.4, -- the Arcade is 1.3: the prizes need to read, the room stays clearly dark
	},
	EntranceTunnel = tint(ARCADE_AMBIENT, Palette.Magenta, 0.12, 1.3), -- magenta
	Raceway = tint(ARCADE_AMBIENT, Palette.Cyan, 0.08, 1.3), -- racingBlue
	SportsCourt = tint(ARCADE_AMBIENT, Palette.Pearl, 0.14, 1.5), -- cyan: the brightest of the night family
	RetroCorner = tint(ARCADE_AMBIENT, Palette.Sun, 0.12, 1.2), -- sunYellow: cosy and low
	PartyRoom = tint(ARCADE_AMBIENT, Palette.Orange, 0.1, 1.4), -- orange: open and glowing
	VideoAlley = tint(ARCADE_AMBIENT, Palette.Ink, 0.45, 1.0), -- blackLight: near black
	Backstage = tint(ARCADE_AMBIENT, Palette.Ink, 0.3, 1.1), -- dim
	MogArena = tint(ARCADE_AMBIENT, Palette.Ink, 0.22, 1.15), -- keySpots: dark with key spots (show mode dims the bowl further)
	WestAnnex = tint(ARCADE_AMBIENT, Palette.Pearl, 0.14, 1.5), -- cyan: the Sports Court's tint (R-0026; the sealed lounge and Jam Rooms have none)
	SkyClimb = tint(Palette.Wall, Palette.Lime, 0.12, 1.4), -- coolGreen: a night tower, the beacon is the light
	BoardCafe = tint(Palette.Blush, Palette.Rosewood, 0.55, 1.8), -- warm
	FoodCourt = tint(Palette.Blush, Palette.Rosewood, 0.55, 1.8), -- warm
}
-- The rooms of `layout` that have a tint: { [name] = { Shape, Ambient, OutdoorAmbient, Brightness } }.
local function roomsOf(layout: any): { [string]: any }
	local rooms = {}
	for name, shape in layout.arcadeRooms or {} do
		local t = roomTints[name]
		if t then
			rooms[name] = { Shape = shape, Ambient = t.Ambient, OutdoorAmbient = t.OutdoorAmbient, Brightness = t.Brightness }
		end
	end
	return rooms
end
local arcadeRooms = roomsOf(arcadeLayout)
Config.ArcadeLook = {
	Bounds = arcadeLayout.arcadeBounds,
	Exclude = arcadeLayout.arcadeExclude, -- bright rooms inside Bounds (none since the Prize Hall went neon)
	Rooms = arcadeRooms, -- rooms with a tint of their own (the redesign's zones with a grade: docs/venue-aesthetic-map.md)
	RoomTints = roomTints, -- the tints by room name (a spec builds Rooms from another layout with them)
	RoomsOf = roomsOf, -- the rooms of a layout (the redesign's, in a spec while the live layout is "current")
	Margin = 3,
	CheckSeconds = 0.25,
	FadeSeconds = 1,
	Ambient = Palette.Trim:Lerp(Palette.Violet, 0.5), -- the Arcade's dark violet (about 62, 49, 100): the palette's base darks
	OutdoorAmbient = Palette.Trim:Lerp(Palette.Violet, 0.5),
	Brightness = 1.3,
}

Config.Shop = {
	PromptTimeoutSeconds = 30, -- buy buttons re-enable if the purchase prompt never closes
}

-- The quest board (QuestRules, QuestService; card X2, docs/cards/x2-quest-board.md):
-- three daily goals and one weekly goal, paid automatically by the server as a
-- finished match or mog advances them. Quest tickets sit outside every other
-- cap; their own ceilings are DailyCeiling and WeeklyCeiling. Nothing expires:
-- an unfinished goal waits, and a finished slot gets a new goal after the next
-- UTC midnight. Goals unlock with the first counted match (QuestRules.counts).
Config.Quests = {
	Slots = { -- one goal per slot, drawn from its pool; the rewards add up to DailyCeiling
		{ pool = "play", reward = 3 },
		{ pool = "score", reward = 3 },
		{ pool = "together", reward = 4 },
	},
	DailyCeiling = 10, -- checked equal to the Slots rewards by the quests spec
	-- The lobby board (QuestBoardBuild builds it, client/Quests draws each player's goals on it)
	Board = {
		Tag = "QuestBoard",
		Position = Vector3.new(47.5, 0, 104), -- the lobby's north wall, between the two planters (x 35 and 60); docs/venue-plan.md said 40
		Size = Vector3.new(8, 6, 0.4), -- studs: a 800 x 600 px face at 100 px per stud
		FaceY = 5.5, -- height of the face's centre
		PromptDistance = 12,
		MaxDistance = 80, -- studs the board's text stays drawn
	},
	ShowMeSeconds = 25, -- how long the Show me beam stays
	-- The client (src/client/Quests.luau; docs/ui/x2-quest-board.md)
	PanelMax = Vector2.new(640, 600), -- the goals panel's largest size
	CompactBelow = 360, -- a panel shorter than this uses two columns (a phone in landscape)
	LoadTimeoutSeconds = 5, -- the panel says "Couldn't load goals" after this long without data
	ProgressToastSeconds = 2,
	DoneToastSeconds = 3,
	WeeklyToastSeconds = 4,
	AllDoneSeconds = 6,
	MaxProgressToasts = 2, -- per update: one per goal that moved, the rest are in the panel
	RequestGapSeconds = 0.5, -- a player may ask for their goals this often
	SwapGapSeconds = 1, -- and try a swap this often (the rule itself is one free swap per UTC day)
	Weekly = { id = "days", target = 3, reward = 30 }, -- distinct UTC days with a daily goal finished
	WeeklyCeiling = 30,
	-- A match counts when its outcome is one of these. Forfeits, leaves and dnf never do,
	-- and a forfeit win (the opponent walked away) does not either.
	CountOutcomes = { "win", "loss", "draw", "done" },
	MinMatchSeconds = 15, -- a match shorter than this does not count, and does not unlock the board
	GoalSeenGames = 24, -- most game names kept for a distinct-games goal
	Starter = { "playTwoGames", "scoreSnake", "finishMog" }, -- the first set, one per slot
	StarterHeadStart = { playTwoGames = 1 }, -- progress a starter goal begins with
	StarterNoDuels = "playWithPlayer", -- replaces finishMog for a player with Duels off
	Arcade = {
		"Snake",
		"SnackDrop",
		"BasketToss",
		"RunEscape",
		"BrickBuddies",
		"MountainRacers",
		"SpellVolley",
		"FizzFloat",
		"MoleMallet",
		"BottleSplash",
		"SnackTray",
		"TowerStack",
	},
	BoardGames = { "Checkers", "Mancala", "FourInRow" },
	-- id, slot pool, kind, target, game (score goals), line shown to players (at most 4 words,
	-- a game name counts as one), icon (src/client/Icons), needsDuels (never dealt with Duels off)
	Pool = {
		{ id = "playTwoGames", pool = "play", kind = "distinctGames", target = 2, text = "Play 2 different games", icon = "play" },
		{ id = "playArcade", pool = "play", kind = "arcadePlays", target = 2, text = "Play 2 arcade games", icon = "flame" },
		{ id = "scoreSnake", pool = "score", kind = "scoreTotal", game = "Snake", target = 10, text = "Snake: 10 fruit", icon = "star" },
		{ id = "scoreSnackDrop", pool = "score", kind = "scoreTotal", game = "SnackDrop", target = 300, text = "Snack Drop: 300 points", icon = "star" },
		{ id = "scoreBasketToss", pool = "score", kind = "scoreTotal", game = "BasketToss", target = 15, text = "Basket Toss: 15 points", icon = "star" },
		{ id = "scoreRunEscape", pool = "score", kind = "scoreTotal", game = "RunEscape", target = 30, text = "Run and Escape: 30 points", icon = "star" },
		{
			id = "finishMog",
			pool = "together",
			kind = "mog",
			target = 1,
			text = "Finish 1 aura battle",
			tag = "Regulars count",
			icon = "trophy",
			needsDuels = true,
		},
		{ id = "playWithPlayer", pool = "together", kind = "withPlayer", target = 1, text = "Play 1 game together", icon = "heart" },
		{ id = "playBoardGame", pool = "together", kind = "boardGame", target = 1, text = "Play 1 board game", icon = "flag" },
		{ id = "brickBuddiesLevel", pool = "together", kind = "levelTogether", target = 1, text = "Brick Buddies: 1 level", icon = "heart" },
	},
}

-- The daily gift (GiftRules, GiftService; card B1b, docs/cards/daily-gift.md): a
-- 7-stamp card. One counted finished match (the quest board's rule; mogs do not
-- count) makes the day's gift ready; one claim a day stamps the next stamp and
-- pays it. A missed day never resets the card and nothing expires. Gift tickets
-- sit outside every other cap; a day pays at most DayCeiling and 7 claims at most
-- CycleTotal (both checked by the gift spec).
Config.DailyGift = {
	-- The check on a stamped tile and in the status line (DrawnIcons "tick": bold, 4.4 units thick): Share = its width as a share
	-- of the ink ring, RingStroke = the ring's line, Status = the status line's check px, StatusText = that line's text size.
	Tick = { Share = 0.7, RingStroke = 4, Status = 34, StatusText = 24 },
	Steps = 7,
	Rewards = { 5, 5, 5, 5, 5, 5, 15 }, -- per stamp; #Rewards is checked equal to Steps
	CycleTotal = 45, -- checked equal to the sum of Rewards: the most 7 claims can pay
	DayCeiling = 15, -- checked equal to the largest reward: one claim a day
	RequestGapSeconds = 0.5, -- a player may ask for their gift this often
	ClaimGapSeconds = 1, -- and try a claim this often (the rule itself is one claim per UTC day)
	-- The client (src/client/Gift.luau; docs/ui/daily-gift.md)
	PanelMax = Vector2.new(640, 380),
	NarrowBelow = 480, -- a panel body narrower than this (a phone in portrait) draws two rows of stamps
	TileHeights = { compact = 84, roomy = 96, narrow = 80 }, -- px, stamps 1 to 6 (compact: a screen shorter than UIKit.CompactHeight); the big stamp is taller
	BigStamp = { Width = 1.39, Height = 1.19 }, -- the last stamp, as a multiple of the others
	LoadTimeoutSeconds = 5, -- the panel says "Couldn't load your gift" after this long without data
	ReadyToastSeconds = 3,
	ClaimedToastSeconds = 4,
	Motion = {
		LiftScale = 1.6, -- the ink mark starts this big...
		LiftSeconds = 0.12, -- ...and is lifted this long...
		SlamSeconds = 0.18, -- ...then slams down in this long
		RiseSeconds = 0.4,
		RisePixels = 16,
		BounceScale = 1.15,
		BounceSeconds = 0.3,
		ConfettiBits = 16,
		ConfettiSeconds = 1,
	},
}

-- Bumper cars (card bumper-cars, R-0044): a free ride in the Sky Climb atrium. It pays nothing, so this block has no payout,
-- ticket, aura or quest key on purpose (tests/specs/bumpernoreward.spec.luau keeps it that way). Speeds are studs/s, angles degrees.
Config.BumperCars = {
	Enabled = false, -- off for launch (Daniel, 2026-11-30): the Sky door stays shut, the prompts stay off and nobody can sit
	Cars = 6, -- one bay each (half of the soft-launch MaxPlayers of 12)
	MaxSpeed = 20, -- full throttle forward
	ReverseSpeed = 10, -- full throttle back
	Accel = 30,
	TurnRate = 150, -- deg/s at full steer
	BumpKick = 9, -- extra speed along the contact normal on a bump
	BumpSpin = 20, -- plus or minus deg of yaw wobble after a bump...
	BumpSpinSeconds = 0.25, -- ...spread over this long
	BumpCooldown = 0.3, -- seconds between bumps of one pair
	MaxBumpSpeed = 26, -- no car is ever faster than this
	Elasticity = 0.6, -- the puck's CustomPhysicalProperties
	SparkBurst = 8,
	SparkMaxPerSecond = 4, -- bursts a second, one pooled emitter on the client
	SparkRange = 80, -- spectators within this many studs see sparks
	SparkPairGap = 0.8, -- studs: two cars whose edges are this near (or nearer) are in contact for the spectator's sparks; read from positions, never from Touched
	SparkCheckSeconds = 0.033, -- the spectator's car-to-car position check runs this often at most (about 30 Hz: 15 pairs of six cars)
	SparkClosingWindow = 0.3, -- seconds of a pair's recent distances kept to read how fast the two were closing before the engine's bounce
	SparkTeleportJump = 12, -- studs: a pair whose centres moved this far apart or together in one check was moved (a re-park, a snap), not driven: no spark, history restarts
	TickHz = 5, -- the server's check loop over occupied cars
	SpeedSlack = 1.6, -- a car over MaxSpeed x this is a strike
	UprightMin = 0.8, -- UpVector.Y under this is a strike
	FloorTolerance = 3, -- a car this far above the floor is a strike
	Strikes = 3, -- strikes in StrikeWindow set the driver down
	StrikeWindow = 20,
	StrikeHoldSeconds = 0.5, -- the server owns a struck car this long before the driver gets it back
	IdleSeconds = 60, -- a car under 1 stud of travel in this long sets its driver down
	IdleStuds = 1,
	IdleCreepStuds = 6, -- ...and so does a car that never gets this far from where an IdleSeconds window began (a 1 stud a minute creep keeps no bay; input is never read)
	ReturnSlackSeconds = 1.5, -- a bay still "returning" this long after ParkDelay + ReturnSeconds is parked by the 5 Hz check (a safety net)
	FreeSitterSeconds = 0.6, -- somebody found in the seat of a bay that is not "taken" (the prompt was never used, the first Sit = false did not take) is put out after this long; a normal exit clears the seat well within it
	HomeTolerance = 1, -- studs: a free, empty car further than this from its bay (a seat that dragged it) is parked again by the 5 Hz check
	ParkDelay = 1.5, -- from the driver getting out to the car starting home
	ReturnSeconds = 2, -- the ghosted glide home
	SitCheckSeconds = 1, -- the server checks this long after Sit() that the seat really took the player
	GhostTransparency = 0.4,
	PromptDistance = 8,
	RinkInset = 1.5, -- the inside of the rail, for the bounds check
	KeepOutHeight = 9, -- the invisible panel over the rail that only avatars collide with
	BenchSpots = { { x = -76, z = -123.2 }, { x = -64, z = -123.2 } }, -- the two deck benches (BumperRinkDress)
	BinSpot = { x = -47.3, z = -123.5 }, -- the deck bin
	HintSeconds = 4, -- the first-ride control hint on the client
	NoticeSeconds = 4, -- how long the server leaves a set-down notice on the player (attribute NoticeAttribute)
	PartCap = 120, -- venue budget for the whole rink
	LightCap = 2,
	-- Names shared by the server, the venue and the client (no Net remote: all of this is tags, attributes and the seat).
	CarTag = "BumperCar",
	BayTag = "BumperBay",
	CollisionGroup = "BumperCars",
	KeepOutGroup = "BumperKeepOut", -- the invisible panels over the rail: they collide with "Players" only, so avatars stay off the floor
	PuckDiameter = 5.6, -- the car's collider: an upright cylinder (card section A)
	PuckHeight = 1.6,
	PuckDensity = 2.5, -- about 98 mass for 39 cubic studs ("weight 100 each")
	NoticeAttribute = "BumperNotice", -- set on the Player: "idle" or "strikes", then cleared; the client shows the toast
	DriverAttribute = "BumperDriver", -- set on the car: the driver's UserId while taken
	ExitKey = "X", -- the keyboard exit (never Space, it jumps; never Esc, it opens the Roblox menu)
	Toasts = { idle = "Parked up. Hop back in!", strikes = "Car back in its bay." },
	-- The client drive (P4): the driver's own car. Forces are per unit of the car's mass, so a heavier driver does not slow it.
	SeatLift = 2.5, -- studs above the Seat the server puts the avatar just before sitting it (the weld must not move the car)
	ForceAccel = 60, -- studs/s^2 the drive may push the car with (twice Accel: a hit still shoves it)
	AlignResponsiveness = 40, -- how hard the upright, heading-following AlignOrientation pulls
	AlignTorque = 1000000,
	BumpMinClosing = 2.5, -- a contact closing slower than this is a scrape, not a bump
	BumpRailGap = 0.25, -- studs: a car whose edge is this near the rail's inside face is against it (the rail bump)
	BumpPitch = 0.6, -- the thud's playback speed: lower and slower than the clip's own (a soft thud, not a ping)
	BumpHistory = 4, -- frames of velocity kept, so a bump is read from the speed BEFORE the engine's own bounce
	ToastSeconds = 3,
	ExitWidth = 112,
	ExitHeight = 44,
	HintHeight = 80, -- the banner rule (60 to 80); a card's contents are at most HintHeight - 8 high
	-- The hint's contents, in px, for a roomy screen and for a phone held sideways ("compact": the Goals and Gift column stands where a
	-- centred card would be, so the card is narrower than the 190 px between it and the screen's middle). BumperHudLayout adds the pieces up.
	HintLook = {
		roomy = { stick = 60, car = 64, cap = 30, trigW = 64, trigH = 28, gap = 16, pad = 12, arrows = true },
		compact = { stick = 52, car = 48, cap = 30, trigW = 52, trigH = 26, gap = 8, pad = 10, arrows = false },
	},
	CapGap = 4, -- between key caps
	ToastHeight = 48,
	ToastWidth = 300,
	Margin = 12,
	SlotGap = 8,
	HintGap = 16, -- the hint under the Exit button on a phone held upright
	StickMargin = 24, -- the engine's thumbstick and jump button
	StickSize = 140,
	JumpSize = 88,
	TabletScale = 1.25, -- Exit, hint and toast on a tablet with touch controls
	BusySeconds = 0.5, -- Exit dims this long after a press, then returns to default if the seat did not clear
	BounceTestSpeed = 12, -- studs/s: the Studio head-on test
	BounceTestGap = 10, -- studs between the two car centres at the start of the head-on test
	BounceTestSamples = 20, -- how many times the test reads the two cars...
	BounceTestStep = 0.05, -- ...this many seconds apart
	BounceTestSettleSeconds = 0.25, -- after a car is unanchored and handed to the server, the test waits this long before it sets the speed (a car a client drove a moment ago does not take it at once)
	BounceTestMinMove = 0.5, -- the share of the distance a car should have covered after the first sample (speed x step) for the launch to count as taken
	BounceTestRelaunches = 1, -- a launch that did not take is repeated this many times; the reading says so
}

-- Developer products on the Creator Dashboard (owned by the group that owns
-- the place). Small is 0.5 R$ a ticket. Medium gives 350 tickets for 150 R$,
-- a bonus of 50 tickets (one Basic spin) over that rate (R-0065,
-- docs/reviews/r0065-medium-bonus-economy.md). Each pack is a whole
-- number of Basic spins. `robux` is the price set on the dashboard: the
-- server warns at startup if the live price differs. A product with id 0 is
-- shown as "Coming soon".
Config.Products = {
	TicketsSmall = { id = 3724359636, name = "Ticket Pack (Small)", tickets = 100, robux = 50 },
	TicketsMedium = { id = 3724360225, name = "Ticket Pack (Medium)", tickets = 350, robux = 150 },
}

-- Hit feel and haptics (R-0081): one shared punch for every arcade score and light phone taps. Presentation only: no sim, input or payout reads this.
-- Sizes are whole art pixels (AP = Config.ArcadeHud.AP): shake and squash move in whole AP. A hold keeps the punched pose for a moment and never
-- stops the sim, rendering or input. Flashes stay under GameShell.MaxFlashHz.
Config.HitFeel = {
	Punch = {
		Small = { ShakeAP = 1, SquashAP = 1, HoldMs = 0, FlashAlpha = 0 },
		Big = { ShakeAP = 2, SquashAP = 2, HoldMs = 45, FlashAlpha = 0.18 },
	},
	SettleSeconds = 0.08, -- the pose settles back in SettleSteps whole steps
	SettleSteps = 2,
	HoldMinMs = 30,
	HoldMaxMs = 60,
	HoldMsByGame = { TowerStack = 30 }, -- a game that wants a shorter hold than Punch.Big.HoldMs
	HoldGapSeconds = 0.6, -- a big hit this soon after a hold gets no hold
	FlashMaxAlpha = 0.25,
	FlashSeconds = 0.035, -- one frame
	HoldGames = { MoleMallet = true, BasketToss = true, BottleSplash = true, TowerStack = true }, -- never a timing game
	SquashMaxShare = 0.25, -- the squash never takes more than this share of the frame's height
	CalmMotionAttribute = "CalmMotion", -- LocalPlayer attribute; the settings panel sets it true or nil (client/PlayerSettings, R-0083)
	HapticsOffAttribute = "HapticsOff", -- LocalPlayer attribute; true turns every tap off
	Haptics = {
		-- strength 0 to 1, seconds. Light on purpose: a vibration is a reward, not an alarm.
		Kinds = {
			hit = { Strength = 0.25, Seconds = 0.03 },
			big = { Strength = 0.4, Seconds = 0.06 },
			crack = { Strength = 0.4, Seconds = 0.06 },
			win = { Strength = 0.5, Seconds = 0.12 },
		},
		MinGapSeconds = 0.12,
		MaxStrength = 0.6,
		MaxSeconds = 0.15,
	},
}

-- The settings panel (R-0083; docs/cards/settings-panel.md): three volumes, calm motion, the camera style and vibration, saved in
-- profile.settings. The rules are shared/SettingsRules (pure); the server writes through server/SettingsService (remote SaveSettings),
-- the client applies through client/PlayerSettings and shows client/SettingsPanel.
Config.Settings = {
	Groups = { music = "Music", sfx = "Sfx", ambience = "Ambience" }, -- saved key -> SoundGroup name (client/Sfx makes the groups)
	DefaultVolume = 1,
	VolumeStep = 0.1, -- a saved volume is a whole number of steps (10 pips on the panel)
	CameraModes = { "Auto", "Full", "Calm", "Off" }, -- Auto follows calm motion (Calm), else Config.MogCutscene.DefaultMode
	DefaultCameraMode = "Auto",
	CalmAttribute = Config.HitFeel.CalmMotionAttribute, -- "CalmMotion": true while the switch is on, nil while off (never false)
	HapticsOffAttribute = Config.HitFeel.HapticsOffAttribute, -- "HapticsOff": true while the Vibration switch is off
	ShowMusic = false, -- the Music row stays hidden while nothing plays through the Music group (no music plays today)
	SendGapSeconds = 1, -- the client sends its changes at most this often (the latest values, one remote call)
	ServerGapSeconds = 0.5, -- the server writes a player's settings at most this often; a patch inside the gap waits for the next write
	MaxPatchKeys = 6, -- one key per saved field (music, sfx, ambience, calmMotion, cameraMode, haptics)
	RateLimit = { PerSecond = 4, Burst = 8 }, -- SaveSettings calls a player can make (RemoteGuard); a flood is dropped before any check
	PreviewSfx = "Point", -- played through the Sfx group when Effects changes, so the player hears the new level (Ambience: the beds are the sample)
	SampleGap = 0.3, -- seconds: at most one sample this often
}

-- The settings panel's layout (docs/ui/settings-panel.md; shared/SettingsLayout computes every rect, tests/specs/settingslayout.spec holds
-- the numbers). Mode = ListSnap.mode: short (phone sideways), narrow (phone upright), wide (tablet and desktop).
Config.SettingsUI = {
	Window = { short = 690, narrow = 369, wide = 760 }, -- px: widest; the height fits the rows
	Columns = { short = 2, narrow = 1, wide = 2 },
	Card = { short = 64, narrow = 72, wide = 88 }, -- px: card height
	MaxRows = 6, -- 3 rows of 2 fit 750x381 with no scroll; a seventh row (Music shown) drops Vibration
	Gap = 8, -- px: between cards, and between the parts of a card
	PadX = 8, -- px: inside a card, left and right
	PadY = 6, -- px: inside a card, top and bottom (a 64 px card holds the 52 px plate)
	Plate = 52, -- px: the Mute plate (icon over its word)
	Step = 44, -- px: the minus and plus buttons
	Pips = { count = 10, w = 10, h = 16, gap = 4 },
	Switch = { w = 64, h = 44, knob = 34 },
	SwitchIcon = 40, -- px: the picture at the left of a switch card
	CameraPlate = 60, -- px: the camera card's label plate (icon over "Camera")
	SegmentGap = 4, -- px: between the four camera pictures (one choice)
	Picture = 24, -- px: a camera picture
	LabelSize = 20,
	CaptionSize = 16,
	EntryW = 120, -- px: the Settings button in the How to Play title row
	PipPopSeconds = 0.16,
	KnobSeconds = 0.12,
}

return Config
