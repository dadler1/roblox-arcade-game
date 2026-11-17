-- The venue's sound beds (Shared/AudioBeds, client/AmbientAudio, ids in client/Sfx.luau Sfx.Beds): every zone has a bed, the
-- beds blend without ever getting louder at a doorway, at most 3 play at once (1 at low quality), they duck under the game's
-- own sounds, and every id is a documented Pro Sound Effects asset.

local fs = require("@lune/fs")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local Beds = t.load("src/shared/AudioBeds.luau")
	local Layout = t.load("src/shared/VenueLayout.luau")
	local Zones = t.load("src/shared/ZoneAesthetics.luau")
	local cfg = Config.VenueAudio
	local layout = Layout.get("redesign")

	-- configuration
	t.check("the loop is 10 Hz or less", cfg.UpdateHz <= 10)
	t.check("at most 3 beds play at once", cfg.MaxBeds <= 3 and cfg.LowQualityBeds == 1)
	t.check(
		"beds rise slowly and duck without pumping",
		cfg.FadeInSeconds >= 2 and cfg.FadeOutSeconds >= 2 and cfg.DuckReleaseSeconds >= 1 and cfg.DuckAttackSeconds <= 0.3
	)
	t.check("the beds dip under effects and more under a show", cfg.SfxDuckDb >= 6 and cfg.ShowDuckDb > cfg.SfxDuckDb)
	t.equal("low quality is 3 or below", cfg.MinQuality, 4)
	for id, bed in Beds.Beds do
		t.check(id .. " is a quiet bed (-24 dB or lower, so well under the effects)", bed.gainDb <= -24 and bed.gainDb >= -48)
		t.check(id .. " has a note", type(bed.note) == "string" and #bed.note > 10)
	end
	t.near("0 dB is unity", Beds.linear(0), 1, 1e-9)
	t.near("-6 dB is about half", Beds.linear(-6), 0.501, 0.001)
	t.near("-20 dB is a tenth", Beds.linear(-20), 0.1, 1e-9)

	-- every zone has exactly one bed, and the zone map and the layout agree
	for name in layout.zones do
		local count, music = 0, 0
		for _, bed in Beds.Beds do
			if table.find(bed.zones, name) then
				if bed.kind == "music" then
					music += 1
				else
					count += 1
				end
			end
		end
		t.equal("zone " .. name .. " belongs to one ambience bed", count, 1)
		t.check("zone " .. name .. " has at most one music layer", music <= 1)
		t.check("zone " .. name .. " is in the aesthetic map", Zones.Zones[name] ~= nil)
	end
	for id, bed in Beds.Beds do
		for _, zone in bed.zones do
			t.check(id .. " names a real zone: " .. zone, layout.zones[zone] ~= nil)
		end
	end

	-- where you stand decides the bed
	local function only(x: number, z: number, low: boolean?): { [string]: number }
		return Beds.weights(layout, x, z, cfg, low)
	end
	t.equal("the spawn is in the Lobby", Beds.zoneAt(layout, 100, 170), "Lobby")
	t.equal("the plaza", Beds.zoneAt(layout, 100, 67), "EntrancePlaza")
	t.equal("the prize hall is its own room inside the arcade", Beds.zoneAt(layout, 10, 87), "PrizeHall")
	local spawn = only(100, 170)
	t.equal("at the spawn the mall plays at full", spawn.MallMurmur, 1)
	local plaza = only(100, 67)
	t.check("in the plaza the arcade hum plays at full", plaza.ArcadeHum == 1)
	local hall = only(0, 87)
	t.check("in the prize hall its own bed plays", hall.PrizeChatter ~= nil and hall.PrizeChatter >= 0.9)
	t.equal("the sky climb has wind", Beds.zoneAt(layout, -80, -150), "SkyClimb")
	t.check("and plays it", only(-80, -150).TowerWind == 1)
	t.check("the back hall hums", (only(-135, -160).UtilityHum or 0) >= 0.5)
	-- R-0026 (AC10): the lounge and jam beds and their music are gone; the annex hears only the Sports Court's bed
	for _, id in { "LoungeAudience", "RoomTone", "LoungeMusic", "JamMusic" } do
		t.check("AC10 there is no bed " .. id, Beds.Beds[id] == nil)
	end
	t.check("AC10 TowerWind stays (bumper-cars keeps the Sky Climb's wind)", Beds.Beds.TowerWind ~= nil)
	t.equal("AC10 the annex's bed is the Sports Court's", Beds.bedOf("WestAnnex"), Beds.bedOf("SportsCourt"))
	t.equal("AC10 ...the arcade hum", Beds.bedOf("WestAnnex"), "ArcadeHum")
	t.equal("AC10 the annex is a zone of its own", Beds.zoneAt(layout, -80, -30), "WestAnnex")
	for _, spot in { { -80, -30 }, { -112, -50 }, { -64, -20 } } do
		local heard = only(spot[1], spot[2])
		local ids = {}
		for id in heard do
			table.insert(ids, id)
		end
		t.deepEqual(("AC10 at %d, %d only the arcade hum plays"):format(spot[1], spot[2]), ids, { "ArcadeHum" })
		t.equal(("AC10 ...at full at %d, %d"):format(spot[1], spot[2]), heard.ArcadeHum, 1)
	end
	for _, zone in { "ShowLounge", "JamRooms", "WestAnnex" } do
		t.equal("AC10 no music layer in " .. zone, Beds.musicOf(zone), nil)
	end
	t.equal("the sealed old lounge has the arcade hum too (no bed edge inside the annex)", Beds.bedOf("ShowLounge"), "ArcadeHum")
	t.equal("so do the sealed Jam Rooms", Beds.bedOf("JamRooms"), "ArcadeHum")
	t.equal("the lobby has none", Beds.musicOf("Lobby"), nil)
	t.check("the food court has its court", only(-90, 80).FoodCourt == 1)

	-- crossfades: never louder at a doorway, never more than the limit, continuous along a walk
	local worstSum, worstCount = 0, 0
	for x = -240, 240, 12 do
		for z = -200, 190, 12 do
			local w = only(x, z)
			local sum, n = 0, 0
			for id, v in w do
				if not Beds.isMusic(id) then
					sum += v
				end
				n += 1
				t.check("a weight is between 0 and 1", v > 0 and v <= 1 + 1e-9)
			end
			worstSum, worstCount = math.max(worstSum, sum), math.max(worstCount, n)
			local low = only(x, z, true)
			local lowCount = 0
			for _ in low do
				lowCount += 1
			end
			t.check("low quality plays one bed at most", lowCount <= cfg.LowQualityBeds)
		end
	end
	t.check(
		"the ambience weights never add up to more than 1 (a doorway is a crossfade, not a louder spot; a music layer rides on its room)",
		worstSum <= 1 + 1e-9
	)
	t.check("no spot asks for more beds than the limit", worstCount <= cfg.MaxBeds)
	t.check("some spot does blend two beds", worstCount >= 2)
	local prev, worstJump, worstZ = only(100, 190), 0, 0
	for z = 189, 60, -1 do -- the spawn, down the lobby, through the gate and the tunnel into the plaza
		local w = only(100, z)
		for _, id in Beds.order do
			local jump = math.abs((w[id] or 0) - (prev[id] or 0))
			if jump > worstJump then
				worstJump, worstZ = jump, z
			end
		end
		prev = w
	end
	t.check(("walking from the spawn to the plaza changes a bed by under 0.25 a stud (worst %.3f at z %d)"):format(worstJump, worstZ), worstJump < 0.25)
	local nearGate = only(100, 128)
	t.check("at the arcade gate the mall and the arcade blend", nearGate.MallMurmur ~= nil and nearGate.ArcadeHum ~= nil)
	local farGate = only(100, 175)
	t.check("far from the gate the arcade is not heard", farGate.ArcadeHum == nil)

	-- ducking
	t.equal("no duck when quiet", Beds.duckDb(5, false, cfg), 0)
	t.equal("a sound effect ducks the beds", Beds.duckDb(0.2, false, cfg), -cfg.SfxDuckDb)
	t.equal("a show ducks them further", Beds.duckDb(5, true, cfg), -cfg.ShowDuckDb)
	t.equal("the deeper duck wins", Beds.duckDb(0.2, true, cfg), -cfg.ShowDuckDb)
	t.equal("the duck holds for SfxHoldSeconds", Beds.duckDb(cfg.SfxHoldSeconds - 0.01, false, cfg), -cfg.SfxDuckDb)
	t.equal("and ends", Beds.duckDb(cfg.SfxHoldSeconds, false, cfg), 0)
	t.equal("approach rises by at most `up`", Beds.approach(0, 1, 0.25, 0.5), 0.25)
	t.equal("falls by at most `down`", Beds.approach(1, 0, 0.25, 0.5), 0.5)
	t.equal("and lands on the target", Beds.approach(0.9, 1, 0.25, 0.5), 1)

	-- the ids: Sfx.Beds, one per bed, each with a licence note and a length
	local sfx = fs.readFile("src/client/Sfx.luau")
	local block = string.match(sfx, "local BEDS = (%b{})") or ""
	t.check("Sfx.luau has the BEDS table", #block > 200)
	t.check(
		"Sfx.luau says where the beds come from",
		string.find(sfx, "Pro Sound Effects", 1, true) ~= nil and string.find(sfx, "Never a user upload", 1, true) ~= nil
	)
	local seen: { [string]: boolean } = {}
	for id in Beds.Beds do
		local line = string.match(block, "\t" .. id .. " = (%d+),([^\n]*)")
		local assetId = string.match(block, "\t" .. id .. " = (%d+),")
		t.check(id .. " has a sound id in Sfx.Beds", assetId ~= nil)
		if assetId then
			t.check(id .. "'s id is unique", not seen[assetId])
			seen[assetId] = true
			local rest = string.match(block, "\t" .. id .. " = %d+,([^\n]*)") or ""
			t.check(
				id .. " names the library asset and its length",
				(string.find(rest, "(SFX)", 1, true) ~= nil or string.find(rest, "(APM Music)", 1, true) ~= nil) and string.find(rest, "%d+%.%d s") ~= nil
			)
		end
		_ = line
	end
	-- The ids of the retired lounge and jam beds stay in Sfx.luau until the dead-code phase (remove-west-wing-annex W4, after the publish).
	local RETIRED_IDS = { LoungeAudience = true, RoomTone = true, LoungeMusic = true, JamMusic = true }
	for id in string.gmatch(block, "\n\t(%w+) = %d+,") do
		t.check("Sfx.Beds' " .. id .. " is a bed in AudioBeds (or a retired one waiting for W4)", Beds.Beds[id] ~= nil or RETIRED_IDS[id] == true)
	end
	local doc = fs.readFile("docs/venue-audio.md")
	for id, assetId in string.gmatch(block, "\n\t(%w+) = (%d+),") do
		t.check("docs/venue-audio.md lists " .. id .. " " .. assetId, string.find(doc, assetId, 1, true) ~= nil)
	end

	-- the manager: one loop, only a folder, a SoundGroup and Sounds, gated
	local source = fs.readFile("src/client/AmbientAudio.luau")
	local _, loops = string.gsub(source, "Heartbeat:Connect", "")
	t.equal("AmbientAudio has one update loop", loops, 1)
	t.check("no while-true or task.wait loops", string.find(source, "while true", 1, true) == nil and string.find(source, "task.wait", 1, true) == nil)
	t.check("it limits the update rate", string.find(source, "math.min(cfg.UpdateHz, 10)", 1, true) ~= nil)
	t.check("it checks the graphics quality", string.find(source, "QualityLevel", 1, true) ~= nil and string.find(source, "cfg.MinQuality", 1, true) ~= nil)
	t.check("it waits for the redesigned layout", string.find(source, 'Config.Venue.Layout ~= "redesign"', 1, true) ~= nil)
	t.check(
		"it ducks under the game's effects and a show",
		string.find(source, "Sfx.sinceLastPlay()", 1, true) ~= nil and string.find(source, '"MogShow"', 1, true) ~= nil
	)
	t.check("it releases a silent bed", string.find(source, "cfg.ReleaseSeconds", 1, true) ~= nil and cfg.ReleaseSeconds <= 2)
	t.check("it caps the Sounds alive at MaxBeds + 1", string.find(source, "cfg.MaxBeds + 1", 1, true) ~= nil)
	local made: { [string]: boolean } = {}
	for class in string.gmatch(source, 'Instance%.new%("(%w+)"%)') do
		made[class] = true
	end
	t.deepEqual(
		"it makes only a Folder, a SoundGroup, Sounds and one low-pass effect",
		made,
		{ Folder = true, SoundGroup = true, Sound = true, EqualizerSoundEffect = true }
	)
	t.check("every bed starts silent", string.find(source, "sound.Volume = 0", 1, true) ~= nil)
	local main = fs.readFile("src/client/Main.client.luau")
	t.check("Main starts the audio manager", string.find(main, "AmbientAudio).start()", 1, true) ~= nil)
end
