--!nonstrict
-- The daily gift's server side (card B1b, docs/cards/daily-gift.md). GiftRules
-- decides; this wires it to the game: QuestService forwards every counted finished
-- match (the quest board's rule; a mog does not count), which makes the day's gift
-- ready, and the player claims it with GiftClaim. The tickets are paid through
-- DataService.addTickets (SKU Gift_Daily) in GiftFlow's fixed order, and the amount
-- always comes from Config.DailyGift: the client sends no number, only "show my
-- gift" and "claim", both throttled. Claims are refused when the visit isn't being
-- saved, so a stamp is never shown that would vanish on rejoin.

local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local GiftRules = require(Shared.GiftRules)
local Net = require(Shared.Net)
local Analytics = require(script.Parent.Analytics)
local AnalyticsEvents = require(script.Parent.AnalyticsEvents)
local DataService = require(script.Parent.DataService)
local DayClock = require(script.Parent.DayClock)
local GiftFlow = require(script.Parent.GiftFlow)

local GiftService = {}

local lastCall: { [Player]: { [string]: number } } = {}

local function allow(player: Player, what: string, gap: number): boolean
	local calls = lastCall[player]
	if not calls then
		calls = {}
		lastCall[player] = calls
	end
	local now = os.clock()
	if calls[what] and now - calls[what] < gap then
		return false
	end
	calls[what] = now
	return true
end

-- The player's profile and gift state, tidied if a saved copy was odd.
local function stateOf(player: Player): (any?, any?)
	local p = DataService.get(player)
	if not p then
		return nil, nil
	end
	local g = p.gift
	if type(g) ~= "table" or type(g.step) ~= "number" or type(g.claimedDay) ~= "number" or type(g.playedDay) ~= "number" then
		p.gift = GiftRules.sanitize(p.gift)
	end
	return p, p.gift
end

-- The gift as the client draws it: the rules' view, plus whether the player has played
-- (a finished first match unlocks the quest board too) and whether this visit is saved.
local function viewOf(player: Player, p: any, g: any): any
	local view = GiftRules.view(g, DayClock.today())
	view.seen = view.seen or (type(p.quests) == "table" and p.quests.unlocked == true)
	view.canSave = DataService.canSave(player)
	return view
end

-- Sends the player's gift. `claimed` is { step, reward } after a claim, `becameReady`
-- is true when a counted match has just made today's gift ready, and `refused` is the
-- reason a claim was turned down.
local function send(player: Player, p: any, g: any, extra: any?)
	if not player.Parent then
		return
	end
	local msg = { view = viewOf(player, p, g) }
	for k, v in extra or {} do
		msg[k] = v
	end
	Net.event("GiftState"):FireClient(player, msg)
end

local function log(player: Player, kind: string, step: number, reward: number)
	local ok, err = pcall(Analytics.custom, player, "DailyGift", reward, kind, tostring(step), Analytics.bucket(player))
	if not ok then
		warn("[GiftService] analytics failed:", err)
	end
end

-- A counted finished match, forwarded by QuestService (`ev` is { kind = "match", game,
-- outcome, seconds, ... }, already checked by QuestRules.counts). The first one each UTC
-- day makes the gift ready.
function GiftService.onCountedMatch(player: Player, ev: any)
	local p, g = stateOf(player)
	if not g then
		return
	end
	if GiftRules.record(g, ev, DayClock.today()) then
		log(player, "ready", GiftRules.view(g, DayClock.today()).next, 0)
		-- The "Gift ready!" card only plays when the visit is being saved; otherwise the panel says so.
		send(player, p, g, { becameReady = DataService.canSave(player) })
	end
end

-- Claims today's gift for a player. Returns the tickets paid, or nil and why not.
function GiftService.claim(player: Player): (number?, string?)
	local p, g = stateOf(player)
	if not g then
		return nil, "profile"
	end
	local ticketsBefore = p.tickets
	local reward, step, why = GiftFlow.claim(g, DayClock.today(), DataService.canSave(player), function(amount)
		DataService.addTickets(player, amount, AnalyticsEvents.gift("Daily"))
	end, function()
		return p.tickets ~= ticketsBefore
	end)
	if not reward then
		send(player, p, g, { refused = why })
		return nil, why
	end
	log(player, "claimed", step, reward)
	send(player, p, g, { claimed = { step = step, reward = reward } })
	return reward, nil
end

local function onRequest(player: Player)
	if not allow(player, "request", Config.DailyGift.RequestGapSeconds) then
		return
	end
	-- A request that arrives while the profile is still loading waits for it, so the gift is never left blank.
	local p, g = stateOf(player)
	if not p then
		DataService.waitFor(player)
		p, g = stateOf(player)
		if not p then
			return
		end
	end
	GiftRules.refresh(g, DayClock.today())
	send(player, p, g)
end

local function onClaim(player: Player)
	if not allow(player, "claim", Config.DailyGift.ClaimGapSeconds) then
		-- A tap inside the gap gets the current gift back, so the button never waits for nothing.
		local p, g = stateOf(player)
		if p then
			send(player, p, g)
		end
		return
	end
	GiftService.claim(player)
end

-- Sends the player's current gift (the quest dev commands use this after moving the day).
function GiftService.sync(player: Player)
	local p, g = stateOf(player)
	if p then
		send(player, p, g)
	end
end

-- Studio playtest shortcuts (DevCommands "gift"): "state" (default), "ready" (a counted
-- match), "claim", "day" (shift the shared UTC day, default +1), "step" (set the last
-- stamp) and "reset" (a new card).
function GiftService.dev(action: string, player: Player?, a: any?): string
	if not player then
		return "no player"
	end
	local p, g = stateOf(player)
	if not p then
		return "no profile"
	end
	if action == "reset" then
		p.gift = GiftRules.new()
		g = p.gift
		send(player, p, g)
	elseif action == "ready" then
		GiftService.onCountedMatch(player, { kind = "match", game = "Snake", outcome = "done", seconds = Config.Quests.MinMatchSeconds + 5 })
	elseif action == "claim" then
		local reward, why = GiftService.claim(player)
		if not reward then
			return "refused: " .. tostring(why)
		end
	elseif action == "day" then
		DayClock.shift(tonumber(a) or 1)
		send(player, p, g)
	elseif action == "step" then
		g.step = math.clamp(math.floor(tonumber(a) or 0), 0, Config.DailyGift.Steps)
		send(player, p, g)
	end
	local view = GiftRules.view(g, DayClock.today())
	return ("step=%d next=%d ready=%s claimedToday=%s day+%d"):format(
		view.step,
		view.next,
		tostring(view.ready),
		tostring(view.claimedToday),
		DayClock.offset()
	)
end

function GiftService.start()
	Net.event("GiftRequest").OnServerEvent:Connect(onRequest)
	Net.event("GiftClaim").OnServerEvent:Connect(onClaim)
	Players.PlayerRemoving:Connect(function(player)
		lastCall[player] = nil
	end)
end

return GiftService
