--!nonstrict
-- The claw's art, drawn in code (R-0074): the claw box of the reveal (a cabinet window with a rail, a pile of 12 equal capsules and a steel
-- claw) and the cabinet fronts of the list. UI.make frames only: no PNG and no asset. The motion is not here: shared/ClawReveal says
-- where everything is at time t, and `apply` puts the parts there. Nothing moves when nothing calls `apply`.
--
-- Capsule halves are clipped frames that move apart, never rotated (clipping fails on rotated frames). Glows are stacked discs
-- (UIGradient is linear only).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ClawReveal = require(Shared.ClawReveal)
local Config = require(Shared.Config)
local Palette = require(Shared.VenuePalette)
local UI = require(script.Parent.UI)

local ClawArt = {}

local C = Config.ClawReveal
local MID = C.Grid / 2 -- the middle of the claw box, in grid units
local HALO_SCALE = { 2.2, 1.8, 1.45 } -- the held capsule's three halo discs, as multiples of its size
local HALO_ALPHA = { 0.25, 0.15, 0.08 } -- and how strong each glows at full light

-- The tier looks (the same in the list and the reveal): Basic chrome, Epic pink, Super Epic double gold and pink, Season 1 a thin cyan
-- line on a violet shell. Shells are darkened so they stay clear of the Common grey and the Legendary gold of the lit capsule.
ClawArt.Tiers = {
	basic = { trim = Palette.Steel, trim2 = nil, shell = Palette.Chain:Lerp(Palette.Ink, 0.25), seam = Palette.Steel, bulb = Palette.Steel, thin = false },
	epic = { trim = Palette.Magenta, trim2 = nil, shell = Palette.Chain:Lerp(Palette.Magenta, 0.2), seam = Palette.Pink, bulb = Palette.Pink, thin = false },
	super = {
		trim = Palette.Gold,
		trim2 = Palette.Magenta,
		shell = Palette.GoldDeep:Lerp(Palette.Ink, 0.25),
		seam = Palette.Gold,
		bulb = Palette.Gold,
		thin = false,
	},
	season = { trim = Palette.Cyan, trim2 = nil, shell = Palette.Violet, seam = Palette.Cyan, bulb = Palette.Cyan, thin = true },
}

local function lookOf(tier: string): any
	return ClawArt.Tiers[tier] or ClawArt.Tiers.basic
end

local function part(parent: Instance, name: string, props: { [string]: any }, round: boolean?): Frame
	local base = { Name = name, BorderSizePixel = 0, Active = false, Parent = parent }
	for k, v in props do
		base[k] = v
	end
	local f = UI.make("Frame", base)
	if round then
		UI.make("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = f })
	end
	return f
end

local function px(n: number): number
	return math.floor(n + 0.5)
end

-- A capsule of `d` pixels. The body is a shell-coloured circle; the lower half is a clipped copy in the seam's lighter tone; the dome is
-- a second clipped half that carries the light. Returns the parts the reveal moves.
local function capsule(parent: Instance, name: string, d: number, tier: any, opts: any?): any
	local detailed = opts and opts.detailed
	-- every size is a fraction of the root, so the root's Size squashes and scales the whole capsule
	local root = part(parent, name, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(d, d), BackgroundTransparency = 1 })
	local bottom =
		part(root, "Bottom", { Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.5), BackgroundTransparency = 1, ClipsDescendants = true })
	part(bottom, "Shell", { Position = UDim2.fromScale(0, -1), Size = UDim2.fromScale(1, 2), BackgroundColor3 = tier.shell }, true)
	local top = part(root, "Top", { Size = UDim2.fromScale(1, 0.5), BackgroundTransparency = 1, ClipsDescendants = true })
	part(top, "Dome", { Size = UDim2.fromScale(1, 2), BackgroundColor3 = tier.shell:Lerp(Palette.Steel, 0.45) }, true)
	local api = { root = root, top = top, bottom = bottom }
	if detailed then
		api.light = part(top, "Light", { Size = UDim2.fromScale(1, 2), BackgroundColor3 = Palette.Gold, BackgroundTransparency = 1 }, true)
	end
	part(top, "Gloss", {
		Position = UDim2.fromScale(0.2, 0.2),
		Size = UDim2.fromScale(0.22, 0.2),
		BackgroundColor3 = UI.Colors.White,
		BackgroundTransparency = 0.55,
		Rotation = -30,
	}, true)
	return api
end

-- The claw head: a hub, a cable and two prongs that hinge on their own centres (a transparent square holds each prong, so its Rotation
-- pivots at the hinge). Returns the parts the reveal moves.
local function clawHead(parent: Instance, u: number, tier: any): any
	local rail = C.RailY
	local cable = part(parent, "Cable", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(MID * u, rail * u),
		Size = UDim2.fromOffset(px(3 * u), px(22 * u)),
		BackgroundColor3 = Palette.Chain,
	})
	local hub = part(parent, "Hub", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(MID * u, 52 * u),
		Size = UDim2.fromOffset(px(28 * u), px(14 * u)),
		BackgroundColor3 = Palette.Steel,
	}, false)
	UI.make("UICorner", { CornerRadius = UDim.new(0, px(4 * u)), Parent = hub })
	UI.make("UIStroke", { Color = Palette.Ink, Thickness = 2, Parent = hub })
	part(
		hub,
		"Stripe",
		{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.8, 0, 0, 3), BackgroundColor3 = tier.trim }
	)
	local prongs = {}
	for i, side in { -1, 1 } do
		local arm = px(24 * u)
		local holder =
			part(parent, "Prong" .. i, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(arm * 2, arm * 2), BackgroundTransparency = 1 })
		-- the arm hangs from the hinge (the holder's centre), the hook turns in at the bottom
		part(holder, "Arm", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(px(4 * u), arm),
			BackgroundColor3 = Palette.Steel,
		})
		part(holder, "Hook", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, -side * px(3.5 * u), 0.5, arm),
			Size = UDim2.fromOffset(px(9 * u), px(4 * u)),
			Rotation = side * 25,
			BackgroundColor3 = Palette.Steel,
		}, true)
		prongs[i] = { holder = holder, side = side }
	end
	return { cable = cable, hub = hub, prongs = prongs }
end

-- The reveal's claw box. `size` is the box side in pixels, `tier` a ClawArt.Tiers key, `rarity` the server's rarity, `pickX` the grid x of
-- the capsule the claw takes, `makePet(parent, px)` draws the prize (the screen's item art). Returns { frame, apply, count, destroy }.
function ClawArt.box(parent: Instance, size: number, tier: string, rarity: string, pickX: number, makePet: (Instance, number) -> GuiObject): any
	local u = size / C.Grid
	local look = lookOf(tier)
	local color = ClawReveal.capsuleColor(rarity)
	local box = part(parent, "ClawBox", { Size = UDim2.fromOffset(size, size), BackgroundColor3 = Palette.Ink, ClipsDescendants = true })
	box.Active = false
	UI.make("UICorner", { CornerRadius = UDim.new(0, 14), Parent = box })
	UI.make("UIStroke", { Color = look.trim, Thickness = if look.thin then 2 else 4, Parent = box })
	part(box, "Window", { Position = UDim2.fromOffset(0, 0), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Palette.Wall })
	part(
		box,
		"Floor",
		{ AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, px(24 * u)), BackgroundColor3 = Palette.Carpet }
	)
	part(box, "Rail", { Position = UDim2.fromOffset(0, px((C.RailY - 3) * u)), Size = UDim2.new(1, 0, 0, px(6 * u)), BackgroundColor3 = Palette.Chain })
	-- marquee bulbs: static, they turn the rarity colour once at the pop
	local bulbs = {}
	for i = 1, 9 do
		bulbs[i] = part(box, "Bulb" .. i, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(px((i - 0.5) * size / 9), px(10 * u)),
			Size = UDim2.fromOffset(px(8 * u), px(8 * u)),
			BackgroundColor3 = look.bulb,
		}, true)
	end
	-- the pile: 12 capsules, one drawing, nothing else lights; the one the claw takes is hidden from the grab (the held copy carries on)
	local pile = {}
	local d = px(C.CapsuleSize * u)
	local pickIndex
	for i, cap in ClawReveal.pile() do
		local c = capsule(box, "Pile" .. i, d, look)
		c.root.Position = UDim2.fromOffset(px(cap.x * u), px(cap.y * u))
		pile[i] = c.root
		if cap.row == 1 and math.abs(cap.x - pickX) < 0.5 then
			pickIndex = i
		end
	end
	-- the held capsule: halves, the light, the core, a halo (three stacked discs) and the rarity pips
	local halo = {}
	for i, grow in { 2.2, 1.8, 1.45 } do
		halo[i] = part(
			box,
			"Halo" .. i,
			{ AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(px(d * grow), px(d * grow)), BackgroundColor3 = color, BackgroundTransparency = 1 },
			true
		)
	end
	local held = capsule(box, "Held", d, look, { detailed = true })
	held.light.BackgroundColor3 = color
	local core = part(held.root, "Core", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(px(d * 0.3), px(d * 0.3)),
		BackgroundColor3 = UI.Colors.White,
		BackgroundTransparency = 1,
	}, true)
	local pipBox = part(held.root, "Pips", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.16),
		Size = UDim2.fromOffset(px(ClawReveal.pips(rarity) * 7 * u), px(5 * u)),
		BackgroundTransparency = 1,
	})
	pipBox:SetAttribute("IntendedOverlap", "rarity pips over the lit capsule")
	for i = 1, ClawReveal.pips(rarity) do
		part(
			pipBox,
			"Pip" .. i,
			{ Position = UDim2.fromOffset(px((i - 1) * 7 * u), 0), Size = UDim2.fromOffset(px(5 * u), px(5 * u)), BackgroundColor3 = color, Visible = false },
			true
		)
	end
	-- rays and sparks (Legendary only)
	local rays = {}
	if rarity == "Legendary" then
		for i = 1, C.RayCount do
			local holder =
				part(box, "Ray" .. i, { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(px(150 * u), px(150 * u)), BackgroundTransparency = 1 })
			part(holder, "Beam", {
				AnchorPoint = Vector2.new(0.5, 1),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(px(5 * u), px(70 * u)),
				BackgroundColor3 = UI.Colors.Accent,
				BackgroundTransparency = 1,
			})
			rays[i] = holder
		end
	end
	-- the claw (drawn over the capsules, under the held one)
	local claw = clawHead(box, u, look)
	-- the pet pops out of the capsule
	local pet =
		part(box, "Pet", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(px(70 * u), px(70 * u)), BackgroundTransparency = 1, Visible = false })
	makePet(pet, px(70 * u))
	-- confetti: a pool made once, moved by formula
	local count = math.min(Config.WheelSpin.Burst[rarity] or 8, C.MaxConfetti)
	local confetti = {}
	local tints = { color, UI.Colors.Text, color:Lerp(UI.Colors.White, 0.5), color:Lerp(Palette.Ink, 0.4) }
	for i = 1, count do
		local round = i % 3 == 0
		confetti[i] = part(box, "Confetti" .. i, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(px((if i % 2 == 0 then 8 else 5) * u + 2), px(6 * u + 2)),
			BackgroundColor3 = tints[(i - 1) % #tints + 1],
			Visible = false,
		}, round)
	end
	-- the flash: one frame the size of the box, in the rarity colour (never white)
	local flash = part(box, "Flash", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = color, BackgroundTransparency = 1 })
	UI.make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = flash })
	box:SetAttribute("IntendedOverlap", "reveal burst over the claw box")
	flash:SetAttribute("IntendedOverlap", "reveal burst over the claw box")

	local api = { frame = box }
	local dimmed = { claw = 1, pile = 1 }
	local pipList = pipBox:GetChildren() -- read once: `apply` runs every frame
	local lastPips, lastLit = nil, nil
	api.count = #box:GetDescendants()
	if api.count > C.MaxInstances then
		warn(("[ClawArt] the claw box holds %d instances (the budget is %d)"):format(api.count, C.MaxInstances))
	end

	-- Puts every part where `state` (ClawReveal.stateAt) says.
	function api.apply(state: any)
		local x = state.clawX * u
		claw.cable.Position = UDim2.fromOffset(px(x), px(C.RailY * u))
		claw.cable.Size = UDim2.fromOffset(px(3 * u), math.max(1, px((state.hubY - C.RailY) * u)))
		claw.hub.Position = UDim2.fromOffset(px(x), px(state.hubY * u))
		claw.hub.Size = UDim2.fromOffset(px(28 * u * state.hubSquashX), px(14 * u * state.hubSquashY))
		for _, p in claw.prongs do
			p.holder.Position = UDim2.fromOffset(px(x + p.side * 11 * u), px((state.hubY + 4) * u))
			p.holder.Rotation = -p.side * state.prong
		end
		-- the dims change only in the carry: touch the parts only then
		if state.clawDim ~= dimmed.claw then
			dimmed.claw = state.clawDim
			for _, p in claw.prongs do
				for _, piece in p.holder:GetChildren() do
					piece.BackgroundTransparency = 1 - state.clawDim
				end
			end
		end
		if state.pileDim ~= dimmed.pile then
			dimmed.pile = state.pileDim
			for _, c in pile do
				for _, d2 in c:GetDescendants() do
					if d2.Name == "Shell" or d2.Name == "Dome" then
						d2.BackgroundTransparency = 1 - state.pileDim
					end
				end
			end
		end
		if pickIndex then
			pile[pickIndex].Visible = not state.pickTaken
		end
		-- the held capsule
		local s = state.capsuleScale
		held.root.Visible = state.capsuleShown
		held.root.Position = UDim2.fromOffset(px(state.capsuleX * u), px(state.capsuleY * u))
		held.root.Size = UDim2.fromOffset(px(d * s * state.capsuleSquashX), px(d * s * state.capsuleSquashY))
		held.top.Position = UDim2.new(0, 0, 0, -px(state.partSplit * C.PartLift * u))
		held.bottom.Position = UDim2.new(0, 0, 0.5, px(state.partSplit * C.PartSink * u))
		held.light.BackgroundTransparency = 1 - 0.9 * state.light * state.partAlpha
		core.BackgroundTransparency = 1 - math.min(1, state.core) * 0.9 * state.partAlpha
		core.Size = UDim2.fromOffset(px(d * 0.3 * math.max(state.core, 0.01) * s), px(d * 0.3 * math.max(state.core, 0.01) * s))
		for i, h in halo do
			h.Position = held.root.Position
			local haloSize = px(d * HALO_SCALE[i] * s * (0.6 + 0.4 * state.light))
			h.Size = UDim2.fromOffset(haloSize, haloSize)
			h.BackgroundTransparency = 1 - HALO_ALPHA[i] * state.light * (if state.petScale > 0 then 0 else 1)
		end
		local pipsOn = (state.pips and state.partSplit == 0) == true
		if pipsOn ~= lastPips then -- the pips change a few times in a reveal: write them then, not every frame
			lastPips = pipsOn
			for _, pip in pipList do
				pip.Visible = pipsOn
			end
		end
		-- rays and sparks
		for i, holder in rays do
			holder.Position = UDim2.fromOffset(px(MID * u), px(state.capsuleY * u))
			holder.Rotation = (i - 1) * (360 / C.RayCount) + state.raysTurn
			holder.Beam.BackgroundTransparency = 1 - 0.6 * state.rays
		end
		-- the pet
		pet.Visible = state.petScale > 0
		pet.Position = UDim2.fromOffset(px(MID * u), px(state.petY * u))
		pet.Size = UDim2.fromOffset(px(70 * u * state.petScale), px(70 * u * state.petScale))
		-- confetti
		for i, piece in confetti do
			if state.confettiAge then
				local c = ClawReveal.confetti(i, #confetti, state.confettiAge)
				piece.Visible = c.alpha > 0
				piece.Position = UDim2.fromOffset(px(MID * u + c.x * u), px(state.petY * u + c.y * u))
				piece.Rotation = c.rotation
				piece.BackgroundTransparency = 1 - c.alpha
			else
				piece.Visible = false
			end
		end
		-- bulbs turn the rarity colour once at the pop
		if (state.bulbsLit == true) ~= lastLit then
			lastLit = state.bulbsLit == true
			for _, b in bulbs do
				b.BackgroundColor3 = if lastLit then color else look.bulb
			end
		end
		flash.BackgroundTransparency = 1 - state.flash
	end

	function api.destroy()
		box:Destroy()
	end
	api.apply(ClawReveal.stateAt(ClawReveal.plan(rarity, 1), 0, pickX))
	return api
end

-- A cabinet front for the list: the body in the tier trim, bulbs, a window with 12 mini capsules and a claw, a control deck and a chute.
-- `w` and `h` are pixels; a shut cabinet is empty (the screen lays its veil and lock over it). Returns the frame.
function ClawArt.cabinet(parent: Instance, w: number, h: number, tier: string, shut: boolean?): Frame
	local look = lookOf(tier)
	local body = part(parent, "Cabinet", { Size = UDim2.fromOffset(w, h), BackgroundColor3 = look.shell })
	body:SetAttribute("IntendedOverlap", "claw art: parts of one object")
	UI.make("UICorner", { CornerRadius = UDim.new(0, math.max(4, px(w * 0.1))), Parent = body })
	UI.make("UIStroke", { Color = look.trim, Thickness = if look.thin then 1.5 else 3, Parent = body })
	if look.trim2 then
		local inner = part(body, "Trim2", { Position = UDim2.fromOffset(3, 3), Size = UDim2.new(1, -6, 1, -6), BackgroundTransparency = 1 })
		UI.make("UICorner", { CornerRadius = UDim.new(0, math.max(3, px(w * 0.08))), Parent = inner })
		UI.make("UIStroke", { Color = look.trim2, Thickness = 2, Parent = inner })
	end
	local pad = px(w * 0.1)
	-- marquee bulbs
	local bulbSize = math.max(3, px(w * 0.07))
	for i = 1, 5 do
		part(body, "Bulb" .. i, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new((i - 0.5) / 5, 0, 0, px(pad * 0.7)),
			Size = UDim2.fromOffset(bulbSize, bulbSize),
			BackgroundColor3 = look.bulb,
		}, true)
	end
	local winTop = pad + bulbSize
	local winH = px(h * 0.56)
	local win = part(
		body,
		"Window",
		{ Position = UDim2.fromOffset(pad, winTop), Size = UDim2.new(1, -2 * pad, 0, winH), BackgroundColor3 = Palette.Ink, ClipsDescendants = true }
	)
	UI.make("UICorner", { CornerRadius = UDim.new(0, 4), Parent = win })
	if shut then
		return body
	end
	local ww = w - 2 * pad
	local d = math.max(5, px(ww * 0.17))
	local rows = C.PileRows
	for row, count in rows do
		for i = 1, count do
			local cx = (i - (count + 1) / 2) * (ww * 0.19) + ww / 2
			part(win, "Mini" .. row .. "_" .. i, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(px(cx), px(winH - d * 0.5 - (#rows - row) * d * 0.8 - 2)),
				Size = UDim2.fromOffset(d, d),
				BackgroundColor3 = look.shell:Lerp(Palette.Steel, 0.5),
			}, true)
		end
	end
	-- the claw: a cable, a hub and two prongs
	local cx = ww / 2
	part(win, "Cable", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(px(cx), 0),
		Size = UDim2.fromOffset(2, px(winH * 0.3)),
		BackgroundColor3 = Palette.Steel,
	})
	part(win, "Hub", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromOffset(px(cx), px(winH * 0.3)),
		Size = UDim2.fromOffset(px(ww * 0.22), px(winH * 0.08)),
		BackgroundColor3 = Palette.Steel,
	})
	for i, side in { -1, 1 } do
		part(win, "Prong" .. i, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromOffset(px(cx + side * ww * 0.1), px(winH * 0.37)),
			Size = UDim2.fromOffset(2, px(winH * 0.2)),
			Rotation = side * 18,
			BackgroundColor3 = Palette.Steel,
		})
	end
	-- the control deck: a stick and two buttons, and the chute
	local deckY = winTop + winH + px(h * 0.05)
	part(body, "Stick", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(px(w * 0.3), deckY + px(h * 0.05)),
		Size = UDim2.fromOffset(px(w * 0.1), px(w * 0.1)),
		BackgroundColor3 = look.trim,
	}, true)
	part(body, "ButtonA", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(px(w * 0.55), deckY + px(h * 0.05)),
		Size = UDim2.fromOffset(px(w * 0.09), px(w * 0.09)),
		BackgroundColor3 = UI.Colors.Primary,
	}, true)
	part(body, "ButtonB", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(px(w * 0.72), deckY + px(h * 0.05)),
		Size = UDim2.fromOffset(px(w * 0.09), px(w * 0.09)),
		BackgroundColor3 = look.bulb,
	}, true)
	part(body, "Chute", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -px(h * 0.04)),
		Size = UDim2.fromOffset(px(w * 0.4), px(h * 0.08)),
		BackgroundColor3 = Palette.Ink,
	})
	return body
end

return ClawArt
