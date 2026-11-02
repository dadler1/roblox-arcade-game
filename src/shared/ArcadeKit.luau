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
