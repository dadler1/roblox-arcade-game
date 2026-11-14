-- The aura timing clash's presentation table and the sweep-drift camera shot (R-0043 P4, AC9): every cosmetic kind has
-- an entry at every rarity, every effect sits inside a fixed beat, nothing plays in the sweep, the per-id seam
-- overrides when filled, and the drift shot exists for Full only (Calm cuts to a still, Off plays nothing).

local roblox = require("@lune/roblox")

local Vector3 = roblox.Vector3

return function(t)
	local Showcase = t.load("src/shared/ClashShowcase.luau")
	local MogShots = t.load("src/shared/MogShots.luau")
	local Config = t.load("src/shared/Config.luau")
	local clash = Config.AuraClash
	local EPS = 1e-6

	-- The fixed beats ------------------------------------------------------------------------------------------------
	t.equal("three fixed beats", #Showcase.BeatOrder, 3)
	t.equal("the entrance is one intro close-up", Showcase.Beats.entrance.seconds, MogShots.beatSeconds("casual", "introA"))
	t.equal("...and the other close-up is the same length", Showcase.Beats.entrance.seconds, MogShots.beatSeconds("casual", "introB"))
	t.equal("the round result is the flourish length", Showcase.Beats.roundResult.seconds, Config.Mog.MoveSeconds)
	t.check("...and the reveal beat is that long", math.abs(MogShots.beatSeconds("casual", "reveal") - Showcase.Beats.roundResult.seconds) < EPS)
	t.equal("the finisher is the winner moment", Showcase.Beats.finisher.seconds, MogShots.beatSeconds("casual", "winner", { role = "winner" }))
	for _, name in Showcase.BeatOrder do
		for _, shotBeat in Showcase.Beats[name].shotBeats do
			t.check(
				("%s rides on a real shot beat (%s)"):format(name, shotBeat),
				#MogShots.shotsFor("casual", shotBeat) + #MogShots.shotsFor("casualShort", shotBeat) > 0
			)
			t.check(("%s never rides on the sweep (%s)"):format(name, shotBeat), shotBeat ~= MogShots.SweepBeat)
		end
	end

	-- Every kind x rarity resolves ---------------------------------------------------------------------------------------
	t.equal("four cosmetic kinds", #Showcase.Kinds, 4)
	local resolved = 0
	for _, kind in Showcase.Kinds do
		t.check(kind .. " plays on at least one beat", #Showcase.BeatsFor[kind] > 0)
		for _, beat in Showcase.BeatsFor[kind] do
			t.check(("%s: %s is a fixed beat"):format(kind, beat), Showcase.Beats[beat] ~= nil)
			for _, rarity in Config.Rarities do
				local label = ("%s %s on %s"):format(rarity, kind, beat)
				local e = Showcase.effectFor(kind, rarity, beat)
				t.check(label .. " resolves", e ~= nil)
				if e then
					resolved += 1
					t.equal(label .. " comes from the table", e.source, "table")
					t.check(label .. " names an effect", type(e.effect) == "string" and e.effect ~= "" and e.effect == e.layers[#e.layers])
					t.check(label .. " starts inside the beat", e.at >= 0 and e.at < Showcase.Beats[beat].seconds)
					t.check(label .. " has a length", e.seconds > 0)
					t.check(label .. " ends inside the beat", e.at + e.seconds <= Showcase.Beats[beat].seconds + EPS)
					t.equal(label .. " reports what it is", e.kind .. "/" .. e.rarity .. "/" .. e.beat, kind .. "/" .. rarity .. "/" .. beat)
				end
			end
		end
	end
	t.equal("five kind-by-beat rows of four rarities resolved", resolved, 5 * 4)

	-- Rarity ramps up -------------------------------------------------------------------------------------------------------
	for _, kind in { "Back", "Emote" } do
		for _, beat in Showcase.BeatsFor[kind] do
			local previous = 0
			for _, rarity in Config.Rarities do
				local n = #Showcase.effectFor(kind, rarity, beat).layers
				t.check(("%s %s on %s keeps the layers below it"):format(rarity, kind, beat), n >= previous)
				previous = n
			end
		end
	end
	t.check(
		"a Legendary back item adds the floor ring to Epic",
		#Showcase.effectFor("Back", "Legendary", "entrance").layers == #Showcase.effectFor("Back", "Epic", "entrance").layers + 1
	)
	t.equal("a Common back item is just the spotlight", Showcase.effectFor("Back", "Common", "entrance").effect, "BackSpotlight")
	t.equal("a Legendary hat ends on the crown pop", Showcase.effectFor("Hat", "Legendary", "entrance").effect, "CrownPop")
	t.equal("an Epic pet does its trick", Showcase.effectFor("Pet", "Epic", "entrance").effect, "PetTrick")
	t.equal("the Signature slot adds the cannon trail colour at Legendary", Showcase.effectFor("Emote", "Legendary", "finisher").effect, "CannonTrailColour")
	t.check(
		"the same item twice is two equal answers",
		Showcase.effectFor("Pet", "Rare", "entrance").effect == Showcase.effectFor("Pet", "Rare", "entrance").effect
	)
	local e1 = Showcase.effectFor("Pet", "Rare", "entrance")
	table.insert(e1.layers, "Mutated")
	e1.seconds = 99
	t.equal("an answer is a copy: changing it changes nothing", #Showcase.effectFor("Pet", "Rare", "entrance").layers, 2)

	-- The fallback ---------------------------------------------------------------------------------------------------------------
	for _, beat in Showcase.BeatOrder do
		local unknownKind = Showcase.effectFor("Sticker", "Rare", beat)
		t.check("an unknown kind plays the default on " .. beat, unknownKind ~= nil and unknownKind.source == "default" and unknownKind.seconds > 0)
		local unknownRarity = Showcase.effectFor("Hat", "Mythic", beat)
		if beat == "entrance" then
			t.check("an unknown rarity plays the default on the entrance", unknownRarity ~= nil and unknownRarity.source == "default")
		else
			t.check("a hat plays nothing on " .. beat, unknownRarity == nil)
		end
		t.check("the default fits " .. beat, unknownKind ~= nil and unknownKind.at + unknownKind.seconds <= Showcase.Beats[beat].seconds + EPS)
	end
	t.check(
		"a known kind on a beat it doesn't play is nothing, not the default",
		Showcase.effectFor("Pet", "Rare", "finisher") == nil and Showcase.effectFor("Emote", "Rare", "entrance") == nil
	)
	t.check("a nil kind and rarity still get the default", Showcase.effectFor(nil :: any, nil :: any, "entrance") ~= nil)

	-- Nothing plays in the sweep ----------------------------------------------------------------------------------------------------
	t.equal("the sweep is the quiet beat", Showcase.QuietBeats[1], MogShots.SweepBeat)
	local planned = 0
	for _, kind in { "Hat", "Back", "Pet", "Emote", "Sticker" } do
		for _, rarity in { "Common", "Rare", "Epic", "Legendary", "Mythic" } do
			for _, beat in { "sweep", "Sweep", "stop", "getReady", "" } do
				planned += 1
				t.check(("nothing for %s %s on %s"):format(rarity, kind, beat), Showcase.effectFor(kind, rarity, beat, "AnyId") == nil)
			end
		end
	end
	t.check("the sweep check covered many cases", planned >= 100)
	-- Even every possible entry, taken as a window inside its own beat, stays out of the sweep: no beat is the sweep.
	for _, name in Showcase.BeatOrder do
		t.check(name .. " is not the sweep", name ~= MogShots.SweepBeat and table.find(Showcase.QuietBeats, name) == nil)
	end

	-- The per-id seam ----------------------------------------------------------------------------------------------------------------
	t.check("ById is empty today", next(Showcase.ById) == nil)
	t.equal("an id with no entry falls through to the table", Showcase.effectFor("Pet", "Rare", "entrance", "NoSuchPet").source, "table")
	Showcase.ById.TestMove = {
		roundResult = { layers = { "Emote", "TestFlare" }, at = 0.1, seconds = 0.5 },
		entrance = { layers = { "TooLong" }, at = 1.0, seconds = 99 },
		sweep = { layers = { "Sneaky" } },
	}
	local over = Showcase.effectFor("Emote", "Common", "roundResult", "TestMove")
	t.check("a filled id overrides the table", over ~= nil and over.effect == "TestFlare" and over.source == "id")
	t.check("...with its own timing", over ~= nil and over.at == 0.1 and over.seconds == 0.5)
	t.equal("...for the beat it names only", Showcase.effectFor("Emote", "Common", "finisher", "TestMove").source, "table")
	t.equal("...and other ids are untouched", Showcase.effectFor("Emote", "Common", "roundResult", "Other").effect, "Emote")
	local clamped = Showcase.effectFor("Hat", "Common", "entrance", "TestMove")
	t.check("an override can't outlast its beat", clamped ~= nil and clamped.at + clamped.seconds <= Showcase.Beats.entrance.seconds + EPS)
	t.check("an override can't play in the sweep", Showcase.effectFor("Emote", "Common", "sweep", "TestMove") == nil)
	Showcase.ById.TestMove = nil
	t.equal("emptying it restores the table", Showcase.effectFor("Emote", "Common", "roundResult", "TestMove").source, "table")
	t.check("ById is empty again", next(Showcase.ById) == nil)

	-- The sweep drift shot --------------------------------------------------------------------------------------------------------------
	local drift = MogShots.sweepShot("casual", "Full")
	t.check("Full mode has a sweep drift", drift ~= nil and drift.beat == MogShots.SweepBeat)
	if drift then
		t.equal("the drift lasts the stop window", drift.seconds, clash.StopWindowSeconds)
		t.check("the drift moves", not MogShots.isStill(drift) and drift.to ~= nil)
		t.check("it never zooms or shakes", drift.fov[1] == drift.fov[2] and (drift.shake or 0) == 0)
		t.check("it is slow (under a stud a second)", (drift.to.offset - drift.from.offset).Magnitude / drift.seconds < 1)
		t.check("it drifts by the tunable distance", math.abs((drift.to.offset - drift.from.offset).Magnitude - clash.Showcase.SweepDriftDistance) < EPS)
		t.check("it is not a hard cut (it blends from the round start)", drift.cut ~= true)
	end
	for _, setId in { "casual", "casualShort", "stage", "singles" } do
		local d = MogShots.sweepShot(setId, "Full")
		t.check(setId .. " drifts in Full", d ~= nil and not MogShots.isStill(d))
		local calm = MogShots.sweepShot(setId, "Calm")
		t.check(setId .. " has a still in Calm", calm ~= nil and MogShots.isStill(calm) and calm.cut == true)
		t.check(setId .. " has no shot in Off", MogShots.sweepShot(setId, "Off") == nil)
		t.equal(setId .. " has one sweep shot per layout", #MogShots.shotsFor(setId, MogShots.SweepBeat), 1)
		t.check(setId .. " keeps the drift out of the Calm still", calm ~= nil and calm.calmOnly == true and calm.beat == nil)
		t.equal(setId .. " sweep is as long as the stop window", MogShots.beatSeconds(setId, MogShots.SweepBeat), clash.StopWindowSeconds)
	end
	local upright = MogShots.sweepShot("casual", "Full", { portrait = true })
	t.check(
		"an upright phone gets its own drift, farther back",
		upright ~= nil and upright.id == "sweepPortrait" and upright.from.offset.Z > drift.from.offset.Z
	)
	t.check("...and a Calm still", MogShots.sweepShot("casual", "Calm", { portrait = true }) ~= nil)
	t.check("the spectator set has no sweep (they watch from the arena)", MogShots.sweepShot("spectator", "Full") == nil)
	t.check("the sweep is not in the beats every mog plays", table.find(MogShots.CasualBeats, MogShots.SweepBeat) == nil)

	-- The avatars stay at the screen edges (overlay brief, number 3): on a 750x381 view the middle strip belongs to the meter.
	local function edgeCheck(name, marks)
		local ctx = MogShots.context(marks, { seat = 1 })
		local aspect = 750 / 381
		for _, shotInfo in { { drift, "casual" }, { upright, "casual" } } do
			local shot = shotInfo[1]
			if shot and shot.variant ~= "portrait" then
				for i = 0, 6 do
					local pose = MogShots.pose(shot, shot.seconds * i / 6, ctx)
					local forward = (pose.look - pose.position).Unit
					local right = forward:Cross(Vector3.new(0, 1, 0)).Unit
					local tanH = math.tan(math.rad(pose.fov) / 2) * aspect
					for k = 1, 2 do
						local inner = ctx.chest[k] + (ctx.chest[3 - k] - ctx.chest[k]).Unit * 1.0 -- the avatar's inner edge
						local rel = inner - pose.position
						local ndc = rel:Dot(right) / (rel:Dot(forward) * tanH)
						t.check(
							("%s: avatar %d's inner edge stays outside the meter strip at %.1f s (|x| %.2f >= 0.49)"):format(
								name,
								k,
								shot.seconds * i / 6,
								math.abs(ndc)
							),
							math.abs(ndc) >= 0.49
						)
					end
				end
			end
		end
	end
	edgeCheck("ring", { Vector3.new(91, -3.95, -46), Vector3.new(109, -3.95, -46) })
	edgeCheck("stage", { Vector3.new(79, 2.05, -77), Vector3.new(121, 2.05, -77) })
end
