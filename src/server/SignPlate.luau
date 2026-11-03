--!nonstrict
-- Builds a world sign plate (Shared/SignStyle) that fills the sign area of a generated mesh, or a sign board of the
-- venue's own: ONE thin invisible Part laid on the surface, whose SurfaceGui draws everything: a rounded bezel in the
-- accent colour, a rounded plate inside it (a soft top-light gradient, so it looks lit) and the name in the theme's
-- font: a neon plate (deep navy, glowing identity-colour bezel and lettering) in every zone; the cream plate is kept but
-- reserved, no zone asks for it (Daniel 2026-11-02). The part is invisible so the gui's rounded corners show the mesh's own panel behind them instead of a square
-- of another colour. One SurfaceGui per plate (the venue's budget counts those), no extra parts.

local SignStyle = require(script.Parent:FindFirstChild("SignStyle") or game.ReplicatedStorage.Shared.SignStyle)

local SignPlate = {}

local function corner(parent: Instance, frac: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(frac, 0)
	c.Parent = parent
end

-- The gui of one face. `size` is the part's X and Y in studs; `look` the colours (SignStyle.colors); `shown` the text
-- (with a newline for two lines); `line` the height of a line in studs (decides nothing here, it is kept as an
-- attribute so the readability checks can read it back).
local function addFace(
	part: BasePart,
	face: Enum.NormalId,
	shown: string,
	line: number,
	look: any,
	fontName: string,
	ppsCap: number?,
	round: number,
	fill: number,
	tinted: boolean?
)
	local w, h = part.Size.X, part.Size.Y
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignPlate"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = SignStyle.pixelsPerStud(w, h, ppsCap)
	gui.LightInfluence = 0
	gui.Brightness = if look.theme == "neon" then 1.4 else 1.15
	gui.ZOffset = 0
	gui.Parent = part
	gui:SetAttribute("Line", line)

	local bezelW = h * SignStyle.BezelFrac / w -- (as a share of the width) and of the height:
	local bezelH = SignStyle.BezelFrac
	local outer = Instance.new("Frame")
	outer.Name = "Bezel"
	outer.Size = UDim2.fromScale(1, 1)
	outer.BackgroundColor3 = look.bezel
	outer.BorderSizePixel = 0
	outer.Parent = gui
	corner(outer, round)

	local inner = Instance.new("Frame")
	inner.Name = "Face"
	inner.Position = UDim2.fromScale(bezelW, bezelH)
	inner.Size = UDim2.fromScale(1 - 2 * bezelW, 1 - 2 * bezelH)
	-- (a UIGradient multiplies the frame's colour: the usual plate is plate x plateTop, a very deep navy. A tinted plate is drawn by the
	-- gradient alone, so its deep magenta shows as itself instead of as black.)
	inner.BackgroundColor3 = if tinted then Color3.new(1, 1, 1) else look.plate -- palette-exempt: pure white (no tint) and the pure black letter shadow
	inner.BorderSizePixel = 0
	inner.Parent = outer
	corner(inner, round * 0.8)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(look.plateTop, look.plate)
	gradient.Parent = inner

	local function label(name: string, color: Color3, offset: number, zIndex: number): TextLabel
		local text = Instance.new("TextLabel")
		text.Name = name
		text.BackgroundTransparency = 1
		text.AnchorPoint = Vector2.new(0.5, 0.5)
		text.Position = UDim2.fromScale(0.5 + offset, 0.5 + offset * 2)
		text.Size = UDim2.fromScale(1 - 0.12 / 1, fill)
		text.Text = shown
		text.TextScaled = true
		text.TextWrapped = true
		text.Font = Enum.Font[fontName]
		text.TextColor3 = color
		text.TextYAlignment = Enum.TextYAlignment.Center
		text.ZIndex = zIndex
		text.Parent = inner
		return text
	end
	if look.theme == "neon" then
		-- tube lettering as on the section blades: a soft dark shadow under the letters, a glow stroke in the accent round them,
		-- and a thin glow line just inside the bezel
		local shadow = label("Shadow", Color3.new(0, 0, 0), 0.008, 1) -- palette-exempt: pure white (no tint) and the pure black letter shadow
		shadow.TextTransparency = 0.25
		local main = label("Text", look.letter, 0, 2)
		local glow = Instance.new("UIStroke")
		glow.Color = look.glow
		glow.Transparency = if tinted then 0.35 else 0.55 -- a tinted plate (the photo corner) glows harder: neon tube lettering, not text on a dark rectangle
		glow.Thickness = if tinted then 2.5 else 1.5
		glow.Parent = main
		local edge = Instance.new("UIStroke")
		edge.Color = look.glow
		edge.Transparency = 0.6
		edge.Thickness = 1
		edge.Parent = inner
	else
		local main = label("Text", look.letter, 0, 2)
		local stroke = Instance.new("UIStroke")
		stroke.Color = look.shade
		stroke.Transparency = 0.82
		stroke.Thickness = 1
		stroke.Parent = main
	end
end

-- Makes the plate. `opts`:
--   parent, name, cf (the plate's centre; its +Z is the way the sign faces, as for a station), area = { w, h } (the
--   mesh's sign area in studs), text, accent (Color3), areaColor (the colour of the mesh's own sign area),
--   zone (the zone the sign stands in: SignStyle.themeFor picks the theme, "neon" for every zone; default neon),
--   font (default: the theme's), faces ({ "Front" } by default; "Back" too for a double-sided board),
--   minLine (studs; shorten the name if it can't be set this tall), thick, inset, ppsCap,
--   tint (neon: how much of the accent the plate takes, default 0.07), fill (the letters' share of the plate's height, default SignStyle.TextFill)
-- Returns the part and { text, line, look, w, h }.
function SignPlate.make(opts: any): (BasePart, any)
	local theme = SignStyle.themeFor(opts.zone)
	local fontName = if opts.font then SignStyle.Fonts[opts.font] else SignStyle.fontFor(theme)
	local w, h = SignStyle.fit(opts.area[1], opts.area[2], opts.inset)
	local look = SignStyle.colors(opts.accent, opts.areaColor, theme, opts.tint)
	local fill = opts.fill or SignStyle.TextFill
	local textW, textH = SignStyle.textArea(w, h, fill)
	local shown, line
	if opts.minLine then
		shown, line = SignStyle.shorten(opts.text, textW, textH, opts.minLine, fontName)
		shown, line = SignStyle.fitText(shown, textW, textH, fontName)
	else
		shown, line = SignStyle.fitText(opts.text, textW, textH, fontName)
	end
	local part = Instance.new("Part")
	part.Name = opts.name or "SignPlate"
	part.Size = Vector3.new(w, h, opts.thick or 0.05)
	part.CFrame = opts.cf
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Massless = true
	part:SetAttribute("LineHeight", line)
	part:SetAttribute("Text", shown)
	for _, face in opts.faces or { "Front" } do
		addFace(part, (Enum.NormalId :: any)[face], shown, line, look, fontName, opts.ppsCap, opts.round or SignStyle.CornerFrac, fill, opts.tint ~= nil)
	end
	part.Parent = opts.parent
	part:SetAttribute("Theme", theme)
	return part, { text = shown, line = line, look = look, w = w, h = h, theme = theme }
end

return SignPlate
