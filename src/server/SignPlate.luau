--!nonstrict
-- Builds a world sign plate (Shared/SignStyle) that fills the sign area of a generated mesh, or a sign board of the
-- venue's own: ONE thin invisible Part laid on the surface, whose SurfaceGui draws everything: a rounded bezel in the
-- accent colour, a rounded plate inside it (a soft top-light gradient, so it looks lit) and the name in the section's
-- font. The part is invisible so the gui's rounded corners show the mesh's own panel behind them instead of a square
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
local function addFace(part: BasePart, face: Enum.NormalId, shown: string, line: number, look: any, fontName: string, ppsCap: number?, round: number)
	local w, h = part.Size.X, part.Size.Y
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SignPlate"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = SignStyle.pixelsPerStud(w, h, ppsCap)
	gui.LightInfluence = 0
	gui.Brightness = 1.15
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
	inner.BackgroundColor3 = look.plate
	inner.BorderSizePixel = 0
	inner.Parent = outer
	corner(inner, round * 0.8)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new(look.plateTop, look.plate)
	gradient.Parent = inner

	local text = Instance.new("TextLabel")
	text.Name = "Text"
	text.BackgroundTransparency = 1
	text.AnchorPoint = Vector2.new(0.5, 0.5)
	text.Position = UDim2.fromScale(0.5, 0.5)
	text.Size = UDim2.fromScale(1 - 0.12 / 1, SignStyle.TextFill)
	text.Text = shown
	text.TextScaled = true
	text.TextWrapped = true
	text.Font = Enum.Font[fontName]
	text.TextColor3 = look.letter
	text.TextYAlignment = Enum.TextYAlignment.Center
	text.Parent = inner
	local stroke = Instance.new("UIStroke")
	stroke.Color = look.shade
	stroke.Transparency = 0.82
	stroke.Thickness = 1
	stroke.Parent = text
end

-- Makes the plate. `opts`:
--   parent, name, cf (the plate's centre; its +Z is the way the sign faces, as for a station), area = { w, h } (the
--   mesh's sign area in studs), text, accent (Color3), areaColor (the colour of the mesh's own sign area),
--   font ("arcade" or "warm"), faces ({ "Front" } by default; "Back" too for a double-sided board),
--   minLine (studs; shorten the name if it can't be set this tall), thick, inset, ppsCap
-- Returns the part and { text, line, look, w, h }.
function SignPlate.make(opts: any): (BasePart, any)
	local fontName = SignStyle.Fonts[opts.font or "arcade"]
	local w, h = SignStyle.fit(opts.area[1], opts.area[2], opts.inset)
	local look = SignStyle.colors(opts.accent, opts.areaColor)
	local textW, textH = SignStyle.textArea(w, h)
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
		addFace(part, (Enum.NormalId :: any)[face], shown, line, look, fontName, opts.ppsCap, opts.round or SignStyle.CornerFrac)
	end
	part.Parent = opts.parent
	return part, { text = shown, line = line, look = look, w = w, h = h }
end

return SignPlate
