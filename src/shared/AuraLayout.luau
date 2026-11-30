--!nonstrict
-- The pure side of the aura display (card aura-battles, P3; docs/ui/aura-battles.md). No Instances: Lune tests it.
--  * the plate shapes and the stack heights (plate, 4 px gap, the default name tag's own height);
--  * the greedy declutter that decides which plates show, name tags first, so a plate never covers another name;
--  * which number a tag shows (a model's `AuraValue` wins; only a Player's character reads the live Player attribute);
--  * the rule for the "+N" pulse (once a minute at most, whole aura only);
--  * the resting aura pill under the earned-today bar (R-0067): its rect and its content sizes per screen class.

local Config = require(script.Parent.Config)
local DoorLayout = require(script.Parent.DoorLayout)

local T = Config.Aura.Tag

local AuraLayout = {}

export type Rect = { x0: number, y0: number, x1: number, y1: number }
export type Shape = { name: string, w: number, h: number }
export type Candidate = { id: any, own: boolean?, x: number, bottomY: number, shapes: { Shape } }

-- Shapes -------------------------------------------------------------------------------------------------------------------

-- The plate shapes, widest first: "full" (title row, flame, number), "plain" (flame, number), "compact" (smaller).
function AuraLayout.shape(name: string): Shape
	local s = T.Shapes[name]
	return { name = name, w = s.w, h = s.h }
end

-- The shapes a plate may take, widest first. A title row needs a title and being near (and never on the own plate on a short
-- screen); beyond CompactRange only the compact shape is offered. `plainOnly` is for an NPC or a stand-in (no title).
function AuraLayout.shapesFor(distance: number, hasTitle: boolean, own: boolean?, viewportHeight: number?, plainOnly: boolean?): { Shape }
	local out = {}
	local shortScreen = viewportHeight ~= nil and viewportHeight < T.OwnTitleMinViewport
	if distance <= T.CompactRange then
		if hasTitle and not plainOnly and distance <= T.TitleRange and not (own and shortScreen) then
			table.insert(out, AuraLayout.shape("full"))
		end
		table.insert(out, AuraLayout.shape("plain"))
	end
	table.insert(out, AuraLayout.shape("compact"))
	return out
end

-- The billboard of a player's plate is the plate, the gap and a transparent space the height of the default name tag, so the gap
-- is built in pixels and holds at every distance. An NPC's plate has only a small foot above its own NameTag.
function AuraLayout.stackHeight(shape: Shape, npc: boolean?): number
	return shape.h + (if npc then T.Foot else T.Gap + T.Spacer)
end

-- Where the bottom of the plate is on screen: above the default tag (its anchor y, less its visible height and the gap).
function AuraLayout.plateBottom(anchorY: number, npc: boolean?): number
	return anchorY - (if npc then T.Foot else T.Spacer + T.Gap)
end

-- The screen rect of a default name tag: centred on its anchor, `Spacer` tall, as wide as the name needs (capped).
function AuraLayout.nameRect(anchorX: number, anchorY: number, nameLength: number): Rect
	local w = math.min(T.NameMaxPx, nameLength * T.NameCharPx + T.NamePadPx)
	return { x0 = anchorX - w / 2, x1 = anchorX + w / 2, y0 = anchorY - T.Spacer, y1 = anchorY }
end

-- Declutter ----------------------------------------------------------------------------------------------------------------

function AuraLayout.intersects(a: Rect, b: Rect): boolean
	return a.x0 < b.x1 and b.x0 < a.x1 and a.y0 < b.y1 and b.y0 < a.y1
end

local function rectOf(c: Candidate, s: Shape): Rect
	return { x0 = c.x - s.w / 2, x1 = c.x + s.w / 2, y0 = c.bottomY - s.h, y1 = c.bottomY }
end

local function placeOnce(
	candidates: { Candidate },
	obstacles: { { id: any, rect: Rect } },
	topMargin: number,
	limit: number?
): ({ [any]: string }, { [any]: Rect }, number)
	local chosen: { [any]: string } = {}
	local rects: { [any]: Rect } = {}
	local placed: { Rect } = {}
	local count = 0
	for _, c in candidates do
		if limit and count >= limit then
			break
		end
		for _, s in c.shapes do
			local r = rectOf(c, s)
			local ok = r.y0 >= topMargin
			if ok and not c.own then
				for _, o in obstacles do
					if o.id ~= c.id and AuraLayout.intersects(r, o.rect) then
						ok = false
						break
					end
				end
			end
			if ok then
				for _, p in placed do
					if AuraLayout.intersects(r, p) then
						ok = false
						break
					end
				end
			end
			if ok then
				chosen[c.id] = s.name
				rects[c.id] = r
				table.insert(placed, r)
				count += 1
				break
			end
		end
	end
	return chosen, rects, count
end

-- Greedy placement. `candidates` come in priority order (the own plate first, then nearest first). `obstacles` are the screen rects
-- of every visible default name tag (`id` = the tag's owner). A candidate takes its first shape that (a) lies at least `topMargin`
-- inside the top of the screen, (b) covers no OTHER owner's name tag (the own plate is exempt) and (c) overlaps no plate placed
-- before it. At most `limit` plates are placed. In a crowd the nearer, wider plates can block their neighbours, so when anyone was
-- left out a second pass offers every other candidate only its narrowest shape; the pass that shows more plates wins.
-- Returns { [id] = shape name } for those that fit, plus their rects.
function AuraLayout.place(
	candidates: { Candidate },
	obstacles: { { id: any, rect: Rect } },
	topMargin: number,
	limit: number?
): ({ [any]: string }, { [any]: Rect })
	local chosen, rects, count = placeOnce(candidates, obstacles, topMargin, limit)
	if count < #candidates and (limit == nil or count < limit) then
		local narrow = {}
		for _, c in candidates do
			local shapes = c.shapes
			if not c.own and #shapes > 1 then
				shapes = { shapes[#shapes] }
			end
			table.insert(narrow, { id = c.id, own = c.own, x = c.x, bottomY = c.bottomY, shapes = shapes })
		end
		local chosen2, rects2, count2 = placeOnce(narrow, obstacles, topMargin, limit)
		if count2 > count then
			return chosen2, rects2
		end
	end
	return chosen, rects
end

-- Which number a tag shows ------------------------------------------------------------------------------------------------

-- A model attribute `AuraValue` is authoritative whenever it is a number (an NPC regular, or a stand-in frozen at the score from
-- before a private battle). Only a model without it that belongs to a Player reads that Player's server attribute `Aura` (nil
-- while the player hides it). Nothing else shows a tag.
function AuraLayout.valueFor(modelValue: any, playerValue: any, belongsToPlayer: boolean): number?
	if type(modelValue) == "number" and modelValue == modelValue then
		return math.max(0, math.floor(modelValue))
	end
	if belongsToPlayer and type(playerValue) == "number" and playerValue == playerValue then
		return math.max(0, math.floor(playerValue))
	end
	return nil
end

-- The tier (1 Mist for the starter, 3 Lime, 4 Purple, 5 Magenta) a title rung is drawn in: rungs 1-2, 3-5, then 6 and up.
function AuraLayout.titleTier(rung: number): number
	if rung <= 0 then
		return 1 -- the starter title is Mist grey
	elseif rung <= 2 then
		return 3
	elseif rung <= 5 then
		return 4
	end
	return 5
end

-- The resting pill (R-0067, docs/ui/pet-aura.md) ------------------------------------------------------------------------

-- The resting aura pill for a safe-area size: the ticket readout's stub size (136 x 44 phone, 170 x 55 tablet), its top-left at
-- DoorLayout.readout(size).chipPos (ChipGap under the earned-today bar, flush with the readout's left edge). Returns
-- { pos, size, flame, text, gap } with the flame square and the number's text size for that screen class.
function AuraLayout.restPill(size: Vector2): { pos: Vector2, size: Vector2, flame: number, text: number, gap: number }
	local R = Config.Aura.RestPill
	local readout = DoorLayout.readout(size)
	local tablet = readout.stub == "hudTablet"
	return {
		pos = readout.chipPos,
		size = readout.stubSize,
		flame = if tablet then R.FlameTablet else R.Flame,
		text = if tablet then R.TextTablet else R.Text,
		gap = R.Gap,
	}
end

-- The "+N" pulse -----------------------------------------------------------------------------------------------------------

-- State: { pending: number (whole aura added since the last pulse), last: number (clock of the last pulse) }.
function AuraLayout.pulseNew()
	return { pending = 0, last = -math.huge }
end

function AuraLayout.pulseAdd(state: any, whole: number)
	if whole > 0 then
		state.pending += whole
	end
end

-- The amount to show now, or nil: at most once every `MinSeconds`, only when at least `MinWhole` was added, and never while
-- something else holds the slot (`blocked`). Showing it clears the pending amount.
function AuraLayout.pulseDue(state: any, now: number, blocked: boolean): number?
	local P = Config.Aura.Pulse
	if blocked or state.pending < P.MinWhole or now - state.last < P.MinSeconds then
		return nil
	end
	local amount = state.pending
	state.pending = 0
	state.last = now
	return amount
end

return AuraLayout
