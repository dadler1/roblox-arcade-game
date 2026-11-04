-- Icon weight and optical size (reviewer rubric R3, 2026-11-03: Daniel found the Daily Gift check mark thin next to heavy neighbours).
-- Every kind in client/DrawnIcons is drawn into a fake frame, measured, and held to a floor: its main stroke is not hairline, it fills
-- most of its square, and the bold marks that stand alone as a badge (tick, plus) are bolder still. The measurements come from the
-- drawn Frames themselves (size, rotation, strokes), so a redrawn icon is checked by what it draws, not by what a comment says.

local roblox = require("@lune/roblox")

local SIZE = 100 -- a big square so the numbers read as percentages
local MIN_STROKE = 0.09 -- the median stroke of any icon, as a share of its square (hairline below this)
local MIN_MARK_STROKE = 0.2 -- tick and plus: they are the whole picture, so they must be bold
local MAX_STROKE = 0.34 -- above this a stroke is a blob
local MIN_FILL = 0.6 -- the icon spans at least this much of its square on its longer side
local MARKS = { tick = true, plus = true }

local function median(values: { number }): number
	table.sort(values)
	local n = #values
	if n == 0 then
		return 0
	end
	return if n % 2 == 1 then values[(n + 1) // 2] else (values[n // 2] + values[n // 2 + 1]) / 2
end

-- The drawn icon as a list of rotated rectangles in the icon's own square (centre, size, angle), plus the stroke thickness of every
-- stroke-like part: a bar contributes its thinner side, an outlined shape its UIStroke. Solid squares and discs (the dot of a list, a
-- hub, a notch) are not strokes and are left out of the weight.
local function measure(icon: any): ({ { cx: number, cy: number, w: number, h: number, angle: number } }, { number })
	local rects, strokes = {}, {}
	local function walk(frame: any, cx: number, cy: number, width: number, height: number, angle: number)
		for _, child in frame:GetChildren() do
			if child.ClassName == "Frame" then
				local size = child.Size
				local w = size.X.Scale * width + size.X.Offset
				local h = size.Y.Scale * height + size.Y.Offset
				local px = child.Position.X.Scale * width + child.Position.X.Offset
				local py = child.Position.Y.Scale * height + child.Position.Y.Offset
				-- the child's centre relative to its parent's centre, turned by the parent's angle
				local dx = px - width / 2 + (0.5 - child.AnchorPoint.X) * 0 -- anchored at the centre in every drawing
				local dy = py - height / 2
				local rad = math.rad(angle)
				local x = cx + dx * math.cos(rad) - dy * math.sin(rad)
				local y = cy + dx * math.sin(rad) + dy * math.cos(rad)
				local total = angle + child.Rotation
				table.insert(rects, { cx = x, cy = y, w = w, h = h, angle = total })
				local stroke = child:FindFirstChildOfClass("UIStroke")
				if stroke then
					table.insert(strokes, stroke.Thickness)
				elseif child.BackgroundTransparency < 1 then
					local thin, long = math.min(w, h), math.max(w, h)
					if thin / long < 0.7 then
						table.insert(strokes, thin)
					end
				end
				walk(child, x, y, w, h, total)
			end
		end
	end
	walk(icon, SIZE / 2, SIZE / 2, SIZE, SIZE, icon.Rotation)
	return rects, strokes
end

-- The extent of the icon on each axis: the union of the corners of every rotated rectangle.
local function extent(rects: { any }): (number, number)
	local minX, maxX, minY, maxY = math.huge, -math.huge, math.huge, -math.huge
	for _, r in rects do
		local rad = math.rad(r.angle)
		local c, s = math.cos(rad), math.sin(rad)
		for _, sx in { -0.5, 0.5 } do
			for _, sy in { -0.5, 0.5 } do
				local x = r.cx + sx * r.w * c - sy * r.h * s
				local y = r.cy + sx * r.w * s + sy * r.h * c
				minX, maxX, minY, maxY = math.min(minX, x), math.max(maxX, x), math.min(minY, y), math.max(maxY, y)
			end
		end
	end
	return maxX - minX, maxY - minY
end

return function(t)
	local DrawnIcons = t.load("src/client/DrawnIcons.luau")
	t.check("DrawnIcons lists its kinds", #DrawnIcons.Kinds >= 10)

	local weights = {}
	for _, kind in DrawnIcons.Kinds do
		local holder = roblox.Instance.new("Frame")
		local icon = DrawnIcons.draw(holder, kind, SIZE, roblox.Color3.new(1, 1, 1))
		local rects, strokes = measure(icon)
		t.check(kind .. " draws something", #rects > 0)
		if #rects == 0 then
			continue
		end
		local width, height = extent(rects)
		local fill = math.max(width, height) / SIZE
		t.check(string.format("%s fills at least %d%% of its square (%.0f%%)", kind, MIN_FILL * 100, fill * 100), fill >= MIN_FILL)
		if #strokes == 0 then
			continue -- a solid shape (the shield) has no stroke to weigh
		end
		local weight = median(strokes) / SIZE
		weights[kind] = weight
		t.check(string.format("%s main stroke is not hairline (%.3f of its square, floor %.2f)", kind, weight, MIN_STROKE), weight >= MIN_STROKE)
		t.check(string.format("%s main stroke is not a blob (%.3f, ceiling %.2f)", kind, weight, MAX_STROKE), weight <= MAX_STROKE)
		if MARKS[kind] then
			t.check(string.format("%s stands alone as a badge so it is bold (%.3f, floor %.2f)", kind, weight, MIN_MARK_STROKE), weight >= MIN_MARK_STROKE)
		end
	end

	-- The two marks that sit side by side on the HUD (the Gift door's tick and the readout's plus) weigh the same.
	if weights.tick and weights.plus then
		t.check("tick and plus have the same weight (within 10%)", math.abs(weights.tick - weights.plus) / weights.plus <= 0.1)
	end
end
