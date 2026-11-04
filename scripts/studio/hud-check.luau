-- The main-screen HUD in numbers (session hud-balance, 2026-11-03): where the ticket readout, the shop +, the doors and
-- the +N slot are, their words' baselines, gaps between neighbours and the touch zones. Run with execute_luau, datamodel_type
-- "Client", during a playtest in the lobby (set the device simulator BEFORE starting play). Returns one string.
-- Thumb zones follow Roblox's default touch controls: thumbstick bottom-left (x < 190, taller than 170 px from the bottom) and
-- jump bottom-right (x > width - 190 on a landscape screen).
local Players = game:GetService("Players")
local pg = Players.LocalPlayer.PlayerGui
local hud = pg:FindFirstChild("Hud")
if not hud then
	return "no Hud"
end
local vp = workspace.CurrentCamera.ViewportSize
local origin = hud.AbsolutePosition
local size = hud.AbsoluteSize
local out = { ("viewport %dx%d, hud origin %d,%d size %dx%d"):format(vp.X, vp.Y, origin.X, origin.Y, size.X, size.Y) }

local function visible(o)
	local p = o
	while p and p ~= hud do
		if p:IsA("GuiObject") and not p.Visible then
			return false
		end
		p = p.Parent
	end
	return true
end

local rects = {}
local function add(name, o)
	if o and o:IsA("GuiObject") and visible(o) and o.AbsoluteSize.X > 0 then
		local p, s = o.AbsolutePosition - origin, o.AbsoluteSize
		rects[#rects + 1] = { name = name, x0 = p.X, y0 = p.Y, x1 = p.X + s.X, y1 = p.Y + s.Y }
		return rects[#rects]
	end
	return nil
end

add("Ticket", hud:FindFirstChild("TicketButton"))
add("ShopPlus", hud:FindFirstChild("ShopPlus"))
add("AuraSlot", hud:FindFirstChild("AuraSlot"))
local words = {}
local doors = hud:FindFirstChild("Doors")
if doors then
	for _, d in doors:GetChildren() do
		local r = add(d.Name, d)
		if r then
			local w = d:FindFirstChild("Word")
			if w and w.Visible then
				local wy = w.AbsolutePosition.Y - origin.Y
				words[#words + 1] = ("%s word y %d-%d (text %s, size %d)"):format(d.Name, wy, wy + w.AbsoluteSize.Y, w.Text, w.TextSize)
			else
				words[#words + 1] = d.Name .. " NO WORD"
			end
		end
	end
end

table.sort(rects, function(a, b)
	return a.name < b.name
end)
for _, r in rects do
	local w, h = r.x1 - r.x0, r.y1 - r.y0
	local tap = (r.name ~= "Ticket" and r.name ~= "AuraSlot") and (w < 44 or h < 44)
	out[#out + 1] = ("%-14s x %4d-%4d  y %4d-%4d  %3dx%3d  centre %5.1f,%5.1f%s"):format(
		r.name, r.x0, r.x1, r.y0, r.y1, w, h, (r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2, if tap then "  <<< under 44 px" else ""
	)
end
for _, line in words do
	out[#out + 1] = line
end

-- gaps between neighbours (closest edge to edge); a pair that overlaps is flagged. The + docks on the ticket on purpose.
local landscape = size.X > size.Y
for i = 1, #rects do
	for j = i + 1, #rects do
		local a, b = rects[i], rects[j]
		local dx = math.max(a.x0 - b.x1, b.x0 - a.x1)
		local dy = math.max(a.y0 - b.y1, b.y0 - a.y1)
		local gap = math.max(dx, dy)
		local docked = (a.name == "ShopPlus" and b.name == "Ticket") or (a.name == "Ticket" and b.name == "ShopPlus")
		if gap < 8 and not docked then
			out[#out + 1] = ("TOO CLOSE %s / %s gap %d"):format(a.name, b.name, gap)
		end
	end
end

-- touch zones
for _, r in rects do
	if r.name ~= "Ticket" and r.name ~= "ShopPlus" and r.name ~= "AuraSlot" then
		local fromBottom = size.Y - r.y1
		local topFromBottom = size.Y - r.y0
		if landscape then
			if r.x0 < 190 and r.y1 > size.Y - 170 then
				out[#out + 1] = ("IN THUMBSTICK ZONE: " .. r.name)
			end
			if r.x1 > size.X - 190 and r.y1 > size.Y - 170 then
				out[#out + 1] = ("IN JUMP ZONE: " .. r.name)
			end
		elseif fromBottom < 190 and topFromBottom > 0 then
			out[#out + 1] = ("IN BOTTOM 190 PX: " .. r.name)
		end
		if r.x0 < -1 or r.y0 < -1 or r.x1 > size.X + 1 or r.y1 > size.Y + 1 then
			out[#out + 1] = "OFFSCREEN: " .. r.name
		end
	end
end
return table.concat(out, "\n")
