-- LS5 probe (session ls5-ls6): thumbstick and pad rects, text overflow, named text, ScreenGui centring. Install as ReplicatedStorage.LS5Probe (Edit), then in the Client datamodel: return require(game.ReplicatedStorage.LS5Probe)("thumb"|"text","btn"|"find","Leave,Spin"|"centre","Game")
local GS = game:GetService("GuiService")
local pg = game.Players.LocalPlayer.PlayerGui
local function vis(o)
	local p = o
	while p and p ~= pg do
		if p:IsA("GuiObject") and not p.Visible then return false end
		if p:IsA("ScreenGui") and not p.Enabled then return false end
		p = p.Parent
	end
	return true
end
local function sg(o) return o:FindFirstAncestorWhichIsA("LayerCollector") end
local function R(o)
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	local g = sg(o)
	local dy = (g and g:IsA("ScreenGui") and not g.IgnoreGuiInset) and GS:GetGuiInset().Y or 0
	return { x0 = p.X, y0 = p.Y + dy, x1 = p.X + s.X, y1 = p.Y + s.Y + dy }
end
local function ov(a, b)
	return math.max(0, math.min(a.x1, b.x1) - math.max(a.x0, b.x0)) * math.max(0, math.min(a.y1, b.y1) - math.max(a.y0, b.y0))
end
local function isScreen(o)
	local g = sg(o)
	return g and g:IsA("ScreenGui")
end
return function(mode, arg)
	local vp = workspace.CurrentCamera.ViewportSize
	local out = { ("viewport %dx%d topInset %d"):format(vp.X, vp.Y, GS:GetGuiInset().Y) }
	local touch = pg:FindFirstChild("TouchGui")
	if mode == "thumb" then
		local th, jump, pads = nil, nil, {}
		local t = touch and touch:FindFirstChild("ThumbstickStart", true)
		if t then
			th = R(t)
			out[#out + 1] = ("thumbstick %dx%d at %d,%d (screen)"):format(t.AbsoluteSize.X, t.AbsoluteSize.Y, th.x0, th.y0)
		else
			out[#out + 1] = "NO thumbstick"
		end
		local j = touch and touch:FindFirstChild("JumpButton", true)
		if j then
			jump = R(j)
			out[#out + 1] = ("jump vis=%s %dx%d at %d,%d"):format(tostring(vis(j)), j.AbsoluteSize.X, j.AbsoluteSize.Y, jump.x0, jump.y0)
		end
		for _, d in pg:GetDescendants() do
			if d:IsA("GuiObject") and d.Name:match("^Pad[LR]$") and vis(d) then
				local r = R(d)
				pads[d.Name] = r
				local line = ("%s %dx%d at %d,%d (screen y %d-%d)"):format(d.Name, d.AbsoluteSize.X, d.AbsoluteSize.Y, r.x0, r.y0, r.y0, r.y1)
				if th then
					line ..= (" | overlap thumb %d px2, gap to thumb top %d px, to thumb right edge %d px"):format(ov(r, th), th.y0 - r.y1, r.x0 - th.x1)
				end
				if jump then
					line ..= (" | overlap jump %d px2, gap to jump top %d px"):format(ov(r, jump), jump.y0 - r.y1)
				end
				out[#out + 1] = line
			end
		end
		if pads.PadL and pads.PadR then
			out[#out + 1] = ("margins: PadL left %d, PadR right %d, tops %d / %d"):format(pads.PadL.x0, vp.X - pads.PadR.x1, pads.PadL.y0, pads.PadR.y0)
		end
	elseif mode == "text" then
		local bad, btns = {}, {}
		for _, d in pg:GetDescendants() do
			if (d:IsA("TextButton") or d:IsA("TextLabel")) and d.Text ~= "" and isScreen(d) and vis(d) and d.AbsoluteSize.X > 0 and not (touch and d:IsDescendantOf(touch)) then
				local r = R(d)
				if d.TextBounds.X > d.AbsoluteSize.X + 1 or d.TextBounds.Y > d.AbsoluteSize.Y + 1 then
					bad[#bad + 1] = ("OVERFLOW '%s' text %dx%d box %dx%d size %d"):format(d.Text:sub(1, 24), d.TextBounds.X, d.TextBounds.Y, d.AbsoluteSize.X, d.AbsoluteSize.Y, d.TextSize)
				end
				if (r.x0 < -1 or r.y0 < -1 or r.x1 > vp.X + 1 or r.y1 > vp.Y + 1) and not d:FindFirstAncestorWhichIsA("ScrollingFrame") then
					bad[#bad + 1] = ("OFFSCREEN '%s' %d,%d-%d,%d"):format(d.Text:sub(1, 24), r.x0, r.y0, r.x1, r.y1)
				end
				if d:IsA("TextButton") then
					btns[#btns + 1] = ("BTN '%s' %dx%d at %d,%d text %dx%d size %d"):format(d.Text:sub(1, 16), d.AbsoluteSize.X, d.AbsoluteSize.Y, r.x0, r.y0, d.TextBounds.X, d.TextBounds.Y, d.TextSize)
					if d.AbsoluteSize.X < 44 or d.AbsoluteSize.Y < 44 then
						bad[#bad + 1] = ("SMALL '%s' %dx%d"):format(d.Text:sub(1, 16), d.AbsoluteSize.X, d.AbsoluteSize.Y)
					end
				end
			end
		end
		out[#out + 1] = "problems: " .. (#bad == 0 and "none" or "\n" .. table.concat(bad, "\n"))
		if arg == "btn" then out[#out + 1] = table.concat(btns, "\n") end
	elseif mode == "find" then
		-- arg: comma list of words; lists every visible text element containing one (case-insensitive)
		for w in tostring(arg):gmatch("[^,]+") do
			local found = 0
			for _, d in pg:GetDescendants() do
				if (d:IsA("TextButton") or d:IsA("TextLabel")) and isScreen(d) and vis(d) and d.AbsoluteSize.X > 0 and d.Text:lower():find(w:lower(), 1, true) then
					found += 1
					if found <= 3 then
						local r = R(d)
						out[#out + 1] = ("%s: '%s' %s box %dx%d at %d,%d text %dx%d size %d wrap=%s scaled=%s %s"):format(w, d.Text:sub(1, 30), d.ClassName, d.AbsoluteSize.X, d.AbsoluteSize.Y, r.x0, r.y0, d.TextBounds.X, d.TextBounds.Y, d.TextSize, tostring(d.TextWrapped), tostring(d.TextScaled), (d.TextBounds.X > d.AbsoluteSize.X + 1 or d.TextBounds.Y > d.AbsoluteSize.Y + 1) and "OVERFLOW" or "fits")
					end
				end
			end
			if found == 0 then out[#out + 1] = w .. ": not found" end
		end
	elseif mode == "centre" then
		-- arg: ScreenGui name; direct visible children and the union centre against the screen centre
		local g = pg:FindFirstChild(tostring(arg))
		if not g then return "no gui " .. tostring(arg) end
		local u
		for _, c in g:GetChildren() do
			if c:IsA("GuiObject") and c.Visible and c.AbsoluteSize.X > 0 then
				local r = R(c)
				out[#out + 1] = ("%s %dx%d at %d,%d centre %.1f,%.1f"):format(c.Name, c.AbsoluteSize.X, c.AbsoluteSize.Y, r.x0, r.y0, (r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2)
			end
		end
		out[#out + 1] = ("screen centre %.1f,%.1f"):format(vp.X / 2, vp.Y / 2)
	end
	return table.concat(out, "\n")
end
