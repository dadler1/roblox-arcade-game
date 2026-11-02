--!nonstrict
-- Which of a player's tickets were bought with Robux. Where paid random
-- items are restricted, bought tickets can't be spun on the prize wheels
-- (Roblox's paid-random-items rule covers currency bought with Robux), so
-- the profile counts them in `paidTickets`. Pure, so Lune can test it.
--
-- Gains: a purchase is all paid; a reason may mark part of another gain as
-- paid (a duplicate refund from a spin that used bought tickets). Spends use
-- bought tickets first, so they go to snacks and unrestricted spins, unless
-- the reason says `earnedOnly` (a restricted player's spin).

local TicketWallet = {}

function TicketWallet.earned(tickets: number, paid: number): number
	return math.max(0, tickets - paid)
end

-- True for a real, finite number (not NaN, infinity or another type).
function TicketWallet.isAmount(amount: any): boolean
	return type(amount) == "number" and math.abs(amount) < math.huge
end

-- The balance and paid count after changing tickets by `amount` (clamped at
-- 0, like DataService.addTickets). An amount that is not a finite number
-- changes nothing: a NaN balance would never save.
function TicketWallet.apply(tickets: number, paid: number, amount: number, reason: any): (number, number)
	if not TicketWallet.isAmount(amount) then
		return tickets, paid
	end
	local after = math.max(0, tickets + amount)
	local change = after - tickets
	if change > 0 then
		local paidGain = if reason and reason.type == "IAP" then change else math.min(change, (reason and reason.paid) or 0)
		paid += paidGain
	elseif change < 0 then
		if not (reason and reason.earnedOnly) then
			paid = math.max(0, paid + change)
		end
	end
	return after, math.min(paid, after)
end

return TicketWallet
