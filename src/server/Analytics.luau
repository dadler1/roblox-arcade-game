--!nonstrict
-- Sends the analytics events planned in AnalyticsEvents through
-- AnalyticsService. Every call is pcall-wrapped, so analytics can never
-- break a payout, spin or purchase. In Studio nothing is sent: events go to
-- a small buffer (DevCommands "events") and, with Config.Analytics.StudioLog,
-- to the output.

local AnalyticsService = game:GetService("AnalyticsService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local AnalyticsEvents = require(script.Parent.AnalyticsEvents)
local DataService = require(script.Parent.DataService)

local Analytics = {}

local IS_STUDIO = RunService:IsStudio()
local recent: { any } = {}
local HINT_STEPS = { FirstMatchFinished = true, FirstMogFinished = true, FirstSpin = true } -- FirstSpin ends the claw stage (R-0076)

local function record(kind: string, player: Player, args: any)
	table.insert(recent, { kind = kind, player = player.UserId, args = args })
	while #recent > Config.Analytics.DebugBufferSize do
		table.remove(recent, 1)
	end
	if IS_STUDIO and Config.Analytics.StudioLog then
		print("[Analytics]", kind, HttpService:JSONEncode(args))
	end
end

local function send(label: string, fn: () -> ())
	if IS_STUDIO or not Config.Analytics.Enabled then
		return
	end
	local ok, err = pcall(fn)
	if not ok then
		warn("[Analytics]", label, "failed:", err)
	end
end

-- The last events logged, oldest first (dev commands).
function Analytics.recent(): { any }
	return recent
end

function Analytics.bucket(player: Player): string
	return AnalyticsEvents.bucket(DataService.playSeconds(player))
end

function Analytics.custom(player: Player, name: string, value: number?, f1: string?, f2: string?, f3: string?)
	local ok, n, v, fields = pcall(AnalyticsEvents.custom, name, value, f1, f2, f3)
	if not ok then
		warn("[Analytics]", n)
		return
	end
	record("custom", player, { name = n, value = v, fields = fields })
	send(n, function()
		AnalyticsService:LogCustomEvent(player, n, v, fields)
	end)
end

-- Marks an onboarding step as reached and logs whichever steps are now due,
-- each with the playtime it took to reach it. Temporary profiles are never
-- saved, so their steps would be logged again later: they log nothing.
function Analytics.step(player: Player, stepName: string)
	local p = DataService.get(player)
	if not p or DataService.isTemporary(player) then
		return
	end
	local firstTime = type(p.onboarding.seen) ~= "table" or p.onboarding.seen[stepName] == nil
	local ok, due = pcall(AnalyticsEvents.reach, p.onboarding, stepName, math.floor(DataService.playSeconds(player)))
	if not ok then
		warn("[Analytics]", due)
		return
	end
	for _, step in due do
		record("onboarding", player, step)
		send(step.name, function()
			AnalyticsService:LogOnboardingFunnelStepEvent(player, step.index, step.name)
		end)
		Analytics.custom(player, "OnboardingTime", step.at, step.name)
	end
	-- These change what the first-steps hint shows (the first time only): tell the client now.
	if firstTime and HINT_STEPS[stepName] then
		pcall(DataService.push, player)
	end
end

local function cheapestWheel(): number
	local cost = math.huge
	for _, wheel in Config.Wheels do
		cost = math.min(cost, wheel.cost)
	end
	return cost
end

local function onTickets(player: Player, delta: number, balance: number, reason: any)
	local ok, e = pcall(AnalyticsEvents.economy, delta, balance, reason)
	if not ok then
		warn("[Analytics]", e)
	elseif e then
		record("economy", player, e)
		send(e.sku or e.transactionType, function()
			AnalyticsService:LogEconomyEvent(
				player,
				(Enum.AnalyticsEconomyFlowType :: any)[e.flow],
				AnalyticsEvents.CURRENCY,
				e.amount,
				e.endingBalance,
				e.transactionType,
				e.sku
			)
		end)
	end
	if balance >= cheapestWheel() then
		Analytics.step(player, "CanAffordSpin")
	end
end

local function onSession(player: Player, outcome: string, waited: number, fromV1: boolean)
	Analytics.custom(player, "DataSession", math.floor(waited), outcome, if fromV1 then "fromV1" else "current")
	if outcome == "acquired" or outcome == "tookOver" or outcome == "tempProfile" then
		Analytics.step(player, "Joined")
		local p = DataService.get(player)
		if p and p.tickets >= cheapestWheel() then
			Analytics.step(player, "CanAffordSpin")
		end
	end
end

function Analytics.start()
	DataService.observe(onTickets, onSession)
end

return Analytics
