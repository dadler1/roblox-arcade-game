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

-- Readable text rows (R-0079, docs/ui/readable-text.md): the toast, the Pet Book cards, every pet name, the claw Skip against the jump zone.
do
	local TextService = game:GetService("TextService")
	local Shared = game.ReplicatedStorage.Shared
	local Config = require(Shared.Config)
	local function fits(label)
		return label.TextBounds.X <= label.AbsoluteSize.X + 1 and label.TextBounds.Y <= label.AbsoluteSize.Y + 1
	end
	local function row2(ok, name, note)
		out[#out + 1] = ("ROW %s %s%s"):format(if ok then "pass" else "FAIL", name, note and (" " .. note) or "")
	end
	-- the toast: text 16 px or more, fits, box 40/56/72/80 tall
	local toasts = pg:FindFirstChild("Toasts")
	local toast = toasts and toasts:FindFirstChild("Toast")
	local toastText = toast and toast:FindFirstChild("Text")
	if toastText and visible(toast) then
		row2(toastText.TextSize >= 16, ("toast text size %d px"):format(toastText.TextSize))
		row2(
			fits(toastText),
			("toast text fits (%dx%d in %dx%d)"):format(toastText.TextBounds.X, toastText.TextBounds.Y, toastText.AbsoluteSize.X, toastText.AbsoluteSize.Y),
			"'" .. toastText.Text:sub(1, 30) .. "'"
		)
		local h = toast.AbsoluteSize.Y
		row2(
			h == 40 or h == 56 or h == 72 or h == 80,
			("toast box %dx%d at %d,%d"):format(toast.AbsoluteSize.X, h, toast.AbsolutePosition.X, toast.AbsolutePosition.Y)
		)
	end
	-- the Pet Book cards that show: the name is not cut and the rate and flame sit inside the card
	local cards, bad, cardW = 0, 0, nil
	for _, d in pg:GetDescendants() do
		if d:IsA("GuiButton") and d.Name:sub(1, 5) == "Card_" and visible(d) then
			local name, rate = d:FindFirstChild("Name"), d:FindFirstChild("Rate")
			if name and rate then
				cards += 1
				cardW = d.AbsoluteSize.X
				local card0, card1 = d.AbsolutePosition, d.AbsolutePosition + d.AbsoluteSize
				local rp, rs = rate.AbsolutePosition, rate.AbsoluteSize
				local inside = rp.X >= card0.X and rp.Y >= card0.Y and rp.X + rs.X <= card1.X and rp.Y + rs.Y <= card1.Y
				local nameOk = fits(name) and not name.Text:find("%.%.%.")
				local lines = math.round(name.TextBounds.Y / name.TextSize)
				if not (inside and nameOk and lines <= 2 and name.TextSize >= 16 and rate.TextSize >= 16 and fits(rate)) then
					bad += 1
					out[#out + 1] = ("  card '%s' name %dx%d in %dx%d lines %d, rate inside=%s fits=%s"):format(
						name.Text,
						name.TextBounds.X,
						name.TextBounds.Y,
						name.AbsoluteSize.X,
						name.AbsoluteSize.Y,
						lines,
						tostring(inside),
						tostring(fits(rate))
					)
				end
			end
		end
	end
	if cards > 0 then
		row2(bad == 0, ("pet book: %d visible owned cards, name and rate fit, name at most 2 lines, no '...'"):format(cards))
	end
	-- all pet names: at most 2 lines at 16 px in the name box (the cell less 2 x NamePad)
	if cardW then
		local Catalog = require(Shared.Catalog)
		local boxW = cardW - 2 * Config.PetBook.NamePad
		local total, over = 0, {}
		for _, item in Catalog.Items do
			if item.kind == "Pet" and not item.retired then
				total += 1
				local size = TextService:GetTextSize(item.name, 16, Enum.Font.FredokaOne, Vector2.new(boxW, 10000))
				if size.Y > 2 * 16 + 1 then
					over[#over + 1] = item.name
				end
			end
		end
		row2(#over == 0, ("all %d pet names fit 2 lines in %d px at 16 px"):format(total, boxW), table.concat(over, ", "))
	end
	-- the claw Skip: at least 44x44, inside the screen, 8 px clear of the jump zone (bottom-right 120x120)
	for _, d in pg:GetDescendants() do
		if d:IsA("TextButton") and d.Name == "Skip" and d.Text == "Skip" and visible(d) and d.AbsoluteSize.X > 0 then
			local p, sz = d.AbsolutePosition, d.AbsoluteSize
			local Z = Config.UIKit.TouchJumpZone
			local zx, zy = vp.X - Z.w, vp.Y - Z.h
			local gap = math.max(zx - (p.X + sz.X), zy - (p.Y + sz.Y))
			out[#out + 1] = ("CLAW-SKIP rect %d,%d %dx%d; jump zone %d,%d %dx%d; gap %d px; viewport %dx%d"):format(
				p.X,
				p.Y,
				sz.X,
				sz.Y,
				zx,
				zy,
				Z.w,
				Z.h,
				gap,
				vp.X,
				vp.Y
			)
			row2(sz.X >= 44 and sz.Y >= 44, "claw Skip is at least 44x44")
			row2(p.X >= 0 and p.Y >= 0 and p.X + sz.X <= vp.X and p.Y + sz.Y <= vp.Y, "claw Skip is inside the screen")
			row2(gap >= Config.UIKit.TouchJumpGap, ("claw Skip is at least %d px clear of the jump zone (gap %d)"):format(Config.UIKit.TouchJumpGap, gap))
		end
	end
	-- The settings panel (R-0083, A1 A4 A12 A14): open it first (How to Play, then Settings). Lines start SETTINGS.
	local mix = game:GetService("SoundService"):FindFirstChild("Mix")
	if mix then
		local names = {}
		for _, g in mix:GetChildren() do
			if g:IsA("SoundGroup") then
				names[#names + 1] = ("%s=%.2f"):format(g.Name, g.Volume)
			end
		end
		table.sort(names)
		local me = game.Players.LocalPlayer
		out[#out + 1] = ("SETTINGS groups %s; CalmMotion=%s AmbienceOff=%s HapticsOff=%s"):format(
			table.concat(names, " "),
			tostring(me:GetAttribute("CalmMotion")),
			tostring(me:GetAttribute("AmbienceOff")),
			tostring(me:GetAttribute("HapticsOff"))
		)
		row2(#names == 3, "SETTINGS three SoundGroups in SoundService.Mix")
	end
	-- Two ScreenGuis can be named Menus; the first may be empty (card 498). Take the one that holds the Settings window.
	local menus = nil
	for _, g in pg:GetChildren() do
		if g.Name == "Menus" and g:IsA("ScreenGui") and (menus == nil or g:FindFirstChild("Settings") ~= nil) then
			menus = g
		end
	end
	-- The window is the Frame UI.window names "Settings", a direct child of the Menus gui. A recursive search found a same-named
	-- button in the window behind (card 498), so look at the direct children and take a Frame.
	local win = nil
	for _, child in if menus then menus:GetChildren() else {} do
		if child.Name == "Settings" and child:IsA("Frame") then
			win = child
			break
		end
	end
	if win and win:IsA("Frame") and visible(win) then
		local p, sz = win.AbsolutePosition, win.AbsoluteSize
		local area = menus.AbsoluteSize
		local dx = (p.X + sz.X / 2) - (menus.AbsolutePosition.X + area.X / 2)
		local dy = (p.Y + sz.Y / 2) - (menus.AbsolutePosition.Y + area.Y / 2)
		out[#out + 1] = ("SETTINGS panel %dx%d at %d,%d; centre off by %d,%d"):format(sz.X, sz.Y, p.X, p.Y, dx, dy)
		row2(math.abs(dx) <= 1 and math.abs(dy) <= 1, "SETTINGS panel centred (1 px)")
		local cards, outside = 0, 0
		for _, d in win:GetDescendants() do
			if d:IsA("Frame") and d.Name:match("^Row_") then
				cards += 1
				local cp, cs = d.AbsolutePosition, d.AbsoluteSize
				if cp.X < p.X or cp.Y < p.Y or cp.X + cs.X > p.X + sz.X or cp.Y + cs.Y > p.Y + sz.Y then
					outside += 1
				end
				out[#out + 1] = ("SETTINGS card %s %dx%d at %d,%d"):format(d.Name, cs.X, cs.Y, cp.X, cp.Y)
			end
		end
		row2(cards >= 5 and outside == 0, ("SETTINGS %d cards, all inside the panel"):format(cards), outside > 0 and (outside .. " outside") or nil)
	end
end

return table.concat(out, "\n")
