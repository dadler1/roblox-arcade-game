--!nonstrict
-- Prize wheels. The server takes the cost, rolls the result and records it;
-- the client is only told which item to animate to.

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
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

local rng = Random.new()

local function roll(odds: { [string]: number }, season: string?): Catalog.Item?
	return WheelRules.roll(Catalog.pool(season), odds, rng)
end

function WheelService.hasPrizes(season: string?): boolean
	return WheelRules.hasPrizes(Catalog.pool(season))
end

-- Grants a rolled item: new items go to the inventory, duplicates refund
-- tickets. Tells the client what to animate, and announces big wins.
local function grant(player: Player, wheelId: string, item: Catalog.Item, paidUsed: number)
	local p = DataService.get(player)
	if not p then
		return
	end
	local result = WheelRules.resolve(p.inventory, item)
	if result.refund > 0 then
		-- A refund from a spin paid with bought tickets stays bought.
		DataService.addTickets(player, result.refund, AnalyticsEvents.refund(item.rarity, paidUsed))
	else
		DataService.push(player)
	end
	Analytics.custom(player, "WheelPrize", 1, wheelId, item.rarity, if result.duplicate then "duplicate" else "new")
	Net.event("WheelResult"):FireClient(player, {
		wheel = wheelId,
		itemId = item.id,
		duplicate = result.duplicate,
		refund = result.refund,
	})
	-- The lobby wheel turns for everyone, with no player or prize in the message.
	local now = os.clock()
	if VenueWheelRules.shouldTurn(lastVenueTurn, now, Config.VenueWheel.MinSeconds) then
		lastVenueTurn = now
		Net.event("VenueWheelSpin"):FireAllClients()
	end
	if Config.AnnounceRarities[item.rarity] then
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
	DataService.addTickets(player, -wheel.cost, AnalyticsEvents.wheel(wheel.id, restricted))
	grant(player, wheel.id, item, paidBefore - p.paidTickets)
	Analytics.step(player, "FirstSpin")
	-- Short cooldown roughly matching the client animation.
	task.delay(3, function()
		spinning[player] = nil
	end)
	return true, nil
end

-- Studio dev command: make the player's next spin land on `rarity`.
function WheelService.forceRarity(player: Player, rarity: string)
	if game:GetService("RunService"):IsStudio() then
		forced[player] = rarity
	end
end

function WheelService.start()
	Net.func("SpinWheel").OnServerInvoke = spin
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		spinning[player] = nil
		forced[player] = nil
	end)
end

return WheelService
