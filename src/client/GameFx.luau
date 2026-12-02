--!nonstrict
-- The one place the game screens animate from (card games-ui-overhaul, GG-j): tweens that jump to their end state under reduced
-- motion, and blinks that never run faster than Config.GameShell.MaxFlashHz (shared/GameFxRules). Game screens call these and
-- do not use TweenService themselves. The retro arcade juice (card arcade-hud-juice, R-0033) lives here too: stepped pop digits, the
-- starburst callout, the burst, the field nudge, the chasing bulbs and the named sounds. Under reduced motion each holds its lit
-- frame instead of moving; nothing blinks above the flash limit.

local TweenService = game:GetService("TweenService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local ArcadePalette = require(game.ReplicatedStorage.Shared.ArcadePalette)
local GameFxRules = require(game.ReplicatedStorage.Shared.GameFxRules)
local GameHud = require(script.Parent.GameHud)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)

local GameFx = {}

-- Tweens `goal` on `instance`; with reduced motion the properties are set at once. Returns the tween (nil when set at once).
function GameFx.tween(instance: Instance, seconds: number, goal: { [string]: any }, style: Enum.EasingStyle?, direction: Enum.EasingDirection?): Tween?
	if UI.reducedMotion() or seconds <= 0 then
		for property, value in goal do
			instance[property] = value
		end
		return nil
	end
	local tween = TweenService:Create(instance, TweenInfo.new(seconds, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out), goal)
	tween:Play()
	return tween
end

-- Blinks `property` of `instance` between `on` and `off` at `hz` (clamped to the flash limit) until the returned function is called.
-- With reduced motion nothing blinks: the instance stays at `on`. Stop it with the returned function (the property rests at `on`).
function GameFx.blink(instance: Instance, property: string, on: any, off: any, hz: number): () -> ()
	local period = GameFxRules.blinkPeriod(hz)
	instance[property] = on
	if UI.reducedMotion() or not period then
		return function() end
	end
	local alive = true
	task.spawn(function()
		local lit = true
		while alive and instance:IsDescendantOf(game) do
			task.wait(period / 2)
			lit = not lit
			if alive and instance:IsDescendantOf(game) then
				instance[property] = if lit then on else off
			end
		end
	end)
	return function()
		alive = false
		if instance:IsDescendantOf(game) then
			instance[property] = on
		end
	end
end

-- Several instances at once between two values (the intro card's chasing bulbs): `groups` alternate, so while one is lit the other is not.
-- Returns a stop function. Clamped like blink; with reduced motion the first group stays lit and nothing runs.
function GameFx.chase(groups: { { Instance } }, property: string, on: any, off: any, hz: number): () -> ()
	local period = GameFxRules.blinkPeriod(hz)
	local function apply(lit: number)
		for g, list in groups do
			for _, inst in list do
				if inst:IsDescendantOf(game) then
					inst[property] = if g == lit then on else off
				end
			end
		end
	end
	apply(1)
	if UI.reducedMotion() or not period then
		return function() end
	end
	local alive = true
	task.spawn(function()
		local lit = 1
		while alive do
			task.wait(period / 2)
			lit = if lit == 1 then 2 else 1
			if alive then
				apply(lit)
			end
		end
	end)
	return function()
		alive = false
	end
end

-- Plays an arcade sound by its brief's name (ComboUp, ComboBreak, NearMiss, Swish, Boost, Fanfare) or an existing Sfx name. The six new
-- names play the stand-in listed in Config.ArcadeHud.NewSounds until Daniel approves library ids (the candidates are in the card pack).
function GameFx.sound(name: string, volume: number?, pitch: number?)
	Sfx.play(Config.ArcadeHud.NewSounds[name] or name, volume, pitch)
end

-- Moves `instance` from `from` to `to` in `steps` whole steps over `seconds` (stepped, like a pixel sprite), then calls `done`. Under
-- reduced motion it shows the end position at once and calls `done` after `seconds` (the lit frame is held, then gone).
function GameFx.steps(instance: GuiObject, from: UDim2, to: UDim2, steps: number, seconds: number, done: (() -> ())?)
	if UI.reducedMotion() then
		instance.Position = to
		if done then
			task.delay(seconds, done)
		end
		return
	end
	instance.Position = from
	task.spawn(function()
		for i = 1, steps do
			task.wait(seconds / steps)
			if not instance:IsDescendantOf(game) then
				return
			end
			instance.Position = from:Lerp(to, i / steps)
		end
		if done then
			done()
		end
	end)
end

-- Pop digits: `text` (digits and + only) from the digit strip rising Config.ArcadeHud.PopRise px in PopSteps steps, then gone. `at` is the
-- centre-bottom point in `parent`'s pixels. Same size as every stat (no bigger text).
function GameFx.pop(parent: GuiObject, text: string, at: Vector2, tint: Color3?)
	local chars = math.min(#text, 4)
	local holder = UI.make("Frame", {
		Name = "PopDigits",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 0),
		Size = UDim2.fromOffset(chars * 18, 24),
		ZIndex = 40,
		Parent = parent,
	})
	holder:SetAttribute("IntendedOverlap", "scoring pop: the digits rise over the play for a moment")
	local digits = GameHud.digits(holder, 0, 0, chars, tint or ArcadePalette.Sun)
	for _, d in digits.slots do
		d.ZIndex = 41
	end
	GameHud.setDigits(digits, string.sub(text, 1, chars))
	local x = math.floor((at.X - chars * 9) / 3) * 3
	local from = UDim2.fromOffset(x, math.floor(at.Y / 3) * 3)
	local to = UDim2.fromOffset(x, math.floor(at.Y / 3) * 3 - Config.ArcadeHud.PopRise)
	GameFx.steps(holder, from, to, Config.ArcadeHud.PopSteps, Config.ArcadeHud.PopSeconds, function()
		if holder:IsDescendantOf(game) then
			holder:Destroy()
		end
	end)
	return holder
end

-- The burst of a scoring event: the retro burst sprite at `at`, replaced by a smaller sparkle for a moment, then gone (a held frame under
-- reduced motion).
function GameFx.burst(parent: GuiObject, at: Vector2)
	local burst = GameHud.sprite(parent, "rhud", "burst", { Name = "Burst", ZIndex = 39 })
	burst:SetAttribute("IntendedOverlap", "scoring burst: shown over the play for a moment")
	burst.Position = UDim2.fromOffset(math.floor((at.X - 31) / 3) * 3, math.floor((at.Y - 31) / 3) * 3)
	task.delay(Config.ArcadeHud.PopSeconds / 3, function()
		if burst:IsDescendantOf(game) then
			GameHud.setSprite(burst, "rhud", "sparkle")
			burst.Size = UDim2.fromOffset(21, 21)
			burst.Position = UDim2.fromOffset(burst.Position.X.Offset + 21, burst.Position.Y.Offset + 21)
		end
	end)
	task.delay(Config.ArcadeHud.PopSeconds * 2 / 3, function()
		if burst:IsDescendantOf(game) then
			burst:Destroy()
		end
	end)
	return burst
end

-- The callout word (CLOSE!, WHOOSH!, SMASH!): a notched ribbon in `color` with the word in the one text size and a hard shadow,
-- held for WordSeconds, flanked by two sparkles. Width follows the word (a whole number of art pixels). Returns the holder.
function GameFx.word(parent: GuiObject, word: string, at: Vector2, color: Color3?, seconds: number?): Frame
	local textW = #word * 15 -- Arcade at the one size is about 14 px a character
	local w = math.ceil((textW + 4 * 3 * 2) / 3) * 3
	local h = 36
	local holder = UI.make("Frame", {
		Name = "Word",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(math.floor((at.X - w / 2) / 3) * 3, math.floor(at.Y / 3) * 3),
		Size = UDim2.fromOffset(w, h),
		ZIndex = 42,
		Parent = parent,
	})
	holder:SetAttribute("IntendedOverlap", "callout word: a ribbon over the play for a moment")
	GameHud.image9(holder, "ribbon", { x = 0, y = 0, w = w, h = h }, { ZIndex = 42, ImageColor3 = color or ArcadePalette.Cyan })
	local label = GameHud.text(holder, word, { x = 0, y = 3, w = w, h = h - 6 }, ArcadePalette.Paper, "Center")
	label.front.ZIndex, label.shadow.ZIndex = 44, 43
	task.delay(seconds or Config.ArcadeHud.WordSeconds, function()
		if holder:IsDescendantOf(game) then
			holder:Destroy()
		end
	end)
	return holder
end

-- The field's nudge on a hit: the frame jumps NudgePx towards `dx, dy` (-1, 0 or 1) and settles back in whole steps. Skipped under
-- reduced motion. Restores the exact starting position, even if called twice quickly.
function GameFx.nudge(frame: GuiObject, dx: number, dy: number)
	if UI.reducedMotion() then
		return
	end
	local home = frame:GetAttribute("NudgeHome")
	if not home then
		home = frame.Position
		frame:SetAttribute("NudgeHome", home)
	end
	-- each call owns a token: only the latest call's timer settles the frame, so a quick second hit keeps its whole nudge
	local token = (tonumber(frame:GetAttribute("NudgeToken")) or 0) + 1
	frame:SetAttribute("NudgeToken", token)
	local px = Config.ArcadeHud.NudgePx
	frame.Position = home + UDim2.fromOffset(dx * px, dy * px)
	task.delay(Config.ArcadeHud.NudgeSeconds, function()
		if frame:IsDescendantOf(game) and frame:GetAttribute("NudgeToken") == token then
			frame.Position = home
			frame:SetAttribute("NudgeHome", nil)
			local homeSize = frame:GetAttribute("PunchHomeSize") -- a punch squashed this frame earlier: give the size back too
			if homeSize then
				frame.Size = homeSize
				frame:SetAttribute("PunchHomeSize", nil)
			end
		end
	end)
end

-- The one shared hit punch (R-0081): the frame shakes, squashes and (on a big hit) holds the pose a moment and shows one low flash, then
-- settles in whole steps. `strength` is "small" or "big"; `gameType` decides whether a big hit holds (GameFxRules.punchPlan). opts: dx, dy
-- (shake direction, -1, 0 or 1; default 0, 1), hold = false (no hold), flash = false (no flash). Shake and squash move in whole art pixels
-- (the squash changes the frame's Size and keeps its bottom edge in place). The sim, rendering and input never wait: the pose is restored
-- by a timer. Nothing happens under calm motion. Moves a GuiObject only (never the camera).
local lastHoldAt: number? = nil
local lastFlashAt: number? = nil

function GameFx.punch(frame: GuiObject, strength: string, gameType: string?, opts: { dx: number?, dy: number?, hold: boolean?, flash: boolean? }?)
	if UI.reducedMotion() or not frame:IsDescendantOf(game) then
		return
	end
	local o = opts or {}
	local cfg = Config.HitFeel
	local ap = Config.ArcadeHud.AP
	local now = os.clock()
	local home = frame:GetAttribute("NudgeHome")
	if not home then
		home = frame.Position
		frame:SetAttribute("NudgeHome", home)
	end
	local homeSize = frame:GetAttribute("PunchHomeSize")
	if not homeSize then
		homeSize = frame.Size
		frame:SetAttribute("PunchHomeSize", homeSize)
	end
	local plan = GameFxRules.punchPlan(strength, gameType, frame.AbsoluteSize.Y, {
		hold = if lastHoldAt then now - lastHoldAt else nil,
		flash = if lastFlashAt then now - lastFlashAt else nil,
	})
	if o.hold == false then
		plan.holdMs = 0
	end
	if o.flash == false then
		plan.flashAlpha = 0
	end
	if plan.holdMs > 0 then
		lastHoldAt = now
	end
	local dx, dy = o.dx or 0, o.dy or 1
	local shakeAP, squashAP = plan.shakePx / ap, plan.squashPx / ap
	local function pose(shake: number, squash: number)
		frame.Position = home + UDim2.fromOffset(dx * shake * ap, dy * shake * ap + squash * ap)
		frame.Size = homeSize - UDim2.fromOffset(0, squash * ap)
	end
	local token = (tonumber(frame:GetAttribute("NudgeToken")) or 0) + 1
	frame:SetAttribute("NudgeToken", token)
	pose(shakeAP, squashAP)
	local parent = frame.Parent
	if plan.flashAlpha > 0 and parent and parent:IsA("GuiObject") then
		lastFlashAt = now
		local flash = UI.make("Frame", {
			Name = "PunchFlash",
			BackgroundColor3 = ArcadePalette.Sun,
			BackgroundTransparency = 1 - plan.flashAlpha,
			BorderSizePixel = 0,
			Position = home,
			Size = homeSize,
			ZIndex = 37,
			Parent = parent,
		})
		flash:SetAttribute("IntendedOverlap", "hit flash: one frame of low yellow over the field on a big hit")
		task.delay(cfg.FlashSeconds, function()
			if flash:IsDescendantOf(game) then
				flash:Destroy()
			end
		end)
	end
	task.spawn(function()
		if plan.holdMs > 0 then
			task.wait(plan.holdMs / 1000)
		end
		local steps = cfg.SettleSteps
		for i = 1, steps do
			task.wait(cfg.SettleSeconds / steps)
			if not frame:IsDescendantOf(game) or frame:GetAttribute("NudgeToken") ~= token then
				return -- a later hit owns the frame now
			end
			pose(GameFxRules.settleAP(shakeAP, i, steps), GameFxRules.settleAP(squashAP, i, steps))
		end
		frame.Position = home
		frame.Size = homeSize
		frame:SetAttribute("NudgeHome", nil)
		frame:SetAttribute("PunchHomeSize", nil)
	end)
end

return GameFx
