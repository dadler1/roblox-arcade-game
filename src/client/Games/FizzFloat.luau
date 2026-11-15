--!nonstrict
-- Fizz Float on the retro arcade shell (R-0027, FF-1): shake a soda can, pop off in a bubble that holds your head, hold to float,
-- steer, and land on a snack plate. The field is pixel art on one grid (one art pixel, AP, is 3 px on a phone and 6 px on a tablet);
-- every sprite is drawn in code from DrawnSprites (sheet `rfizz`), so nothing is uploaded and nothing is smooth.
--
-- The run is simulated here with Shared.Sim.FizzFloat in fixed ticks. Every change to the held buttons is reported to the server as
-- { tick, bits } (1 shake/hold, 2 left, 4 right), and the server replays them from the match seed to decide the score it pays for.
-- PRESENTATION ONLY: the sim steps, the reports and the tick each input is tagged with are the replay contract
-- (tests/specs/replaycontract.spec); every juice call below reads the sim's events and state after a step and never moves one.
--
-- Controls: Space, W or Up (or the SHAKE key, or touching the field) shakes and holds; A/D or the arrows (or the STEER key: its left
-- half is left, its right half is right) steer; X leaves, pressed twice like the Leave key.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.FizzFloat)
local ArcadePalette = require(Shared.ArcadePalette)
local GameCopy = require(Shared.GameCopy)
local LeaveConfirm = require(Shared.LeaveConfirm)
local GameArt = require(script.Parent.Parent.GameArt)
local GameFx = require(script.Parent.Parent.GameFx)
local GameHud = require(script.Parent.Parent.GameHud)
local Sfx = require(script.Parent.Parent.Sfx)
local UI = require(script.Parent.Parent.UI)

local C = Config.FizzFloat
local P = ArcadePalette
local SHEET = "rfizz"
local COPY = GameCopy.fizzFloat
local SEND_EVERY = 0.25 -- seconds between reports of the held buttons
local HEAD = 10 -- art pixels across the head
local SEGMENTS = 10 -- segments of the tube
local TIER = { [5] = "C", [10] = "G", [20] = "Y", [30] = "O", [50] = "P" } -- plate value -> palette letter of its rim
local TIER_COLOR = { [5] = P.Cyan, [10] = P.Lime, [20] = P.Sun, [30] = P.Orange, [50] = P.Pink }
local SNACKS = { "fries", "cup", "burger", "cup", "fries", "burger" } -- one per plate, left to right
local BAND = 36 -- px at the top of the field for the rack and the tube

-- The best score of this session, shown in the bottom tab.
local bestPoints = 0

return {
	mount = function(shell: any, ctx: any)
		local fieldW, fieldH = shell.layout.field.w, shell.layout.field.h
		local AP = 3 * math.max(1, math.floor(fieldW / C.WorldW)) -- px per art pixel: 3 on a phone, 6 on a tablet
		local function snap(v: number): number
			return math.floor(v / AP + 0.5) * AP
		end
		local function px(x: number): number -- world x to field px, on the grid
			return snap(x * fieldW / C.WorldW)
		end
		local function py(y: number): number
			return snap(y * fieldH / C.WorldH)
		end

		if not ctx.seed then
			warn("[FizzFloat] the match start carried no seed: the client builds the seed-1 board, as the server does")
		end
		local seed = ctx.seed or 1
		local state: any = nil -- the Sim state, once the server's startAt arrived
		local startAt = 0
		local alive = true
		local sendAcc = 0

		-- Stage ---------------------------------------------------------------------------------------------------------
		local field = UI.make("Frame", {
			Name = "Field",
			BackgroundColor3 = P.Night,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Active = true,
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
		local groundPx = py(C.GroundY)
		-- far layer: the jar wall (a plum band with shelf lines) and a neon rule above the counter
		rect("JarWall", 0, BAND, fieldW, groundPx - BAND, P.Plum, 1)
		for i = 0, 2 do
			rect("Shelf", 0, snap(BAND + (groundPx - BAND) * (i + 1) / 4), fieldW, AP, P.Night, 2)
		end
		rect("NeonRule", 0, groundPx - AP * 3, fieldW, AP, P.Pink, 2)
		-- near layer: the wooden counter with a lit edge and plank seams
		rect("Counter", 0, groundPx, fieldW, fieldH - groundPx, P.Brown, 3)
		rect("CounterEdge", 0, groundPx, fieldW, AP, P.Peach, 4)
		for i = 1, 7 do
			rect("Seam", snap(fieldW * i / 8), groundPx + AP, AP, fieldH - groundPx - AP, P.Void, 4)
		end
		-- the one idle motion: a twinkle that toggles a pixel colour every 5 s (stepped, 0.2 Hz)
		local twinkles = {}
		for i, at in { { 60, 45 }, { 210, 52 }, { 300, 40 }, { 405, 58 } } do
			twinkles[i] = rect("Twinkle", px(at[1]), py(at[2]), AP, AP, P.Paper, 2)
		end
		task.spawn(function()
			local on = true
			while alive do
				task.wait(5)
				if not alive then
					return
				end
				on = not on
				for _, t in twinkles do
					t.BackgroundColor3 = if on then P.Paper else P.Steel
				end
			end
		end)

		-- The board of this seed: plates with their snacks and value chips, jelly pads.
		local world = Sim.world(seed)
		local plates = {}
		for i, plate in world.plates do
			local rim = TIER[plate.v]
			local base = py(plate.y)
			local cx = px(plate.x)
			local top = base - AP * 4
			local holder = UI.make("Frame", {
				Name = "Plate" .. i,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(cx, top),
				Size = UDim2.fromOffset(0, 0),
				ZIndex = 5,
				Parent = field,
			})
			local plateSprite = GameArt.drawn(holder, SHEET, "plate", { ap = AP, remap = { ["~"] = rim }, Position = UDim2.fromOffset(-6 * AP, 0), ZIndex = 5 })
			local snackName = SNACKS[i]
			local snack = GameArt.drawn(holder, SHEET, snackName, { ap = AP, Position = UDim2.new(0, 0, 0, 0), ZIndex = 6 })
			local sw, sh = snack.Size.X.Offset, snack.Size.Y.Offset
			snack.Position = UDim2.fromOffset(-(math.floor(sw / AP / 2) * AP), -(sh - AP))
			-- the value chip: a solid plate with a rim in the tier colour, the number in the one text size
			local label = tostring(plate.v)
			local chipW, chipH = (6 * #label + 4) * AP, 12 * AP
			local chip = UI.make("Frame", {
				Name = "Chip",
				BackgroundColor3 = TIER_COLOR[plate.v], -- the rim: one art pixel of the tier colour round the dark plate
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(-snap(chipW / 2), -AP * 22),
				Size = UDim2.fromOffset(chipW, chipH),
				ZIndex = 6,
				Parent = holder,
			})
			rect("ChipFace", AP, AP, chipW - 2 * AP, chipH - 2 * AP, P.Void, 7, chip)
			local text = GameHud.text(chip, label, { x = 0, y = 0, w = chipW, h = chipH }, TIER_COLOR[plate.v], "Center")
			text.front.ZIndex, text.shadow.ZIndex = 9, 8
			plates[i] = { holder = holder, plate = plateSprite, snack = snack, tick = nil, chip = chip, text = text, top = top, cx = cx }
		end
		local pads = {}
		for i, pad in world.pads do
			local x, y = px(pad.x), groundPx
			local flat = GameArt.drawn(field, SHEET, "jelly", { ap = AP, Position = UDim2.fromOffset(x - 6 * AP, y - AP * 5), ZIndex = 5 })
			pads[i] = { flat = flat, squash = nil, x = x, y = y } -- the squashed look is built the first time it is needed
		end

		-- The can on the counter, the arc preview, the hero (head in its bubble), and a puff.
		local canX = px(C.StartX)
		local can = GameArt.drawn(field, SHEET, "can", { ap = AP, Position = UDim2.fromOffset(canX - snap(3.5 * AP), groundPx - AP * 10), ZIndex = 6 })
		local dots = {}
		for i = 1, 12 do
			dots[i] = rect("Dot", 0, 0, AP, AP, P.Paper, 6) -- one art pixel
			dots[i].Visible = false
		end
		local puff = nil -- the cloud is built the first time it is needed

		local hero = UI.make("Frame", {
			Name = "Hero",
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 1),
			Size = UDim2.fromOffset(HEAD * AP, HEAD * AP),
			Visible = false,
			ZIndex = 11, -- above the value chips (9) and the rack
			Parent = field,
		})
		local bubbleBig = GameArt.drawn(hero, SHEET, "bubble18", { ap = AP, Position = UDim2.fromOffset(-4 * AP, -4 * AP), ZIndex = 11 })
		local bubbleSmall = nil -- the small bubble (a jelly pad's) is built the first time it is needed
		-- inside the bubble only the player's head: the avatar headshot, or the mascot until it loads (or if it never does)
		local mascot = nil
		local function showMascot()
			if not mascot then
				mascot = GameArt.drawn(hero, SHEET, "mascot", { ap = AP, Position = UDim2.fromOffset(AP, AP), ZIndex = 12 })
			end
		end
		local headshot = UI.make("ImageLabel", {
			Name = "Headshot",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(HEAD * AP, HEAD * AP),
			ResampleMode = Enum.ResamplerMode.Pixelated,
			Visible = false,
			ZIndex = 12,
			Parent = hero,
		})
		task.spawn(function()
			local userId = shell.start.userIds and shell.start.userIds[shell.start.you]
			if not userId then
				showMascot()
				return
			end
			local ok, image = pcall(function()
				return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
			end)
			if ok and alive and type(image) == "string" and image ~= "" then
				headshot.Image = image
				headshot.Visible = true
				if mascot then
					mascot.Visible = false
				end
			elseif alive then
				showMascot()
			end
		end)

		-- Rack (launches) and tube (charge, then air), in the band at the top of the field ----------------------------------
		local slotW, slotH = 36, 27
		local slots = {}
		for i = 1, C.Launches do
			local x = AP * 2 + (i - 1) * (slotW + AP)
			local slot = rect("Slot" .. i, x, AP * 2, slotW, slotH, P.Void, 10)
			local empty = GameArt.drawn(slot, SHEET, "plateEmpty", { ap = AP, Position = UDim2.fromOffset(0, AP * 3), ZIndex = 11 })
			local value = GameHud.text(slot, "", { x = 0, y = 0, w = slotW, h = slotH }, P.Steel, "Center")
			value.front.ZIndex, value.shadow.ZIndex = 12, 11
			slots[i] = { frame = slot, empty = empty, value = value }
		end
		local segW, segGap = AP * 3, AP
		local tubeW = SEGMENTS * (segW + segGap)
		local tubeX = fieldW - tubeW - AP * 2
		local segs = {}
		for i = 1, SEGMENTS do
			segs[i] = rect("Seg" .. i, tubeX + (i - 1) * (segW + segGap), AP * 4, segW, AP * 5, P.Plum, 10)
		end
		local tubeIcon = GameArt.drawn(field, SHEET, "can", { ap = AP, Position = UDim2.fromOffset(tubeX - 9 * AP, AP * 1), ZIndex = 10 })
		local tubeBubble = nil -- built the first time the bubble is on

		-- Presentation helpers -----------------------------------------------------------------------------------------------
		local function panelAt(x: number, y: number): Vector2
			return Vector2.new(px(x), py(y))
		end
		local function showPuff(x: number, y: number)
			if not puff then
				puff = GameArt.drawn(field, SHEET, "cloud", { ap = AP, ZIndex = 13 })
			end
			local mine = puff
			mine.Position = UDim2.fromOffset(px(x) - 5 * AP, py(y) - AP * 6)
			mine.Visible = true
			task.delay(0.6, function()
				if alive then
					mine.Visible = false
				end
			end)
		end
		local canHome = can.Position
		local wiggling = false
		local function wiggle(frame: GuiObject)
			if UI.reducedMotion() or wiggling then
				return
			end
			wiggling = true
			local at = canHome
			frame.Position = at + UDim2.fromOffset(AP, 0)
			task.delay(0.06, function()
				if alive and frame.Parent then
					frame.Position = at - UDim2.fromOffset(AP, 0)
				end
			end)
			task.delay(0.12, function()
				wiggling = false
				if alive and frame.Parent then
					frame.Position = at
				end
			end)
		end

		-- Input -----------------------------------------------------------------------------------------------------------------
		-- Held sources: keys, the two pads and the field itself. The shake key also latches a press, so a tap shorter than one tick
		-- still reaches the sim as one rising edge.
		local flushNow = function() end -- set once the reporting below exists
		local held = { action = 0, left = 0, right = 0 } -- how many sources hold each
		local latch = false
		local keyDown: { [Enum.KeyCode]: string } = {}
		local pointer: { [InputObject]: string } = {}
		local function press(name: string, down: boolean)
			held[name] += if down then 1 else -1
			if held[name] < 0 then
				held[name] = 0
			end
			if name == "action" and down then
				latch = true
			end
		end
		local function currentBits(): number
			local bits = 0
			if held.action > 0 or latch then
				bits += Sim.ACTION
			end
			if held.left > 0 then
				bits += Sim.LEFT
			end
			if held.right > 0 then
				bits += Sim.RIGHT
			end
			return bits
		end

		local KEYS = {
			[Enum.KeyCode.Space] = "action",
			[Enum.KeyCode.W] = "action",
			[Enum.KeyCode.Up] = "action",
			[Enum.KeyCode.ButtonA] = "action",
			[Enum.KeyCode.A] = "left",
			[Enum.KeyCode.Left] = "left",
			[Enum.KeyCode.DPadLeft] = "left",
			[Enum.KeyCode.D] = "right",
			[Enum.KeyCode.Right] = "right",
			[Enum.KeyCode.DPadRight] = "right",
		}
		local keyList = { Enum.KeyCode.X }
		for k in KEYS do
			table.insert(keyList, k)
		end
		-- X leaves, in two presses like the Leave key; the shake key never does.
		local leaveConfirm = LeaveConfirm.new(Config.GameShell.ConfirmSeconds, Config.GameShell.ConfirmGuard)
		local leaving = false
		ContextActionService:BindActionAtPriority("FizzFloatKeys", function(_, inputState, input)
			if input.KeyCode == Enum.KeyCode.X then
				if inputState == Enum.UserInputState.Begin and not leaving then
					local result = leaveConfirm:press(os.clock())
					if result == "armed" then
						GameFx.word(
							shell.panel,
							GameCopy.shell.sure,
							Vector2.new(shell.layout.screen.x + shell.layout.screen.w / 2, shell.layout.screen.y + Config.ArcadeHud.Bar + Config.ArcadeHud.Gap),
							P.Red,
							Config.GameShell.ConfirmSeconds
						)
					elseif result == "fire" then
						leaving = true
						flushNow() -- the last changes to the held buttons go first, so the server replays what the screen showed
						ctx.send({ forfeit = true })
					end
				end
				return Enum.ContextActionResult.Sink
			end
			local name = KEYS[input.KeyCode]
			if name and inputState ~= Enum.UserInputState.Change then
				local down = inputState == Enum.UserInputState.Begin
				if down ~= (keyDown[input.KeyCode] ~= nil) then
					if down then
						keyDown[input.KeyCode] = name
					else
						keyDown[input.KeyCode] = nil
					end
					press(name, down)
				end
			end
			return Enum.ContextActionResult.Sink
		end, false, Enum.ContextActionPriority.High.Value, table.unpack(keyList))

		local conns: { RBXScriptConnection } = {}
		local function isPress(input: InputObject): boolean
			return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
		end
		-- The SHAKE key (right): held while a finger or the mouse is down on it.
		if shell.pads.R then
			table.insert(
				conns,
				shell.pads.R.hit.InputBegan:Connect(function(input)
					if isPress(input) and not pointer[input] then
						pointer[input] = "action"
						press("action", true)
					end
				end)
			)
		end
		-- The STEER key (left): the half of the key the finger is on says which way; sliding across swaps sides.
		local steerSide: { [InputObject]: string } = {}
		local function steerHalf(input: InputObject): string
			local pad = shell.pads.L.hit
			return if input.Position.X < pad.AbsolutePosition.X + pad.AbsoluteSize.X / 2 then "left" else "right"
		end
		if shell.pads.L then
			table.insert(
				conns,
				shell.pads.L.hit.InputBegan:Connect(function(input)
					if isPress(input) and not steerSide[input] then
						local side = steerHalf(input)
						steerSide[input] = side
						press(side, true)
					end
				end)
			)
			table.insert(
				conns,
				UserInputService.InputChanged:Connect(function(input)
					local side = steerSide[input]
					if side and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
						local now = steerHalf(input)
						if now ~= side then
							press(side, false)
							press(now, true)
							steerSide[input] = now
						end
					end
				end)
			)
		end
		local function overPad(pos: Vector3): boolean
			for _, pad in shell.pads do
				local a, b = pad.hit.AbsolutePosition, pad.hit.AbsolutePosition + pad.hit.AbsoluteSize
				if pos.X >= a.X and pos.X <= b.X and pos.Y >= a.Y and pos.Y <= b.Y then
					return true
				end
			end
			return false
		end
		local function overLeave(pos: Vector3): boolean
			local hit = shell.leaveButton
			if not hit then
				return false
			end
			local a, b = hit.AbsolutePosition, hit.AbsolutePosition + hit.AbsoluteSize
			return pos.X >= a.X and pos.X <= b.X and pos.Y >= a.Y and pos.Y <= b.Y
		end
		-- Touching or clicking the field itself shakes and holds too.
		table.insert(
			conns,
			shell.panel.InputBegan:Connect(function(input)
				if pointer[input] or steerSide[input] or overPad(input.Position) or overLeave(input.Position) or not isPress(input) then
					return
				end
				pointer[input] = "action"
				press("action", true)
			end)
		)
		table.insert(
			conns,
			UserInputService.InputEnded:Connect(function(input)
				local name = pointer[input]
				if name then
					pointer[input] = nil
					press(name, false)
				end
				local side = steerSide[input]
				if side then
					steerSide[input] = nil
					press(side, false)
				end
			end)
		)

		-- Events: the sim says what happened; the screen answers with a pop, a burst and a named sound ------------------------
		local pending: { { number } } = {}
		local lastBits = 0
		local cappedShown = false
		local doneSent = false
		local shownScore = -1
		local resolved = {} -- launches whose result is on the rack

		local function stampSlot(launch: number, value: number)
			local slot = slots[launch]
			if not slot or resolved[launch] then
				return
			end
			resolved[launch] = true
			slot.empty.Visible = false
			local color = if value > 0 then TIER_COLOR[value] else P.Steel
			slot.value.set(tostring(value))
			slot.value.front.TextColor3 = color
		end

		local function onEvent(e: any, s: any)
			if e.kind == "tap" then
				Sfx.play("BrickPop", 0.5, 0.9 + 0.5 * e.power)
				wiggle(can)
			elseif e.kind == "capped" then
				if not cappedShown then
					cappedShown = true
					Sfx.play("PaddleHit", 0.2)
					shell:flash(COPY.topSpeed, P.Sun)
				end
			elseif e.kind == "launch" then
				cappedShown = false
				Sfx.play("BrickPop", 0.7, 0.8)
				shell:flash(COPY.pop, P.Pink)
				showPuff(e.x, e.y)
				can.Visible = false
			elseif e.kind == "pop" then
				Sfx.play("BrickPop", 0.5, 1.2)
				GameFx.burst(shell.panel, shell:_panelPoint(panelAt(e.x, e.y)))
			elseif e.kind == "bounce" then
				Sfx.play("WallBounce", 0.7, 0.6)
				shell:flash(COPY.boing, P.Violet)
				local pad = pads[e.pad]
				if pad then
					if not pad.squash then
						pad.squash =
							GameArt.drawn(field, SHEET, "jellySq", { ap = AP, Position = UDim2.fromOffset(pad.x - 7 * AP, pad.y - AP * 3), ZIndex = 5 })
					end
					pad.flat.Visible = false
					pad.squash.Visible = true
					task.delay(0.2, function()
						if alive then
							pad.flat.Visible = true
							pad.squash.Visible = false
						end
					end)
				end
			elseif e.kind == "plate" then
				local p = plates[e.plate]
				p.snack.Visible = false
				p.tick = GameArt.drawn(p.holder, SHEET, "tick", { ap = AP, Position = UDim2.fromOffset(-4 * AP, -AP * 8), ZIndex = 6 })
				p.text.front.TextColor3 = P.Steel
				shell:score(e.value, panelAt(e.x, e.y - 15), 0, 1)
				if e.value >= 50 then
					Sfx.play("LevelUp", 0.6)
				end
				stampSlot(s.launch, e.value)
			elseif e.kind == "fizz" then
				Sfx.play("BrickPop", 0.5, 0.6)
				shell:flash(COPY.puff, P.Steel)
				showPuff(e.x, e.y)
				stampSlot(s.launch, 0)
			elseif e.kind == "done" then
				local bonus = Sim.bonus(s)
				if bonus > 0 then
					Sfx.play("LevelUp", 0.7)
					shell:flash(COPY.fullTable, P.Sun)
				end
			end
		end

		local function flush(final: boolean)
			if #pending > 0 or final then
				local payload: any = { inputs = pending }
				if final then
					payload.done = true
				end
				ctx.send(payload)
				pending = {}
			end
		end

		flushNow = function()
			flush(false)
		end

		-- Drawing ---------------------------------------------------------------------------------------------------------------
		local shownTaps = -1
		local shownLit, shownFloating = -1, false
		local function render(s: any)
			-- the arc preview: dots along the flight this charge would give, until the can is launched
			local taps = if s.phase == "shake" then s.taps else 0
			if taps ~= shownTaps then
				shownTaps = taps
				if taps > 0 then
					local list = Sim.preview(s.power, seed, #dots)
					for i, dot in dots do
						local at = list[i]
						dot.Visible = at ~= nil
						if at then
							dot.Position = UDim2.fromOffset(px(at[1]) - AP, py(at[2]) - AP)
						end
					end
				else
					for _, dot in dots do
						dot.Visible = false
					end
				end
			end
			can.Visible = s.phase == "shake"
			-- the tube: charge in sun while shaking, air in cyan while floating
			local floating = s.phase == "flight"
			tubeIcon.Visible = not floating
			if floating and not tubeBubble then
				tubeBubble = GameArt.drawn(field, SHEET, "bubble10", { ap = AP, Position = UDim2.fromOffset(tubeX - 11 * AP, AP * 1), ZIndex = 10 })
			end
			if tubeBubble then
				tubeBubble.Visible = floating
			end
			local lit = if floating
				then math.ceil(s.air / C.BubbleSeconds * SEGMENTS - 1e-6)
				elseif s.phase == "shake" then math.floor(s.power * SEGMENTS + 1e-6)
				else 0
			if not s.bubble and floating then
				lit = 0
			end
			if lit ~= shownLit or floating ~= shownFloating then
				shownLit, shownFloating = lit, floating
				for i, seg in segs do
					seg.BackgroundColor3 = if i <= lit then (if floating then P.Cyan else P.Sun) else P.Plum
				end
			end
			-- the hero
			local showHero = s.phase == "flight" or s.phase == "score"
			hero.Visible = showHero
			if showHero then
				if not headshot.Visible then
					showMascot() -- the thumbnail has not come yet: the mascot stands in
				end
				hero.Position = UDim2.fromOffset(px(s.x), py(s.y))
				local small = s.air <= C.BounceBubbleSeconds and s.bounces > 0
				if small and not bubbleSmall then
					bubbleSmall = GameArt.drawn(hero, SHEET, "bubble12", { ap = AP, Position = UDim2.fromOffset(-AP, -AP), ZIndex = 11 })
				end
				bubbleBig.Visible = s.bubble and not small
				if bubbleSmall then
					bubbleSmall.Visible = s.bubble and small
				end
			end
			-- the plaque
			local total = s.points + (if s.done then Sim.bonus(s) else 0)
			if total ~= shownScore then
				shownScore = total
				bestPoints = math.max(bestPoints, total)
				shell:setStat("score", total)
				shell:setStat("best", bestPoints)
			end
		end

		local conn = RunService.RenderStepped:Connect(function(dt)
			local s = state
			if not s or doneSent then
				return
			end
			local t = workspace:GetServerTimeNow() - startAt
			if t < 0 then
				latch = false
				return
			end
			local target = math.min(math.floor(t * C.TickRate), Sim.MaxTicks)
			while s.tick < target and not s.done do
				local bits = currentBits()
				if bits ~= lastBits then
					lastBits = bits
					table.insert(pending, { s.tick + 1, bits })
				end
				for _, e in Sim.step(s, bits) do
					onEvent(e, s)
				end
				latch = false
			end
			render(s)
			sendAcc += dt
			if s.done and not doneSent then
				doneSent = true
				flush(true)
			elseif sendAcc >= SEND_EVERY then
				sendAcc = 0
				flush(false)
			end
		end)

		shell:setStat("score", 0)
		shell:setStat("best", bestPoints)
		local device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"

		return {
			onState = function(data: any)
				if data.startAt and not state then
					state = Sim.new(seed)
					startAt = data.startAt
					render(state)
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
				ContextActionService:UnbindAction("FizzFloatKeys")
			end,
		}
	end,
}
