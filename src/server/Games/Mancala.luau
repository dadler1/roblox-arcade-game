--!nonstrict
local Rules = require(game.ReplicatedStorage.Shared.Rules.Mancala)
local TurnGame = require(script.Parent.TurnGame)

return {
	new = function(ctx: any)
		return TurnGame.new(ctx, {
			newState = Rules.new,
			-- Clients animate each move for up to about 2 seconds.
			turnBonus = 2,
			view = function(state)
				return { pits = state.pits, last = state.last }
			end,
			apply = function(state, payload)
				return Rules.apply(state, payload.pit)
			end,
			randomMove = function(state)
				local _, outcome = Rules.apply(state, Rules.randomMove(state))
				return outcome
			end,
		})
	end,
}
