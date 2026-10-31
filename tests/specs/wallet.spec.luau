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
end
