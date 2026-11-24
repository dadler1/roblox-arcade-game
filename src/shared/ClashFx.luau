--!nonstrict
-- The world effects of the aura timing clash's presentation table (R-0043 P7): what each effect id of `ClashShowcase` is built as
-- (a light, a one-shot burst, a slow emitter, a ring, a pet trick, a plaque frame, the emote), with every number the client builder
-- needs. Pure data and lookups so Lune can check them; `src/client/ClashStage.luau` builds the parts, lights and emitters.
--
-- Rules every effect keeps (docs/cards/aura-timing-clash-spec.md section 4):
--  * Sustained emitters (a sparkle on a back item, a pet's trail) never exceed `CosmeticFx.maxRate` for the item's rarity, and no
--    particle lives past `CosmeticFx.MaxLifetime`; one-shot bursts stay under `Config.AuraClash.Showcase.MaxBurst`.
--  * At most 3 flashes a second (Roblox's 3 Hz photosensitivity limit): `flashes` counts a burst or a pop as one.
--  * Nothing here changes a result, a camera or a beat's length: an effect only ever fits inside its entry's own seconds.
--  * The colour is the worn item's rarity colour, the same for every player at that rarity.

local Config = require(game.ReplicatedStorage.Shared.Config)
local CosmeticFx = require(game.ReplicatedStorage.Shared.CosmeticFx)

local ClashFx = {}

local cfg = Config.AuraClash.Showcase

export type Effect = {
	kind: string, -- light | emitter | burst | ring | petTrick | petTrail | plaque | scale | emote | sweep | cannon
	target: string, -- where it is built: back | hat | pet | floor | body | plaque | stage | cannon
	flashes: number, -- how many flashes it counts for against the 3 Hz limit
	rate: number?, -- particles a second for a sustained emitter (capped by the item's rarity)
	count: number?, -- particles in a one-shot burst
	trick: string?, -- a PetMotion trick
	thickness: number?, -- a plaque frame's stroke
	gold: boolean?, -- the effect is gold whatever the rarity
}

-- Every effect id of ClashShowcase.
ClashFx.Effects = {
	BackSpotlight = { kind = "light", target = "back", flashes = 0 },
	ThemeSparkle = { kind = "emitter", target = "back", flashes = 0, rate = 3 },
	BackFlare = { kind = "scale", target = "back", flashes = 1 },
	FloorRingBurst = { kind = "ring", target = "floor", flashes = 1 },
	PetHop = { kind = "petTrick", target = "pet", flashes = 0, trick = "Hop" },
	PetTrail = { kind = "petTrail", target = "pet", flashes = 0, rate = 3 },
	PetTrick = { kind = "petTrick", target = "pet", flashes = 0, trick = "Twirl" },
	PetLap = { kind = "petTrick", target = "pet", flashes = 0, trick = "Orbit" },
	HatGlint = { kind = "burst", target = "hat", flashes = 1, count = 3 },
	PlaqueEdge = { kind = "plaque", target = "plaque", flashes = 0, thickness = 4 },
	PlaqueFrame = { kind = "plaque", target = "plaque", flashes = 0, thickness = 6 },
	PlaqueGoldFrame = { kind = "plaque", target = "plaque", flashes = 0, thickness = 7, gold = true },
	CrownPop = { kind = "burst", target = "hat", flashes = 1, count = 6, gold = true },
	Emote = { kind = "emote", target = "body", flashes = 0 },
	SparkleBurst = { kind = "burst", target = "body", flashes = 1, count = 10 },
	RarityConfetti = { kind = "burst", target = "body", flashes = 1, count = 18 },
	SpotlightSweep = { kind = "sweep", target = "stage", flashes = 0 },
	CannonTrailColour = { kind = "cannon", target = "cannon", flashes = 0 },
} :: { [string]: Effect }

-- The tricks a worn pet may play at the Epic entrance ("its existing Twirl or Nuzzle"): the first of these on its own list.
ClashFx.EpicTricks = { "Twirl", "Nuzzle" }

-- The colour of an effect: the worn item's rarity colour (a gold effect is gold).
function ClashFx.colorFor(effectId: string, rarity: string?): Color3
	local effect = ClashFx.Effects[effectId]
	if effect and effect.gold then
		return Config.RarityColors.Legendary -- the gold of the game's top rarity
	end
	return Config.RarityColors[rarity or ""] or Config.RarityColors.Common
end

-- A sustained emitter's rate: the effect's own, never over what the item's rarity may emit (Common may emit nothing).
function ClashFx.rateFor(effectId: string, rarity: string?): number
	local effect = ClashFx.Effects[effectId]
	if not effect or effect.rate == nil then
		return 0
	end
	return math.min(effect.rate, CosmeticFx.maxRate(rarity))
end

-- A one-shot burst's particle count, never over `Showcase.MaxBurst`.
function ClashFx.countFor(effectId: string): number
	local effect = ClashFx.Effects[effectId]
	if not effect or effect.count == nil then
		return 0
	end
	return math.min(effect.count, cfg.MaxBurst)
end

-- The pet trick an effect plays: a fixed one, or at the Epic entrance the first of Twirl and Nuzzle the pet's own list holds
-- (`ownTricks` = the pet's PetTricks list or nil; the default is Twirl).
function ClashFx.trickFor(effectId: string, ownTricks: { string }?): string?
	local effect = ClashFx.Effects[effectId]
	if not effect or effect.trick == nil then
		return nil
	end
	if effectId == "PetTrick" and ownTricks then
		for _, name in ClashFx.EpicTricks do
			if table.find(ownTricks, name) then
				return name
			end
		end
	end
	return effect.trick
end

-- The cannon trail (card 94a379): the loser's stunt double is a server clone named `StuntDoubleName` (MogService.launchDouble); each client
-- adds a Trail to its root in the winner's colour (local look only; the clone and its trail are gone with CloneSeconds). The numbers
-- keep to the rules above: the trail lives under CosmeticFx.MaxLifetime and does not flash (it fades, it never blinks).
ClashFx.StuntDoubleName = "StuntDouble"
ClashFx.CloneFolderName = "MogClones" -- where the server keeps its clones (MogService.getFolder): the double is not a child of Workspace itself
ClashFx.CannonTrailRange = 60 -- studs: a double that starts farther than this from the ring marks is another match's, not tinted
ClashFx.CannonTrail = { Lifetime = 0.7, Width = 1.2, Lift = 0.9, LightEmission = 0.5, MinLength = 0.05 }

-- What a cannon trail is built as for a colour, or nil when nothing should be built (`tweens` false is Calm or Reduced Motion: the double
-- still flies, but it leaves no moving trail).
function ClashFx.cannonTrail(color: Color3?, tweens: boolean): any?
	if not tweens or typeof(color) ~= "Color3" then
		return nil
	end
	local t = ClashFx.CannonTrail
	return {
		color = color,
		lifetime = math.min(t.Lifetime, Config.CosmeticFx.MaxLifetime),
		width = t.Width,
		lift = t.Lift,
		lightEmission = t.LightEmission,
		minLength = t.MinLength,
	}
end

-- The effect ids of a showcase entry's layers that this module knows (an unknown id builds nothing).
function ClashFx.layersOf(entry: any): { string }
	local out = {}
	for _, id in entry and entry.layers or {} do
		if ClashFx.Effects[id] then
			table.insert(out, id)
		end
	end
	return out
end

-- Flashes an entry counts for, over its seconds, against the limit.
function ClashFx.flashesOf(entry: any): number
	local total = 0
	for _, id in ClashFx.layersOf(entry) do
		total += ClashFx.Effects[id].flashes
	end
	return total
end

-- The 3 Hz photosensitivity limit across the whole stage, not only inside one entry (review of P7, Major 2): every flash source
-- (an entry's burst or ring, a Perfect hop's burst, the roar's pops) asks this limiter at the moment it would flash and is skipped when
-- three flashes already started in the last second. Pure: `now` is passed in (the client gives os.clock()).
ClashFx.MaxFlashesPerSecond = 3
ClashFx.PopTimes = { 0, 0.4, 0.8 } -- seconds after the reaction: the roar's flash pops

function ClashFx.newFlashLimiter(perSecond: number?)
	return { max = perSecond or ClashFx.MaxFlashesPerSecond, times = {} :: { number } }
end

-- Takes `n` flashes at `now`; false (and nothing taken) when that would put more than `max` in the last second.
function ClashFx.takeFlash(limiter: { max: number, times: { number } }, now: number, n: number?): boolean
	local want = n or 1
	local kept = {}
	for _, t in limiter.times do
		if now - t < 1 then
			table.insert(kept, t)
		end
	end
	limiter.times = kept
	if #kept + want > limiter.max then
		return false
	end
	for _ = 1, want do
		table.insert(limiter.times, now)
	end
	return true
end

-- The variety of a worn outfit: how many of the four kinds (Hat, Back, Pet, and an Emote) are filled, 0 to 4.
function ClashFx.variety(look: { [string]: any }?): number
	local n = 0
	for _, kind in { "Hat", "Back", "Pet", "Emote" } do
		if look and look[kind] ~= nil then
			n += 1
		end
	end
	return n
end

local RANK = { Common = 1, Rare = 2, Epic = 3, Legendary = 4 }

-- The highest rarity among the worn pieces, or nil when nothing is worn.
function ClashFx.topRarity(look: { [string]: any }?): string?
	local best, bestRank = nil, 0
	for _, piece in (look or {}) :: { [string]: any } do
		local rank = RANK[piece.rarity] or 0
		if rank > bestRank then
			best, bestRank = piece.rarity, rank
		end
	end
	return best
end

-- The crowd's reaction to a round win by an outfit of this variety (spec table): 0 or 1 kinds clap, 2 cheer, 3 cheer and wave a
-- sign, 4 roar with flash pops. `cheer` is a key of CrowdMotion.Cheers; the glowsticks take the rarity colour of the top piece.
function ClashFx.crowdFor(look: { [string]: any }?): { variety: number, cheer: string, sign: boolean, flash: boolean, rarity: string?, color: Color3 }
	local n = ClashFx.variety(look)
	local rarity = ClashFx.topRarity(look)
	return {
		variety = n,
		cheer = if n >= 4 then "roar" elseif n >= 2 then "cheer" else "clap",
		sign = n >= 3,
		flash = n >= 4,
		rarity = rarity,
		color = Config.RarityColors[rarity or "Common"] or Config.RarityColors.Common,
	}
end

return ClashFx
