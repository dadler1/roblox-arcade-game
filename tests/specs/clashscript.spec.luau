-- The script of a Timing Clash match (R-0043 P6): what the client plays from each server message. No pedestals, lanterns or call-out
-- signs; the sweep drift from the sweep start; the held two-shot while the lamps light; the showcase on its three fixed beats and
-- never in the sweep; the cannon and the winner moment from the result; no end pedestals.

return function(t)
	t.tag("ui", "aura")
	local ClashScript = t.load("src/shared/ClashScript.luau")
	local MogScript = t.load("src/shared/MogScript.luau")
	local MogShots = t.load("src/shared/MogShots.luau")
	local Showcase = t.load("src/shared/ClashShowcase.luau")
	local Config = t.load("src/shared/Config.luau")
	local clash = Config.AuraClash

	local function kinds(actions)
		local set = {}
		for _, a in actions do
			set[a.kind] = (set[a.kind] or 0) + 1
		end
		return set
	end
	local function ordered(actions)
		for i = 2, #actions do
			if actions[i].at < actions[i - 1].at then
				return false
			end
		end
		return true
	end

	-- The opening ---------------------------------------------------------------------------------------------------------------------
	local start = {
		kind = "start",
		mode = "clash",
		layout = "room",
		intro = "full",
		rematch = false,
		startedAt = 100,
		warpAt = 100.3,
		introBeats = {
			{ name = "warp", at = 100, ends = 101.2 },
			{ name = "establish", at = 101.2, ends = 102.4 },
			{ name = "introA", at = 102.4, ends = 103.8 },
			{ name = "introB", at = 103.8, ends = 105.2 },
		},
		skipFrom = 101,
		introEndsAt = 105.2,
		firstReadAt = 105.6,
		seat = 1,
	}
	local worn = {
		[1] = { Hat = { id = "x", rarity = "Rare" }, Back = { id = "y", rarity = "Legendary" }, Pet = { id = "z", rarity = "Common" } },
	}
	local plan = ClashScript.startPlan(start, worn)
	local k = kinds(plan.actions)
	t.check("the opening is in time order", ordered(plan.actions))
	for _, gone in
		{ "rise", "sink", "endRise", "status", "statusHide", "thinking", "lanternsOff", "spin", "moveSigns", "clearMoveSigns", "clearSigns", "sign", "pip" }
	do
		t.check("the opening has no " .. gone .. " (the pedestals' world)", k[gone] == nil)
	end
	t.check("the opening still warps and walks on", k.fadeOut == 1 and k.fadeIn == 1 and k.walkOn == 1)
	t.check("the opening still has the plaques", k.plaque == 2)
	t.check("the opening keeps the Skip window", k.skipOpen == 1 and k.skipClose == 1)
	t.equal("the overlay waits from the end of the intro", k.clashPhase, 1)
	local waiting
	for _, a in plan.actions do
		if a.kind == "clashPhase" then
			waiting = a
		end
	end
	t.equal("...exactly at the end of the intro", waiting.at, start.introEndsAt)
	t.equal("the waiting state is named", waiting.phase, "waiting")
	local holds = 0
	for _, a in plan.actions do
		if a.kind == "shot" and a.at == start.introEndsAt then
			holds += 1
			t.equal("the camera holds the two-shot after the intro", a.beat, ClashScript.HoldBeat)
		end
		if a.kind == "shot" then
			t.check("no pick shot in a clash (" .. a.beat .. ")", a.beat ~= "pick" and a.beat ~= "pickSetup")
		end
	end
	t.equal("one hold shot", holds, 1)
	t.check("the read script's first-read plan is not there", plan.actions[#plan.actions].kind ~= "rise")

	-- the entrance showcase: each close-up plays that player's gear (only seat 1 has gear here)
	local entrance = {}
	for _, a in plan.actions do
		if a.kind == "showcase" then
			table.insert(entrance, a)
		end
	end
	t.equal("three worn pieces play on the entrance", #entrance, 3)
	for _, a in entrance do
		t.equal("the entrance beat", a.beat, "entrance")
		t.equal("only the worn seat plays", a.seat, 1)
		t.check(a.slot .. " starts inside the first close-up", a.at >= 102.4 and a.at <= 103.8)
		t.check(a.slot .. " ends inside the first close-up", a.at + a.entry.seconds <= 103.8 + 1e-6)
	end

	-- the opponent's gear is not known at the plan: its entrances are resolved on the day (a showcaseLate action per close-up)
	local latePlan = ClashScript.startPlan(start, worn, 2)
	local late = {}
	for _, a in latePlan.actions do
		if a.kind == "showcaseLate" then
			table.insert(late, a)
		end
	end
	t.equal("one late entrance for the opponent's close-up", #late, 1)
	t.equal("...for the opponent's seat", late[1].seat, 2)
	t.equal("...at the start of their own close-up", late[1].at, 103.8)
	t.equal("...on the entrance beat", late[1].beat, "entrance")
	t.equal("no late entrance without an unknown seat", (kinds(plan.actions).showcaseLate or 0), 0)
	-- the same plan for a short opening: one two-shot, so the opponent's entrance rides on it too
	local short = ClashScript.startPlan({
		kind = "start",
		mode = "clash",
		layout = "room",
		intro = "short",
		rematch = true,
		startedAt = 100,
		warpAt = 100,
		introBeats = { { name = "introShort", at = 100.2, ends = 101.6 } },
		introEndsAt = 101.6,
		firstReadAt = 102,
		seat = 1,
	}, worn, 2)
	local shortLate = 0
	for _, a in short.actions do
		if a.kind == "showcaseLate" then
			shortLate += 1
			t.equal("the short opening's late entrance is the opponent's", a.seat, 2)
		end
	end
	t.equal("the short opening has one late entrance", shortLate, 1)

	-- a Skip in the intro replans from the end of it
	local skip = ClashScript.skipIntroPlan({ introEndsAt = 103, firstReadAt = 103.4 })
	local sk = kinds(skip)
	t.check("a skip closes the window, clears plaques and waits", sk.skipClose == 1 and sk.clearPlaques == 1 and sk.clashPhase == 1)
	t.check("a skip plan is in time order", ordered(skip))

	-- A round ---------------------------------------------------------------------------------------------------------------------------------
	local round =
		{ kind = "round", round = 1, opensAt = 106, sweepAt = 106 + clash.GetReadySeconds, closesAt = 106 + clash.GetReadySeconds + clash.StopWindowSeconds }
	local rp = ClashScript.roundPlan(round)
	t.equal("a round has the hold and the sweep", #rp, 2)
	t.equal("the hold starts at the open", rp[1].at, round.opensAt)
	t.equal("the hold is the two-shot", rp[1].beat, ClashScript.HoldBeat)
	t.equal("the sweep drift starts at the sweep start", rp[2].at, round.sweepAt)
	t.equal("the sweep is the drift beat", rp[2].beat, MogShots.SweepBeat)
	t.check("the hold has a real shot", #MogShots.shotsFor("casual", ClashScript.HoldBeat) > 0)
	t.check(
		"the drift is shorter than the stop window plus the next open",
		MogShots.beatSeconds("casual", MogShots.SweepBeat) <= clash.StopWindowSeconds + 1e-6
	)
	for _, mode in { "Full", "Calm", "Off" } do
		local shot = MogShots.sweepShot("casual", mode)
		t.check(mode .. ": the sweep shot rule (Full drifts, Calm a still, Off nothing)", (shot ~= nil) == (mode ~= "Off"))
		t.equal(mode .. ": only Off leaves the camera alone", ClashScript.playsShot(mode), mode ~= "Off")
	end

	-- The result ---------------------------------------------------------------------------------------------------------------------------------
	local result = {
		kind = "roundResult",
		round = 1,
		winnerSeat = 1,
		wins = { 1, 0 },
		showAt = 110,
		revealEndsAt = 111.6,
		nextAt = 112.2,
		matchOver = false,
	}
	local st = {
		mySeat = 1,
		names = { "Nova", "Pete" },
		worn = worn,
		emotes = { round = { id = "e", rarity = "Epic" }, finisher = { id = "f", rarity = "Legendary" } },
	}
	local rr = ClashScript.resultPlan(result, st)
	local rk = kinds(rr)
	t.check("the result is in time order", ordered(rr))
	t.check("the result shows the reveal shot at showAt", rr[1].kind == "shot" and rr[1].beat == "reveal" and rr[1].at == 110)
	t.check("the winner poses and the other shrugs", rk.pose == 2)
	t.check("no signs, pips or lanterns", rk.sign == nil and rk.pip == nil and rk.lanternsOff == nil and rk.moveSigns == nil)
	local flourish = {}
	for _, a in rr do
		if a.kind == "showcase" then
			table.insert(flourish, a)
		end
	end
	t.equal("the round win plays one flourish (the winner's emote)", #flourish, 1)
	t.equal("...on the round-result beat", flourish[1].beat, "roundResult")
	t.equal("...for the winner", flourish[1].seat, 1)
	t.check("...inside the beat", flourish[1].at + flourish[1].entry.seconds <= result.showAt + Showcase.Beats.roundResult.seconds + 1e-6)
	t.equal("the winner's outfit sets the crowd's reaction (one crowd action, at the reveal)", rk.crowd, 1)
	for _, a in rr do
		if a.kind == "crowd" then
			t.equal("...for the winner's seat", a.seat, 1)
			t.equal("...at the reveal", a.at, 110)
		end
	end
	t.equal("no Perfect stop, no Perfect sign", rk.perfect, nil)
	-- a Perfect stop by either player gets its sign (the server's flags, never a client's)
	local perfect = ClashScript.resultPlan({ kind = "roundResult", round = 1, winnerSeat = 2, wins = { 0, 1 }, showAt = 110, perfect = { false, true } }, st)
	local pk = {}
	for _, a in perfect do
		if a.kind == "perfect" then
			table.insert(pk, a)
		end
	end
	t.equal("one Perfect sign", #pk, 1)
	t.equal("...for the player who stopped it", pk[1].seat, 2)
	local both = ClashScript.resultPlan({ kind = "roundResult", round = 1, winnerSeat = 1, wins = { 1, 0 }, showAt = 110, perfect = { true, true } }, st)
	t.equal("both perfect: two signs", kinds(both).perfect, 2)
	-- a wash shrugs both and plays nothing
	local wash = ClashScript.resultPlan({ kind = "roundResult", round = 1, winnerSeat = nil, wins = { 0, 0 }, showAt = 110, nextAt = 112 }, st)
	local wk = kinds(wash)
	t.equal("a wash: both shrug in one action", wk.pose, 1)
	t.equal("a wash plays no flourish", wk.showcase, nil)
	t.equal("a wash has no winner, so no crowd reaction", wk.crowd, nil)

	-- the deciding round adds the cannon and the winner moment, never the Skip or the end pedestals
	local last = {
		kind = "roundResult",
		round = 2,
		winnerSeat = 1,
		wins = { 2, 0 },
		showAt = 120,
		matchOver = true,
		cannonAt = 121.7,
		winnerAt = 123.5,
		endsAt = 126,
	}
	local lp = ClashScript.resultPlan(last, st)
	local lk = kinds(lp)
	t.check("the final result is in time order", ordered(lp))
	local seen = {}
	for _, a in lp do
		if a.kind == "shot" then
			seen[a.beat] = a.at
		end
	end
	t.equal("the cannon shot", seen.cannon, 121.7)
	t.equal("the winner shot", seen.winner, 123.5)
	for _, a2 in lp do
		if a2.kind == "shot" and a2.beat == "winner" then
			t.equal("everyone sees the end two-shot (no close-up behind the ribbon)", a2.role, "other")
		end
	end
	t.check("no Skip in the result (Rematch and Done are on the overlay)", lk.skipOpen == nil and lk.skipClose == nil)
	t.check("no end pedestals", lk.endRise == nil and lk.sink == nil and lk.rise == nil)
	local finisher
	for _, a in lp do
		if a.kind == "showcase" and a.beat == "finisher" then
			finisher = a
		end
	end
	t.check("the finisher plays the winner's signature at the winner moment", finisher ~= nil and finisher.at >= 123.5 and finisher.seat == 1)
	t.check("...inside the winner beat", finisher ~= nil and finisher.at + finisher.entry.seconds <= 123.5 + Showcase.Beats.finisher.seconds + 1e-6)

	-- Over: a forfeit has no deciding round, so the over message plans the ending; a clash never plans the end pedestals ----------------------
	local over = {
		kind = "over",
		winnerSeat = 1,
		forfeit = true,
		winnerAt = 130,
		endsAt = 133,
		canRematch = true,
		rematch = { open = true, untilAt = 140 },
		cannonAt = nil,
	}
	local op = ClashScript.overPlan(over, { mySeat = 1, names = { "Nova", "Pete" }, endingPlanned = false })
	local ok = kinds(op)
	t.check("a forfeit ends on the winner shot", ok.shot ~= nil)
	t.check("a clash never rises the end pedestals", ok.endRise == nil)
	t.equal("an ending already planned adds nothing", #ClashScript.overPlan(over, { mySeat = 1, names = { "Nova", "Pete" }, endingPlanned = true }), 0)

	-- Presentation: every kind x rarity on its beats, none in the sweep -----------------------------------------------------------------------------
	for _, rarity in Config.Rarities do
		local gear = { [1] = { Hat = { rarity = rarity }, Back = { rarity = rarity }, Pet = { rarity = rarity }, Emote = { rarity = rarity } } }
		local e = ClashScript.showcaseEntries("entrance", gear)
		t.equal(rarity .. ": hat, back and pet play on the entrance", #e, 3)
		t.equal(rarity .. ": an emote plays on the round result", #ClashScript.showcaseEntries("roundResult", gear), 1)
		t.equal(rarity .. ": an emote plays on the finisher", #ClashScript.showcaseEntries("finisher", gear), 1)
		t.equal(rarity .. ": nothing plays in the sweep", #ClashScript.showcaseEntries("sweep", gear), 0)
		t.equal(rarity .. ": nothing on an unknown beat", #ClashScript.showcaseEntries("somewhere", gear), 0)
	end
	t.equal("no worn gear, no presentation", #ClashScript.showcaseEntries("entrance", nil), 0)
	t.equal("an empty seat plays nothing", #ClashScript.showcaseEntries("entrance", { [1] = {} }), 0)
	for _, a in ClashScript.showcasePlan("sweep", 200, { [1] = { Hat = { rarity = "Legendary" } } }) do
		t.check("never a showcase action in the sweep", false)
	end
	-- the per-id seam still answers through the plan (R-0046 fills Showcase.ById)
	Showcase.ById.TestEmote = { roundResult = { layers = { "Emote", "SparkleBurst" }, at = 0.2, seconds = 0.5 } }
	local seam = ClashScript.showcaseEntries("roundResult", { [1] = { Emote = { id = "TestEmote", rarity = "Common" } } })
	Showcase.ById.TestEmote = nil
	t.equal("the id seam answers", seam[1] and seam[1].entry.effect, "SparkleBurst")
	-- nobody else's flourish plays
	local only = ClashScript.withEmote({ [1] = {}, [2] = {} }, 2, { rarity = "Rare" })
	t.equal("only the winner gets the emote", only[2].Emote ~= nil and only[1].Emote == nil, true)
	t.equal("withEmote copies, never mutates", ClashScript.withEmote(worn, nil, nil)[1].Hat.rarity, "Rare")

	-- the shared opening plan has no first-read part any more: no pedestals, status board or pick shot to filter out --------------------------------
	local sharedPlan = MogScript.startPlan(start)
	local sharedKinds = kinds(sharedPlan.actions)
	t.check(
		"the opening plan rises no pedestals and shows no status board",
		sharedKinds.rise == nil and sharedKinds.status == nil and sharedKinds.thinking == nil
	)
	t.check("nor does it carry the old pick shots", sharedKinds.shot ~= nil)
	for _, a in sharedPlan.actions do
		t.check(
			"no action of the opening is the old pick shot (" .. tostring(a.beat) .. ")",
			not (a.kind == "shot" and (a.beat == "pick" or a.beat == "pickSetup"))
		)
	end

	-- Nothing of the world's presentation lies in a sweep: every effect-bearing action (worn gear, the late entrance, the Perfect sign and the
	-- crowd) of a whole plan stays outside [sweepAt, sweepAt + the stop window] of every round
	local roundMsg =
		{ kind = "round", round = 1, opensAt = 106, sweepAt = 106 + clash.GetReadySeconds, closesAt = 106 + clash.GetReadySeconds + clash.StopWindowSeconds }
	local from, to = ClashScript.sweepWindow(roundMsg)
	local everything = {}
	for _, list in
		{
			ClashScript.startPlan(start, worn, 2).actions,
			ClashScript.resultPlan({ kind = "roundResult", round = 1, winnerSeat = 1, wins = { 1, 0 }, showAt = to + 0.2, perfect = { true, false } }, st),
			ClashScript.resultPlan(last, st),
		}
	do
		for _, a in list do
			table.insert(everything, a)
		end
	end
	local checkedFx = 0
	for _, a in everything do
		if a.kind == "showcase" or a.kind == "showcaseLate" or a.kind == "perfect" or a.kind == "crowd" then
			checkedFx += 1
			local length = if a.entry then a.entry.seconds else 0
			t.check(a.kind .. " at " .. a.at .. " is not in the sweep", a.at + length <= from or a.at >= to or a.at < from - 100)
		end
	end
	t.check("the sweep check covered the effect actions (" .. checkedFx .. ")", checkedFx >= 8)
end
