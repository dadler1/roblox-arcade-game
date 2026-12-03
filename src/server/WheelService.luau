--!nonstrict
-- Prize wheels. The server takes the cost, rolls the result and records it;
-- the client is only told which item to animate to. It also keeps the pick meter
-- (card fair-claws, shared/PityRules): claw plays and counted games fill it, and the
-- play that fills it gives the player's pick. Only the server decides a meter prize.

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local PityRules = require(Shared.PityRules)
local QuestRules = require(Shared.QuestRules)
local RemoteGuard = require(script.Parent.RemoteGuard)
local VenueWheelRules = require(Shared.VenueWheelRules)
local WheelRules = require(Shared.WheelRules)
local Analytics = require(script.Parent.Analytics)
local AnalyticsEvents = require(script.Parent.AnalyticsEvents)
local DataService = require(script.Parent.DataService)
local TicketWallet = require(script.Parent.TicketWallet)

local WheelService = {}

local spinning: { [Player]: boolean } = {}
local lastVenueTurn: number? = nil -- when the lobby wheel last turned
local forced: { [Player]: string } = {} -- Studio dev command: the next spin's rarity
local lastPick: { [Player]: number } = {} -- os.clock of the player's last accepted SetPityTarget (Config.Pity.PickGapSeconds)
local lastNotice: { [Player]: number } = {} -- os.clock of the last refusal toast (Config.Pity.NoticeGapSeconds)
local pickLimiter = RemoteGuard.limiter(Config.RemoteGuard.PityTarget)

local rng = Random.new()

local function roll(odds: { [string]: number }, season: string?): Catalog.Item?
	return WheelRules.roll(Catalog.pool(season), odds, rng)
end

function WheelService.hasPrizes(season: string?): boolean
	return WheelRules.hasPrizes(Catalog.pool(season))
end

-- Grants a rolled item: new items go to the inventory, duplicates refund
-- tickets. Tells the client what to animate, and announces big wins. `viaMeter`:
-- the item is the pick meter's prize (never a duplicate, never announced).
local function grant(player: Player, wheel: any, item: Catalog.Item, paidUsed: number, viaMeter: boolean)
	local wheelId = wheel.id
	local p = DataService.get(player)
	if not p then
		return
	end
	local result = WheelRules.resolve(p.inventory, item)
	-- The pick, won by luck or from the meter, is cleared; the points stay. Before the push below, so it carries the new meter.
	PityRules.onPrize(p.pity, item.id)
	if result.refund > 0 then
		-- A refund from a spin paid with bought tickets stays bought.
		DataService.addTickets(player, result.refund, AnalyticsEvents.refund(item.rarity, paidUsed))
	else
		DataService.push(player)
	end
	Analytics.custom(player, "WheelPrize", 1, wheelId, item.rarity, if viaMeter then "meter" elseif result.duplicate then "duplicate" else "new")
	Net.event("WheelResult"):FireClient(player, {
		wheel = wheelId,
		itemId = item.id,
		duplicate = result.duplicate,
		refund = result.refund,
		pity = if viaMeter then true else nil,
	})
	-- The lobby wheel turns for everyone, with no player or prize in the message.
	local now = os.clock()
	if VenueWheelRules.shouldTurn(lastVenueTurn, now, Config.VenueWheel.MinSeconds) then
		lastVenueTurn = now
		Net.event("VenueWheelSpin"):FireAllClients()
	end
	-- Only a rare win is announced (Config.AnnounceMaxOdds), and never a meter prize.
	if WheelRules.shouldAnnounce(wheel, item, viaMeter) then
		-- Sent after the client's spin animation so the reveal isn't spoiled.
		task.delay(4, function()
			local text = ("%s spun a %s %s!"):format(player.DisplayName, item.rarity, item.name)
			Net.event("Announce"):FireAllClients(text, item.rarity)
			Net.event("VenueWheelWin"):FireAllClients(("%s won %s!"):format(player.DisplayName, item.name))
		end)
	end
end

local function spin(player: Player, wheelId: any): (boolean, string?)
	-- A forced rarity (Studio only) applies to this attempt only.
	local force = forced[player]
	forced[player] = nil
	if type(wheelId) ~= "string" then
		return false, "Unknown wheel."
	end
	if player:GetAttribute("InGame") then
		return false, "Finish your game first."
	end
	local wheel = WheelRules.find(wheelId)
	if not wheel then
		return false, "Unknown wheel."
	end
	-- A ticket wheel rolls from the ticket pool, the seasonal wheel from its season's pool.
	local seasonId = if wheel.season then Config.Season.id else nil
	local pool = Catalog.pool(seasonId)
	if spinning[player] then
		return false, "Already spinning."
	end
	local p = DataService.get(player)
	if not p then
		return false, "Still loading your profile."
	end
	if DataService.isTemporary(player) then
		return false, "Saving is down right now, so the wheels are paused. Try again later."
	end
	-- An empty rarity would quietly change the published odds.
	if not WheelRules.available(pool, wheel.odds) then
		return false, "This wheel is coming soon."
	end
	if p.tickets < wheel.cost then
		return false, ("You need %d tickets."):format(wheel.cost)
	end
	-- Where paid random items are restricted (or we don't know yet), only
	-- tickets earned by playing can be spun.
	local restricted = player:GetAttribute("ShopRestricted") ~= false
	if restricted and TicketWallet.earned(p.tickets, p.paidTickets) < wheel.cost then
		return false, "Only tickets you earn by playing can be spun here. Play a game to earn more!"
	end
	local item = roll(wheel.odds, seasonId)
	if force then
		local items = pool[force]
		item = if items and #items > 0 then items[rng:NextInteger(1, #items)] else item
	end
	if not item then
		return false, "No prizes yet."
	end
	spinning[player] = true
	local paidBefore = p.paidTickets
	-- Charge first: a play that was not paid moves no meter and grants nothing.
	if not DataService.addTickets(player, -wheel.cost, AnalyticsEvents.wheel(wheel.id, restricted)) then
		spinning[player] = nil
		return false, "Still loading your profile."
	end
	-- The pick meter, once the play is paid: the play's points go in first, and the play that fills the meter gives the pick in place
	-- of the roll (the reveal shows whatever the server decided). Bought and earned tickets count the same.
	local _, prizeId = PityRules.spin(p.pity, wheel, p.inventory)
	local prize = if prizeId then Catalog.get(prizeId) else nil
	if prize then
		item = prize
	end
	grant(player, wheel, item, paidBefore - p.paidTickets, prize ~= nil)
	Analytics.step(player, "FirstSpin")
	-- Short cooldown roughly matching the client animation.
	task.delay(3, function()
		spinning[player] = nil
	end)
	return true, nil
end

-- A finished game (StationService, beside QuestService.onMatch; never for a bot match): a counted one (QuestRules.counts: a win,
-- loss, draw or done of at least MinMatchSeconds) adds Config.Pity.PlayPoints, at most PlayDailyCap a UTC day. It reads the result
-- only after the payout, so it changes no ticket, outcome or message. Nothing changes on a temporary profile.
function WheelService.onMatch(player: Player, info: any)
	if type(info) ~= "table" then
		return
	end
	local p = DataService.get(player)
	if not p or DataService.isTemporary(player) then
		return
	end
	if not QuestRules.counts({ kind = "match", outcome = info.outcome, seconds = info.seconds }) then
		return
	end
	if PityRules.addPlay(p.pity, os.time()) > 0 then
		DataService.push(player)
	end
end

-- SetPityTarget: the player's pick (a Legendary pet id they do not own, or "" for none). The client is never trusted: the id is
-- checked here (PityRules.pickable), a loading or temporary profile is refused, and calls closer than PickGapSeconds are refused.
-- The points stay whatever the pick. Calls over the RemoteGuard limit get no answer. A refusal sends no push and at most one toast
-- in NoticeGapSeconds (the client's tile settles on its own after Config.Pity.UI.WaitSeconds). Only a real change is pushed.
local function refuse(player: Player, text: string)
	local now = os.clock()
	local last = lastNotice[player]
	if last and now - last < Config.Pity.NoticeGapSeconds then
		return
	end
	lastNotice[player] = now
	Net.event("Notice"):FireClient(player, text)
end

local function setTarget(player: Player, id: any)
	if not pickLimiter:allow(player, os.clock()) then
		return
	end
	local copy = Config.Pity.Copy
	if type(id) ~= "string" or #id > Config.Pity.MaxTargetId then
		return
	end
	local p = DataService.get(player)
	if not p then
		return
	end
	if DataService.isTemporary(player) then
		refuse(player, copy.Paused)
		return
	end
	local now = os.clock()
	local last = lastPick[player]
	if last and now - last < Config.Pity.PickGapSeconds then
		refuse(player, copy.RefusedWait)
		return
	end
	local before = p.pity.target
	if not PityRules.setTarget(p.pity, id, p.inventory) then
		refuse(player, copy.RefusedPet)
		return
	end
	lastPick[player] = now
	if p.pity.target ~= before then
		DataService.push(player)
	end
end

-- Studio dev command: make the player's next spin land on `rarity`.
function WheelService.forceRarity(player: Player, rarity: string)
	if game:GetService("RunService"):IsStudio() then
		forced[player] = rarity
	end
end

-- A temporary profile saves nothing, so its meter is paused: the client reads this attribute and shows "Meter paused."
local function markPaused(player: Player)
	if DataService.waitFor(player) and DataService.isTemporary(player) then
		player:SetAttribute(Config.Pity.PausedAttribute, true)
	end
end

function WheelService.start()
	Net.func("SpinWheel").OnServerInvoke = spin
	Net.event("SetPityTarget").OnServerEvent:Connect(setTarget)
	local Players = game:GetService("Players")
	Players.PlayerAdded:Connect(markPaused)
	for _, player in Players:GetPlayers() do
		task.spawn(markPaused, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		spinning[player] = nil
		forced[player] = nil
		lastPick[player] = nil
		lastNotice[player] = nil
		pickLimiter:clear(player)
	end)
end

return WheelService
