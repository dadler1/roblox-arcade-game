--!nonstrict
-- Visual release gate (R-0055, VG2): measures every visible control, text and icon of the player's screen and returns ONE JSON
-- string, the "rects" file that scripts/mockjudge/studio-audit.mjs reads. Run with execute_luau, datamodel_type "Client", during a
-- playtest with the screen open. Save the answer as docs/releases/<label>/rects/<shot id>.rects.json (the Write tool).
-- Set SHOT to the shot id. Coordinates are in viewport pixels: the top-bar inset is already added for a ScreenGui that does not
-- ignore it, so they match the picture of the viewport (host side: `scripts/visual-gate.py collect` sets "scale" from the picture size).
-- A frame named Window, Panel or Modal, or with the attribute GateCenter ("x", "y" or "xy"), is a `panel` whose centre M2 checks
-- against the screen; a ScreenGui or frame with the attribute GateLayer = true is a declared overlay (a toast, a reveal card).
local SHOT = "shot-id"

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local pg = Players.LocalPlayer.PlayerGui
local vp = workspace.CurrentCamera.ViewportSize
local inset = GuiService:GetGuiInset()

local function gui(o)
	local p = o
	while p and p ~= pg do
		if p:IsA("ScreenGui") then
			return p
		end
		p = p.Parent
	end
	return nil
end

local function visible(o)
	local p = o
	while p and p ~= pg do
		if p:IsA("GuiObject") and not p.Visible then
			return false
		end
		if p:IsA("ScreenGui") and not p.Enabled then
			return false
		end
		p = p.Parent
	end
	return true
end

local function isLayer(o)
	local p = o
	while p and p ~= pg do
		if p:GetAttribute("GateLayer") == true then
			return true
		end
		p = p.Parent
	end
	return false
end

local function r1(n)
	return math.floor(n * 10 + 0.5) / 10
end

local rects = {}
local function add(k, o, x, y, w, h, extra)
	local g = gui(o)
	local dy = (g and not g.IgnoreGuiInset) and inset.Y or 0
	local r = { k = if isLayer(o) then "layer" else k, name = o.Name, x = r1(x), y = r1(y + dy), w = r1(w), h = r1(h) }
	for key, value in extra or {} do
		r[key] = value
	end
	rects[#rects + 1] = r
end

local function textPx(d)
	if d.TextScaled then
		return r1(d.TextBounds.Y / math.max(1, #d.Text:split("\n")))
	end
	return d.TextSize
end

-- the box of the text itself inside its label, from TextBounds and the alignment
local function textBox(d)
	local p, s, b = d.AbsolutePosition, d.AbsoluteSize, d.TextBounds
	local x = p.X
	if d.TextXAlignment == Enum.TextXAlignment.Center then
		x = p.X + (s.X - b.X) / 2
	elseif d.TextXAlignment == Enum.TextXAlignment.Right then
		x = p.X + s.X - b.X
	end
	local y = p.Y
	if d.TextYAlignment == Enum.TextYAlignment.Center then
		y = p.Y + (s.Y - b.Y) / 2
	elseif d.TextYAlignment == Enum.TextYAlignment.Bottom then
		y = p.Y + s.Y - b.Y
	end
	return x, y, math.min(b.X, s.X), math.min(b.Y, s.Y)
end

for _, d in pg:GetDescendants() do
	if d:IsA("GuiObject") and visible(d) and d.AbsoluteSize.X > 0 and d.AbsoluteSize.Y > 0 then
		local p, s = d.AbsolutePosition, d.AbsoluteSize
		local group = d.Parent and d.Parent:GetFullName():gsub("^.-PlayerGui%.", "") or ""
		if d:IsA("TextButton") or d:IsA("ImageButton") then
			local hasText = d:IsA("TextButton") and d.Text ~= ""
			add("control", d, p.X, p.Y, s.X, s.Y, {
				text = if hasText then d.Text:sub(1, 30) else nil,
				word = hasText,
				px = if hasText then textPx(d) else nil,
				icon = d:IsA("ImageButton") or d:FindFirstChildWhichIsA("ImageLabel", true) ~= nil,
				group = group,
				chip = d:GetAttribute("GateChip") == true or d.Name:find("Chip") ~= nil or d.Name:find("Pill") ~= nil,
			})
		elseif d:IsA("TextLabel") and d.Text ~= "" and d.TextTransparency < 0.9 and d.TextBounds.X > 0 then
			local x, y, w, h = textBox(d)
			add("text", d, x, y, w, h, { text = d.Text:sub(1, 40), px = textPx(d) })
		elseif d:IsA("ImageLabel") and d.ImageTransparency < 0.9 and s.X <= 220 and s.Y <= 220 then
			add("icon", d, p.X, p.Y, s.X, s.Y)
		elseif d:IsA("Frame") then
			local centred = d:GetAttribute("GateCenter") or (d.Name:find("Window") or d.Name:find("Panel") or d.Name:find("Modal")) and "xy" or nil
			if centred and s.X >= vp.X * 0.25 and s.Y >= vp.Y * 0.25 and d.BackgroundTransparency < 1 then
				add("panel", d, p.X, p.Y, s.X, s.Y, { center = centred })
			end
		end
	end
end

return HttpService:JSONEncode({ shot = SHOT, viewport = { vp.X, vp.Y }, offset = { 0, 0 }, scale = 1, count = #rects, rects = rects })
