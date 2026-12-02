--!nonstrict
-- TEMPLATE for a new arcade game screen (card arcade-kit, slice K1; docs/ui/new-arcade-game-checklist.md). Copy this file to
-- src/client/Games/<GameType>.luau, rename the constants, and replace every piece marked REPLACE. It is NOT registered in
-- Main.client's GameUIs and the Rojo build ships it only as an unused ModuleScript; tests/specs/gamekit.spec keeps it passing
-- the same source rules a real game must pass, and the type check keeps it compiling.
--
-- What it already is, so a new game starts as an arcade game and not as a blank file:
--   * the retro shell (ArcadeShell, R-0033) supplies the station FRAME (cabinet, hoop machine, racing rig or air hockey table), the dim
--     STAGE, the thin strips with their stats, the Leave keycap, the pad keycaps and the intro card; the game draws only inside
--     shell.body (the lit field) and adds its pad and stat rows to ArcadeLayout.Games (docs/ui/arcade-hud-juice.md)
--   * HUD: score and time stats through shell:addPill (or shell:setStat), a streak through shell:streak only where it suits the game,
--     a near-miss word through shell:nearMiss; every word on screen is the one size (GameHud.text), numbers use the digit strip
--   * a stage with a far and a near layer, a hero sprite from the game's own sheet, one scoring event that answers with a
--     burst, a score pop, a sound and a combo, a near-miss hook, and the reduced-motion path (GameFx.tween and GameArt.burst
--     already skip motion; never use TweenService here)
--   * colours: the identity colour from UI.GameColors, the UI.Colors tokens, and raw colours only inside the COLORS table
--   * the message shape for ctx.send / ctx.sendArcade and the 30 Hz limit (see sendLive)

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local GameCopy = require(game.ReplicatedStorage.Shared.GameCopy)
local GameArt = require(script.Parent.Parent.GameArt)
local GameFx = require(script.Parent.Parent.GameFx)
local Sfx = require(script.Parent.Parent.Sfx)
local UI = require(script.Parent.Parent.UI)

-- REPLACE: the game's internal name (the key in Config.GameNames) and its sheet in art/games/manifest.json. The sheet is the
-- game's own and holds at least the rects hero, target, hazard and effect (gamekit.spec, item 'asset-sheet').
local GAME_TYPE = "TemplateGame"
local SHEET = "templateGame"
local COPY = "templateGame" -- GameCopy.<COPY>: intro, point, nearMiss and the other flash words

-- Raw colours live here and only here (gamekit.spec 'no-raw-colours'); everything else uses UI.Colors tokens.
-- REPLACE: colours for the objects (a fruit, a ball). The stage, text and bezel use tokens.
local COLORS = {
	hazard = Color3.fromRGB(255, 90, 90),
	nearMiss = Color3.fromRGB(255, 230, 120),
}

local ROUND_SECONDS = 60 -- REPLACE: a Config.<GameType> value (tunables never live in the screen)
local SEND_GAP = 1 / Config.GameShell.ArcadeSendHz -- seconds: live input goes out at most ArcadeSendHz (30) times a second
local COMBO_FROM = 3 -- REPLACE: a combo shows only where it suits the game (Daniel, 2026-11-04)

return {
	mount = function(shell: any, ctx: any)
		assert(Config.Payouts[GAME_TYPE], "REPLACE: register " .. GAME_TYPE .. " in Config (docs/ui/new-arcade-game-checklist.md)")
		local copy = GameCopy[COPY] -- REPLACE: add GameCopy.templateGame (intro, point, nearMiss) before the first run
		local identity = UI.GameColors[shell.start.gameType] or UI.Colors.Text

		-- HUD: score and time stats, filled by the game. They sit in the strips of the frame, never over the field.
		local scorePill = shell:addPill("star", 0)
		local timePill = shell:addPill("timer", ROUND_SECONDS)

		-- Stage: a field inside shell.body with a far layer (dark sky or back wall) and a near layer (floor with a lit edge).
		-- REPLACE with the shared GameArt backdrop once the K2 slice lands.
		local field = UI.make("Frame", {
			Name = "Field",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = UI.Colors.Ink,
			ClipsDescendants = true,
			Parent = shell.body,
		}, { UI.corner(8) })
		UI.make("Frame", {
			Name = "FarLayer",
			Size = UDim2.fromScale(1, 0.7),
			BackgroundColor3 = UI.Colors.Panel,
			BorderSizePixel = 0,
			ZIndex = 1,
			Parent = field,
		})
		local near = UI.make("Frame", {
			Name = "NearLayer",
			Position = UDim2.fromScale(0, 0.7),
			Size = UDim2.fromScale(1, 0.3),
			BackgroundColor3 = UI.Colors.Outline,
			BorderSizePixel = 0,
			ZIndex = 2,
			Parent = field,
		})
		UI.make("Frame", { Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = identity, BorderSizePixel = 0, ZIndex = 3, Parent = near })

		-- Hero: the thing the player controls, from the game's sheet. The fallback colour shows until the art is uploaded.
		local hero = GameArt.sprite(field, SHEET, "hero", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.9),
			Size = UDim2.fromOffset(64, 64),
			ZIndex = 5,
			fallback = identity,
		})

		local score, combo, timeLeft, lastSend = 0, 0, ROUND_SECONDS, 0
		local running, finished, alive = false, false, true -- alive: false once destroy ran, so delayed callbacks do nothing

		-- ctx.send is the reliable event (a result, a turn, "done"); ctx.sendArcade is the unreliable live channel (a paddle
		-- position). Both carry a plain table the server validates. Live input goes through sendLive, at most 30 Hz.
		local function sendLive(payload: { [string]: any })
			local now = os.clock()
			if now - lastSend >= SEND_GAP then
				lastSend = now
				ctx.sendArcade(payload)
			end
		end

		-- One scoring event: burst, score pop, sound and combo (every scoring event gets all of these). On the retro shell
		-- shell:score(value, at) does the pop, the burst, the game's named sound, the shared hit punch and a phone tap in one call.
		-- Pass { big = true } as the fifth argument only for a rare big hit (a hold game gets a short pause); { other = true } for a pal's score.
		local function onScore(x: number, y: number, value: number)
			score += value
			combo += 1
			if scorePill then
				scorePill.set(score)
			end
			GameArt.burst(field, x, y, nil, 8, 16)
			GameArt.scorePop(field, "+" .. value, x, y, if combo >= COMBO_FROM then COLORS.nearMiss else UI.Colors.Text, 26 + math.min(combo, 6) * 2)
			Sfx.play("Point", 0.5, 1 + math.min(combo, 8) * 0.03)
			if combo >= COMBO_FROM then
				shell:flash(GameCopy.streak(combo), identity)
			end
			GameFx.tween(hero, 0.12, { Size = UDim2.fromOffset(72, 72) }) -- a pop on contact; reduced motion jumps to the end
			task.delay(0.12, function()
				if alive and hero:IsDescendantOf(game) then
					GameFx.tween(hero, 0.12, { Size = UDim2.fromOffset(64, 64) })
				end
			end)
		end

		-- Near miss: a hazard passed within reach. Not a score; a word and a soft sound (only where it suits the game).
		local function onNearMiss()
			shell:flash(copy.nearMiss, COLORS.nearMiss)
			Sfx.play("Denied", 0.25, 1.3)
		end

		local function onFail()
			combo = 0
			Sfx.play("Stun", 0.6)
			shell:flash(copy.fail or "Ouch!", COLORS.hazard)
		end

		local function finish()
			if finished then
				return
			end
			finished = true
			running = false
			ctx.send({ done = true }) -- the server decides the result; the client never sends a score it computed
		end

		local conn = RunService.RenderStepped:Connect(function(dt)
			if not running or finished then
				return
			end
			timeLeft = math.max(0, timeLeft - dt)
			if timePill then
				timePill.set(math.ceil(timeLeft))
			end
			-- REPLACE: move the hero, spawn and move targets and hazards, call onScore / onNearMiss / onFail
			if timeLeft <= 0 then
				finish()
			end
		end)

		shell:setFooter(copy.footer or "") -- REPLACE: the controls line and the ticket rate, built from Config.Payouts[GAME_TYPE]
		shell:setStatus(copy.intro)
		-- the pictograms follow the device the player is using (GameCopy.pictos knows "touch" and "keys")
		local device = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "touch" else "keys"
		shell:intro({ device = device }, function()
			running = true
		end)

		local _unused = { sendLive = sendLive, onScore = onScore, onNearMiss = onNearMiss, onFail = onFail } -- REPLACE: wire these up

		return {
			onState = function(data: any)
				-- REPLACE: the server's first state (seed, countdown) and later state updates
				if data.done then
					finished = true
					running = false
				end
			end,
			destroy = function()
				alive = false
				conn:Disconnect()
			end,
		}
	end,
}
