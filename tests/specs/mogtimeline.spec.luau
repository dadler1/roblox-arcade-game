-- Mog cutscene timeline (MC2): the intro plans, the pick window and early close,
-- what follows a read, the end of the mog, the Skip and Rematch votes, the public
-- MogShow payload (a pick never reaches a spectator early), and the 5-read ceiling,
-- checked by playing every possible run of reads through the real MogRules.

return function(t)
	local MogTimeline = t.load("src/shared/MogTimeline.luau")
	local MogShots = t.load("src/shared/MogShots.luau")
	local MogRules = t.load("src/server/MogRules.luau")
	local Config = t.load("src/shared/Config.luau")

	local cs = Config.MogCutscene
	local EPS = 1e-6
	local function near(a: number?, b: number): boolean
		return a ~= nil and math.abs(a - b) < EPS
	end
	local function lengthOf(plan, name): number?
		for _, beat in plan.beats do
			if beat.name == name then
				return beat.ends - beat.at
			end
		end
		return nil
	end

	-- The intro ---------------------------------------------------------------------------------
	local full = MogTimeline.intro("full", { layout = "pad" })
	t.check("the full intro is warp, establish and two close-ups", #full.beats == 4)
	t.check("...5.2 seconds long", near(full.seconds, cs.WarpSeconds + cs.EstablishSeconds + 2 * cs.CloseUpSeconds))
	t.equal("the beats run in order", full.beats[1].name .. full.beats[2].name .. full.beats[3].name .. full.beats[4].name, "warpestablishintroAintroB")
	t.check("the beats are back to back", near(full.beats[2].at, full.beats[1].ends) and near(full.beats[4].at, full.beats[3].ends))
	t.check("Skip works from the end of the warp to the end of the intro", near(full.skipFrom, cs.WarpSeconds) and near(full.skipUntil, full.seconds))
	t.check("the in-place intro has no warp", MogTimeline.intro("full", { layout = "inPlace" }).beats[1].name == "establish")
	t.check("...and is the warp shorter", near(MogTimeline.intro("full", { layout = "inPlace" }).seconds, full.seconds - cs.WarpSeconds))
	local short = MogTimeline.intro("short", { layout = "pad" })
	t.check(
		"the short intro is a warp and one two-shot",
		#short.beats == 2 and short.beats[2].name == "introShort" and near(short.seconds, cs.WarpSeconds + cs.ShortIntroSeconds)
	)
	local rematch = MogTimeline.intro("short", { layout = "pad", warp = false })
	t.check("a rematch has no warp", #rematch.beats == 1 and near(rematch.seconds, cs.ShortIntroSeconds))
	t.check(
		"a tournament's stage intro is the walk-out and a 6 second opening",
		near(MogTimeline.intro("stage", { layout = "stage" }).seconds, cs.StageWalkSeconds + 6)
	)
	local none = MogTimeline.intro("none")
	t.check("no intro is nothing, with nothing to skip", none.seconds == 0 and #none.beats == 0 and none.skipFrom == nil)
	t.equal("a first mog gets the full intro", MogTimeline.introKind("pad", false), "full")
	t.equal("a later mog gets the short one", MogTimeline.introKind("pad", true), "short")
	t.equal("a rematch is short even for a first-timer", MogTimeline.introKind("pad", false, true), "short")
	t.equal("in place follows the same rule", MogTimeline.introKind("inPlace", false), "full")
	t.equal("a tournament match starts as it always did until the stage cutscene is on", MogTimeline.introKind("stage", false), "none")
	t.check("the stage cutscene is off for now", cs.StageCutscene == false)

	-- The lengths match the shots the client plays for each beat.
	local function sameAsShots(plan, setId)
		for _, beat in plan.beats do
			t.check(("%s: beat %s is as long as its shots"):format(setId, beat.name), near(MogShots.beatSeconds(setId, beat.name), beat.ends - beat.at))
		end
	end
	sameAsShots(full, "casual")
	sameAsShots(short, "casualShort")
	sameAsShots(MogTimeline.intro("full", { layout = "inPlace" }), "singles")
	sameAsShots(MogTimeline.intro("stage", { layout = "stage" }), "stage")
	t.check("pick setup", near(MogShots.beatSeconds("casual", "pickSetup"), cs.PickSetupSeconds))
	t.check("the pick shot is the pick window", near(MogShots.beatSeconds("casual", "pick"), Config.Mog.PickSeconds))
	t.check("suspense", near(MogShots.beatSeconds("casual", "suspense"), cs.SuspenseSeconds))
	t.check("reveal", near(MogShots.beatSeconds("casual", "reveal"), cs.RevealBeatSeconds))
	t.check("the reveal is as long as a move animation", near(cs.RevealBeatSeconds, Config.Mog.MoveSeconds))
	t.check("the punch-in lands at the key pose", near(MogShots.get("casual", "reveal").seconds, Config.Mog.KeyPoseSeconds))
	t.check("clash", near(MogShots.beatSeconds("casual", "clash"), cs.ClashSeconds))
	t.check("reaction", near(MogShots.beatSeconds("casual", "reaction"), cs.ReactionSeconds))
	t.check("a wash reaction", near(MogShots.beatSeconds("casual", "reactionWash"), cs.ReactionSeconds))
	t.check("back to pick", near(MogShots.beatSeconds("casual", "reset"), cs.BackToPickSeconds))
	t.check("cannon", near(MogShots.beatSeconds("casual", "cannon"), cs.CannonSeconds))
	t.check(
		"winner moment, both clients",
		near(MogShots.beatSeconds("casual", "winner", { role = "winner" }), cs.WinnerSeconds)
			and near(MogShots.beatSeconds("casual", "winner", { role = "other" }), cs.WinnerSeconds)
	)
	t.check("stage winner moment", near(MogShots.beatSeconds("stage", "winner", { role = "winner" }), cs.StageWinnerSeconds))
	t.check("the end pedestals wait as long as the rematch window", near(MogShots.beatSeconds("casual", "end"), cs.RematchSeconds))

	-- The pick window and early close -------------------------------------------------------------
	local w = MogTimeline.window(100)
	t.check("the pick window is the config's", near(w.closesAt, 100 + Config.Mog.PickSeconds))
	t.check("a pick may land a little after (grace) before the read must resolve", near(w.resolveAt, w.closesAt + Config.Mog.PickGraceSeconds))
	t.check("both picked early: it closes 0.4 s after the second pick", near(MogTimeline.earlyClose(w, 101), 101 + cs.EarlyCloseSeconds))
	t.check("both picked at the very start: still a moment after", near(MogTimeline.earlyClose(w, 100), 100 + cs.EarlyCloseSeconds))
	t.check("both picked late: it never runs past the window", near(MogTimeline.earlyClose(w, w.closesAt - 0.1), w.closesAt))
	t.check("a second pick at the last instant closes at the window", near(MogTimeline.earlyClose(w, w.closesAt), w.closesAt))
	t.check("early close is never before the second pick", MogTimeline.earlyClose(w, 102.5) >= 102.5)
	t.check("the window is longer than a pick plus its ring-out", Config.Mog.PickSeconds == 4)

	-- A late pick is still rejected, early close or not (the rules own that).
	local rules = MogRules.new(1, 2)
	rules:openRead(100)
	t.check("a pick inside the window is accepted", rules:commit(1, "Aura", false, 101))
	t.check("the other player's pick lands", rules:commit(2, "Goofy", false, 101.2))
	local closeAt = MogTimeline.earlyClose(w, 101.2)
	t.check("after an early close both picks stand", rules:ready(closeAt))
	local rules2 = MogRules.new(1, 2)
	rules2:openRead(100)
	local ok, why = rules2:commit(1, "Aura", false, w.resolveAt + 0.01)
	t.check("a pick after the window and its grace is rejected", not ok and why == "TooLate")
	local ok2, why2 = rules2:commit(2, "Aura", false, 99.9)
	t.check("a pick before the window is rejected too", not ok2 and why2 == "TooEarly")

	-- What follows a read -----------------------------------------------------------------------------------
	local cycle = MogTimeline.afterResolve(200, "cycle", false)
	t.check("the suspense beat is planned a reveal lead after the read resolves", near(cycle.suspenseAt, 200 + cs.RevealLeadSeconds))
	t.check("the reveal shows after the suspense beat", near(cycle.showAt, 200 + cs.RevealLeadSeconds + cs.SuspenseSeconds))
	t.check("the lead covers a 30 ms poll and a slow link but costs well under half a second", cs.RevealLeadSeconds >= 0.1 and cs.RevealLeadSeconds <= 0.25)
	t.check("the key pose lands 0.45 s after the moves start", near(cycle.keyAt, cycle.showAt + Config.Mog.KeyPoseSeconds))
	t.check("a cycle read has no clash beat", cycle.clashAt == nil and near(cycle.reactionAt, cycle.showAt + cs.RevealBeatSeconds))
	t.check("the reaction lasts a second", near(cycle.reactionEndsAt, cycle.reactionAt + cs.ReactionSeconds))
	t.check("the next read opens after the reset", near(cycle.nextOpensAt, cycle.reactionEndsAt + cs.BackToPickSeconds))
	local clash = MogTimeline.afterResolve(200, "flourish", false)
	t.check(
		"a flourish adds the clash beat",
		near(clash.clashAt, clash.showAt + cs.RevealBeatSeconds) and near(clash.reactionAt, clash.clashAt + cs.ClashSeconds)
	)
	t.check("a signature adds it too", MogTimeline.afterResolve(200, "signature", false).clashAt ~= nil)
	t.check("a wash has no clash beat", MogTimeline.afterResolve(200, "wash", false).clashAt == nil)
	t.check("a forfeit read has none either", MogTimeline.afterResolve(200, "forfeit", false).clashAt == nil)
	t.check("the last read has no next read", MogTimeline.afterResolve(200, "cycle", true).nextOpensAt == nil)

	-- After the match ------------------------------------------------------------------------------------------
	local win = MogTimeline.afterMatch(300, { winner = true, rematch = true })
	t.check("the cannon fires first", near(win.cannonAt, 300) and near(win.winnerAt, 300 + cs.CannonSeconds))
	t.check("then the winner moment, then the end", near(win.endsAt, win.winnerAt + cs.WinnerSeconds))
	t.check("a rematch window follows when offered", near(win.rematchUntil, win.endsAt + cs.RematchSeconds))
	t.check("no rematch window when not offered", MogTimeline.afterMatch(300, { winner = true }).rematchUntil == nil)
	local draw = MogTimeline.afterMatch(300, { drawn = true, rematch = true })
	t.check("a draw has no cannon", draw.cannonAt == nil and near(draw.winnerAt, 300) and near(draw.endsAt, 300 + cs.WinnerSeconds))
	local forfeit = MogTimeline.afterMatch(300, { forfeit = true, winner = true, rematch = true })
	t.check(
		"a forfeit has no cannon and a short end",
		forfeit.cannonAt == nil and near(forfeit.endsAt, 300 + cs.ForfeitEndSeconds) and forfeit.rematchUntil == nil
	)
	local tournament = MogTimeline.afterMatch(300, { winner = true, tournament = true, rematch = true })
	t.check(
		"a tournament match has the longer winner moment and no rematch",
		near(tournament.endsAt, 300 + cs.CannonSeconds + cs.StageWinnerSeconds) and tournament.rematchUntil == nil
	)

	-- Skip votes -----------------------------------------------------------------------------------------------------
	local vote = MogTimeline.newSkipVote({ 11, 22 })
	t.check("a press before the window opens is ignored", not (vote:press(11, 5)))
	vote:open("intro", 10, 20)
	t.check("a press before the window starts is ignored", not (vote:press(11, 9.9)))
	local accepted, complete = vote:press(11, 12)
	t.check("one press counts but does not skip", accepted and not complete)
	accepted, complete = vote:press(11, 13)
	t.check("pressing twice does not make two votes", accepted and not complete)
	t.check("a stranger can't press", not (vote:press(99, 14)))
	accepted, complete = vote:press(22, 15)
	t.check("the second press completes the skip", accepted and complete)
	t.check("a press after the window is ignored", not (vote:press(22, 20)))
	vote:open("winner", 30, 40)
	t.check("a new window starts from nobody having pressed", select(2, vote:press(22, 31)) == false)
	vote:close()
	t.check("a closed vote takes nothing", not (vote:press(11, 32)))
	local withRegular = MogTimeline.newSkipVote({ 11, -3 }, MogTimeline.autoIds({ 11, -3 }))
	withRegular:open("intro", 0, 10)
	t.check("a regular counts as pressed, so one real press completes it", select(2, withRegular:press(11, 1)) == true)
	t.check("a regular alone is not a skip", select(2, MogTimeline.newSkipVote({ 11, -3 }, { [-3] = true }):press(-3, 1)) == false)

	-- Rematch votes ---------------------------------------------------------------------------------------------------
	local rv = MogTimeline.newRematchVote({ 11, 22 })
	t.equal("a vote before the window opens is closed", rv:cast(11, true, 0), "closed")
	rv:open(50)
	t.equal("one yes waits for the other", rv:cast(11, true, 41), "pending")
	t.equal("both yes starts a rematch", rv:cast(22, true, 42), "start")
	t.equal("the result sticks", rv:cast(11, false, 43), "start")
	rv:open(50)
	t.equal("a yes first", rv:cast(11, true, 41), "pending")
	t.equal("any no declines", rv:cast(22, false, 42), "declined")
	rv:open(50)
	rv:cast(11, true, 41)
	t.equal("a late yes is closed", rv:cast(22, true, 50), "closed")
	t.equal("the window times out", rv:expire(50), "timeout")
	rv:open(50)
	t.equal("a stranger's vote is closed", rv:cast(99, true, 41), "closed")
	local rr = MogTimeline.newRematchVote({ 11, -3 }, MogTimeline.autoIds({ 11, -3 }))
	rr:open(50)
	t.equal("a regular always votes yes, so one yes starts it", rr:cast(11, true, 41), "start")
	local rn = MogTimeline.newRematchVote({ 11, -3 }, MogTimeline.autoIds({ 11, -3 }))
	rn:open(50)
	t.equal("the player's no still declines", rn:cast(11, false, 41), "declined")

	-- The public MogShow payload ---------------------------------------------------------------------------------------
	local facts = {
		matchId = 7,
		layout = "pad",
		marks = { "m1", "m2" },
		names = { "Ann", "Bo" },
		readsToWin = 2,
		read = 2,
		wins = { 1, 0 },
		ready = { true, false },
		opensAt = 100,
		closesAt = 104,
		picks = { { move = "Aura" }, { move = "Goofy" } }, -- the server knows; a spectator must not
		moves = { "Aura", "Goofy" },
		reason = "cycle",
		effect = "Super effective!",
		winnerSeat = 1,
		showAt = 106,
		nextAt = 110,
		drawn = false,
		cannonAt = nil,
		endsAt = 120,
	}
	for _, stage in { "start", "read", "over", "closed" } do
		local message = MogTimeline.showMessage(stage, facts, 101)
		t.check(stage .. " builds", message ~= nil and message.stage == stage)
		t.check(stage .. " never names a pick", message.picks == nil and message.moves == nil and message.reason == nil and message.effect == nil)
	end
	local readMessage = MogTimeline.showMessage("read", facts, 101)
	t.check("a read shows only who is ready, not what they picked", readMessage.ready[1] == true and readMessage.ready[2] == false and readMessage.picks == nil)
	t.check("a reveal before showAt is not built at all", MogTimeline.showMessage("reveal", facts, 105.99) == nil)
	t.check("...even a long time before", MogTimeline.showMessage("reveal", facts, 100) == nil)
	local reveal = MogTimeline.showMessage("reveal", facts, 106)
	t.check("from showAt the two moves come through", reveal ~= nil and reveal.moves[1] == "Aura" and reveal.moves[2] == "Goofy")
	t.check("...without the raw picks (signature flags and all)", reveal.picks == nil)
	t.check("a reveal with no showAt is not built", MogTimeline.showMessage("reveal", { moves = { "Aura", "Goofy" } }, 999) == nil)
	t.check("an unknown stage builds nothing", MogTimeline.showMessage("secret", facts, 200) == nil)
	for stage, allowed in MogTimeline.ShowFields do
		local message = MogTimeline.showMessage(stage, facts, 1000)
		if message then
			for key in message do
				t.check(("%s may carry %s"):format(stage, key), table.find(allowed, key) ~= nil)
			end
		end
		if stage ~= "reveal" then
			t.check(
				stage .. " never lists moves, picks or reason as a field",
				table.find(allowed, "moves") == nil and table.find(allowed, "picks") == nil and table.find(allowed, "reason") == nil
			)
		end
	end
	t.check("a spectator inside the range gets it", MogTimeline.inRange(cs.SpectatorRange - 1))
	t.check("one outside does not", not MogTimeline.inRange(cs.SpectatorRange + 1))

	-- The new remotes are registered, once each, with throttles to match ----------------------------------------------
	local Net = t.load("src/shared/Net.luau")
	for _, name in { "MogSkip", "MogRematchVote", "MogShow" } do
		local count = 0
		for _, listed in Net.Events do
			if listed == name then
				count += 1
			end
		end
		t.equal(name .. " is registered once", count, 1)
	end
	t.check("Skip and rematch calls are throttled", Config.Mog.SkipGapSeconds > 0 and Config.Mog.RematchGapSeconds > 0)

	-- Washes and the ceiling ---------------------------------------------------------------------------------------------
	-- A read whose window ran out with nobody picking is a wash: no point, the same reads again.
	local washRules = MogRules.new(1, 2)
	washRules:openRead(0)
	local washResult = washRules:resolve(Config.Mog.PickSeconds + Config.Mog.PickGraceSeconds + 1)
	t.check("a read with no picks is a wash", washResult.reason == "wash" and washResult.winner == nil and not washResult.matchOver)
	local washTimes = MogTimeline.afterResolve(0, "wash", false)
	local cycleTimes = MogTimeline.afterResolve(0, "cycle", false)
	t.check("a wash takes no longer than a decided read without a clash", near(washTimes.nextOpensAt, cycleTimes.nextOpensAt))
	local noPick = MogTimeline.matchSeconds({ { reason = "wash" } }, { how = { drawn = true } })
	t.check("a read nobody picks in runs the whole window and its grace", noPick.reads[1].suspenseAt > MogTimeline.window(0).closesAt)

	-- Every run of reads MogRules allows, played through the real rules. Categories:
	-- A or B takes the read by the cycle, by a flourish (a clash) or by the other missing; or a wash.
	local picks = {
		Acycle = { { "Aura" }, { "Disrespect" }, "cycle", 3.9 },
		Bcycle = { { "Disrespect" }, { "Aura" }, "cycle", 3.9 },
		Aflourish = { { "Aura" }, { "Aura" }, "flourish", 3.9, 1 },
		Bflourish = { { "Aura" }, { "Aura" }, "flourish", 3.9, 2 },
		Aforfeit = { { "Aura" }, nil, "forfeit", nil },
		Bforfeit = { nil, { "Aura" }, "forfeit", nil },
		wash = { nil, nil, "wash", nil },
	}
	local names = { "Acycle", "Bcycle", "Aflourish", "Bflourish", "Aforfeit", "Bforfeit", "wash" }
	local A, B = 1, 2
	local worst, worstPath, paths, longestRun = 0, "", 0, 0
	local function play(path)
		local rulesFor = MogRules.new(A, B)
		local reads, result = {}, nil
		for _, name in path do
			local spec = picks[name]
			rulesFor:openRead(0)
			if spec[1] then
				rulesFor:commit(A, spec[1][1], false, 1)
			end
			if spec[2] then
				rulesFor:commit(B, spec[2][1], false, 1)
			end
			local winnerOfFlourish = if spec[5] == 1 then A elseif spec[5] == 2 then B else nil
			result = rulesFor:resolve(10, function()
				return winnerOfFlourish
			end)
			table.insert(reads, { reason = result.reason, bothPickedAfter = spec[4] })
			if result.matchOver then
				break
			end
		end
		return reads, result
	end
	local function walk(path)
		local reads, result = play(path)
		if result.matchOver then
			paths += 1
			longestRun = math.max(longestRun, #reads)
			local plan = MogTimeline.matchSeconds(reads, {
				intro = "full",
				layout = "pad",
				how = { winner = result.matchWinner ~= nil, drawn = result.drawn, rematch = true },
			})
			if plan.seconds > worst then
				worst, worstPath = plan.seconds, table.concat(path, ",")
			end
			return
		end
		for _, name in names do
			local nextPath = table.clone(path)
			table.insert(nextPath, name)
			walk(nextPath)
		end
	end
	for _, name in names do
		walk({ name })
	end
	t.check("many runs of reads were tried", paths > 1000)
	t.equal("no run is longer than the 5 reads", longestRun, Config.Mog.MaxReads)
	t.check(("the longest mog (%.1f s: %s) fits the ceiling (%d s)"):format(worst, worstPath, cs.CeilingSeconds), worst <= cs.CeilingSeconds + EPS)
	t.check("...and the ceiling is not loose (within 3 s of the worst case)", cs.CeilingSeconds - worst <= 3)

	-- A casual mog: two reads, picks at about 2.5 s, no clash.
	local casual = MogTimeline.matchSeconds(
		{ { reason = "cycle", bothPickedAfter = 2.5 }, { reason = "cycle", bothPickedAfter = 2.5 } },
		{ intro = "full", layout = "pad", how = { winner = true, rematch = true } }
	)
	t.check(("a quick two-read mog is about 25 s (got %.1f)"):format(casual.seconds), casual.seconds > 20 and casual.seconds < 32)
	local shortCasual = MogTimeline.matchSeconds(
		{ { reason = "cycle", bothPickedAfter = 2.5 }, { reason = "cycle", bothPickedAfter = 2.5 } },
		{ intro = "short", layout = "pad", how = { winner = true, rematch = true } }
	)
	t.check("the short intro saves time", shortCasual.seconds < casual.seconds - 2)
	t.check(
		"each part of a match follows the one before",
		casual.reads[2].showAt > casual.reads[1].nextOpensAt and casual.ending.cannonAt >= casual.reads[2].reactionEndsAt
	)

	-- Timing Clash rounds (R-0043 P2): the same checks for the new loop, with the real ClashRules -----------------------------
	local ClashRules = t.load("src/shared/ClashRules.luau")
	local ac = Config.AuraClash
	local open = MogTimeline.clashOpen(10)
	t.check("a round's sweep starts after the get-ready beat", near(open.sweepAt, 10 + ac.GetReadySeconds) and near(open.opensAt, 10))
	t.check("...and the window runs StopWindowSeconds from the sweep", near(open.closesAt, open.sweepAt + ac.StopWindowSeconds))
	t.check(
		"a round with someone yet to stop closes after the window plus the compensation grace",
		near(MogTimeline.clashCloseAt(open.sweepAt, nil), open.closesAt + ac.MaxCompensationSeconds)
	)
	t.check(
		"a round closes a short beat after the second stop",
		near(MogTimeline.clashCloseAt(open.sweepAt, open.sweepAt + 0.9), open.sweepAt + 0.9 + ac.EarlyCloseSeconds)
	)
	t.check("...never later than the window", near(MogTimeline.clashCloseAt(open.sweepAt, open.sweepAt + 2.9), open.closesAt))
	t.check("...and never before the sweep", MogTimeline.clashCloseAt(open.sweepAt, open.sweepAt - 5) >= open.sweepAt)
	local after = MogTimeline.clashAfterResolve(20, false)
	t.check(
		"the reveal is planned a short lead after the close and runs the configured beat",
		near(after.showAt, 20 + cs.RevealLeadSeconds) and near(after.revealEndsAt, after.showAt + ac.RevealSeconds)
	)
	t.check("the next round opens after the back-to-ready beat", near(after.nextOpensAt, after.revealEndsAt + ac.BackToReadySeconds))
	t.check("the last round has no next one", MogTimeline.clashAfterResolve(20, true).nextOpensAt == nil)

	-- Every run of rounds, played through ClashRules: A wins ("A"), B wins ("B"), a wash with nobody stopping ("W"), or one
	-- player stops and the other never does ("a", "b": the window runs out).
	local TOKENS = { "A", "B", "W", "a", "b" }
	local function playClash(path)
		local match = ClashRules.new(1, 2)
		local rounds = {}
		local result
		for _, token in path do
			local sweep = 100
			match:openRound(sweep)
			local cross = match.halfPeriod / 2
			local bothAfter = nil
			if token == "A" then
				match:stop(1, match.round, sweep + cross, 0)
				match:stop(2, match.round, sweep + cross + 0.1, 0)
				bothAfter = cross + 0.1
			elseif token == "B" then
				match:stop(2, match.round, sweep + cross, 0)
				match:stop(1, match.round, sweep + cross + 0.1, 0)
				bothAfter = cross + 0.1
			elseif token == "a" then
				match:stop(1, match.round, sweep + cross, 0)
			elseif token == "b" then
				match:stop(2, match.round, sweep + cross, 0)
			end
			result = match:resolve()
			table.insert(rounds, { bothStoppedAfter = bothAfter })
			if result.matchOver then
				break
			end
		end
		return rounds, result
	end
	local clashPaths, clashLongest, clashWorst, clashWorstPath = 0, 0, 0, ""
	local function walkClash(path)
		local rounds, result = playClash(path)
		if result.matchOver then
			clashPaths += 1
			clashLongest = math.max(clashLongest, #rounds)
			local plan = MogTimeline.clashMatchSeconds(rounds, {
				intro = "full",
				layout = "pad",
				how = { winner = result.matchWinner ~= nil, drawn = result.drawn, rematch = true },
			})
			if plan.seconds > clashWorst then
				clashWorst, clashWorstPath = plan.seconds, table.concat(path, ",")
			end
			return
		end
		for _, token in TOKENS do
			local nextPath = table.clone(path)
			table.insert(nextPath, token)
			walkClash(nextPath)
		end
	end
	for _, token in TOKENS do
		walkClash({ token })
	end
	t.check("many runs of rounds were tried", clashPaths > 100)
	t.equal("no clash is longer than MaxRounds rounds", clashLongest, ac.MaxRounds)
	t.check(
		("the longest clash (%.1f s: %s) fits the ceiling (%d s)"):format(clashWorst, clashWorstPath, cs.CeilingSeconds),
		clashWorst <= cs.CeilingSeconds + EPS
	)

	-- A typical casual clash: two rounds, both stops in by about 0.9 s after the sweep starts, a win.
	local typical = { { bothStoppedAfter = 0.9 }, { bothStoppedAfter = 0.8 } }
	local typicalShort = MogTimeline.clashMatchSeconds(typical, { intro = "short", layout = "pad", how = { winner = true, rematch = true } })
	local typicalFull = MogTimeline.clashMatchSeconds(typical, { intro = "full", layout = "pad", how = { winner = true, rematch = true } })
	t.check(
		("a typical clash with the short intro is 15 to 22 s (got %.1f)"):format(typicalShort.seconds),
		typicalShort.seconds >= 15 and typicalShort.seconds <= 22
	)
	t.check(
		("...and with the full intro a few seconds more (got %.1f)"):format(typicalFull.seconds),
		typicalFull.seconds - typicalShort.seconds > 2 and typicalFull.seconds <= 25
	)
	t.check(
		"each part of a clash follows the one before",
		typicalShort.rounds[2].sweepAt > typicalShort.rounds[1].nextOpensAt
			and typicalShort.rounds[1].showAt > typicalShort.rounds[1].closesAt
			and typicalShort.ending.cannonAt >= typicalShort.rounds[2].revealEndsAt
	)
	local noIntro = MogTimeline.clashMatchSeconds(typical, { intro = "none", how = { winner = true } })
	t.check(
		"a tournament match with no intro opens its first round after the first-read delay",
		near(noIntro.rounds[1].sweepAt, cs.FirstReadDelaySeconds + ac.GetReadySeconds)
	)
	t.check(
		"a spectator's round result is withheld until its reveal",
		MogTimeline.showMessage("roundResult", { showAt = 50, offs = { 0, 10 } }, 49.9) == nil
			and MogTimeline.showMessage("roundResult", { showAt = 50, offs = { 0, 10 } }, 50) ~= nil
	)
	local spec =
		MogTimeline.showMessage("roundResult", { showAt = 50, offs = { 0, 10 }, stops = { 1 }, locks = { true, true }, ready = { true, true }, picks = {} }, 50)
	t.check(
		"...and carries no lock, stop list or pick",
		spec.stops == nil and spec.locks == nil and spec.ready == nil and spec.picks == nil and spec.offs ~= nil
	)
	local opening = MogTimeline.showMessage("round", { sweepAt = 51, closesAt = 54, halfPeriod = 1, ready = { true, false }, stopped = { true } }, 49)
	t.check("a round opening carries the schedule and no lock", opening.sweepAt == 51 and opening.ready == nil and opening.stopped == nil)
end
