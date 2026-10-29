--!nonstrict
-- Robux purchases: ticket packs, the 2x boost and seasonal wheel spins.
-- Products are granted only through ProcessReceipt and saved before the
-- purchase is confirmed.
--
-- Because tickets can be bought, every wheel counts as a paid random item.
-- Where PolicyService says paid random items are restricted, all Robux
-- products are hidden, so the ticket wheels there run on earned tickets only.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local DataService = require(script.Parent.DataService)
local WheelService = require(script.Parent.WheelService)

local ShopService = {}

local restrictedCache: { [Player]: boolean } = {}
local priceCache: { [number]: number } = {}

local function isRestricted(player: Player): boolean
	local cached = restrictedCache[player]
	if cached ~= nil then
		return cached
	end
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	-- If the check fails, play it safe and treat the player as restricted.
	local restricted = not ok or (info :: any).ArePaidRandomItemsRestricted == true
	restrictedCache[player] = restricted
	return restricted
end

local function priceOf(id: number): number?
	if priceCache[id] then
		return priceCache[id]
	end
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(id, Enum.InfoType.Product)
	end)
	if ok and info and (info :: any).PriceInRobux then
		priceCache[id] = (info :: any).PriceInRobux
		return priceCache[id]
	end
	return nil
end

local function productEnabled(key: string): boolean
	local product = (Config.Products :: any)[key]
	if not product or product.id == 0 then
		return false
	end
	if key == "SeasonalSpin" and not WheelService.hasPrizes(Config.Season.id) then
		return false
	end
	return true
end

local function getShop(player: Player)
	local restricted = isRestricted(player)
	local list = {}
	for key, product in Config.Products :: any do
		list[key] = {
			name = product.name,
			tickets = product.tickets,
			enabled = not restricted and productEnabled(key),
			price = if product.id ~= 0 then priceOf(product.id) else nil,
		}
	end
	return { restricted = restricted, products = list, season = Config.Season }
end

local function buy(player: Player, key: any): boolean
	if type(key) ~= "string" or isRestricted(player) or not productEnabled(key) then
		return false
	end
	local product = (Config.Products :: any)[key]
	MarketplaceService:PromptProductPurchase(player, product.id)
	return true
end

local function productByPurchaseId(id: number): (string?, any?)
	for key, product in Config.Products :: any do
		if product.id ~= 0 and product.id == id then
			return key, product
		end
	end
	return nil, nil
end

local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local p = DataService.waitFor(player)
	if not p then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if table.find(p.receipts, receipt.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local key, product = productByPurchaseId(receipt.ProductId)
	if not key then
		warn("[ShopService] Unknown product", receipt.ProductId)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if product.tickets then
		DataService.addTickets(player, product.tickets)
	elseif key == "Boost" then
		p.boostUntil = math.max(os.time(), p.boostUntil) + Config.BoostSeconds
		DataService.push(player)
	elseif key == "SeasonalSpin" then
		if not WheelService.spinSeasonal(player) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
	end

	table.insert(p.receipts, receipt.PurchaseId)
	while #p.receipts > DataService.MAX_RECEIPTS do
		table.remove(p.receipts, 1)
	end
	if not DataService.save(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function ShopService.start()
	Net.func("GetShop").OnServerInvoke = getShop
	Net.func("BuyProduct").OnServerInvoke = buy
	MarketplaceService.ProcessReceipt = processReceipt
	Players.PlayerRemoving:Connect(function(player)
		restrictedCache[player] = nil
	end)
end

return ShopService
