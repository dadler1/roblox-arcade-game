--!nonstrict
-- Doorway wayfinding for the redesigned venue (Daniel, 2026-11-03: "the venue is so dark I can't tell where one room ends and
-- the next begins"): a lit neon frame in the colour of the room a doorway opens into, and a neon sign above it on each face that
-- names the room beyond. Pure data from the layout's gates and walls, so Lune can test it and server/DoorwayDress only turns it
-- into parts. The sign plates are the venue's own (server/SignPlate: navy plate, glowing bezel and lettering in the destination's
-- identity colour from Shared/ZoneAesthetics), one SurfaceGui each; the frames are thin Neon tubes like the existing gate frames
-- (docs/venue-aesthetic-map.md section 5, rule 1), so a gate that already has a frame keeps it and only gets its signs.
--
--   Names      the sign text of each zone (12 characters or fewer, upper case)
--   Doorways   which gate gets a frame (`frame` = the zone it opens into) and a sign standing in each zone of `signsIn`
--   build      { frames, headers, signs } for a layout, in layout coordinates (the dresser adds the build offset)
--
-- A sign stands on the wall's face above the opening when the wall rises far enough over it; where the wall stops at the door's
-- top (the Video Alley, the Party Room's glass) a navy header hangs in the opening instead and carries the plates.

local Config = require(script.Parent.Config)
local VenueBlockout = require(script.Parent.VenueBlockout)
local ZoneAesthetics = require(script.Parent.ZoneAesthetics)

local DoorwayPlan = {}

-- What a sign says about the room behind it. Every name is an original venue name, upper case, 12 characters or fewer.
DoorwayPlan.Names = {
	Lobby = "LOBBY",
	Arcade = "ARCADE",
	EntranceTunnel = "ARCADE",
	EntrancePlaza = "ARCADE",
	Raceway = "RACEWAY",
	PhotoRest = "PHOTOS",
	PrizeHall = "PRIZE HALL",
	SportsCourt = "SPORTS COURT",
	RetroCorner = "RETRO",
	Backstage = "BACKSTAGE",
	PartyRoom = "PARTY ROOM",
	VideoAlley = "VIDEO ALLEY",
	MogArena = "AURA ARENA",
	BoardCafe = "BOARD CAFE",
	FoodCourt = "FOOD COURT",
	-- R-0026: the old lounge's east half is the arcade annex. Working copy (12 characters or fewer, says what is behind the door):
	-- the ui-designer's word and Daniel's approval at the door-plate stage replace it. The sealed ShowLounge and JamRooms have no
	-- door and no name. The Sky door opens into the bumper rink (R-0044, P3, Daniel's choice 2026-11-13): the plate naming it says BUMPER CARS.
	WestAnnex = "SPORTS ANNEX",
	SkyClimb = "BUMPER CARS",
	BackHall = "BACK HALL",
}

-- One entry per doorway that needs work. `gate` is the layout gate (or `<wall>_opening<n>` for a wall's own opening); `frame` the zone
-- it opens into when the gate has no tube frame yet (nil: it already has one); `signsIn` the zones that get a sign, each naming the
-- zone on the other side. The gates that already have a sign on a face are left out of that face: the lobby's three storefronts and
-- the photo corner on the lobby side, the arcade's facade arch, the Retro Corner's and the Champions' boards, the STORE stencil. The
-- Sky door (LoungeSkyWall_opening1) had no entry while a wall panel closed it (R-0026, Option B); bumper-cars P3 opened the rink and added its entry.
DoorwayPlan.Doorways = {
	{ gate = "PrizeEast", signsIn = { "EntrancePlaza", "PrizeHall" } },
	{ gate = "DoorA", signsIn = { "PrizeHall", "FoodCourt" } },
	{ gate = "DoorB", frame = "WestAnnex", signsIn = { "SportsCourt", "WestAnnex" } },
	{ gate = "PartyArch", frame = "PartyRoom", signsIn = { "Arcade", "PartyRoom" } },
	{ gate = "VideoLock", frame = "VideoAlley", signsIn = { "Arcade", "VideoAlley" } },
	{ gate = "VideoSouth", frame = "VideoAlley", signsIn = { "PhotoRest", "VideoAlley" } },
	{ gate = "WestAnnex", frame = "WestAnnex", signsIn = { "FoodCourt", "WestAnnex" } },
	{ gate = "LoungeSkyWall_opening1", frame = "SkyClimb", signsIn = { "WestAnnex", "SkyClimb" } }, -- the Sky door: BUMPER CARS on the annex side, SPORTS ANNEX on the rink side
	{ gate = "CafeFoodWall_opening1", signsIn = { "BoardCafe", "FoodCourt" } },
	{ gate = "RetroArch", frame = "RetroCorner", signsIn = { "RetroCorner" } },
	-- the way back to the lobby from the rooms that open off it
	{ gate = "BoardCafe", signsIn = { "BoardCafe" } },
	{ gate = "FoodCourt", signsIn = { "FoodCourt" } },
	{ gate = "PrizeHall", signsIn = { "PrizeHall" } },
	{ gate = "Photo", signsIn = { "PhotoRest" } },
	{ gate = "Arcade", signsIn = { "EntranceTunnel" } },
}

-- Sizes (studs). A sign's letters are `Line` tall when the room allows (a capital is about 0.65 of that); the plate is the letters
-- plus SignStyle's bezel and padding, so its height is Line / TextShare and its width follows the name.
DoorwayPlan.Line = 2.0
DoorwayPlan.MinLine = 1.5 -- a name that would need smaller letters than this to fit its mount is not allowed (spec)
DoorwayPlan.TextShare = 0.595 -- the letters' share of the plate's height (SignStyle: (1 - 2 bezel) * TextFill)
DoorwayPlan.Advance = 0.55 -- a character's width over the line height (SignStyle.Advance for the Arcade font)
DoorwayPlan.PlateExtra = 0.454 -- plate width = Line * (Advance * characters + PlateExtra): bezel and padding
DoorwayPlan.HeaderPad = 0.3 -- a header is its tallest plate and this much more (a sliver of navy above and below)
DoorwayPlan.WallGap = 0.5 -- between a door's top and the sign standing above it
DoorwayPlan.WallReach = 6 -- a sign on a wall may be this much wider than the opening
DoorwayPlan.FrameTube = 0.4 -- the neon tube's thickness
DoorwayPlan.StripAcross = 0.6 -- the lit threshold line across the floor of a new frame
DoorwayPlan.SignGap = 0.08 -- the plate stands this far off the wall's face
-- Zones whose doorway colour is not their map accent (Daniel, 2026-11-03, "you decide the frame colour"): the Video Alley, the Show Lounge
-- and the Jam Rooms all had the Show Lounge's purple, so from 30 studs their doors looked the same. The Video Alley takes Lime (black-light
-- green, one of its own palette colours), a token of the zone's own palette in docs/venue-aesthetic-map.md. (The Jam Rooms' Magenta went with
-- the room, R-0026.) Frame and signs use the same colour, so a door and the plates naming its room match.
DoorwayPlan.Accents = { VideoAlley = "Lime" }

-- The neon token that frames a doorway into `zone` and lights the signs that name it.
function DoorwayPlan.accentFor(zone: string): string
	return DoorwayPlan.Accents[zone] or ZoneAesthetics.accentFor(zone) or "Magenta"
end

-- What the doorways may add to the venue (docs/arcade-redesign.md section 5: parts 5,000 whole venue, SurfaceGuis 90 raised to 114 for these signs).
DoorwayPlan.Budget = { parts = 90, guis = 24 }

-- The unit vector across a wall whose tangent runs at `yawDeg` (VenueBlockout's yaw: atan2(dx, dz)).
local function across(yawDeg: number): (number, number)
	local yaw = math.rad(yawDeg)
	return math.cos(yaw), -math.sin(yaw)
end

-- The lowest a player's head may meet anything in a doorway: Config.Venue.DoorClearance (studs above the floor).
function DoorwayPlan.clearance(): number
	return Config.Venue.DoorClearance
end

-- The plate for `text` on a mount `maxW` wide and (optionally) `maxH` tall: letters at Line, or smaller to fit; the plate's width and
-- height and the line's height.
function DoorwayPlan.plateFor(text: string, maxW: number, maxH: number?): (number, number, number)
	local per = DoorwayPlan.Advance * #text + DoorwayPlan.PlateExtra
	local line = math.min(DoorwayPlan.Line, maxW / per)
	if maxH then
		line = math.min(line, maxH * DoorwayPlan.TextShare)
	end
	return line * per, line / DoorwayPlan.TextShare, line
end

-- Every gate's cuts, grouped by gate name: { [gate] = { cut, ... } } with each cut's wall record on `wall`.
local function cutsByGate(layout: any): { [string]: { any } }
	local walls = {}
	for _, w in VenueBlockout.walls(layout) do
		walls[w.name] = w
	end
	local out = {}
	for _, c in VenueBlockout.openings(layout) do
		local w = walls[c.wall]
		if w and w.kind ~= "skirt" then
			c.record = w
			out[c.gate] = out[c.gate] or {}
			table.insert(out[c.gate], c)
		end
	end
	return out
end

-- The doorway's main cut: the one in the tallest wall (the wall that carries the lintel and the signs).
local function mainCut(cuts: { any }): any
	local best = cuts[1]
	for _, c in cuts do
		if c.record.top > best.record.top then
			best = c
		end
	end
	return best
end

-- The plan for a layout: frames, headers and signs, in layout coordinates.
--   frames   { id, gate, zone, accent, x, z, yaw, width, top, thick, floorY }   two posts, a lintel and a floor strip
--   headers  { id, gate, x, y, z, yaw, w, h, d }                               a navy beam hung in an opening (wall too low for a lintel)
--   signs    { id, gate, standsIn, beyond, text, accent, x, y, z, dx, dz, w, h, line, mount }   `dx, dz` is the way the plate faces
function DoorwayPlan.build(layout: any): any
	local plan = { frames = {}, headers = {}, signs = {} }
	local byGate = cutsByGate(layout)
	for _, entry in DoorwayPlan.Doorways do
		local cuts = byGate[entry.gate]
		if cuts then
			local c = mainCut(cuts)
			local thick = 0
			for _, other in cuts do
				thick = math.max(thick, other.record.thickness)
			end
			local nx, nz = across(c.yaw)
			local zoneA = VenueBlockout.zoneAt(layout, c.x + nx * 4, c.z + nz * 4) -- the zone on the +n side
			local zoneB = VenueBlockout.zoneAt(layout, c.x - nx * 4, c.z - nz * 4)
			local floorY = math.max(VenueBlockout.floorAt(layout, c.x + nx * 4, c.z + nz * 4), VenueBlockout.floorAt(layout, c.x - nx * 4, c.z - nz * 4))
			if entry.frame then
				table.insert(plan.frames, {
					id = "Frame_" .. entry.gate,
					gate = entry.gate,
					zone = entry.frame,
					accent = DoorwayPlan.accentFor(entry.frame),
					x = c.x,
					z = c.z,
					yaw = c.yaw,
					width = c.width,
					top = c.top,
					thick = thick,
					floorY = floorY,
				})
			end
			local room = c.record.top - c.top -- wall above the door's top
			local useHeader = false
			local signs = {}
			for _, stands in entry.signsIn do
				local side, beyond
				if zoneA == stands then
					side, beyond = 1, zoneB
				elseif zoneB == stands then
					side, beyond = -1, zoneA
				end
				if side and beyond and DoorwayPlan.Names[beyond] then
					table.insert(signs, { stands = stands, side = side, beyond = beyond })
				end
			end
			-- the mount is decided once per doorway: all its signs sit on the wall, or all on a header
			local text0 = signs[1] and DoorwayPlan.Names[signs[1].beyond]
			if text0 then
				local _, h0 = DoorwayPlan.plateFor(text0, 12)
				useHeader = room < h0 + 2 * DoorwayPlan.WallGap
			end
			local headerH = 0
			local maxW = if useHeader then c.width - DoorwayPlan.FrameTube * 2 else c.width + DoorwayPlan.WallReach
			-- a header hangs under the lintel and may come no lower than the clearance: that decides how tall its plates can be
			local topHeader = c.top - DoorwayPlan.FrameTube - 0.05
			local maxH = if useHeader then topHeader - DoorwayPlan.clearance() - DoorwayPlan.HeaderPad else nil
			for _, s in signs do
				local text = DoorwayPlan.Names[s.beyond]
				local w, h, line = DoorwayPlan.plateFor(text, maxW, maxH)
				headerH = math.max(headerH, h)
				s.text, s.w, s.h, s.line = text, w, h, line
			end
			local topY = if useHeader then topHeader else c.top + DoorwayPlan.WallGap
			local faceOff = (if useHeader then thick + 0.2 else thick) / 2 + DoorwayPlan.SignGap
			if useHeader and #signs > 0 then
				local hh = headerH + DoorwayPlan.HeaderPad
				table.insert(plan.headers, {
					id = "Header_" .. entry.gate,
					gate = entry.gate,
					x = c.x,
					y = topY - hh / 2,
					z = c.z,
					yaw = c.yaw,
					w = c.width - DoorwayPlan.FrameTube * 2,
					h = hh,
					d = thick + 0.2,
				})
			end
			for _, s in signs do
				local y = if useHeader then topY - (headerH + DoorwayPlan.HeaderPad) / 2 else topY + s.h / 2
				table.insert(plan.signs, {
					id = ("Sign_%s_%s"):format(entry.gate, s.stands),
					gate = entry.gate,
					standsIn = s.stands,
					beyond = s.beyond,
					text = s.text,
					accent = DoorwayPlan.accentFor(s.beyond),
					x = c.x + nx * s.side * faceOff,
					y = y,
					z = c.z + nz * s.side * faceOff,
					dx = nx * s.side,
					dz = nz * s.side,
					w = s.w,
					h = s.h,
					line = s.line,
					mount = if useHeader then "header" else "wall",
				})
			end
		end
	end
	return plan
end

-- Parts the plan asks for: three tubes and a strip per frame, a beam per header (the signs are plates on invisible parts).
function DoorwayPlan.partCount(plan: any): number
	return #plan.frames * 4 + #plan.headers + #plan.signs
end

function DoorwayPlan.guiCount(plan: any): number
	return #plan.signs
end

return DoorwayPlan
