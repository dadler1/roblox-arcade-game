--!nonstrict
-- Mountain Racers driver bot (Studio only): a finish check for the race.
-- Card: the Mountain Racers finish check of docs/reviews/launch-ls2-ls4-studio.md (LS3, "Mountain Racers finish").
--
-- Why: a blind player (A and D taps) crashes 18 times and sees "Out of time" and +0 tickets. A finish needs a driver that reads
-- the track. This script plans a clean run from the race's seed with the same Sim the server runs (the lookahead bot of
-- tests/specs/racers.spec.luau) and sends it through the real MatchInput remote, paced one second at most ahead of the server clock.
-- The server steps the car from those inputs and decides the finish, the place and the payout, exactly as for a human.
-- The car on the client's own screen does not follow the bot (nothing presses a key); read the result card and MODE "read".
--
-- Studio only. Nothing here is in src/, so no dev command and no gate is involved. The bot sends only what a client sends.
-- Run with execute_luau, datamodel_type "Client", DURING a playtest (loadstring is off in a playtest: paste the file as the code,
-- with the CONFIG block edited). Take the Studio lock first (scripts/studio/README.md).
--   1. MODE "start": arms the bot. Returns at once. Do it BEFORE the player sits at a Mountain Racers cabinet.
--   2. Seat the player (Server: DevCommands:Invoke("seat", "<station>")) and let the race start. The bot plans the run when
--      the MatchState with `startAt` arrives (about 1 s of work), then sends inputs every STEP seconds until the race ends.
--   3. MODE "read": one line with the plan (finish tick and seconds, crashes), what was sent and the MatchResult fields.
--   4. MODE "stop": disconnects everything and clears the store.
-- MODE "plan" needs no match: it plans seed SEED and says if the track can be driven cleanly (a track or Sim change check).
--
-- The pure part (Driver.plan, Driver.due) is covered by tests/specs/racerdriver.spec.luau.

-- CONFIG ----------------------------------------------------------------------------------------------------------------
local MODE = "start" -- "start" | "read" | "stop" | "plan"
local SEED = 1 -- plan: the track seed
local AHEAD = 20 -- ticks sent ahead of the clock (the server accepts 60: MountainRacers AHEAD_TICKS)
local STEP = 0.1 -- seconds between sends (the MatchInput limit is 30 a second, burst 120)
local WAIT = 130 -- read: the longest wait for the race to end, in seconds
-- ----------------------------------------------------------------------------------------------------------------------

local Driver = {}

local LEFT, RIGHT = 1, 2
local ACTIONS = { 0, LEFT, RIGHT }
local LOOK_TICKS = 36 -- the lookahead: 6 ticks of the first action, then 30 of the second
local HOLD_TICKS = 6 -- one decision covers this many ticks
local FIRST_TICKS = 6

-- Plans one clean run. `Sim` is Shared/Sim/Racer, `track` a track table. Returns
-- { inputs = { { tick, bits } }, finishedAt = number?, crashes = number, ticks = number }.
-- `yield` (optional) is called every `yieldEvery` decisions, so a Studio thread does not freeze the engine.
function Driver.plan(Sim: any, track: any, yield: (() -> ())?, yieldEvery: number?): any
	local inputs = {}
	local bot = Sim.new(track)
	local decisions = 0
	while not bot.finishedAt and bot.tick < Sim.LimitTicks do
		local best, bestScore = 0, -math.huge
		for _, first in ACTIONS do
			for _, second in ACTIONS do
				local probe = Sim.clone(bot)
				for i = 1, LOOK_TICKS do
					Sim.step(probe, if i <= FIRST_TICKS then first else second)
				end
				local score = probe.d - 1000 * (probe.crashes - bot.crashes) - math.abs(probe.x) * 0.01
				if score > bestScore then
					best, bestScore = first, score
				end
			end
		end
		for _ = 1, HOLD_TICKS do
			if #inputs == 0 or inputs[#inputs][2] ~= best then
				table.insert(inputs, { bot.tick + 1, best })
			end
			Sim.step(bot, best)
		end
		decisions += 1
		if yield and yieldEvery and decisions % yieldEvery == 0 then
			yield()
		end
	end
	return { inputs = inputs, finishedAt = bot.finishedAt, crashes = bot.crashes, ticks = bot.tick }
end

-- The inputs from index `cursor` on whose tick is at most `maxTick`: returns them and the next cursor.
function Driver.due(inputs: { { number } }, cursor: number, maxTick: number): ({ { number } }, number)
	local chunk = {}
	while cursor <= #inputs and inputs[cursor][1] <= maxTick do
		table.insert(chunk, inputs[cursor])
		cursor += 1
	end
	return chunk, cursor
end

-- One scalar-valued line from a table, keys sorted: "a=1 b=x". Tables inside are shown as their length.
function Driver.line(tbl: any): string
	local out = {}
	for k, v in tbl do
		table.insert(out, tostring(k) .. "=" .. (if type(v) == "table" then "#" .. tostring(#v) else tostring(v)))
	end
	table.sort(out)
	return table.concat(out, " ")
end

-- Studio part -------------------------------------------------------------------------------------------------------------

local function studio(): string
	local RS = game:GetService("ReplicatedStorage")
	local RunService = game:GetService("RunService")
	if not RunService:IsStudio() then
		return "refused: this driver runs in Studio only"
	end
	local Shared = RS:WaitForChild("Shared")
	local Sim = require(Shared.Sim.Racer)
	local Gen = require(Shared.Sim.RacerTrackGen)
	local Net = require(Shared:WaitForChild("Net"))

	if MODE == "plan" then
		local track = Gen.generate(SEED)
		local began = os.clock()
		local plan = Driver.plan(Sim, track, task.wait, 40)
		return ("plan seed=%d: finished=%s at tick %s (%.1f s of race), crashes=%d, %d steering changes, planned in %.1f s"):format(
			SEED,
			tostring(plan.finishedAt ~= nil),
			tostring(plan.finishedAt),
			(plan.finishedAt or plan.ticks) / 60,
			plan.crashes,
			#plan.inputs,
			os.clock() - began
		)
	end

	local store = RS:FindFirstChild("RbxtestRacerDriver")
	if MODE == "stop" then
		if store then
			store:SetAttribute("Stop", true)
			task.wait(STEP * 3)
			store:Destroy()
		end
		return "stopped"
	end
	if MODE == "read" then
		if not store then
			return "not armed (run MODE start first)"
		end
		local waited = 0
		while not store:GetAttribute("Done") and waited < WAIT do
			task.wait(0.5)
			waited += 0.5
		end
		return ("done=%s match=%s seed=%s plan: finished=%s tick=%s crashes=%s changes=%s | sent %s inputs, last tick %s | result: %s"):format(
			tostring(store:GetAttribute("Done") == true),
			tostring(store:GetAttribute("MatchId")),
			tostring(store:GetAttribute("Seed")),
			tostring(store:GetAttribute("PlanFinished")),
			tostring(store:GetAttribute("PlanTick")),
			tostring(store:GetAttribute("PlanCrashes")),
			tostring(store:GetAttribute("PlanChanges")),
			tostring(store:GetAttribute("Sent")),
			tostring(store:GetAttribute("LastTick")),
			tostring(store:GetAttribute("Result"))
		)
	end

	-- MODE "start"
	if store then
		store:SetAttribute("Stop", true)
		task.wait(STEP * 3)
		store:Destroy()
	end
	store = Instance.new("Folder")
	store.Name = "RbxtestRacerDriver"
	store.Parent = RS
	local conns, match = {}, { id = nil, seed = nil }
	local function close()
		for _, c in conns do
			c:Disconnect()
		end
		table.clear(conns)
	end

	table.insert(
		conns,
		Net.event("MatchStart").OnClientEvent:Connect(function(start)
			if start.gameType ~= "MountainRacers" then
				return
			end
			match = { id = start.matchId, seed = start.seed or 1 }
			store:SetAttribute("MatchId", start.matchId)
			store:SetAttribute("Seed", match.seed)
			store:SetAttribute("Done", false)
		end)
	)
	table.insert(
		conns,
		Net.event("MatchResult").OnClientEvent:Connect(function(msg)
			if type(msg) == "table" and match.id then
				store:SetAttribute("Result", Driver.line(msg))
				store:SetAttribute("Done", true)
			end
		end)
	)
	table.insert(
		conns,
		Net.event("MatchState").OnClientEvent:Connect(function(matchId, data)
			if matchId ~= match.id or type(data) ~= "table" or not data.startAt or store:GetAttribute("Planned") then
				return
			end
			store:SetAttribute("Planned", true)
			local startAt = data.startAt
			task.spawn(function()
				local track = Gen.generate(match.seed)
				if data.checksum and data.checksum ~= Gen.checksum(track) then
					store:SetAttribute("Result", "track differs from the server's: no run")
					store:SetAttribute("Done", true)
					return
				end
				local plan = Driver.plan(Sim, track, task.wait, 40)
				store:SetAttribute("PlanFinished", plan.finishedAt ~= nil)
				store:SetAttribute("PlanTick", plan.finishedAt or plan.ticks)
				store:SetAttribute("PlanCrashes", plan.crashes)
				store:SetAttribute("PlanChanges", #plan.inputs)
				local cursor, sent, lastTick = 1, 0, 0
				while not store:GetAttribute("Stop") and not store:GetAttribute("Done") do
					local now = math.floor((workspace:GetServerTimeNow() - startAt) * 60)
					if now >= 1 then
						local chunk
						chunk, cursor = Driver.due(plan.inputs, cursor, now + AHEAD)
						sent += #chunk
						if #chunk > 0 then
							lastTick = chunk[#chunk][1]
						end
						Net.event("MatchInput"):FireServer(match.id, { inputs = chunk, upTo = now })
						store:SetAttribute("Sent", sent)
						store:SetAttribute("LastTick", lastTick)
					end
					task.wait(STEP)
				end
				close()
			end)
		end)
	)
	return "armed: seat the player at a Mountain Racers cabinet now; then run MODE read"
end

if rawget(_G, "RbxtestRacerDriverAsModule") then
	return Driver
end
return studio()
