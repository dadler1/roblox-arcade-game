-- VR3's arena crowd: where the fans stand (Shared/CrowdPlan: rows on the tiers and the balcony, inside the
-- crowd's own 160-part budget, clear of the NPC spots and the balcony cameras) and how they move
-- (Shared/CrowdMotion: phase, bob, sway, the cheer's envelope and wave, quality and range gates), plus
-- that the dresser builds exactly the planned fans as static decor.

local roblox = require("@lune/roblox")

return function(t)
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local VenueBlockout = t.load("src/shared/VenueBlockout.luau")
	local Config = t.load("src/shared/Config.luau")
	local CrowdPlan = t.load("src/shared/CrowdPlan.luau")
	local CrowdMotion = t.load("src/shared/CrowdMotion.luau")
	local Dress = t.load("src/server/ArenaDress.luau")
	local VenueV2 = t.load("src/server/VenueV2.luau")

	local layout = VenueLayout.get("redesign")
	local cfg = Config.ArenaCrowd
	local B = VenueBlockout
	local a = layout.arena
	local plan = CrowdPlan.build(layout, cfg)
	local members = plan.members

	-- The plan ---------------------------------------------------------------------------------------
	t.check("the crowd is at most 160 fans", #members <= cfg.Budget and cfg.Budget == 160)
	t.check("and a real crowd (at least 120)", #members >= 120)
	t.equal("tiers plus balcony make up the crowd", plan.tiers + plan.balcony, #members)
	t.check("the balcony row stays under its cap", plan.balcony <= cfg.BalconyMax)
	t.check("the row step starts at the minimum and only widens", plan.step >= cfg.MinSpacing - 1e-9)
	local again = CrowdPlan.build(layout, cfg)
	local same = #again.members == #members
	for i, m in members do
		same = same and again.members[i].x == m.x and again.members[i].z == m.z and again.members[i].yaw == m.yaw
	end
	t.check("the plan is deterministic", same)

	local ids, tiers = {}, { [0] = 0, 0, 0, 0 }
	local sides = {}
	for _, m in members do
		t.check(m.id .. " is unique", ids[m.id] == nil)
		ids[m.id] = true
		tiers[m.tier] += 1
		sides[m.side] = (sides[m.side] or 0) + 1
		t.check(m.id .. " has a template and a tint", m.variant >= 1 and m.variant <= #cfg.Templates and m.tint >= 1 and m.tint <= cfg.PaletteSize)
		t.check(
			m.id .. " has a scale of 0.92 to 1.08, a phase and a wave",
			m.scale >= 0.92 and m.scale <= 1.08 and m.phase >= 0 and m.phase < 1 and m.wave >= 0 and m.wave <= 1
		)
	end
	for _, side in { "West", "East", "SouthWest", "SouthEast", "Balcony" } do
		t.check("fans stand on the " .. side, (sides[side] or 0) >= 20)
	end
	for tier = 1, 3 do
		t.check("every tier has fans (tier " .. tier .. ")", tiers[tier] >= 20)
	end

	-- Every tier fan stands on the tier it belongs to, outside the pit and the mouth.
	for _, m in members do
		if m.tier > 0 then
			local top, kind = B.surfaceAt(layout, m.x, m.z)
			t.check(
				("%s stands on a tier (%s)"):format(m.id, tostring(kind)),
				top ~= nil and string.find(kind, "tier:", 1, true) == 1 and math.abs(top - m.y) < 1e-6
			)
			t.check(m.id .. " is on tier " .. m.tier, kind == ("tier:%s:%d"):format(m.side, m.tier))
		else
			t.check(m.id .. " stands on the balcony deck", math.abs(m.y - a.balconyY) < 1e-6 and B.contains(a.balcony, m.x, m.z))
		end
	end

	-- Packed, not stacked: no two fans closer than 1.4 studs (a body is about 1.6 across), none on an NPC spot.
	local nearest = math.huge
	for i = 1, #members do
		for j = i + 1, #members do
			local d = math.sqrt((members[i].x - members[j].x) ^ 2 + (members[i].z - members[j].z) ^ 2)
			nearest = math.min(nearest, d)
		end
	end
	t.check(("fans are at least 1.4 studs apart (nearest %.2f)"):format(nearest), nearest >= 1.4)
	local nearestSpot = math.huge
	for _, m in members do
		for _, spot in layout.hooks.crowdSpots do
			nearestSpot = math.min(nearestSpot, math.sqrt((m.x - spot.x) ^ 2 + (m.z - spot.z) ^ 2))
		end
	end
	t.check(("no fan stands on an NPC crowd spot (nearest %.2f)"):format(nearestSpot), nearestSpot >= 1.7 - 1e-9)
	t.equal("the 36 NPC crowd spots are untouched", #layout.hooks.crowdSpots, 36)

	-- Every fan faces the middle of the stage: the point between the two stage marks, where the contestants stand and the
	-- cutscene cameras look (MogShots.context). Checked from the yaw as a facing vector (a CFrame turned by `yaw` about Y looks
	-- along (-sin, -cos) when the mesh's front is -Z), so it does not share CrowdPlan's own maths. Daniel, 2026-11-02: no fan may
	-- look off-centre; the limit is 3 degrees, and the default jitter is 0.
	local marks = layout.hooks.stageMarks
	local focusX, focusZ = (marks[1].x + marks[2].x) / 2, (marks[1].z + marks[2].z) / 2
	local worst, sum = 0, 0
	for _, m in members do
		local fx, fz = -math.sin(math.rad(m.yaw)), -math.cos(math.rad(m.yaw))
		local dx, dz = focusX - m.x, focusZ - m.z
		local len = math.sqrt(dx * dx + dz * dz)
		local err = math.deg(math.acos(math.clamp((fx * dx + fz * dz) / len, -1, 1)))
		worst = math.max(worst, err)
		sum += err
	end
	t.check(("every fan faces the stage centre within 3 degrees (worst %.2f, mean %.2f)"):format(worst, sum / #members), worst <= 3)
	t.check("the configured jitter fits that limit", (cfg.YawJitter or 0) <= 2)

	-- Nothing stands near a balcony camera spot or where a ramp lands.
	for _, m in members do
		if m.tier == 0 then
			for _, spot in layout.hooks.cameraSpots do
				if spot.from.y > a.balconyY then
					t.check(m.id .. " is 8 or more from CameraSpot_" .. spot.name, (m.x - spot.from.x) ^ 2 + (m.z - spot.from.z) ^ 2 >= 64 - 1e-6)
				end
			end
			for _, path in { a.balconyRampPaths.West, a.balconyRampPaths.East } do
				local last = path[#path]
				t.check(m.id .. " is 7 or more from a ramp landing", (m.x - last.x) ^ 2 + (m.z - last.z) ^ 2 >= 49 - 1e-6)
			end
		end
	end

	-- Cheers wave outward: a fan far from the stage has a larger `wave` than one near it.
	local nearWave, farWave = math.huge, 0
	for _, m in members do
		nearWave, farWave = math.min(nearWave, m.wave), math.max(farWave, m.wave)
	end
	t.check("the wave runs from 0 at the fan nearest the stage to 1 at the farthest", nearWave == 0 and farWave == 1)

	-- The motion maths -------------------------------------------------------------------------------------
	local phases, spread = {}, true
	for i = 1, 160 do
		local p = CrowdMotion.phase(i, 0.137)
		spread = spread and p >= 0 and p < 1
		phases[math.floor(p * 40)] = (phases[math.floor(p * 40)] or 0) + 1
	end
	t.check("phases stay in [0, 1)", spread)
	local used = 0
	for _, n in phases do
		used += 1
		t.check("no phase bucket holds more than 8 of 160 fans", n <= 8)
	end
	t.equal("and the phases cover every bucket of 40", used, 40)
	t.equal("phase is deterministic", CrowdMotion.phase(7, 0.5), CrowdMotion.phase(7, 0.5))

	local lowest, highest = math.huge, -math.huge
	for i = 0, 200 do
		local h = CrowdMotion.bobHeight(i * 0.05, 0.3, cfg)
		lowest, highest = math.min(lowest, h), math.max(highest, h)
	end
	t.check("the idle bob stays between 0 and its height", lowest >= -1e-9 and highest <= cfg.BobHeight + 1e-9 and highest > cfg.BobHeight * 0.9)
	t.check("two phases bob out of step", math.abs(CrowdMotion.bobHeight(1.0, 0.1, cfg) - CrowdMotion.bobHeight(1.0, 0.6, cfg)) > 0.01)
	t.check("the sway stays within its degrees", math.abs(CrowdMotion.swayDegrees(3.3, 0.2, cfg)) <= cfg.SwayDeg + 1e-9)

	-- The cheer's envelope: nothing before it, a rise, a hold, a fall to nothing, then nothing.
	local function env(at: number, delay: number?): number
		return CrowdMotion.cheerEnvelope(at, 10, 4, 0.8, delay or 0, cfg)
	end
	t.equal("nothing before the cheer", env(9.9), 0)
	t.equal("nothing at its first instant", env(10), 0)
	t.check("it rises over the attack", env(10 + cfg.CheerAttack / 2) > 0 and env(10 + cfg.CheerAttack / 2) < 0.8)
	t.check("and holds its strength", math.abs(env(10 + cfg.CheerAttack + 0.5) - 0.8) < 1e-9)
	t.check("then falls", env(14 - cfg.CheerRelease / 2) < 0.8 and env(14 - cfg.CheerRelease / 2) > 0)
	t.equal("and is gone at its end", env(14), 0)
	t.equal("and after", env(20), 0)
	t.equal("a fan the wave has not reached yet is still", env(10.5, 1), 0)
	t.check("and joins in once it arrives", env(11.5, 1) > 0)
	t.check("a later fan is behind an earlier one", env(10.4, CrowdMotion.waveDelay(0.1, cfg)) > env(10.4, CrowdMotion.waveDelay(0.9, cfg)))
	t.equal("a wave delay is 0 at the stage", CrowdMotion.waveDelay(0, cfg), 0)
	t.equal("and the wave time at the far side", CrowdMotion.waveDelay(1, cfg), cfg.WaveSeconds)
	t.equal("the delay is clamped", CrowdMotion.waveDelay(3, cfg), cfg.WaveSeconds)
	local monotone = true
	local previous = -1
	for i = 0, 20 do
		local d = CrowdMotion.waveDelay(i / 20, cfg)
		monotone = monotone and d >= previous
		previous = d
	end
	t.check("the delay grows with the distance", monotone)

	-- Overlapping cheers take the strongest, never above 1.
	local both = { { startAt = 10, seconds = 4, strength = 0.8 }, { startAt = 10, seconds = 4, strength = 1 } }
	t.check("two cheers at once give the strongest", math.abs(CrowdMotion.cheerLevel(10.6, both, 0, cfg) - 1) < 1e-9)
	t.equal("no cheers, no level", CrowdMotion.cheerLevel(10.6, {}, 0, cfg), 0)

	-- The pose: idle bob at level 0, a jump at a full cheer.
	local idle = CrowdMotion.pose(5, 0.25, 0, cfg)
	t.check("at rest a fan only bobs", idle.dy <= cfg.BobHeight + 1e-9 and idle.stretch == 0)
	local topOfJump, tallest = 0, 0
	for i = 0, 100 do
		local p = CrowdMotion.pose(i * 0.02, 0.25, 1, cfg)
		topOfJump = math.max(topOfJump, p.dy)
		tallest = math.max(tallest, p.stretch)
	end
	t.check("a full cheer jumps nearly to the jump height and never past it", topOfJump <= cfg.CheerJump + 1e-9 and topOfJump > cfg.CheerJump * 0.9)
	t.check("the arms stretch up to the stretch limit", tallest <= cfg.CheerStretch + 1e-9 and tallest > cfg.CheerStretch * 0.9)
	t.check("a half cheer jumps less", CrowdMotion.pose(0.3, 0.25, 0.5, cfg).dy <= cfg.CheerJump * 0.5 + cfg.BobHeight + 1e-9)

	-- The update loop body: in range moves, out of range or low quality rests, a cheer jumps.
	local base = roblox.CFrame.new(0, 10, 0)
	local function member(distance: number, wave: number): any
		return {
			part = { CFrame = base, Size = roblox.Vector3.new(2, 4, 1) },
			base = base,
			size = roblox.Vector3.new(2, 4, 1),
			phase = 0.25,
			wave = wave,
			moving = false,
		}
	end
	local near, far = member(30, 0), member(120, 0)
	far.base = roblox.CFrame.new(120, 10, 0)
	far.part.CFrame = far.base
	local camera = roblox.Vector3.new(0, 10, 0)
	CrowdMotion.stepMembers({ near, far }, 3.3, camera, {}, cfg, true)
	t.check("a fan in range moves", near.moving and near.part.CFrame ~= base)
	t.check("a fan 120 studs out stays at rest", not far.moving and far.part.CFrame == far.base)
	CrowdMotion.stepMembers({ near }, 3.3, camera, {}, cfg, false)
	t.check("at low graphics quality it goes back to rest", not near.moving and near.part.CFrame == base and near.part.Size == near.size)
	local cheering = member(0, 0)
	local top = 0
	for i = 0, 60 do
		CrowdMotion.stepMembers({ cheering }, 20 + i * 0.05, camera, { { startAt = 20, seconds = 4, strength = 1 } }, cfg, true)
		top = math.max(top, cheering.part.CFrame.Position.Y - 10)
	end
	t.check("a cheering fan jumps well above the idle bob", top > cfg.BobHeight * 3 and top <= cfg.CheerJump + 1e-6)
	t.check("and grows with its arms up", cheering.part.Size.Y >= cheering.size.Y)

	-- The cheers the mog's own messages set off.
	t.check("start is a ripple", CrowdMotion.cheerFor("start") ~= nil and CrowdMotion.cheerFor("start").strength < 0.5)
	t.check("a round result is a cheer", CrowdMotion.cheerFor("roundResult").strength > 0.5)
	t.equal("the retired reveal cue is gone", CrowdMotion.cheerFor("reveal"), nil)
	t.check(
		"over is the big one",
		CrowdMotion.cheerFor("over").strength == 1 and CrowdMotion.cheerFor("over").seconds > CrowdMotion.cheerFor("roundResult").seconds
	)
	t.equal("a read does not cheer", CrowdMotion.cheerFor("read"), nil)
	t.equal("neither does nothing", CrowdMotion.cheerFor(nil), nil)

	-- The gates: quality, range and update rate.
	t.check("nothing animates at quality 1, 2 or 3", not CrowdMotion.animates(1, cfg) and not CrowdMotion.animates(2, cfg) and not CrowdMotion.animates(3, cfg))
	t.check("it animates from quality 4 and on Automatic", CrowdMotion.animates(4, cfg) and CrowdMotion.animates(10, cfg) and CrowdMotion.animates(0, cfg))
	t.check("a fan 80 studs away animates and one at 80.1 does not", CrowdMotion.inRange(80, cfg) and not CrowdMotion.inRange(80.1, cfg))
	t.equal("the loop runs at 10 Hz", CrowdMotion.interval(cfg), 0.1)
	t.check("and never faster even if the config asks", CrowdMotion.interval({ UpdateHz = 60 }) >= 0.1)
	t.check("the config's own rate is 10 or less", cfg.UpdateHz <= 10 and cfg.Range == 80 and cfg.MinQuality == 4)

	-- The dresser ---------------------------------------------------------------------------------------------
	local function fake(name: string, size: any): any
		local model = roblox.Instance.new("Model")
		model.Name = name
		model:SetAttribute("Front", "-Z")
		local part = roblox.Instance.new("MeshPart")
		part.Name = "body_geom"
		part.TextureID = "rbxassetid://1"
		part.Size = roblox.Vector3.new(size[1], size[2], size[3])
		part.CFrame = roblox.CFrame.new(0, size[2] / 2, 0)
		part.Parent = model
		return model
	end
	local kit = { CrowdFanA = fake("CrowdFanA", { 2.2, 2.6, 0.9 }), CrowdFanB = fake("CrowdFanB", { 1.8, 2.4, 1.1 }) }
	local OFFSET = Config.Venue.StagedOffsetX
	local root = VenueV2.build(roblox.Instance.new("Folder"), OFFSET, true)
	local arena = root.Arcade:FindFirstChild("MogArena_Staged")
	local none, missing = Dress.dressCrowd(arena, { off = OFFSET, layout = layout, staged = true }, function()
		return nil
	end)
	t.equal("without the kit there are no fans", none, 0)
	t.equal("and both templates are named as missing", #missing, 2)
	local count = Dress.dressCrowd(arena, { off = OFFSET, layout = layout, staged = true }, function(name)
		return kit[name]
	end)
	t.equal("the dresser builds exactly the planned fans", count, #members)
	local fans = arena:FindFirstChild("Fans")
	t.check("they are one Model called Fans in the arena group, apart from Dress", fans ~= nil and fans.ClassName == "Model" and fans.Parent == arena)
	t.equal("the Fans model carries the tag at the cutover (staged: an attribute)", fans:GetAttribute("CutoverTag"), cfg.Tag)
	local parts, bad, lights, scaleBad = 0, 0, 0, 0
	for _, d in fans:GetDescendants() do
		if d:IsA("BasePart") then
			parts += 1
			if d.CanCollide or d.CanQuery or d.CanTouch or not d.Anchored then
				bad += 1
			end
			if d.ClassName ~= "MeshPart" then
				bad += 1
			end
			if math.abs(d.Size.Y - cfg.Height) > cfg.Height * 0.09 then
				scaleBad += 1
			end
		elseif d:IsA("Light") then
			lights += 1
		end
	end
	t.equal("the crowd is its own count of MeshParts", parts, #members)
	t.check("which is inside the crowd's 160", parts <= 160)
	t.equal("none collides, is queried, touched or moves, and all are MeshParts", bad, 0)
	t.equal("each fan stands about the configured height", scaleBad, 0)
	t.equal("the crowd has no lights", lights, 0)
	local tinted = 0
	for _, d in fans:GetChildren() do
		if d:FindFirstChildOfClass("SurfaceAppearance") then
			tinted += 1
		end
	end
	t.equal("every fan has its own tint (a SurfaceAppearance over the mesh's texture)", tinted, #members)
	local one = fans:FindFirstChild("Fan_001")
	t.check("a fan carries its phase and wave for the client", one ~= nil and one:GetAttribute("Phase") ~= nil and one:GetAttribute("Wave") ~= nil)
	local function arenaParts(): number
		local n = 0
		for _, d in arena:GetDescendants() do
			if d:IsA("BasePart") and not d:FindFirstAncestor("Fans") then
				n += 1
			end
		end
		return n
	end
	-- At the cutover the Fans model gets the tag the client finds it by (and not before).
	local function tagged(inst: any): boolean -- the test loader keeps an instance's tags in this attribute
		return string.find(inst:GetAttribute("__tags") or "", cfg.Tag, 1, true) ~= nil
	end
	local liveFans = arena:FindFirstChild("Fans")
	t.check("staged: the Fans model is not tagged yet", not tagged(liveFans))
	VenueV2.tagLandmarks(root)
	t.check("the cutover's tagging gives it the crowd tag, wherever the arena group is named", tagged(liveFans))
	local before = arenaParts()
	Dress.dressCrowd(arena, { off = OFFSET, layout = layout, staged = true }, function(name)
		return kit[name]
	end)
	t.equal("dressing the crowd twice replaces it", #arena:GetChildren() > 0 and arenaParts(), before)
	local fanModels = 0
	for _, c in arena:GetChildren() do
		if c.Name == "Fans" then
			fanModels += 1
		end
	end
	t.equal("and leaves one Fans model", fanModels, 1)
end
