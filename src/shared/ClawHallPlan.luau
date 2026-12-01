--!nonstrict
-- The prize claws of the Prize Hall (R-0074, slice C), as plain data: the six claw cabinets in the Reserved_Claw slots and the hero claw
-- on the dais. No instances: Lune tests the part counts, the colours and the words, and server/ClawHallBuild turns the lists into parts.
--
-- A piece is a list of parts in its own frame: the origin is the middle of its footprint on the floor, +Z is its front, +Y is up. A part is
-- { name, shape ("box", "ball"), sx, sy, sz, x, y, z, color (a VenuePalette token), material (a name), pitch?, transparency?, collide?,
-- flash? (the hero's neon: it turns gold on a Legendary win), moving? ("Claw": the parts the hero dips), role? ("prompt") }.
-- The cabinets and the hero are one design at two sizes (the pack: "same family, 1.8x"). Nothing here says what a prize is: the pile is
-- neutral (every capsule equal), so the machine never shows odds (docs/cards/claw-machine.md, decision 5).

local Config = require(script.Parent:FindFirstChild("Config") or game.ReplicatedStorage.Shared.Config)

local ClawHallPlan = {}

-- The three tier looks (the list and the reveal use the same three, client/ClawArt.Tiers): Basic chrome, Epic pink, Super Epic honey and
-- pink. Colours are VenuePalette tokens in the Prize Hall's neon (docs/venue-aesthetic-map.md, `prizeHall`); gold stays for tickets, so the
-- "gold" of Super Epic is the hall's honey (Sun).
ClawHallPlan.Looks = {
	Basic = { shell = "Trim", trim = "Steel", trim2 = "Steel" },
	Epic = { shell = "Plum", trim = "Pink", trim2 = "Pink" },
	SuperEpic = { shell = "Rosewood", trim = "Sun", trim2 = "Pink" },
}
ClawHallPlan.Tiers = { "Basic", "Epic", "SuperEpic" } -- Config.Wheels ids, in order; two cabinets each

ClawHallPlan.CabinetSize = { w = 5.6, d = 5, h = 9.2 } -- studs
ClawHallPlan.HeroSize = { w = 8, d = 6.4, h = 15 }
ClawHallPlan.HeroTier = "Epic" -- pink neon: the gold flash of a Legendary win must read against it (honey or gold trim would not)
ClawHallPlan.Neutral = "Pearl" -- every capsule in a pile
ClawHallPlan.TagAttribute = "ClawTier" -- on a cabinet model: the Config.Wheels id of its look

ClawHallPlan.Words = {
	sign = "PRIZE CLAWS", -- the hero's sign (both faces)
	plinth = "ODDS SHOWN BEFORE EVERY PLAY",
	action = "Play",
	object = "Prize Claws", -- the prompt on every claw reads "Play / Prize Claws"
}

-- The tier of the nth claw slot (Reserved_Claw1 to 6): two of each look, the Basic pair first.
function ClawHallPlan.tierOfSlot(n: number): string
	return ClawHallPlan.Tiers[math.clamp(math.ceil(n / 2), 1, #ClawHallPlan.Tiers)]
end

-- The parts of one machine of size `size` in the look of `tier`. `hero` adds the crown, the held capsule and a bigger pile.
function ClawHallPlan.parts(tier: string, size: any, hero: boolean?): { any }
	local look = ClawHallPlan.Looks[tier]
	local w, d, h = size.w, size.d, size.h
	local baseH = if hero then 3.6 else 3.0
	local out = {}
	local function add(
		name: string,
		shape: string,
		sx: number,
		sy: number,
		sz: number,
		x: number,
		y: number,
		z: number,
		color: string,
		material: string,
		extra: any?
	)
		local p = { name = name, shape = shape, sx = sx, sy = sy, sz = sz, x = x, y = y, z = z, color = color, material = material }
		for k, v in extra or {} do
			p[k] = v
		end
		table.insert(out, p)
	end
	local bodyH = h - baseH
	local midY = baseH + bodyH / 2
	add("Base", "box", w, baseH, d, 0, baseH / 2, 0, look.shell, "SmoothPlastic", { collide = true })
	add("Back", "box", w, bodyH, 0.5, 0, midY, -(d / 2 - 0.25), look.shell, "SmoothPlastic", { collide = true })
	for side, x in { -(w / 2 - 0.25), w / 2 - 0.25 } do
		add("Side" .. side, "box", 0.5, bodyH, d - 0.5, x, midY, 0.25, look.shell, "SmoothPlastic", { collide = true })
	end
	add("Roof", "box", w, 1.2, d, 0, h - 0.6, 0, look.shell, "SmoothPlastic")
	add("Marquee", "box", w - 0.8, 0.45, 0.2, 0, h - 0.6, d / 2 + 0.1, look.trim, "Neon", { flash = true })
	add("Window", "box", w - 1.0, bodyH - 1.2, 0.12, 0, baseH + (bodyH - 1.2) / 2, d / 2 - 0.1, "Violet", "Glass", { transparency = 0.65 })
	add("Deck", "box", w - 0.4, 0.4, 1.8, 0, baseH + 0.1, d / 2 + 0.7, look.trim2, "Neon", { pitch = -12, flash = hero })
	-- the claw: a rail, a head on a cable and two prongs. The hero's head, cable and prongs are the parts that dip.
	local railY = h - 1.6
	local headY = h - 3.0
	local moving = if hero then "Claw" else nil
	add("Rail", "box", w - 1.4, 0.2, 0.3, 0, railY, 0, "Steel", "Metal")
	add("Head", "box", 0.8, 0.5, 0.8, 0, headY, 0, "Steel", "Metal", { moving = moving })
	local cable = railY - (headY + 0.25)
	add("Cable", "box", 0.1, cable, 0.1, 0, headY + 0.25 + cable / 2, 0, "Chain", "Metal", { moving = moving })
	for side, x in { -0.35, 0.35 } do
		add("Prong" .. side, "box", 0.15, 0.9, 0.15, x, headY - 0.7, 0, "Steel", "Metal", { moving = moving })
	end
	-- the pile: every capsule the same neutral colour
	local pile = if hero then 8 else 2
	for i = 1, pile do
		local per = if hero then 4 else 2
		local row = math.floor((i - 1) / per)
		local col = (i - 1) % per
		local span = (w - 2.2) / math.max(per - 1, 1)
		local dia = if hero then 1.5 else 1.0
		local x = if per == 1 then 0 else -(w - 2.2) / 2 + col * span
		add(
			"Pile" .. i,
			"ball",
			dia,
			dia,
			dia,
			x,
			baseH + dia / 2 + (if row == 1 then dia * 0.8 else 0),
			(row % 2) * 0.4 - 0.2,
			ClawHallPlan.Neutral,
			"SmoothPlastic"
		)
	end
	if hero then
		add("Crown", "box", w + 0.4, 0.4, d + 0.4, 0, h + 0.2, 0, look.trim, "Neon", { flash = true })
		add("Capsule", "ball", 1.5, 1.5, 1.5, 0, headY - 1.5, 0, ClawHallPlan.Neutral, "SmoothPlastic", { transparency = 1, moving = "Claw", role = "capsule" })
	else
		add("PromptPart", "box", 3, 1, 2.4, 0, 0.5, d / 2 + 2.0, "Ink", "SmoothPlastic", { transparency = 1, role = "prompt" })
	end
	return out
end

function ClawHallPlan.cabinetParts(tier: string): { any }
	return ClawHallPlan.parts(tier, ClawHallPlan.CabinetSize, false)
end

function ClawHallPlan.heroParts(): { any }
	return ClawHallPlan.parts(ClawHallPlan.HeroTier, ClawHallPlan.HeroSize, true)
end

-- BaseParts the six cabinets and the hero add together (the Prize Hall's budget counts them).
function ClawHallPlan.partCount(cabinets: number): number
	return cabinets * #ClawHallPlan.cabinetParts("Basic") + #ClawHallPlan.heroParts()
end

-- The footprint of a cabinet (w by d) turned by `yaw`: layout coordinates, for the floor checks.
function ClawHallPlan.footprintOf(size: any): (number, number)
	return size.w, size.d
end

-- The dip of the hero claw, as a pure function of time (0 to 1 over Config.VenueClaw.DipSeconds): `depth` 0 to 1 of DipDepth, and whether a
-- capsule is held. The claw goes down for the first 40 percent, closes and holds 10 percent, and lifts the capsule for the last 50 percent.
function ClawHallPlan.dipAt(t: number): (number, boolean)
	local c = Config.VenueClaw
	local x = math.clamp(t, 0, 1)
	if x < c.DownShare then
		local k = x / c.DownShare
		return k * k * (3 - 2 * k), false
	elseif x < c.DownShare + c.HoldShare then
		return 1, false
	end
	local k = (x - c.DownShare - c.HoldShare) / (1 - c.DownShare - c.HoldShare)
	return 1 - k * k * (3 - 2 * k), true
end

return ClawHallPlan
