--!nonstrict
-- Pure rules for the results card's Invite button and the "Play again together" labels (R-0082, docs/cards/play-with-friends.md D3).
-- The client's Invite module feeds them the pcall answers and the clock, so Lune can test them with no SocialService.

local Config = require(script.Parent.Config)

local InviteRules = {}

-- The Invite button shows only when CanSendGameInviteAsync ran without an error and answered true. An error, false or anything
-- else hides it, with no message.
function InviteRules.visible(ok: boolean, answer: any): boolean
	return Config.Invite.Enabled == true and ok == true and answer == true
end

-- Whether a cached CanSendGameInviteAsync answer taken at `checkedAt` is still good at `now`.
function InviteRules.cacheFresh(checkedAt: number?, now: number): boolean
	return checkedAt ~= nil and now - checkedAt < Config.Invite.CheckCacheSeconds
end

-- Whether a tap at `now` may open the prompt: a tap rests the button for CooldownSeconds, and the prompt never opens while one is
-- already open.
function InviteRules.canTap(lastTapAt: number?, now: number, promptOpen: boolean?): boolean
	if promptOpen then
		return false
	end
	return lastTapAt == nil or now - lastTapAt >= Config.Invite.CooldownSeconds
end

-- The options the prompt is opened with: the fixed launch tag only. No custom message, no inviter id.
function InviteRules.promptOptions(): { [string]: any }
	return { LaunchData = Config.Invite.LaunchData }
end

-- Whether a join's data came from a results-card invite (the server logs JoinedFromInvite for these).
function InviteRules.fromInvite(joinData: any): boolean
	return type(joinData) == "table" and joinData.LaunchData == Config.Invite.LaunchData
end

-- A partner's name for "Waiting for %s": at most `max` characters (8) plus an ellipsis, counted in UTF-8 characters.
function InviteRules.shortName(name: string?, max: number?): string
	local limit = max or 8
	local text = name or ""
	local count = utf8.len(text)
	if not count then
		return string.sub(text, 1, limit)
	end
	if count <= limit then
		return text
	end
	return string.sub(text, 1, (utf8.offset(text, limit + 1) or #text + 1) - 1) .. "…"
end

return InviteRules
