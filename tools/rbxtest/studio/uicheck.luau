--!nonstrict
-- The automatic part of the UI usability and style audit. Works on the rects that
-- tools/rbxtest/studio/overlap.luau `collect` reads from a live tree, and on a token list the game supplies
-- (its palette, fonts, minimum tap and text sizes, the engine's default look). Pure: no engine global.
--
-- tokens = {
--   minTap, minText         px
--   minContrast             ratio for text under `largeText` px (default 4.5, the WCAG AA level for normal text)
--   largeContrast           ratio for text of `largeText` px or more (default 3.0)
--   largeText               px (default 24)
--   palette                 { name = { r, g, b } }  every colour a surface or text may use
--   paletteTolerance        per channel, 0-255 (default 6)
--   fonts                   { "FontName", ... }
--   defaultButton           { bg = { r, g, b }, fonts = { "SourceSans", ... } }  the engine's default look
-- }
--
-- check(rects, tokens, opts) -> { findings = { { kind, severity, name, detail } }, counts = { kind = n } }
-- kinds: tap (button under minTap), text-size (under minText), contrast, default-look, font, palette,
-- unlabelled (a button with no text or image). Severities: "major" for things that make an action unclear or
-- untappable (tap, unlabelled, default-look), "minor" for the rest. A disabled look (text or background at
-- 40% transparency or more) is exempt from contrast, as the style guide defines it.

local UICheck = {}

-- Contrast -------------------------------------------------------------------------------------------

local function linear(channel)
	local c = channel / 255
	if c <= 0.03928 then
		return c / 12.92
	end
	return ((c + 0.055) / 1.055) ^ 2.4
end

function UICheck.luminance(c)
	return 0.2126 * linear(c[1]) + 0.7152 * linear(c[2]) + 0.0722 * linear(c[3])
end

-- WCAG contrast ratio between two { r, g, b } colours, 1 to 21.
function UICheck.contrast(a, b)
	local la, lb = UICheck.luminance(a), UICheck.luminance(b)
	if la < lb then
		la, lb = lb, la
	end
	return (la + 0.05) / (lb + 0.05)
end

local function close(a, b, tol)
	return math.abs(a[1] - b[1]) <= tol and math.abs(a[2] - b[2]) <= tol and math.abs(a[3] - b[3]) <= tol
end

-- The palette name a colour matches, or nil.
function UICheck.paletteName(color, palette, tol)
	for name, c in palette do
		if close(color, c, tol) then
			return name
		end
	end
	return nil
end

local function hex(c)
	return ("#%02X%02X%02X"):format(c[1], c[2], c[3])
end

-- The checks -------------------------------------------------------------------------------------------

function UICheck.check(rects, tokens, opts)
	opts = opts or {}
	local tol = tokens.paletteTolerance or 6
	local largeText = tokens.largeText or 24
	local byId, children = {}, {}
	for _, r in rects do
		byId[r.id] = r
		if r.parent then
			children[r.parent] = children[r.parent] or {}
			table.insert(children[r.parent], r)
		end
	end
	local function hasLabel(r) -- text or an image on the button or anything inside it
		if (r.text or "") ~= "" or r.image then
			return true
		end
		for _, c in children[r.id] or {} do
			if c.visible and hasLabel(c) then
				return true
			end
		end
		return false
	end
	-- An invisible button laid over a card (no background of its own) is labelled by the card it covers.
	local function labelled(r)
		if hasLabel(r) then
			return true
		end
		local parent = r.parent and byId[r.parent]
		return not r.bg and not r.image and parent ~= nil and hasLabel(parent)
	end
	local function hasImageSibling(r)
		for _, c in children[r.parent or -1] or {} do
			if c ~= r and c.visible and c.image then
				return true
			end
		end
		return false
	end
	-- The colour behind a text: the nearest opaque background, the element's own first.
	local function backdrop(r)
		local cursor, guard = r, 0
		while cursor and guard < 100 do
			if cursor.bgColor and (cursor.bgTransparency or 1) < 0.5 and cursor.visible then
				if cursor.gradient then
					return nil -- a gradient recolours the fill: the colour behind the text is unknown
				end
				return cursor.bgColor, cursor
			end
			if cursor.image and cursor ~= r then
				return nil -- a picture behind the text: the colour is unknown
			end
			cursor = cursor.parent and byId[cursor.parent]
			guard += 1
		end
		return nil
	end

	local findings, counts = {}, {}
	local function add(kind, severity, r, detail)
		counts[kind] = (counts[kind] or 0) + 1
		table.insert(findings, { kind = kind, severity = severity, name = r.name, detail = detail })
	end
	local palettes = {} -- off-palette colours, grouped so one colour is one finding
	local fontsSeen = {}

	for _, r in rects do
		if r.visible and not r.rotated and r.w > 0 and r.h > 0 then
			if r.button and (tokens.minTap and (r.w < tokens.minTap or r.h < tokens.minTap)) then
				add("tap", "major", r, ("%dx%d, the smallest tap target is %d"):format(r.w, r.h, tokens.minTap))
			end
			if r.button and not labelled(r) then
				add("unlabelled", "major", r, "a button with no text or image says nothing about what it does")
			end
			if r.button and r.class == "TextButton" and tokens.defaultButton then
				local d = tokens.defaultButton
				local plainFont = false
				for _, f in d.fonts or {} do
					plainFont = plainFont or r.font == f
				end
				if r.bgColor and close(r.bgColor, d.bg, 2) and (r.bgTransparency or 1) < 0.5 then
					add("default-look", "major", r, "the engine's default grey button colour")
				elseif plainFont and (r.text or "") ~= "" then
					add("default-look", "major", r, "the engine's default font (" .. r.font .. ") on a button")
				end
			end
			if (r.text or "") ~= "" and r.font then
				if tokens.fonts and not table.find(tokens.fonts, r.font) then
					fontsSeen[r.font] = fontsSeen[r.font] or { n = 0, first = r }
					fontsSeen[r.font].n += 1
				end
				if tokens.minText and r.fontPx and r.fontPx > 0 and r.fontPx < tokens.minText - 0.5 then
					add("text-size", "minor", r, ("%.0f px, the smallest text is %d"):format(r.fontPx, tokens.minText))
				end
				local disabled = (r.textTransparency or 0) >= 0.4
				local bg = backdrop(r)
				-- A glyph with no letters or digits (an emoji) draws in its own colours: the text colour says nothing.
				if r.textColor and bg and not disabled and not hasImageSibling(r) and string.find(r.text, "%w") then
					local need = if (r.fontPx or 0) >= largeText then (tokens.largeContrast or 3) else (tokens.minContrast or 4.5)
					local ratio = UICheck.contrast(r.textColor, bg)
					if ratio < need then
						add("contrast", "minor", r, ("%s on %s is %.1f:1, needs %.1f:1"):format(hex(r.textColor), hex(bg), ratio, need))
					end
				end
				if tokens.palette and r.textColor and not UICheck.paletteName(r.textColor, tokens.palette, tol) then
					local key = "text " .. hex(r.textColor)
					palettes[key] = palettes[key] or { n = 0, first = r }
					palettes[key].n += 1
				end
			end
			if tokens.palette and r.bgColor and (r.bgTransparency or 1) < 0.5 and not UICheck.paletteName(r.bgColor, tokens.palette, tol) then
				local key = "fill " .. hex(r.bgColor)
				palettes[key] = palettes[key] or { n = 0, first = r }
				palettes[key].n += 1
			end
		end
	end
	for font, info in fontsSeen do
		add("font", "minor", info.first, ("font %s is not in the style guide (%d texts)"):format(font, info.n))
	end
	for key, info in palettes do
		add("palette", "minor", info.first, ("%s is not a palette token (%d elements)"):format(key, info.n))
	end
	table.sort(findings, function(a, b)
		if a.severity ~= b.severity then
			return a.severity == "major"
		end
		if a.kind ~= b.kind then
			return a.kind < b.kind
		end
		return a.name < b.name
	end)
	return { findings = findings, counts = counts }
end

function UICheck.format(label, result, limit)
	limit = limit or 10
	local kinds = {}
	for kind, n in result.counts do
		table.insert(kinds, kind .. "=" .. n)
	end
	table.sort(kinds)
	local out = { ("%s style: %d findings %s"):format(label, #result.findings, table.concat(kinds, " ")) }
	local shown = {}
	for _, f in result.findings do
		shown[f.kind] = (shown[f.kind] or 0) + 1
		if shown[f.kind] <= limit then
			table.insert(out, ("  %s %s '%s' %s"):format(string.upper(f.severity), f.kind, f.name, f.detail))
		end
	end
	return out
end

return UICheck
