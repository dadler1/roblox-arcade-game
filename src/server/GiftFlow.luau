--!nonstrict
-- The order of a daily gift claim (card B1b), kept apart from the data store so Lune
-- can test it: check that progress can be saved, move the card, pay, and put the card
-- back if paying failed. It never yields, so the saved day and the ticket change
-- cannot come apart and a double tap pays once. GiftService passes the real
-- DataService calls in.

local GiftRules = require(game.ReplicatedStorage.Shared.GiftRules)

local GiftFlow = {}

-- Claims today's gift. `canSave` says whether this visit's progress is being kept;
-- `pay(reward)` gives the tickets and may throw; `credited()` says whether the balance
-- already changed (addTickets credits first and can only fail after that). Returns the
-- reward and the stamp reached, or nil and why: "saving", "played", "claimed" or
-- "error". A refusal leaves the state exactly as it was. If paying threw after the
-- tickets were credited the claim stands, so a stuck failure can never be claimed again.
function GiftFlow.claim(g: any, day: number, canSave: boolean, pay: (number) -> (), credited: (() -> boolean)?): (number?, number?, string?)
	if not canSave then
		return nil, nil, "saving"
	end
	local before = { step = g.step, claimedDay = g.claimedDay, playedDay = g.playedDay }
	local reward, step, why = GiftRules.claim(g, day)
	if not reward then
		return nil, nil, why
	end
	local ok, err = pcall(pay, reward)
	if not ok then
		warn("[GiftFlow] payment failed:", err)
		if credited and credited() then
			return reward, step, nil
		end
		g.step, g.claimedDay, g.playedDay = before.step, before.claimedDay, before.playedDay
		return nil, nil, "error"
	end
	return reward, step, nil
end

return GiftFlow
