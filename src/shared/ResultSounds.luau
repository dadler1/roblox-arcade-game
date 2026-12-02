--!nonstrict
-- Which sounds the Results card plays (R-0080), pure so Lune can test it. client/Results plays what `plan` returns.
--   * a payout opens with WinJingle; a real zero opens with a soft LoseSting; a spent pool ("Done for today") opens with nothing,
--     because it is not a loss;
--   * the count-up ticks on every TickEvery-th step below the last one, each a little higher (opts.rise);
--   * one catch when the flying tickets land.
-- Calm motion keeps the open sound and the catch and drops the ticks (the count has one step).

local Config = require(script.Parent.Config)

local ResultSounds = {}

-- input: { tickets, done, steps, reduced }. Returns { open = { name, volume }?, ticks = { step numbers }, tick = { name, volume }, catch = { name, volume }? }.
function ResultSounds.plan(input: { tickets: number, done: boolean?, steps: number, reduced: boolean? }): any
	local C = Config.Sound.Results
	local won = input.tickets > 0
	local spent = input.done == true and not won
	local plan = {
		open = nil,
		ticks = {},
		tick = { name = "UiTap", volume = C.TickVolume },
		catch = nil,
	}
	if won then
		plan.open = { name = "WinJingle", volume = C.WinVolume }
		plan.catch = { name = "Collect", volume = C.CatchVolume }
	elseif not spent then
		plan.open = { name = "LoseSting", volume = C.LoseVolume }
	end
	if won and not input.reduced then
		for k = C.TickEvery, input.steps - 1, C.TickEvery do
			table.insert(plan.ticks, k)
		end
	end
	return plan
end

return ResultSounds
