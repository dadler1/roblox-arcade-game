-- Measures the Style (Customize) window (card style-menu-tabs). Run with execute_luau, datamodel_type "Client", during a playtest
-- after the window is open (Server datamodel: game.ServerStorage.DevCommands:Invoke("menu", "customize")). Returns one string:
-- the viewport, the panel, the rail tabs (size, gaps, centre of the icon-and-words group against the tab's centre), the chips
-- (rows, gaps), the grid (columns, tile width, scroll direction), the title row, text under 16 px, text that does not fit its label,
-- and any overlap between the window's own regions. Coordinates are GUI pixels.
local pg = game.Players.LocalPlayer.PlayerGui
local vp = workspace.CurrentCamera.ViewportSize
local gui = nil -- two ScreenGuis can be named Menus (card 498): take the one that holds a panel
for _, g in pg:GetChildren() do
	if g.Name == "Menus" and (gui == nil or g:FindFirstChildWhichIsA("Frame") ~= nil) then
		gui = g
	end
end
local panel = gui and (gui:FindFirstChild("Style") or gui:FindFirstChildWhichIsA("Frame"))
local out = { ("viewport %dx%d"):format(vp.X, vp.Y) }
if not panel then
	return table.concat(out, "\n") .. "\nno Style panel open"
end

local function r(o)
	return ("%dx%d@%d,%d"):format(math.round(o.AbsoluteSize.X), math.round(o.AbsoluteSize.Y), math.round(o.AbsolutePosition.X), math.round(o.AbsolutePosition.Y))
end
local function rect(o)
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	return { x0 = p.X, y0 = p.Y, x1 = p.X + s.X, y1 = p.Y + s.Y }
end
local function overlaps(a, b)
	return a.x0 < b.x1 - 0.5 and b.x0 < a.x1 - 0.5 and a.y0 < b.y1 - 0.5 and b.y0 < a.y1 - 0.5
end

local body = panel:FindFirstChild("Body", true)
local rail = panel:FindFirstChild("Rail", true)
local chips = panel:FindFirstChild("Chips", true)
local items = panel:FindFirstChild("Items", true)
local pill = panel:FindFirstChild("Collection", true)
local tabTitle = panel:FindFirstChild("TitleTab", true)
local close = nil
for _, d in panel:GetDescendants() do
	if d:GetAttribute("CloseButton") then
		close = d
	end
end
out[#out + 1] = "panel " .. r(panel) .. " body " .. r(body)
out[#out + 1] = "rail " .. r(rail) .. " chips " .. r(chips) .. " items " .. r(items) .. (pill and (" pill " .. r(pill)) or "") .. (tabTitle and (" titleTab " .. r(tabTitle)) or "") .. (close and (" close " .. r(close)) or "")
out[#out + 1] = "items scrolling " .. tostring(items.ScrollingDirection) .. " canvas " .. tostring(items.AbsoluteCanvasSize) .. " window " .. tostring(items.AbsoluteWindowSize)

-- tabs
local tabs = {}
for _, c in rail:GetChildren() do
	if c:IsA("TextButton") then
		table.insert(tabs, c)
	end
end
table.sort(tabs, function(a, b)
	return a.LayoutOrder < b.LayoutOrder
end)
local prev = nil
for _, tab in tabs do
	local inner = tab:FindFirstChild("Content")
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	for _, c in inner:GetChildren() do
		if c:IsA("GuiObject") then
			minX, minY = math.min(minX, c.AbsolutePosition.X), math.min(minY, c.AbsolutePosition.Y)
			maxX, maxY = math.max(maxX, c.AbsolutePosition.X + c.AbsoluteSize.X), math.max(maxY, c.AbsolutePosition.Y + c.AbsoluteSize.Y)
		end
	end
	local tc = tab.AbsolutePosition + tab.AbsoluteSize / 2
	local dx, dy = (minX + maxX) / 2 - tc.X, (minY + maxY) / 2 - tc.Y
	local gap = if prev then math.round(tab.AbsolutePosition.Y - (prev.AbsolutePosition.Y + prev.AbsoluteSize.Y)) else nil
	local label, count = tab.Content.Words.Label, tab.Content.Words.Count
	out[#out + 1] = ("tab %s %s selected=%s gapAbove=%s groupOffCentre=%.1f,%.1f label '%s' %d count '%s' %d"):format(tab.Name, r(tab), tostring(tab:GetAttribute("Selected")), tostring(gap), dx, dy, label.Text, label.TextSize, count.Text, count.TextSize)
	prev = tab
end

-- chips
local chipList = {}
for _, c in chips:GetChildren() do
	if c:IsA("TextButton") then
		table.insert(chipList, c)
	end
end
table.sort(chipList, function(a, b)
	return a.LayoutOrder < b.LayoutOrder
end)
local rows = {}
for _, c in chipList do
	local y = math.round(c.AbsolutePosition.Y)
	rows[y] = (rows[y] or 0) + 1
	out[#out + 1] = ("chip %s %s sel=%s textW=%d text %d"):format(c.Name, r(c), tostring(c:GetAttribute("Selected")), c.TextBounds.X, c.TextSize)
end
local rowCount = 0
for _ in rows do
	rowCount += 1
end
out[#out + 1] = "chip rows " .. rowCount

-- tiles
local grid = items:FindFirstChild("Grid")
if grid then
	local n, first, w = 0, nil, nil
	for _, c in grid:GetChildren() do
		if c:IsA("GuiObject") then
			n += 1
			first = first or c
			w = c.AbsoluteSize.X
		end
	end
	local cols = 0
	local y0 = nil
	for _, c in grid:GetChildren() do
		if c:IsA("GuiObject") then
			y0 = y0 or c.AbsolutePosition.Y
			if math.abs(c.AbsolutePosition.Y - y0) < 1 then
				cols += 1
			end
		end
	end
	out[#out + 1] = ("tiles %d columns %d tileW %s tileH %s"):format(n, cols, tostring(w), tostring(first and first.AbsoluteSize.Y))
else
	local e = items:FindFirstChild("Empty")
	out[#out + 1] = "no grid; empty block " .. (e and r(e) or "none")
	if e then
		for _, d in e:GetDescendants() do
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				out[#out + 1] = ("  %s '%s' %s text %d bounds %dx%d"):format(d.Name, d.Text, r(d), d.TextSize, d.TextBounds.X, d.TextBounds.Y)
			end
		end
	end
end

-- text under 16 px, and text that does not fit
local small, nofit = {}, {}
for _, d in panel:GetDescendants() do
	if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Visible and d.AbsoluteSize.X > 0 and d.Text ~= "" then
		local size = d.TextSize
		if d.TextScaled then
			size = d.TextBounds.Y
		end
		if size < 15.5 then
			table.insert(small, ("%s '%s' %d"):format(d.Name, d.Text, size))
		end
		if d.TextBounds.X > d.AbsoluteSize.X + 1 and not d.TextWrapped and d.AutomaticSize == Enum.AutomaticSize.None then
			table.insert(nofit, ("%s '%s' text %d > box %d"):format(d.Name, d.Text, d.TextBounds.X, d.AbsoluteSize.X))
		end
	end
end
out[#out + 1] = "text under 16: " .. (#small == 0 and "none" or table.concat(small, "; "))
out[#out + 1] = "text not fitting: " .. (#nofit == 0 and "none" or table.concat(nofit, "; "))

-- overlaps among the window's own regions
local regions = { { "rail", rail }, { "chips", chips }, { "items", items } }
if pill then
	table.insert(regions, { "pill", pill })
end
if tabTitle then
	table.insert(regions, { "titleTab", tabTitle })
end
if close then
	table.insert(regions, { "close", close })
end
local bad = {}
for i = 1, #regions do
	for j = i + 1, #regions do
		if overlaps(rect(regions[i][2]), rect(regions[j][2])) then
			table.insert(bad, regions[i][1] .. "/" .. regions[j][1])
		end
	end
end
for i = 1, #tabs do
	for j = i + 1, #tabs do
		if overlaps(rect(tabs[i]), rect(tabs[j])) then
			table.insert(bad, tabs[i].Name .. "/" .. tabs[j].Name)
		end
	end
end
for i = 1, #chipList do
	for j = i + 1, #chipList do
		if overlaps(rect(chipList[i]), rect(chipList[j])) then
			table.insert(bad, chipList[i].Name .. "/" .. chipList[j].Name)
		end
	end
end
out[#out + 1] = "overlaps: " .. (#bad == 0 and "none" or table.concat(bad, ", "))
local pr = rect(panel)
local off = {}
for _, d in panel:GetDescendants() do
	if d:IsA("GuiObject") and d.Visible and d.AbsoluteSize.X > 0 and not d:FindFirstAncestorOfClass("ScrollingFrame") then
		local q = rect(d)
		if q.x0 < pr.x0 - 6 or q.y0 < pr.y0 - 6 or q.x1 > pr.x1 + 6 or q.y1 > pr.y1 + 6 then
			table.insert(off, d.Name)
		end
	end
end
out[#out + 1] = "outside panel (by more than 6 px): " .. (#off == 0 and "none" or table.concat(off, ", "))
return table.concat(out, "\n")
