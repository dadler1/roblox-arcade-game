--!nonstrict
-- The shell of the three board games (Checkers, Four in a Row, Mancala; card ui-board-games-arcade-family, R-0040; mockup
-- docs/ui/ui-board-games-arcade-family.html). A board game is a TABLE, not a cabinet: a wooden rim (stepped, 6 px, Brown and Peach)
-- round a Night felt, the board lit in the middle as the one bright thing, the arcade's keys, square turn ring and one text size, and
-- calm props (a seed dish, dice) on Mancala and Four in a Row, and Checkers' captured tally. There is no name-and-portrait box and no face in the ring
-- (Daniel, 2026-11-07): the opponent's name is plain text, your own is never shown. Geometry is the pure shared/TableLayout (tablets
-- are notched round the engine's thumbstick and jump zones); the art is client/TableArt, drawn in code. GameShell.new hands the three
-- board games to this file.
--
-- The games' API is the one GameShell had: body (the board's rectangle), layout.by.Play, setTurn, setFooter, setStatus, destroy; Checkers'
-- Done is `doneKey(onTap)` and returns { set(enabled) }.

local RunService = game:GetService("RunService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local ArcadeLayout = require(game.ReplicatedStorage.Shared.ArcadeLayout)
local ArcadePalette = require(game.ReplicatedStorage.Shared.ArcadePalette)
local GameCopy = require(game.ReplicatedStorage.Shared.GameCopy)
local GameFxRules = require(game.ReplicatedStorage.Shared.GameFxRules)
local IntroRun = require(game.ReplicatedStorage.Shared.IntroRun)
local LeaveConfirm = require(game.ReplicatedStorage.Shared.LeaveConfirm)
local TableLayout = require(game.ReplicatedStorage.Shared.TableLayout)
local GameFx = require(script.Parent.GameFx)
local GameHud = require(script.Parent.GameHud)
local GameStage = require(script.Parent.GameStage)
local Sfx = require(script.Parent.Sfx)
local TableArt = require(script.Parent.TableArt)
local UI = require(script.Parent.UI)

local TableShell = {}
TableShell.__index = TableShell

local P = ArcadePalette
local H = Config.ArcadeHud
local T = H.Table

-- Layers of the panel (siblings draw by ZIndex): the scenery, the board, its bevel, then every key and word.
local Z = { scenery = 1, felt = 4, body = 10, bevel = 11, strip = 12, art = 13, text = 14, hit = 20, chip = 5 }

local FELT_STRIPE = P.mix("Night", "Plum", 0.14)

-- A word in the arcade font at the one size: front and its hard shadow, both on layer `z`.
local function word(parent: Instance, text: string, rect: any, color: Color3, align: string, z: number, top: boolean?)
	local t = GameHud.text(parent, text, rect, color, align, true)
	t.front.ZIndex, t.shadow.ZIndex = z + 1, z
	if top then
		t.front.TextYAlignment = Enum.TextYAlignment.Top
		t.shadow.TextYAlignment = Enum.TextYAlignment.Top
	end
	return t
end

function TableShell.new(parent: Instance, start: any, onForfeit: () -> ())
	local self = setmetatable({}, TableShell)
	self.start = start
	self.turn = nil :: number?
	self.deadline = nil :: number?
	self.chain = false
	self.hint = GameCopy.table.hints[start.gameType] or ""
	self.opponent = if #start.names == 2 then start.names[3 - start.you] else nil

	-- the design is as tall as the screen is (ArcadeLayout.designFor), like the arcade's stage
	local size = (parent :: any).AbsoluteSize
	local design = ArcadeLayout.designFor(size.X, size.Y)
	local stageParts = GameStage.make(parent :: any, { backdrop = true, design = ArcadeLayout.stageFor(design) })
	self.stageParts = stageParts
	self.stage = stageParts.stage
	local safe = design
	self.safe = safe
	-- the stage is scaled to fit the screen: the Leave hit grows so it is still 44 px on the glass (TableLayout, ArcadeLayout.hitSize)
	local fit = stageParts.stage:FindFirstChildOfClass("UIScale")
	local L = TableLayout.compute(start.gameType, safe, if fit then fit.Scale else 1)
	self.tableLayout = L
	local board = L.board
	-- what the games read: the board's rectangle is their Play area (the field the game draws into)
	self.layout = { by = { Play = board }, play = board, board = board, field = board, screen = { x = 0, y = 0, w = safe.w, h = safe.h }, table = L }

	local panel = UI.make("Frame", {
		Name = "GamePanel",
		BackgroundColor3 = P.Void,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Active = true, -- taps stop here and never reach the world behind
		Position = UDim2.fromOffset(ArcadeLayout.FrameMargin, ArcadeLayout.FrameMargin),
		Size = UDim2.fromOffset(safe.w, safe.h),
		ZIndex = 1,
		Parent = self.stage,
	})
	self.panel = panel
	local backdrop = parent:FindFirstChild("Backdrop") -- GameStage's ink fill behind the stage on a phone or portrait screen
	if backdrop then
		backdrop:SetAttribute("IntendedOverlap", "ink fill behind the stage")
	end

	local tally = TableLayout.tally(L)
	self:_scenery(L)
	if tally then
		self.tally = TableArt.tally(panel, tally, start.you, GameCopy.table.taken, Z.art)
	end

	-- the board's field: the game draws into this
	local body = UI.make("Frame", {
		Name = "Play",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(board.x, board.y),
		Size = UDim2.fromOffset(board.w, board.h),
		ZIndex = Z.body,
		Parent = panel,
	})
	body:SetAttribute("LayoutRegion", "Play")
	body:SetAttribute("IntendedOverlap", "game art inside the field: tiles, pits, holes and pieces are layered by design")
	body:SetAttribute("IntendedScope", "inside")
	self.body = body

	-- the board's bevel: a lit top and left edge and a shaded bottom and right edge over the field (drawn in code)
	local bv = if board.w >= T.BevelBigFrom then T.BevelBig else T.BevelSmall
	local bevel = UI.make("Frame", {
		Name = "BoardBevel",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Active = false,
		Position = UDim2.fromOffset(board.x, board.y),
		Size = UDim2.fromOffset(board.w, board.h),
		ZIndex = Z.bevel,
		Parent = panel,
	})
	bevel:SetAttribute("IntendedOverlap", "the board's bevel lies over its edge")
	TableArt.box(bevel, 0, 0, board.w, bv, P.Paper, 1, "BevelTop", 0.65)
	TableArt.box(bevel, 0, 0, bv, board.h, P.Paper, 1, "BevelLeft", 0.75)
	TableArt.box(bevel, 0, board.h - bv, board.w, bv, P.Void, 1, "BevelBottom", 0.5)
	TableArt.box(bevel, board.w - bv, 0, bv, board.h, P.Void, 1, "BevelRight", 0.5)

	-- the top strip of an upright table and the game's plaque
	if L.strip then
		local strip = TableArt.strip(panel, L.strip, Z.strip)
		strip:SetAttribute("IntendedOverlap", "the top strip: the opponent's name and Leave sit on it")
	end
	if L.by.Plaque and not (tally and tally.plaque) then
		TableArt.plaque(panel, L.by.Plaque, string.upper(start.gameName or ""), Z.art)
	end

	-- the turn ring, the words and the keys
	self.ring = TableArt.ring(panel, L.by.Ring.x, L.by.Ring.y, Z.art)
	self.ring.set({ visible = false })
	self.words = {}
	for _, name in { "TurnText", "Vs", "LeaveWord", "Hint" } do
		local r = L.by[name]
		self.words[name] = word(
			panel,
			"",
			{ x = r.x, y = r.y, w = r.w, h = r.h },
			if name == "Hint" then P.mix("Steel", "Paper", 0.7) else P.Paper,
			r.align or "Left",
			Z.text,
			name ~= "LeaveWord" and name ~= "Vs"
		)
	end
	self.words.LeaveWord.set(GameCopy.table.leave)
	self:_leave(onForfeit)

	-- Where the Aura Tournament banner shrinks to while this game is open (client/Tournament finds it by name). An empty frame paints
	-- nothing; with no room (L.chip nil) it is zero-sized and the banner stays away until the game closes.
	local chip = L.chip
	UI.make("Frame", {
		Name = "TournamentChipSlot",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = chip ~= nil,
		Position = UDim2.fromOffset(if chip then chip.x else 0, if chip then chip.y else 0),
		Size = UDim2.fromOffset(if chip then chip.w else 0, if chip then chip.h else 0),
		ZIndex = Z.chip,
		Parent = panel,
	})

	self:_refresh()
	self.conn = RunService.RenderStepped:Connect(function()
		self:tick()
	end)
	return self
end

-- The table: the cafe floor (seen in the notches), the rim (Brown outside, Peach inside), the felt with calm stripes, the board's lip and
-- shadow and the props. All of it is scenery in layers behind the board and the keys, so it is marked intended.
function TableShell:_scenery(L)
	local safe = self.safe
	local scenery = UI.make("Frame", {
		Name = "TableScenery",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Size = UDim2.fromOffset(safe.w, safe.h),
		ZIndex = Z.scenery,
		Parent = self.panel,
	})
	scenery:SetAttribute("IntendedOverlap", "table scenery: the floor, rim, felt, lip and props are layers behind the board, the words and the keys")
	local box = TableArt.box

	-- Where the table is notched round the engine's touch controls, the corner is a recessed apron inside the same Brown and Peach
	-- rim, so the table reads as one whole rectangle (nothing is laid out there).
	if L.notch then
		for i, n in { L.notch.l, L.notch.r } do
			local side = if i == 1 then n.x else n.x + n.w - 3
			local inner = if i == 1 then n.x + 3 else n.x + n.w - 6
			box(scenery, n.x, n.y, n.w, n.h, P.mix("Night", "Void", 0.5), 1, "Floor")
			box(scenery, side, n.y, 3, n.h, P.Brown, 2, "Rim")
			box(scenery, inner, n.y, 3, n.h - 3, P.Peach, 3, "Rim")
			box(scenery, n.x, n.y + n.h - 3, n.w, 3, P.Brown, 4, "Rim")
			box(scenery, if i == 1 then n.x + 3 else n.x, n.y + n.h - 6, n.w - 3, 3, P.Peach, 3, "Rim")
		end
	end

	-- The rim, the felt, the board's lip and its shadow are cut round the board (TableLayout.scenery): the gui draws by absolute ZIndex
	-- (Global) and the games draw their board at layers 1 to 9, so a box spanning the board would paint over it whatever its layer (V1).
	local S = TableLayout.scenery(L)
	for _, layer in { { S.rim, P.Brown, 2 }, { S.peach, P.Peach, 3 } } do
		for _, r in layer[1] do
			box(scenery, r.x, r.y, r.w, r.h, layer[2], layer[3], "Rim")
		end
	end
	for _, r in S.felt do
		local felt = UI.make("Frame", {
			Name = "Felt",
			BackgroundColor3 = P.Night,
			BorderSizePixel = 0,
			ClipsDescendants = true,
			Position = UDim2.fromOffset(r.x, r.y),
			Size = UDim2.fromOffset(r.w, r.h),
			ZIndex = Z.felt,
			Parent = scenery,
		})
		-- low-contrast stripes on the odd 48 px columns of the table, so every piece of the felt shares one phase
		for k = math.floor(r.x / 48), math.ceil((r.x + r.w) / 48) do
			if k % 2 == 1 then
				box(felt, k * 48 - r.x, 0, 48, r.h, FELT_STRIPE, 1, "Stripe")
			end
		end
	end

	-- the board's shadow (Void) and lip (Peach): rings of strips round the board, on the felt and never over the rim or the board
	for _, r in S.shadow do
		box(scenery, r.x, r.y, r.w, r.h, P.Void, 6, "BoardShadow")
	end
	for _, r in S.lip do
		box(scenery, r.x, r.y, r.w, r.h, P.Peach, 7, "BoardLip")
	end

	-- the props: one pair of dice on Four in a Row, a seed dish and dice on Mancala, none on Checkers (its gap holds the tally)
	local kinds = ({ FourInRow = { "dice" }, Mancala = { "dish", "dice" } })[self.start.gameType] or {}
	local placed = 0
	for _, gap in L.free do
		local kind = kinds[placed + 1]
		if not kind then
			break
		end
		local ok = if kind == "dish" then TableArt.dish(scenery, gap, 8) or TableArt.dice(scenery, gap, 8) else TableArt.dice(scenery, gap, 8)
		if ok then
			placed += 1
		end
	end
end

-- Leave: a red key with a Peach lip and its word. The first tap presses it and shows "Sure?" for ConfirmSeconds; a second tap after the
-- guard forfeits.
function TableShell:_leave(onForfeit: () -> ())
	local cfg = Config.GameShell
	local L = self.tableLayout
	local confirm = LeaveConfirm.new(cfg.ConfirmSeconds, cfg.ConfirmGuard)
	local key = L.by.Leave
	local cap = TableArt.leaveKey(self.panel, key, Z.art)
	local hitRect = L.hitOf(key)
	local hit = UI.make("TextButton", {
		Name = "LeaveHit",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Position = UDim2.fromOffset(hitRect.x, hitRect.y),
		Size = UDim2.fromOffset(hitRect.w, hitRect.h),
		ZIndex = Z.hit,
		Parent = self.panel,
	})
	self.leaveCap = cap
	self.leaveButton = hit
	local held = false
	local token = 0
	local sure
	local function revert()
		held = false
		cap.press(false)
		if sure and sure:IsDescendantOf(game) then
			sure:Destroy()
		end
		sure = nil
	end
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			cap.press(true)
			Sfx.play("BrickPop")
		end
	end)
	hit.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			cap.press(held)
		end
	end)
	hit.Activated:Connect(function()
		local result = confirm:press(os.clock())
		if result == "armed" then
			token += 1
			local mine = token
			held = true
			cap.press(true)
			local b = L.board
			sure = GameFx.word(self.panel, GameCopy.shell.sure, Vector2.new(b.x + b.w / 2, b.y + H.Gap), P.Red, cfg.ConfirmSeconds)
			task.delay(cfg.ConfirmSeconds, function()
				if token == mine and cap.face:IsDescendantOf(game) then
					revert()
				end
			end)
		elseif result == "fire" then
			token += 1
			revert()
			hit.Active = false -- the match is ending: no further taps
			onForfeit()
		end
	end)
end

-- Checkers' Done: the glossy green pad. `onTap` runs on a tap; `set(enabled)` lights it while a jump can end and dims it otherwise
-- (a dim pad takes no taps). nil for a game without Done.
function TableShell:doneKey(onTap: () -> ()): { set: (boolean) -> () }?
	local L = self.tableLayout
	local rect = L.by.Done
	if not rect then
		return nil
	end
	local cap = TableArt.donePad(self.panel, rect, GameCopy.table.done, Z.art)
	local hit = UI.make("TextButton", {
		Name = "DoneHit",
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		Position = UDim2.fromOffset(rect.x, rect.y),
		Size = UDim2.fromOffset(rect.w, rect.h),
		ZIndex = Z.hit,
		Parent = self.panel,
	})
	local enabled = false
	hit.InputBegan:Connect(function(input)
		if enabled and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			cap.press(true)
			Sfx.play("BrickPop")
		end
	end)
	hit.InputEnded:Connect(function()
		cap.press(false)
	end)
	hit.Activated:Connect(function()
		if enabled then
			onTap()
		end
	end)
	local pad = {}
	function pad.set(on: boolean)
		enabled = on
		hit.Active = on
		cap.set(on)
		if not on then
			cap.press(false)
		end
	end
	pad.set(false)
	self.donePad = pad
	return pad
end

-- Checkers' captured tally: the opponent's pieces you took, then your pieces the opponent took.
function TableShell:setTaken(theirs: number, yours: number)
	if self.tally then
		self.tally.set(theirs, yours)
	end
end

-- The old shell's contextual button: board games use `doneKey`.
function TableShell:contextButton(_label: string, _onTap: () -> ()): TextButton?
	return nil
end

-- Writes every word for the current turn and hint (TableLayout.textFor), and the ring.
function TableShell:_refresh()
	local L = self.tableLayout
	local you = self.start.you
	local turn = self.turn
	local ctx = { yours = turn == you, opponent = self.opponent, hint = self.hint, chain = self.chain }
	self.words.TurnText.set(if turn then TableLayout.textFor(L, "TurnText", ctx) else "")
	self.words.Vs.set(TableLayout.textFor(L, "Vs", ctx))
	self.words.Hint.set(if turn then TableLayout.textFor(L, "Hint", ctx) else "")
	self:_ringState(0, false, nil)
end

function TableShell:_ringState(lit: number, urgent: boolean, seconds: number?)
	local turn = self.turn
	self.ring.set({
		visible = turn ~= nil,
		yours = turn == self.start.you,
		seat = turn,
		lit = lit,
		urgent = urgent,
		seconds = seconds,
	})
end

-- Whose turn it is and the countdown to `deadline` (server time): the ring, the turn words and the hint. nil hides them.
function TableShell:setTurn(turn: number?, deadline: number?)
	local changed = turn ~= self.turn
	self.turn = turn
	self.deadline = deadline
	self.turnSeconds = if deadline then math.max(1, deadline - workspace:GetServerTimeNow()) else nil
	self.shownLit, self.shownSecond = nil, nil
	self:_refresh()
	if changed and turn == self.start.you then
		Sfx.play("PaddleHit")
	end
end

-- The hint line: the table shows its own words for each game (a game's own text is ignored), except Checkers' "Jump again or tap Done"
-- while a jump can end.
function TableShell:setFooter(hint: string)
	local chain = hint == GameCopy.checkers.chain
	if chain ~= self.chain then
		self.chain = chain
		self:_refresh()
	end
end

-- The old status line of a game: a board game shows none.
function TableShell:setStatus(_line: string) end

function TableShell:addPill(_icon: string, _value: any)
	return nil
end

-- A word over the board (the flash layer): a ribbon in the one text size. A new flash replaces the last.
function TableShell:flash(text: string, color: Color3?, seconds: number?)
	if self.flashHolder and self.flashHolder:IsDescendantOf(game) then
		self.flashHolder:Destroy()
	end
	local b = self.tableLayout.board
	self.flashHolder =
		GameFx.word(self.panel, string.upper(text), Vector2.new(b.x + b.w / 2, b.y + b.h * 0.4), color or P.Cyan, seconds or Config.GameShell.FlashSeconds)
end

-- The board games have no intro card (their screens open straight on the board): `onDone` runs at once.
function TableShell:intro(_options: any, onDone: (() -> ())?)
	local run = IntroRun.new(onDone)
	self.introRun = run
	task.defer(function()
		run:finish()
	end)
end

function TableShell:tick()
	local turn, deadline = self.turn, self.deadline
	if not (turn and deadline and turn == self.start.you) then
		return
	end
	local left = math.max(0, deadline - workspace:GetServerTimeNow())
	local lit = GameFxRules.ring(left, self.turnSeconds or left, H.RingBulbs, Config.GameShell.UrgentSeconds)
	local urgent = lit <= H.RingRedAt -- the last bulbs are red and steady
	local whole = math.ceil(left)
	if self.shownLit ~= lit or self.shownSecond ~= whole then
		self.shownLit, self.shownSecond = lit, whole
		self:_ringState(lit, urgent, whole)
		if urgent and whole > 0 and self.lastTick ~= whole then
			self.lastTick = whole
			Sfx.play("WallBounce")
		end
	end
end

function TableShell:destroy()
	if self.introRun then
		self.introRun:cancel()
	end
	self.conn:Disconnect()
	self.panel:Destroy()
	self.stageParts.destroy()
end

return TableShell
