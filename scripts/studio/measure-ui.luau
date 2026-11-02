-- Measures the UI a player sees, for the device matrix in hangout-ui-style.
-- Run with execute_luau, datamodel_type "Client", during a playtest with the
-- screen open (for a game: ("seat", "RunEscape_1") from the Server datamodel,
-- wait for the round to start). Set the device simulator BEFORE starting play.
-- Reports: buttons under 44 px, text under 16 px, elements off-screen, buttons
-- closer than 8 px, and the pill row's width. Returns one string.
-- For overlaps, clipping, text fit and the style checks use overlap-audit.luau.
local UIS = game:GetService("UserInputService")
local pg = game.Players.LocalPlayer.PlayerGui
local vp = workspace.CurrentCamera.ViewportSize
local out = { ("viewport %dx%d touch=%s"):format(vp.X, vp.Y, tostring(UIS.TouchEnabled)) }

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

local rects = {}
for _, d in pg:GetDescendants() do
	if (d:IsA("TextButton") or d:IsA("TextLabel")) and visible(d) and d.AbsoluteSize.X > 0 then
		local p, s = d.AbsolutePosition, d.AbsoluteSize
		if d:IsA("TextButton") then
			local small = s.X < 44 or s.Y < 44
			out[#out + 1] = ("BUTTON '%s' %dx%d at %d,%d%s"):format(d.Text, s.X, s.Y, p.X, p.Y, small and "  <<< under 44 px" or "")
			if d.TextBounds.Y > 30 and #d.Text <= 8 then
				out[#out + 1] = ("  WRAPPED '%s' (text %dx%d in a %dx%d button)"):format(d.Text, d.TextBounds.X, d.TextBounds.Y, s.X, s.Y)
			end
			rects[#rects + 1] = { d.Text, p.X, p.Y, p.X + s.X, p.Y + s.Y }
		end
		if d.Text ~= "" and d.TextBounds.Y > 0 then
			local h = d.TextBounds.Y / math.max(1, #d.Text:split("\n"))
			if h < 15.5 then
				out[#out + 1] = ("SMALL-TEXT '%s' %.0f px (%s)"):format(d.Text:sub(1, 24), h, d.Name)
			end
		end
		if p.X < -2 or p.Y < -2 or p.X + s.X > vp.X + 2 or p.Y + s.Y > vp.Y + 2 then
			out[#out + 1] = ("OFFSCREEN '%s' %d,%d %dx%d"):format(d.Text:sub(1, 20), p.X, p.Y, s.X, s.Y)
		end
	end
	if d.Name == "Pills" and d:IsA("GuiObject") and visible(d) then
		local w = 0
		for _, k in d:GetChildren() do
			if k:IsA("GuiObject") then
				w += k.AbsoluteSize.X + 8
			end
		end
		out[#out + 1] = ("PILLS box %dx%d, content %d px wide"):format(d.AbsoluteSize.X, d.AbsoluteSize.Y, w)
	end
end

for i = 1, #rects do
	for j = i + 1, #rects do
		local a, b = rects[i], rects[j]
		local gap = math.max(math.max(b[2] - a[4], a[2] - b[4]), math.max(b[3] - a[5], a[3] - b[5]))
		if gap < 8 then
			out[#out + 1] = ("GAP<8 '%s' / '%s' gap=%d"):format(a[1], b[1], gap)
		end
	end
end

local game_ = pg:FindFirstChild("Game")
local panel = game_ and game_:FindFirstChild("GamePanel")
if panel and panel:FindFirstChild("Body") then
	local body = panel.Body
	local field = body:FindFirstChildWhichIsA("Frame")
	out[#out + 1] = ("panel %dx%d, body %dx%d, field %s"):format(
		panel.AbsoluteSize.X,
		panel.AbsoluteSize.Y,
		body.AbsoluteSize.X,
		body.AbsoluteSize.Y,
		field and ("%dx%d"):format(field.AbsoluteSize.X, field.AbsoluteSize.Y) or "none"
	)
end
return table.concat(out, "\n")
