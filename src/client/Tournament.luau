--!nonstrict
-- The mog tournament banner (docs/arcade-plan.md section 3c): a compact strip at the top of the screen, right under the doors,
-- when a sign-up opens (the name, the time left and Join), then a slimmer one-line form with the timer and Join or Leave, then
-- the player's own status through the bracket and the Flex they won. Players who aren't in it see only the strip while sign-up
-- is open; the bracket is on the arena's big screen. The strip has an X (and a swipe up) that puts it away until the next
-- tournament; it hides itself when sign-up closes. Everything shown comes from the server (TournamentState); nothing is typed.
-- While a game screen is open the banner shrinks to a thin one-line CHIP in the free corner its shell reserves for it
-- (ArcadeShell's or GameShell's TournamentChipSlot, geometry in shared/ArcadeLayout or, for the board games, shared/GameLayout): the banner never lies on the play field, the strips or the
-- intro card, and comes back when the game closes. Nothing about the tournament itself changes.
-- Layout numbers: shared/TournamentLayout (tests/specs/tournamentlayout.spec.luau).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = game.ReplicatedStorage.Shared
local AuraRules = require(Shared.AuraRules)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local ArcadePalette = require(Shared.ArcadePalette)
local TournamentChipRules = require(Shared.TournamentChipRules)
local TournamentLayout = require(Shared.TournamentLayout)
local Doors = require(script.Parent.Doors)
local Results = require(script.Parent.Results)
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
local dismissed = false -- the player put the banner away (X or swipe): until the next tournament or the results
local lapsed = false -- the sign-up window ran out on this client's clock before the server said so
local slid = false -- the banner has slid in for this showing
local chipSlot: Frame? = nil -- the open arcade game's reserved corner (nil: no arcade game is open)
local chipMode = false -- the banner on screen is the chip
local chipLinks: { RBXScriptConnection } = {}

local CARD_SECONDS = Config.Tournament.CardSeconds -- how long the full card stays before it shrinks to the pill
local SWIPE_PX = 24 -- an upward drag this long dismisses the banner
local SLIDE_SECONDS = 0.15

-- The banner's top edge: on a wide or landscape screen it docks at the top edge between the readout and the doors' row (60 to 80 px,
-- not over the avatar), else it sits right under the doors row (TournamentLayout.top). Toasts and the first-steps hint drop below the
-- banner while it shows (Doors.setTopExtra), so nothing stacks on it.
local bannerSpan = { x = 0, w = 0 } -- the banner's { x, w } on screen
local bannerDocked = false -- the banner on screen sits in the top strip (its text splits in two lines)
local bannerReserve = 0 -- px the banner on screen keeps for the toasts and hints under it (TournamentLayout.reserve)

local function bannerTop(): number
	return Doors.belowDoors()
end

local function viewport(): { w: number, h: number }
	local camera = workspace.CurrentCamera
	local size = if camera then camera.ViewportSize else Vector2.new(1920, 1080)
	return { w = size.X, h = size.Y }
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
	chipMode = false
	for _, link in chipLinks do
		link:Disconnect()
	end
	table.clear(chipLinks)
	Doors.setTopExtra(0)
	Doors.setBanner(nil)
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

-- The one-line text for the banner.
local function lineFor(msg: any, card: boolean?, split: boolean?): string
	if msg.phase == "signup" then
		local left = clock(endAt - os.clock())
		if card then
			return ("%s · %d/%d in"):format(left, msg.count, msg.spots)
		end
		return TournamentLayout.pillLine(msg.joined == true, left, msg.count, msg.spots, split == true)
	end
	local text = msg.status or "The Aura Tournament is on!"
	local reward = rewardText(msg.reward)
	if msg.phase == "results" and reward then
		text = text .. " " .. reward
	end
	return text
end

-- The chip's one line: short, because the corner is about 100 px wide.
local function chipLine(msg: any): string
	return TournamentChipRules.line(msg.phase, msg.joined == true, clock(endAt - os.clock()), msg.status)
end

-- The chip's frame in the arcade's own look: a hard-edged pixel plate with stepped corners (3 px steps, the shell's art grid), a night
-- fill and a cyan edge; no UICorner and no UIStroke (R-0033: no round shapes or outlines on an arcade screen). Sized by its parent.
local function pixelPlate(parent: Frame)
	local PX = 3
	local function piece(name: string, color: Color3, position: UDim2, size: UDim2)
		UI.make("Frame", { Name = name, BackgroundColor3 = color, BorderSizePixel = 0, Position = position, Size = size, ZIndex = 1, Parent = parent })
	end
	local night, edge = ArcadePalette.Night, ArcadePalette.Cyan
	piece("FillWide", night, UDim2.new(0, PX, 0, 0), UDim2.new(1, -2 * PX, 1, 0))
	piece("FillTall", night, UDim2.new(0, 0, 0, PX), UDim2.new(1, 0, 1, -2 * PX))
	piece("EdgeTop", edge, UDim2.new(0, PX, 0, 0), UDim2.new(1, -2 * PX, 0, PX))
	piece("EdgeBottom", edge, UDim2.new(0, PX, 1, -PX), UDim2.new(1, -2 * PX, 0, PX))
	piece("EdgeLeft", edge, UDim2.new(0, 0, 0, PX), UDim2.new(0, PX, 1, -2 * PX))
	piece("EdgeRight", edge, UDim2.new(1, -PX, 0, PX), UDim2.new(0, PX, 1, -2 * PX))
	piece("StepTL", edge, UDim2.new(0, PX, 0, PX), UDim2.fromOffset(PX, PX))
	piece("StepTR", edge, UDim2.new(1, -2 * PX, 0, PX), UDim2.fromOffset(PX, PX))
	piece("StepBL", edge, UDim2.new(0, PX, 1, -2 * PX), UDim2.fromOffset(PX, PX))
	piece("StepBR", edge, UDim2.new(1, -2 * PX, 1, -2 * PX), UDim2.fromOffset(PX, PX))
end

-- The player puts the banner away: it slides up and is gone until the next tournament (or the results). Reduced motion: at once.
local function dismiss()
	if dismissed or not banner then
		return
	end
	dismissed = true
	expanded = false
	expandToken += 1
	local leaving = banner
	leaving.Name = "TournamentBannerLeaving" -- the Doors listener leaves it alone
	banner = nil
	timerLabel = nil
	Doors.setTopExtra(0)
	Doors.setBanner(nil)
	if UI.reducedMotion() then
		leaving:Destroy()
		return
	end
	local tween = TweenService:Create(
		leaving,
		TweenInfo.new(SLIDE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ Position = leaving.Position - UDim2.fromOffset(0, leaving.AbsoluteSize.Y + bannerTop()) }
	)
	tween.Completed:Once(function()
		leaving:Destroy()
	end)
	tween:Play()
end

-- Swiping up on the banner dismisses it too (a tap on the X always works). The drag is followed on UserInputService, so it still
-- counts when the finger leaves the strip; a mouse needs the button held.
local function enableSwipe(frame: Frame)
	local tracking: InputObject? = nil
	local startY = 0
	local began = frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			tracking = input
			startY = input.Position.Y
		end
	end)
	local changed = UserInputService.InputChanged:Connect(function(input)
		local drag = tracking
		if not drag then
			return
		end
		local same = input == drag
			or (
				drag.UserInputType == Enum.UserInputType.MouseButton1
				and input.UserInputType == Enum.UserInputType.MouseMovement
				and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
			)
		if same and startY - input.Position.Y >= SWIPE_PX then
			tracking = nil
			dismiss()
		end
	end)
	local ended = UserInputService.InputEnded:Connect(function(input)
		if input == tracking then
			tracking = nil
		end
	end)
	frame.Destroying:Once(function()
		began:Disconnect()
		changed:Disconnect()
		ended:Disconnect()
	end)
end

-- A challenge card (client/Mog) is a decision with a clock on it, and the results card is what the player came to read: the banner
-- steps aside while either is up rather than lie under it (TournamentChipRules.steppedAside; card ed225d).
local function stepAside()
	if banner then
		local show = not TournamentChipRules.steppedAside(
			player.PlayerGui:FindFirstChild("MogCard", true) ~= nil,
			Results.isOpen(),
			player.PlayerGui:FindFirstChild("MogHud") ~= nil
		)
		banner.Visible = show
		Doors.setTopExtra(if show and not chipMode then bannerReserve else 0) -- hidden, or the chip, it keeps no space
		if not show or chipMode then
			Doors.setBanner(nil)
		else
			Doors.setBanner(bannerSpan)
		end
	end
end

local function place(object: GuiObject, rect: { x: number, y: number, w: number, h: number })
	object.Position = UDim2.fromOffset(rect.x, rect.y)
	object.Size = UDim2.fromOffset(rect.w, rect.h)
end

-- The frame: the layout's banner rect (docked at the top edge, or a strip under the doors), with the X in its corner.
local function frame(rects: any): Frame
	local r = rects.banner
	local f = UI.make("Frame", {
		Name = "TournamentBanner",
		AnchorPoint = if rects.docked then Vector2.zero else Vector2.new(0.5, 0),
		Position = if rects.docked then UDim2.fromOffset(r.x, r.y) else UDim2.new(0.5, 0, 0, r.y),
		Size = UDim2.fromOffset(r.w, r.h),
		BackgroundColor3 = UI.Colors.Panel,
		Active = true, -- takes the swipe, and a tap on it does not fall through to the world
		Parent = gui,
	}, { UI.corner(16), UI.stroke(UI.Colors.Accent, 2) })
	UI.closeButton(f, { onClick = dismiss })
	enableSwipe(f)
	if not UI.reducedMotion() and not slid then
		slid = true
		local home = f.Position
		f.Position = home - UDim2.fromOffset(0, r.h + r.y)
		TweenService:Create(f, TweenInfo.new(SLIDE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = home }):Play()
	end
	bannerReserve = TournamentLayout.reserve(rects, Doors.belowDoors())
	Doors.setTopExtra(bannerReserve) -- toasts and hints below the banner drop under it
	bannerSpan = { x = r.x, w = r.w }
	Doors.setBanner(bannerSpan) -- ...and take its axis and width
	bannerDocked = rects.docked
	return f
end

local function render()
	clearBanner()
	local msg = state
	if not msg or msg.phase == "idle" or dismissed or lapsed then
		slid = false
		return
	end
	local signup = msg.phase == "signup"
	local slot = chipSlot
	local mode = TournamentChipRules.mode(slot ~= nil and slot:IsDescendantOf(game), slot ~= nil and slot.Visible, msg.phase, msg.joined == true, msg.status)
	if mode == "hidden" then
		return -- a game is open and its shell found no room (or there is nothing to say): nothing until the game closes
	end
	if mode == "chip" and slot then
		-- An arcade game is open: only the thin chip, in the corner its shell reserved.
		local chip = UI.make("Frame", {
			Name = "TournamentChip",
			BackgroundTransparency = 1,
			Active = false, -- taps go through to the game
			Parent = gui,
		})
		pixelPlate(chip)
		-- The chip lies over the shell's panel, stage art and strip by design (it sits in a free corner of them); the layout spec keeps
		-- its slot clear of the field, stats, pads, Leave and the intro card.
		chip:SetAttribute("IntendedOverlap", "tournament chip in the free corner the shell reserved, over its panel and strip")
		local function follow()
			local at, size = slot.AbsolutePosition, slot.AbsoluteSize
			chip.Position = UDim2.fromOffset(at.X, at.Y)
			chip.Size = UDim2.fromOffset(size.X, size.Y)
		end
		follow()
		table.insert(chipLinks, slot:GetPropertyChangedSignal("AbsolutePosition"):Connect(follow))
		table.insert(chipLinks, slot:GetPropertyChangedSignal("AbsoluteSize"):Connect(follow))
		local line = UI.label({
			Name = "Line",
			Text = chipLine(msg),
			Font = UI.BodyFont,
			TextColor3 = ArcadePalette.Paper,
			MaxTextSize = 18,
			MinTextSize = Config.UIKit.MinText,
			ZIndex = 2,
			Parent = chip,
		})
		line.Position = UDim2.fromOffset(6, 0)
		line.Size = UDim2.new(1, -12, 1, 0)
		line.TextTruncate = Enum.TextTruncate.AtEnd
		timerLabel = line
		banner = chip
		chipMode = true
		stepAside()
		return
	end
	local view = viewport()
	if signup and not msg.joined and expanded then
		-- The full card: the name, the time left and the count, and a clear way in. The policy's second consent text (PA-2.1): a
		-- tournament never moves aura. Shown whenever the take between friends is on.
		local noTake = AuraRules.stakeLine() ~= nil
		local rects = TournamentLayout.compute(view, bannerTop(), "card", true, noTake)
		local card = frame(rects)
		local heading = UI.label({
			Name = "Heading",
			Text = "AURA TOURNAMENT",
			TextColor3 = UI.Colors.Accent,
			MaxTextSize = 24,
			MinTextSize = Config.UIKit.MinText,
			Parent = card,
		})
		heading.TextXAlignment = Enum.TextXAlignment.Left
		place(heading, rects.heading)
		local line = UI.label({
			Name = "Line",
			Text = lineFor(msg, true),
			Font = UI.BodyFont,
			MaxTextSize = 18,
			MinTextSize = Config.UIKit.MinText,
			Parent = card,
		})
		line.TextXAlignment = Enum.TextXAlignment.Left
		place(line, rects.line)
		timerLabel = line
		if noTake then
			local note = UI.label({
				Name = "NoTake",
				Text = "No aura is taken.",
				Font = UI.BodyFont,
				TextColor3 = UI.Colors.Muted,
				MaxTextSize = 16,
				MinTextSize = Config.UIKit.MinText,
				Parent = card,
			})
			note.TextXAlignment = Enum.TextXAlignment.Left
			place(note, rects.note)
		end
		local join = UI.chunkyButton(card, {
			role = "primary",
			text = "Join",
			maxTextSize = 22,
			onClick = function()
				send(true)
				expanded = false
				render()
			end,
		})
		join.Name = "Join"
		place(join, rects.join)
		banner = card
		stepAside()
		return
	end

	-- The pill: one line and, when it applies, Join or Leave.
	local button = nil
	if signup and not msg.joined then
		button = { text = "Join", role = "primary", join = true }
	elseif msg.canLeave then
		button = { text = "Leave", role = "secondary", join = false }
	end
	if not signup and not msg.joined and not msg.status then
		return -- the bracket is on the big screen; nothing to tell this player
	end
	local rects = TournamentLayout.compute(view, bannerTop(), "pill", button ~= nil)
	local pill = frame(rects)
	local line = UI.label({
		Name = "Line",
		Text = lineFor(msg, false, rects.docked),
		Font = UI.BodyFont,
		TextWrapped = true,
		MaxTextSize = 18,
		MinTextSize = Config.UIKit.MinText,
		Parent = pill,
	})
	line.TextXAlignment = Enum.TextXAlignment.Left
	place(line, rects.line)
	timerLabel = line
	if button then
		local b = UI.chunkyButton(pill, {
			role = button.role,
			text = button.text,
			maxTextSize = 22,
			onClick = function()
				send(button.join)
			end,
		})
		b.Name = button.text
		place(b, rects.join)
	end
	banner = pill
	stepAside()
end

local function onState(msg: any)
	if type(msg) ~= "table" or msg.kind ~= "state" then
		return
	end
	local wasOpen = state ~= nil and state.phase == "signup"
	local phaseChanged = state == nil or state.phase ~= msg.phase
	state = msg
	lapsed = false
	if msg.phase == "signup" then
		endAt = os.clock() + (msg.closesIn or 0)
		if msg.fresh or (not wasOpen and not msg.joined) then
			dismissed = false -- a new tournament shows again
			slid = false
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
		if phaseChanged and (msg.phase == "idle" or msg.phase == "results") then
			dismissed = false -- the champion line and the Flex won are worth seeing; idle resets for the next tournament
		end
	end
	render()
end

-- Puts the banner away until the next tournament: what the X and the swipe do (Studio checks call it too).
Tournament.dismiss = dismiss

-- True while the full sign-up card is up (not the slim pill): reward toasts wait for it.
function Tournament.cardOpen(): boolean
	return banner ~= nil and not chipMode and expanded and state ~= nil and state.phase == "signup" and not state.joined
end

function Tournament.start()
	if gui then
		return
	end
	gui = UI.make("ScreenGui", { Name = "Tournament", ResetOnSpawn = false, DisplayOrder = 11, Parent = player:WaitForChild("PlayerGui") })
	Doors.onChanged(function() -- the banner stays under the doors when one appears or the screen turns
		local shown: any = (player.PlayerGui :: any):FindFirstChild("TournamentBanner", true)
		if shown then
			shown.Position = UDim2.new(shown.Position.X.Scale, shown.Position.X.Offset, 0, TournamentLayout.top(viewport(), bannerTop()))
		end
		-- a toast that was already up when the banner arrived (or went) moves to the slot below it
		local toasts = player.PlayerGui:FindFirstChild("Toasts")
		if toasts then
			for _, name in { "Toast", "QuestToast", "AuraToast" } do
				local toast: any = toasts:FindFirstChild(name)
				if toast then
					Doors.placeToast(toast, nil, nil, name == "AuraToast") -- the same spot rule as when it was made
				end
			end
		end
	end)
	Results.changed:Connect(stepAside) -- the card opens or closes: the banner follows at once, not at the next half-second tick
	-- The clash overlay opens or closes: the banner follows at once too.
	local playerGui = player:WaitForChild("PlayerGui")
	playerGui.ChildAdded:Connect(function(child)
		if child.Name == "MogHud" then
			stepAside()
		end
	end)
	playerGui.ChildRemoved:Connect(function(child)
		if child.Name == "MogHud" then
			stepAside()
		end
	end)
	Net.event("TournamentState").OnClientEvent:Connect(onState)
	-- An arcade game opens (its shell adds the reserved corner) or closes (the corner goes): the banner turns into the chip or back.
	task.spawn(function()
		local gameGui = player:WaitForChild("PlayerGui"):WaitForChild("Game")
		local function adopt(slot: Instance)
			if slot.Name ~= "TournamentChipSlot" or not slot:IsA("Frame") then
				return
			end
			chipSlot = slot
			slot.Destroying:Once(function()
				if chipSlot == slot then
					chipSlot = nil
					render()
				end
			end)
			render()
		end
		gameGui.DescendantAdded:Connect(adopt)
		for _, existing in gameGui:GetDescendants() do
			adopt(existing)
		end
	end)
	-- Rotating the device or resizing the window re-lays the banner out.
	local camera = workspace.CurrentCamera
	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(render)
	end
	-- The timer counts down on this client between server pushes; a sign-up that ran out hides its banner even if the next push is late.
	task.spawn(function()
		while true do
			task.wait(0.5)
			stepAside()
			if state and state.phase == "signup" then
				if os.clock() > endAt + 1 then
					if not lapsed then
						lapsed = true
						expanded = false
						render()
					end
				elseif timerLabel and timerLabel.Parent then
					timerLabel.Text = if chipMode then chipLine(state) else lineFor(state, expanded and not state.joined, bannerDocked)
				end
			end
		end
	end)
end

return Tournament
