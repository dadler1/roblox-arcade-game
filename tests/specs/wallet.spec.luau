-- Bought tickets: purchases count as paid, spends use paid tickets first
-- unless they must be earned, refunds keep their paid share, and the paid
-- count never exceeds the balance.

return function(t)
	local TicketWallet = t.load("src/server/TicketWallet.luau")
	local AnalyticsEvents = t.load("src/server/AnalyticsEvents.luau")

	local tickets, paid = TicketWallet.apply(40, 0, 100, AnalyticsEvents.purchase("TicketsSmall"))
	t.equal("purchase adds tickets", tickets, 140)
	t.equal("purchase is paid", paid, 100)
	t.equal("earned part", TicketWallet.earned(tickets, paid), 40)

	local t2, p2 = TicketWallet.apply(tickets, paid, 6, AnalyticsEvents.play("Snake"))
	t.equal("payout is earned", p2, 100)
	t.equal("payout adds tickets", t2, 146)

	t2, p2 = TicketWallet.apply(146, 100, -50, AnalyticsEvents.wheel("Basic"))
	t.equal("spin spends paid first", p2, 50)
	t2, p2 = TicketWallet.apply(146, 100, -8, AnalyticsEvents.snack("FizzyCola"))
	t.equal("snack spends paid first", p2, 92)

	local restrictedSpin = AnalyticsEvents.wheel("Basic", true)
	t2, p2 = TicketWallet.apply(146, 100, -40, restrictedSpin)
	t.equal("restricted spin leaves paid tickets alone", p2, 100)
	t.equal("restricted spin spends earned", TicketWallet.earned(t2, p2), 6)

	t2, p2 = TicketWallet.apply(96, 50, 15, AnalyticsEvents.refund("Rare", 50))
	t.equal("refund of a paid spin is paid", p2, 65)
	t2, p2 = TicketWallet.apply(96, 50, 15, AnalyticsEvents.refund("Rare", 0))
	t.equal("refund of an earned spin is earned", p2, 50)
	t2, p2 = TicketWallet.apply(96, 50, 15, AnalyticsEvents.refund("Rare", 4))
	t.equal("refund paid share is capped by what was paid", p2, 54)

	t2, p2 = TicketWallet.apply(10, 10, -50, AnalyticsEvents.wheel("Basic", true))
	t.equal("clamped at 0", t2, 0)
	t.equal("paid never exceeds the balance", p2, 0)
	t2, p2 = TicketWallet.apply(30, 20, 500, AnalyticsEvents.Dev)
	t.equal("dev grant is earned", p2, 20)

	-- A NaN, infinite or non-number amount changes nothing: the balance would never save.
	for _, bad in { 0 / 0, math.huge, -math.huge, "5", {}, true } do
		local label = if bad ~= bad then "NaN" else tostring(bad)
		t2, p2 = TicketWallet.apply(96, 50, bad, AnalyticsEvents.gift("Daily"))
		t.equal(label .. " leaves the balance alone", t2, 96)
		t.equal(label .. " leaves the paid count alone", p2, 50)
		t.check(label .. " is not an amount", not TicketWallet.isAmount(bad))
	end
	t.check("a real number is an amount", TicketWallet.isAmount(5) and TicketWallet.isAmount(-5) and TicketWallet.isAmount(0))

	-- Everything Config feeds to addTickets (pack sizes, refunds, gift and quest rewards) is finite.
	local Config = t.load("src/shared/Config.luau")
	local function finiteAmount(label: string, value: any)
		t.check(label .. " is a finite number", TicketWallet.isAmount(value))
	end
	for key, product in Config.Products do
		finiteAmount("product " .. key .. " tickets", product.tickets)
	end
	for rarity, refund in Config.DuplicateRefunds do
		finiteAmount("refund for " .. rarity, refund)
	end
	for index, reward in Config.DailyGift.Rewards do
		finiteAmount("gift reward " .. index, reward)
	end
	for index, slot in Config.Quests.Slots do
		finiteAmount("quest slot " .. index .. " reward", slot.reward)
	end
	finiteAmount("weekly quest reward", Config.Quests.Weekly.reward)
	local Snacks = t.load("src/shared/Snacks.luau")
	for _, snack in Snacks.list do
		finiteAmount("snack " .. snack.id .. " price", snack.price)
	end
end
