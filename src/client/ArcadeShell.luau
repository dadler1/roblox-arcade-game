--!nonstrict
-- The shell of the seven retro arcade games (card arcade-hud-juice, R-0033; docs/ui/arcade-hud-juice.md): the station FRAME round a
-- screen that is about 90 percent of the view, the dim STAGE inside it, the lit FIELD the game draws into (`shell.body`), thin strips
-- that are tabs of the frame with their stats, the Leave keycap, the pad keycaps, the intro card, the flash ribbon and the juice.
-- GameShell.new hands every arcade game to this file; the board games keep GameShell's wood cafe table. Geometry is the pure
-- shared/ArcadeLayout; pictures are GameHud's. The games' API is the one GameShell had (body, panel, addPill, setStatus, setFooter,
-- setTurn, flash, intro, destroy) plus the arcade calls: setStat, score, streak, nearMiss, pad.

local RunService = game:GetService("RunService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local ArcadeLayout = require(game.ReplicatedStorage.Shared.ArcadeLayout)
local ArcadePalette = require(game.ReplicatedStorage.Shared.ArcadePalette)
local GameCopy = require(game.ReplicatedStorage.Shared.GameCopy)
local GameFxRules = require(game.ReplicatedStorage.Shared.GameFxRules)
local IntroRun = require(game.ReplicatedStorage.Shared.IntroRun)
local LeaveConfirm = require(game.ReplicatedStorage.Shared.LeaveConfirm)
local ArcadeStage = require(script.Parent.ArcadeStage)
local GameAssets = require(script.Parent.GameAssets)
local GameFx = require(script.Parent.GameFx)
local Haptics = require(script.Parent.Haptics)
local GameHud = require(script.Parent.GameHud)
local GameStage = require(script.Parent.GameStage)
local UI = require(script.Parent.UI)

local ArcadeShell = {}
ArcadeShell.__index = ArcadeShell

local P = ArcadePalette
local H = Config.ArcadeHud

-- The pictures on each intro card: up to two sprites {sheet, name} per caption (docs/ui/arcade-hud-juice.html, INTRO).
local PICTOS = {
	Snake = {
		{ { "rhud", "hand" }, { "rhud", "arrowR" } },
		{ { "rsnake", "headR" }, { "rsnake", "apple" } },
		{ { "rsnake", "headR" }, { "rsnake", "wallBlock" } },
	},
	SnackDrop = {
		{ { "rhud", "padMove" }, { "rsnacks", "basket" } },
		{ { "rsnacks", "donut" }, { "rsnacks", "basket" } },
		{ { "rsnacks", "bowling" }, { "rhud", "iX" } },
	},
	BasketToss = { { { "rhud", "hand" }, { "rhud", "arrowR" } }, { { "rtoss", "hoop" } }, { { "rtoss", "ball" }, { "rtoss", "backboard" } } },
	RunEscape = { { { "rrunner", "jump" } }, { { "rhud", "padBolt" }, { "rrunner", "droneRed" } }, { { "rrunner", "run1" }, { "rrunner", "doorOpen" } } },
	MountainRacers = { { { "rracers", "carRed" }, { "rhud", "padRight" } }, { { "rracers", "boost" } }, { { "rracers", "finishBanner" } } },
	BrickBuddies = {
		{ { "rbricks", "ball" }, { "rbricks", "paddleCyan" } },
		{ { "rhud", "iHeart" } },
		{ { "rbricks", "brickRed" }, { "rbricks", "brickYellow" } },
	},
	FizzFloat = { { { "rhud", "hand" }, { "rhud", "padJump" } }, { { "rhud", "padMove" } }, { { "rhud", "iStar" } } },
	-- until the game's own rmole sheet is cut and uploaded the cards show the kit's pictures: a tapping hand, a star, a cross
	MoleMallet = { { { "rhud", "hand" } }, { { "rhud", "iStar" } }, { { "rhud", "iX" } } },
	-- until the game's own pictures are uploaded the cards show the kit's: a tapping hand, a star, a heart
	BottleSplash = { { { "rhud", "hand" } }, { { "rhud", "iStar" } }, { { "rhud", "iHeart" } } },
	-- Tower Stack Together: a tapping hand, a star (a perfect drop) and the kit's heart until its own pictures are uploaded
	TowerStack = { { { "rhud", "hand" } }, { { "rhud", "iStar" } }, { { "rhud", "iHeart" } } },
	-- Snack Tray Tilt: the two tilt pads, a star (a tray served) and a heart (the shared lives)
	SnackTray = { { { "rhud", "padLeft" }, { "rhud", "padRight" } }, { { "rhud", "iStar" } }, { { "rhud", "iHeart" } } },
	SpellVolley = { { { "rbagel", "paddleCyanV" }, { "rbagel", "bagel" } }, { { "rbagel", "bagel" }, { "rbagel", "goalSlotR" } }, { { "rhud", "iPadCyan" } } },
}

-- The intro picture each how-to cell of an upright screen shows (R-0041): the cell's index -> the card's picture (PICTOS above).
local CELL_PICTOS = {
	RunEscape = { 3 },
	MountainRacers = { 3 },
	SpellVolley = { 2 },
	BasketToss = { 1, 2, 3 },
	Snake = { 1, 2, 3 },
	FizzFloat = { 1, 2, 3 },
	MoleMallet = { 1, 2, 3 },
	BottleSplash = { 1, 2, 3 },
	TowerStack = { 1, 2, 3 },
	SnackTray = { 1, 2, 3 },
}

-- Where addPill's icon names go.
local PILL_SLOTS = { star = "score", timer = "time", flame = "streak", crown = "best", heart = "life", bolt = "speed", trophy = "place" }

function ArcadeShell.new(parent: Instance, start: any, onForfeit: () -> ())
	local self = setmetatable({}, ArcadeShell)
	self.start = start
	self.stats = {} :: { [string]: any }
	self.decals = {} :: { [string]: any } -- the words on the stage above a bottom tab (COMBO, BEST, SPEED), by stat key
	self.pads = {} :: { [string]: any }
	self.turn = nil :: number?
	self.deadline = nil :: number?
	self.streakCount = 0
	self.identity = P[P.Identity[start.gameType] or "Cyan"]

	-- the design is as tall as the screen is (ArcadeLayout.designFor): a taller phone or a tablet held upright gets a layout of its own
	local size = (parent :: any).AbsoluteSize
	local design = ArcadeLayout.designFor(size.X, size.Y)
	local stageParts = GameStage.make(parent :: any, { backdrop = true, design = ArcadeLayout.stageFor(design) })
	self.stageParts = stageParts
	self.stage = stageParts.stage
	self.safe = design
	-- the stage is scaled to fit the screen: the Leave hit grows so it is still 44 px on the glass (ArcadeLayout.hitSize)
	local fit = stageParts.stage:FindFirstChildOfClass("UIScale")
	local layout = ArcadeLayout.compute(start.gameType, design, if fit then fit.Scale else 1)
	self.layout = layout
	local screen, field = layout.screen, layout.field

	-- The panel is the design, FrameMargin in from the stage's edge: the station's frame, the stage, the field, the strips and the keys
	-- all sit in it.
	local panel = UI.make("Frame", {
		Name = "GamePanel",
		BackgroundColor3 = P.Void,
		BorderSizePixel = 0,
		ClipsDescendants = true, -- the portrait frame image is wider than the view; its extra body is clipped here
		Active = true, -- taps stop here and never reach the world behind
		Position = UDim2.fromOffset(ArcadeLayout.FrameMargin, ArcadeLayout.FrameMargin),
		Size = UDim2.fromOffset(layout.safe.w, layout.safe.h),
		ZIndex = 1,
		Parent = self.stage,
	})
	self.panel = panel

	-- stage: the station interior, clipped to the screen
	local stageFrame = UI.make("Frame", {
		Name = "ArcadeStage",
		BackgroundColor3 = P.Night,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(screen.x, screen.y),
		Size = UDim2.fromOffset(screen.w, screen.h),
		ZIndex = 1,
		Parent = panel,
	})
	-- The stage is scenery in layers (tiles, backdrops, edges) that lie behind the field, the strips and the keys by design (F2): the
	-- audit lists them as intended. Everything above it (the field's art, the strips, stats, keys, pads, the intro) is audited as usual.
	stageFrame:SetAttribute("IntendedOverlap", "stage scenery: the station interior in layers behind the field, strips and keys")
	local bands = ArcadeLayout.bands(layout, start.gameName or "")
	ArcadeStage.build(stageFrame, start.gameType, { x = field.x - screen.x, y = field.y - screen.y, w = field.w, h = field.h }, bands)

	-- the field: the game draws into this
	local body = UI.make("Frame", {
		Name = "Play",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(field.x, field.y),
		Size = UDim2.fromOffset(field.w, field.h),
		ZIndex = 2,
		Parent = panel,
	})
	body:SetAttribute("LayoutRegion", "Play")
	-- Inside the field the game layers its own art (background tiles, scenery, sprites): marked intended for overlaps among its own
	-- parts only (scope inside), so anything of the shell laid over the field is still found.
	if layout.fullBleed then
		-- Snack Drop: the field is the whole screen, so the strips, stats, Leave and pad lie over it; one mark on the field covers that
		-- (and nothing between two HUD elements: stat-vs-stat and pad-vs-stat are still audited)
		body:SetAttribute("IntendedOverlap", "full-bleed field: the HUD lies over its edge, its own art is layered by design")
	else
		body:SetAttribute("IntendedOverlap", "game art inside the field: background tiles, scenery and sprites are layered by design")
		body:SetAttribute("IntendedScope", "inside")
	end
	self.body = body

	-- the station's frame, with its identity stripe tinted to the game's colour
	local fr = layout.frame
	-- (the frame pictures are drawn over the whole panel with a clear middle: the audit sees their box, so they are marked intended)
	local frameImage = GameHud.image9(panel, fr.image, { x = fr.x, y = fr.y, w = fr.w, h = fr.h }, { Name = "StationFrame", ZIndex = 4 })
	frameImage:SetAttribute("IntendedOverlap", "station frame picture: its clear middle shows the screen")
	if fr.stripe then
		local stripe = GameHud.image9(
			panel,
			fr.stripe,
			{ x = fr.x, y = fr.y, w = fr.w, h = fr.h },
			{ Name = "StationStripe", ZIndex = 4, ImageColor3 = self.identity }
		)
		stripe:SetAttribute("IntendedOverlap", "station frame stripe: its clear middle shows the screen")
	end
	local backdrop = parent:FindFirstChild("Backdrop") -- GameStage's ink fill behind the stage on a phone or portrait screen
	if backdrop then
		backdrop:SetAttribute("IntendedOverlap", "ink fill behind the stage")
	end

	-- strips, stats, keys
	local origin = { x = 0, y = 0 }
	for _, strip in layout.strips do
		local img = if strip.name == "KeyTab" then GameHud.keyTab(panel, strip, origin) else GameHud.strip(panel, strip, origin)
		img:SetAttribute("LayoutRegion", strip.name)
		img:SetAttribute("IntendedOverlap", "strip: its stats and the Leave key sit on it, a tab of the frame (the layout spec keeps it off the field)")
	end
	for _, slot in layout.slots do
		self.stats[slot.slot] = GameHud.stat(panel, slot, origin)
	end
	if self.stats.streak then
		self.stats.streak.frame.Visible = false
	end
	-- the words above the bottom tabs: a word without its number says nothing, so the COMBO word shows with its stat
	for _, rect in layout.rects do
		if rect.kind == "decal" then
			local right = rect.x - layout.screen.x > layout.screen.w / 2
			local text = GameHud.text(
				panel,
				rect.word,
				{ x = rect.x - origin.x, y = rect.y - origin.y, w = rect.w, h = rect.h },
				P.Paper,
				if right then "Right" else "Left"
			)
			text.front.Name, text.shadow.Name = "Decal", "DecalShadow"
			text.front.ZIndex, text.shadow.ZIndex = 6, 5
			self.decals[rect.slot] = text
			if rect.slot == "streak" then
				text.front.Visible, text.shadow.Visible = false, false
			end
		end
	end
	-- how-to cells (the intro card's pictures kept on screen) of an upright screen's marquee and deck
	local gameType = start.gameType
	for _, rect in layout.rects do
		if rect.kind == "cell" then
			local pictos = PICTOS[gameType]
			local which = CELL_PICTOS[gameType] and CELL_PICTOS[gameType][rect.index]
			GameHud.cell(panel, rect.name, rect.x - origin.x, rect.y - origin.y, rect.w, rect.h, rect.word, if pictos and which then pictos[which] else nil)
		end
	end
	if self.stats.progress then -- Mountain Racers: the car rides on the dashes of its course track
		self.stats.progress.frame:SetAttribute("IntendedOverlap", "the car rides on the dashed course track")
		self.stats.progress.frame:SetAttribute("IntendedScope", "inside")
	end
	self:_leave(onForfeit)
	-- Where the Aura Tournament banner shrinks to while this game is open (client/Tournament finds it by name). An empty frame paints
	-- nothing; with no room (layout.chip nil) it is zero-sized and the banner stays away until the game closes.
	local chip = layout.chip
	UI.make("Frame", {
		Name = "TournamentChipSlot",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Visible = chip ~= nil,
		Position = UDim2.fromOffset(if chip then chip.x else 0, if chip then chip.y else 0),
		Size = UDim2.fromOffset(if chip then chip.w else 0, if chip then chip.h else 0),
		Parent = panel,
	})
	for _, pad in layout.pads do
		self.pads[pad.side] = GameHud.keycap(panel, "pad", pad, origin, pad.icon, nil, pad.word)
		self.pads[pad.side].face:SetAttribute("LayoutRegion", pad.name)
		if self.pads[pad.side].icon then
			self.pads[pad.side].icon:SetAttribute("IntendedOverlap", "the pad's icon sits on its keycap")
		end
	end

	self.conn = RunService.RenderStepped:Connect(function()
		self:tick()
	end)
	return self
end

-- Leave: the first tap lights the key and shows "Sure?" for ConfirmSeconds; a second tap after the guard forfeits.
function ArcadeShell:_leave(onForfeit: () -> ())
	local cfg = Config.GameShell
	local layout = self.layout
	local confirm = LeaveConfirm.new(cfg.ConfirmSeconds, cfg.ConfirmGuard)
	local cap = GameHud.keycap(self.panel, "leave", layout.leave, { x = 0, y = 0 }, nil, layout.leave.hit)
	cap.face.Name = "Leave"
	self.leaveCap = cap
	self.leaveButton = cap.hit
	local token = 0
	local sure
	local function revert()
		cap.held = false
		cap.show("up")
		if sure and sure:IsDescendantOf(game) then
			sure:Destroy()
		end
		sure = nil
	end
	cap.hit.Activated:Connect(function()
		local result = confirm:press(os.clock())
		if result == "armed" then
			token += 1
			local mine = token
			cap.held = true
			cap.show("down")
			local screen = layout.screen
			sure = GameFx.word(self.panel, GameCopy.shell.sure, Vector2.new(screen.x + screen.w / 2, screen.y + H.Bar + H.Gap), P.Red, cfg.ConfirmSeconds)
			task.delay(cfg.ConfirmSeconds, function()
				if token == mine and cap.face:IsDescendantOf(game) then
					revert()
				end
			end)
		elseif result == "fire" then
			token += 1
			revert()
			cap.hit.Active = false -- the match is ending: no further taps
			onForfeit()
		end
	end)
end

-- Sets a stat by its key (score, time, streak, best, place, speed, progress, life, mine, theirs). Unknown keys are ignored.
function ArcadeShell:setStat(key: string, value: any)
	local stat = self.stats[key]
	if stat then
		stat.set(value)
	end
end

-- The old pill call of a one-player game: the icon name picks the stat (star = score, timer = time).
function ArcadeShell:addPill(icon: string, value: any): { frame: Frame, set: (any) -> () }?
	local stat = self.stats[PILL_SLOTS[icon] or ""]
	if not stat then
		return nil
	end
	stat.set(value)
	return { frame = stat.frame, set = stat.set }
end

-- The old one-line status of a game: what it says is routed to the stats it names (the arcade screens show no status line).
function ArcadeShell:setStatus(line: string)
	local fruit, best = string.match(line, "Fruit:%s*(%d+).-Best%s*(%d+)")
	if fruit then
		self:setStat("score", tonumber(fruit))
		self:setStat("best", tonumber(best))
		return
	end
	local mine, theirs = string.match(line, "^(%d+)%D+(%d+)$")
	if mine then
		local you = self.start.you
		self:setStat("mine", tonumber(if you == 2 then theirs else mine))
		self:setStat("theirs", tonumber(if you == 2 then mine else theirs))
	end
end

-- Basket Toss on an upright screen: the wide POWER meter in the deck (R-0041). `count` is the game's own number of segments; returns
-- { segs } to paint (the same value the in-field meter shows), or nil on a layout with no meter plate (the game keeps its own).
function ArcadeShell:powerMeter(count: number): { segs: { Frame } }?
	local rect = self.layout.by.Meter
	if not rect then
		return nil
	end
	local meter = GameHud.meterPlate(self.panel, "PowerMeter", rect.x, rect.y, rect.w, rect.h, GameCopy.arcade.power, count)
	return { segs = meter.segs }
end

-- How to play lives on the intro card only: the footer hint is not shown on an arcade screen.
function ArcadeShell:setFooter(_hint: string) end

function ArcadeShell:contextButton(_label: string, _onTap: () -> ()): TextButton?
	return nil
end

-- The point `at` (px in the field; the field's centre by default) as a point in the panel.
function ArcadeShell:_panelPoint(at: Vector2?): Vector2
	local field = self.layout.field
	if at then
		return Vector2.new(field.x + at.X, field.y + at.Y)
	end
	return Vector2.new(field.x + field.w / 2, field.y + field.h / 2)
end

-- A scoring event: pop digits "+points", the burst, the game's named sound, the shared hit punch of the field and a light phone tap
-- (R-0081). opts = { big = true } for a big hit (squash, a flash and, in a hold game, a short hold); { other = true } for a pal's score:
-- the punch without the hold and no tap. Four-argument calls still work (a small punch).
function ArcadeShell:score(points: number, at: Vector2?, nudgeX: number?, nudgeY: number?, opts: { big: boolean?, other: boolean? }?)
	local p = self:_panelPoint(at)
	GameFx.pop(self.panel, "+" .. tostring(math.floor(points)), p, P.Sun)
	GameFx.burst(self.panel, p)
	local events = Config.ArcadeHud.Events[self.start.gameType]
	if events then
		GameFx.sound(events.score)
	end
	local big = opts ~= nil and opts.big == true
	local other = opts ~= nil and opts.other == true
	GameFx.punch(self.body, if big then "big" else "small", self.start.gameType, { dx = nudgeX or 0, dy = nudgeY or 1, hold = not other })
	if not other then
		Haptics.tap(if big then "big" else "hit")
	end
end

-- The streak in a row (Snake, Snack Drop, Basket Toss, Run and Escape, Brick Buddies only): the flame shows from ShowFrom, flashes on
-- a tier with ComboUp, and a break from BreakAt or more plays ComboBreak once.
function ArcadeShell:streak(count: number)
	local cfg = Config.ArcadeHud.Streak
	local stat = self.stats.streak
	if not (cfg.Games[self.start.gameType] and stat) then
		return
	end
	local event = GameFxRules.streakEvent(self.streakCount, count, cfg.Tiers, cfg.BreakAt)
	self.streakCount = count
	local shown = GameFxRules.streakShown(count, cfg.ShowFrom)
	stat.frame.Visible = shown
	local decal = self.decals.streak
	if decal then
		decal.front.Visible, decal.shadow.Visible = shown, shown
	end
	stat.set(if shown then math.min(count, 99) else nil)
	if event == "up" then
		GameFx.sound("ComboUp")
		GameFx.pop(
			self.panel,
			"x" .. tostring(count),
			Vector2.new(stat.frame.AbsolutePosition.X - self.panel.AbsolutePosition.X + 30, stat.frame.AbsolutePosition.Y - self.panel.AbsolutePosition.Y),
			P.Orange
		)
	elseif event == "break" then
		GameFx.sound("ComboBreak")
	end
end

-- The near-miss word of the game (CLOSE!, WHOOSH!...) with its sound.
function ArcadeShell:nearMiss(at: Vector2?)
	local events = Config.ArcadeHud.Events[self.start.gameType]
	if not events then
		return
	end
	local p = self:_panelPoint(at)
	GameFx.word(self.panel, events.near, Vector2.new(p.X, p.Y - 36), self.identity)
	GameFx.sound("NearMiss")
end

-- A turn (a countdown to `deadline`) as the square ring, in the top strip's centre; the seconds sit inside. nil hides it.
function ArcadeShell:setTurn(turn: number?, deadline: number?)
	self.turn = turn
	self.deadline = deadline
	self.turnSeconds = if deadline then math.max(1, deadline - workspace:GetServerTimeNow()) else nil
	if turn and deadline and not self.ring then
		local screen = self.layout.screen
		self.ring = GameHud.turnRing(self.panel, screen.x + math.floor((screen.w - 51) / 6) * 3, screen.y + self.layout.field.y - screen.y)
	end
	if self.ring then
		self.ring.frame.Visible = turn ~= nil and deadline ~= nil
	end
end

function ArcadeShell:tick()
	if not (self.turn and self.deadline and self.ring) then
		return
	end
	local left = math.max(0, self.deadline - workspace:GetServerTimeNow())
	local lit = GameFxRules.ring(left, self.turnSeconds or left, H.RingBulbs, Config.GameShell.UrgentSeconds)
	local urgent = lit <= H.RingRedAt -- the last bulbs are red and steady
	if self.ring.lit ~= lit or self.ring.urgent ~= urgent then
		self.ring.set(lit, urgent, math.ceil(left))
	end
end

-- A word over the play area (the flash layer: "Point!", "Faster!", "Crashed!"): a notched ribbon, the one text size. A new flash
-- replaces the last. Static under reduced motion.
function ArcadeShell:flash(word: string, color: Color3?, seconds: number?)
	if self.flashHolder and self.flashHolder:IsDescendantOf(game) then
		self.flashHolder:Destroy()
	end
	local rect = self.layout.flash
	self.flashHolder =
		GameFx.word(self.panel, string.upper(word), Vector2.new(rect.x + rect.w / 2, rect.y), color or self.identity, seconds or Config.GameShell.FlashSeconds)
end

-- The shared intro: the notched card with the game's name, up to three pictograms with their captions, bulbs that chase at 1.25 Hz,
-- then "3, 2, 1, Go!" in a ribbon under the card; then `onDone`. opts: points (Bagel Tennis target), device ("touch" or "keys"),
-- digits (false: no countdown, the card holds for `hold` seconds, default IntroHoldSeconds). Reduced motion holds the lit bulbs and shows the digits plainly.
function ArcadeShell:intro(options: { points: number?, device: string?, digits: boolean?, hold: number? }?, onDone: (() -> ())?)
	local opts: any = options or {}
	local start = self.start
	local captions = GameCopy.pictos(start.gameType, opts.device or "touch", opts.points)
	local rect = self.layout.intro
	local layer = UI.make("Frame", {
		Name = "Intro",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(rect.x, rect.y),
		Size = UDim2.fromOffset(rect.w, rect.h),
		ZIndex = 30,
		Active = false,
		Parent = self.panel,
	})
	layer:SetAttribute("IntendedOverlap", "intro card over the play area")
	GameHud.image9(layer, "introCard", { x = 0, y = 0, w = rect.w, h = rect.h }, { ZIndex = 31 })
	local title = GameHud.text(layer, start.gameName, { x = 0, y = 12, w = rect.w, h = 36 }, self.identity, "Center")
	title.front.ZIndex, title.shadow.ZIndex = 33, 32
	local groups = GameHud.cardBulbs(layer, rect.w, rect.h)
	-- the chase swaps each bulb's sprite: the lit and the unlit rectangle come from the sheet
	local on, off = GameAssets.sprite("rhud", "bulbOn"), GameAssets.sprite("rhud", "bulbOff")
	local stopChase = function() end -- (registered with the run below)
	if on and off then
		stopChase = GameFx.chase(groups, "ImageRectOffset", on.offset, off.offset, H.IntroBulbHz)
	end
	local cellW = math.floor((rect.w - 36) / H.Pictos / 3) * 3
	local pictos = PICTOS[start.gameType] or {}
	for i, caption in captions do
		if i > H.Pictos then
			break
		end
		local x = 18 + (i - 1) * cellW
		if pictos[i] then
			GameHud.picto(layer, { x = x, y = 57, w = cellW, h = 54 }, pictos[i])
		end
		local label = GameHud.text(layer, caption, { x = x, y = 117, w = cellW, h = 48 }, P.Paper, "Center", true)
		label.front.ZIndex, label.shadow.ZIndex = 33, 32
	end
	-- One run owns the chase, the countdown and `onDone`: destroying the shell cancels it (the loop stops, onDone never fires).
	if self.introRun then
		self.introRun:cancel()
	end
	local run = IntroRun.new(onDone)
	self.introRun = run
	local countdown
	run:onEnd(stopChase)
	run:onEnd(function()
		if layer:IsDescendantOf(game) then
			layer:Destroy()
		end
		if countdown and countdown:IsDescendantOf(game) then
			countdown:Destroy()
		end
	end)
	if opts.digits == false then
		task.delay(opts.hold or Config.GameShell.IntroHoldSeconds, function()
			run:finish()
		end)
		return layer
	end
	task.spawn(function()
		for n, word in GameCopy.countdown do
			if not run:alive() then
				return
			end
			if countdown and countdown:IsDescendantOf(game) then
				countdown:Destroy()
			end
			countdown = GameFx.word(self.panel, word, Vector2.new(rect.x + rect.w / 2, rect.y + rect.h + H.Gap), self.identity, 2)
			GameFx.sound(if n == #GameCopy.countdown then "Fanfare" else "NearMiss")
			task.wait(if n == #GameCopy.countdown then Config.UIKit.CountdownGoSeconds else Config.UIKit.CountdownSeconds)
		end
		run:finish()
	end)
	return layer
end

function ArcadeShell:destroy()
	if self.introRun then
		self.introRun:cancel()
	end
	self.conn:Disconnect()
	self.panel:Destroy()
	self.stageParts.destroy()
end

return ArcadeShell
