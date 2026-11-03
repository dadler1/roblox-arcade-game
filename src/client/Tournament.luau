--!nonstrict
-- The mog tournament banner (docs/arcade-plan.md section 3c): a card when a
-- sign-up opens (with the pitch line and Join / Not now), then a slim pill with
-- the timer and Join or Leave, then the player's own status through the
-- bracket and the Flex they won. Players who aren't in it see only the card
-- and the pill while sign-up is open; the bracket is on the arena's big screen.
-- Everything shown comes from the server (TournamentState); nothing is typed.

local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local AuraRules = require(Shared.AuraRules)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Doors = require(script.Parent.Doors)
local Sfx = require(script.Parent.Sfx)
local UI = require(script.Parent.UI)

local Tournament = {}

local player = Players.LocalPlayer
local gui: ScreenGui
local banner: Frame? = nil
local timerLabel: TextLabel? = nil
local state: any = nil -- the last TournamentState
local endAt = 0 -- when sign-up closes, on this client's clock
local expanded = false -- the full card is showing
local expandToken = 0

local CARD_SECONDS = Config.Tournament.CardSeconds -- how long the full card stays before it shrinks to the pill
-- The banner's top edge: below the doors, the toasts and the first-steps hint.
local function bannerTop(): number
	return Doors.below() + (Config.Tournament.BannerTop - 70)
end

local function clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return ("%d:%02d"):format(s // 60, s % 60)
end

local function clearBanner()
	if banner then
		banner:Destroy()
	end
	banner = nil
	timerLabel = nil
end

local function send(join: boolean)
	Net.event("TournamentJoin"):FireServer(join)
end

local function rewardText(reward: any): string?
	if not reward then
		return nil
	end
	if reward.flex > 0 then
		return ("+%d Flex (total %d)"):format(reward.flex, reward.total)
	end
	return "Daily Flex limit reached"
end

-- The one-line text for the pill.
local function lineFor(msg: any, card: boolean?): string
	if msg.phase == "signup" then
		local left = clock(endAt - os.clock())
		if card then
			return ("Sign-up closes in %s · %d of %d in"):format(left, msg.count, msg.spots)
		end
		if msg.joined then
			return ("You're in · %s · %d/%d"):format(left, msg.count, msg.spots)
		end
		return ("Aura Tournament · %s · %d/%d in"):format(left, msg.count, msg.spots)
	end
	local text = msg.status or "The Aura Tournament is on!"
	local reward = rewardText(msg.reward)
	if msg.phase == "results" and reward then
		text = text .. " " .. reward
	end
	return text
end

local function frame(height: number): Frame
	-- On a narrow screen (a phone in portrait) the menu column runs down the left edge, so the
	-- banner keeps to the right of it; elsewhere it is centred.
	local camera = workspace.CurrentCamera
	local narrow = camera ~= nil and camera.ViewportSize.X < 600
	return UI.make("Frame", {
		Name = "TournamentBanner",
		AnchorPoint = if narrow then Vector2.new(1, 0) else Vector2.new(0.5, 0),
		Position = if narrow then UDim2.new(1, -8, 0, bannerTop()) else UDim2.new(0.5, 0, 0, bannerTop()),
		Size = if narrow then UDim2.new(1, -94, 0, height) else UDim2.new(0.94, 0, 0, height),
		BackgroundColor3 = UI.Colors.Panel,
		Parent = gui,
	}, { UI.corner(16), UI.stroke(UI.Colors.Accent, 2), UI.padding(8), UI.make("UISizeConstraint", { MaxSize = Vector2.new(380, 300) }) })
end

local function render()
	clearBanner()
	local msg = state
	if not msg or msg.phase == "idle" then
		return
	end
	local signup = msg.phase == "signup"
	if signup and not msg.joined and expanded then
		-- The full card: the pitch and a clear way in or out.
		-- The policy's second consent text (PA-2.1): a tournament never moves aura. Shown whenever the take between friends is on.
		local noTake = AuraRules.stakeLine() ~= nil
		local card = frame(if noTake then 186 else 160)
		UI.label({ Name = "Heading", Size = UDim2.new(1, 0, 0, 28), Text = "AURA TOURNAMENT", TextColor3 = UI.Colors.Accent, MaxTextSize = 24, Parent = card })
		timerLabel = UI.label({
			Name = "Line",
			Position = UDim2.fromOffset(0, 30),
			Size = UDim2.new(1, 0, 0, 22),
			Text = lineFor(msg, true),
			Font = UI.BodyFont,
			MaxTextSize = 18,
			Parent = card,
		})
		UI.label({
			Name = "Pitch",
			Position = UDim2.fromOffset(0, 54),
			Size = UDim2.new(1, 0, 0, 38),
			Text = msg.pitch,
			Font = UI.BodyFont,
			TextColor3 = UI.Colors.Muted,
			TextWrapped = true,
			MaxTextSize = 16,
			Parent = card,
		})
		if noTake then
			UI.label({
				Name = "NoTake",
				Position = UDim2.fromOffset(0, 96),
				Size = UDim2.new(1, 0, 0, 22),
				Text = "No aura is taken in tournaments.",
				Font = UI.BodyFont,
				TextColor3 = UI.Colors.Muted,
				MaxTextSize = 16,
				MinTextSize = 16,
				Parent = card,
			})
		end
		UI.chunkyButton(card, {
			role = "primary",
			text = "Join",
			anchorPoint = Vector2.new(0, 1),
			position = UDim2.fromScale(0, 1),
			size = UDim2.new(0.5, -4, 0, 44),
			maxTextSize = 22,
			onClick = function()
				send(true)
				expanded = false
				render()
			end,
		})
		UI.chunkyButton(card, {
			role = "quiet",
			text = "Not now",
			anchorPoint = Vector2.new(1, 1),
			position = UDim2.fromScale(1, 1),
			size = UDim2.new(0.5, -4, 0, 44),
			maxTextSize = 22,
			onClick = function()
				expanded = false
				render()
			end,
		})
		banner = card
		return
	end

	-- The pill: one line and, when it applies, Join or Leave.
	local button = nil
	if signup and not msg.joined then
		button = { text = "Join", role = "primary", join = true }
	elseif msg.canLeave then
		button = { text = "Leave", role = "quiet", join = false }
	end
	if not signup and not msg.joined and not msg.status then
		return -- the bracket is on the big screen; nothing to tell this player
	end
	local pill = frame(60)
	timerLabel = UI.label({
		Name = "Line",
		Size = UDim2.new(1, if button then -100 else 0, 1, 0),
		Text = lineFor(msg),
		Font = UI.BodyFont,
		TextWrapped = true,
		MaxTextSize = 18,
		Parent = pill,
	})
	if button then
		UI.chunkyButton(pill, {
			role = button.role,
			text = button.text,
			anchorPoint = Vector2.new(1, 0.5),
			position = UDim2.fromScale(1, 0.5),
			size = UDim2.fromOffset(92, 44),
			maxTextSize = 22,
			onClick = function()
				send(button.join)
			end,
		})
	end
	banner = pill
end

local function onState(msg: any)
	if type(msg) ~= "table" or msg.kind ~= "state" then
		return
	end
	local wasOpen = state ~= nil and state.phase == "signup"
	state = msg
	if msg.phase == "signup" then
		endAt = os.clock() + (msg.closesIn or 0)
		if msg.fresh or (not wasOpen and not msg.joined) then
			if msg.fresh then
				Sfx.play("Collect", 0.6, 1.2)
			end
			expanded = true
			expandToken += 1
			local token = expandToken
			task.delay(CARD_SECONDS, function()
				if token == expandToken and expanded then
					expanded = false
					render()
				end
			end)
		end
	else
		expanded = false
	end
	render()
end

-- True while the full sign-up card is up (not the slim pill): reward toasts wait for it.
function Tournament.cardOpen(): boolean
	return banner ~= nil and expanded and state ~= nil and state.phase == "signup" and not state.joined
end

function Tournament.start()
	if gui then
		return
	end
	gui = UI.make("ScreenGui", { Name = "Tournament", ResetOnSpawn = false, DisplayOrder = 11, Parent = player:WaitForChild("PlayerGui") })
	Doors.onChanged(function() -- the banner stays under the doors when one appears or the screen turns
		local shown: any = (player.PlayerGui :: any):FindFirstChild("TournamentBanner", true)
		if shown then
			shown.Position = UDim2.new(shown.Position.X.Scale, shown.Position.X.Offset, 0, bannerTop())
		end
	end)
	Net.event("TournamentState").OnClientEvent:Connect(onState)
	-- Rotating the device or resizing the window re-lays the banner out.
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(render)
	end
	-- The timer counts down on this client between server pushes.
	task.spawn(function()
		while true do
			task.wait(0.5)
			if timerLabel and timerLabel.Parent and state and state.phase == "signup" then
				timerLabel.Text = lineFor(state, expanded and not state.joined)
			end
		end
	end)
end

return Tournament
