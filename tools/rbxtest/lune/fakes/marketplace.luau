--!nonstrict
-- FakeMarketplace: MarketplaceService plus a receipt delivery simulator.
--
--   market.ProcessReceipt = fn                       (the game assigns this; read it back as market.ProcessReceipt)
--   market:PromptProductPurchase(player, productId)  logged in market.prompts
--   market:PromptGamePassPurchase(player, passId)    logged in market.passPrompts
--   market:UserOwnsGamePassAsync(userId, passId)     answers from market.passes[userId][passId]
--   market:GetProductInfo(id, infoType)              answers from market.products[id], raises if missing
--   market:setProduct(id, { PriceInRobux = 50 })
--
-- Receipts, the way the engine delivers them to ProcessReceipt:
--   local decision = market:deliverReceipt(player, productId, purchaseId?)
--       builds { PlayerId, ProductId, PurchaseId, CurrencySpent, CurrencyType, PlaceIdWherePurchased },
--       calls the callback (yielding on the virtual clock, so the caller must be able to wait: use
--       the scenario's w:deliverReceipt) and returns the decision enum item.
--       A purchase that did not return PurchaseGranted stays in market.pending.
--   market:redeliver(purchaseId?)     delivers every pending receipt again (or one), as the engine
--                                     does after NotProcessedYet or when the player rejoins
--   market:deliverAgain(purchaseId)   delivers a receipt that was already granted (a duplicate)
--   market:deliverInOrder({ {player, productId, purchaseId}, ...}, order)  delivers in the given order
--   market.receipts                   every receipt ever built, by purchase id
--   market.decisions[purchaseId]      the last decision returned for it
--
-- Known differences from the engine:
--  * Nothing delivers a receipt by itself. The engine calls ProcessReceipt on its own for pending
--    purchases when a player joins and about once a minute; here a test calls redeliver (or sets
--    `autoRedeliverOnJoin` and wires `onPlayerAdded`).
--  * A callback that errors or never returns is treated as NotProcessedYet after
--    `callbackSeconds` of virtual time (the engine waits and retries later); the error is kept in
--    market.callbackErrors.
--  * PromptProductPurchase never completes a purchase by itself; the test decides when (and if)
--    to deliver the receipt. PromptProductPurchaseFinished is not fired.
--  * Currency and ids are made up, one receipt per deliverReceipt unless the id is given.

local roblox = require("@lune/roblox")

local FakeMarketplace = {}
FakeMarketplace.__index = FakeMarketplace

function FakeMarketplace.new(scheduler, options)
	local opts = options or {}
	local self = setmetatable({}, FakeMarketplace)
	rawset(self, "_state", {
		scheduler = scheduler,
		callback = nil,
		counter = 0,
		callbackSeconds = opts.callbackSeconds or 30,
		placeId = opts.placeId or 1,
	})
	rawset(self, "prompts", {})
	rawset(self, "passPrompts", {})
	rawset(self, "passes", {})
	rawset(self, "products", {})
	rawset(self, "receipts", {})
	rawset(self, "decisions", {})
	rawset(self, "pending", {}) -- purchase id -> receipt
	rawset(self, "callbackErrors", {})
	rawset(self, "deliveries", {}) -- { purchaseId, decision, t }
	return self
end

-- ProcessReceipt is a property the game assigns a function to.
function FakeMarketplace.__newindex(self, key, value)
	if key == "ProcessReceipt" then
		self._state.callback = value
	else
		rawset(self, key, value)
	end
end

local rawIndex = FakeMarketplace.__index
FakeMarketplace.__index = function(self, key)
	if key == "ProcessReceipt" then
		return (rawget(self, "_state") :: any).callback
	end
	return rawIndex[key]
end

function FakeMarketplace:PromptProductPurchase(player, productId)
	table.insert(self.prompts, { player = player, productId = productId, t = self._state.scheduler.now })
end

function FakeMarketplace:PromptGamePassPurchase(player, passId)
	table.insert(self.passPrompts, { player = player, passId = passId, t = self._state.scheduler.now })
end

function FakeMarketplace:UserOwnsGamePassAsync(userId, passId)
	local owned = self.passes[userId]
	return owned ~= nil and owned[passId] == true
end

function FakeMarketplace:setPass(userId, passId, owned)
	self.passes[userId] = self.passes[userId] or {}
	self.passes[userId][passId] = owned
end

function FakeMarketplace:GetProductInfo(id, _infoType)
	local info = self.products[id]
	if not info then
		error(("GetProductInfo failed: product %s does not exist"):format(tostring(id)), 0)
	end
	return table.clone(info)
end

function FakeMarketplace:setProduct(id, info)
	self.products[id] = info
end

local function userIdOf(player)
	return if type(player) == "number" then player else player.UserId
end

-- Builds a receipt for a purchase (a new purchase id unless one is given).
function FakeMarketplace:newReceipt(player, productId, purchaseId)
	local state = self._state
	state.counter += 1
	local id = purchaseId or ("purchase-%d"):format(state.counter)
	local receipt = {
		PlayerId = userIdOf(player),
		ProductId = productId,
		PurchaseId = id,
		CurrencySpent = 50,
		CurrencyType = roblox.Enum.CurrencyType.Robux,
		PlaceIdWherePurchased = state.placeId,
	}
	self.receipts[id] = receipt
	return receipt
end

-- Calls the callback with this receipt. Runs inside a scheduler thread (see Scheduler:call), so
-- the callback may yield. Returns the decision enum item, or NotProcessedYet if it raised or hung.
function FakeMarketplace:_deliver(receipt)
	local state = self._state
	local decisions = roblox.Enum.ProductPurchaseDecision
	local callback = state.callback
	local decision
	if type(callback) ~= "function" then
		decision = decisions.NotProcessedYet
	else
		local ok, result = state.scheduler:callFor(state.callbackSeconds, callback, receipt)
		if ok and result ~= nil then
			decision = result
		else
			table.insert(self.callbackErrors, { purchaseId = receipt.PurchaseId, error = tostring(if ok then "returned nil" else result) })
			decision = decisions.NotProcessedYet
		end
	end
	self.decisions[receipt.PurchaseId] = decision
	table.insert(self.deliveries, { purchaseId = receipt.PurchaseId, decision = decision, t = state.scheduler.now })
	if decision == decisions.PurchaseGranted then
		self.pending[receipt.PurchaseId] = nil
	else
		self.pending[receipt.PurchaseId] = receipt
	end
	return decision
end

function FakeMarketplace:deliverReceipt(player, productId, purchaseId)
	return self:_deliver(self:newReceipt(player, productId, purchaseId))
end

-- Delivers a receipt that already exists again (a duplicate delivery of a granted purchase).
function FakeMarketplace:deliverAgain(purchaseId)
	local receipt = assert(self.receipts[purchaseId], "no receipt " .. tostring(purchaseId))
	return self:_deliver(table.clone(receipt))
end

-- Delivers pending receipts again; returns { purchaseId = decision }.
function FakeMarketplace:redeliver(purchaseId)
	local out = {}
	local ids = {}
	for id in self.pending do
		if purchaseId == nil or id == purchaseId then
			table.insert(ids, id)
		end
	end
	table.sort(ids)
	for _, id in ids do
		out[id] = self:_deliver(table.clone(self.pending[id]))
	end
	return out
end

-- Delivers a batch in a chosen order: `purchases[i] = { player, productId, purchaseId? }`,
-- `order` is a list of indexes. Returns the decisions in delivery order.
function FakeMarketplace:deliverInOrder(purchases, order)
	local receipts = {}
	for i, p in purchases do
		receipts[i] = self:newReceipt(p[1], p[2], p[3])
	end
	local out = {}
	for _, i in order do
		table.insert(out, self:_deliver(receipts[i]))
	end
	return out
end

-- True when the decision means the purchase was granted.
function FakeMarketplace.isGranted(decision): boolean
	return decision == roblox.Enum.ProductPurchaseDecision.PurchaseGranted
end

return FakeMarketplace
