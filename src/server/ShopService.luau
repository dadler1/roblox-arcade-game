--!nonstrict
-- Robux purchases: ticket packs, the 2x boost and seasonal wheel spins.
-- Products are granted only through ProcessReceipt. Each PurchaseId is
-- granted once (ReceiptRules), and a purchase is confirmed only after a save
-- holding that id has succeeded.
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
local ReceiptRules = require(script.Parent.ReceiptRules)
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
	-- Never take Robux for a purchase that couldn't be saved.
	if not DataService.canSave(player) then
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

-- Applies a product to the player's in-memory profile. Must not yield, and
-- must change nothing when it returns false.
local function grantProduct(player: Player, key: string, product: any, p: any): boolean
	if product.tickets then
		DataService.addTickets(player, product.tickets)
		return true
	elseif key == "Boost" then
		p.boostUntil = math.max(os.time(), p.boostUntil) + Config.BoostSeconds
		DataService.push(player)
		return true
	elseif key == "SeasonalSpin" then
		return WheelService.spinSeasonal(player)
	end
	return false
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
	local result = ReceiptRules.apply(p, purchaseId, function(profile)
		return grantProduct(player, key, product, profile)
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
	local key, product = productByPurchaseId(receipt.ProductId)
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
	Players.PlayerRemoving:Connect(function(player)
		restrictedCache[player] = nil
	end)
end

return ShopService
