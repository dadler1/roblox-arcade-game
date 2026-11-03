--!nonstrict
-- Where the venue's light shafts and dust hang (docs/arcade-redesign.md, stage VR8): soft translucent beams under the
-- plaza's ceiling, in front of the arena mouth and under the lobby's skylights, and a few dust motes in two of them.
-- Pure, so Lune can test it (every shaft inside its zone, under its ceiling, within the budgets): client/LightShafts makes
-- the instances on this client only, from the plan for the live layout.
--
--   ShaftPlan.build(layout)  ->  { beams = { { id, zone, top = {x,y,z}, bottom = {x,y,z}, width0, width1, color, transparency } },
--                                  emitters = { { id, zone, center = {x,y,z}, size = {x,y,z}, rate } } }
-- Colours are VenuePalette token names. Coordinates are the final layout's (the staged copy is +1000 X and is never lit).

local LobbyPlan = require(script.Parent.LobbyPlan)
local VenueLayout = require(script.Parent.VenueLayout)

local ShaftPlan = {}

ShaftPlan.SkylightY = 31.85 -- the lobby's skylight panes (LobbyPlan)
ShaftPlan.SkylightsLit = { 50, 150, -30, 210 } -- the skylights that throw a shaft: the two beside the spawn, then the next two
ShaftPlan.Floor = 0.4 -- shafts end just above the floor

local function beam(id: string, zone: string, top: { number }, bottom: { number }, width0: number, width1: number, color: string, transparency: number)
	return {
		id = id,
		zone = zone,
		top = { x = top[1], y = top[2], z = top[3] },
		bottom = { x = bottom[1], y = bottom[2], z = bottom[3] },
		width0 = width0,
		width1 = width1,
		color = color,
		transparency = transparency,
	}
end

function ShaftPlan.build(layout: any)
	local beams, emitters = {}, {}

	-- The plaza: four shafts from the hanging spots of the 40-high ceiling, straight down.
	local plaza = VenueLayout.polygonBox(layout.zones.EntrancePlaza)
	local px, pz = (plaza.x0 + plaza.x1) / 2, (plaza.z0 + plaza.z1) / 2
	local plazaTop = layout.ceilingY.EntrancePlaza - 0.6
	for i, spot in { { -22, -14 }, { 22, -14 }, { -14, 18 }, { 14, 18 } } do
		table.insert(
			beams,
			beam(
				"Shaft_Plaza_" .. i,
				"EntrancePlaza",
				{ px + spot[1], plazaTop, pz + spot[2] },
				{ px + spot[1] * 1.15, ShaftPlan.Floor, pz + spot[2] * 1.15 },
				2.5,
				9,
				"Pink",
				0.9
			)
		)
	end

	-- The arena mouth: three shafts in front of it, from the Arcade's 30-high ceiling.
	local mouth = layout.arena.mouth
	local mx = (mouth.x0 + mouth.x1) / 2
	for i, dx in { -10, 0, 10 } do
		table.insert(beams, beam("Shaft_Mouth_" .. i, "Arcade", { mx + dx, 29, 13 }, { mx + dx, ShaftPlan.Floor, 17 }, 2, 7, "Magenta", 0.92))
	end

	-- The lobby: a dusk shaft slanting from each lit skylight toward the promenade.
	for i, x in ShaftPlan.SkylightsLit do
		table.insert(
			beams,
			beam(
				"Shaft_Lobby_" .. i,
				"Lobby",
				{ x, ShaftPlan.SkylightY, 158 },
				{ x - 7, ShaftPlan.Floor, 146 },
				6,
				14,
				if i % 2 == 1 then "Peach" else "Lilac",
				0.9
			)
		)
	end

	-- Dust: slow motes in the plaza's shafts and under the lobby's lit skylights.
	table.insert(emitters, {
		id = "Dust_Plaza",
		zone = "EntrancePlaza",
		center = { x = px, y = 18, z = pz },
		size = { x = 50, y = 30, z = 44 },
		rate = 4,
	})
	table.insert(emitters, {
		id = "Dust_Lobby",
		zone = "Lobby",
		center = { x = 100, y = 16, z = 152 },
		size = { x = 190, y = 28, z = 16 },
		rate = 4,
	})
	return { beams = beams, emitters = emitters }
end

-- The skylights that exist (LobbyPlan.Skylights) must include every lit one.
function ShaftPlan.skylightsExist(): boolean
	for _, x in ShaftPlan.SkylightsLit do
		if not table.find(LobbyPlan.Skylights, x) then
			return false
		end
	end
	return true
end

return ShaftPlan
