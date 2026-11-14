--!nonstrict
-- The aura timing clash's presentation table (R-0043 P4, docs/cards/aura-timing-clash-spec.md section 4): which effect a
-- worn cosmetic plays, on which fixed beat, for how long. Pure data and a lookup; the client builds the effect, the
-- server never reads it, and no result, payout or camera depends on it (fairness of presentation).
--
-- Beats are the three fixed moments of a clash. Each is as long as the beat it rides on, so richer gear never lengthens a
-- beat. Nothing plays during the 3 s sweep: `effectFor` answers nil for "sweep" (and for any beat that is not listed).
--   entrance     an intro close-up (CloseUpSeconds): hat plaque, back item, pet
--   roundResult  the round-win flourish (Mog.MoveSeconds): emote slots 1 to 3
--   finisher     the match finisher before the cannon (WinnerSeconds): the Signature emote
--
-- `effectFor(kind, rarity, beat, id)`: `id` is an optional cosmetic or move id looked up first in `ClashShowcase.ById`
-- (empty today; Brandon's move slice R-0046 fills it with `ById[id] = { [beat] = entry }` and no caller changes). An entry
-- is `{ layers = { effect ids, oldest first }, at = seconds into the beat, seconds = how long }`; every answer is clamped
-- to its beat, so an override can't run long either. An unknown kind or rarity gets `Default`.

local Config = require(game.ReplicatedStorage.Shared.Config)

local ClashShowcase = {}

export type Entry = {
	kind: string,
	rarity: string,
	beat: string,
	effect: string, -- the headline effect (the last layer)
	layers: { string }, -- effect ids to build, in order; a rarity that says "+" keeps the layers below it
	at: number, -- seconds into the beat
	seconds: number, -- never past the end of the beat
	source: string, -- "id" | "table" | "default"
}

local cfg = Config.AuraClash.Showcase

-- The fixed beats: how long each lasts, and the MogShots beats each one rides on.
ClashShowcase.Beats = {
	entrance = { seconds = cfg.EntranceSeconds, shotBeats = { "introA", "introB", "introShort" } },
	roundResult = { seconds = cfg.RoundResultSeconds, shotBeats = { "reveal", "clash" } },
	finisher = { seconds = cfg.FinisherSeconds, shotBeats = { "winner" } },
} :: { [string]: { seconds: number, shotBeats: { string } } }

ClashShowcase.BeatOrder = { "entrance", "roundResult", "finisher" }

-- Beats that never carry an effect: the sweep, where both players watch the meter.
ClashShowcase.QuietBeats = { "sweep" }

ClashShowcase.Kinds = { "Hat", "Back", "Pet", "Emote" }

-- The beats a kind plays on (an Emote plays its flourish after a round and its Signature at the match end).
ClashShowcase.BeatsFor = {
	Hat = { "entrance" },
	Back = { "entrance" },
	Pet = { "entrance" },
	Emote = { "roundResult", "finisher" },
} :: { [string]: { string } }

-- An entry that starts `at` seconds in and runs `seconds` (default: the rest of the beat).
type Spec = { layers: { string }, at: number?, seconds: number? }

local function spec(layers: { string }, at: number?, seconds: number?): Spec
	return { layers = layers, at = at, seconds = seconds }
end

-- Common to Legendary, per kind and beat (spec table in section 4).
local TABLE: { [string]: { [string]: { [string]: Spec } } } = {
	Back = {
		entrance = {
			Common = spec({ "BackSpotlight" }),
			Rare = spec({ "BackSpotlight", "ThemeSparkle" }),
			Epic = spec({ "BackSpotlight", "ThemeSparkle", "BackFlare" }), -- wings spread or cape sweep, scale 1.0 to 1.15 and back
			Legendary = spec({ "BackSpotlight", "ThemeSparkle", "BackFlare", "FloorRingBurst" }), -- neon floor ring under the mark
		},
	},
	Pet = {
		entrance = {
			Common = spec({ "PetHop" }),
			Rare = spec({ "PetHop", "PetTrail" }),
			Epic = spec({ "PetTrick" }), -- its existing Twirl or Nuzzle
			Legendary = spec({ "PetLap" }), -- one lap round you
		},
	},
	Hat = {
		entrance = {
			Common = spec({ "HatGlint" }),
			Rare = spec({ "HatGlint", "PlaqueEdge" }), -- rarity-colour plaque edge
			Epic = spec({ "HatGlint", "PlaqueFrame" }), -- rarity frame on the plaque
			Legendary = spec({ "HatGlint", "PlaqueGoldFrame", "CrownPop" }, 0.6, 0.8), -- gold frame, then a small crown pop
		},
	},
	Emote = {
		roundResult = { -- flourish slots: the saved keys Aura, Disrespect, Goofy are round 1, 2, 3 win
			Common = spec({ "Emote" }), -- the free default when the slot is empty
			Rare = spec({ "Emote", "SparkleBurst" }),
			Epic = spec({ "Emote", "SparkleBurst", "RarityConfetti" }),
			Legendary = spec({ "Emote", "SparkleBurst", "RarityConfetti", "SpotlightSweep" }),
		},
		finisher = { -- the Signature slot, before the cannon
			Common = spec({ "Emote" }),
			Rare = spec({ "Emote", "SparkleBurst" }),
			Epic = spec({ "Emote", "SparkleBurst", "RarityConfetti" }),
			Legendary = spec({ "Emote", "SparkleBurst", "RarityConfetti", "SpotlightSweep", "CannonTrailColour" }),
		},
	},
}

-- What an unknown kind or rarity plays: a plain glint, the same for every player.
local DEFAULT: { [string]: Spec } = {
	entrance = spec({ "HatGlint" }),
	roundResult = spec({ "Emote" }),
	finisher = spec({ "Emote" }),
}

-- Per cosmetic or move id overrides: `ById[id] = { [beat] = spec }`. Empty on purpose (the seam for R-0046).
ClashShowcase.ById = {} :: { [string]: { [string]: Spec } }

local function isQuiet(beat: string): boolean
	return table.find(ClashShowcase.QuietBeats, beat) ~= nil
end

-- A finished entry, cut to fit inside its beat.
local function build(s: Spec, kind: string, rarity: string, beat: string, source: string): Entry
	local length = ClashShowcase.Beats[beat].seconds
	local at = math.clamp(s.at or 0, 0, length)
	local seconds = math.clamp(s.seconds or (length - at), 0, length - at)
	return {
		kind = kind,
		rarity = rarity,
		beat = beat,
		effect = s.layers[#s.layers],
		layers = table.clone(s.layers),
		at = at,
		seconds = seconds,
		source = source,
	}
end

-- The effect to play, or nil when this kind plays nothing on this beat (and always nil in the sweep).
function ClashShowcase.effectFor(kind: string, rarity: string, beat: string, id: string?): Entry?
	if isQuiet(beat) or ClashShowcase.Beats[beat] == nil then
		return nil
	end
	if id ~= nil then
		local own = ClashShowcase.ById[id]
		local s = own and own[beat]
		if s then
			return build(s, kind, rarity, beat, "id")
		end
	end
	local byBeat = TABLE[kind]
	if byBeat then
		local byRarity = byBeat[beat]
		if byRarity == nil then
			return nil -- a known kind that doesn't play on this beat (a hat at the finisher)
		end
		local s = byRarity[rarity]
		if s then
			return build(s, kind, rarity, beat, "table")
		end
	end
	return build(DEFAULT[beat], kind, rarity, beat, "default")
end

return ClashShowcase
