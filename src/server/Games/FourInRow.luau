--!nonstrict
local Rules = require(game.ReplicatedStorage.Shared.Rules.FourInRow)
local TurnGame = require(script.Parent.TurnGame)

return {
	new = function(ctx: any)
		return TurnGame.new(ctx, {
			newState = Rules.new,
			view = function(state)
				return { cells = state.cells, last = state.last, line = state.line }
			end,
			apply = function(state, payload)
				return Rules.apply(state, payload.col)
			end,
			randomMove = function(state)
				local _, outcome = Rules.apply(state, Rules.randomMove(state))
				return outcome
			end,
		})
	end,
}
