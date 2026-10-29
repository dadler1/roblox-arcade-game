--!nonstrict
local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Rules = require(Shared.Rules.Checkers)
local TurnGame = require(script.Parent.TurnGame)

return {
	new = function(ctx: any)
		return TurnGame.new(ctx, {
			newState = function()
				return Rules.new(Config.BoardGames.CheckersDrawMoves)
			end,
			view = function(state)
				return { board = state.board, lock = state.lock, last = state.last, quiet = state.quiet }
			end,
			apply = function(state, payload)
				return Rules.apply(state, payload.from, payload.to)
			end,
			randomMove = function(state)
				-- Finish a whole turn, including any forced follow-up jumps.
				local mover = state.turn
				repeat
					local from, to = Rules.randomMove(state)
					local _, outcome = Rules.apply(state, from, to)
					if outcome then
						return outcome
					end
				until state.turn ~= mover
				return nil
			end,
		})
	end,
}
