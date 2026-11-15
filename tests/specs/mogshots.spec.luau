-- Mog cutscene shots (MC1): every anchor is known, every field of view is inside
-- the comfort bounds, the camera never turns faster than the limit when the shot
-- is sampled, every shot has a Calm entry that is a still, and the geometry
-- (pair frame, mirroring for seat 2, easing, the turn limiter) behaves.

local roblox = require("@lune/roblox")

local CFrame, Vector3 = roblox.CFrame, roblox.Vector3

return function(t)
	local MogShots = t.load("src/shared/MogShots.luau")
	local Config = t.load("src/shared/Config.luau")

	local cfg = Config.MogCutscene

	-- Three layouts to sample every shot in: the pad, the stage and two avatars far apart (in place).
	local arenaSpots = {
		Wide = CFrame.lookAt(Vector3.new(132, 14, 1), Vector3.new(132, 6, -32)),
		StageFront = CFrame.lookAt(Vector3.new(132, 8, -17), Vector3.new(132, 5, -35)),
		PadSide = CFrame.lookAt(Vector3.new(128, 6, -12), Vector3.new(140, 2, -20)),
		Reverse = CFrame.lookAt(Vector3.new(132, 10, -39), Vector3.new(132, 6, -10)),
	}
	local layouts = {
		pad = { Vector3.new(137.4, 0.7, -20), Vector3.new(142.6, 0.7, -20) },
		stage = { Vector3.new(125, 3.1, -35), Vector3.new(139, 3.1, -35) },
		inPlace = { Vector3.new(10, 3, 4), Vector3.new(22, 3, -9) },
		-- VR3's redesigned arena: contestants 3 times as far apart as before (stage 14 -> 42, pad 6 -> 18).
		wideStage = { Vector3.new(79, 2.05, -77), Vector3.new(121, 2.05, -77) },
		widePad = { Vector3.new(91, -3.95, -46), Vector3.new(109, -3.95, -46) },
	}

	local function contexts()
		local out = {}
		for name, marks in layouts do
			for seat = 1, 2 do
				for winnerSeat = 1, 2 do
					table.insert(out, {
						name = ("%s seat %d winner %d"):format(name, seat, winnerSeat),
						ctx = MogShots.context(marks, { seat = seat, winnerSeat = winnerSeat, spots = arenaSpots }),
					})
				end
			end
		end
		return out
	end

	-- The geometry -----------------------------------------------------------------------
	local pad = MogShots.context(layouts.pad, { seat = 1, spots = arenaSpots })
	t.check(
		"the pair frame sits at the midpoint of the marks at chest height",
		(pad.pair.Position - Vector3.new(140, 0.7 + cfg.ChestHeight, -20)).Magnitude < 1e-3
	)
	t.check("+X runs from seat 1 to seat 2", (pad.pair.XVector - Vector3.new(1, 0, 0)).Magnitude < 1e-3)
	t.check("+Y is up", (pad.pair.YVector - Vector3.new(0, 1, 0)).Magnitude < 1e-3)
	t.check("+Z faces the audience", (pad.pair.ZVector - Vector3.new(0, 0, 1)).Magnitude < 1e-3)
	local seat2 = MogShots.context(layouts.pad, { seat = 2, spots = arenaSpots })
	local behindMe = MogShots.anchorPoint({ anchor = "me", offset = Vector3.new(-5, 3, 2.5) }, pad)
	local behindMeSeat2 = MogShots.anchorPoint({ anchor = "me", offset = Vector3.new(-5, 3, 2.5) }, seat2)
	t.check("seat 1 stands behind itself on -X", behindMe.X < pad.chest[1].X)
	t.check("seat 2 stands behind itself on +X (mirrored)", behindMeSeat2.X > seat2.chest[2].X)
	t.check("both seats keep the camera on the audience side", behindMe.Z > pad.chest[1].Z and behindMeSeat2.Z > seat2.chest[2].Z)
	t.check("'them' is the other seat", (MogShots.anchorPoint({ anchor = "them", offset = Vector3.zero }, pad) - pad.chest[2]).Magnitude < 1e-3)
	t.check(
		"'winner' follows the winner's seat",
		(MogShots.anchorPoint({ anchor = "winner", offset = Vector3.zero }, MogShots.context(layouts.pad, { winnerSeat = 2 })) - pad.chest[2]).Magnitude < 1e-3
	)
	t.check(
		"'loser' is the other one",
		(MogShots.anchorPoint({ anchor = "loser", offset = Vector3.zero }, MogShots.context(layouts.pad, { winnerSeat = 2 })) - pad.chest[1]).Magnitude < 1e-3
	)
	t.check(
		"a spot anchor uses the spot's own frame",
		(MogShots.anchorPoint({ anchor = "spot:Wide", offset = Vector3.zero }, pad) - Vector3.new(132, 14, 1)).Magnitude < 1e-3
	)
	local noSpots = MogShots.context(layouts.pad, { seat = 1 })
	local fallback = MogShots.anchorPoint({ anchor = "spot:Wide", offset = Vector3.zero }, noSpots)
	t.check("a missing spot falls back to a wide point behind the pair, not nil", fallback.Z > noSpots.pair.Position.Z)
	t.check(
		"the double falls back to a point above the pair",
		MogShots.anchorPoint({ anchor = "double", offset = Vector3.zero }, noSpots).Y > noSpots.pair.Position.Y
	)

	-- Easing -----------------------------------------------------------------------------
	for _, style in MogShots.EaseStyles do
		for _, direction in MogShots.EaseDirections do
			t.check(("%s %s starts at 0"):format(style, direction), math.abs(MogShots.ease(style, direction, 0)) < 1e-6)
			t.check(("%s %s ends at 1"):format(style, direction), math.abs(MogShots.ease(style, direction, 1) - 1) < 1e-6)
		end
	end
	t.check("Quad Out starts fast", MogShots.ease("Quad", "Out", 0.1) > 0.15)
	t.check("Quad In starts slow", MogShots.ease("Quad", "In", 0.1) < 0.05)
	t.check("Back Out overshoots", MogShots.ease("Back", "Out", 0.7) > 1)
	t.check("Sine InOut is half way at half time", math.abs(MogShots.ease("Sine", "InOut", 0.5) - 0.5) < 1e-6)

	-- The turn limiter --------------------------------------------------------------------
	local forward, left = Vector3.new(0, 0, -1), Vector3.new(-1, 0, 0)
	local step = math.rad(10)
	local limited = MogShots.limitTurn(forward, left, step)
	t.check("limitTurn turns by exactly the limit", math.abs(math.acos(math.clamp(limited:Dot(forward), -1, 1)) - step) < 1e-4)
	t.check("limitTurn stays a unit vector", math.abs(limited.Magnitude - 1) < 1e-4)
	t.check("limitTurn never rolls (stays level)", math.abs(limited.Y) < 1e-6)
	t.check(
		"limitTurn lets a small turn through",
		(MogShots.limitTurn(forward, Vector3.new(0.05, 0, -1).Unit, step) - Vector3.new(0.05, 0, -1).Unit).Magnitude < 1e-6
	)
	local opposite = MogShots.limitTurn(forward, Vector3.new(0, 0, 1), step)
	t.check("limitTurn turns when the target is straight behind", math.abs(math.acos(math.clamp(opposite:Dot(forward), -1, 1)) - step) < 1e-4)
	-- Chasing a target that is 170 degrees away takes whole frames, none above the limit.
	local dir, target, frames = forward, Vector3.new(math.sin(math.rad(170)), 0, -math.cos(math.rad(170))).Unit, 0
	local dt = 1 / 60
	local worst = 0
	while (dir - target).Magnitude > 1e-4 and frames < 2000 do
		local nextDir = MogShots.limitTurn(dir, target, math.rad(cfg.MaxTurnDegPerSec) * dt)
		worst = math.max(worst, math.deg(math.acos(math.clamp(dir:Dot(nextDir), -1, 1))) / dt)
		dir = nextDir
		frames += 1
	end
	t.check("a 170 degree chase finishes", frames < 2000)
	t.check("...and never exceeds the limit in any frame", worst <= cfg.MaxTurnDegPerSec + 0.01)

	-- Every shot, every set ---------------------------------------------------------------------
	local sampleDt = 1 / 60
	local rateWorst, rateWorstName = 0, ""
	for _, setId in MogShots.SetIds do
		local set = MogShots.Sets[setId]
		t.check(setId .. " is not empty", set ~= nil and #set > 0)
		local ids = {}
		for _, shot in set do
			local label = setId .. "/" .. shot.id
			t.check(label .. " has a unique id", ids[shot.id] == nil)
			ids[shot.id] = shot
		end
		for _, shot in set do
			local label = setId .. "/" .. shot.id
			-- Anchors.
			for _, ref in { shot.from, shot.to or shot.from, shot.look } do
				t.check(label .. " uses a known anchor (" .. ref.anchor .. ")", MogShots.validAnchor(ref.anchor))
			end
			-- Plain fields.
			t.check(label .. " has a positive length", type(shot.seconds) == "number" and shot.seconds > 0)
			t.check(
				label .. " has a known ease",
				table.find(MogShots.EaseStyles, shot.ease[1]) ~= nil and table.find(MogShots.EaseDirections, shot.ease[2]) ~= nil
			)
			t.check(label .. " shake is within the limit", (shot.shake or 0) >= 0 and (shot.shake or 0) <= cfg.MaxShake)
			t.check(label .. " has a beat or is a Calm still", shot.beat ~= nil or shot.calmOnly == true)
			-- Field of view.
			t.check(
				label .. " FOV is within bounds",
				shot.fov[1] >= cfg.FovMin and shot.fov[1] <= cfg.FovMax and shot.fov[2] >= cfg.FovMin and shot.fov[2] <= cfg.FovMax
			)
			t.check(label .. " FOV change is within the limit", math.abs(shot.fov[2] - shot.fov[1]) <= cfg.MaxFovChangeDeg)
			-- Calm.
			t.check(label .. " has a calm entry", type(shot.calm) == "string")
			if shot.calm ~= "hold" then
				local replacement = ids[shot.calm]
				t.check(label .. " calm entry exists (" .. shot.calm .. ")", replacement ~= nil)
				if replacement then
					t.check(label .. " calm entry is a still", MogShots.isStill(replacement))
					t.check(label .. " calm entry is a hard cut or a still the director cuts to", replacement.cut == true or MogShots.isStill(replacement))
				end
			end
			if MogShots.isStill(shot) then
				t.check(label .. " is a still, so its calm entry is a still", shot.calm == "hold" or MogShots.isStill(ids[shot.calm] or shot))
			end
		end
	end

	-- Sampling: turn rate, FOV, level camera, distance.
	for _, setId in MogShots.SetIds do
		for _, shot in MogShots.Sets[setId] do
			for _, c in contexts() do
				local label = ("%s/%s in %s"):format(setId, shot.id, c.name)
				local previous = nil
				local steps = math.max(1, math.ceil(shot.seconds / sampleDt))
				local rate, minDistance, maxAbsY, fovOk = 0, math.huge, 0, true
				for i = 0, steps do
					local pose = MogShots.pose(shot, math.min(shot.seconds, i * sampleDt), c.ctx)
					local toLook = pose.look - pose.position
					local distance = toLook.Magnitude
					minDistance = math.min(minDistance, distance)
					local dir = toLook.Unit
					maxAbsY = math.max(maxAbsY, math.abs(dir.Y))
					if pose.fov < cfg.FovMin - 1 or pose.fov > cfg.FovMax then
						fovOk = false
					end
					if previous then
						local angle = math.deg(math.acos(math.clamp(previous:Dot(dir), -1, 1)))
						rate = math.max(rate, angle / sampleDt)
					end
					previous = dir
				end
				if rate > rateWorst then
					rateWorst, rateWorstName = rate, label
				end
				if rate > cfg.MaxTurnDegPerSec then
					t.check(("%s turns at most %d deg/s (got %.1f)"):format(label, cfg.MaxTurnDegPerSec, rate), false)
				end
				if minDistance < cfg.MinCameraDistance then
					t.check(("%s stays at least %.1f studs from its look point (got %.2f)"):format(label, cfg.MinCameraDistance, minDistance), false)
				end
				if maxAbsY > 0.97 then
					t.check(label .. " never looks (nearly) straight up or down", false)
				end
				if not fovOk then
					t.check(label .. " samples FOV inside the bounds", false)
				end
			end
		end
	end
	t.check(
		"every sampled shot turns at most the limit (worst " .. ("%.1f"):format(rateWorst) .. " deg/s in " .. rateWorstName .. ")",
		rateWorst <= cfg.MaxTurnDegPerSec
	)

	-- Wide pairs: a two-shot written in the pair frame pulls back until both contestants fit across the frame.
	t.equal("a pair that already fits keeps the shot as written", MogShots.pairDistance(9.5, 42, 5.2, MogShots.LandscapeAspect), 9.5)
	t.check("a pair 42 apart needs a pull-back", MogShots.pairDistance(9.5, 42, 42, MogShots.LandscapeAspect) > 28)
	t.equal("but never past the cap", MogShots.pairDistance(9.5, 42, 400, MogShots.LandscapeAspect), cfg.MaxPairDistance)
	t.equal("a shot already farther back than the cap is left alone", MogShots.pairDistance(60, 42, 400, MogShots.LandscapeAspect), 60)
	t.check(
		"an upright phone needs far more room than a landscape one",
		MogShots.pairDistance(9.5, 50, 18, MogShots.PortraitAspect) > MogShots.pairDistance(9.5, 50, 18, MogShots.LandscapeAspect)
	)
	local fitChecked = 0
	for _, setId in MogShots.SetIds do
		for _, shot in MogShots.Sets[setId] do
			if shot.from.anchor == "pair" and shot.from.offset.Z > 0 and shot.variant ~= "portrait" then
				for _, name in { "pad", "stage", "widePad", "wideStage" } do
					local ctx = MogShots.context(layouts[name], { seat = 1, spots = arenaSpots })
					local steps = 4
					for i = 0, steps do
						local pose = MogShots.pose(shot, shot.seconds * i / steps, ctx)
						local flat = Vector3.new(pose.look.X - pose.position.X, 0, pose.look.Z - pose.position.Z).Unit
						local half = math.atan(math.tan(math.rad(pose.fov) / 2) * MogShots.LandscapeAspect)
						for k = 1, 2 do
							local toChest = Vector3.new(ctx.chest[k].X - pose.position.X, 0, ctx.chest[k].Z - pose.position.Z)
							local angle = math.acos(math.clamp(flat:Dot(toChest.Unit), -1, 1)) + math.atan(MogShots.PairMargin / toChest.Magnitude)
							fitChecked += 1
							if angle > half + 1e-6 then
								t.check(
									("%s/%s in %s: contestant %d fits across a 16:9 frame (%.1f > %.1f deg)"):format(
										setId,
										shot.id,
										name,
										k,
										math.deg(angle),
										math.deg(half)
									),
									false
								)
							end
						end
					end
				end
			end
		end
	end
	t.check("the fit check covered many two-shots", fitChecked > 200)
	local wideCtx = MogShots.context(layouts.wideStage, { seat = 1, spots = arenaSpots })
	local reveal = MogShots.pose(MogShots.get("casual", "reveal"), 0, wideCtx)
	t.check(
		"the reveal two-shot at 42 apart stands off 23 to 45 studs (it was 10)",
		(reveal.position - wideCtx.pair.Position).Magnitude > 23 and (reveal.position - wideCtx.pair.Position).Magnitude <= cfg.MaxPairDistance + 5
	)
	local singleClose = MogShots.pose(MogShots.get("casual", "introSeat1"), 0, wideCtx)
	t.check("the close-up on seat 1 is unchanged by the spacing (6 studs from the face)", (singleClose.position - wideCtx.chest[1]).Magnitude < 7.5)
	local padCtx = MogShots.context(layouts.pad, { seat = 1, spots = arenaSpots })
	t.check(
		"shots for avatars 5.2 apart are exactly as written",
		math.abs((MogShots.pose(MogShots.get("casual", "reveal"), 0, padCtx).position - padCtx.pair.Position).Magnitude - math.sqrt(3.5 ^ 2 + 9.5 ^ 2)) < 1e-6
	)

	-- Calm: nothing moving is ever a Calm replacement.
	for _, setId in MogShots.SetIds do
		for _, shot in MogShots.Sets[setId] do
			local replacement = MogShots.calmShot(setId, shot)
			t.check(("%s/%s calm replacement is not moving"):format(setId, shot.id), replacement == nil or MogShots.isStill(replacement))
		end
	end
	local moving = 0
	for _, shot in MogShots.Sets.casual do
		if not MogShots.isStill(shot) then
			moving += 1
			t.check("casual/" .. shot.id .. " (moving) has a replacement other than itself", shot.calm ~= shot.id)
		end
	end
	t.check("the casual set has moving shots to be calm about", moving >= 8)
	t.check("a punch-in has a Calm entry with the pre-punch field of view", MogShots.get("casual", MogShots.get("casual", "revealPunch").calm).fov[2] == 50)
	t.check(
		"the shake is on the clash shot only in casual",
		(MogShots.get("casual", "clash").shake or 0) > 0 and (MogShots.get("casual", "reveal").shake or 0) == 0
	)

	-- Coverage ------------------------------------------------------------------------------------
	local function hasBeat(setId, beat)
		return #MogShots.shotsFor(setId, beat) > 0
	end
	for _, beat in MogShots.CasualBeats do
		t.check("casual plays " .. beat, hasBeat("casual", beat))
		t.check("stage plays " .. beat, hasBeat("stage", beat))
		if beat ~= "warp" then
			t.check("singles plays " .. beat, hasBeat("singles", beat))
		end
		if beat ~= "establish" and beat ~= "introA" and beat ~= "introB" then
			t.check("casualShort plays " .. beat, hasBeat("casualShort", beat))
		end
	end
	t.check("casualShort has its one two-shot", hasBeat("casualShort", "introShort"))
	t.check("singles has no warp (nobody is moved)", not hasBeat("singles", "warp"))
	t.check("stage has a champion crane", hasBeat("stage", "champion"))
	t.check("the spectator set has shots", hasBeat("spectator", "watchWide") and hasBeat("spectator", "watchPad"))
	t.equal("singles and casual take the same time to reveal", MogShots.beatSeconds("singles", "reveal"), MogShots.beatSeconds("casual", "reveal"))
	t.equal("...and the same time for a clash", MogShots.beatSeconds("singles", "clash"), MogShots.beatSeconds("casual", "clash"))
	t.equal("...and the same time for a wash", MogShots.beatSeconds("singles", "reactionWash"), MogShots.beatSeconds("casual", "reactionWash"))

	-- Variants and roles -------------------------------------------------------------------------------
	local normalPick = MogShots.shotsFor("casual", "pick")
	local portraitPick = MogShots.shotsFor("casual", "pick", { portrait = true })
	t.equal("one pick shot normally", #normalPick, 1)
	t.equal("...and its portrait variant swaps in", #portraitPick, 1)
	t.equal("the normal one is pick", normalPick[1].id, "pick")
	t.equal("the portrait one is pickPortrait", portraitPick[1].id, "pickPortrait")
	t.equal("the portrait pick is the same length as the pick window", portraitPick[1].seconds, normalPick[1].seconds)
	t.equal("the winner's client gets the orbit", MogShots.shotsFor("casual", "winner", { role = "winner" })[1].id, "winnerMoment")
	t.equal("the other client gets the good game two-shot", MogShots.shotsFor("casual", "winner", { role = "other" })[1].id, "goodGame")
	t.equal("without a role both shots are listed", #MogShots.shotsFor("casual", "winner"), 2)
	t.equal(
		"both winner shots take the same time",
		MogShots.shotsFor("casual", "winner", { role = "winner" })[1].seconds,
		MogShots.shotsFor("casual", "winner", { role = "other" })[1].seconds
	)
	t.check("Calm-only stills are never played as a beat", #MogShots.shotsFor("casual", "") == 0)
	t.check("the dolly in is longer than a cut", MogShots.get("casual", "establish").cut ~= true and MogShots.get("casual", "warp").cut == true)
	t.check("get returns nil for an unknown shot", MogShots.get("casual", "nope") == nil and MogShots.get("nope", "warp") == nil)

	-- A worn pet (R-0043 P7): the pair fit holds its reach in frame, standing nearer the camera than its owner -----------------------
	local pet = MogShots.petBounds()
	t.check("the pet reaches past a body's margin on the outer side", pet.reach > 3 and pet.reach < 7)
	t.equal("the pet stands as near the camera as its home's X", pet.depth, Config.PetMotion.Home.X)
	local frames = {
		{ "16:9", 16 / 9 },
		{ "phone 750x381", 750 / 381 },
		{ "tablet 1375x1032", 1375 / 1032 },
		{ "phone upright", 401 / 778 },
		{ "tablet upright", 1032 / 1375 },
	}
	for _, f in frames do
		local plain = MogShots.pairDistance(11, 52, 18, f[2], MogShots.clashMargin(f[2]), 60)
		local withPet = MogShots.pairDistance(11, 52, 18, f[2], MogShots.clashMargin(f[2]), 60, pet)
		t.check(f[1] .. ": a worn pet never brings the camera in", withPet >= plain)
		t.check(f[1] .. ": the pet fit stays inside the cap", withPet <= 60 + 1e-6)
	end
	t.check(
		"on a close shot the pet needs more room than the body alone",
		MogShots.pairDistance(11, 52, 18, 16 / 9, MogShots.clashMargin(16 / 9), 60, pet)
			> MogShots.pairDistance(11, 52, 18, 16 / 9, MogShots.clashMargin(16 / 9), 60)
	)
	-- a Context carries the pet, and the shot it fits is farther back than the one without
	local ring = { Vector3.new(-9, 0, 0), Vector3.new(9, 0, 0) }
	local shot = MogShots.get("casual", "sweep")
	local without = MogShots.pose(shot, 0, MogShots.context(ring, { seat = 1, aspect = 750 / 381, margin = MogShots.clashMargin(750 / 381), maxDistance = 60 }))
	local with =
		MogShots.pose(shot, 0, MogShots.context(ring, { seat = 1, aspect = 750 / 381, margin = MogShots.clashMargin(750 / 381), pet = pet, maxDistance = 60 }))
	t.check("a context with the pet's bounds pulls the sweep further back", (with.position - with.look).Magnitude > (without.position - without.look).Magnitude)
	t.check(
		"the sweep looks lower than the reveal so the avatars clear the meter block",
		MogShots.get("casual", "sweep").look.offset.Y < MogShots.get("casual", "reveal").look.offset.Y
	)
end
