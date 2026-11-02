--!nonstrict
-- The Mog Arena film set (docs/arcade-redesign.md, stage VR3): where every piece of the dressing goes,
-- as plain data. No instances, no services: the numbers come from layout.arena and layout.hooks, so
-- Lune can test the budgets, and src/server/ArenaDress turns the plan into parts and kit meshes.
--
-- Coordinates are layout coordinates (x before the staged offset); angles are degrees. A "part" is
-- a box the dresser builds itself (style names are mapped to colours and materials there); a "mesh"
-- is a stamp of an ArcadeKit template scaled to `size` (the target size in the template's own axes).
--
-- Budgets (docs/arcade-redesign.md section 5): the arena has 500 parts at most and 12 lights.

local VenueBlockout = require(script.Parent:FindFirstChild("VenueBlockout") or game.ReplicatedStorage.Shared.VenueBlockout)

local ArenaKitPlan = {}

ArenaKitPlan.PartBudget = 500
ArenaKitPlan.LightBudget = 12

-- How many BaseParts a stamp of each template makes (the generator splits a model into named parts).
ArenaKitPlan.MeshParts = {
	Pilaster = 1,
	Truss = 1,
	RailModule = 1,
	CrowdBackdrop = 1,
	SpotCan = 3,
	Dolly = 3,
	Crane = 3,
	ArenaScoreboard = 3, -- frame, chains and cap (the blank screen faces are left out: the mirror part is the screen)
}

-- A box along a line from (x0, z0) to (x1, z1): `thickness` across it (along the normal n), `height`,
-- `offset` of its centre from the line along n, centre height `y`.
local function lineBox(
	name: string,
	style: string,
	a: any,
	b: any,
	n: any,
	thickness: number,
	height: number,
	offset: number,
	y: number,
	trimEnds: number?
): any
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local len = math.sqrt(dx * dx + dz * dz)
	local trim = trimEnds or 0
	return {
		name = name,
		style = style,
		x = (a[1] + b[1]) / 2 + n[1] * offset,
		y = y,
		z = (a[2] + b[2]) / 2 + n[2] * offset,
		sx = thickness,
		sy = height,
		sz = len - trim * 2,
		yaw = math.deg(math.atan2(dx, dz)),
	}
end

local PILASTER_CLEAR = 6 -- studs a pilaster keeps from a stage mark

-- The stage fascia: a skirt of dark panel, a magenta light strip, a cyan lip and a plinth round the
-- thrust and the deck front, with a pilaster at each corner.
local function fascia(layout: any, plan: any)
	local a = layout.arena
	local t = a.thrust
	local y0, y1 = a.pitY, a.stageY
	local runs = {
		{ name = "ThrustWest", from = { t.x0, t.z0 }, to = { t.x0, t.z1 }, n = { -1, 0 } },
		{ name = "ThrustEnd", from = { t.x0, t.z1 }, to = { t.x1, t.z1 }, n = { 0, 1 } },
		{ name = "ThrustEast", from = { t.x1, t.z1 }, to = { t.x1, t.z0 }, n = { 1, 0 } },
	}
	for _, r in runs do
		local h = y1 - y0
		-- The skirt stands 0.1 proud of the solid below it; everything else sits on the skirt.
		table.insert(plan.parts, lineBox("Fascia_" .. r.name .. "_Panel", "panel", r.from, r.to, r.n, 0.4, h - 1.4, 0.3, y0 + 0.9 + (h - 1.4) / 2))
		table.insert(plan.parts, lineBox("Fascia_" .. r.name .. "_Strip", "neonMagenta", r.from, r.to, r.n, 0.2, 1.1, 0.6, (y0 + y1) / 2, 1.4))
		table.insert(plan.parts, lineBox("Fascia_" .. r.name .. "_Lip", "neonCyan", r.from, r.to, r.n, 0.9, 0.3, 0.45, y1 - 0.15))
		table.insert(plan.parts, lineBox("Fascia_" .. r.name .. "_Plinth", "plinth", r.from, r.to, r.n, 0.9, 0.9, 0.45, y0 + 0.45))
	end
	-- Pilasters on the corners and along the runs (one every 13 studs at most), but never within
	-- PILASTER_CLEAR of a stage mark: that is where a contestant stands.
	local spots, seen = {}, {}
	local function add(x: number, z: number)
		local key = ("%.2f,%.2f"):format(x, z)
		if seen[key] then
			return
		end
		seen[key] = true
		for _, m in layout.hooks.stageMarks do
			if (m.x - x) ^ 2 + (m.z - z) ^ 2 < PILASTER_CLEAR ^ 2 then
				return
			end
		end
		table.insert(spots, { x, z })
	end
	for _, r in runs do
		local dx, dz = r.to[1] - r.from[1], r.to[2] - r.from[2]
		local pieces = math.max(1, math.ceil(math.sqrt(dx * dx + dz * dz) / 13))
		for k = 0, pieces do
			add(r.from[1] + dx * k / pieces, r.from[2] + dz * k / pieces)
		end
	end
	for i, c in spots do
		table.insert(plan.meshes, {
			id = "Pilaster" .. i,
			template = "Pilaster",
			group = "Fascia",
			x = c[1],
			y = y0 + 3.05,
			z = c[2],
			size = { 2.4, y1 - y0 + 0.1, 2.4 },
			yaw = 0,
		})
	end
end

-- The main screen's frame and the proscenium beam over it: parts only (the 44 x 24 display stays
-- the hook, and the generator makes frames with a bezel far too thick for the 1.5 studs that are
-- free between the screen and the dome columns).
local function screenFrame(layout: any, plan: any)
	local s = layout.hooks.screen
	local cx, cy, cz = s.center.x, s.center.y, s.center.z - 0.9 -- behind the display's plane
	local w, h = s.width, s.height
	local top, bottom = cy + h / 2, cy - h / 2
	local function box(name: string, style: string, x: number, y: number, z: number, sx: number, sy: number, sz: number)
		table.insert(plan.parts, { name = name, style = style, x = x, y = y, z = z, sx = sx, sy = sy, sz = sz, yaw = 0 })
	end
	local outer = w + 2
	box("Frame_Top", "panel", cx, top + 0.8, cz, outer, 1.6, 0.8)
	box("Frame_Bottom", "panel", cx, bottom - 0.8, cz, outer, 1.6, 0.8)
	box("Frame_Left", "panel", cx - w / 2 - 0.5, cy, cz, 1, h, 0.8)
	box("Frame_Right", "panel", cx + w / 2 + 0.5, cy, cz, 1, h, 0.8)
	-- Neon on the inside edge, just in front of the frame's face.
	box("Frame_NeonTop", "neonCyan", cx, top + 0.15, cz + 0.45, w, 0.3, 0.2)
	box("Frame_NeonBottom", "neonCyan", cx, bottom - 0.15, cz + 0.45, w, 0.3, 0.2)
	box("Frame_NeonLeft", "neonCyan", cx - w / 2 - 0.15, cy, cz + 0.45, 0.3, h, 0.2)
	box("Frame_NeonRight", "neonCyan", cx + w / 2 + 0.15, cy, cz + 0.45, 0.3, h, 0.2)
	-- The proscenium beam, between the dome columns, with a magenta underline.
	box("Proscenium_Beam", "panel", cx, top + 3.6, cz + 1.4, w - 2, 2.4, 2)
	box("Proscenium_Neon", "neonMagenta", cx, top + 2.25, cz + 2.5, w - 3, 0.3, 0.2)
end

-- The scoreboard cage round the 4-sided mirror at its hook. The template (ArenaScoreboard) is measured: its
-- frame body is 0.616 of the whole model's height and its centre sits 0.1546 of the height below the model's
-- centre (the chains and ring stand above it), and the body's width is the model's width.
local SCOREBOARD = { body = 0.616, drop = 0.1546, bezel = 1.6, extra = 1.5 }

local function scoreboard(layout: any, plan: any)
	for _, m in layout.hooks.screenMirrors do
		if m.faces == 4 then
			local width = m.width + SCOREBOARD.bezel
			local height = (m.height + SCOREBOARD.extra) / SCOREBOARD.body
			table.insert(plan.meshes, {
				id = "Scoreboard",
				template = "ArenaScoreboard",
				group = "Scoreboard",
				x = m.center.x,
				y = m.center.y + SCOREBOARD.drop * height,
				z = m.center.z,
				size = { width, height, width },
				skip = { "screen" },
				yaw = 0,
			})
			plan.scoreboard = { name = m.name, x = m.center.x, y = m.center.y, z = m.center.z, height = height }
		end
	end
end

-- Two lighting trusses over the pit: B (front, over the pad side) and A (back, behind the marks),
-- each tiled from truss segments and hung from the dome by four cables.
local TRUSS = { y = 38, reach = 15, segment = 4.5, section = { 4.2, 3.6 } } -- spans the marks and `reach` studs beyond each
local TRUSS_ZS = { B = -52, A = -80 }

local function trusses(layout: any, plan: any)
	local marks = layout.hooks.stageMarks
	local from, to = marks[1].x - TRUSS.reach, marks[#marks].x + TRUSS.reach
	local count = math.floor((to - from) / TRUSS.segment + 0.5)
	local len = count * TRUSS.segment
	local mid = (from + to) / 2
	for name, z in TRUSS_ZS do
		for i = 1, count do
			table.insert(plan.meshes, {
				id = ("Truss%s_%d"):format(name, i),
				template = "Truss",
				group = "Truss",
				x = mid - len / 2 + (i - 0.5) * TRUSS.segment,
				y = TRUSS.y,
				z = z,
				size = { TRUSS.section[1], TRUSS.section[2], TRUSS.segment },
				yaw = 90, -- the segment's length runs along z; the truss runs along x
			})
		end
		-- Hanging cables up to the dome ring.
		local top = layout.arena.dome.y0 + 10
		for k, x in { mid - len / 2 + 3, mid + len / 2 - 3 } do
			table.insert(plan.parts, {
				name = ("Truss%s_Cable%d"):format(name, k),
				style = "cable",
				x = x,
				y = (TRUSS.y + TRUSS.section[2] / 2 + top) / 2,
				z = z,
				sx = 0.3,
				sy = top - TRUSS.y - TRUSS.section[2] / 2,
				sz = 0.3,
				yaw = 0,
			})
		end
	end
	plan.truss = { y = TRUSS.y, count = count, length = len, zs = TRUSS_ZS }
	return count
end

-- Spot cans hang under the trusses. Six are lit: a key, a fill and a back light for each stage mark.
-- Four more are decor. Every lit can carries one SpotLight on its lens.
local CAN = { size = { 2.6, 3.2, 2 }, hang = 2.0 } -- hang: centre below the truss's underside

local function cans(layout: any, plan: any)
	local marks = layout.hooks.stageMarks
	local underside = TRUSS.y - TRUSS.section[2] / 2
	local y = underside - CAN.hang
	local function can(id: string, truss: string, x: number, role: string?, mark: number?)
		local z = TRUSS_ZS[truss]
		local aim = if mark then marks[mark] else { x = x, y = layout.arena.stageY, z = layout.arena.thrust.z0 + 12 }
		table.insert(plan.meshes, {
			id = id,
			template = "SpotCan",
			group = "Cans",
			x = x,
			y = y,
			z = z,
			size = CAN.size,
			aim = { aim.x, aim.y + 1.5, aim.z },
			role = role,
			mark = mark,
		})
		if role then
			table.insert(plan.lights, { id = id .. "_Light", kind = "Spot", role = role, host = id, mark = mark, face = "lens" })
		end
	end
	local m1, m2 = marks[1].x, marks[2].x
	local mid = (m1 + m2) / 2
	can("CanKey1", "B", m1 - 7, "Key", 1)
	can("CanFill1", "B", m1 + 7, "Fill", 1)
	can("CanDecorB1", "B", mid - 7, nil, nil)
	can("CanDecorB2", "B", mid + 7, nil, nil)
	can("CanFill2", "B", m2 - 7, "Fill", 2)
	can("CanKey2", "B", m2 + 7, "Key", 2)
	can("CanBack1", "A", m1, "Back", 1)
	can("CanBack2", "A", m2, "Back", 2)
	can("CanDecorA1", "A", m1 - 12, nil, nil)
	can("CanDecorA2", "A", m2 + 12, nil, nil)
end

-- Four fills on the trusses' ends (the "bowl fills" the show mode dims) and two surface lights on
-- the screens, placed with the other lights; the dresser finds their hosts by id or path.
local function otherLights(plan: any)
	local count = plan.truss.count
	for _, truss in { "A", "B" } do
		for _, k in { 1, count } do
			table.insert(plan.lights, { id = ("BowlFill_%s%d"):format(truss, k), kind = "Point", role = "BowlFill", host = ("Truss%s_%d"):format(truss, k) })
		end
	end
	table.insert(plan.lights, { id = "ScreenLight", kind = "Surface", role = "Screen", hostPath = "Screen/Display", face = "Front" })
	table.insert(plan.lights, { id = "ScoreboardLight", kind = "Surface", role = "Screen", hostPath = "ScreenMirrors/Scoreboard", face = "Bottom" })
end

-- The tier edge strips: a thin neon line on each tier's front edge in the four tier sectors (the
-- nosing channels of asset 14, made of parts).
local function nosing(layout: any, plan: any)
	local a = layout.arena
	for _, name in { "West", "East", "SouthEast", "SouthWest" } do
		local sector = a.tierSectors[name]
		local nx, nz, c = VenueBlockout.sectorFrame(sector, a.pitPoly, a.focus)
		if nx then
			local ux, uz = -nz, nx
			for t = 1, a.tierCount do
				local depth = (t - 1) * a.tierDepth
				-- Where the line n . p = c + depth crosses the sector: its extent along u.
				local lo, hi = math.huge, -math.huge
				for i = 1, #sector do
					local p, q = sector[i], sector[i % #sector + 1]
					local dp, dq = nx * p[1] + nz * p[2] - c - depth, nx * q[1] + nz * q[2] - c - depth
					dp, dq = if math.abs(dp) < 1e-6 then 0 else dp, if math.abs(dq) < 1e-6 then 0 else dq -- on the line, within rounding
					if (dp <= 0 and dq >= 0) or (dp >= 0 and dq <= 0) then
						local k = if math.abs(dq - dp) < 1e-9 then 0 else dp / (dp - dq)
						local px, pz = p[1] + (q[1] - p[1]) * k, p[2] + (q[2] - p[2]) * k
						local along = ux * px + uz * pz
						lo, hi = math.min(lo, along), math.max(hi, along)
					end
				end
				if hi - lo > 2 then
					local d = depth + 0.3 -- on the tier, just inside its edge
					local mx = (nx * (c + d)) + ux * (lo + hi) / 2
					local mz = (nz * (c + d)) + uz * (lo + hi) / 2
					table.insert(plan.parts, {
						name = ("Nosing_%s_%d"):format(name, t),
						style = "neonCyan",
						x = mx,
						y = a.pitY + t * a.tierRise + 0.1,
						z = mz,
						sx = 0.35,
						sy = 0.2,
						sz = hi - lo - 1,
						yaw = math.deg(math.atan2(ux, uz)),
					})
				end
			end
		end
	end
end

local CAP_WINDOW = { reach = 8, half = 7 } -- a camera spot within `reach` of a rail leaves `half` of it bare on each side

-- Rail caps and the camera gaps. The caps run along every solid piece of the rim and balcony rails
-- (the same pieces VenueV2 builds, after the ramps' and the camera spots' openings), and the mouth's
-- two side walls get rail modules.
local function rails(layout: any, plan: any)
	local walls = VenueBlockout.walls(layout)
	local cuts = VenueBlockout.openings(layout, walls)
	local byWall = {}
	for _, c in cuts do
		byWall[c.wall] = byWall[c.wall] or {}
		byWall[c.wall][c.segment] = byWall[c.wall][c.segment] or {}
		table.insert(byWall[c.wall][c.segment], c)
	end
	local nextId = 0
	for _, w in walls do
		local isCapped = w.name == "RimRail" or w.name == "BalconyRail" or string.sub(w.name, 1, 15) == "BalconyRailGap_"
		if isCapped then
			for si = 1, #w.points - 1 do
				local p, q = w.points[si], w.points[si + 1]
				local dx, dz = q[1] - p[1], q[2] - p[2]
				local len = math.sqrt(dx * dx + dz * dz)
				local ux, uz = dx / len, dz / len
				-- A camera spot just above a rail keeps the stretch of rail in front of it free of the cap (a 0.7 tube
				-- four studs ahead of the lens fills a tenth of the picture).
				local windows = {}
				for _, spot in layout.hooks.cameraSpots do
					if spot.from.y > w.top + 0.5 then
						local ex, ez = spot.from.x - p[1], spot.from.z - p[2]
						if math.abs(ex * uz - ez * ux) < CAP_WINDOW.reach then
							local at = ex * ux + ez * uz
							table.insert(windows, { at - CAP_WINDOW.half, at + CAP_WINDOW.half })
						end
					end
				end
				for _, piece in VenueBlockout.segmentPieces(len, w.y0, w.top, (byWall[w.name] and byWall[w.name][si]) or {}) do
					if piece.y1 >= w.top - 1e-6 and piece.y0 <= w.y0 + 1e-6 then
						local spans = { { piece.from, piece.to } }
						for _, win in windows do
							local next = {}
							for _, span in spans do
								if win[2] <= span[1] or win[1] >= span[2] then
									table.insert(next, span)
								else
									if win[1] > span[1] then
										table.insert(next, { span[1], win[1] })
									end
									if win[2] < span[2] then
										table.insert(next, { win[2], span[2] })
									end
								end
							end
							spans = next
						end
						for _, span in spans do
							if span[2] - span[1] > 0.5 then
								nextId += 1
								local mid = (span[1] + span[2]) / 2
								table.insert(plan.parts, {
									name = ("RailCap_%s_%d"):format(w.name, nextId),
									style = "chrome",
									x = p[1] + ux * mid,
									y = w.top + 0.12,
									z = p[2] + uz * mid,
									sx = 0.7,
									sy = 0.35,
									sz = span[2] - span[1] + 0.2,
									yaw = math.deg(math.atan2(dx, dz)),
									round = true,
								})
							end
						end
					end
				end
			end
		end
	end
	-- Rail modules on the mouth's side walls (a module is 4 long; the wall piece under it stays, unseen).
	local H = 3.5
	for _, w in walls do
		if string.sub(w.name, 1, 9) == "MouthWall" then
			local p, q = w.points[1], w.points[2]
			local dx, dz = q[1] - p[1], q[2] - p[2]
			local len = math.sqrt(dx * dx + dz * dz)
			local count = math.max(1, math.floor(len / 4 + 0.5))
			local step = len / count
			for k = 1, count do
				local at = (k - 0.5) * step
				table.insert(plan.meshes, {
					id = ("%s_Module%d"):format(w.name, k),
					template = "RailModule",
					group = "MouthRails",
					x = p[1] + dx / len * at,
					y = w.y0 + H / 2,
					z = p[2] + dz / len * at,
					size = { step + 0.05, H, 0.5 },
					yaw = math.deg(math.atan2(dx, dz)) + 90, -- the module's length is its x axis
				})
			end
			plan.mouthWalls = plan.mouthWalls or {}
			table.insert(plan.mouthWalls, w.name)
		end
	end
end

-- Crowd backdrop panels under the balcony, just inside the rim rail line, from y 6.5 up (the view from the
-- loop to the stage passes the rim below that), on the west, east and the two south flats.
local BACKDROP = { y0 = 6.5, y1 = 14.5, ratio = 1.73, gap = 0.6, out = -0.6 } -- out < 0: just inside the rim line

local function backdrop(layout: any, plan: any)
	local a = layout.arena
	local h = BACKDROP.y1 - BACKDROP.y0
	local w = h * BACKDROP.ratio
	local rim = a.rimPoly
	for ei, side in { [3] = "East", [4] = "SouthEast", [6] = "SouthWest", [7] = "West" } do
		local p, q = rim[ei], rim[ei % #rim + 1]
		local dx, dz = q[1] - p[1], q[2] - p[2]
		local len = math.sqrt(dx * dx + dz * dz)
		local ux, uz = dx / len, dz / len
		-- Outward normal (away from the focus).
		local nx, nz = uz, -ux
		if nx * ((p[1] + q[1]) / 2 - a.focus.x) + nz * ((p[2] + q[2]) / 2 - a.focus.z) < 0 then
			nx, nz = -nx, -nz
		end
		-- The mouth's flat is not in the list; every other flat keeps a margin at each end.
		local usable = len - 2
		local count = math.max(1, math.floor((usable + BACKDROP.gap) / (w + BACKDROP.gap)))
		local used = count * w + (count - 1) * BACKDROP.gap
		for k = 1, count do
			local along = len / 2 - used / 2 + (k - 0.5) * w + (k - 1) * BACKDROP.gap
			table.insert(plan.meshes, {
				id = ("Backdrop_%s_%d"):format(side, k),
				template = "CrowdBackdrop",
				group = "Backdrop",
				x = p[1] + ux * along + nx * BACKDROP.out,
				y = (BACKDROP.y0 + BACKDROP.y1) / 2,
				z = p[2] + uz * along + nz * BACKDROP.out,
				size = { w, h, 0.8 },
				faceTo = { a.focus.x, (BACKDROP.y0 + BACKDROP.y1) / 2, a.focus.z }, -- the picture faces the focus
			})
		end
	end
end

-- Ribbon boards: the balcony's three ribbons get a neon line along their top and bottom edges.
local function ribbons(layout: any, plan: any)
	for _, m in layout.hooks.screenMirrors do
		if m.faces == 2 then
			local alongX = string.find(m.name, "South", 1, true) ~= nil
			for _, dy in { m.height / 2 + 0.15, -m.height / 2 - 0.15 } do
				table.insert(plan.parts, {
					name = ("%s_Neon%s"):format(m.name, if dy > 0 then "Top" else "Bottom"),
					style = "neonMagenta",
					x = m.center.x,
					y = m.center.y + dy,
					z = m.center.z,
					sx = if alongX then m.width else 0.7,
					sy = 0.3,
					sz = if alongX then 0.7 else m.width,
					yaw = 0,
				})
			end
		end
	end
end

-- Film-set decor in the pit's two north corners: a camera dolly on a short track (west) and a crane
-- (east), both facing the thrust. Decor only: nothing collides and nothing is queried.
local function decor(layout: any, plan: any)
	local a = layout.arena
	local floor = a.pitY
	local target = { a.focus.x, floor + 3, (a.thrust.z0 + a.thrust.z1) / 2 }
	table.insert(
		plan.meshes,
		{ id = "Dolly", template = "Dolly", group = "Decor", x = 72.5, y = floor + 2.2, z = -62, size = { 2.9, 4.4, 3.2 }, faceTo = target }
	)
	table.insert(
		plan.meshes,
		{ id = "Crane", template = "Crane", group = "Decor", x = 127.5, y = floor + 6, z = -62, size = { 5.4, 12, 11.3 }, faceTo = target }
	)
	for i, dx in { -1.2, 1.2 } do
		table.insert(plan.parts, { name = "DollyTrack" .. i, style = "chrome", x = 72.5 + dx, y = floor + 0.15, z = -62, sx = 0.4, sy = 0.3, sz = 12, yaw = 0 })
	end
end

-- The whole plan for a layout. { parts, meshes, lights, scoreboard, truss, mouthWalls }.
function ArenaKitPlan.build(layout: any): any
	local plan = { parts = {}, meshes = {}, lights = {} }
	fascia(layout, plan)
	screenFrame(layout, plan)
	scoreboard(layout, plan)
	trusses(layout, plan)
	cans(layout, plan)
	otherLights(plan)
	nosing(layout, plan)
	rails(layout, plan)
	backdrop(layout, plan)
	ribbons(layout, plan)
	decor(layout, plan)
	return plan
end

-- The parts a plan adds: its own boxes plus the parts of every stamped template.
function ArenaKitPlan.partCount(plan: any): number
	local n = #plan.parts
	for _, m in plan.meshes do
		n += ArenaKitPlan.MeshParts[m.template] or 1
	end
	return n
end

function ArenaKitPlan.lightCount(plan: any): number
	return #plan.lights
end

return ArenaKitPlan
