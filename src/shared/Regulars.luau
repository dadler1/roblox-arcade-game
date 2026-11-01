--!nonstrict
-- The NPC regulars as data (docs/arcade-plan.md sections 3c and 3d): a name, a
-- themed outfit made of catalog items and colours, a signature emote, the
-- emotes they play for each move, and a habit a player can learn. Names are
-- fictional; they are always shown as "Regular", never as players.
--
-- A habit only ever uses what a person could see (the reads already played in
-- this mog), never the pick in front of it: see RegularRules.choose.
--
--   habit.kind  "opener"     first read is `first`, then anything
--               "favourite"  `move` about `weight` of the time
--               "cycle"      steps through Aura, Disrespect, Goofy from `first`
--               "winStay"    repeats a move that won, else plays what beats
--                            your last move; starts with `first`
--               "counter"    plays what beats your last move; starts with `first`
--               "mirror"     plays your last move; starts with `first`
--   signatureOn  the read number that spends the regular's signature (nil: never)
--   tell         a plain-words line for the tutorial and the how-to (never in a mog)
--
-- Ids are negative so they can never be a Roblox user id; they are what a
-- mog's rules and the rematch button use for the regular.

export type Habit = {
	kind: string,
	first: string?,
	move: string?,
	weight: number?,
}

export type Regular = {
	id: number,
	key: string,
	name: string,
	skin: Color3,
	shirt: Color3,
	pants: Color3,
	hat: string?, -- Catalog ids of a Hat and a Back item
	back: string?,
	moves: { [string]: string }, -- move id -> Catalog emote id for that move's animation
	signature: string?, -- Catalog emote id
	habit: Habit,
	signatureOn: number?,
	tell: string,
}

local Regulars = {}

Regulars.List = {
	{
		id = -101,
		key = "PixelPete",
		name = "Pixel Pete",
		skin = Color3.fromRGB(240, 190, 140),
		shirt = Color3.fromRGB(60, 200, 110),
		pants = Color3.fromRGB(40, 50, 90),
		hat = "SnackBarCap",
		moves = { Goofy = "BigWave" },
		signature = "VictorySpin",
		habit = { kind = "opener", first = "Disrespect" },
		signatureOn = 2,
		tell = "Always opens with Disrespect.",
	},
	{
		id = -102,
		key = "JoystickJo",
		name = "Joystick Jo",
		skin = Color3.fromRGB(150, 100, 70),
		shirt = Color3.fromRGB(235, 110, 40),
		pants = Color3.fromRGB(50, 50, 60),
		back = "JoystickJetpack",
		moves = { Aura = "ArcadeChampion" },
		signature = "ArcadeChampion",
		habit = { kind = "favourite", move = "Aura", weight = 0.6 },
		signatureOn = 3,
		tell = "Loves Aura Farm.",
	},
	{
		id = -103,
		key = "TicketTess",
		name = "Ticket Tess",
		skin = Color3.fromRGB(255, 214, 170),
		shirt = Color3.fromRGB(230, 70, 160),
		pants = Color3.fromRGB(70, 40, 110),
		hat = "EspressoBeanie",
		moves = { Goofy = "VictorySpin" },
		signature = "BigWave",
		habit = { kind = "cycle", first = "Goofy" },
		signatureOn = 3,
		tell = "Plays the moves in a loop.",
	},
	{
		id = -104,
		key = "ComboCarl",
		name = "Combo Carl",
		skin = Color3.fromRGB(205, 150, 110),
		shirt = Color3.fromRGB(70, 130, 235),
		pants = Color3.fromRGB(30, 30, 40),
		hat = "CheckersCrown",
		moves = { Aura = "ArcadeChampion", Goofy = "BigWave" },
		signature = "VictorySpin",
		habit = { kind = "winStay", first = "Aura" },
		signatureOn = 2,
		tell = "Sticks with a move that wins.",
	},
	{
		id = -105,
		key = "RetroRae",
		name = "Retro Rae",
		skin = Color3.fromRGB(110, 75, 55),
		shirt = Color3.fromRGB(250, 205, 70),
		pants = Color3.fromRGB(120, 50, 70),
		back = "PopcornPack",
		moves = { Goofy = "BigWave" },
		signature = "BigWave",
		habit = { kind = "counter", first = "Goofy" },
		signatureOn = 2,
		tell = "Answers your last move.",
	},
	{
		id = -106,
		key = "BonusBenny",
		name = "Bonus Benny",
		skin = Color3.fromRGB(250, 205, 165),
		shirt = Color3.fromRGB(150, 90, 220),
		pants = Color3.fromRGB(35, 70, 70),
		back = "PaddleWings",
		moves = { Aura = "ArcadeChampion", Goofy = "VictorySpin" },
		signature = "ArcadeChampion",
		habit = { kind = "mirror", first = "Disrespect" },
		tell = "Copies your last move.",
	},
} :: { Regular }

local byId: { [number]: Regular } = {}
local byKey: { [string]: Regular } = {}
for _, r in Regulars.List do
	assert(r.id < 0 and not byId[r.id], "regular ids are unique and negative: " .. r.key)
	byId[r.id] = r
	byKey[r.key] = r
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
