--!nonstrict
-- The arcade kit's pure maths (card KIT2, docs/ui/hud-overhaul.md): where the
-- bulbs of a ring go, how many are lit, how many ticket stubs fly, and the word
-- count the text budget is checked with. Pure, so Lune can test it; the parts
-- themselves are built in client/UIArcade.

local Config = require(game.ReplicatedStorage.Shared.Config)

local ArcadeKit = {}

-- Offsets from the ring's centre for `count` bulbs, the first at the top (or
-- `startDegrees` clockwise of it) and the rest clockwise.
function ArcadeKit.ringPositions(count: number, radius: number, startDegrees: number?): { Vector2 }
	local out = {}
	local start = math.rad(startDegrees or 0)
	for i = 0, count - 1 do
		local angle = start + math.pi * 2 * i / count
		table.insert(out, Vector2.new(math.sin(angle) * radius, -math.cos(angle) * radius))
	end
	return out
end

-- How many of `count` bulbs light for `spinnable` earned tickets toward a spin
-- that costs `cost`. It never rounds up: a full ring means a spin is ready.
function ArcadeKit.litBulbs(spinnable: number, cost: number, count: number): number
	if cost <= 0 or spinnable <= 0 then
		return 0
	end
	return math.clamp(math.floor(math.min(spinnable, cost) * count / cost), 0, count)
end

-- The Spin! ring's lit dashes for a profile: tickets earned (never bought ones) toward the spin.
function ArcadeKit.spinLit(tickets: number, paidTickets: number?, cost: number, count: number): number
	return ArcadeKit.litBulbs(math.max(0, tickets - (paidTickets or 0)), cost, count)
end

-- How many stubs fly into the counter for `gain` earned tickets: one per
-- TicketsPerStub, at least one for any gain, at most FlyMax.
function ArcadeKit.flyCount(gain: number): number
	if gain <= 0 then
		return 0
	end
	return math.clamp(math.ceil(gain / Config.UIKit.TicketsPerStub), 1, Config.UIKit.FlyMax)
end

-- Where a ticket stub's parts sit (px), for stub `s` ({ w, h, font, icon }) in `style` ("chip": a capsule with a coin disc, or "gold":
-- the paper ticket with a perforation, whose `tearOff` end makes room for a "+"). Returns pad, numberX (the value's left edge)
-- and box (the value's width), plus disc (chip) or perfX (gold). The stub and its spec share this.
function ArcadeKit.stubGeometry(s: any, style: string, tearOff: boolean?)
	if style == "chip" then
		local pad = math.floor(s.h * 0.12 + 0.5)
		local disc = s.h - 2 * pad
		local numberX = pad + disc + 8
		local rightInset = math.floor(s.h * 0.3 + 0.5) -- clear of the capsule's rounded end (nothing overlaps it now)
		return { pad = pad, disc = disc, numberX = numberX, box = s.w - numberX - rightInset }
	end
	local pad = math.floor(s.h * 0.17 + 0.5)
	local numberX = pad + s.icon + 6
	local perfX = math.floor(s.w * (if tearOff then 0.762 else 0.857) + 0.5)
	return { pad = pad, numberX = numberX, perfX = perfX, box = perfX - numberX - 4 }
end

-- Where a chip stub's coin and number sit when they are centred as one group in the capsule (R-0049 phase 2, finding 1): the group
-- is the coin disc, the gap and the number `textW` wide; its centre is the capsule's centre, and it never starts left of the pad.
-- `g` is stubGeometry(s, "chip"). Returns { discX, numberX, groupW }.
function ArcadeKit.stubGroup(s: any, g: any, textW: number): { discX: number, numberX: number, groupW: number }
	local gap = g.numberX - g.pad - g.disc
	local groupW = g.disc + gap + textW
	local discX = math.max(g.pad, (s.w - groupW) / 2)
	return { discX = discX, numberX = discX + g.disc + gap, groupW = groupW }
end

-- A number short enough for a small box: whole with commas below `wholeBelow` (default 100,000), then "123K" and "1.2M"
-- (never rounds up a digit into the next unit: 999,999 stays "999K"). Under 100,000 it keeps a decimal (12,450 is "12.4K") unless
-- `noDecimal` (a box too small for it).
function ArcadeKit.formatShort(n: number, wholeBelow: number?, noDecimal: boolean?): string
	if n < 0 then
		return "-" .. ArcadeKit.formatShort(-n, wholeBelow, noDecimal)
	end
	n = math.floor(n)
	local function commas(v: number): string
		local out = tostring(v):reverse():gsub("(%d%d%d)", "%1,"):reverse()
		return (out:gsub("^,", ""))
	end
	if n < (wholeBelow or 100000) then
		return commas(n)
	elseif n < 100000 and not noDecimal then
		local tenths = n // 100 -- 12,450 -> 124 -> "12.4K" (a short number keeps its decimal)
		if tenths % 10 == 0 then
			return ("%dK"):format(tenths // 10)
		end
		return ("%d.%dK"):format(tenths // 10, tenths % 10)
	elseif n < 1000000 then
		return ("%dK"):format(n // 1000)
	end
	if n >= 1000000000 then
		return "999M+" -- a stub never holds more
	end
	local tenths = n // 100000 -- 1,234,567 -> 12 -> "1.2M"
	if tenths % 10 == 0 then
		return ("%dM"):format(tenths // 10)
	end
	return ("%d.%dM"):format(tenths // 10, tenths % 10)
end

-- The width of `text` in the kit's number font at `size`, estimated per character (digits and capitals are wider than commas):
-- measured against TextService for the worst stub values in Studio, kept here so Lune can check the fit.
local WIDTH = { [","] = 0.3, ["."] = 0.3, ["+"] = 0.62, ["K"] = 0.72, ["M"] = 0.92 }
function ArcadeKit.textWidth(text: string, size: number): number
	local em = 0
	for i = 1, #text do
		em += WIDTH[string.sub(text, i, i)] or 0.6
	end
	return em * size
end

-- The font size a stub's value is drawn at: the full `font` when `text` fits in `box` px, else the largest size down to
-- `minFont` that does, with `fits` false when even `minFont` overflows (the caller then shortens the number).
function ArcadeKit.stubFontSize(text: string, box: number, font: number, minFont: number): (number, boolean)
	local size = font
	while size > minFont and ArcadeKit.textWidth(text, size) > box do
		size -= 1
	end
	return size, ArcadeKit.textWidth(text, size) <= box
end

-- Words a player reads in `text`: split on whitespace, names (game, item and
-- player names, from `names`) and tokens with no letter don't count.
function ArcadeKit.wordCount(text: string, names: { string }?): number
	local rest = text
	if names then
		local sorted = table.clone(names)
		table.sort(sorted, function(a, b)
			return #a > #b
		end)
		for _, name in sorted do
			if name ~= "" then
				local from = 1
				while true do
					local s, e = string.find(rest, name, from, true)
					if not s then
						break
					end
					rest = string.sub(rest, 1, s - 1) .. " " .. string.sub(rest, e + 1)
					from = s + 1
				end
			end
		end
	end
	local count = 0
	for token in string.gmatch(rest, "%S+") do
		if string.find(token, "%a") then
			count += 1
		end
	end
	return count
end

return ArcadeKit
