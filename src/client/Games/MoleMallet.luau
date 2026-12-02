--!nonstrict
-- Mole Mallet on the retro arcade shell (R-0073): nine holes in a 3 x 3 grid; moles in hard hats rise from them, and you tap a hole to
-- boop the mole. A gold mole is 3 boops. A sleepy cat ends your combo when tapped (nothing is lost). The field is pixel art on one grid;
-- every sprite is drawn in code from DrawnSprites (sheet `rmole`), so nothing is uploaded and nothing is smooth. Gentle: a squeak, a
-- dizzy star, and the mole pops back down. No hit sound, no buzzer, no red.
--
-- The round is played here with Shared.Sim.MoleMallet. Every tap is reported to the server as { t, hole } (t is round time in seconds,
-- to the millisecond), and the server replays the taps against the same schedule (made from the match seed) to decide the score it pays for.
-- PRESENTATION ONLY: the schedule, the taps and the time each is stamped with are the replay contract (tests/specs/replaycontract.spec);
-- every juice call below reads the sim's events after a tap and never moves one.
--
-- Controls: tap or click a hole, or press Q W E / A S D / Z X C (the same shape as the grid). The Leave key is the way out.

local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.MoleMallet)
local ArcadePalette = require(Shared.ArcadePalette)
local GameCopy = require(Shared.GameCopy)
local MoleMalletLayout = require(Shared.MoleMalletLayout)
local GameArt = require(script.Parent.Parent.GameArt)
local Sfx = require(script.Parent.Parent.Sfx)
local UI = require(script.Parent.Parent.UI)

local C = Config.MoleMallet
local P = ArcadePalette
local SHEET = "rmole"
local COPY = GameCopy.moleMallet
local SEND_EVERY = 0.25 -- seconds between reports of the taps
local MOLE_H, CAT_H = 12, 10 -- art pixels tall
local STEPS = 4 -- a riser rises and sinks in this many steps (stepped, never smooth)
local HIT_SECONDS = 0.35 -- a booped mole shows its dizzy stars this long, then sinks
local PRESS_SECONDS = 0.08

-- The best round of this session, shown in the bottom tab.
local bestScore = 0

local KEY_CODES = {
	Q = Enum.KeyCode.Q,
	W = Enum.KeyCode.W,
	E = Enum.KeyCode.E,
	A = Enum.KeyCode.A,
	S = Enum.KeyCode.S,
	D = Enum.KeyCode.D,
	Z = Enum.KeyCode.Z,
	X = Enum.KeyCode.X,
	C = Enum.KeyCode.C,
}

return {
	mount = function(shell: any, ctx: any)
		local fieldW, fieldH = shell.layout.field.w, shell.layout.field.h
		local L = MoleMalletLayout.compute(fieldW, fieldH)
		local AP = L.ap
		local cell = L.cell

		if not ctx.seed then
			warn("[MoleMallet] the match start carried no seed: the client builds the seed-1 schedule, as the server does")
		end
		local seed = ctx.seed or 1
		local state: any = nil -- the Sim state, once the server's startAt arrived
		local startAt = 0
		local alive = true
		local sendAcc = 0
		local doneSent = false
		local lastTapT = -math.huge
		local pending: { { number } } = {}

		-- Stage -------------------------------------------------------------------------------------------------------------
		local field = UI.make("Frame", {
			Name = "Field",
			BackgroundColor3 = P.Forest,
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

		-- The time bar: 15 segments of 3 s, lime, emptying from the right; the last seconds blink.
		local segs = {}
		local segGap = 3
		local segW = (L.bar.w - (C.Segments - 1) * segGap) // C.Segments
		for i = 1, C.Segments do
			segs[i] = rect("Seg" .. i, L.bar.x + (i - 1) * (segW + segGap), L.bar.y, segW, L.bar.h, P.Lime, 4)
		end
		-- The ticket pips: one for each boop towards the next ticket.
		local pips = {}
		for i = 1, L.pips.count do
			pips[i] = rect("Pip" .. i, L.pips.x + (i - 1) * (L.pips.size + L.pips.gap), L.pips.y, L.pips.size, L.pips.size, P.Plum, 4)
		end

		-- The holes. Each is a square cell (the whole cell is the tap target): the back of the hole, a clip window with the three riser
		-- sprites in it, and the lip of dirt in front. A riser slides up behind the lip, in steps.
		local baseY = (cell - (MOLE_H + 4) * AP) // 2 // AP * AP + MOLE_H * AP -- where the lip's top is, in the cell
		local holes = {}
		-- the props of a sprite: its art pixel, its layer and where it sits
		local function opts(z: number, props: { [string]: any }?): { [string]: any }
			local p: any = { ap = AP, ZIndex = z }
			if props then
				for k, v in props do
					p[k] = v
				end
			end
			return p
		end
		for h = 1, C.Holes do
			local hx, hy = MoleMalletLayout.holeAt(L, h)
			local frame = UI.make("Frame", {
				Name = "Hole" .. h,
				BackgroundTransparency = 1,
				Active = true,
				Position = UDim2.fromOffset(hx, hy),
				Size = UDim2.fromOffset(cell, cell),
				ZIndex = 5,
				Parent = field,
			})
			local content = UI.make("Frame", {
				Name = "Content",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1, 1),
				ZIndex = 5,
				Parent = frame,
			})
			local holeW = 22 * AP
			local hx0 = (cell - holeW) // 2
			GameArt.drawn(content, SHEET, "holeBack", opts(6, { Position = UDim2.fromOffset(hx0, baseY - 3 * AP) }))
			local window = UI.make("Frame", {
				Name = "Window",
				BackgroundTransparency = 1,
				ClipsDescendants = true,
				Position = UDim2.fromOffset(0, 0),
				Size = UDim2.fromOffset(cell, baseY),
				ZIndex = 7,
				Parent = content,
			})
			local riseAt = UDim2.fromOffset((cell - 14 * AP) // 2, baseY)
			local mole = GameArt.drawn(window, SHEET, "mole", opts(8, { Position = riseAt, Visible = false }))
			local gold = GameArt.drawn(window, SHEET, "goldMole", opts(8, { Position = riseAt, Visible = false }))
			local cat = GameArt.drawn(window, SHEET, "cat", opts(8, { Position = riseAt, Visible = false }))
			local dizzyA = GameArt.drawn(window, SHEET, "dizzyA", opts(9, { Position = UDim2.fromOffset((cell - 11 * AP) // 2, baseY) }))
			local dizzyB = GameArt.drawn(window, SHEET, "dizzyB", opts(9, { Position = UDim2.fromOffset((cell - 11 * AP) // 2, baseY) }))
			local zzz = GameArt.drawn(window, SHEET, "zzz", opts(9, { Position = UDim2.fromOffset((cell + 6 * AP) // 2, baseY) }))
			local spark = GameArt.drawn(window, SHEET, "star", opts(9, { Position = UDim2.fromOffset((cell + 8 * AP) // 2, baseY) }))
			for _, s in { dizzyA, dizzyB, zzz, spark } do
				s.Visible = false
			end
			GameArt.drawn(content, SHEET, "moundFront", opts(10, { Position = UDim2.fromOffset(hx0, baseY) }))
			holes[h] = {
				frame = frame,
				content = content,
				mole = mole,
				gold = gold,
				cat = cat,
				dizzyA = dizzyA,
				dizzyB = dizzyB,
				zzz = zzz,
				spark = spark,
				riser = nil, -- the index in the schedule shown now
				hitAt = nil,
				pressUntil = 0,
			}
		end

		-- The schedule of this seed, by hole, for drawing.
		local schedule = Sim.schedule(seed)
		local byHole = {}
		for h = 1, C.Holes do
			byHole[h] = {}
		end
		for i, r in schedule do
			table.insert(byHole[r.hole], i)
		end
		local hitAtOf: { [number]: number } = {} -- riser index -> round time it was tapped

		-- Presentation ---------------------------------------------------------------------------------------------------------
		local shownScore, shownLit, shownPips = -1, -1, -1

		local function renderHole(h: number, t: number)
			local hole = holes[h]
			-- the riser of this hole that is on screen at t: up (with its rise and sink), or the one still sinking
			local show, shownIndex = nil, nil
			for _, i in byHole[h] do
				local r = schedule[i]
				if t >= r.t and t <= r.t + r.up + C.RiseSeconds then
					show, shownIndex = r, i
					break
				end
			end
			for _, s in { hole.mole, hole.gold, hole.cat, hole.dizzyA, hole.dizzyB, hole.zzz, hole.spark } do
				s.Visible = false
			end
			if not show then
				return
			end
			local hitAt = hitAtOf[shownIndex]
			local sinkFrom = show.t + show.up
			if hitAt and show.kind ~= "cat" then
				sinkFrom = math.min(sinkFrom, hitAt + HIT_SECONDS)
			end
			local f = math.clamp((t - show.t) / C.RiseSeconds, 0, 1)
			if t > sinkFrom then
				f = math.min(f, 1 - math.clamp((t - sinkFrom) / C.RiseSeconds, 0, 1))
			end
			local step = math.ceil(f * STEPS - 1e-6)
			if step <= 0 then
				return
			end
			local tall = if show.kind == "cat" then CAT_H else MOLE_H
			local rise = math.floor(tall * AP * step / STEPS / AP) * AP
			local body = if show.kind == "cat" then hole.cat elseif show.kind == "gold" then hole.gold else hole.mole
			body.Visible = true
			body.Position = UDim2.fromOffset((cell - 14 * AP) // 2, baseY - rise)
			local top = baseY - rise
			if show.kind == "cat" and step == STEPS then
				hole.zzz.Visible = true
				hole.zzz.Position = UDim2.fromOffset((cell + 6 * AP) // 2, top - 5 * AP)
			elseif show.kind == "gold" and step == STEPS and (UI.reducedMotion() or math.floor(t * 4) % 2 == 0) then
				hole.spark.Visible = true
				hole.spark.Position = UDim2.fromOffset((cell + 8 * AP) // 2, top - 3 * AP)
			end
			if hitAt and show.kind ~= "cat" and t - hitAt < HIT_SECONDS then
				local dizzy = if UI.reducedMotion() or math.floor(t * 10) % 2 == 0 then hole.dizzyA else hole.dizzyB
				dizzy.Visible = true
				dizzy.Position = UDim2.fromOffset((cell - 11 * AP) // 2, top - 4 * AP)
			end
		end

		local function press(h: number)
			local hole = holes[h]
			if UI.reducedMotion() then
				return
			end
			hole.content.Position = UDim2.fromOffset(0, AP)
			task.delay(PRESS_SECONDS, function()
				if alive and hole.content.Parent then
					hole.content.Position = UDim2.fromOffset(0, 0)
				end
			end)
		end

		local function pointOf(h: number): Vector2
			local hx, hy = MoleMalletLayout.holeAt(L, h)
			return shell:_panelPoint(Vector2.new(hx + cell / 2, hy + baseY - 6 * AP))
		end

		local function onTap(h: number, t: number)
			local s = state
			local e = Sim.tap(s, t, h)
			press(h)
			local at = pointOf(h)
			if e.kind == "miss" then
				Sfx.play("BrickPop", 0.25, 0.9) -- the tap itself: soft, no penalty
			elseif e.kind == "cat" then
				hitAtOf[e.index] = t
				Sfx.play("WallBounce", 0.3, 0.5) -- CatPurr: a soft low bump
				-- the combo goes back to nothing without the "break" buzzer: the shell's streak count is reset first
				shell.streakCount = 0
				shell:streak(0)
			else
				hitAtOf[e.index] = t
				if e.kind == "gold" then
					Sfx.play("Point", 0.5, 1.3) -- MoleGold: a bright coin squeak
					shell:flash(COPY.goldFlash, P.Sun)
				else
					Sfx.play("BrickPop", 0.5, 1.8) -- MoleSqueak: a pop played high
				end
				shell:score(e.points, at, 0, 1, { big = e.kind == "gold" })
				shell:streak(e.combo)
			end
		end

		local function tryTap(h: number)
			local s = state
			if not s or doneSent then
				return
			end
			local t = math.floor((workspace:GetServerTimeNow() - startAt) * 1000 + 0.5) / 1000
			-- the server counts only taps inside the round and at least MinTapGap after the last one: so does this screen
			if t < 0 or t > C.RoundSeconds or t < lastTapT + C.MinTapGap then
				return
			end
			if #pending + s.taps >= C.MaxTaps then
				return
			end
			lastTapT = t
			table.insert(pending, { t, h })
			onTap(h, t)
		end

		-- Input -----------------------------------------------------------------------------------------------------------------
		local conns: { RBXScriptConnection } = {}
		local function isPress(input: InputObject): boolean
			return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		end
		for h = 1, C.Holes do
			table.insert(
				conns,
				holes[h].frame.InputBegan:Connect(function(input)
					if isPress(input) then
						tryTap(h)
					end
				end)
			)
		end
		local keyHole: { [Enum.KeyCode]: number } = {}
		local keyList = {}
		for h, name in MoleMalletLayout.KeyNames do
			keyHole[KEY_CODES[name]] = h
			table.insert(keyList, KEY_CODES[name])
		end
		ContextActionService:BindActionAtPriority("MoleMalletKeys", function(_, inputState, input)
			local h = keyHole[input.KeyCode]
			if h and inputState == Enum.UserInputState.Begin then
				tryTap(h)
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, table.unpack(keyList))

		-- Reporting ---------------------------------------------------------------------------------------------------------------
		local function flush(final: boolean)
			if #pending > 0 or final then
				local payload: any = { taps = pending }
				if final then
					payload.done = true
				end
				ctx.send(payload)
				pending = {}
			end
		end

		-- Drawing ---------------------------------------------------------------------------------------------------------------
		local function renderHud(s: any, t: number)
			local left = math.max(0, C.RoundSeconds - t)
			local lit = MoleMalletLayout.segmentsLit(left, C.RoundSeconds, C.Segments)
			local blinkOff = left <= C.LastSeconds and not UI.reducedMotion() and math.floor(t * 4) % 2 == 1 -- 2 Hz, under the flash limit
			if lit ~= shownLit or left <= C.LastSeconds then
				shownLit = lit
				for i, seg in segs do
					seg.BackgroundColor3 = if i <= lit and not (blinkOff and i == lit) then P.Lime else P.Plum
				end
			end
			if s.score ~= shownScore then
				shownScore = s.score
				bestScore = math.max(bestScore, s.score)
				shell:setStat("score", s.score)
				shell:setStat("best", bestScore)
				local litPips = MoleMalletLayout.pipsLit(s.score)
				if litPips ~= shownPips then
					shownPips = litPips
					for i, pip in pips do
						pip.BackgroundColor3 = if i <= litPips then P.Sun else P.Plum
					end
				end
			end
		end

		local conn = RunService.RenderStepped:Connect(function(dt)
			local s = state
			if not s then
				return
			end
			local t = workspace:GetServerTimeNow() - startAt
			if t < 0 then
				return
			end
			for h = 1, C.Holes do
				renderHole(h, t)
			end
			renderHud(s, math.min(t, C.RoundSeconds))
			sendAcc += dt
			if t >= C.RoundSeconds and not doneSent then
				doneSent = true
				flush(true)
			elseif sendAcc >= SEND_EVERY then
				sendAcc = 0
				flush(false)
			end
		end)

		shell:setStat("score", 0)
		shell:setStat("best", bestScore)
		local UserInputService = game:GetService("UserInputService")
		local device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"

		return {
			onState = function(data: any)
				if data.startAt and not state then
					state = Sim.new(seed)
					startAt = data.startAt
					-- the intro card counts 3, 2, 1, Go over the server's IntroSeconds
					shell:intro({ device = device })
				end
			end,
			destroy = function()
				alive = false
				conn:Disconnect()
				for _, c in conns do
					c:Disconnect()
				end
				ContextActionService:UnbindAction("MoleMalletKeys")
			end,
		}
	end,
}
