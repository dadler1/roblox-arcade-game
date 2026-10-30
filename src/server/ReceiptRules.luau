--!nonstrict
-- Robux receipts: each PurchaseId is granted once. The id is recorded in the
-- profile together with the grant, with no yield in between, so the next
-- save holds both. Pure, so Lune can test it.

local Config = require(game.ReplicatedStorage.Shared.Config)

local ReceiptRules = {}

export type Result = "granted" | "already" | "failed"

function ReceiptRules.seen(profile: any, purchaseId: string): boolean
	return table.find(profile.receipts, purchaseId) ~= nil
end

-- Drops the oldest ids past Config.Data.MaxReceipts.
function ReceiptRules.trim(profile: any)
	while #profile.receipts > Config.Data.MaxReceipts do
		table.remove(profile.receipts, 1)
	end
end

function ReceiptRules.record(profile: any, purchaseId: string)
	table.insert(profile.receipts, purchaseId)
	ReceiptRules.trim(profile)
end

-- Runs grant(profile) unless this purchase was already granted. `grant` must
-- not yield and must change nothing when it returns false.
function ReceiptRules.apply(profile: any, purchaseId: string, grant: (any) -> boolean): Result
	if ReceiptRules.seen(profile, purchaseId) then
		return "already"
	end
	if not grant(profile) then
		return "failed"
	end
	ReceiptRules.record(profile, purchaseId)
	return "granted"
end

return ReceiptRules
