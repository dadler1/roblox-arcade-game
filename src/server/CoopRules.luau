--!nonstrict
-- Pure rules that the games of kind "coop" (shared/GameRegistry) share (R-0073): which diminishing-returns steps apply, the
-- idle-partner gate and the practice-mode ticket count. StationService and TicketService call these; no players or data here,
-- so a spec can test them on their own.

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local GameRegistry = require(Shared.GameRegistry)

local CoopRules = {}

function CoopRules.isCoop(gameType: string): boolean
	local row = GameRegistry.get(gameType)
	return row ~= nil and row.kind == "coop"
end

-- The same-partner steps for a game: CoopSteps for a co-op game, nil (the caller uses Steps) for every other game.
function CoopRules.stepsFor(gameType: string)
	return if CoopRules.isCoop(gameType) then Config.DiminishingReturns.CoopSteps else nil
end

-- Idle-partner gate (finding 6): a player is paid only when the server counted Config.CoopPractice.MinInputs valid inputs from them.
function CoopRules.hasInput(inputs: { [number]: number }?, index: number): boolean
	return inputs ~= nil and (inputs[index] or 0) >= Config.CoopPractice.MinInputs
end

-- Whether a lone player may start this co-op game as practice (the game lists itself in Config.CoopPractice.Games).
function CoopRules.canPractice(gameType: string): boolean
	return CoopRules.isCoop(gameType) and Config.CoopPractice.Games[gameType] == true
end

-- Practice mode (finding 5): half the co-op tickets, rounded down, and only for progress (a base of at least 1). The divisor
-- comes from Config.Payouts.CoopPractice.
function CoopRules.practiceTickets(coopTickets: number): number
	if type(coopTickets) ~= "number" or coopTickets ~= coopTickets or coopTickets < 1 then
		return 0
	end
	return math.floor(coopTickets / Config.Payouts.CoopPractice.divisor)
end

return CoopRules
