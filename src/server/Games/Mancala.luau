--!strict
local Rules = require(game.ReplicatedStorage.Shared.Rules.Mancala)
local TurnGame = require(script.Parent.TurnGame)

return {
	new = function(ctx: any)
		return TurnGame.new(ctx, {
			newState = Rules.new,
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
