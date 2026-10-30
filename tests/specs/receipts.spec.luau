-- Robux receipts: a PurchaseId is granted once, a failed grant records
-- nothing, old ids are trimmed, and ids survive a save round trip.

return function(t)
	local ReceiptRules = t.load("src/server/ReceiptRules.luau")
	local ProfileSchema = t.load("src/server/ProfileSchema.luau")
	local Config = t.load("src/shared/Config.luau")

	do
		local p = ProfileSchema.new()
		local grants = 0
		local function grant(profile)
			grants += 1
			profile.tickets += 100
			return true
		end
		t.equal("first delivery is granted", ReceiptRules.apply(p, "purchase-1", grant), "granted")
		t.equal("second delivery is already granted", ReceiptRules.apply(p, "purchase-1", grant), "already")
		t.equal("grant ran once", grants, 1)
		t.equal("tickets added once", p.tickets, 100)
		t.check("id recorded", ReceiptRules.seen(p, "purchase-1"))
	end

	do
		local p = ProfileSchema.new()
		local result = ReceiptRules.apply(p, "purchase-2", function()
			return false
		end)
		t.equal("failing grant reports failed", result, "failed")
		t.check("failing grant records nothing", not ReceiptRules.seen(p, "purchase-2") and #p.receipts == 0)
	end

	do
		local p = ProfileSchema.new()
		local max = Config.Data.MaxReceipts
		for i = 1, max + 1 do
			ReceiptRules.record(p, "id" .. i)
		end
		t.equal("receipts capped", #p.receipts, max)
		t.check("oldest dropped", not ReceiptRules.seen(p, "id1"))
		t.check("newest kept", ReceiptRules.seen(p, "id" .. (max + 1)))
	end

	do
		local p = ProfileSchema.new()
		ReceiptRules.apply(p, "purchase-3", function()
			return true
		end)
		local reloaded = ProfileSchema.reconcile(ProfileSchema.serialize(p, nil))
		t.check("id survives serialize and reconcile", ReceiptRules.seen(reloaded, "purchase-3"))
		t.equal(
			"reloaded profile won't grant again",
			ReceiptRules.apply(reloaded, "purchase-3", function()
				return true
			end),
			"already"
		)
	end
end
