--!nonstrict
-- Tower Stack Together on the retro arcade shell (R-0073): two friends build one tower. A sun-yellow block swings over the tower and
-- the player whose turn it is drops it (the DROP pad, or a tap anywhere on the field). Turns go you, your pal, you. A drop near the
-- middle is perfect and calms the wobble gauge by 3 steps; a rough drop raises it; a block that lands beside the tower, or a full gauge,
-- topples the tower and the round ends with the floors you built. The turn is told by three lights and no words: the bulb ring, the
-- pointer under the head, and the pad (DROP in sun-yellow, WAIT with three dots in plum). Nothing is red, nothing names a person, and
-- there is no timer. Your head is always on the left, in orange; your pal's is on the right, in cyan.
--
-- The round is played here with Shared.Sim.TowerStack, the same rules the server judges with: my drop goes to the sim at once, the
-- pal's arrives as a server event { player, tick } and goes to the same sim, so both screens build the same tower. A drop is reported as
-- { tick } (the round time in 1/30 s); the server decides what counts, and what it pays for.
--
-- Controls: tap the field or the DROP pad. On a keyboard: Z or E. The Leave key is the way out.

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.TowerStack)
local ArcadePalette = require(Shared.ArcadePalette)
local TowerStackLayout = require(Shared.TowerStackLayout)
local GameCopy = require(Shared.GameCopy)
local GameArt = require(script.Parent.Parent.GameArt)
local GameHud = require(script.Parent.Parent.GameHud)
local Sfx = require(script.Parent.Parent.Sfx)
local UI = require(script.Parent.Parent.UI)

local C = Config.TowerStack
local P = ArcadePalette
local SHEET = "rtower"
local COPY = GameCopy.towerStack
local PRESS_SECONDS = 0.08
local CHOP_SECONDS = 0.5 -- the chopped piece falls this long, in 6 steps
local TOPPLE_SECONDS = 0.9
local TOPPLE_FLOORS = 4 -- the top floors that tumble
local STAR_SECONDS = 1.0 -- the perfect starburst
local DUST_SECONDS = 0.3
local PIPS = 10 -- the ticket pips: one for each floor of ten

local ZONE_COLOUR = { Lime = P.Lime, Sun = P.Sun, Magenta = P.Pink }

return {
	mount = function(shell: any, ctx: any)
		local fieldW, fieldH = shell.layout.field.w, shell.layout.field.h
		local L = TowerStackLayout.compute(fieldW, fieldH)
		local AP = L.ap
		local you = ctx.you or 1
		local pal = 3 - you
		local seed = ctx.seed or 1
		local state: any = nil -- the Sim state, once the server's startAt arrived
		local startAt = 0
		local solo = false
		local alive = true
		local owners: { [number]: number } = {} -- floor number -> the player who dropped it
		local floorFrames: { Frame } = {}
		local fx: { any } = {} -- short-lived frames { frame, kind, at, seconds, data }
		local shown: any = { floors = -1, gauge = -1, turn = -1 }

		local function colourOf(player: number): Color3
			return if player == you then P.Orange else P.Cyan
		end

		-- Stage -----------------------------------------------------------------------------------------------------------------
		local field = UI.make("Frame", {
			Name = "Field",
			BackgroundColor3 = P.Night,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Active = true, -- the whole field drops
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
		rect("BandRule", 0, L.band.h - AP, fieldW, AP, P.Plum, 3)
		-- the table the tower stands on
		rect("Table", L.area.x, L.baseY, L.area.w, 2 * AP, P.Plum, 3)
		rect("TableTop", L.area.x, L.baseY, L.area.w, AP, P.Steel, 4)

		-- The turn cue: your head (left) and your pal's (right) with a pointer under the one whose turn it is, and the bulb ring between.
		local ringW = L.ring.count * L.ring.size + (L.ring.count - 1) * (L.ring.step - L.ring.size)
		local headY = (L.band.h - 7 * AP) // 2
		local heads = {
			GameArt.drawn(field, SHEET, "head", { ap = AP, ZIndex = 5, Position = UDim2.fromOffset(L.ring.x - 10 * AP, headY), remap = { A = colourOf(you) } }),
			GameArt.drawn(
				field,
				SHEET,
				"head",
				{ ap = AP, ZIndex = 5, Position = UDim2.fromOffset(L.ring.x + ringW + 3 * AP, headY), remap = { A = if solo then P.Steel else colourOf(pal) } }
			),
		}
		local pointers = {
			GameArt.drawn(
				field,
				SHEET,
				"pointer",
				{ ap = AP, ZIndex = 5, Position = UDim2.fromOffset(L.ring.x - 9 * AP, L.band.h - 2 * AP), remap = { A = P.Orange } }
			),
			GameArt.drawn(
				field,
				SHEET,
				"pointer",
				{ ap = AP, ZIndex = 5, Position = UDim2.fromOffset(L.ring.x + ringW + 4 * AP, L.band.h - 2 * AP), remap = { A = P.Cyan } }
			),
		}
		pointers[1].Visible, pointers[2].Visible = false, false
		heads[1].Name, heads[2].Name = "HeadYou", "HeadPal"
		local bulbs = {}
		for i = 1, L.ring.count do
			bulbs[i] = rect("Bulb" .. i, L.ring.x + (i - 1) * L.ring.step, L.ring.y, L.ring.size, L.ring.size, P.Plum, 4)
		end

		-- The wobble gauge: 12 steps from the bottom, lime, sun and magenta zones, cream ticks where a zone ends.
		local gauge = L.gauge
		rect("GaugePlate", gauge.x - AP, gauge.y - AP, gauge.w + 2 * AP, gauge.h + 2 * AP, P.Void, 2)
		local segs = {}
		for i = 1, gauge.count do
			segs[i] = rect("Seg" .. i, gauge.x + 3 * AP, gauge.y + gauge.h - i * gauge.segH - (i - 1) * gauge.gap, gauge.w - 6 * AP, gauge.segH, P.Plum, 4)
		end
		for _, edge in { 7, 10 } do
			local y = gauge.y + gauge.h - edge * gauge.segH - (edge - 1) * gauge.gap - gauge.gap
			rect("Tick" .. edge, gauge.x + AP, y, gauge.w - 2 * AP, math.max(1, AP // 3), P.Paper, 5)
		end
		GameArt.drawn(field, SHEET, "towerIcon", { ap = AP, ZIndex = 5, Position = UDim2.fromOffset(gauge.x + (gauge.w - 7 * AP) // 2, L.band.h + AP) })

		-- The ticket plate: ten pips, one for each floor toward the next ticket.
		local pad = L.pad
		local pipSize = 2 * AP
		local pipGap = (pad.w - PIPS * pipSize) // (PIPS - 1)
		local pipY = L.band.h + 4 * AP
		local pips = {}
		for i = 1, PIPS do
			pips[i] = rect("Pip" .. i, pad.x + (i - 1) * (pipSize + pipGap), pipY, pipSize, pipSize, P.Plum, 4)
		end
		GameArt.drawn(field, SHEET, "ticket", { ap = AP, ZIndex = 5, Position = UDim2.fromOffset(pad.x + (pad.w - 9 * AP) // 2, pipY + pipSize + 2 * AP) })

		-- The DROP pad: sun-yellow DROP on your turn, plum WAIT with three dots on your pal's.
		local padFace = rect("PadFace", pad.x, pad.y, pad.w, pad.h, P.Sun, 5)
		rect("PadLip", 0, pad.h - AP, pad.w, AP, P.Orange, 6, padFace)
		local padWord = GameHud.text(padFace, string.upper(COPY.drop), { x = 0, y = 0, w = pad.w, h = pad.h - 2 * AP }, P.Void, "Center")
		padWord.front.ZIndex, padWord.shadow.ZIndex = 7, 6
		local padArrow = GameArt.drawn(padFace, SHEET, "arrow", { ap = AP, ZIndex = 7, Position = UDim2.fromOffset((pad.w - 7 * AP) // 2, AP) })
		local padDots = GameArt.drawn(padFace, SHEET, "dots", { ap = AP, ZIndex = 7, Position = UDim2.fromOffset((pad.w - 5 * AP) // 2, pad.h - 6 * AP) })
		padDots.Visible = false
		local padLabel = padWord.front
		padLabel.Position = UDim2.fromOffset(0, 8 * AP)
		padWord.shadow.Position = UDim2.fromOffset(0, 8 * AP)
		padLabel.Size = UDim2.fromOffset(pad.w, 12 * AP)
		padWord.shadow.Size = padLabel.Size

		-- The tower --------------------------------------------------------------------------------------------------------------
		local towerLayer = UI.make("Frame", { Name = "Tower", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6, Parent = field })
		local block = rect("Block", 0, 0, 10, L.floorH, P.Sun, 8)
		local blockEdge = rect("BlockEdge", 0, 0, 10, AP, P.Orange, 9)
		block.Visible, blockEdge.Visible = false, false
		local guideDots = {}
		for i = 1, 8 do
			guideDots[i] = rect("Guide" .. i, 0, 0, AP, AP, P.Paper, 7)
			guideDots[i].Visible = false
		end

		local function addFx(kind: string, frame: Instance, seconds: number, data: any?)
			table.insert(fx, { kind = kind, frame = frame, at = os.clock(), seconds = seconds, data = data })
		end

		local function pointAt(n: number): Vector2
			local px, py, pw = TowerStackLayout.floorRect(L, state.tower[n].x, state.tower[n].w, n, state.floors)
			return shell:_panelPoint(Vector2.new(px + pw / 2, py))
		end

		-- The landed floors: a brown body with a 1 AP top edge in the dropper's colour. Only the floors in view are built.
		local function rebuild()
			for _, f in floorFrames do
				f:Destroy()
			end
			table.clear(floorFrames)
			local first = math.max(1, state.floors - L.rows - 1)
			for n = first, state.floors do
				local f = state.tower[n]
				local px, py, pw, ph = TowerStackLayout.floorRect(L, f.x, f.w, n, state.floors)
				local body = rect("Floor" .. n, px, py, pw, ph, P.Brown, 6, towerLayer)
				rect("Edge", 0, 0, pw, AP, colourOf(owners[n] or 1), 7, body)
				rect("Foot", 0, ph - AP, pw, AP, P.Void, 7, body)
				table.insert(floorFrames, body)
			end
		end

		-- Effects ------------------------------------------------------------------------------------------------------------------
		local function dust(n: number)
			local f = state.tower[n]
			local px, py, pw = TowerStackLayout.floorRect(L, f.x, f.w, n, state.floors)
			local d = GameArt.drawn(field, SHEET, "dust", { ap = AP, ZIndex = 9, Position = UDim2.fromOffset(px + (pw - 5 * AP) // 2, py - 3 * AP) })
			d:SetAttribute("IntendedOverlap", "score pop")
			addFx("dust", d, DUST_SECONDS)
		end

		local function starburst(n: number)
			local f = state.tower[n]
			local px, py, pw = TowerStackLayout.floorRect(L, f.x, f.w, n, state.floors)
			local s = GameArt.drawn(field, SHEET, "star", { ap = AP, ZIndex = 10, Position = UDim2.fromOffset(px + (pw - 7 * AP) // 2, py - 9 * AP) })
			s:SetAttribute("IntendedOverlap", "score pop")
			addFx("star", s, STAR_SECONDS)
		end

		-- The chopped piece falls to the side it overhung, in 6 steps.
		local function chop(e: any, n: number)
			if (e.overhang or 0) <= 0 then
				return
			end
			local px, py, pw = TowerStackLayout.floorRect(L, e.nx, e.w, n, state.floors)
			local cw = math.max(1, math.floor(e.overhang * L.area.unit + 0.5))
			local cx = if e.side < 0 then px - cw else px + pw
			local piece = rect("Chop", cx, py, cw, L.floorH, P.Brown, 8)
			piece:SetAttribute("IntendedOverlap", "chopped piece")
			addFx("chop", piece, CHOP_SECONDS, { y = py, x = cx, side = e.side })
		end

		-- The topple: the top floors tumble in 6 steps and the stars come out. No red flash.
		local function topple()
			local count = math.min(TOPPLE_FLOORS, #floorFrames)
			for i = 0, count - 1 do
				local f = floorFrames[#floorFrames - i]
				if f then
					addFx("tumble", f, TOPPLE_SECONDS, { x = f.Position.X.Offset, y = f.Position.Y.Offset, side = if i % 2 == 0 then 1 else -1, i = i })
				end
			end
		end

		local function dip(frame: GuiObject)
			if not UI.reducedMotion() then
				frame.Position = UDim2.fromOffset(frame.Position.X.Offset, frame.Position.Y.Offset + AP)
				table.insert(fx, { kind = "dip", frame = frame, at = os.clock(), seconds = PRESS_SECONDS, data = { y = frame.Position.Y.Offset - AP } })
			end
		end

		-- The effect of one drop event, mine or my pal's.
		local function show(e: any, player: number)
			if e.kind == "none" then
				return
			end
			if e.kind ~= "topple" or not e.miss then
				owners[e.floors] = player
			end
			rebuild()
			local n = e.floors
			if e.kind == "perfect" then
				dust(n)
				starburst(n)
				Sfx.play("Point", 0.5, 1.2)
				shell:flash(COPY.perfect, P.Sun) -- (the flash draws it in capitals)
				shell:score(1, pointAt(n), 0, 1, { big = true })
			elseif e.kind == "land" then
				dust(n)
				chop(e, n)
				Sfx.play("BrickPop", 0.5, 0.9)
				shell:score(1, pointAt(n), 0, 1)
			elseif e.kind == "topple" then
				if not e.miss then
					chop(e, n)
					shell:score(1, pointAt(n), 0, 1)
				end
				Sfx.play("Stun", 0.35, 1.2) -- a soft power-down: no crash
				topple()
			end
			if e.kind ~= "topple" and e.floors > 0 and e.floors % 10 == 0 then
				Sfx.play("LevelUp", 0.5, 1.3) -- another ticket toward the pay
			end
			if player == you then
				dip(padFace)
			end
		end

		-- Input -----------------------------------------------------------------------------------------------------------------
		local function tryDrop()
			if not state or not alive or state.done then
				return
			end
			local tick = math.floor((workspace:GetServerTimeNow() - startAt) * C.TickRate)
			if tick < 0 then
				return
			end
			if Sim.turn(state) ~= you then
				dip(padFace) -- your pal's turn: the pad dips and nothing else happens (no buzzer)
				return
			end
			local e = Sim.drop(state, you, tick)
			if e.kind == "none" then
				return
			end
			ctx.send({ tick = tick })
			show(e, you)
		end
		field.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				tryDrop()
			end
		end)
		local keyConn = UserInputService.InputBegan:Connect(function(input, processed)
			if not processed and (input.KeyCode == Enum.KeyCode.Z or input.KeyCode == Enum.KeyCode.E) then
				tryDrop()
			end
		end)

		-- Drawing ---------------------------------------------------------------------------------------------------------------
		local function renderHud(now: number)
			local turn = Sim.turn(state)
			local blinkOff = TowerStackLayout.blinking(state.gauge) and not UI.reducedMotion() and math.floor(now * 4) % 2 == 1 -- 2 Hz, under the flash limit
			if shown.floors ~= state.floors then
				shown.floors = state.floors
				shell:setStat("score", state.floors)
				local lit = if state.floors > 0 and state.floors % PIPS == 0 then PIPS else state.floors % PIPS
				if TowerStackLayout.nextTicketIn(state.floors) == nil then
					lit = 0 -- the ticket maximum is reached: the goal line is hidden
				end
				for i, pip in pips do
					pip.BackgroundColor3 = if i <= lit then P.Sun else P.Plum
					pip.Visible = TowerStackLayout.nextTicketIn(state.floors) ~= nil
				end
			end
			if shown.gauge ~= state.gauge or shown.blink ~= blinkOff then
				shown.gauge, shown.blink = state.gauge, blinkOff
				for i, seg in segs do
					local zone = TowerStackLayout.zoneOf(i)
					seg.BackgroundColor3 = if i <= state.gauge and not (blinkOff and zone == "Magenta") then ZONE_COLOUR[zone] else P.Plum
				end
			end
			if shown.turn ~= turn or shown.blink ~= blinkOff or shown.done ~= state.done then
				shown.turn, shown.done = turn, state.done
				local mine = turn == you
				local colour = if mine then P.Orange else P.Cyan
				for i, bulb in bulbs do
					local off = blinkOff and i > L.ring.count - 3 and TowerStackLayout.blinking(state.gauge)
					bulb.BackgroundColor3 = if state.done or off
						then P.Plum
						elseif TowerStackLayout.blinking(state.gauge) and i > L.ring.count - 3 then P.Pink
						else colour
				end
				pointers[1].Visible, pointers[2].Visible = mine and not state.done, (not mine) and not state.done
				padFace.BackgroundColor3 = if mine then P.Sun else P.Plum
				padWord.set(string.upper(if mine then COPY.drop else COPY.wait))
				padWord.front.TextColor3 = if mine then P.Void else P.Paper
				padArrow.Visible, padDots.Visible = mine, not mine
				blockEdge.BackgroundColor3 = colour
			end
		end

		local function renderBlock(tick: number)
			local x = if state.done then nil else Sim.blockX(state, tick)
			block.Visible, blockEdge.Visible = x ~= nil, x ~= nil
			for _, d in guideDots do
				d.Visible = x ~= nil
			end
			if not x then
				return
			end
			local width = state.top.w
			local pw = math.max(1, math.floor(width * L.area.unit + 0.5))
			local topRow = math.min(state.floors, L.rows)
			local by = L.baseY - topRow * L.floorH - 3 * L.floorH
			local cx = TowerStackLayout.xToPx(L, x)
			local bx = math.floor(cx - pw / 2 + 0.5)
			block.Position, block.Size = UDim2.fromOffset(bx, by), UDim2.fromOffset(pw, L.floorH)
			blockEdge.Position, blockEdge.Size = UDim2.fromOffset(bx, by), UDim2.fromOffset(pw, AP)
			-- the dotted landing guide: down from the block to the top of the tower
			local gx = math.floor(cx + 0.5)
			local y0, y1 = by + L.floorH + AP, L.baseY - topRow * L.floorH - AP
			for i, d in guideDots do
				d.Position = UDim2.fromOffset(gx, y0 + math.floor((y1 - y0) * (i - 1) / #guideDots / AP) * AP)
			end
		end

		local function renderFx(now: number)
			local i = 1
			while i <= #fx do
				local f = fx[i]
				local age = now - f.at
				if not f.frame.Parent then
					table.remove(fx, i)
				elseif age >= f.seconds then
					if f.kind == "dip" then
						f.frame.Position = UDim2.fromOffset(f.frame.Position.X.Offset, f.data.y)
					elseif f.kind == "chop" or f.kind == "dust" or f.kind == "star" then
						f.frame:Destroy()
					end
					table.remove(fx, i)
				else
					local step = math.floor(age / f.seconds * 6) -- 6 steps, never a smooth slide
					if f.kind == "chop" and not UI.reducedMotion() then
						f.frame.Position = UDim2.fromOffset(f.data.x + f.data.side * step * AP, f.data.y + step * L.floorH // 2)
					elseif f.kind == "tumble" and not UI.reducedMotion() then
						f.frame.Position = UDim2.fromOffset(f.data.x + f.data.side * step * 2 * AP, f.data.y + step * AP * (1 + f.data.i))
					end
					i += 1
				end
			end
			if state.toppled and UI.reducedMotion() then
				for _, f in floorFrames do
					f.Visible = false -- reduced motion: the blocks vanish
				end
			end
		end

		local conn = RunService.RenderStepped:Connect(function()
			if not state then
				return
			end
			local now = os.clock()
			local tick = (workspace:GetServerTimeNow() - startAt) * C.TickRate
			renderHud(now)
			renderBlock(tick)
			renderFx(now)
		end)

		shell:setStat("score", 0)
		local device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"

		return {
			onState = function(data: any)
				if data.startAt and not state then
					solo = data.solo == true
					state = Sim.new(seed, solo)
					startAt = data.startAt
					if solo then
						heads[2].Visible = false -- practice: no pal, and every turn is mine
					end
					rebuild()
					-- the intro card counts 3, 2, 1, Go over the server's IntroSeconds
					shell:intro({ device = device })
				elseif data.ev and state and data.ev.player == pal then
					show(Sim.drop(state, pal, data.ev.tick), pal)
				end
			end,
			destroy = function()
				alive = false
				conn:Disconnect()
				keyConn:Disconnect()
			end,
		}
	end,
}
