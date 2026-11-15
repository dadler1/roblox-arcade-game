--!nonstrict
-- The aura battle as a directed cutscene, on the player's own client
-- (docs/mog-cutscene.md). The server stays the authority and stamps every message
-- with server times; MogScript and ClashScript turn each message into timed actions,
-- and this module runs them: camera beats through CameraDirector, the plaques and
-- world signs through MogSigns, the presentation of worn gear through ClashStage,
-- plus the warp fade, the walk onto the mark and the clean-up on every way out.
--
-- The only screen UI during a battle is the Timing Clash overlay (ClashMeter): the
-- meter, Leave, the Report flag (against real players), Skip while it counts, and
-- Rematch / Done at the end. The challenge card, the Aura Battles menu and the report
-- sheet stay plain UI in Mog.luau.
--
-- Policy conditions kept here (docs/review-policy-mog.md):
--  * Leaving is one press (the pill, or B on a gamepad) in every beat, no confirmation:
--    it tells the server and hands the camera and controls back at once.
--  * A report path: the flag opens the preset-reason sheet; a report ends the mog.
--  * Only preset lines: every sign's text comes from MogScript (MogMoves.Callouts and
--    display names). There is no text entry anywhere.
--  * A stop is shown only to its stopper until the round result: the overlay exists only on this client.
--  * Nothing is moved by this client but the player's own avatar, walking onto its mark
--    after the server placed it there with the player's consent (the accept).
--  * Every exit path - over, closed, Leave, Report, death, respawn, the InGame
--    attribute, the watchdog - runs finish(), which undoes everything.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local ClashFx = require(Shared.ClashFx)
local ClashLayout = require(Shared.ClashLayout)
local ClashScript = require(Shared.ClashScript)
local Config = require(Shared.Config)
local MogMoves = require(Shared.MogMoves)
local MogScript = require(Shared.MogScript)
local MogShots = require(Shared.MogShots)
local Net = require(Shared.Net)
local CameraDirector = require(script.Parent.CameraDirector)
local ArenaCrowd = require(script.Parent.ArenaCrowd)
local ClashMeter = require(script.Parent.ClashMeter)
local ClashStage = require(script.Parent.ClashStage)
local MogSigns = require(script.Parent.MogSigns)
local Sprint = require(script.Parent.Sprint)
local State = require(script.Parent.State)
local UI = require(script.Parent.UI)

local MogCutscene = {}

-- When each shot started on this client against the time the server planned it (the stopwatch log for
-- the MC4 timing check). Two clients' logs for the same beat should differ by well under 0.2 s.
MogCutscene.beatLog = {} :: { { beat: string, at: number, planned: number } }

-- The presentation of worn gear a Timing Clash plays (ClashShowcase entries, planned by ClashScript): each one is logged here when it
-- is due, and handed to `MogCutscene.showcaseHandler` if one is set (the world effects of R-0043 P7 plug in there; none exists yet).
MogCutscene.showcaseLog = {} :: { { beat: string, seat: number, slot: string, effect: string, at: number } }
MogCutscene.showcaseHandler = nil :: ((any, any) -> ())?

local player = Players.LocalPlayer
local run: any = nil
local fadeGui: ScreenGui? = nil
local fadeFrame: Frame? = nil
local fadeToken = 0

local function serverNow(): number
	return workspace:GetServerTimeNow()
end

local function positionOf(value: any): Vector3
	if typeof(value) == "CFrame" then
		return value.Position
	end
	return value
end

-- The fade --------------------------------------------------------------------------------------------

local function ensureFade(): Frame
	if fadeFrame and fadeFrame.Parent then
		return fadeFrame
	end
	fadeGui = UI.make("ScreenGui", {
		Name = "MogFade",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 40,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local frame = UI.make("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = UI.Colors.Ink,
		BackgroundTransparency = 1,
		Visible = false,
		Active = false,
		Parent = fadeGui,
	})
	frame:SetAttribute("IntendedOverlap", "the screen fade over the whole view, only for the warp to and from an aura ring") -- it covers everything on purpose
	fadeFrame = frame
	return frame
end

-- Dissolves the screen to ink (0) or back (1) over `seconds`; instant when `animate` is false.
local function fadeTo(transparency: number, seconds: number, animate: boolean)
	local frame = ensureFade()
	fadeToken += 1
	local token = fadeToken
	if transparency < 1 then
		frame.Visible = true
	end
	if not animate or seconds <= 0 then
		frame.BackgroundTransparency = transparency
		frame.Visible = transparency < 1
		return
	end
	local tween = TweenService:Create(frame, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { BackgroundTransparency = transparency })
	tween.Completed:Once(function()
		if token == fadeToken and transparency >= 1 then
			frame.Visible = false
		end
	end)
	tween:Play()
end

-- Animations on the player's own character -----------------------------------------------------------------

-- Plays one of MogMoves.StageAnimations on the local character. Until the drafts are published (card MC5) the
-- ids are empty and this does nothing.
local function playPose(r: any, name: string, looped: boolean?)
	local id = MogMoves.StageAnimations[name]
	if type(id) ~= "string" or id == "" then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	local ok, track = pcall(function()
		local animation = Instance.new("Animation")
		animation.AnimationId = id
		local t = animator:LoadAnimation(animation)
		animation:Destroy()
		return t
	end)
	if not ok or not track then
		return
	end
	if r.idleTrack and looped then
		r.idleTrack:Stop(0.1)
	end
	track.Priority = Enum.AnimationPriority.Action3
	track.Looped = looped == true
	track:Play(0.15)
	table.insert(r.tracks, track)
	if looped then
		r.idleTrack = track
	end
end

-- Cameras for the pedestals -------------------------------------------------------------------------------

local function shotContext(r: any, winnerSeat: number?): any
	-- a context holds the screen's aspect, so a rotated device gets a new one
	local camera = workspace.CurrentCamera
	local key = (winnerSeat or 0) .. "@" .. (if camera then math.floor(camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y) * 100) else 0)
	local ctx = r.contexts[key]
	if not ctx then
		ctx = CameraDirector.contextFrom({
			marks = r.marks,
			seat = r.seat,
			winnerSeat = winnerSeat,
			margin = if camera then MogShots.clashMargin(camera.ViewportSize.X / math.max(1, camera.ViewportSize.Y)) else MogShots.ClashPairMargin,
			pet = MogShots.petBounds(),
			maxDistance = Config.AuraClash.UI.MaxPairDistance,
		})
		r.contexts[key] = ctx
	end
	return ctx
end

-- Leaving ---------------------------------------------------------------------------------------------------------

-- One press leaves at once: the server hears it, and the camera and controls are back (or on their way, in 0.4 s).
function MogCutscene.leave()
	if not run then
		return
	end
	Net.event("MogLeave"):FireServer()
	MogCutscene.finish("left")
end

-- The Skip pill: "Skip" while it counts, "Waiting…" once this player has pressed it.
local function setSkip(r: any, pressed: boolean)
	local skip = r.hud.skip
	skip.Text = if pressed then "Waiting…" else "Skip"
	skip.Active = not pressed
	skip.TextTransparency = if pressed then 0.5 else 0
end

local function skipPressed(r: any)
	if not r.skipOpen or r.skipSent then
		return
	end
	r.skipSent = true
	Net.event("MogSkip"):FireServer()
	setSkip(r, true)
end

-- Running a plan ---------------------------------------------------------------------------------------------------------

local execute: (any, any) -> ()
local wornGear: (any, boolean?) -> { [number]: any } -- defined with the clash hud below: what each seat wears (the showcase table's input)

local function queueShot(r: any, a: any)
	CameraDirector.play(r.setId, a.beat, shotContext(r, a.winnerSeat), a.at, { portrait = CameraDirector.isPortrait(), role = a.role })
end

-- Queues the plan's camera beats now (the director cuts between them on server time) and schedules the
-- rest of its actions for their moments.
local function schedule(r: any, actions: { any })
	for _, a in actions do
		if a.kind == "shot" then
			queueShot(r, a)
		end
		local thread = task.delay(math.max(0, a.at - serverNow()), function()
			if run == r and r.alive then
				local ok, err = pcall(execute, r, a)
				if not ok then
					warn("[MogCutscene] " .. a.kind .. " failed:", err)
				end
			end
		end)
		table.insert(r.timers, { thread = thread, group = a.group })
	end
end

-- Drops the actions of these groups that have not happened yet (a Skip plans them again).
local function cancelGroups(r: any, groups: { string })
	local keep = {}
	for _, t in r.timers do
		if t.group ~= nil and table.find(groups, t.group) then
			pcall(task.cancel, t.thread)
		else
			table.insert(keep, t)
		end
	end
	r.timers = keep
end

local function seatsOf(seat: any): { number }
	if seat == "both" then
		return { 1, 2 }
	end
	return { seat }
end

execute = function(r: any, a: any)
	local kind = a.kind
	if kind == "shot" then
		local entry = { beat = a.beat, at = serverNow(), planned = a.at }
		table.insert(MogCutscene.beatLog, entry)
		if #MogCutscene.beatLog > 60 then
			table.remove(MogCutscene.beatLog, 1)
		end
		if RunService:IsStudio() then
			print(("[MogCutscene] %s at %.3f (planned %.3f, %+.0f ms)"):format(a.beat, entry.at, a.at, (entry.at - a.at) * 1000))
		end
	elseif kind == "fadeOut" then
		fadeTo(0, a.seconds, r.comfort.tweens)
	elseif kind == "fadeIn" then
		fadeTo(1, a.seconds, r.comfort.tweens)
	elseif kind == "walkOn" then
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			humanoid:MoveTo(positionOf(r.marks[r.seat]))
		end
	elseif kind == "plaque" then
		r.signs:plaque(a.seat, MogScript.shortName(r.names[a.seat]), Config.MogCutscene.PlaqueSeconds)
	elseif kind == "clearPlaques" then
		r.signs:clearPlaques()
	elseif kind == "pose" then
		for _, seat in seatsOf(a.seat) do
			if seat == r.seat then
				playPose(r, a.name, a.name == "ReadyIdle")
			end
		end
	elseif kind == "skipOpen" then
		r.skipOpen, r.skipSent = true, false
		setSkip(r, false)
		r.hud.skip.Visible = true
	elseif kind == "skipClose" then
		r.skipOpen = false
		r.hud.skip.Visible = false
	elseif kind == "clashPhase" then
		if r.meter and a.phase == "waiting" then
			r.meter:setWaiting()
		end
	elseif kind == "showcase" then
		table.insert(MogCutscene.showcaseLog, { beat = a.beat, seat = a.seat, slot = a.slot, effect = a.entry.effect, at = serverNow() })
		if #MogCutscene.showcaseLog > 60 then
			table.remove(MogCutscene.showcaseLog, 1)
		end
		if MogCutscene.showcaseHandler then
			MogCutscene.showcaseHandler(r, a)
		end
		if r.fx then
			r.fx:play(a, wornGear(r)[a.seat])
		end
	elseif kind == "showcaseLate" then
		-- an entrance whose gear was not known at the plan: read it off the avatar now (the opponent's) and play each entry at its start
		local worn = wornGear(r)
		for _, item in ClashScript.showcaseEntries(a.beat, { [a.seat] = worn[a.seat] }) do
			local planned =
				{ kind = "showcase", beat = a.beat, seat = item.seat, slot = item.slot, entry = item.entry, piece = item.piece, at = a.at + item.entry.at }
			task.delay(math.max(0, planned.at - serverNow()), function()
				if run == r and r.alive then
					pcall(execute, r, planned)
				end
			end)
		end
	elseif kind == "perfect" then
		if r.fx then
			r.fx:perfect(a.seat, wornGear(r)[a.seat])
		end
	elseif kind == "crowd" then
		if r.fx then
			r.fx:reactCrowd(ClashFx.crowdFor(wornGear(r)[a.seat]))
		end
	end
end

-- Messages --------------------------------------------------------------------------------------------------------------------

local function hideGuis(r: any)
	local playerGui = player:WaitForChild("PlayerGui")
	for _, name in Config.MogCutscene.HideGuis do
		local gui = playerGui:FindFirstChild(name)
		if gui and gui:IsA("ScreenGui") then
			r.hidden[gui] = gui.Enabled
			gui.Enabled = false
		end
	end
end

-- The gear a seat wears, as the showcase table reads it: { Hat = { id, rarity }, Back = ..., Pet = ... }. Only the local player's own
-- profile is known to this client, so only the local seat has gear (the opponent's entrance plays when the server says what they wear).
wornGear = function(r: any, ownOnly: boolean?): { [number]: any }
	local worn = {}
	local profile = State.profile
	if profile and profile.equipped then
		local look = {}
		local owned = ClashLayout.ownedWorn(profile.equipped, profile.inventory)
		for _, slot in { "Hat", "Back", "Pet" } do
			local id = owned[slot]
			local item = id and Catalog.get(id)
			if item and item.rarity then
				look[slot] = { id = id, rarity = item.rarity }
			end
		end
		worn[r.seat] = look
	end
	-- the opponent's gear is read off their avatar (the accessories and the pet carry their catalog id)
	if r.fx and r.oppSeat and not ownOnly then
		local character, name = r.fx.characterOf(r.oppSeat)
		worn[r.oppSeat] = ClashStage.gearOf(character, name)
	end
	return worn
end

-- The saved emote of a mog slot as { id, rarity }, or nil (the free default plays no extra effect).
local function emoteIn(slot: string): any
	local id = State.profile and State.profile.mogSlots and State.profile.mogSlots[slot]
	local item = id and Catalog.get(id)
	if item and item.rarity then
		return { id = id, rarity = item.rarity }
	end
	return nil
end

-- Round-win flourish slots: the winner's n-th round win plays slot n (Round 1, 2, 3); the finisher is the Signature.
local ROUND_SLOTS = { "Aura", "Disrespect", "Goofy" }

-- The HUD of a Timing Clash: the overlay (ClashMeter) owns Leave, Report, Skip, the score pill and the meter block.
local function buildClashHud(r: any, msg: any, openReport: (number) -> ())
	local comfort = MogScript.comfort(CameraDirector.getMode(), CameraDirector.reducedMotion())
	local meter = ClashMeter.new({
		serverNow = serverNow,
		seat = msg.seat,
		names = {},
		canReport = msg.canReport == true,
		tweens = comfort.tweens,
		onLeave = function()
			MogCutscene.leave()
		end,
		onReport = function()
			openReport(r.oppId)
		end,
		onSkip = function()
			skipPressed(r)
		end,
		widen = ClashLayout.wornWiden(State.profile and State.profile.equipped, State.profile and State.profile.inventory),
		wornSet = function()
			return ClashLayout.wornSetId(State.profile and State.profile.equipped, State.profile and State.profile.inventory) ~= nil
		end,
	})
	r.meter = meter
	r.hud = { gui = meter.gui, skip = meter.e.skip, report = meter.e.report, leave = meter.e.leave, meter = meter }
end

-- Drops what belongs to one match (a rematch starts another one on the same pad without ending the session).
local function resetMatch(r: any)
	for _, t in r.timers do
		pcall(task.cancel, t.thread)
	end
	r.timers = {}
	if r.fx then
		r.fx:destroy()
		r.fx = nil
	end
	if r.signs then
		r.signs:destroy()
		r.signs = nil
	end
	if r.stageFolder then
		r.stageFolder:Destroy()
		r.stageFolder = nil
	end
	for _, track in r.tracks do
		pcall(function()
			track:Stop(0.1)
		end)
	end
	r.tracks, r.idleTrack = {}, nil
	r.skipOpen, r.skipSent = false, false
	if r.hud then
		r.hud.skip.Visible = false
	end
	if r.meter then
		r.meter:resetMatch()
	end
	r.contexts = {}
end

local function initMatch(r: any, msg: any)
	r.msg = msg
	r.seat = msg.seat
	r.marks = msg.marks
	r.oppId = msg.opponent.id
	r.names = {}
	r.names[r.seat] = player.DisplayName
	r.names[3 - r.seat] = msg.opponent.name
	r.layout = msg.layout
	r.mode = CameraDirector.getMode()
	r.comfort = MogScript.comfort(r.mode, CameraDirector.reducedMotion())
	r.endingPlanned = false
	r.canRematch = false
	r.contexts = {}

	r.stageFolder = Instance.new("Folder")
	r.stageFolder.Name = "MogStageLocal"
	r.stageFolder.Parent = workspace
	local signsFolder = Instance.new("Folder")
	signsFolder.Name = "MogSigns"
	signsFolder.Parent = r.stageFolder
	r.signs = MogSigns.new({
		folder = signsFolder,
		marks = { positionOf(msg.marks[1]), positionOf(msg.marks[2]) },
		names = r.names,
		readsToWin = msg.readsToWin,
		tweens = r.comfort.tweens,
	})
	-- The session starts now (controls locked, watchdog running); the shots queue behind it.
	CameraDirector.open()
	r.meter.deps.seat = r.seat
	r.meter:setIntro()
	r.oppSeat = 3 - r.seat
	local fxFolder = Instance.new("Folder")
	fxFolder.Name = "ClashFx"
	fxFolder.Parent = r.stageFolder
	r.fx = ClashStage.new({
		folder = fxFolder,
		marks = { positionOf(msg.marks[1]), positionOf(msg.marks[2]) },
		seat = r.seat,
		signs = r.signs,
		layout = msg.layout,
		tweens = r.comfort.tweens,
		characterOf = function(seat)
			return ClashStage.characterAt(seat, r.seat, r.oppId, positionOf(r.marks[seat]), r.names[3 - r.seat])
		end,
		crowd = ArenaCrowd,
	})
	local plan = ClashScript.startPlan(msg, wornGear(r, true), r.oppSeat)
	r.setId = plan.set
	schedule(r, plan.actions)
	CameraDirector.touch(math.max(0, (msg.firstReadAt or serverNow()) - serverNow()))
end

function MogCutscene.isActive(): boolean
	return run ~= nil
end

-- A `start` message: the first one begins the session; one that arrives mid-session is a rematch.
function MogCutscene.start(msg: any, deps: { toast: ((string, number?) -> ())?, openReport: (number) -> () })
	if type(msg.marks) ~= "table" or msg.marks[1] == nil or msg.marks[2] == nil or type(msg.seat) ~= "number" then
		warn("[MogCutscene] start message without marks or seat; leaving")
		Net.event("MogLeave"):FireServer()
		return
	end
	local r = run
	if r then
		resetMatch(r) -- the overlay stays: a rematch plays on the same one
		initMatch(r, msg)
		return
	end
	r = {
		alive = true,
		timers = {},
		tracks = {},
		hidden = {},
		contexts = {},
		deps = deps,
	}
	run = r
	r.oppId = msg.opponent.id
	hideGuis(r)
	Sprint.setSuspended(true) -- movement is locked, so the Sprint button would only be clutter
	buildClashHud(r, msg, deps.openReport)
	initMatch(r, msg)
end

local function touchFor(msg: any)
	local expected = 0
	for _, key in { "nextAt", "endsAt", "closesAt", "firstReadAt" } do
		if type(msg[key]) == "number" then
			expected = math.max(expected, msg[key] - serverNow())
		end
	end
	CameraDirector.touch(math.max(0, expected))
end

-- The messages of a Timing Clash: the overlay takes the round, the locks, the result and the aura line; the plan takes the camera,
-- the poses and the presentation of worn gear.
function MogCutscene.handleClash(r: any, msg: any)
	local kind = msg.kind
	local meter = r.meter
	if kind == "round" then
		meter:onRound(msg)
		schedule(r, ClashScript.roundPlan(msg))
	elseif kind == "stopped" then
		meter:onStopped(msg)
	elseif kind == "opponentStopped" then
		meter:onOpponentStopped(msg)
	elseif kind == "roundResult" then
		meter:onRoundResult(msg)
		local gear = wornGear(r)
		local emotes = { finisher = emoteIn("Signature") }
		-- the winner's n-th round win plays flourish n (the local player's own saved emote)
		if msg.winnerSeat == r.seat then
			emotes.round = emoteIn(ROUND_SLOTS[math.clamp(msg.wins[r.seat] or 1, 1, #ROUND_SLOTS)])
		end
		if msg.matchOver then
			r.endingPlanned = true
			local winnerSeat = MogScript.matchWinnerSeat(msg.wins)
			r.winnerAt = msg.winnerAt
			meter:scheduleMatch(msg.winnerAt, winnerSeat, winnerSeat == nil, nil)
		end
		schedule(r, ClashScript.resultPlan(msg, { mySeat = r.seat, names = r.names, worn = gear, emotes = emotes }))
	elseif kind == "over" then
		r.canRematch = msg.canRematch == true
		r.winnerAt = msg.winnerAt
		if not r.endingPlanned then
			-- the mog ended without a deciding round (the other player left)
			cancelGroups(r, { "intro", "pick1", "round", "read" })
			r.signs:clearPlaques()
			r.skipOpen = false
			r.hud.skip.Visible = false
			meter:scheduleMatch(msg.winnerAt, msg.winnerSeat, msg.drawn == true, msg.canRematch == true)
		end
		meter:setCanRematch(r.canRematch)
		schedule(r, ClashScript.overPlan(msg, { mySeat = r.seat, names = r.names, endingPlanned = r.endingPlanned }))
		r.endingPlanned = true
	elseif kind == "rematchTake" then
		-- Policy PA-2.4: the server's answer to "could a rematch still move aura?" (nil away from a pair of friends, or with the take
		-- off). Said when the Rematch button appears, as a toast: the overlay has no room for a second line on the button.
		local notice = ClashLayout.rematchNotice(msg.takes)
		if notice and r.deps.toast then
			task.delay(math.max(0, (r.winnerAt or serverNow()) - serverNow()), function()
				if run == r and r.alive and r.canRematch ~= false then
					r.deps.toast(notice, 4)
				end
			end)
		end
	elseif kind == "aura" then
		meter:onAura(msg)
	elseif kind == "opponentRematch" then
		if msg.yes and r.deps.toast then
			r.deps.toast(MogScript.shortName(r.names[3 - r.seat]) .. " wants a rematch", 2)
		end
	elseif kind == "skipped" then
		if msg.phase == "intro" then
			cancelGroups(r, { "intro", "pick1" })
			schedule(r, ClashScript.skipIntroPlan(msg))
		end
	end
end

function MogCutscene.handle(msg: any)
	local r = run
	if not r then
		return
	end
	local kind = msg.kind
	if kind == "exit" then
		MogCutscene.finish(msg.reason or "end")
		return
	elseif kind == "closed" then
		MogCutscene.finish(msg.reason or "closed")
		return
	end
	MogCutscene.handleClash(r, msg)
	touchFor(msg)
end

-- Clean-up --------------------------------------------------------------------------------------------------------------------

-- Everything off, on every way out. Safe to call at any time and more than once.
function MogCutscene.finish(reason: string)
	local r = run
	if not r then
		return
	end
	run = nil
	r.alive = false
	pcall(resetMatch, r)
	pcall(Sprint.setSuspended, false)
	if r.hud then
		pcall(function()
			r.hud.meter:destroy()
		end)
	end
	for gui, enabled in r.hidden do
		pcall(function()
			if gui.Parent then
				gui.Enabled = enabled
			end
		end)
	end
	-- A tournament-style or in-place mog leaves the camera alone; a ring warp dissolves back to where the
	-- player accepted. Anything abrupt (death, respawn, the watchdog) hands the camera back on the spot.
	local comfort = r.comfort or MogScript.comfort("Calm", true)
	local abrupt = reason == "died" or reason == "removing" or reason == "respawn" or reason == "ingame" or reason == "watchdog" or reason == "error"
	local dissolve = (r.layout == "room" or r.layout == "pad") and not abrupt and comfort.tweens
	if dissolve then
		fadeTo(0, 0, false)
		CameraDirector.stop(reason)
		fadeTo(1, Config.MogCutscene.ExitFadeSeconds, true)
	elseif not abrupt and r.mode == "Full" then
		CameraDirector.release()
	else
		CameraDirector.stop(reason)
	end
	-- Never leave the screen dark.
	task.delay(Config.MogCutscene.ExitFadeSeconds + 0.5, function()
		if not run then
			fadeTo(1, 0, false)
		end
	end)
end

-- The director ended its session (death, respawn, InGame, the watchdog, a stop from elsewhere): so does the mog.
CameraDirector.onStop(function(reason)
	if run then
		MogCutscene.finish(reason)
	end
end)

return MogCutscene
