--!nonstrict
-- How each solo cabinet pays and what its results card says. StationService.payout calls the entry of a game whose registry row
-- has payout "pooled" (shared/GameRegistry). An entry takes the player, the result the game module finished with and the
-- ticket service, pays through the matching TicketService method and returns the outcome name, the score the board records
-- (nil for none) and the message for the results card. The ticket service comes in as an argument, so a spec can pass a stub.

local Shared = game.ReplicatedStorage.Shared
local GameCopy = require(Shared.GameCopy)

local GamePayouts = {}

type Entry = (player: Player, result: any, tickets: any) -> (string, number?, { [string]: any })

-- The fields every solo results card has once the pool has paid: the tickets, the note and the pool flags, and Play Again.
local function card(title: string, detail: string, pay: any): { [string]: any }
	return {
		title = title,
		detail = detail,
		tickets = pay.tickets,
		note = pay.note,
		done = pay.done,
		half = pay.half,
		replay = true,
	}
end

GamePayouts.solo = {
	SnackDrop = function(player, result, tickets)
		local pay = tickets.paySnackDrop(player, result.score)
		local detail = ("Score %d · %d snacks caught · stunned %d×"):format(result.score, result.caught, result.stuns)
		return "done", result.score, card("Time's up!", detail, pay)
	end,
	BasketToss = function(player, result, tickets)
		local pay = tickets.payBasketToss(player, result.score)
		local detail = ("Score %d · %d baskets from %d shots"):format(result.score, result.baskets, result.shots)
		return "done", result.score, card("Time's up!", detail, pay)
	end,
	FizzFloat = function(player, result, tickets)
		-- A round with no accepted input pays nothing and is not a finished match for quests or the gift.
		local pay = if result.idle then { tickets = 0 } else tickets.payFizzFloat(player, result.score)
		local title = if result.idle
			then GameCopy.fizzFloat.ended
			elseif result.landed >= result.launches then GameCopy.fizzFloat.fullTable
			elseif result.landed > 0 then GameCopy.fizzFloat.tasty
			else GameCopy.fizzFloat.goodFizz
		local message = {
			title = title,
			detail = ("Score %d · %d of %d plates"):format(result.score, result.landed, result.launches),
			tickets = pay.tickets,
			note = pay.note,
			replay = true,
		}
		return if result.idle then "idle" else "done", if result.idle then nil else result.score, message
	end,
	MoleMallet = function(player, result, tickets)
		-- A round with no accepted tap pays nothing and is not a finished match for quests or the gift.
		local pay = if result.idle then { tickets = 0 } else tickets.payMoleMallet(player, result.score)
		local message = {
			title = if result.idle then GameCopy.moleMallet.ended else GameCopy.moleMallet.timeUp,
			detail = GameCopy.boops(result.score),
			tickets = pay.tickets,
			note = pay.note,
			done = pay.done,
			half = pay.half,
			replay = true,
		}
		return if result.idle then "idle" else "done", if result.idle then nil else result.score, message
	end,
	RunEscape = function(player, result, tickets)
		local pay = tickets.payRunEscape(player, result.score)
		local c = result.counts
		local detail = ("Tokens %d/%d/%d/%d = %d · time bonus %d · score %d"):format(c[1], c[2], c[3], c[4], result.points, result.bonus, result.score)
		return "done", result.score, card(if result.escaped then "You escaped!" else "Locked in!", detail, pay)
	end,
	Snake = function(player, result, tickets)
		local pay = tickets.paySnake(player, result.fruit)
		return "done", result.fruit, card("Game over", ("You ate %d fruit."):format(result.fruit), pay)
	end,
} :: { [string]: Entry }

return GamePayouts
