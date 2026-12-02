--!nonstrict
-- Bottle Splash Team on the retro arcade shell (R-0073): two belts of bottles, two squirters. Blue bottles are player 1's, orange are
-- player 2's, a gold bottle needs both players within half a second (a double). Eight splashes make a wave and a wave is a ticket for
-- both. A miss costs nothing: a bottle that floats past is gone, a tap on the pal's colour does nothing. Everything is pixel art drawn in
-- code from DrawnSprites (sheet `rsplash`), on one grid; water is cyan and nothing is red. Your squirter is always on the left of the
-- centre line, and the wave counter is the pips in the top bar.
--
-- The round is played here with Shared.Sim.BottleSplash, the same rules the server judges with: my taps go to the sim at once, the
-- pal's arrive as server events { player, id, t } and go to the same sim, so both screens show the same bottles. A tap is reported as
-- { id, t } (t is round time in seconds to the millisecond); the server decides what counts, and what it pays for.
--
-- Controls: tap or click a bottle. The Leave key is the way out.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.BottleSplash)
local ArcadePalette = require(Shared.ArcadePalette)
local BottleSplashLayout = require(Shared.BottleSplashLayout)
local GameCopy = require(Shared.GameCopy)
local GameArt = require(script.Parent.Parent.GameArt)
local GameHud = require(script.Parent.Parent.GameHud)
local Sfx = require(script.Parent.Parent.Sfx)
local UI = require(script.Parent.Parent.UI)

local C = Config.BottleSplash
local P = ArcadePalette
local SHEET = "rsplash"
local COPY = GameCopy.bottleSplash
local SOAK_SECONDS = 0.5 -- a splashed bottle shows its splash and its cork this long, then goes
local ARC_SECONDS = 0.2 -- the water arc from a squirter
local PRESS_SECONDS = 0.08
local ALERT_SECONDS = 0.6 -- the star over a gold bottle that the pal has lit
local TICKS = 5 -- the gold window's timer ticks (one for each tenth of a second)
local BURST_PIXELS = 8 -- the double's burst, in art pixels from the bottle's middle

local function colourOf(owner: number): Color3
	return if owner == 1 then P.Blue elseif owner == 2 then P.Orange else P.Sun
end

return {
	mount = function(shell: any, ctx: any)
		local fieldW, fieldH = shell.layout.field.w, shell.layout.field.h
		local L = BottleSplashLayout.compute(fieldW, fieldH)
		local AP, cell = L.ap, L.cell
		local you = ctx.you or 1
		local pal = 3 - you
		local seed = ctx.seed or 1
		local state: any = nil -- the Sim state, once the server's startAt arrived
		local startAt = 0
		local solo = false
		local alive = true
		local lastTapT = -math.huge
		local cells: { [number]: any } = {} -- bottle id -> { frame, sprite, ticks, ... } while it is on screen
		local fx: { any } = {} -- short-lived frames { frame, kind, from, to, at }

		-- Stage -------------------------------------------------------------------------------------------------------------
		local field = UI.make("Frame", {
			Name = "Field",
			BackgroundColor3 = P.Night,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Size = UDim2.fromScale(1, 1),
			ZIndex = 1,
			Parent = shell.body,
		})
		local function rect(name: string, x: number, y: number, w: number, h: number, color: Color3, z: number, parent: Instance?): Frame
			return UI.make("Frame", {
				Name = name,
				BackgroundColor3 = color,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(x, y),
				Size = UDim2.fromOffset(w, h),
				ZIndex = z,
				Parent = parent or field,
			})
		end
		rect("Band", 0, 0, fieldW, L.band, P.Night, 2)
		rect("BandRule", 0, L.band - 3, fieldW, 3, P.Plum, 3)

		-- The water bar: 18 segments of 5 s, cyan, emptying from the right; the last seconds blink.
		local segs = {}
		local segGap = 3
		local segW = (L.bar.w - (C.Segments - 1) * segGap) // C.Segments
		for i = 1, C.Segments do
			segs[i] = rect("Seg" .. i, L.bar.x + (i - 1) * (segW + segGap), L.bar.y, segW, L.bar.h, P.Cyan, 4)
		end
		-- The wave pips: one for each wave done.
		local pips = {}
		for i = 1, L.pips.count do
			pips[i] = rect("Pip" .. i, L.pips.x + (i - 1) * (L.pips.size + L.pips.gap), L.pips.y, L.pips.size, L.pips.size, P.Plum, 4)
		end

		-- The two belts: a plum lane with a steel rail the bottles stand on.
		local lanes = {}
		for lane = 1, 2 do
			local y = L.lane.y[lane]
			local frame = rect("Lane" .. lane, L.lane.x, y, L.lane.w, L.lane.h, P.Plum, 3)
			rect("Rail", 0, L.lane.h - L.lane.rail, L.lane.w, L.lane.rail, P.Steel, 4, frame)
			rect("RailTop", 0, L.lane.h - L.lane.rail, L.lane.w, AP, P.Paper, 5, frame)
			lanes[lane] = frame
		end

		-- The deck: a tub of water and the two squirters. Mine is on the left of the centre line, in my colour; the pal's is grey until
		-- a pal sits down.
		local deck = L.deck
		rect("Tub", deck.x, deck.y + deck.h - 3 * AP, deck.w, 3 * AP, P.Cyan, 3)
		local function squirter(at: { x: number, y: number }, colour: Color3): Frame
			return GameArt.drawn(field, SHEET, "squirter", { ap = AP, ZIndex = 6, Position = UDim2.fromOffset(at.x, at.y), remap = { A = colour } })
		end
		local ownSquirter = squirter(L.squirter.own, colourOf(you))
		local palSquirter = squirter(L.squirter.pal, P.Steel)
		local wordW = 3 * 14 + 6
		local wordY = deck.y + (deck.h - 30) // 2
		GameHud.text(field, string.upper(COPY.you), { x = L.squirter.own.x - wordW - AP, y = wordY, w = wordW, h = 30 }, colourOf(you), "Right")
		GameHud.text(field, string.upper(COPY.pal), { x = L.squirter.pal.x + L.squirter.w + AP, y = wordY, w = wordW, h = 30 }, colourOf(pal), "Left")

		-- Bottles --------------------------------------------------------------------------------------------------------------
		local schedule = Sim.schedule(seed, false) -- a placeholder until startAt says whether this is practice
		local nextId = 1 -- the first bottle that may still be on screen

		local function bottleRemap(b: any, id: number, t: number): { [string]: any }
			local remap: { [string]: any } = { A = colourOf(b.owner) }
			if b.owner == 0 then
				-- the two halves of a gold bottle: lit in the colour of the player who tapped, white while the window is closed
				local first = state.gold[id]
				local open = first ~= nil and t - first.t <= C.GoldWindow
				remap.Q = if open and first.p == 1 then P.Blue else "W"
				remap.q = if open and first.p == 2 then P.Orange elseif state.solo then P.Orange else "W"
			end
			return remap
		end

		local function drawBottle(entry: any, b: any, id: number, t: number)
			if entry.sprite then
				entry.sprite:Destroy()
			end
			local name = if b.owner == 1 then "flaskBlue" elseif b.owner == 2 then "flaskOrange" else "flaskGold"
			local w = 10 * AP
			entry.sprite = GameArt.drawn(
				entry.content,
				SHEET,
				name,
				{ ap = AP, ZIndex = 8, Position = UDim2.fromOffset((cell - w) // 2, L.lane.h - L.lane.rail - 17 * AP + AP), remap = bottleRemap(b, id, t) }
			)
			local first = state.gold[id]
			entry.golden = b.owner == 0 and first ~= nil and t - first.t <= C.GoldWindow
		end

		local tryTap: (number) -> ()
		local function makeCell(id: number, t: number)
			local b = schedule[id]
			local frame = UI.make("Frame", {
				Name = "Bottle" .. id,
				BackgroundTransparency = 1,
				Active = true,
				Size = UDim2.fromOffset(cell, cell),
				ZIndex = 7,
				Parent = field,
			})
			local content = UI.make("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 7, Parent = frame })
			local entry: any = { frame = frame, content = content, sprite = nil, ticks = {}, alertUntil = 0, hitAt = nil, pressUntil = 0 }
			if b.owner == 0 then
				-- the gold bottle's timer: five ticks along its foot, one for each tenth of a second left
				local tw = 2 * AP
				local total = TICKS * tw + (TICKS - 1) * AP
				for i = 1, TICKS do
					local tick = rect("Tick" .. i, (cell - total) // 2 + (i - 1) * (tw + AP), L.lane.h - L.lane.rail - 2 * AP, tw, AP, P.Paper, 9, content)
					tick.Visible = false
					entry.ticks[i] = tick
				end
			end
			drawBottle(entry, b, id, t)
			frame.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					tryTap(id)
				end
			end)
			cells[id] = entry
			return entry
		end

		local function pointOf(id: number): Vector2
			local b = schedule[id]
			local t = workspace:GetServerTimeNow() - startAt
			local x, y = BottleSplashLayout.cellAt(L, b.lane, math.clamp(Sim.fraction(b, t), 0, 1))
			return shell:_panelPoint(Vector2.new(x + cell / 2, y + cell / 2))
		end

		-- Effects ----------------------------------------------------------------------------------------------------------------
		local function addFx(kind: string, frame: Instance, seconds: number, data: any?)
			table.insert(fx, { kind = kind, frame = frame, at = os.clock(), seconds = seconds, data = data })
		end

		-- The water arc: a column of cyan from the player's nozzle up to the bottle (6 steps, stepped), shown for ARC_SECONDS.
		local function arc(player: number, id: number)
			local b = schedule[id]
			local t = workspace:GetServerTimeNow() - startAt
			local bx, by = BottleSplashLayout.cellAt(L, b.lane, math.clamp(Sim.fraction(b, t), 0, 1))
			local from = if player == you then L.squirter.own else L.squirter.pal
			local x0, y0 = from.x + L.squirter.w // 2, from.y
			local x1, y1 = bx + cell // 2, by + L.lane.h - L.lane.rail - 6 * AP
			local line = UI.make("Frame", { Name = "Arc", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = field })
			line:SetAttribute("IntendedOverlap", "water arc")
			for step = 1, 6 do
				local f = step / 6
				local px = x0 + math.floor((x1 - x0) * f / AP) * AP
				local py = y0 + math.floor((y1 - y0) * f / AP) * AP
				rect("Drop", px, py, 2 * AP, 2 * AP, P.Cyan, 9, line)
			end
			addFx("arc", line, ARC_SECONDS)
		end

		local function splashAt(id: number)
			local entry = cells[id]
			if not entry then
				return
			end
			entry.hitAt = os.clock()
			if entry.sprite then
				entry.sprite.Visible = false
			end
			for _, tick in entry.ticks do
				tick.Visible = false
			end
			local splash = GameArt.drawn(
				entry.content,
				SHEET,
				"splash",
				{ ap = AP, ZIndex = 9, Position = UDim2.fromOffset((cell - 9 * AP) // 2, L.lane.h - L.lane.rail - 5 * AP + AP) }
			)
			splash:SetAttribute("IntendedOverlap", "water arc")
			local cork = GameArt.drawn(entry.content, SHEET, "plug", {
				ap = AP,
				ZIndex = 9,
				Position = UDim2.fromOffset((cell - 4 * AP) // 2, L.lane.h - L.lane.rail - 8 * AP),
				remap = { A = colourOf(schedule[id].owner) },
			})
			entry.cork = cork
			addFx("plug", cork, SOAK_SECONDS, { y = cork.Position.Y.Offset })
		end

		local function burst(id: number)
			local b = schedule[id]
			local t = workspace:GetServerTimeNow() - startAt
			local bx, by = BottleSplashLayout.cellAt(L, b.lane, math.clamp(Sim.fraction(b, t), 0, 1))
			local cx, cy = bx + cell // 2, by + L.lane.h - L.lane.rail - 8 * AP
			local group = UI.make("Frame", { Name = "Burst", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 10, Parent = field })
			group:SetAttribute("IntendedOverlap", "water arc")
			-- 16 pixels in both colours, in two rings, moving out in 5 steps
			for i = 1, 16 do
				local a = (i - 1) / 16 * math.pi * 2
				local r = if i % 2 == 0 then BURST_PIXELS else BURST_PIXELS // 2
				local dot = rect(
					"Dot",
					cx + math.floor(math.cos(a) * r) * AP,
					cy + math.floor(math.sin(a) * r) * AP,
					AP,
					AP,
					if i % 2 == 0 then P.Blue else P.Orange,
					10,
					group
				)
				dot.Visible = not UI.reducedMotion() or i % 4 == 0
			end
			addFx("burst", group, 0.5)
		end

		local function alert(id: number)
			local entry = cells[id]
			if not entry then
				return
			end
			local star = GameArt.drawn(entry.content, SHEET, "star", { ap = AP, ZIndex = 10, Position = UDim2.fromOffset((cell - 7 * AP) // 2, 0) })
			star:SetAttribute("IntendedOverlap", "double cue")
			addFx("alert", star, ALERT_SECONDS)
		end

		local function press(id: number)
			local entry = cells[id]
			if entry and not UI.reducedMotion() then
				entry.content.Position = UDim2.fromOffset(0, AP)
				entry.pressUntil = os.clock() + PRESS_SECONDS
			end
		end

		-- The effect of one tap event, mine or the pal's. `mine` is true for my own tap (it also gets the press).
		local function show(e: any, mine: boolean)
			local id = e.id
			if e.kind == "splash" then
				arc(e.player, id)
				splashAt(id)
				Sfx.play("BrickPop", 0.5, 1.6)
				shell:score(1, pointOf(id), 0, 1, { other = not mine })
			elseif e.kind == "gold1" then
				local entry = cells[id]
				if entry then
					drawBottle(entry, schedule[id], id, e.t)
				end
				Sfx.play("Point", 0.45, 1.4)
				if not mine then
					alert(id)
				end
			elseif e.kind == "double" then
				arc(1, id)
				if not solo then
					arc(2, id)
				end
				splashAt(id)
				burst(id)
				Sfx.play("LevelUp", 0.5, 1.3)
				shell:flash(COPY.double, P.Sun) -- (the flash draws it in capitals)
				shell:score(2, pointOf(id), 0, 1, { big = true, other = not mine })
			elseif e.kind == "theirs" and mine then
				Sfx.play("BrickPop", 0.2, 0.9) -- the pal's colour: a soft pop, nothing else
			end
			if mine and e.kind ~= "none" then
				press(id)
			end
			if e.wave then
				Sfx.play("Collect", 0.5, 1.2)
			end
		end

		-- Input -----------------------------------------------------------------------------------------------------------------
		tryTap = function(id: number)
			if not state or not alive or state.done then
				return
			end
			local t = math.floor((workspace:GetServerTimeNow() - startAt) * 1000 + 0.5) / 1000
			-- the server counts only taps inside the round and at least MinTapGap after the last one: so does this screen
			if t < 0 or t > C.RoundSeconds or t < lastTapT + C.MinTapGap then
				return
			end
			local e = Sim.tap(state, you, id, t)
			if e.kind == "none" then
				return
			end
			if Sim.changed(e) then
				lastTapT = t
				ctx.send({ id = id, t = t })
			end
			show(e, true)
		end

		-- Drawing ---------------------------------------------------------------------------------------------------------------
		local shownScore, shownLit, shownWaves = -1, -1, -1

		local function renderHud(t: number)
			local left = math.max(0, C.RoundSeconds - t)
			local lit = BottleSplashLayout.segmentsLit(left, C.RoundSeconds, C.Segments)
			local blinkOff = left <= C.LastSeconds and not UI.reducedMotion() and math.floor(t * 4) % 2 == 1 -- 2 Hz, under the flash limit
			if lit ~= shownLit or left <= C.LastSeconds then
				shownLit = lit
				for i, seg in segs do
					seg.BackgroundColor3 = if i <= lit and not (blinkOff and i >= lit - 1) then P.Cyan else P.Plum
				end
			end
			if state.splashes ~= shownScore then
				shownScore = state.splashes
				shell:setStat("score", state.splashes)
			end
			if state.waves ~= shownWaves then
				shownWaves = state.waves
				for i, pip in pips do
					pip.BackgroundColor3 = if i <= BottleSplashLayout.pipsLit(state.waves) then P.Sun else P.Plum
				end
			end
		end

		local function renderFx(now: number)
			local i = 1
			while i <= #fx do
				local f = fx[i]
				local age = now - f.at
				if age >= f.seconds or not f.frame.Parent then
					f.frame:Destroy()
					table.remove(fx, i)
				else
					if f.kind == "plug" and not UI.reducedMotion() then
						f.frame.Position = UDim2.fromOffset(f.frame.Position.X.Offset, f.data.y - math.floor(age / f.seconds * 6) * AP)
					end
					i += 1
				end
			end
		end

		local conn = RunService.RenderStepped:Connect(function()
			if not state then
				return
			end
			local now = os.clock()
			local t = workspace:GetServerTimeNow() - startAt
			if t < 0 then
				return
			end
			-- the bottles on a belt at t: from nextId on, while they have spawned
			while nextId <= #schedule and t > schedule[nextId].spawn + C.BeltSeconds do
				local entry = cells[nextId]
				if entry then
					entry.frame:Destroy()
					cells[nextId] = nil
				end
				nextId += 1
			end
			local id = nextId
			while id <= #schedule and schedule[id].spawn <= t do
				local b = schedule[id]
				local entry = cells[id]
				local gone = state.hit[id] == true
				if gone and entry and not entry.hitAt then
					splashAt(id) -- a pal's splash that arrived before this cell was drawn
				end
				if (not gone) and not entry and t <= b.spawn + C.BeltSeconds then
					entry = makeCell(id, t)
				end
				if entry then
					local x, y = BottleSplashLayout.cellAt(L, b.lane, math.clamp(Sim.fraction(b, t), 0, 1))
					entry.frame.Position = UDim2.fromOffset(x, y)
					if entry.hitAt and now - entry.hitAt >= SOAK_SECONDS then
						entry.frame:Destroy()
						cells[id] = nil
					elseif entry.pressUntil > 0 and now >= entry.pressUntil then
						entry.pressUntil = 0
						entry.content.Position = UDim2.fromOffset(0, 0)
					elseif b.owner == 0 and not entry.hitAt then
						local first = state.gold[id]
						local left = if first then C.GoldWindow - (t - first.t) else -1
						-- the halves fade back when the window closes; the ticks count the window down
						if entry.golden and left <= 0 then
							drawBottle(entry, b, id, t)
						end
						local lit = if left > 0 then math.ceil(left / (C.GoldWindow / TICKS) - 1e-6) else 0
						for n, tick in entry.ticks do
							tick.Visible = n <= lit
						end
					end
				end
				id += 1
			end
			renderFx(now)
			renderHud(math.min(t, C.RoundSeconds))
		end)

		shell:setStat("score", 0)
		local device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"

		return {
			onState = function(data: any)
				if data.startAt and not state then
					solo = data.solo == true
					schedule = Sim.schedule(seed, solo)
					state = Sim.new(seed, solo, C.LagSlack)
					startAt = data.startAt
					if solo then
						palSquirter.Visible = true -- the pal's squirter stays grey: there is no pal in practice
					else
						ownSquirter.Visible, palSquirter.Visible = true, true
						for _, d in palSquirter:GetDescendants() do
							if d:IsA("Frame") and d.BackgroundColor3 == P.Steel then
								d.BackgroundColor3 = colourOf(pal)
							end
						end
					end
					-- the intro card counts 3, 2, 1, Go over the server's IntroSeconds
					shell:intro({ device = device })
				elseif data.ev and state and data.ev.player == pal then
					local ev = data.ev
					show(Sim.tap(state, pal, ev.id, ev.t), false)
				end
			end,
			destroy = function()
				alive = false
				conn:Disconnect()
			end,
		}
	end,
}
