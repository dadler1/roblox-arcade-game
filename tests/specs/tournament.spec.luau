-- Mog tournament (TN1): the sign-up window, the 4-player bracket, regulars
-- filling seats, simulated matches, walkovers, coins for draws and timeouts,
-- the Flex awards and the big-screen lines. Pure rules; TournamentService
-- wires them to players, the stage and the screen.

return function(t)
	local TournamentRules = t.load("src/server/TournamentRules.luau")
	local Regulars = t.load("src/shared/Regulars.luau")
	local Config = t.load("src/shared/Config.luau")
	local cfg = Config.Tournament

	local pool = {}
	for _, r in Regulars.List do
		table.insert(pool, { id = r.id, name = r.name, regular = r })
	end

	local P1 = { id = 1001, name = "Ana" }
	local P2 = { id = 1002, name = "Ben" }
	local P3 = { id = 1003, name = "Cy" }
	local P4 = { id = 1004, name = "Di" }

	local function kinds(events)
		local out = {}
		for _, e in events do
			table.insert(out, e.kind)
		end
		return table.concat(out, ",")
	end

	local function find(events, kind)
		for _, e in events do
			if e.kind == kind then
				return e.data
			end
		end
		return nil
	end

	-- A tournament that is open for sign-up at time 0.
	local function open(seed)
		local r = TournamentRules.new(seed or 1)
		r:setPool(pool)
		r:schedule(0, 10)
		return r
	end

	-- Clock formatting --------------------------------------------------------
	t.equal("a clock under a minute", TournamentRules.clock(9), "0:09")
	t.equal("a clock rounds up", TournamentRules.clock(61.2), "1:02")
	t.equal("a clock never goes negative", TournamentRules.clock(-5), "0:00")

	-- Idle to sign-up ---------------------------------------------------------
	local r = open()
	t.equal("starts idle", r.phase, "idle")
	t.equal("nothing happens before the time", kinds(r:tick(9)), "")
	t.equal("sign-up opens on time", kinds(r:tick(10)), "signupOpen")
	t.equal("...and is the sign-up phase", r.phase, "signup")
	t.check("no join before the window? (it is open)", (r:join(P1, 11)))
	t.equal("joining twice is refused", select(2, r:join(P1, 12)), "Already")
	t.check("a player counts as an entrant", r:isEntrant(P1.id))
	t.equal("a stranger is not an entrant", r:isEntrant(P2.id), false)
	t.check("the join is announced", find(r:tick(12), "joined") ~= nil)
	t.equal("the sign-up lasts the configured time", r.closesAt, 10 + cfg.SignupSeconds)
	t.check("leaving in sign-up works", r:leave(P1.id))
	t.equal("...and takes the player off the list", #r.entrants, 0)
	t.equal("a player who isn't in can't leave", r:leave(P1.id), false)
	t.equal("a join after the window is refused", select(2, r:join(P2, 10 + cfg.SignupSeconds)), "Closed")

	-- Nobody signs up: no tournament, and the next one is scheduled -------------
	r = open()
	r:tick(10)
	local events = r:tick(10 + cfg.SignupSeconds)
	t.equal("no entrants cancels it", find(events, "signupCancelled").reason, "NoEntrants")
	t.equal("...back to idle", r.phase, "idle")
	t.check("...with the next sign-up scheduled", r.nextAt ~= nil and r.nextAt >= 10 + cfg.SignupSeconds + cfg.IntervalMin)

	-- No regulars free: cancelled rather than half a bracket ----------------------
	r = open()
	r:tick(10)
	r:join(P1, 11)
	r:setPool({ pool[1] })
	events = r:tick(10 + cfg.SignupSeconds)
	t.equal("too few regulars cancels it", find(events, "signupCancelled").reason, "NoRegulars")

	-- One player: regulars fill the bracket ---------------------------------------
	r = open(3)
	r:tick(10)
	r:join(P1, 11)
	r:tick(11)
	events = r:tick(10 + cfg.SignupSeconds)
	t.equal("sign-up closes into the bracket", kinds(events), "bracketStart")
	t.equal("...and is the bracket phase", r.phase, "bracket")
	t.equal("the bracket is full", #r.entrants, cfg.Size)
	local npcCount = 0
	for _, e in r.entrants do
		if e.npc then
			npcCount += 1
			t.check("a regular has a negative id", e.id < 0)
			t.check("a regular carries its data", e.regular ~= nil and e.regular.id == e.id)
		end
	end
	t.equal("three regulars fill three seats", npcCount, 3)
	t.equal("two semi-finals and a final", #r.matches, 3)
	for i, m in r.matches do
		t.check("match " .. i .. " has a name", type(m.name) == "string")
	end
	local seen = {}
	for i = 1, 2 do
		for _, e in { r.matches[i].a, r.matches[i].b } do
			t.check("a seat is held once", not seen[e.id])
			seen[e.id] = true
		end
	end
	t.check("the final has no sides yet", r.matches[3].a == nil and r.matches[3].b == nil)
	t.equal("a late join is refused", select(2, r:join(P2, 10 + cfg.SignupSeconds + 1)), "Closed")

	-- The brackets always have the same shape for the same seed.
	local function bracketOf(seed)
		local x = open(seed)
		x:tick(10)
		x:join(P1, 11)
		x:tick(10 + cfg.SignupSeconds)
		local out = {}
		for _, m in x.matches do
			table.insert(out, (m.a and m.a.id or 0) .. "/" .. (m.b and m.b.id or 0))
		end
		return table.concat(out, " ")
	end
	t.equal("the same seed seeds the same bracket", bracketOf(5), bracketOf(5))

	-- Play it through with the player winning everything ------------------------------
	local now = 10 + cfg.SignupSeconds
	local function drive(from, upTo)
		local all = {}
		local time = from
		while time <= upTo do
			for _, e in r:tick(time) do
				table.insert(all, e)
			end
			time += 1
		end
		return all
	end
	local playerSemi = if r.matches[1].a.id == P1.id or r.matches[1].b.id == P1.id then 1 else 2
	t.check("the player's semi is one of the first two", playerSemi == 1 or playerSemi == 2)
	-- The first match (semi 1) is called after the intro.
	events = drive(now + 1, now + cfg.BracketIntroSeconds)
	local first = r.matches[1]
	if first.a.npc and first.b.npc then
		t.equal("a match between two regulars is settled at once", first.state, "done")
		t.equal("...by a simulation", first.how, "sim")
		t.check("...with one of the two as winner", first.winner == first.a or first.winner == first.b)
		t.check("...and it is announced as done", find(events, "matchDone") ~= nil)
		-- The player's match is the second.
		now = now + cfg.BracketIntroSeconds
		events = drive(now + 1, now + cfg.SimSeconds + 1)
		t.check("the player's match is called", find(events, "playMatch") ~= nil)
		now = now + cfg.SimSeconds + 1
	else
		t.equal("the player's match is called first", find(events, "playMatch").index, 1)
		now = now + cfg.BracketIntroSeconds
	end
	local live = 0
	for i, m in r.matches do
		if m.state == "live" then
			live = i
		end
	end
	t.check("exactly one match is live", live >= 1)
	t.equal("a report for another match is ignored", r:report(3, P1.id, now), false)
	t.equal("a winner who isn't in the match falls to a coin", r:report(live, 424242, now + 1), true)
	t.equal("...and that match is done", r.matches[live].state, "done")
	t.equal("...as a coin", r.matches[live].how, "coin")
	t.equal("a second report for it is ignored", r:report(live, P1.id, now + 2), false)

	-- Walkovers, the final and the results -----------------------------------------------
	r = open(3)
	r:tick(10)
	r:join(P1, 11)
	r:tick(10 + cfg.SignupSeconds)
	now = 10 + cfg.SignupSeconds
	t.check("the player can back out of the bracket", r:leave(P1.id))
	t.equal("...which is not an entrant any more", r:isEntrant(P1.id), false)
	local matchDone = 0
	for step = 1, 200 do
		for _, e in r:tick(now + step) do
			if e.kind == "matchDone" then
				matchDone += 1
			end
		end
		if r.phase == "results" then
			break
		end
	end
	t.equal("a bracket with a walkover still finishes", r.phase, "results")
	t.equal("...all three matches are done", matchDone, 3)
	t.check("...with a champion", r.champion ~= nil)
	t.equal("a player who left earns nothing", #r:placings(), 0)
	local walkovers = 0
	for _, m in r.matches do
		if m.how == "walkover" then
			walkovers += 1
		end
	end
	t.check("...and the player's match was a walkover", walkovers >= 1)

	-- A full play-through that the player wins: report each live match for the player.
	r = open(9)
	r:tick(10)
	r:join(P1, 11)
	r:tick(10 + cfg.SignupSeconds)
	now = 10 + cfg.SignupSeconds
	local playedFinal = false
	for step = 1, 400 do
		now += 1
		for _, e in r:tick(now) do
			if e.kind == "playMatch" then
				local m = r.matches[e.data.index]
				local pick = if m.a.id == P1.id then m.a elseif m.b.id == P1.id then m.b else m.a
				if e.data.index == 3 then
					playedFinal = true
				end
				r:report(e.data.index, pick.id, now + 1)
			end
		end
		if r.phase == "results" then
			break
		end
	end
	t.equal("the tournament reaches results", r.phase, "results")
	t.check("the final was played", playedFinal)
	t.equal("the player is the champion", r.champion.id, P1.id)
	t.equal("the champion is told so", r:statusFor(P1.id), "You're the champion!")
	local placings = r:placings()
	t.equal("one player placed", #placings, 1)
	t.equal("...first", placings[1].place, "champion")
	t.equal("...for the champion's Flex", placings[1].flex, cfg.Flex.champion)
	t.equal("the screen names the champion", TournamentRules.screenLines(r:view(now)).title, "CHAMPION: Ana")
	-- Results end and the next tournament is scheduled.
	events = drive(now + 1, now + cfg.ResultsSeconds + 2)
	t.check("results end into idle", find(events, "idle") ~= nil or r.phase == "idle")
	t.check("the next sign-up is scheduled", r.nextAt ~= nil)

	-- Flex is paid only to players who finish their matches (Daniel, 2026-11-01). ---------------
	do
		local function playToFinal(seed, onMatch)
			local x = open(seed)
			x:tick(10)
			x:join(P1, 11)
			x:tick(10 + cfg.SignupSeconds)
			local time = 10 + cfg.SignupSeconds
			for _ = 1, 600 do
				time += 1
				for _, e in x:tick(time) do
					if e.kind == "playMatch" then
						onMatch(x, e.data.index, time)
					end
				end
				if x.phase == "results" then
					break
				end
			end
			return x
		end
		local function winnerOf(x, index, prefer)
			local m = x.matches[index]
			return if m.a.id == prefer then m.a.id elseif m.b.id == prefer then m.b.id else m.a.id
		end

		-- The player walks out of their match: the opponent takes it, and Flex is not paid.
		local quitter = playToFinal(4, function(x, index, time)
			local m = x.matches[index]
			local other = if m.a.id == P1.id then m.b.id else m.a.id
			x:report(index, other, time + 1, P1.id)
		end)
		t.equal("the quitter's match goes to the opponent", quitter.matches[1].winner ~= nil, true)
		t.equal("a player who walked out earns no Flex", #quitter:placings(), 0)
		t.equal("...and is told they left", quitter:statusFor(P1.id), "You left your match. Watch the rest from the stands.")

		-- The player stays and loses: they are still paid for the semi-final.
		local loser = playToFinal(4, function(x, index, time)
			local m = x.matches[index]
			local other = if m.a.id == P1.id then m.b.id else m.a.id
			x:report(index, other, time + 1) -- a played loss, nobody quit
		end)
		t.equal("a player who finished a match and lost is paid for the semi", #loser:placings(), 1)
		t.equal("...the semi-final Flex", loser:placings()[1].flex, cfg.Flex.semi)

		-- The opponent walks out of the player's match: the player advances and is paid.
		local stayer = playToFinal(4, function(x, index, time)
			local m = x.matches[index]
			local other = if m.a.id == P1.id then m.b.id else m.a.id
			if other < 0 then
				x:report(index, P1.id, time + 1, other) -- a regular can't quit: ignored for pay
			else
				x:report(index, winnerOf(x, index, P1.id), time + 1)
			end
		end)
		t.check("a player whose regular opponent was reported leaving is still paid", #stayer:placings() == 1)

		-- A match nobody finishes in time: the players are not paid, the bracket moves on.
		local slow = open(4)
		slow:tick(10)
		slow:join(P1, 11)
		slow:tick(10 + cfg.SignupSeconds)
		local time = 10 + cfg.SignupSeconds
		local called = nil
		for _ = 1, 400 do
			time += 1
			for _, e in slow:tick(time) do
				if e.kind == "playMatch" and not called then
					called = { index = e.data.index, at = time }
				end
			end
			if called and time > called.at + cfg.MatchTimeoutSeconds + 5 then
				break
			end
		end
		t.check("a match nobody reports is called", called ~= nil)
		t.equal("...and settled by timeout", slow.matches[called.index].how, "timeout")
		t.equal("the player who let it run out is not paid", slow.byId[P1.id].quit, true)
	end

	-- A finalist and a semi-finalist earn less, in that order. ---------------------------------
	t.check("Flex falls with the placing", cfg.Flex.champion > cfg.Flex.finalist and cfg.Flex.finalist > cfg.Flex.semi and cfg.Flex.semi > 0)
	t.equal("no Flex for no placing", TournamentRules.flexFor(nil), 0)
	t.equal("no Flex for an unknown placing", TournamentRules.flexFor("participant"), 0)
	t.check("the tournament sub-cap is at least one champion's aura", Config.Aura.TournamentDailyCap >= cfg.Flex.champion)
	t.deepEqual("the placings are the aura placings", { cfg.Flex.champion, cfg.Flex.finalist, cfg.Flex.semi }, Config.Aura.Placings)

	-- Players are spread over both semi-finals --------------------------------------------------
	r = open(2)
	r:tick(10)
	r:join(P1, 11)
	r:join(P2, 12)
	r:tick(10 + cfg.SignupSeconds)
	local inFirst = 0
	for _, e in { r.matches[1].a, r.matches[1].b } do
		if not e.npc then
			inFirst += 1
		end
	end
	t.equal("two players land in different semi-finals", inFirst, 1)
	t.equal("two regulars join them", #r.entrants - 2, 2)

	-- Four players start early ------------------------------------------------------------------
	r = open(4)
	r:tick(10)
	for i, p in { P1, P2, P3, P4 } do
		r:join(p, 10 + i)
	end
	t.equal("a fifth player is refused", select(2, r:join({ id = 1005, name = "Ed" }, 15)), "Full")
	r:tick(20)
	t.equal("the window shortens when it is full", r.closesAt, 20 + cfg.FullStartSeconds)
	r:leave(P4.id)
	r:tick(21)
	t.equal("...and goes back when someone leaves", r.closesAt, 10 + cfg.SignupSeconds)
	r:join(P4, 22)
	r:tick(23)
	events = r:tick(23 + cfg.FullStartSeconds)
	t.equal("four players close it early", kinds(events), "bracketStart")
	t.equal("...with no regulars", #r.entrants, 4)
	local allPlayers = true
	for _, e in r.entrants do
		allPlayers = allPlayers and not e.npc
	end
	t.check("...a bracket of players", allPlayers)

	-- A match that runs too long is settled by a coin and aborted ------------------------------------
	r = open(3)
	r:tick(10)
	r:join(P1, 11)
	r:tick(10 + cfg.SignupSeconds)
	now = 10 + cfg.SignupSeconds
	local called = nil
	for _ = 1, 40 do
		now += 1
		for _, e in r:tick(now) do
			if e.kind == "playMatch" then
				called = e.data.index
			end
		end
		if called then
			break
		end
	end
	t.check("a match is called", called ~= nil)
	events = r:tick(now + cfg.MatchTimeoutSeconds + 1)
	t.equal("a slow match is aborted", find(events, "matchAbort").index, called)
	t.equal("...and settled", r.matches[called].state, "done")
	t.equal("...as a timeout", r.matches[called].how, "timeout")

	-- Simulated matches ------------------------------------------------------------------------------------
	local a, b = Regulars.List[1], Regulars.List[2]
	t.equal("a simulation is repeatable", TournamentRules.simulate(a, b, 77), TournamentRules.simulate(a, b, 77))
	local wins = { [a.id] = 0, [b.id] = 0 }
	for seed = 1, 60 do
		local winner = TournamentRules.simulate(a, b, seed)
		t.check("the winner is one of the two", winner == a.id or winner == b.id)
		wins[winner] += 1
	end
	t.check("either regular can win", wins[a.id] > 0 and wins[b.id] > 0)

	-- The screen never names a loser negatively ------------------------------------------------------------------
	local banned = { "lost", "lose", "loser", "beaten", "defeat", "eliminated", "knocked", "out of" }
	r = open(9)
	local views = { r:view(0) }
	r:tick(10)
	table.insert(views, r:view(10))
	r:join(P1, 11)
	r:tick(10 + cfg.SignupSeconds)
	now = 10 + cfg.SignupSeconds
	for _ = 1, 400 do
		now += 1
		for _, e in r:tick(now) do
			if e.kind == "playMatch" then
				r:report(e.data.index, r.matches[e.data.index].a.id, now + 1)
			end
		end
		table.insert(views, r:view(now))
		if r.phase == "results" then
			break
		end
	end
	for i, view in views do
		local lines = TournamentRules.screenLines(view)
		local text = string.lower(lines.title .. " " .. lines.timerHeader .. " " .. lines.timer .. " " .. table.concat(lines.bracket, " "))
		for _, word in banned do
			t.check(("screen line %d avoids '%s'"):format(i, word), not string.find(text, word, 1, true))
		end
		t.equal("the screen has three bracket lines", #lines.bracket, 3)
	end
	local idleLines = TournamentRules.screenLines(open():view(0))
	t.equal("the idle screen shows a timer", idleLines.timer, "0:10")
	t.equal("the idle screen reads NEXT BATTLE", idleLines.timerHeader, "NEXT BATTLE")
	local signupView = open()
	signupView:tick(10)
	t.equal("the sign-up screen counts down", TournamentRules.screenLines(signupView:view(70)).timer, "1:00")
	t.check("the pitch line is in the config", string.find(cfg.Pitch, "aura", 1, true) ~= nil)
	-- Timing Clash brackets (R-0043 P3, AC7): regulars fill seats at the levels of Config.AuraClash.TournamentFill, an Ace never
	-- fills one, a lone player's semi is against a Regular and the other semi is Regular against Sharp, and a match between two
	-- regulars is settled by a seeded clash. Everything above ran with the switch off and is unchanged.
	do
		local clashCfg = Config.AuraClash
		local levelOf = function(e)
			return e.regular and e.regular.level
		end
		local humans = { P1, P2, P3, P4 }
		local was = clashCfg.Enabled
		clashCfg.Enabled = true
		local ok, err = pcall(function()
			for count = 1, 3 do
				for seed = 1, 40 do
					local x = open(seed)
					x:tick(10)
					for i = 1, count do
						x:join(humans[i], 11)
					end
					x:tick(10 + cfg.SignupSeconds)
					t.equal(("%d humans, seed %d: the bracket starts"):format(count, seed), x.phase, "bracket")
					local levels = {}
					for _, e in x.entrants do
						if e.npc then
							table.insert(levels, levelOf(e))
							t.check(("%d humans, seed %d: %s is no Ace"):format(count, seed, e.name), levelOf(e) ~= "Ace")
						end
					end
					t.equal("the fill has this many regulars", #levels, 4 - count)
					t.equal("the levels are the table's", table.concat(levels, ","), table.concat(clashCfg.TournamentFill[count], ","))
					if count == 1 then
						local semi1, semi2 = x.matches[1], x.matches[2]
						local mine = if semi1.a.npc then semi2 else semi1
						local other = if mine == semi1 then semi2 else semi1
						t.equal("the lone player's semi is against a Regular", levelOf(if mine.a.npc then mine.a else mine.b), "Regular")
						local pair = { levelOf(other.a), levelOf(other.b) }
						table.sort(pair)
						t.equal("the other semi is Regular against Sharp", table.concat(pair, ","), "Regular,Sharp")
					end
				end
			end
			-- Nobody but an Ace left to fill the seats: the bracket is cancelled rather than given an Ace.
			local aceOnly = open(1)
			aceOnly:setPool({ { id = Regulars.byName("ComboCarl").id, name = "Combo Carl", regular = Regulars.byName("ComboCarl") }, pool[1], pool[2] })
			aceOnly:tick(10)
			aceOnly:join(P1, 11)
			local cancelled = find(aceOnly:tick(10 + cfg.SignupSeconds), "signupCancelled")
			t.equal("two regulars and an Ace cannot fill three seats", cancelled and cancelled.reason, "NoRegulars")
			-- Played through: two regulars settle their semi by a clash, the player wins what they play, the champion is named.
			for seed = 1, 12 do
				local x = open(seed)
				x:tick(10)
				x:join(P1, 11)
				x:tick(10 + cfg.SignupSeconds)
				local clock = 10 + cfg.SignupSeconds
				local sims = 0
				for _ = 1, 600 do
					clock += 1
					for _, e in x:tick(clock) do
						if e.kind == "playMatch" then
							x:report(e.data.index, P1.id, clock + 1)
						end
					end
					for _, m in x.matches do
						if m.how == "sim" then
							sims += 1
						end
					end
					if x.phase == "results" then
						break
					end
				end
				t.equal(("seed %d: the tournament reaches its results"):format(seed), x.phase, "results")
				t.equal("the player won everything they played", x.matches[3].winner and x.matches[3].winner.id, P1.id)
				t.check("an NPC pair was settled by simulation", sims > 0)
			end
		end)
		clashCfg.Enabled = was
		assert(ok, err)
	end
end
