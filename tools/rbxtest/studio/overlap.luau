--!nonstrict
-- The overlap audit: finds GUI elements that cover each other without the design saying so, elements
-- clipped away by an ancestor or pushed off the screen, and text that does not fit its label.
-- Pure: `find` and `layout` touch no engine global, so a Lune spec runs them on made-up rects; `collect`
-- reads a live tree through duck-typed members, so the same spec runs it on fake nodes.
--
-- A rect is a table (all numbers in pixels, screen space):
--   id, name            unique id; a readable path for reports
--   parent              the id of the nearest collected ancestor (nil at a root)
--   x, y, w, h          AbsolutePosition and AbsoluteSize
--   z                   display layer (informational)
--   visible             effectively visible (own Visible, ancestors, the ScreenGui, not fully transparent)
--   bg                  paints a background (BackgroundTransparency below 0.95)
--   image               draws an image
--   text, textW, textH  the text and its TextBounds; alignX, alignY are 0, 0.5 or 1
--   intended            the reason string from the element's IntendedOverlap attribute, or nil
--   scope               "inside" (the IntendedScope attribute): the mark covers only overlaps inside its own subtree
--   clips, scroll       ClipsDescendants / is a ScrollingFrame (always clips; its content scrolls)
--   rotated             this element or an ancestor is rotated (its box is not reliable: skipped)
-- An element "paints" if it has a background, an image or text. Layout wrappers that paint nothing never
-- count. Text with no background counts as the box of its text, not of its label.
--
-- Rules:
--   * two painting elements that intersect and are not ancestor and descendant are an overlap;
--   * unless one of them, or an ancestor of one, carries IntendedOverlap = "<reason>": then it is listed
--     as intended (grouped by reason) and does not fail the audit;
--   * an element cut by an ancestor's ClipsDescendants is "clipped" (a finding); content scrolled out of a
--     ScrollingFrame is expected and ignored; an element outside the screen is "offscreen";
--   * text taller or wider than its label (TextBounds against AbsoluteSize) is "overflow".
--
-- In Studio the module is installed as a ModuleScript in the playtest (see scripts/studio/overlap-audit.luau).

local Overlap = {}

Overlap.DEFAULTS = {
	tolerance = 1, -- px: touching edges and rounding are not overlap
	minArea = 16, -- px^2: smaller overlaps are ignored
}

-- Geometry -------------------------------------------------------------------------------------------

local function area(r)
	return if r then r.w * r.h else 0
end

local function intersect(a, b)
	if not a or not b then
		return nil
	end
	local x1, y1 = math.max(a.x, b.x), math.max(a.y, b.y)
	local x2, y2 = math.min(a.x + a.w, b.x + b.w), math.min(a.y + a.h, b.y + b.h)
	if x2 <= x1 or y2 <= y1 then
		return nil
	end
	return { x = x1, y = y1, w = x2 - x1, h = y2 - y1 }
end
Overlap.intersect = intersect

-- Where a child lands inside a parent rect, from the numbers a UDim2 holds. `spec`:
--   size = { sx, ox, sy, oy }, pos = { sx, ox, sy, oy }, anchor = { ax, ay }
--   aspect = number (UIAspectRatioConstraint, DominantAxis Width, FitWithinMaxSize: shrinks to fit)
--   maxSize = { w, h } (UISizeConstraint)
-- The parent is the content rect (inside any UIPadding). Returns { x, y, w, h }.
function Overlap.layout(parent, spec)
	local size = spec.size or { 1, 0, 1, 0 }
	local pos = spec.pos or { 0, 0, 0, 0 }
	local anchor = spec.anchor or { 0, 0 }
	local w = size[1] * parent.w + size[2]
	local h = size[3] * parent.h + size[4]
	if spec.maxSize then
		w, h = math.min(w, spec.maxSize[1]), math.min(h, spec.maxSize[2])
	end
	if spec.aspect then
		-- Fit within the box the size gave: the smaller side decides.
		local side = math.min(w / spec.aspect, h)
		w, h = side * spec.aspect, side
	end
	local x = parent.x + pos[1] * parent.w + pos[2] - anchor[1] * w
	local y = parent.y + pos[3] * parent.h + pos[4] - anchor[2] * h
	return { x = x, y = y, w = w, h = h }
end

-- The rect inside `r` after UIPadding of `p` px on every side.
function Overlap.inset(r, p)
	return { x = r.x + p, y = r.y + p, w = r.w - 2 * p, h = r.h - 2 * p }
end

-- The box that text occupies inside its label.
local function ink(r)
	if (r.text or "") == "" or not r.textW or r.textW <= 0 then
		return { x = r.x, y = r.y, w = r.w, h = r.h }
	end
	local ax, ay = r.alignX or 0.5, r.alignY or 0.5
	return { x = r.x + (r.w - r.textW) * ax, y = r.y + (r.h - r.textH) * ay, w = r.textW, h = r.textH }
end

-- Finding -----------------------------------------------------------------------------------------------

-- find(rects, opts) -> findings
--   opts.screen = { w, h } (default: no off-screen check), opts.tolerance, opts.minArea
-- findings = {
--   checked,                       painting elements looked at
--   overlaps  = { { a, b, area, pctA, pctB, rect } }   unintended, largest first
--   intended  = { { a, b, area, reason } }              declared with IntendedOverlap
--   clipped   = { { name, visiblePct } }
--   offscreen = { { name, outsidePx } }
--   overflow  = { { name, textW, textH, w, h } }
--   ok = true when overlaps, clipped, offscreen and overflow are all empty
-- }
function Overlap.find(rects, opts)
	opts = opts or {}
	local tol = opts.tolerance or Overlap.DEFAULTS.tolerance
	local minArea = opts.minArea or Overlap.DEFAULTS.minArea
	local screen = opts.screen
	local byId = {}
	for _, r in rects do
		byId[r.id] = r
	end
	local function ancestorsOf(r)
		local list, cursor, guard = {}, r.parent and byId[r.parent], 0
		while cursor and guard < 200 do
			table.insert(list, cursor)
			cursor = cursor.parent and byId[cursor.parent]
			guard += 1
		end
		return list
	end
	local function isAncestor(a, b) -- a is an ancestor of b
		for _, anc in ancestorsOf(b) do
			if anc == a then
				return true
			end
		end
		return false
	end
	-- The nearest element, the rect itself or an ancestor, that carries IntendedOverlap.
	local function markerOf(r)
		if r.intended then
			return r
		end
		for _, anc in ancestorsOf(r) do
			if anc.intended then
				return anc
			end
		end
		return nil
	end
	-- A mark covers an overlap with `other` unless it is scoped "inside" (an art object such as a wheel): then it
	-- covers only overlaps between two elements of its own subtree, so something laid over the art is still found.
	local function covers(marker, other)
		if not marker then
			return false
		end
		if marker.scope ~= "inside" then
			return true
		end
		return other == marker or isAncestor(marker, other)
	end

	local findings = { checked = 0, overlaps = {}, intended = {}, clipped = {}, offscreen = {}, overflow = {} }
	local live = {}
	for _, r in rects do
		if r.visible and r.w > 0 and r.h > 0 and not r.rotated then
			local own = { x = r.x, y = r.y, w = r.w, h = r.h }
			local hard, soft = own, own -- cut by clipping ancestors / by those and by scrolling ones
			local region -- what the clipping ancestors leave of the screen (nil: nothing clips this element)
			for _, anc in ancestorsOf(r) do
				if anc.clips or anc.scroll then
					local box = { x = anc.x, y = anc.y, w = anc.w, h = anc.h }
					region = if region then intersect(region, box) else box
					soft = intersect(soft, box)
					if not anc.scroll then
						hard = intersect(hard, box)
					end
				end
			end
			if soft == nil and hard ~= nil then
				-- Scrolled out of view: expected, nothing to report.
			else
				local shown = hard and area(hard) / area(own) or 0
				-- An art object marked scope "inside" clips its own parts on purpose (the odds pie's half discs).
				local marker = markerOf(r)
				local clippedByDesign = marker ~= nil and marker.scope == "inside"
				if shown < 1 - 0.001 and area(own) - area(hard) > minArea and not clippedByDesign then
					table.insert(findings.clipped, { name = r.name, visiblePct = math.floor(shown * 1000 + 0.5) / 10 })
				end
				if soft then
					if screen then
						local inside = intersect(soft, { x = 0, y = 0, w = screen.w, h = screen.h })
						local outside = area(soft) - area(inside)
						if outside > minArea then
							table.insert(findings.offscreen, { name = r.name, outsidePx = math.floor(outside) })
						end
					end
					if (r.text or "") ~= "" and r.textW and (r.textW - r.w > tol or r.textH - r.h > tol) then
						table.insert(findings.overflow, { name = r.name, textW = r.textW, textH = r.textH, w = r.w, h = r.h })
					end
					if r.bg or r.image or (r.text or "") ~= "" then
						local shape = soft
						if not (r.bg or r.image) then
							shape = ink(r) -- the text box, which may spill past the label, but not past a clipping ancestor
							if region then
								shape = intersect(shape, region)
							end
						end
						if shape then
							table.insert(live, { r = r, shape = shape, marker = markerOf(r) })
						end
					end
				end
			end
		end
	end
	findings.checked = #live

	for i = 1, #live do
		for j = i + 1, #live do
			local a, b = live[i], live[j]
			local hit = intersect(a.shape, b.shape)
			if hit and hit.w > tol and hit.h > tol and area(hit) >= minArea and not isAncestor(a.r, b.r) and not isAncestor(b.r, a.r) then
				local reason = if covers(a.marker, b.r) then a.marker.intended elseif covers(b.marker, a.r) then b.marker.intended else nil
				if reason then
					table.insert(findings.intended, { a = a.r.name, b = b.r.name, area = area(hit), reason = reason })
				else
					table.insert(findings.overlaps, {
						a = a.r.name,
						b = b.r.name,
						area = math.floor(area(hit)),
						pctA = math.floor(area(hit) / area(a.shape) * 1000 + 0.5) / 10,
						pctB = math.floor(area(hit) / area(b.shape) * 1000 + 0.5) / 10,
						rect = hit,
					})
				end
			end
		end
	end
	table.sort(findings.overlaps, function(p, q)
		return p.area > q.area
	end)
	findings.ok = #findings.overlaps == 0 and #findings.clipped == 0 and #findings.offscreen == 0 and #findings.overflow == 0
	return findings
end

-- Lines for a report. Intended overlaps are summarised per reason.
function Overlap.format(label, findings, limit)
	limit = limit or 12
	local out = {
		("%s: %s (%d painting elements; %d overlaps, %d clipped, %d off-screen, %d text overflow, %d intended)"):format(
			label,
			if findings.ok then "OK" else "FAIL",
			findings.checked,
			#findings.overlaps,
			#findings.clipped,
			#findings.offscreen,
			#findings.overflow,
			#findings.intended
		),
	}
	local function section(tag, list, line)
		for i, item in list do
			if i > limit then
				table.insert(out, ("  %s ... %d more"):format(tag, #list - limit))
				break
			end
			table.insert(out, "  " .. tag .. " " .. line(item))
		end
	end
	section("OVERLAP", findings.overlaps, function(o)
		return ("'%s' x '%s' %d px2 (%.1f%% / %.1f%%)"):format(o.a, o.b, o.area, o.pctA, o.pctB)
	end)
	section("CLIPPED", findings.clipped, function(c)
		return ("'%s' %.1f%% visible"):format(c.name, c.visiblePct)
	end)
	section("OFFSCREEN", findings.offscreen, function(c)
		return ("'%s' %d px2 outside"):format(c.name, c.outsidePx)
	end)
	section("TEXT-OVERFLOW", findings.overflow, function(c)
		return ("'%s' text %dx%d in %dx%d"):format(c.name, c.textW, c.textH, c.w, c.h)
	end)
	local reasons = {}
	for _, item in findings.intended do
		reasons[item.reason] = (reasons[item.reason] or 0) + 1
	end
	for reason, n in reasons do
		table.insert(out, ("  intended x%d: %s"):format(n, reason))
	end
	return out
end

-- Collecting rects from a live tree ---------------------------------------------------------------------

local function enumName(value)
	if value == nil then
		return ""
	end
	return (tostring(value):match("([%w_]+)$")) or tostring(value)
end

local ALIGN_X = { Left = 0, Center = 0.5, Right = 1 }
local ALIGN_Y = { Top = 0, Center = 0.5, Bottom = 1 }

local function rgb(c)
	if not c then
		return nil
	end
	return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
end

-- collect(root) -> rects, stats. `root` is a PlayerGui, a ScreenGui or any GuiObject. Reads, per GuiObject:
-- Visible, AbsolutePosition, AbsoluteSize, ZIndex, Rotation, ClipsDescendants, BackgroundTransparency and
-- Color3, GroupTransparency, the attribute IntendedOverlap and, for text and image classes, Text,
-- TextBounds, alignment, Font, colours, sizes, Image, and whether a UIGradient recolours the fill. The style fields feed tools/rbxtest/studio/uicheck.
-- `opts.inset` ({ X, Y } of GuiService:GetGuiInset()) turns the coordinates of a ScreenGui that respects the
-- inset (IgnoreGuiInset = false) into screen coordinates, so every rect is measured against the viewport.
function Overlap.collect(root, opts)
	local rects, stats, nextId = {}, { hidden = 0, rotated = 0, total = 0 }, 0
	local inset = (opts and opts.inset) or { X = 0, Y = 0 }

	local function walk(inst, parentId, parentVisible, parentRotated, shift)
		for _, c in inst:GetChildren() do
			if c:IsA("ScreenGui") then
				if c.Enabled then
					walk(c, nil, true, false, c.IgnoreGuiInset == false)
				end
			elseif c:IsA("GuiObject") then
				stats.total += 1
				nextId += 1
				local id = nextId
				local visible = parentVisible and c.Visible
				local bgT = c.BackgroundTransparency
				if c:IsA("CanvasGroup") and c.GroupTransparency >= 0.95 then
					visible = false
				end
				local rotated = parentRotated or c.Rotation ~= 0
				local path = c.Name
				do
					local cursor, depth = c.Parent, 0
					while cursor and cursor ~= root and depth < 3 do
						path = cursor.Name .. "/" .. path
						cursor = cursor.Parent
						depth += 1
					end
				end
				local gradient = false
				for _, k in c:GetChildren() do
					if k.ClassName == "UIGradient" then
						gradient = true
					end
				end
				local isText = c:IsA("TextLabel") or c:IsA("TextButton") or c:IsA("TextBox")
				local isImage = c:IsA("ImageLabel") or c:IsA("ImageButton")
				local text = if isText and c.TextTransparency < 0.95 then c.Text else ""
				local lines = 1
				for _ in string.gmatch(text, "\n") do
					lines += 1
				end
				local pos, size = c.AbsolutePosition, c.AbsoluteSize
				local r = {
					id = id,
					name = path,
					parent = parentId,
					x = pos.X + (if shift then inset.X else 0),
					y = pos.Y + (if shift then inset.Y else 0),
					w = size.X,
					h = size.Y,
					z = c.ZIndex,
					visible = visible and size.X > 0 and size.Y > 0,
					bg = bgT < 0.95,
					image = isImage and c.Image ~= "" and c.ImageTransparency < 0.95,
					text = text,
					clips = c.ClipsDescendants,
					scroll = c:IsA("ScrollingFrame"),
					rotated = rotated,
					intended = c:GetAttribute("IntendedOverlap"),
					scope = c:GetAttribute("IntendedScope"),
					class = c.ClassName,
					button = c:IsA("GuiButton"),
					bgColor = rgb(c.BackgroundColor3),
					bgTransparency = bgT,
					gradient = gradient, -- a UIGradient recolours the fill: the colour above is not what is drawn
				}
				if isText then
					r.textW, r.textH = c.TextBounds.X, c.TextBounds.Y
					r.alignX = ALIGN_X[enumName(c.TextXAlignment)] or 0.5
					r.alignY = ALIGN_Y[enumName(c.TextYAlignment)] or 0.5
					r.font = enumName(c.Font)
					r.textColor = rgb(c.TextColor3)
					r.textTransparency = c.TextTransparency
					r.textScaled = c.TextScaled
					r.fontPx = if c.TextScaled then c.TextBounds.Y / lines else c.TextSize
				end
				if visible == false then
					stats.hidden += 1
				end
				if rotated then
					stats.rotated += 1
				end
				table.insert(rects, r)
				walk(c, id, visible, rotated, shift)
			elseif not c:IsA("LayerCollector") and #c:GetChildren() > 0 then
				walk(c, parentId, parentVisible, parentRotated, shift) -- a Folder or similar holding GUI
			end
		end
	end

	if root:IsA("ScreenGui") then
		if root.Enabled then
			walk(root, nil, true, false, root.IgnoreGuiInset == false)
		end
	elseif root:IsA("GuiObject") then
		-- The root itself, then its children; build a one-child wrapper by walking its parent's list.
		local wrapper = {
			GetChildren = function()
				return { root }
			end,
		}
		walk(wrapper, nil, true, false, false)
	else
		walk(root, nil, true, false, false)
	end
	return rects, stats
end

-- One call for Studio: collect, find, format. `label` names the screen and state.
function Overlap.audit(root, label, screen, inset)
	local rects, stats = Overlap.collect(root, { inset = inset })
	local findings = Overlap.find(rects, { screen = screen })
	local lines = Overlap.format(label, findings)
	if stats.rotated > 0 then
		table.insert(lines, ("  skipped %d rotated elements (their boxes are not reliable)"):format(stats.rotated))
	end
	return lines, findings, rects
end

return Overlap
