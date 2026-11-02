--!nonstrict
-- Robux purchases: two ticket packs at one flat price per ticket.
-- Products are granted only through ProcessReceipt. Each PurchaseId is
-- granted once (ReceiptRules), and a purchase is confirmed only after a save
-- holding that id has succeeded.
--
-- Because tickets can be bought, every wheel counts as a paid random item.
-- Where PolicyService says paid random items are restricted, all Robux
-- products are hidden, so the ticket wheels there run on earned tickets only.
-- The player's ShopRestricted attribute tells the HUD whether to offer the
-- shop at all.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local AnalyticsEvents = require(script.Parent.AnalyticsEvents)
local DataService = require(script.Parent.DataService)
local ReceiptRules = require(script.Parent.ReceiptRules)
local ShopRules = require(script.Parent.ShopRules)
local Catalog = require(Shared.Catalog)
local RunService = game:GetService("RunService")

local ShopService = {}

local restrictedCache: { [Player]: boolean } = {}

-- Release gate: while the ticket wheels still hold placeholder (test) prizes,
-- live servers sell no ticket packs. Studio keeps the shop open for testing.
local function placeholderPrizes(): boolean
	for _, item in Catalog.Items do
		if item.test and not item.season then
			return true
		end
	end
	return false
end
local SHOP_CLOSED = placeholderPrizes() and not RunService:IsStudio()
local priceCache: { [number]: number } = {}

local function isRestricted(player: Player): boolean
	local cached = restrictedCache[player]
	if cached ~= nil then
		return cached
	end
	local ok, info = pcall(function()
		return PolicyService:GetPolicyInfoForPlayerAsync(player)
	end)
	-- Anything unclear counts as restricted.
	local restricted = ShopRules.restrictedFrom(ok, info)
	if not player.Parent then
		return restricted -- left during the lookup: don't cache
	end
	if restrictedCache[player] == nil then
		restrictedCache[player] = restricted
		player:SetAttribute("ShopRestricted", restricted)
	end
	return restrictedCache[player]
end

-- Studio dev command: pretend the player is (or isn't) restricted.
function ShopService.setRestricted(player: Player, restricted: boolean)
	restrictedCache[player] = restricted
	player:SetAttribute("ShopRestricted", restricted)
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

local function getShop(player: Player)
	local restricted = isRestricted(player)
	local prices = {}
	for _, product in Config.Products :: any do
		if product.id ~= 0 then
			prices[product.id] = priceOf(product.id)
		end
	end
	return { restricted = restricted, products = ShopRules.listing(restricted or SHOP_CLOSED, nil, prices) }
end

local function buy(player: Player, key: any): boolean
	if SHOP_CLOSED or not ShopRules.canBuy(isRestricted(player), key) then
		return false
	end
	-- Never take Robux for a purchase that couldn't be saved.
	if not DataService.canSave(player) then
		return false
	end
	local product = (Config.Products :: any)[key]
	MarketplaceService:PromptProductPurchase(player, product.id)
	return true
end

-- Applies a product to the player's in-memory profile. Must not yield, and
-- must change nothing when it returns false.
local function grantProduct(player: Player, key: string, product: any): boolean
	local grant = ShopRules.grantFor(key, product)
	if not grant then
		return false
	end
	-- Every part of the grant must apply: a refused addTickets (no session, a non-finite amount)
	-- fails the grant, so ProcessReceipt answers NotProcessedYet and nothing is recorded.
	-- Products grant tickets only today. A product with more parts must validate every part with a
	-- pure check before applying any, or roll back the applied parts when a later one fails, so a
	-- refused grant changes nothing (ANDing the results is not enough: parts already applied would
	-- stay and be granted again on redelivery).
	return DataService.addTickets(player, grant.tickets, AnalyticsEvents.purchase(key))
end

local NotProcessedYet = Enum.ProductPurchaseDecision.NotProcessedYet

-- Grants a purchase once per PurchaseId, then confirms it only after a save
-- holding that id has succeeded (also when it was granted earlier but that
-- save failed).
local function grantAndSave(player: Player, key: string, product: any, purchaseId: string): Enum.ProductPurchaseDecision
	local p = DataService.get(player)
	if not p or not DataService.canSave(player) then
		warn("[ShopService] Receipt not processed, profile not saveable:", purchaseId)
		return NotProcessedYet
	end
	local result = ReceiptRules.apply(p, purchaseId, function()
		return grantProduct(player, key, product)
	end)
	if result == "failed" then
		warn("[ShopService] Grant failed for", key, purchaseId)
		return NotProcessedYet
	end
	if not DataService.save(player) then
		warn("[ShopService] Receipt not processed, save failed:", purchaseId)
		return NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function processReceipt(receipt: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player or not DataService.waitFor(player) then
		return NotProcessedYet
	end
	local key, product = ShopRules.productByPurchaseId(receipt.ProductId)
	if not key then
		warn("[ShopService] Unknown product", receipt.ProductId)
		return NotProcessedYet
	end
	return grantAndSave(player, key, product, tostring(receipt.PurchaseId))
end

-- Studio dev command: processes a fake receipt for a product key, even one
-- whose id is still 0.
function ShopService.testReceipt(player: Player, key: string, purchaseId: string): string
	local product = (Config.Products :: any)[key]
	if not product then
		return "unknown product " .. tostring(key)
	end
	return grantAndSave(player, key, product, purchaseId).Name
end

function ShopService.start()
	Net.func("GetShop").OnServerInvoke = getShop
	Net.func("BuyProduct").OnServerInvoke = buy
	MarketplaceService.ProcessReceipt = processReceipt
	-- Look up the policy on join so the HUD knows whether to offer the shop.
	Players.PlayerAdded:Connect(isRestricted)
	for _, player in Players:GetPlayers() do
		task.spawn(isRestricted, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		restrictedCache[player] = nil
	end)
	if SHOP_CLOSED then
		warn("[ShopService] Ticket packs are off: the wheels still have placeholder prizes")
	end
	-- The price is decided in Config but set on the dashboard: catch drift.
	task.spawn(function()
		for key, product in Config.Products :: any do
			if product.id ~= 0 then
				local price = priceOf(product.id)
				if not price then
					warn(("[ShopService] Couldn't read the dashboard price of %s"):format(key))
				elseif price ~= product.robux then
					warn(("[ShopService] %s costs R$ %d on the dashboard but R$ %d in Config"):format(key, price, product.robux))
				end
			end
		end
	end)
end

return ShopService
