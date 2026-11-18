-- Measures the UI a player sees, for the device matrix in hangout-ui-style.
-- Run with execute_luau, datamodel_type "Client", during a playtest with the
-- screen open (for a game: ("seat", "RunEscape_1") from the Server datamodel,
-- wait for the round to start). Set the device simulator BEFORE starting play.
-- Reports: buttons under 44 px, text under 16 px, elements off-screen, buttons
-- closer than 8 px, and the pill row's width. Returns one string.
-- Also prints the HUD centring rows (R-0049 phase 2): lines starting ROW pass or ROW FAIL with the pixel difference.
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

-- HUD centring rows (R-0049 phase 2, docs/reviews/hud-centring-audit-build.md): the Studio-only checks as pass or FAIL rows with the pixel
-- difference. The layout numbers themselves are asserted offline by tests/specs/hudcentring.spec.luau.
do
	local hud = pg:FindFirstChild("Hud")
	local function row(name, diff, tol, note)
		out[#out + 1] = ("ROW %s %s diff=%.1f px (tolerance %.1f)%s"):format(
			if math.abs(diff) <= tol then "pass" else "FAIL",
			name,
			diff,
			tol,
			note and (" " .. note) or ""
		)
	end
	local function boolRow(name, ok, note)
		out[#out + 1] = ("ROW %s %s%s"):format(if ok then "pass" else "FAIL", name, note and (" " .. note) or "")
	end
	if hud then
		local o0 = hud.AbsolutePosition
		local function cx(o)
			return o.AbsolutePosition.X - o0.X + o.AbsoluteSize.X / 2
		end
		local function cy(o)
			return o.AbsolutePosition.Y - o0.Y + o.AbsoluteSize.Y / 2
		end
		-- the ticket pill: the coin and the number are one group centred in the capsule
		local pill = hud:FindFirstChild("TicketButton")
		local plus = hud:FindFirstChild("ShopPlus")
		local bar = hud:FindFirstChild("EarnedTodayBar")
		local disc = pill and pill:FindFirstChild("Disc")
		local value = pill and pill:FindFirstChild("Value")
		if pill and disc and value and visible(pill) then
			local left = disc.AbsolutePosition.X
			local right = value.AbsolutePosition.X + value.TextBounds.X
			row(
				"pill: coin and number group centre against the pill centre ('" .. value.Text .. "')",
				(left + right) / 2 - (pill.AbsolutePosition.X + pill.AbsoluteSize.X / 2),
				1
			)
			row("pill: coin centre against the pill centre (vertical)", cy(disc) - cy(pill), 1)
		end
		if pill and bar and plus and visible(pill) and visible(bar) then
			row("earned-today bar left edge against the pill's", bar.AbsolutePosition.X - pill.AbsolutePosition.X, 1)
			row(
				"earned-today bar right edge against the + button's",
				bar.AbsolutePosition.X + bar.AbsoluteSize.X - (plus.AbsolutePosition.X + plus.AbsoluteSize.X),
				1
			)
			row("+ centre against the pill centre (vertical)", cy(plus) - cy(pill), 1)
		end
		-- every door: its art and word are centred on its hit box
		local doors = hud:FindFirstChild("Doors")
		if doors then
			for _, d in doors:GetChildren() do
				if d:IsA("GuiObject") and visible(d) then
					for _, k in d:GetDescendants() do
						if k:IsA("GuiObject") and visible(k) and k.AbsoluteSize.X >= 2 and (k.Name == "Art" or k.Name == "Word") then
							row(("door %s: %s centre against the hit box centre"):format(d.Name, k.Name), cx(k) - cx(d), 1)
						end
					end
				end
			end
		end
		-- the toast spot: one toast at a time, its content over its panel
		local toasts = pg:FindFirstChild("Toasts")
		if toasts then
			local shown = {}
			for _, c in toasts:GetChildren() do
				if c:IsA("GuiObject") and (c.Name == "Toast" or c.Name == "QuestToast" or c.Name == "AuraToast") and c.BackgroundTransparency < 1 then
					table.insert(shown, c)
					local ok = toasts.ZIndexBehavior == Enum.ZIndexBehavior.Sibling
					if not ok then
						ok = true
						for _, k in c:GetDescendants() do
							if (k:IsA("TextLabel") or k:IsA("ImageLabel")) and k.ZIndex <= c.ZIndex then
								ok = false
							end
						end
					end
					boolRow(("%s: its text and icons draw over its panel"):format(c.Name), ok)
					local hasText = c:IsA("TextLabel") and c.Text ~= "" and c.TextTransparency < 0.9
					for _, k in c:GetDescendants() do
						if k:IsA("TextLabel") and k.Text ~= "" and k.TextTransparency < 0.9 and k.TextBounds.X > 0 then
							hasText = true
						end
					end
					boolRow(c.Name .. ": it shows text (never an empty shell)", hasText or c.Name == "AuraToast")
				end
			end
			boolRow("one toast at a time at the toast spot (" .. #shown .. " showing)", #shown <= 1)
		end
		-- the hint line and the banner share an axis and a width
		local hint = pg:FindFirstChild("FirstHint") and pg.FirstHint:FindFirstChild("Line")
		local banner = pg:FindFirstChild("Tournament") and pg.Tournament:FindFirstChild("TournamentBanner")
		if hint and banner and visible(hint) and visible(banner) then
			row("hint line centre against the banner centre", cx(hint) - cx(banner), 1)
			row("hint line width against the banner width", hint.AbsoluteSize.X - banner.AbsoluteSize.X, 1)
		end
		if banner and visible(banner) then
			local vpw = workspace.CurrentCamera.ViewportSize.X
			if banner.AbsoluteSize.X > vpw * 0.9 or vpw < 600 then
				row("banner centre against the screen centre (a banner that is not docked)", cx(banner) - vpw / 2, 1)
			end
		end
		-- the hint line and the toasts keep clear of Goals and Gift
		if doors then
			for _, who in { { "FirstHint", "Line" }, { "Toasts", "QuestToast" }, { "Toasts", "Toast" }, { "Toasts", "AuraToast" } } do
				local g = pg:FindFirstChild(who[1])
				local f = g and g:FindFirstChild(who[2])
				if f and visible(f) then
					for _, d in doors:GetChildren() do
						if d:IsA("GuiObject") and visible(d) and (d.Name:find("Goals") or d.Name:find("Gift")) then
							local a, b = f.AbsolutePosition, f.AbsolutePosition + f.AbsoluteSize
							local c, e = d.AbsolutePosition, d.AbsolutePosition + d.AbsoluteSize
							boolRow(("%s clear of %s"):format(who[2], d.Name), b.X <= c.X or a.X >= e.X or b.Y <= c.Y or a.Y >= e.Y)
						end
					end
				end
			end
		end
	end
end

return table.concat(out, "\n")
