--!nonstrict
-- Prize wheels. The server takes the cost, rolls the result and records it;
-- the client is only told which item to animate to.

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local DataService = require(script.Parent.DataService)

local WheelService = {}

local spinning: { [Player]: boolean } = {}

local function wheelById(id: string): any?
	for _, w in Config.Wheels do
		if w.id == id then
			return w
		end
	end
	return nil
end

-- Picks a rarity by the wheel's odds, skipping rarities with no items, then
-- an item of that rarity uniformly.
local function roll(odds: { [string]: number }, season: string?): Catalog.Item?
	local pool = Catalog.pool(season)
	local total = 0
	for _, rarity in Config.Rarities do
		if #pool[rarity] > 0 then
			total += odds[rarity] or 0
		end
	end
	if total <= 0 then
		return nil
	end
	local pick = math.random() * total
	for _, rarity in Config.Rarities do
		local items = pool[rarity]
		if #items > 0 then
			pick -= odds[rarity] or 0
			if pick <= 0 then
				return items[math.random(1, #items)]
			end
		end
	end
	-- Floating point leftovers land on the last available rarity.
	for i = #Config.Rarities, 1, -1 do
		local items = pool[Config.Rarities[i]]
		if #items > 0 then
			return items[math.random(1, #items)]
		end
	end
	return nil
end

function WheelService.hasPrizes(season: string?): boolean
	local pool = Catalog.pool(season)
	for _, rarity in Config.Rarities do
		if #pool[rarity] > 0 then
			return true
		end
	end
	return false
end

-- Grants a rolled item: new items go to the inventory, duplicates refund
-- tickets. Tells the client what to animate, and announces big wins.
local function grant(player: Player, wheelId: string, item: Catalog.Item)
	local p = DataService.get(player)
	if not p then
		return
	end
	local duplicate = p.inventory[item.id] == true
	local refund = 0
	if duplicate then
		refund = Config.DuplicateRefunds[item.rarity] or 0
		p.tickets += refund
	else
		p.inventory[item.id] = true
	end
	player:SetAttribute("Tickets", p.tickets)
	DataService.push(player)
	Net.event("WheelResult"):FireClient(player, {
		wheel = wheelId,
		itemId = item.id,
		duplicate = duplicate,
		refund = refund,
	})
	if Config.AnnounceRarities[item.rarity] then
		-- Sent after the client's spin animation so the reveal isn't spoiled.
		task.delay(4, function()
			Net.event("Announce"):FireAllClients(("%s spun a %s %s!"):format(player.DisplayName, item.rarity, item.name), item.rarity)
		end)
	end
end

function WheelService.spinSeasonal(player: Player): boolean
	local item = roll(Config.Season.odds, Config.Season.id)
	if not item then
		return false
	end
	grant(player, "Seasonal", item)
	return true
end

local function spin(player: Player, wheelId: any): (boolean, string?)
	if type(wheelId) ~= "string" then
		return false, "Unknown wheel."
	end
	if player:GetAttribute("InGame") then
		return false, "Finish your game first."
	end
	local wheel = wheelById(wheelId)
	if not wheel then
		return false, "Unknown wheel."
	end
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
	if not WheelService.hasPrizes(nil) then
		return false, "No prizes yet."
	end
	if p.tickets < wheel.cost then
		return false, ("You need %d tickets."):format(wheel.cost)
	end
	local item = roll(wheel.odds, nil)
	if not item then
		return false, "No prizes yet."
	end
	spinning[player] = true
	p.tickets -= wheel.cost
	grant(player, wheel.id, item)
	-- Short cooldown roughly matching the client animation.
	task.delay(3, function()
		spinning[player] = nil
	end)
	return true, nil
end

function WheelService.start()
	Net.func("SpinWheel").OnServerInvoke = spin
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		spinning[player] = nil
	end)
end

return WheelService
