-- The daily gift's rules (card B1b): config, the counting rule shared with the
-- quest board, ready and claim, one claim a day, a missed day never resets the
-- calendar, the last step and the new cycle, a sanitized save, what the client
-- sees, and a fuzz of the ceilings.

return function(t)
	local GiftRules = t.load("src/shared/GiftRules.luau")
	local GiftFlow = t.load("src/server/GiftFlow.luau")
	local QuestRules = t.load("src/shared/QuestRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local G = Config.DailyGift

	local DAY = 19996
	local function match(outcome: string, extra: any?)
		local ev = { kind = "match", game = "Snake", outcome = outcome, humans = 1, seconds = 60 }
		for k, v in extra or {} do
			ev[k] = v
		end
		return ev
	end
	-- A player who plays and claims on `day`; returns the tickets paid.
	local function playAndClaim(g: any, day: number): (number?, number?, string?)
		GiftRules.record(g, match("done"), day)
		return GiftRules.claim(g, day)
	end

	-- Config.
	do
		t.equal("seven steps", G.Steps, 7)
		t.equal("a reward for every step", #G.Rewards, G.Steps)
		local sum, biggest = 0, 0
		for step, reward in G.Rewards do
			t.check(("step %d pays a whole, positive number"):format(step), reward > 0 and reward % 1 == 0)
			sum += reward
			biggest = math.max(biggest, reward)
		end
		t.equal("the cycle pays CycleTotal", sum, G.CycleTotal)
		t.equal("a cycle pays 45", G.CycleTotal, 45)
		t.equal("the biggest step is the day ceiling", biggest, G.DayCeiling)
		t.equal("15 a day at most", G.DayCeiling, 15)
		t.equal("steps 1 and 6 pay 5", G.Rewards[1] + G.Rewards[6], 10)
		t.check("the last step pays the most", G.Rewards[G.Steps] == biggest)
		t.equal("rewardFor reads the list", GiftRules.rewardFor(3), G.Rewards[3])
		t.equal("step 6 pays 5", GiftRules.rewardFor(6), 5)
		t.equal("step 7 pays 15", GiftRules.rewardFor(7), 15)
		t.equal("it uses the quest board's day", GiftRules.dayOf(86400 * 3 + 5), QuestRules.dayOf(86400 * 3 + 5))
	end

	-- A gift needs one counted finished match that day.
	do
		local g = GiftRules.new()
		t.check("a new player has nothing ready", not GiftRules.ready(g, DAY))
		local reward, _, why = GiftRules.claim(g, DAY)
		t.check("no claim without a match", reward == nil and why == "played")
		t.equal("a refused claim changes nothing (step)", g.step, 0)
		t.equal("a refused claim changes nothing (day)", g.claimedDay, 0)
		for _, outcome in { "win", "loss", "draw", "done" } do
			local h = GiftRules.new()
			t.check(outcome .. " makes the gift ready", GiftRules.record(h, match(outcome), DAY) and GiftRules.ready(h, DAY))
		end
		for _, outcome in { "forfeit", "left", "dnf", "forfeitWin" } do
			local h = GiftRules.new()
			GiftRules.record(h, match(outcome), DAY)
			t.check(outcome .. " does not", not GiftRules.ready(h, DAY))
		end
		local short = GiftRules.new()
		GiftRules.record(short, match("win", { seconds = Config.Quests.MinMatchSeconds - 1 }), DAY)
		t.check("an instant match does not", not GiftRules.ready(short, DAY))
		local unknownLength = GiftRules.new()
		GiftRules.record(unknownLength, match("win", { seconds = false }), DAY)
		t.check("a match of unknown length counts, like a quest", GiftRules.ready(unknownLength, DAY))
		local mog = GiftRules.new()
		GiftRules.record(mog, { kind = "mog", humans = 1 }, DAY)
		t.check("a finished mog does not", not GiftRules.ready(mog, DAY))
		t.check("a mog is not counted", not GiftRules.counts({ kind = "mog" }))
		t.check("junk is not counted", not GiftRules.counts(nil) and not GiftRules.counts("match") and not GiftRules.counts({}))
		local boundary = GiftRules.new()
		GiftRules.record(boundary, match("win", { seconds = Config.Quests.MinMatchSeconds }), DAY)
		t.check("a match of exactly the minimum counts", GiftRules.ready(boundary, DAY))
		for _, outcome in { "win", "loss", "draw", "done", "forfeit", "left", "dnf", "forfeitWin", "nope" } do
			for _, seconds in { 5, 15, 60 } do
				local ev = match(outcome, { seconds = seconds })
				t.check(("same test as the quest board for a match: %s %ds"):format(outcome, seconds), GiftRules.counts(ev) == QuestRules.counts(ev))
			end
		end
		local first = GiftRules.new()
		t.check("the first record says the gift just became ready", GiftRules.record(first, match("win"), DAY))
		local claimedFirst = GiftRules.new()
		claimedFirst.claimedDay = DAY
		t.check("a match after today's claim doesn't say ready", not GiftRules.record(claimedFirst, match("win"), DAY))
		t.check("a second one does not", not GiftRules.record(first, match("win"), DAY))
	end

	-- Claiming pays the step once a day.
	do
		local g = GiftRules.new()
		GiftRules.record(g, match("win"), DAY)
		local reward, step = GiftRules.claim(g, DAY)
		t.equal("the first claim pays step 1", reward, 5)
		t.equal("and is step 1", step, 1)
		t.check("it is not ready after", not GiftRules.ready(g, DAY))
		local again, _, why = GiftRules.claim(g, DAY)
		t.check("a second claim the same day is refused", again == nil and why == "claimed")
		GiftRules.record(g, match("win"), DAY)
		local third = GiftRules.claim(g, DAY)
		t.check("more matches the same day do not make another gift", third == nil)
		t.equal("the step did not move", g.step, 1)
		t.check("claiming does not need a second record", GiftRules.claim(GiftRules.new(), DAY) == nil)
	end

	-- Seven days in a row: steps 1 to 7, then a new cycle.
	do
		local g = GiftRules.new()
		local paid = {}
		for i = 1, 9 do
			local reward, step = playAndClaim(g, DAY + i - 1)
			table.insert(paid, ("%d:%d"):format(step, reward))
		end
		t.equal("a week of claims, then step 1 again", table.concat(paid, " "), "1:5 2:5 3:5 4:5 5:5 6:5 7:15 1:5 2:5")
	end

	-- A missed day never resets the calendar.
	do
		local g = GiftRules.new()
		playAndClaim(g, DAY)
		playAndClaim(g, DAY + 1)
		local _, step = playAndClaim(g, DAY + 40) -- six weeks away
		t.equal("the next claim after a long break is the next step", step, 3)
		local view = GiftRules.view(g, DAY + 41)
		t.equal("the strip kept its stamps", view.filled, 3)
		t.equal("and points at step 4", view.next, 4)
		-- Missing the day after step 6 still lands on 7.
		local h = GiftRules.new()
		for i = 0, 5 do
			playAndClaim(h, DAY + i)
		end
		local reward, last = playAndClaim(h, DAY + 20)
		t.check("step 7 after a gap pays 15", last == 7 and reward == 15)
		local _, restart = playAndClaim(h, DAY + 21)
		t.equal("and the calendar starts again", restart, 1)
	end

	-- A gift not claimed that day is not carried and costs nothing.
	do
		local g = GiftRules.new()
		GiftRules.record(g, match("win"), DAY)
		t.check("ready on the day", GiftRules.ready(g, DAY))
		t.check("not ready the next day", not GiftRules.ready(g, DAY + 1))
		local reward, _, why = GiftRules.claim(g, DAY + 1)
		t.check("it can't be claimed late", reward == nil and why == "played")
		t.equal("the calendar didn't move", g.step, 0)
		local fresh = playAndClaim(g, DAY + 1)
		t.equal("a play the next day claims step 1", fresh, 5)
	end

	-- The clock: a day far ahead is pulled back, one day ahead is not.
	do
		local g = GiftRules.new()
		g.claimedDay = DAY + 1 -- another server a hop ahead
		GiftRules.record(g, match("win"), DAY)
		t.check("a claim a day ahead blocks today's", GiftRules.claim(g, DAY) == nil)
		local f = GiftRules.new()
		f.step, f.claimedDay, f.playedDay = 3, DAY + 500, DAY + 500
		GiftRules.refresh(f, DAY)
		t.equal("a far-future claim day is pulled back", f.claimedDay, DAY)
		t.equal("a far-future play day is no match at all", f.playedDay, 0)
		t.check("and it doesn't make a gift ready", not GiftRules.ready(f, DAY))
	end

	-- Saved state.
	do
		local clean = GiftRules.sanitize({ step = 3, claimedDay = 19990, playedDay = 19991 })
		t.equal("a saved step survives", clean.step, 3)
		t.equal("and the claimed day", clean.claimedDay, 19990)
		t.equal("and the played day", clean.playedDay, 19991)
		for _, junk in { "x", 5, true, {}, { step = "5" }, { step = -1 }, { step = 0 / 0 }, { step = math.huge } } do
			local g = GiftRules.sanitize(junk)
			t.check("junk saved state is a new calendar", g.step >= 0 and g.step <= G.Steps and g.claimedDay == 0 and g.playedDay == 0)
		end
		t.equal("a step past the calendar is the last one", GiftRules.sanitize({ step = 99 }).step, G.Steps)
		t.equal("a fraction is floored", GiftRules.sanitize({ step = 2.7, claimedDay = 5.9 }).claimedDay, 5)
		t.equal("nothing saved is a new calendar", GiftRules.sanitize(nil).step, 0)
		local g = GiftRules.sanitize({ step = G.Steps, claimedDay = DAY })
		local _, step = playAndClaim(g, DAY + 1)
		t.equal("a saved last step is followed by step 1", step, 1)
		-- Every field always exists, so the table can be saved.
		local count = 0
		for _ in GiftRules.sanitize({ step = 2 }) do
			count += 1
		end
		t.equal("three fields, no holes", count, 3)
	end

	-- What the client sees.
	do
		local g = GiftRules.new()
		local v = GiftRules.view(g, DAY)
		t.equal("seven stamps", v.steps, 7)
		t.equal("a reward for every stamp", #v.rewards, 7)
		t.equal("the last stamp is worth 15", v.rewards[7], 15)
		t.equal("a new player has no stamps", v.filled, 0)
		t.check("a new player has not played", not v.seen)
		t.equal("and the first step is next", v.next, 1)
		t.check("not ready, not claimed", not v.ready and not v.claimedToday)
		GiftRules.record(g, match("win"), DAY)
		v = GiftRules.view(g, DAY)
		t.check("ready after a match", v.ready and not v.claimedToday)
		t.check("a counted match means they have played", v.seen)
		GiftRules.claim(g, DAY)
		v = GiftRules.view(g, DAY)
		t.check("claimed today", v.claimedToday and not v.ready)
		t.equal("one stamp", v.filled, 1)
		-- After step 7 the strip shows full for the day and empty the next.
		for i = 1, 6 do
			playAndClaim(g, DAY + i)
		end
		v = GiftRules.view(g, DAY + 6)
		t.equal("seven stamps on the last day", v.filled, 7)
		v = GiftRules.view(g, DAY + 7)
		t.equal("a fresh strip the next day", v.filled, 0)
		t.equal("with step 1 next", v.next, 1)
		for key in v do
			t.check("no streak or missed-day field: " .. key, key ~= "streak" and key ~= "missed" and key ~= "days")
		end
	end

	-- The claim flow: saved first, one payment, the card back if paying fails.
	do
		local g = GiftRules.new()
		GiftRules.record(g, match("win"), DAY)
		local paid = {}
		local function pay(n)
			table.insert(paid, n)
		end
		local reward, step, why = GiftFlow.claim(g, DAY, false, pay)
		t.check("not saved: refused with saving", reward == nil and why == "saving")
		t.equal("and nothing paid", #paid, 0)
		t.equal("and the card didn't move", g.step, 0)
		t.check("and the day is still claimable", GiftRules.ready(g, DAY))
		reward, step, why = GiftFlow.claim(g, DAY, true, pay)
		t.check("saved: paid and stamped", reward == 5 and step == 1 and why == nil)
		t.equal("paid once", #paid, 1)
		reward, _, why = GiftFlow.claim(g, DAY, true, pay)
		t.check("a double tap is refused", reward == nil and why == "claimed")
		t.equal("and still paid once", #paid, 1)
		local fresh = GiftRules.new()
		reward, _, why = GiftFlow.claim(fresh, DAY, true, pay)
		t.check("no match today: refused with played", reward == nil and why == "played")
		t.equal("nothing paid", #paid, 1)
		-- Paying fails: the card goes back and the player can try again.
		local h = GiftRules.new()
		GiftRules.record(h, match("win"), DAY)
		reward, _, why = GiftFlow.claim(h, DAY, true, function()
			error("no profile")
		end)
		t.check("a failed payment is an error", reward == nil and why == "error")
		t.equal("the card is back (step)", h.step, 0)
		t.equal("the card is back (day)", h.claimedDay, 0)
		t.check("and the gift is still ready", GiftRules.ready(h, DAY))
		reward = GiftFlow.claim(h, DAY, true, pay)
		t.equal("a retry pays", reward, 5)
		-- Paying credited the tickets and then threw: the claim stands, so it can't be claimed again.
		local k = GiftRules.new()
		GiftRules.record(k, match("win"), DAY)
		local credited = false
		reward, step, why = GiftFlow.claim(k, DAY, true, function()
			credited = true
			error("push failed")
		end, function()
			return credited
		end)
		t.check("paid then threw: still a claim", reward == 5 and step == 1 and why == nil)
		t.equal("the card stays stamped", k.step, 1)
		reward, _, why = GiftFlow.claim(k, DAY, true, pay)
		t.check("and it can't be claimed again", reward == nil and why == "claimed")
		-- Seven days of claims pay the card.
		local j = GiftRules.new()
		local total = 0
		for day = DAY, DAY + 6 do
			GiftRules.record(j, match("win"), day)
			total += GiftFlow.claim(j, day, true, function() end) or 0
		end
		t.equal("seven claims pay 45", total, 45)
	end

	-- Fuzz: however a player plays, skips, hops between two servers a day apart and reloads
	-- their save, one day number never pays twice or more than the biggest stamp, any 7
	-- claims in a row pay exactly one card, skipped days never move the card, and the step
	-- stays on the card.
	do
		local worstDay, claims, runs = 0, 0, 0
		local bad = 0
		local outcomes = { "win", "loss", "draw", "done", "forfeit", "left", "dnf", "forfeitWin" }
		t.forSeeds("gift fuzz", 10000, function(seed, rng)
			local badBefore = bad
			local g = GiftRules.new()
			local day = DAY + rng:NextInteger(0, 6)
			local paidOn: { [number]: number } = {}
			local claimsOn: { [number]: number } = {}
			local rewards = {}
			for _ = 1, 40 do
				local before = g.step
				local skipped = false
				if rng:NextInteger(1, 3) == 1 then
					local gap = rng:NextInteger(0, 30)
					day += gap
					skipped = gap > 0
				end
				-- Two servers: one a day ahead of the other, sharing the player's state.
				local serverDay = day + (if rng:NextInteger(1, 4) == 1 then 1 else 0)
				-- Days passing (and a clock a day ahead) never move the card by themselves.
				GiftRules.refresh(g, serverDay)
				if skipped and g.step ~= before then
					bad += 1
				end
				local roll = rng:NextInteger(1, 5)
				if roll == 1 then
					GiftRules.record(g, match(outcomes[rng:NextInteger(1, #outcomes)], { seconds = rng:NextInteger(5, 120) }), serverDay)
				elseif roll == 2 then
					GiftRules.record(g, { kind = "mog", humans = rng:NextInteger(1, 2) }, serverDay)
				elseif roll == 3 then
					GiftRules.record(g, match("win"), serverDay)
				else
					local prior = g.step
					local reward, step = GiftRules.claim(g, serverDay)
					if reward then
						claims += 1
						table.insert(rewards, reward)
						paidOn[serverDay] = (paidOn[serverDay] or 0) + reward
						claimsOn[serverDay] = (claimsOn[serverDay] or 0) + 1
						if step ~= prior % G.Steps + 1 or reward ~= G.Rewards[step] then
							bad += 1
						end
					elseif g.step ~= prior then
						bad += 1
					end
				end
				if g.step < 0 or g.step > G.Steps then
					bad += 1
				end
				runs += 1
				-- Another state from the saved copy behaves the same (nothing hides in memory).
				if rng:NextInteger(1, 9) == 1 then
					g = GiftRules.sanitize(g)
				end
			end
			for _, n in claimsOn do
				if n > 1 then
					bad += 1
				end
			end
			for _, earned in paidOn do
				worstDay = math.max(worstDay, earned)
			end
			-- Claims in order: every run of 7 that starts at a stamp 1 pays the card.
			for first = 1, #rewards - G.Steps + 1 do
				local sum = 0
				for k = first, first + G.Steps - 1 do
					sum += rewards[k]
				end
				if sum ~= G.CycleTotal then
					bad += 1
				end
			end
			t.equal(("seed %d broke no rule"):format(seed), bad, badBefore)
		end)
		t.equal("no fuzz run broke a rule (claim order, one a day, skipped days, the card, 7 claims = 45)", bad, 0)
		t.check(("no day pays more than %d (worst %d)"):format(G.DayCeiling, worstDay), worstDay <= G.DayCeiling)
		t.check(("the fuzz ran with claims (%d) and runs (%d)"):format(claims, runs), t.singleSeed or (claims > 20000 and runs >= 400000))
	end
end
