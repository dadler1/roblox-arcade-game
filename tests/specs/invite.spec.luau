-- Invite on the results card (R-0082, docs/cards/play-with-friends.md criteria 2 to 4). The pure rules in shared/InviteRules: the
-- button shows only when CanSendGameInviteAsync ran without an error and said true; the cache; the cooldown; the prompt options
-- (the fixed launch tag, no custom message); a join with the tag. Then a static check of the source: PromptGameInvite is called
-- in one place only (Invite.onTap), CanSendGameInviteAsync only in a pcall, and nothing pays, counts or saves anything for inviting.

local fs = require("@lune/fs")

local INVITE = "src/client/Invite.luau"

-- Every .luau file under a folder.
local function files(dir: string, out: { string }?): { string }
	local list = out or {}
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			files(path, list)
		elseif name:match("%.luau$") then
			table.insert(list, path)
		end
	end
	return list
end

-- The body of `function Invite.<name>(` up to the next top-level `end`.
local function functionBody(source: string, name: string): string?
	local start = source:find("function Invite%." .. name .. "%(")
	if not start then
		return nil
	end
	local stop = source:find("\nend\n", start, true) or source:find("\nend\r\n", start, true)
	return source:sub(start, stop or #source)
end

return function(t)
	local InviteRules = t.load("src/shared/InviteRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local GameCopy = t.load("src/shared/GameCopy.luau")

	-- Criterion 2: shown only for a clean true.
	t.check("a clean true shows Invite", InviteRules.visible(true, true))
	t.check("false hides it", not InviteRules.visible(true, false))
	t.check("an error hides it", not InviteRules.visible(false, "HTTP 500"))
	t.check("an error that returned true-ish text hides it", not InviteRules.visible(false, true))
	t.check("nil hides it", not InviteRules.visible(true, nil))
	t.check("a truthy non-boolean hides it", not InviteRules.visible(true, "yes"))

	-- The cached answer.
	local cache = Config.Invite.CheckCacheSeconds
	t.check("no answer yet is stale", not InviteRules.cacheFresh(nil, 10))
	t.check("a new answer is fresh", InviteRules.cacheFresh(100, 101))
	t.check("an answer past the cache time is stale", not InviteRules.cacheFresh(100, 100 + cache))

	-- Criterion 3: a tap rests the button; the prompt never opens twice at once.
	local cooldown = Config.Invite.CooldownSeconds
	t.check("the first tap may open the prompt", InviteRules.canTap(nil, 5, false))
	t.check("a tap inside the cooldown may not", not InviteRules.canTap(100, 100 + cooldown - 0.1, false))
	t.check("a tap after the cooldown may", InviteRules.canTap(100, 100 + cooldown, false))
	t.check("a tap while the prompt is open may not", not InviteRules.canTap(nil, 5, true))
	t.check("the cooldown is a few seconds", cooldown >= 5 and cooldown <= 60)

	-- Criterion 3 and 4: the prompt carries the fixed tag only (no custom message, no inviter id).
	local options = InviteRules.promptOptions()
	t.equal("the launch tag", options.LaunchData, Config.Invite.LaunchData)
	local keys = {}
	for key in options do
		table.insert(keys, key)
	end
	t.deepEqual("the prompt options hold the launch tag and nothing else", keys, { "LaunchData" })
	t.check("the tag is a fixed word, not an id", type(Config.Invite.LaunchData) == "string" and not Config.Invite.LaunchData:match("%d"))

	-- Criterion 4: a join with the tag.
	t.check("a join with the tag is from an invite", InviteRules.fromInvite({ LaunchData = Config.Invite.LaunchData }))
	t.check("another tag is not", not InviteRules.fromInvite({ LaunchData = "other" }))
	t.check("no join data is not", not InviteRules.fromInvite(nil))
	t.check("a join with no launch data is not", not InviteRules.fromInvite({ SourcePlaceId = 1 }))

	-- The partner's name on "Waiting for %s".
	t.equal("a short name stays", InviteRules.shortName("Sam"), "Sam")
	t.equal("eight characters stay", InviteRules.shortName("Samantha"), "Samantha")
	t.equal("a long name is cut to eight and an ellipsis", InviteRules.shortName("MaximilianTheGreat20"), "Maximili…")
	t.equal("no name is empty", InviteRules.shortName(nil), "")
	t.equal("the waiting label", GameCopy.waitingFor(InviteRules.shortName("Sam")), "Waiting for Sam")
	t.equal("the offer label (Decisions 2026-12-02)", GameCopy.results.playTogether, "Play again together")
	t.equal("the invite label", GameCopy.results.invite, "Invite")
	for _, key in { "playTogether", "waitingFormat", "invite" } do
		local text = GameCopy.results[key]:lower()
		for _, word in { "hurry", "waiting for you", "last chance", "bonus", "reward", "ticket", "%d" } do
			t.check(("results.%s has no pressure or reward word (%s)"):format(key, word), not text:find(word))
		end
	end

	-- Static: where the invite API is called.
	local source = fs.readFile(INVITE)
	local promptCalls = {}
	for _, path in files("src") do
		local text = fs.readFile(path)
		if text:find(":PromptGameInvite(", 1, true) then
			table.insert(promptCalls, path)
		end
		t.check(path .. " sets no custom invite message", not text:find("PromptMessage", 1, true))
		if path ~= INVITE then
			t.check(path .. " does not call CanSendGameInviteAsync", not text:find(":CanSendGameInviteAsync(", 1, true))
		end
	end
	t.deepEqual("PromptGameInvite is called only in Invite.luau", promptCalls, { INVITE })
	local onTap = functionBody(source, "onTap")
	t.check("Invite.onTap exists", onTap ~= nil)
	local outside = source:gsub("function Invite%.onTap%(.-\nend\r?\n", "")
	t.check("the prompt is opened only inside Invite.onTap", onTap ~= nil and onTap:find(":PromptGameInvite(", 1, true) ~= nil)
	t.check("no :PromptGameInvite( call outside Invite.onTap", not outside:find(":PromptGameInvite(", 1, true))
	t.check("the prompt call is in a pcall", onTap ~= nil and onTap:find("pcall(function()\n\t\tSocialService:PromptGameInvite", 1, true) ~= nil)
	local refresh = functionBody(source, "refresh")
	t.check(
		"CanSendGameInviteAsync runs in a pcall",
		refresh ~= nil and refresh:find("pcall(function()\n\t\t\treturn SocialService:CanSendGameInviteAsync", 1, true) ~= nil
	)
	-- Criterion 3: no reward, quest or badge for inviting. The client module sends nothing to the server and names no reward.
	for _, word in { "FireServer", "InvokeServer", "addTickets", "Quest", "Badge", "tickets" } do
		t.check("Invite.luau has no " .. word, not source:find(word, 1, true))
	end
	for key in Config.Invite do
		t.check("Config.Invite has no reward number (" .. key .. ")", not key:lower():find("reward") and not key:lower():find("ticket"))
	end
	-- The prompt opens only from the button's tap: Results calls Invite.onTap in one place, inside a click handler.
	local results = fs.readFile("src/client/Results.luau")
	local _, taps = results:gsub("Invite%.onTap%(%)", "")
	t.equal("Results calls Invite.onTap once", taps, 1)
	t.check("inside the Invite button's onClick", results:find("GameCopy.results.invite, function()\n\t\t\tif Invite.onTap() then", 1, true) ~= nil)
end
