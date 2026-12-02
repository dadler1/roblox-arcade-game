--!nonstrict
-- Invite on the results card (R-0082, docs/cards/play-with-friends.md D3). Roblox's own invite prompt, opened only by a tap
-- (Invite.onTap), with the fixed launch tag and no custom message. Nothing is paid, counted or saved for inviting.
-- CanSendGameInviteAsync runs in a pcall and its answer is cached for Config.Invite.CheckCacheSeconds; false or an error hides
-- the button with no message (InviteRules.visible). While the prompt is open the results card waits (Decisions 2026-12-02).

local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local InviteRules = require(Shared.InviteRules)

local Invite = {}

local player = Players.LocalPlayer
local allowed = false
local checkedAt: number? = nil
local checking = false
local lastTapAt: number? = nil
local promptOpen = false
local promptEvent = Instance.new("BindableEvent")
Invite.promptChanged = promptEvent.Event -- fires (open: boolean) when the Roblox prompt opens or closes

-- Asks Roblox whether this player may send an invite, unless a fresh answer is cached. Never raises.
function Invite.refresh()
	if checking or InviteRules.cacheFresh(checkedAt, os.clock()) then
		return
	end
	checking = true
	task.spawn(function()
		local ok, answer = pcall(function()
			return SocialService:CanSendGameInviteAsync(player)
		end)
		allowed = InviteRules.visible(ok, answer)
		-- an error is not cached: the next results card asks again (a clean false is cached for CheckCacheSeconds)
		checkedAt = if ok then os.clock() else nil
		checking = false
	end)
end

-- Whether the results card shows Invite: the last cached answer (the check runs at boot and again when it goes stale).
function Invite.visible(): boolean
	Invite.refresh()
	return allowed
end

-- Whether a tap now would open the prompt (the button rests for CooldownSeconds after a tap).
function Invite.ready(): boolean
	return InviteRules.canTap(lastTapAt, os.clock(), promptOpen)
end

function Invite.isPromptOpen(): boolean
	return promptOpen
end

local function setOpen(open: boolean)
	if promptOpen ~= open then
		promptOpen = open
		promptEvent:Fire(open)
	end
end

-- The player tapped Invite: open Roblox's prompt. The only place in the game that calls PromptGameInvite. Returns whether the
-- prompt was asked for; an error closes nothing and shows nothing.
function Invite.onTap(): boolean
	if not allowed or not Invite.ready() then
		return false
	end
	lastTapAt = os.clock()
	local options = Instance.new("ExperienceInviteOptions")
	for key, value in InviteRules.promptOptions() do
		options[key] = value
	end
	setOpen(true)
	local tapAt = lastTapAt
	task.delay(Config.Invite.PromptHoldMaxSeconds, function()
		if lastTapAt == tapAt then
			setOpen(false) -- the close event never came: stop holding the results card
		end
	end)
	local ok = pcall(function()
		SocialService:PromptGameInvite(player, options)
	end)
	if not ok then
		setOpen(false)
	end
	return ok
end

SocialService.GameInvitePromptClosed:Connect(function(who)
	if who == player then
		setOpen(false)
	end
end)

Invite.refresh()

return Invite
