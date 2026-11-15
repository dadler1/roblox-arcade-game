--!nonstrict
-- The NPC regulars as data (docs/arcade-plan.md sections 3c and 3d): a name, a
-- themed outfit made of catalog items and colours, a signature emote, the skill
-- level they play the Timing Clash at and a tell a player can learn. Names are
-- fictional; they are always shown as "Regular", never as players.
--
-- Timing Clash (R-0043, docs/cards/aura-timing-clash-spec.md section 3): `level` is the skill the regular plays at (a key of
-- Config.AuraClash.Levels; see RegularRules.stopPlan), `bias` an optional timing bias in seconds that replaces the level's own
-- (negative presses early), `clashTell` the plain-words line the tutorial shows ("Takes his time."). The rock-paper-scissors
-- habit, signature read and per-move emotes were retired in P8.
--
-- Ids are negative so they can never be a Roblox user id; they are what a
-- battle's rules and the rematch button use for the regular.

export type Regular = {
	id: number,
	key: string,
	name: string,
	outfit: { skinIndex: number, top: string, bottom: string, shoes: string, sleeve: string?, legs: string?, height: number? }, -- palette tokens (NpcLooks)
	skin: Color3?, -- filled in below from the outfit: the skin tone, and the shirt and pants colours
	shirt: Color3?,
	pants: Color3?,
	hat: string?, -- Catalog ids of a Hat and a Back item
	back: string?,
	signature: string?, -- Catalog emote id
	level: string, -- Config.AuraClash.Levels key
	bias: number?, -- seconds, replaces the level's bias
	clashTell: string,
}

local NpcLooks = require(script.Parent.NpcLooks)
local VenuePalette = require(script.Parent.VenuePalette)

local Regulars = {}

Regulars.List = {
	{
		id = -101,
		key = "PixelPete",
		name = "Pixel Pete",
		outfit = { skinIndex = 1, top = "Lime", bottom = "Steel", shoes = "Pearl", height = 1.0 },
		hat = "SnackBarCap",
		signature = "VictorySpin",
		level = "Rookie",
		clashTell = "Takes his time.",
	},
	{
		id = -102,
		key = "JoystickJo",
		name = "Joystick Jo",
		outfit = { skinIndex = 2, top = "Orange", bottom = "Chain", shoes = "Sun", height = 1.05 },
		back = "JoystickJetpack",
		signature = "ArcadeChampion",
		level = "Regular",
		bias = -0.02,
		clashTell = "Quick on the button.",
	},
	{
		id = -103,
		key = "TicketTess",
		name = "Ticket Tess",
		outfit = { skinIndex = 3, top = "Magenta", bottom = "Violet", shoes = "Pearl", height = 0.94 },
		hat = "EspressoBeanie",
		signature = "BigWave",
		level = "Rookie",
		clashTell = "Stops a little late.",
	},
	{
		id = -104,
		key = "ComboCarl",
		name = "Combo Carl",
		outfit = { skinIndex = 4, top = "Coral", bottom = "RosewoodDark", shoes = "Pearl", height = 1.05 },
		hat = "CheckersCrown",
		signature = "VictorySpin",
		level = "Ace",
		clashTell = "The one to beat.",
	},
	{
		id = -105,
		key = "RetroRae",
		name = "Retro Rae",
		outfit = { skinIndex = 5, top = "Sun", bottom = "Rosewood", shoes = "Coral", height = 1.0 },
		back = "PopcornPack",
		signature = "BigWave",
		level = "Regular",
		clashTell = "Steady.",
	},
	{
		id = -106,
		key = "BonusBenny",
		name = "Bonus Benny",
		outfit = { skinIndex = 6, top = "Purple", bottom = "LilacDeep", shoes = "Pearl", height = 0.94 },
		back = "PaddleWings",
		signature = "ArcadeChampion",
		level = "Sharp",
		clashTell = "Hard to beat.",
	},
} :: { Regular }

for _, r in Regulars.List do
	r.skin = NpcLooks.Skin[r.outfit.skinIndex]
	r.shirt = VenuePalette.color(r.outfit.top)
	r.pants = VenuePalette.color(r.outfit.bottom)
end

-- The other walkers (card arcade-life-crowd): no name tag, never in a list, never in a bracket. Their names seed their looks (NpcLooks)
-- and show on the challenge prompt. Anyone can still be challenged to an aura battle (card aura-private-arena, "every walker accepts"):
-- each extra plays at a plain level below and has no emotes of its own. Ids run -201 down; named regulars are -101 to -106.
Regulars.Extras = {
	{ id = -201, key = "PinballPia", name = "Pinball Pia" },
	{ id = -202, key = "GumdropGus", name = "Gumdrop Gus" },
	{ id = -203, key = "TurboTam", name = "Turbo Tam" },
	{ id = -204, key = "NeonNico", name = "Neon Nico" },
	{ id = -205, key = "BubbleBea", name = "Bubble Bea" },
	{ id = -206, key = "JoypadJay", name = "Joypad Jay" },
	{ id = -207, key = "SprinkleSam", name = "Sprinkle Sam" },
	{ id = -208, key = "HighScoreHana", name = "High Score Hana" },
	{ id = -209, key = "BounceBo", name = "Bounce Bo" },
	{ id = -210, key = "CometCleo", name = "Comet Cleo" },
	{ id = -211, key = "GlitchGil", name = "Glitch Gil" },
	{ id = -212, key = "MarqueeMax", name = "Marquee Max" },
	{ id = -213, key = "PopcornPoppy", name = "Popcorn Poppy" },
	{ id = -214, key = "RallyRen", name = "Rally Ren" },
	{ id = -215, key = "DoodleDee", name = "Doodle Dee" },
	{ id = -216, key = "ZippyZed", name = "Zippy Zed" },
	{ id = -217, key = "CoasterCora", name = "Coaster Cora" },
	{ id = -218, key = "BeepBix", name = "Beep Bix" },
}

-- The level of an extra, dealt round by position (Rookie, Regular, Rookie).
local EXTRA_LEVELS = { "Rookie", "Regular", "Rookie" }

for n, e in Regulars.Extras do
	e.level = EXTRA_LEVELS[(n - 1) % #EXTRA_LEVELS + 1]
	e.clashTell = "Just here to play."
end

local byId: { [number]: Regular } = {}
local byKey: { [string]: Regular } = {}
for _, r in Regulars.List do
	assert(r.id < 0 and not byId[r.id], "regular ids are unique and negative: " .. r.key)
	byId[r.id] = r
	byKey[r.key] = r
end

local extraById: { [number]: any } = {}
for _, e in Regulars.Extras do
	assert(e.id <= -201 and not byId[e.id] and not extraById[e.id], "extra ids are unique and below -200: " .. e.key)
	assert(not byKey[e.key], "extra key clashes with a named regular: " .. e.key)
	extraById[e.id] = e
end

-- An extra by id, or nil (a named regular is not an extra).
function Regulars.extra(id: any): any?
	return extraById[id]
end

-- The ring NpcLooks deals outfits round: the named regulars in list order, then `extraCount` extras by id (all by default).
function Regulars.roster(extraCount: number?): { any }
	local out: { any } = {}
	for _, r in Regulars.List do
		table.insert(out, {
			key = r.key,
			pin = {
				skinIndex = r.outfit.skinIndex,
				top = r.outfit.top,
				bottom = r.outfit.bottom,
				shoes = r.outfit.shoes,
				sleeve = r.outfit.sleeve,
				legs = r.outfit.legs,
				height = r.outfit.height,
				hat = r.hat,
				back = r.back,
			},
		})
	end
	for n = 1, math.min(extraCount or #Regulars.Extras, #Regulars.Extras) do
		table.insert(out, { key = Regulars.Extras[n].key })
	end
	return out
end

function Regulars.get(id: any): Regular?
	return byId[id]
end

function Regulars.byName(key: any): Regular?
	if type(key) == "number" then
		return Regulars.List[key]
	end
	return byKey[key]
end

return Regulars
