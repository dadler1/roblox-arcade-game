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
				if payload.endTurn == true then
					return Rules.endTurn(state)
				end
				return Rules.apply(state, payload.from, payload.to)
			end,
			randomMove = function(state)
				-- Timing out mid-chain just ends the turn. Otherwise play one
				-- random move, and stop there if it was a jump that could go on.
				if not state.lock then
					local from, to = Rules.randomMove(state)
					local _, outcome = Rules.apply(state, from, to)
					if outcome or not state.lock then
						return outcome
					end
				end
				local _, outcome = Rules.endTurn(state)
				return outcome
			end,
		})
	end,
}
