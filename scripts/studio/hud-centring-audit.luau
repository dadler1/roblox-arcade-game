-- R-0049 phase 1: the always-on HUD in numbers (docs/cards/hud-centring-audit.md). Run with execute_luau, datamodel_type "Client",
-- during a playtest in the lobby with the device simulator set BEFORE play. Edit DEPTH to see more or fewer levels of children.
-- Prints, in HUD pixels (the Hud ScreenGui's own origin and size): every visible element's rect and centre, each door's icon,
-- word and badge centre against its hit box, and the left margin of the left-most element against the right margin of the
-- right-most element in the top and bottom bands. Returns one string.
local DEPTH = 3
local Players = game:GetService("Players")
local pg = Players.LocalPlayer.PlayerGui
local hud = pg:FindFirstChild("Hud")
if not hud then
	return "no Hud"
end
local vp = workspace.CurrentCamera.ViewportSize
local o0, hs = hud.AbsolutePosition, hud.AbsoluteSize
local out = { ("vp %dx%d hud origin %d,%d size %dx%d touch=%s"):format(vp.X, vp.Y, o0.X, o0.Y, hs.X, hs.Y, tostring(game:GetService("UserInputService").TouchEnabled)) }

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

local function rect(o)
	local p, s = o.AbsolutePosition - o0, o.AbsoluteSize
	return p.X, p.Y, s.X, s.Y
end

local function row(o, indent)
	local x, y, w, h = rect(o)
	local t = ""
	if o:IsA("TextLabel") or o:IsA("TextButton") then
		t = (" '%s'"):format(o.Text:sub(1, 18):gsub("\n", " "))
	end
	return ("%s%s[%s] x%d-%d y%d-%d %dx%d c(%.1f,%.1f)%s"):format(indent, o.Name, o.ClassName:sub(1, 5), x, x + w, y, y + h, w, h, x + w / 2, y + h / 2, t)
end

local band = { top = {}, bottom = {} }
local function track(o)
	local x, y, w, h = rect(o)
	if w >= hs.X * 0.9 and h >= hs.Y * 0.9 then
		return
	end
	local cy = y + h / 2
	local b = if cy < hs.Y * 0.4 then "top" elseif cy > hs.Y * 0.6 then "bottom" else nil
	if b then
		table.insert(band[b], { name = o.Name, x0 = x, x1 = x + w })
	end
end

local function walk(o, depth, indent)
	for _, c in o:GetChildren() do
		if c:IsA("GuiObject") and visible(c) and c.AbsoluteSize.X >= 2 and c.AbsoluteSize.Y >= 2 then
			local x, y, w, h = rect(c)
			if not (w >= hs.X * 0.9 and h >= hs.Y * 0.9) then
				out[#out + 1] = row(c, indent)
			end
			if depth == 1 and c.Name ~= "Doors" then
				track(c)
			end
			if depth < DEPTH then
				walk(c, depth + 1, indent .. "  ")
			end
		elseif c:IsA("GuiObject") and c.Name == "Doors" then
			walk(c, depth, indent)
		end
	end
end
walk(hud, 1, "")

-- doors: icon, word and badge against the hit box
local doors = hud:FindFirstChild("Doors")
if doors then
	for _, d in doors:GetChildren() do
		if d:IsA("GuiObject") and visible(d) then
			track(d)
			local x, y, w, h = rect(d)
			local line = { ("DOOR %s box x%d-%d y%d-%d c(%.1f,%.1f)"):format(d.Name, x, x + w, y, y + h, x + w / 2, y + h / 2) }
			for _, k in d:GetDescendants() do
				if k:IsA("GuiObject") and visible(k) and k.AbsoluteSize.X >= 2 then
					local kx, ky, kw, kh = rect(k)
					local nm = k.Name
					if nm == "Icon" or nm == "Word" or nm == "Art" or nm == "Badge" or nm == "Mark" or nm == "Ring" then
						line[#line + 1] = ("%s dx=%.1f dy=%.1f (%dx%d)"):format(nm, kx + kw / 2 - (x + w / 2), ky + kh / 2 - (y + h / 2), kw, kh)
					end
				end
			end
			out[#out + 1] = table.concat(line, " | ")
		end
	end
end

for _, b in { "top", "bottom" } do
	local list = band[b]
	if #list > 0 then
		table.sort(list, function(a, c)
			return a.x0 < c.x0
		end)
		local l = list[1]
		local r = list[1]
		for _, e in list do
			if e.x1 > r.x1 then
				r = e
			end
		end
		out[#out + 1] = ("BAND %s: left %s margin %d | right %s margin %d | diff %d"):format(b, l.name, l.x0, r.name, hs.X - r.x1, l.x0 - (hs.X - r.x1))
	end
end

-- everything else that is showing: other ScreenGuis (toasts, banners, hints)
local others = {}
for _, g in pg:GetChildren() do
	if g:IsA("ScreenGui") and g ~= hud and g.Enabled then
		local n = 0
		for _, c in g:GetDescendants() do
			if c:IsA("GuiObject") and visible(c) and c.AbsoluteSize.X >= 2 and c.AbsoluteSize.Y >= 2 and c.BackgroundTransparency < 1 then
				n += 1
			end
		end
		if n > 0 then
			others[#others + 1] = g.Name .. "(" .. n .. ")"
			if g.Name == "Toasts" or g.Name == "FirstHint" or g.Name == "Tournament" then
				for _, c in g:GetChildren() do
					if c:IsA("GuiObject") and visible(c) and c.AbsoluteSize.X >= 2 then
						out[#out + 1] = g.Name .. "/" .. row(c, "")
					end
				end
			end
		end
	end
end
out[#out + 1] = "OTHER GUIS: " .. table.concat(others, ", ")
return table.concat(out, "\n")
