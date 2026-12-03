--!nonstrict
-- Client entry point: HUD, seat panels, game screens, results, menus,
-- chat announcements and the spinning prize wheel decoration.

local Players = game:GetService("Players")
local TextChatService = game:GetService("TextChatService")
local TextService = game:GetService("TextService")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local PityRules = require(Shared.PityRules)
local Net = require(Shared.Net)
local ArcadeKit = require(Shared.ArcadeKit)
local ToastQueue = require(Shared.ToastQueue)
local CornerMarks = require(Shared.CornerMarks)
local PetMilestones = require(Shared.PetMilestones)
local Catalog = require(Shared.Catalog)
local ArcadeLook = require(script.Parent.ArcadeLook)
local AuraChip = require(script.Parent.AuraChip)
local AuraTags = require(script.Parent.AuraTags)
local Boards = require(script.Parent.Boards)
local Doors = require(script.Parent.Doors)
local Progress = require(script.Parent.Progress)
local Results = require(script.Parent.Results)
local WaitingPanel = require(script.Parent.WaitingPanel)
local FirstHint = require(script.Parent.FirstHint)
local GameShell = require(script.Parent.GameShell)
local Gift = require(script.Parent.Gift)
local DoorLayout = require(Shared.DoorLayout)
local HudStepAside = require(Shared.HudStepAside)
local Menus = require(script.Parent.Menus)
local Modal = require(script.Parent.Modal)
local Icons = require(script.Parent.Icons)
local Perks = require(script.Parent.Perks)
local FriendPins = require(script.Parent.FriendPins)
local Mog = require(script.Parent.Mog)
local BumperDrive = require(script.Parent.BumperDrive)
local Quests = require(script.Parent.Quests)
local Tournament = require(script.Parent.Tournament)
local Sfx = require(script.Parent.Sfx)
local Sprint = require(script.Parent.Sprint)
local State = require(script.Parent.State)
local UI = require(script.Parent.UI)
local VenueWheel = require(script.Parent.VenueWheel)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

Sprint.start()
ArcadeLook.start()
require(script.Parent.PlayerSettings).start() -- the saved volumes, calm motion, camera style and vibration (R-0083); applies the defaults until the first Profile push
require(script.Parent.TelemetryCollector).start() -- live telemetry P2: sends nothing unless the server picked this player and Config.Telemetry.ClientReports is true

local GameUIs: { [string]: any } = {
	Checkers = require(script.Parent.Games.Checkers),
	Mancala = require(script.Parent.Games.Mancala),
	FourInRow = require(script.Parent.Games.FourInRow),
	Snake = require(script.Parent.Games.Snake),
	SpellVolley = require(script.Parent.Games.SpellVolley),
	BrickBuddies = require(script.Parent.Games.BrickBuddies),
	SnackDrop = require(script.Parent.Games.SnackDrop),
	BasketToss = require(script.Parent.Games.BasketToss),
	RunEscape = require(script.Parent.Games.RunEscape),
	MountainRacers = require(script.Parent.Games.MountainRacers),
	FizzFloat = require(script.Parent.Games.FizzFloat),
	MoleMallet = require(script.Parent.Games.MoleMallet),
	BottleSplash = require(script.Parent.Games.BottleSplash),
	TowerStack = require(script.Parent.Games.TowerStack),
	SnackTray = require(script.Parent.Games.SnackTray),
}

-- HUD ---------------------------------------------------------------------------

-- The player list isn't used and catches taps meant for the HUD. The
-- backpack stays on for snack bar items.
local StarterGui = game:GetService("StarterGui")
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

local hud: ScreenGui = UI.make("ScreenGui", { Name = "Hud", ResetOnSpawn = false, Parent = playerGui })

-- The HUD (docs/ui/hud-doors.md): the ticket readout with the shop "+" docked on its end at the top left (the aura shows on
-- the plate over the head; client/AuraChip keeps only its +N pulse and toasts), a row of sticker doors (client/Doors) in the top-right corner and Spin!, Gift and
-- Goals at the bottom, inside the thumb zones. Nothing here moves at rest.
local function shopOffered(): boolean
	-- the plus beside the ticket count is there whenever purchases are allowed for this player (not restricted); it used to wait
	-- until the player owned a prize (Daniel, 2026-11-02: the way to buy more tickets is always there)
	return player:GetAttribute("ShopRestricted") == false
end

-- The ticket readout: a gold stub showing the count. It is not a button. With the shop "+" docked on its end it is one cluster whose
-- size follows the screen class (DoorLayout.readout: 136x44 and a 44 px "+" on a phone, 170x55 and 55 px on a tablet, T5 UI-05).
-- buildReadout makes both again when the class changes (a window resize, a device switch); it keeps the count and
-- whether the "+" shows; refreshReadout (below) decides when, and waits while a results card has tickets flying to the counter.
local ticketStub: any
local ticketButton: Frame
local plusAction: any
local readoutKind: string? = nil -- the Config.UIKit.Stubs name the readout was built at ("hud" or "hudTablet")
local applyHud -- (below) puts every HUD element's visibility back from the whole state

local function buildReadout(r: any)
	local value = if ticketStub then ticketStub.value else 0
	local plusShown = if plusAction then plusAction.Visible else false
	for _, old in { ticketButton, plusAction } do
		if old then
			old:Destroy()
		end
	end
	readoutKind = r.stub
	ticketStub = UI.ticketStub(hud, { name = "TicketButton", size = r.stub, value = value, centerGroup = true, position = UDim2.fromOffset(r.pos.X, r.pos.Y) })
	ticketButton = ticketStub.frame
	ticketButton.Active = false

	-- The shop "+": a gold round button with a drawn white plus on a dark outline, docked just right of the readout (PlusGap px
	-- clear: it overlapped the capsule's end and looked odd, Daniel 2026-11-03). Only when the shop is offered. Never badged,
	-- never animated.
	plusAction = UI.arcadeButton(hud, {
		name = "ShopPlus",
		icon = "plus",
		size = r.plusSize.X,
		role = "primary",
		position = UDim2.fromOffset(r.plusPos.X, r.plusPos.Y),
	})
	do
		-- drawn bars, not the font's "+" (it sat off centre in the circle, R-0060): every bar is centred on the button
		local old = plusAction:FindFirstChild("Icon")
		if old then
			old:Destroy()
		end
		local mark = UI.make("Frame", { Name = "Icon", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = false, Parent = plusAction })
		mark:SetAttribute("IntendedOverlap", "drawn icon: the bars of one plus")
		mark:SetAttribute("IntendedScope", "inside")
		for _, bar in DoorLayout.plusBars(r.plusSize.X) do
			UI.make("Frame", {
				Name = if bar.white then "Bar" else "OutlineBar",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(bar.w, bar.h),
				BackgroundColor3 = if bar.white then UI.Colors.White else UI.Colors.Outline,
				BorderSizePixel = 0,
				ZIndex = bar.z,
				Active = false,
				Parent = mark,
			}, { UI.corner(bar.corner) })
		end
	end
	plusAction.Visible = plusShown
	plusAction.Activated:Connect(function()
		Menus.openShop()
	end)
	-- the new counter takes its visibility from the whole HUD state (its applier is the one place that writes it, card 38d8ab)
	if applyHud then
		applyHud()
	end
end
buildReadout(DoorLayout.readout(hud.AbsoluteSize))

local hudShown = true
local resultsPanel: Frame? = nil -- the results card, while it is up
local lastGameType: string? = nil -- the game the last match was, for the results card's colour
local resultsOpen = false -- a results card is up: the doors wait, the ticket counter stays for the tickets to land in
local waitingPanel: Frame? = nil -- the seat or waiting panel, while it is up: it covers the bottom doors
local heldCount: number? = nil -- the counter's value while a payout is still flying in
local lastGain = { delta = 0, at = -math.huge } -- the last time the counter went up, and by how much
Doors.start(hud)
local progressGui: ScreenGui = UI.make("ScreenGui", { Name = "Progress", ResetOnSpawn = false, Parent = playerGui })
Progress.start(hud, progressGui) -- the earned-today bar under the ticket readout, its card and the Mastery window
Doors.add("spin", { name = "SpinButton", icon = "door_spin", onClick = Menus.openWheels })
local styleDoor = Doors.add("style", { name = "CustomizeButton", icon = "door_style", onClick = Menus.openCustomize })

-- Style's "!" (R-0052): an item gained this session that the Style menu has not shown yet. Session-local, nothing saved: what the
-- player owns when the profile first arrives counts as seen; anything that enters the inventory later (wheel, shop, gift) is unseen
-- until Customize opens.
local styleSeen: any = nil
local function refreshStyleMark()
	if styleSeen == nil then
		return
	end
	-- R-0084: the same "!" also says a Pet Book goal is ready to claim. A push with no claimed flags (none yet) counts no goal.
	local claimed = State.profile.petBookClaimed
	local ready = if type(claimed) == "table" then #PetMilestones.claimable(PetMilestones.owned(Catalog.Items, State.profile.inventory), claimed) else 0
	styleDoor.setBadge(CornerMarks.pets(#CornerMarks.unseen(State.profile.inventory, styleSeen), ready))
end
local function noteInventory()
	if styleSeen == nil then
		styleSeen = {}
		CornerMarks.markAllSeen(State.profile.inventory, styleSeen)
	end
	refreshStyleMark()
end
Menus.styleOpened:Connect(function()
	if styleSeen then
		CornerMarks.markAllSeen(State.profile.inventory, styleSeen)
	end
	refreshStyleMark()
end)
-- Pets only (R-0070): emotes are retired, so there is no Emotes door (the layout skips a door that was never added).
-- R-0066: the Arena door stays out of the HUD while Config.AuraBattles.Live is off (the layout skips a door that is not present).
Doors.add("mog", { name = "MogButton", icon = "door_mog", onClick = Mog.openMenu, present = Config.AuraBattles.Live == true })
Doors.add("help", { name = "HowtoPlayButton", icon = "door_help", onClick = Menus.openHowToPlay })

local refreshPulse -- Spin! breathes while a spin is affordable and nothing covers the HUD

-- What the HUD shows, rebuilt from the whole state every time (shared/HudStepAside has the rules): a game, a results card, an open
-- menu or panel (every device) and the seat panel each take their part away, and closing the last one gives it all back.
local function hudState()
	return {
		hudShown = hudShown,
		resultsOpen = resultsOpen,
		panelOpen = Modal.isOpen(),
		seatPanelUp = waitingPanel ~= nil,
		shopOffered = shopOffered(),
		riding = BumperDrive.isRiding(),
	}
end
-- One applier per element in HudStepAside.Elements; the check under it fails the first run if one is missing.
local hudAppliers = {
	counter = function(on: boolean)
		ticketButton.Visible = on
	end,
	plus = function(on: boolean)
		plusAction.Visible = on
	end,
	doors = function(on: boolean)
		Doors.setVisible(on)
	end,
	chip = function(on: boolean)
		AuraChip.setVisible(on)
	end,
	pool = function(on: boolean)
		Progress.setBarVisible(on)
	end,
}
for _, element in HudStepAside.Elements do
	assert(hudAppliers[element], "HUD element " .. element .. " has no applier in Main.client")
end
applyHud = function()
	local show = HudStepAside.visibility(hudState())
	for _, element in HudStepAside.Elements do
		hudAppliers[element](show[element])
	end
	refreshPulse()
end

-- Rebuilds the readout when the screen class changed (never under a results card: the tickets are flying to the counter, and
-- closeResults asks again).
local function refreshReadout()
	local r = DoorLayout.readout(hud.AbsoluteSize)
	if HudStepAside.shouldRebuildReadout(readoutKind, r.stub, resultsOpen) then
		buildReadout(r)
	end
end
hud:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshReadout)
refreshReadout()

local function setHudVisible(visible: boolean)
	hudShown = visible
	applyHud()
	Quests.setHudVisible(visible and not resultsOpen) -- Quests and the gift close their panels when the HUD hides
	if not visible then
		Progress.close() -- the earned-today card and the Mastery window close with it
	end
end

-- The ticket count pops when it changes. The Spin! ring and its tag count tickets earned (never bought
-- ones) toward the Basic Wheel; when it fills it turns Good, the tag says it is ready and the ring runs one lap, once.
local lastTickets: number? = nil
local spinRing = Doors.get("spin").ring
local spinLit = 0
local function refreshSpin(announce: boolean)
	local p = State.profile
	local lit = ArcadeKit.spinLit(p.tickets, p.paidTickets, Config.Wheels[1].cost, Config.Hud.SpinBulbs)
	local full = lit >= Config.Hud.SpinBulbs
	local wasFull = spinLit >= Config.Hud.SpinBulbs
	spinLit = lit
	spinRing.setColor(if full then UI.Colors.Good else UI.PlaceColors.Wheel)
	spinRing.set(lit)
	Doors.get("spin").setBadge(CornerMarks.spin()) -- never a mark: the ring, its chase and the pulse say it (R-0052)
	Doors.get("spin").setMeter(DoorLayout.spinTag(math.max(0, p.tickets - (p.paidTickets or 0)), Config.Wheels[1].cost, p.tickets))
	if full and not wasFull and announce then
		spinRing.chase()
	end
end
refreshPulse = function()
	-- only when the ring is full: tickets EARNED cover the first wheel, never because tickets were bought (the same rule as the
	-- ring and its tick), so the pulse never nudges a spend of paid tickets
	local p = State.profile
	local full = p ~= nil and ArcadeKit.spinLit(p.tickets, p.paidTickets, Config.Wheels[1].cost, Config.Hud.SpinBulbs) >= Config.Hud.SpinBulbs
	Doors.get("spin").setPulse(hudShown and not resultsOpen and not Modal.isOpen() and full)
end
Modal.changed:Connect(function()
	refreshPulse()
end)
local function refreshPlus()
	plusAction.Visible = HudStepAside.visibility(hudState()).plus
end
State.changed:Connect(function()
	local tickets = State.profile.tickets
	ticketStub.set(heldCount or tickets)
	if lastTickets and tickets > lastTickets then
		lastGain = { delta = tickets - lastTickets, at = os.clock() }
	end
	if lastTickets and tickets ~= lastTickets and not heldCount then
		ticketStub.pop()
	end
	refreshSpin(lastTickets ~= nil)
	refreshPulse()
	noteInventory()
	lastTickets = tickets
	refreshPlus()
end)
player:GetAttributeChangedSignal("ShopRestricted"):Connect(function()
	refreshPlus()
	if lastTickets then -- before the first profile the tickets are a placeholder 0: no meter tag yet
		refreshSpin(false)
	end
end)

-- Toasts ------------------------------------------------------------------------

-- Sibling draw order (R-0050): a card's text and icons are children of its panel and must draw over it. The default Global order draws a
-- child with a lower ZIndex than its parent UNDER the parent, so the quest cards (panel ZIndex 5, labels 1) showed as an empty dark
-- shell for the whole time they were up.
local toastGui: ScreenGui =
	UI.make("ScreenGui", { Name = "Toasts", ResetOnSpawn = false, DisplayOrder = 20, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = playerGui })
local toastQueue = ToastQueue.new()
local toastToken = 0
local toastFrame: CanvasGroup? = nil
local TOAST = Config.Toast

-- Draws one toast in the spot (R-0079, docs/ui/readable-text.md): the text is 20 px, or 16 px when it needs more than 2 lines (never
-- under Config.UIKit.MinText), the box is 40, 56, 72 or 80 tall, a 2 px stroke and radius 12 like the quest card. `fadeSeconds` fades it in.
local function toast(text: string, seconds: number?, iconName: string?, fade: number?)
	local item = { text = text, seconds = seconds, icon = iconName }
	if fade == nil then -- a panel's own feedback ("Not enough tickets") is urgent: it takes the spot at once, the waiting toasts stay
		toastQueue:push(item, true)
	end
	local fadeSeconds = fade or TOAST.UrgentFadeSeconds
	toastToken += 1
	local token = toastToken
	if toastFrame then
		toastFrame:Destroy()
	end
	local auraToast = toastGui:FindFirstChild("AuraToast") -- they share the spot: the newest one wins
	if auraToast then
		auraToast:Destroy()
	end
	Quests.dropToast() -- ...and so does a quest or gift card
	local padLeft = if iconName then TOAST.PadX + TOAST.IconSize + TOAST.PadX else TOAST.PadX
	local boxW = Doors.toastRect(TOAST.MaxWidth, TOAST.Heights[1]).w
	local textW = boxW - padLeft - TOAST.PadX
	local function linesAt(size: number): number
		local lineH = TextService:GetTextSize("A", size, UI.BodyFont, Vector2.new(TOAST.Unbounded, TOAST.Unbounded)).Y -- the font's line is taller than its size
		local bounds = TextService:GetTextSize(text, size, UI.BodyFont, Vector2.new(textW, TOAST.Unbounded))
		return math.max(1, math.round(bounds.Y / lineH))
	end
	local size, _, height = ToastQueue.layout(text, textW, linesAt)
	local frame = UI.make("CanvasGroup", {
		Name = "Toast",
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = TOAST.BoxTransparency,
		BackgroundColor3 = UI.Colors.Panel,
		GroupTransparency = if fadeSeconds > 0 and not UI.reducedMotion() then 1 else 0,
		Parent = toastGui,
	}, { UI.corner(TOAST.Radius), UI.stroke(UI.Colors.PanelLight, TOAST.Stroke) })
	toastFrame = frame
	Doors.placeToast(frame, TOAST.MaxWidth, height) -- under the doors and the banner, clear of the bottom-left column
	UI.label({
		Name = "Text",
		Position = UDim2.fromOffset(padLeft, 0),
		Size = UDim2.new(1, -(padLeft + TOAST.PadX), 1, 0),
		Text = text,
		TextWrapped = true,
		TextScaled = false,
		TextSize = size,
		Font = UI.BodyFont,
		Parent = frame,
	})
	if iconName then
		-- a drawn icon at the left of the toast (card f55135), centred in the box
		local icon = UI.icon(iconName, TOAST.IconSize)
		icon.AnchorPoint = Vector2.new(0, 0.5)
		icon.Position = UDim2.new(0, TOAST.PadX, 0.5, 0)
		icon.Parent = frame
	end
	if frame.GroupTransparency > 0 then
		TweenService:Create(frame, TweenInfo.new(fadeSeconds), { GroupTransparency = 0 }):Play()
	end
	task.delay(ToastQueue.seconds(text, seconds), function()
		if token ~= toastToken then
			return
		end
		local nextItem = toastQueue:finish()
		if not nextItem then
			frame:Destroy()
			toastFrame = nil
			return
		end
		-- the next toast takes the spot: this one fades out, then the next fades in (instant under Reduced Motion)
		if UI.reducedMotion() then
			toast(nextItem.text, nextItem.seconds, nextItem.icon, 0)
			return
		end
		toastToken += 1
		local handoff = toastToken
		TweenService:Create(frame, TweenInfo.new(TOAST.FadeSeconds), { GroupTransparency = 1 }):Play()
		task.delay(TOAST.FadeSeconds, function()
			if handoff == toastToken then
				toast(nextItem.text, nextItem.seconds, nextItem.icon, TOAST.FadeSeconds)
			end
		end)
	end)
end
-- A toast nobody asked for waits for the one showing (two wait at most; the oldest drops).
local function toastQueued(text: string, seconds: number?, iconName: string?)
	local item = { text = text, seconds = seconds, icon = iconName }
	if toastQueue:push(item) == "show" then
		toast(text, seconds, iconName, TOAST.FadeSeconds)
	end
end
-- A notice nobody asked for waits while a panel is open (it would lie over the panel); the latest one shows when the
-- panel closes. A panel's own feedback ("Not enough tickets") goes through `toast` straight away.
local heldToast: { text: string, seconds: number?, icon: string? }? = nil
local function toastWhenFree(text: string, seconds: number?, iconName: string?)
	if Modal.isOpen() then
		heldToast = { text = text, seconds = seconds, icon = iconName }
		return
	end
	toastQueued(text, seconds, iconName)
end
Modal.changed:Connect(function(open)
	if not open and heldToast then
		-- a window that replaces another closes and opens in the same frame: look again next frame before showing it
		task.defer(function()
			if heldToast and not Modal.isOpen() then
				local held = heldToast
				heldToast = nil
				toastQueued(held.text, held.seconds, held.icon)
			end
		end)
	end
end)
Menus.setToast(toast)
-- The aura plate over every head and the aura toasts and +N pulse (docs/ui/aura-battles.md); the toasts use the toast spot.
AuraTags.start()
AuraChip.start(hud, {
	toastGui = toastGui,
	toastTop = Doors.below,
	toastRect = Doors.toastRect,
	dismissToast = function()
		local generic = toastGui:FindFirstChild("Toast")
		if generic then
			generic:Destroy()
		end
		toastToken += 1 -- the ribbon is newer: the toasts waiting for the spot are dropped, not shown over it
		toastQueue:clear()
		Quests.dropToast() -- one toast at a time: the ribbon takes the spot from a quest or gift card too
	end,
})
Perks.start(toastWhenFree)
FriendPins.start()
Mog.start(toastWhenFree)
-- An aura battle (casual, tournament or practice bot: one "start" message) takes the screen. MogCutscene hides the Hud gui, and the
-- earned-today bar with it; the card and the Mastery window live in the Progress gui, so they close here, as they do when a game starts.
Net.event("MogState").OnClientEvent:Connect(function(msg)
	if type(msg) == "table" and msg.kind == "start" then
		Progress.close()
	end
end)
Tournament.start()
-- First steps for new arrivals: a line, a beam and an arrow (FirstHint)
FirstHint.start()
Boards.start()
-- A refused pick answers the open picker at once (card 503, AC23); every other notice waits for the window to close.
Net.event("Notice").OnClientEvent:Connect(function(text: string, seconds: number?, iconName: string?)
	if PityRules.isPickNotice(text) then
		toast(text, seconds, iconName)
	else
		toastWhenFree(text, seconds, iconName)
	end
end)

-- Seats, games and results ----------------------------------------------------------

local seatGui: ScreenGui = UI.make("ScreenGui", { Name = "Seat", ResetOnSpawn = false, DisplayOrder = 8, Parent = playerGui })

local function clearWaiting()
	if waitingPanel then
		waitingPanel:Destroy()
		waitingPanel = nil
		applyHud() -- the doors come back
	end
end

local function leaveSeat()
	Net.event("LeaveSeat"):FireServer()
end

Net.event("StationState").OnClientEvent:Connect(function(data)
	if data.state == "waiting" then
		-- a fresh waiting panel replaces the old one without the doors coming back in between
		if waitingPanel then
			waitingPanel:Destroy()
		end
		Menus.close()
		waitingPanel = WaitingPanel.show(seatGui, data, leaveSeat)
		applyHud() -- the panel sits over the bottom doors: they wait
	else
		clearWaiting()
	end
end)

local gameGui: ScreenGui = UI.make("ScreenGui", { Name = "Game", ResetOnSpawn = false, DisplayOrder = 10, Parent = playerGui })
local current: { shell: any, controller: any, matchId: string }? = nil

local function closeGame()
	if current then
		current.controller.destroy()
		current.shell:destroy()
		current = nil
	end
	setHudVisible(true)
end

Net.event("MatchStart").OnClientEvent:Connect(function(start)
	lastGameType = start.gameType
	if resultsPanel then -- a new match: the old card goes with its payout settled
		local old = resultsPanel
		old:Destroy()
		resultsPanel = nil
		resultsOpen = false
		heldCount = nil
		ticketStub.set(State.profile.tickets)
		refreshReadout()
	end
	closeGame()
	clearWaiting()
	Menus.close()
	setHudVisible(false)
	local matchId = start.matchId
	local shell = GameShell.new(gameGui, start, function()
		-- A game that reports its own path (Snack Drop) hands over what it has not sent yet, so it rides with the forfeit: the
		-- server finishes the run the moment the forfeit arrives and would replay that last stretch as standing still.
		local payload: any = { forfeit = true }
		local controller = if current and current.matchId == matchId then current.controller else nil
		local pending = if controller and controller.takePending then controller.takePending() else nil
		if pending then
			payload.samples = pending
		end
		Net.event("MatchInput"):FireServer(matchId, payload)
	end)
	local controller = GameUIs[start.gameType].mount(shell, {
		you = start.you,
		names = start.names,
		seed = start.seed,
		send = function(payload)
			Net.event("MatchInput"):FireServer(matchId, payload)
		end,
		sendArcade = function(payload)
			Net.unreliable("ArcadeInput"):FireServer(matchId, payload)
		end,
	})
	current = { shell = shell, controller = controller, matchId = matchId }
end)

Net.event("MatchState").OnClientEvent:Connect(function(matchId, data)
	if current and current.matchId == matchId then
		current.controller.onState(data)
	end
end)

Net.unreliable("ArcadeFrame").OnClientEvent:Connect(function(matchId, frame)
	if current and current.matchId == matchId and current.controller.onFrame then
		current.controller.onFrame(frame)
	end
end)

-- The quest board: the Goals button, panel and toasts. Toasts wait while a game, a seat panel or a results card is up.
Quests.start(hud, function()
	local mogHud = playerGui:FindFirstChild("MogHud")
	return player:GetAttribute("InGame") == true
		or waitingPanel ~= nil
		or (resultsPanel ~= nil and resultsPanel.Parent ~= nil)
		or Tournament.cardOpen()
		or (mogHud ~= nil and mogHud.Enabled == true)
end, toastGui)
-- One panel at a time: opening one closes the others, and while any is open the tournament banner (and on a phone the
-- ticket counter and the touch controls) step aside instead of lying over it.
Modal.watch("menus", "Menus", Menus.close)
Modal.watch("progress", "Progress", Progress.close, function(panel)
	return panel.Name == "EarnedTodayCard" or panel.Name == "MasteryWindow"
end)
Modal.watch("quests", "Quests", Quests.closePanel, function(panel)
	return panel.Name == "QuestPanel"
end)
Modal.watch("gift", "Quests", Gift.closePanel, function(panel)
	return panel.Name == "GiftPanel"
end)
Modal.watch("mog", "Mog", Mog.closeMenu, function(panel)
	return panel.Name == "MogMenu"
end)
Modal.hideWhileOpen(playerGui:WaitForChild("Tournament"))
Modal.stepAside(applyHud)
BumperDrive.start({ onRidingChanged = applyHud }) -- the free bumper cars (R-0044): the driver's physics, the Exit button, the first-ride hint; inert until a car is sat in
require(script.Parent.UIKitGallery).start() -- Studio only: DevCommands("uikit")
require(script.Parent.ArenaCrowd).start() -- animates the Mog Arena crowd once the redesigned arena is live (inert until then)
require(script.Parent.ArcadeSigns).start() -- chases the Arcade signs' bulb borders once the redesigned venue is live (inert until then)
require(script.Parent.ArcadeAttract).start() -- idle cabinet screens play their game's attract loop once the redesigned venue is live (inert until then)
require(script.Parent.ScreenMirrors).start() -- the arena scoreboard and ribbons copy the big screen's text once the redesigned arena is live (inert until then)
require(script.Parent.CeilingDrift).start() -- the Memphis ceiling shapes turn and breathe once the redesigned venue is live (inert until then)
require(script.Parent.CrowdLod).start() -- at graphics quality 1 to 3 the aisle crowd's far extras are hidden (inert until the redesigned venue is live)
require(script.Parent.CrowdGlide).start() -- mid and far aisle walkers glide along their plan every frame (the server places them a few times a second)
require(script.Parent.LightShafts).start() -- soft light shafts and dust in the plaza, at the arena mouth and under the lobby skylights once the redesigned venue is live (inert until then)
require(script.Parent.AmbientAudio).start() -- one audio manager: a quiet sound bed per zone, crossfaded and ducked, once the redesigned venue is live (inert until then)
require(script.Parent.BallPit).start() -- wading in the Party Room's ball pit (R-0045; inert when the pit is not in the world)
-- The ticket counter shows the payout when the tickets land, not before: while a payout is on its
-- way the counter holds its old value and each landing stub adds its share.
local resultsToken = 0 -- which results card is current; a stale card's timers and landings are ignored
local function closeResults(closing: Frame?)
	if closing and closing ~= resultsPanel then
		return -- an older card closing (its timer ran out after a newer one opened)
	end
	resultsOpen = false
	resultsPanel = nil
	refreshReadout()
	setHudVisible(current == nil)
end
Net.event("MatchResult").OnClientEvent:Connect(function(msg)
	clearWaiting()
	-- Let the final board stay visible for a moment under the results.
	local closing = current
	task.delay(1.5, function()
		if current == closing then
			closeGame()
		end
	end)
	resultsToken += 1
	local myToken = resultsToken
	if resultsPanel then
		resultsPanel:Destroy()
		resultsPanel = nil
	end
	-- What the counter showed before this payout: if the profile already carries it, take it off again.
	local shown = ticketStub.value
	local before = if lastGain.delta == msg.tickets and os.clock() - lastGain.at < 1.5 then shown - msg.tickets else shown
	before = math.max(0, before)
	heldCount = if msg.tickets > 0 then before else nil
	ticketStub.set(before)
	resultsOpen = true -- the counter stays up under the card so the tickets have somewhere to land (not under an open menu): applyHud decides
	applyHud()
	local total = before + msg.tickets
	resultsPanel = Results.show({
		parent = seatGui,
		msg = msg,
		gameType = lastGameType,
		stub = ticketStub,
		before = before,
		paid = State.profile and State.profile.paidTickets or 0,
		onLand = function(i, n)
			if myToken ~= resultsToken then
				return
			end
			if i >= n then
				heldCount = nil
				ticketStub.set(if State.profile then State.profile.tickets else total)
			else
				ticketStub.set(math.floor(before + msg.tickets * i / n))
			end
		end,
		onClose = closeResults,
	})
	resultsOpen = true
	setHudVisible(false) -- the doors wait until the card is gone
end)

-- No jumping out of a seat by accident during a game; the Leave and Forfeit
-- buttons are the way out.
local function applyJump()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, not player:GetAttribute("InGame"))
	end
end
player:GetAttributeChangedSignal("InGame"):Connect(applyJump)
-- Sitting on a snack bar counter stool opens the snack menu.
local function watchSeat(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
		local seat = humanoid.SeatPart
		if seat and seat:GetAttribute("SnackStool") then
			Menus.openSnackBar()
		else
			Menus.closeSnackBar()
		end
	end)
end

player.CharacterAdded:Connect(function(character)
	character:WaitForChild("Humanoid")
	applyJump()
	closeGame()
	clearWaiting()
	watchSeat(character)
end)
if player.Character then
	task.spawn(watchSeat, player.Character)
end

Net.event("SnackUsed").OnClientEvent:Connect(function(kind)
	if kind == "drink" then
		Sfx.play("BrickPop", 0.6, 0.55)
	else
		Sfx.play("Crunch", 0.7, 0.95 + math.random() * 0.1)
	end
end)

-- Profile, wheel results and announcements ---------------------------------------------

Net.event("Profile").OnClientEvent:Connect(State.set)
Net.event("WheelResult").OnClientEvent:Connect(function(result)
	task.spawn(Menus.showSpin, result)
end)

-- Studio only: DevCommands ("menu", ...) and ("wheelresult", ...) drive the real menus, so a layout check does not
-- need a mouse (a second copy of Menus required from a plugin would build a second gui).
if game:GetService("RunService"):IsStudio() then
	local HttpService = game:GetService("HttpService")
	local DEV_MENUS = {
		wheels = Menus.openWheels,
		shop = Menus.openShop,
		customize = Menus.openCustomize,
		help = Menus.openHowToPlay,
		snack = Menus.openSnackBar,
		goals = Quests.open,
		close = Menus.close,
	}
	player:GetAttributeChangedSignal("DevOpenMenu"):Connect(function()
		local name = tostring(player:GetAttribute("DevOpenMenu")):match("^(%w+):")
		local open = name and DEV_MENUS[name]
		if open then
			task.spawn(open)
		end
	end)
	-- DevToast "u|text|stamp" shows an urgent toast (a panel's own feedback), "q|text|stamp" a queued one (R-0079 checks)
	player:GetAttributeChangedSignal("DevToast"):Connect(function()
		local kind, text = tostring(player:GetAttribute("DevToast")):match("^(%a)|(.-)|")
		if kind == "u" then
			toast(text)
		elseif kind == "q" then
			toastWhenFree(text, Config.Toast.BaseSeconds)
		end
	end)
	player:GetAttributeChangedSignal("DevWheelResult"):Connect(function()
		local json = tostring(player:GetAttribute("DevWheelResult")):match("^(.*)|[^|]*$")
		local ok, result = pcall(HttpService.JSONDecode, HttpService, json)
		if ok then
			task.spawn(Menus.showSpin, result)
		end
	end)
end

Net.event("Announce").OnClientEvent:Connect(function(text, rarity, icon)
	local channels = TextChatService:FindFirstChild("TextChannels")
	local general = channels and channels:FindFirstChild("RBXGeneral")
	if general and general:IsA("TextChannel") then
		local color = Config.RarityColors[rarity] or UI.Colors.Accent
		general:DisplaySystemMessage(('<font color="#%s">%s</font>'):format(color:ToHex(), text)) -- no icon text in chat (card f55135)
	end
	-- an announcement with an Icons key (the tournament's "trophy") also shows as a toast with the drawn icon
	if type(icon) == "string" and Icons[icon] then
		toastWhenFree(text, 5, icon)
	end
end)

-- The lobby prize wheel (turns on spins, opens Prize Wheels) -------------------------------

VenueWheel.start()
