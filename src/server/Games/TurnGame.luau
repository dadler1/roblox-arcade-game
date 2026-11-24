--!nonstrict
-- Shared match logic for the turn-based board games: whose turn it is, the
-- turn timer, timeouts, forfeits and leaving. Each board game supplies its
-- rules through the `spec` table.
--
-- On a first timeout the server plays a random legal move so the game keeps
-- going; a player's second timeout forfeits the match.

local Config = require(game.ReplicatedStorage.Shared.Config)

export type Spec = {
	newState: () -> any,
	view: (state: any) -> any,
	apply: (state: any, payload: any) -> (boolean, any?),
	randomMove: (state: any) -> any?,
	turnBonus: number?, -- extra seconds per turn, e.g. to cover a move animation
	finishDelay: number?, -- seconds to let the final move animate before the result
}

local TurnGame = {}
TurnGame.__index = TurnGame

function TurnGame.new(ctx: any, spec: Spec)
	local self = setmetatable({}, TurnGame)
	self.ctx = ctx
	self.spec = spec
	self.state = spec.newState()
	self.timeouts = { 0, 0 }
	self.deadline = 0
	self.alive = true
	self.timerToken = 0
	return self
end

function TurnGame:broadcast()
	self.ctx.send(nil, {
		view = self.spec.view(self.state),
		turn = self.state.turn,
		deadline = self.deadline,
		timeouts = self.timeouts,
	})
end

function TurnGame:startTimer()
	self.timerToken += 1
	local token = self.timerToken
	local seconds = Config.BoardGames.TurnSeconds + (self.spec.turnBonus or 0)
	self.deadline = workspace:GetServerTimeNow() + seconds
	task.delay(seconds, function()
		if self.alive and token == self.timerToken then
			self:timeout()
		end
	end)
end

function TurnGame:timeout()
	local who = self.state.turn
	self.timeouts[who] += 1
	if self.timeouts[who] >= Config.BoardGames.TimeoutsToForfeit then
		self:finish({ winner = 3 - who, forfeit = true })
		return
	end
	local outcome = self.spec.randomMove(self.state)
	self:afterMove(outcome)
end

function TurnGame:afterMove(outcome: any?)
	if outcome then
		self:broadcast()
		local delay = self.spec.finishDelay or 0
		if delay <= 0 then
			self:finish(outcome)
			return
		end
		-- The board is decided; no more input while the last move plays out.
		self.pending = outcome
		self.timerToken += 1
		task.delay(delay, function()
			self:finish(outcome)
		end)
		return
	end
	self:startTimer()
	self:broadcast()
	self:queueBot()
end

-- Dev bot (StationService.seatBot, Studio only): the bot plays match seat `index`. It never moves on its own clock: after the
-- timer starts for its turn it waits `seconds`, then plays a random legal move through the spec (the move a timeout would play,
-- which the rules module validates). It is not a Player, so it earns nothing and has no timeout count.
function TurnGame:setBot(index: number, seconds: number)
	self.bot = { index = index, seconds = seconds }
end

function TurnGame:queueBot()
	local bot = self.bot
	if not bot or not self.alive or self.pending or self.state.turn ~= bot.index then
		return
	end
	local token = self.timerToken
	task.delay(bot.seconds, function()
		if self.alive and not self.pending and token == self.timerToken and self.state.turn == bot.index then
			self:afterMove(self.spec.randomMove(self.state))
		end
	end)
end

function TurnGame:finish(result: any)
	if not self.alive then
		return
	end
	self.alive = false
	self.timerToken += 1
	self.ctx.finish(result)
end

function TurnGame:start()
	self:startTimer()
	self:broadcast()
	self:queueBot()
end

function TurnGame:input(index: number, payload: any)
	if not self.alive or self.pending then
		return
	end
	if payload.forfeit == true then
		self:finish({ winner = 3 - index, forfeit = true })
		return
	end
	if index ~= self.state.turn then
		return
	end
	local ok, outcome = self.spec.apply(self.state, payload)
	if ok then
		self:afterMove(outcome)
	end
end

function TurnGame:leave(index: number)
	self:finish(self.pending or { winner = 3 - index, forfeit = true })
end

function TurnGame:destroy()
	self.alive = false
	self.timerToken += 1
end

return TurnGame
