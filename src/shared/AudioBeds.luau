--!nonstrict
-- The venue's sound beds (docs/arcade-redesign.md, stage VR8; docs/venue-audio.md): one quiet looping ambience per zone family,
-- crossfaded by where the listener stands. Pure, so Lune can test it: client/AmbientAudio plays them. The sound ids are NOT here
-- (they live in client/Sfx.luau, `Sfx.Beds`: Pro Sound Effects and Daily Sounds only); this file says which bed belongs to which
-- zone, how loud it is in decibels and how the beds blend.
--
--   AudioBeds.Beds[id]            { zones, gainDb, note }
--   AudioBeds.weights(layout, x, z, cfg)   the beds to play and how much of each (0..1), at most cfg.MaxBeds of them
--   AudioBeds.linear(db)           decibels -> Sound.Volume
--   AudioBeds.duckDb(...)           how far the beds dip under the game's own sounds

local VenueLayout = require(script.Parent.VenueLayout)

local AudioBeds = {}

-- A bed per zone family. `gainDb` is the bed's loudness at full weight, below the game's sound effects (which play at 0.6, about
-- -4 dB). `zones` are VenueLayout zone names; every zone of the redesigned layout belongs to exactly one bed.
AudioBeds.Beds = {
	MallMurmur = { zones = { "Lobby" }, gainDb = -26, note = "lobby: a distant mall, families and children, reverberant" },
	ArcadeHum = {
		zones = {
			"Arcade",
			"EntranceTunnel",
			"EntrancePlaza",
			"Raceway",
			"PhotoRest",
			"SportsCourt",
			"RetroCorner",
			"PartyRoom",
			"VideoAlley",
			"Backstage",
			"MogArena",
		},
		gainDb = -28,
		note = "arcade floor: air conditioning hum with very distant machine blips",
	},
	PrizeChatter = { zones = { "PrizeHall" }, gainDb = -30, note = "prize hall: a warm indoor murmur with the odd laugh" },
	FoodCourt = { zones = { "FoodCourt", "BoardCafe" }, gainDb = -28, note = "food court and cafe: a mall court with a fountain" },
	LoungeAudience = {
		zones = { "ShowLounge" },
		gainDb = -30,
		note = "show lounge: an audience waiting for the show (the music loop waits for Daniel's decision)",
	},
	RoomTone = { zones = { "JamRooms" }, gainDb = -34, note = "jam rooms: a muffled room tone (the muffled instruments wait for the music decision)" },
	TowerWind = { zones = { "SkyClimb" }, gainDb = -30, note = "sky climb: a high, airy wind" },
	UtilityHum = { zones = { "BackHall" }, gainDb = -34, note = "back hall: a deep air-conditioning hum" },
	-- Music (APM Music, approved by Daniel 2026-11-03: the two-library rule gained it): a layer on top of its room's ambience bed,
	-- ducked with it. `muffled` plays it through a low-pass, as heard through a practice-room door.
	LoungeMusic = { zones = { "ShowLounge" }, gainDb = -30, kind = "music", note = "show lounge: an instrumental groove, a 31 s loop" },
	JamMusic = { zones = { "JamRooms" }, gainDb = -32, kind = "music", muffled = true, note = "jam rooms: a band heard through the door, muffled, a 31 s loop" },
}

-- Names in a stable order.
AudioBeds.order = {}
for id in AudioBeds.Beds do
	table.insert(AudioBeds.order, id)
end
table.sort(AudioBeds.order)

-- Is this bed a music layer (not an ambience bed)?
function AudioBeds.isMusic(id: string): boolean
	return AudioBeds.Beds[id].kind == "music"
end

-- The ambience bed of a zone, or nil (every zone has exactly one; a room may also have a music layer, see `musicOf`).
function AudioBeds.bedOf(zone: string): string?
	for id, bed in AudioBeds.Beds do
		if bed.kind ~= "music" and table.find(bed.zones, zone) then
			return id
		end
	end
	return nil
end

-- The music layer of a zone, or nil.
function AudioBeds.musicOf(zone: string): string?
	for id, bed in AudioBeds.Beds do
		if bed.kind == "music" and table.find(bed.zones, zone) then
			return id
		end
	end
	return nil
end

-- Decibels to Sound.Volume (linear).
function AudioBeds.linear(db: number): number
	return 10 ^ (db / 20)
end

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- The zones by area, smallest first, each with the zones nested inside it (every corner inside, so the Prize Hall and the
-- plaza are children of the Arcade). Built once per layout.
local cache = setmetatable({}, { __mode = "k" })
local function zonesBySize(layout: any): { any }
	if cache[layout] then
		return cache[layout]
	end
	local list = {}
	for name, poly in layout.zones do
		table.insert(list, { name = name, poly = poly, area = math.abs(VenueLayout.polygonArea(poly)), children = {} })
	end
	table.sort(list, function(a, b)
		if a.area ~= b.area then
			return a.area < b.area
		end
		return a.name < b.name
	end)
	for _, zone in list do
		for _, other in list do
			if other.area < zone.area then
				local nested = true
				for _, corner in other.poly do
					nested = nested and VenueLayout.inPolygon(zone.poly, corner[1], corner[2])
				end
				if nested then
					table.insert(zone.children, other)
				end
			end
		end
	end
	cache[layout] = list
	return list
end

-- The name of the smallest zone holding (x, z), or nil.
function AudioBeds.zoneAt(layout: any, x: number, z: number): string?
	for _, zone in zonesBySize(layout) do
		if VenueLayout.inPolygon(zone.poly, x, z) then
			return zone.name
		end
	end
	return nil
end

-- The beds to play for a listener at (x, z) and their weights. Every zone has a weight: 1 while the listener is inside it,
-- fading to 0 over cfg.FadeDistance studs outside its edge (squared, so it stays quiet until close: a doorway lets the next
-- room's sound through). A zone that holds a smaller zone (the Arcade holds the Prize Hall) hands over to it over
-- cfg.HandOverDistance studs as the listener walks in. A bed takes the highest weight of its zones. If the weights add up to
-- more than 1 they are shared out, so a doorway is a crossfade and never a louder spot. At most cfg.MaxBeds beds
-- (cfg.LowQualityBeds when `low`, and then only the home zone's), the strongest.
function AudioBeds.weights(layout: any, x: number, z: number, cfg: any, low: boolean?): { [string]: number }
	local out: { [string]: number } = {}
	local home = AudioBeds.zoneAt(layout, x, z)
	local homeBed = home and AudioBeds.bedOf(home)
	if low then
		if homeBed then
			return { [homeBed] = 1 }
		end
		return out
	end
	for _, zone in zonesBySize(layout) do
		local bed = AudioBeds.bedOf(zone.name)
		local music = AudioBeds.musicOf(zone.name)
		if bed then
			local d = VenueLayout.distanceToBoundary(zone.poly, x, z)
			local inside = VenueLayout.inPolygon(zone.poly, x, z)
			local w = if inside then 1 else smooth(1 - d / cfg.FadeDistance) ^ 2
			if inside then
				for _, child in zone.children do
					if VenueLayout.inPolygon(child.poly, x, z) then
						w *= 1 - smooth(VenueLayout.distanceToBoundary(child.poly, x, z) / cfg.HandOverDistance)
					end
				end
			end
			if w > cfg.MinWeight then
				out[bed] = math.max(out[bed] or 0, w)
				if music then
					out[music] = math.max(out[music] or 0, w)
				end
			end
		end
	end
	local list = {}
	for id, w in out do
		table.insert(list, { id = id, w = w })
	end
	table.sort(list, function(a, b)
		if a.w ~= b.w then
			return a.w > b.w
		end
		return a.id < b.id
	end)
	local keep = cfg.MaxBeds
	local result: { [string]: number } = {}
	local sum = 0 -- a music layer rides on its room's bed and does not count toward the share-out
	for i = 1, math.min(keep, #list) do
		if not AudioBeds.isMusic(list[i].id) then
			sum += list[i].w
		end
	end
	for i = 1, math.min(keep, #list) do
		result[list[i].id] = list[i].w / math.max(1, sum)
	end
	return result
end

-- How far the beds dip, in decibels (0 or negative): under the game's own sound effects while `sinceSfx` is below
-- cfg.SfxHoldSeconds, and under a mog show while `showing`. The deeper of the two wins.
function AudioBeds.duckDb(sinceSfx: number, showing: boolean, cfg: any): number
	local db = 0
	if sinceSfx < cfg.SfxHoldSeconds then
		db = math.min(db, -cfg.SfxDuckDb)
	end
	if showing then
		db = math.min(db, -cfg.ShowDuckDb)
	end
	return db
end

-- A value `current` moves toward `target` by at most `up` (rising) or `down` (falling) per call: the attack and release of a
-- fade or a duck.
function AudioBeds.approach(current: number, target: number, up: number, down: number): number
	if target > current then
		return math.min(target, current + up)
	end
	return math.max(target, current - down)
end

return AudioBeds
