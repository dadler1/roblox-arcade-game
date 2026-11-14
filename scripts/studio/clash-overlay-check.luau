-- Measures the Timing Clash overlay (R-0043 P6, ClashMeter / ClashLayout) for the device matrix and the mockup's numbers.
-- Run with execute_luau, datamodel_type "Client", during a playtest. Set the device simulator BEFORE starting play (see
-- scripts/studio/README.md, "Measuring UI on devices"); the viewport decides the layout.
--
--   MODE "preview": builds the overlay itself (no battle needed) in each of the nine states of the approved mockup and reports,
--                   per state: the block's box, every control's box, tap targets under 44 px, text under 16 px, overlaps between the
--                   named boxes, the block's centring and its share of the view height, the controls' share of the area.
--                   Use it where no battle is running (the overlay is parented to PlayerGui as "ClashPreview").
--   MODE "live":    the same measurements of the overlay of the battle that is running now (PlayerGui.MogHud) - one state.
--
-- Returns ONE string (execute_luau returns only its first value). Zero lines starting "!!" means the layout passes.
local MODE = _G.CLASH_MODE or "preview"
local SEAT = _G.CLASH_SEAT or 1

local Players = game:GetService("Players")
local pg = Players.LocalPlayer:WaitForChild("PlayerGui")
local vp = workspace.CurrentCamera.ViewportSize
local out = {}

local function visible(o, root)
	local p = o
	while p and p ~= root.Parent do
		if p:IsA("GuiObject") and not p.Visible then
			return false
		end
		p = p.Parent
	end
	return true
end

-- the boxes whose overlap and share matter (the mockup's data-k tags); a name maps to a list of GuiObjects
local TAGGED = { "Leave", "Report", "Skip", "ScorePill", "Clock", "Track", "LampYou", "LampOpp", "StopWait", "Stop", "Locked", "PlateYou", "PlateOpp", "PerfectRibbon", "VerdictRibbon", "AuraStrip", "Rematch", "Done", "SetBonusLine" }

local function rectOf(o)
	local p, s = o.AbsolutePosition, o.AbsoluteSize
	return { x = p.X, y = p.Y, w = s.X, h = s.Y }
end

local function intersects(a, b)
	return a.x < b.x + b.w - 1 and b.x < a.x + a.w - 1 and a.y < b.y + b.h - 1 and b.y < a.y + a.h - 1
end

-- area of the union of boxes (grid sweep, as the mockup's audit does)
local function unionArea(rs)
	local xs, ys = {}, {}
	for _, r in rs do
		table.insert(xs, r.x)
		table.insert(xs, r.x + r.w)
		table.insert(ys, r.y)
		table.insert(ys, r.y + r.h)
	end
	table.sort(xs)
	table.sort(ys)
	local area = 0
	for i = 1, #xs - 1 do
		for j = 1, #ys - 1 do
			local cx, cy = (xs[i] + xs[i + 1]) / 2, (ys[j] + ys[j + 1]) / 2
			for _, r in rs do
				if cx > r.x and cx < r.x + r.w and cy > r.y and cy < r.y + r.h then
					area += (xs[i + 1] - xs[i]) * (ys[j + 1] - ys[j])
					break
				end
			end
		end
	end
	return area
end

local function measure(label, gui)
	local root = gui:FindFirstChild("Root")
	local size = gui.AbsoluteSize
	local scale = root and root:FindFirstChildOfClass("UIScale") and root:FindFirstChildOfClass("UIScale").Scale or 1
	local named = {}
	local lines = {}
	for _, d in root:GetDescendants() do
		if d:IsA("GuiObject") and table.find(TAGGED, d.Name) and visible(d, root) and d.AbsoluteSize.X > 0 then
			table.insert(named, { name = d.Name, rect = rectOf(d), obj = d })
		end
	end
	local block = root:FindFirstChild("Block")
	local blockRect = block and rectOf(block)
	local inset = vp.Y - size.Y -- the top bar the ScreenGui leaves out
	table.insert(lines, ("== %s  gui %dx%d (viewport %dx%d, top inset %d, UI scale %.2f)"):format(label, size.X, size.Y, vp.X, vp.Y, inset, scale))
	if blockRect then
		local cx = blockRect.x + blockRect.w / 2
		table.insert(
			lines,
			("block %dx%d at %.1f,%.1f; centre off by %.2f px; bottom margin %.1f px; share of view height %.1f%% (with margin %.1f%%)"):format(
				blockRect.w,
				blockRect.h,
				blockRect.x,
				blockRect.y,
				cx - size.X / 2,
				size.Y - (blockRect.y + blockRect.h),
				100 * blockRect.h / vp.Y,
				100 * (blockRect.h + (size.Y - (blockRect.y + blockRect.h))) / vp.Y
			)
		)
	end
	local rs = {}
	for _, n in named do
		table.insert(rs, n.rect)
		local r = n.rect
		local extra = ""
		if n.obj:IsA("TextButton") then
			if r.w < 43.5 or r.h < 43.5 then
				extra = "  !! tap target under 44 px"
			end
		end
		table.insert(lines, ("  %-14s %4dx%-4d at %6.1f,%-6.1f%s"):format(n.name, r.w, r.h, r.x, r.y, extra))
	end
	for i = 1, #named do
		for j = i + 1, #named do
			local a, b = named[i], named[j]
			if not a.obj:IsDescendantOf(b.obj) and not b.obj:IsDescendantOf(a.obj) and intersects(a.rect, b.rect) then
				table.insert(lines, ("  !! overlap %s / %s"):format(a.name, b.name))
			end
		end
	end
	for _, d in root:GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and visible(d, root) and d.AbsoluteSize.X > 0 then
			local h = d.TextBounds.Y / math.max(1, #d.Text:split("\n"))
			if h < 15.5 then
				table.insert(lines, ("  !! text under 16 px: '%s' %.1f px (%s)"):format(d.Text:sub(1, 24), h, d.Name))
			end
			if d:IsA("TextButton") and (d.AbsoluteSize.X < 43.5 or d.AbsoluteSize.Y < 43.5) and not table.find(TAGGED, d.Name) then
				table.insert(lines, ("  !! small button '%s' %dx%d"):format(d.Text, d.AbsoluteSize.X, d.AbsoluteSize.Y))
			end
		end
	end
	table.insert(lines, ("controls cover %.1f%% of the view area"):format(100 * unionArea(rs) / (size.X * size.Y)))
	-- the needle against the numbers: its centre is the track's middle plus x times the half travel
	local track, needle = root:FindFirstChild("Track", true), root:FindFirstChild("Needle", true)
	if track and needle and needle.Visible and track.Visible then
		local inner = track:FindFirstChild("Inner")
		if inner then
			local centre = needle.AbsolutePosition.X + needle.AbsoluteSize.X / 2 - inner.AbsolutePosition.X
			table.insert(lines, ("  needle centre %.2f px of the inner track %.1f (middle %.2f)"):format(centre, inner.AbsoluteSize.X, inner.AbsoluteSize.X / 2))
		end
	end
	return table.concat(lines, "\n")
end

if MODE == "live" then
	local gui = pg:FindFirstChild("MogHud")
	if not gui or not gui:FindFirstChild("Root") then
		return "no MogHud with a Root: no clash overlay is running"
	end
	return measure("live", gui)
end

-- MODE "preview"
local client = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client")
local ClashMeter = require(client:WaitForChild("ClashMeter"))
for _, state in ClashMeter.PreviewStates do
	local meter = ClashMeter.new({
		serverNow = function()
			return workspace:GetServerTimeNow()
		end,
		seat = SEAT,
		names = { "Nova", "Pixel Pete" },
		canReport = true,
		tweens = false,
		preview = true,
		wornSet = function()
			return true
		end,
		onLeave = function() end,
		onReport = function() end,
		onSkip = function() end,
	})
	meter.gui.Name = "ClashPreview"
	meter:showState(state)
	task.wait(0.2) -- text bounds and layout settle
	table.insert(out, measure(state, meter.gui))
	meter:destroy()
end
return table.concat(out, "\n")
