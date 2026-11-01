-- Mog rules (MG2): the move cycle, commit-then-reveal, the pick window, the
-- signature move, the timing-flourish tie-break hook, best of 3, washes and
-- draws, the clone cap, and that nothing cosmetic can change a result.

return function(t)
	local MogRules = t.load("src/server/MogRules.luau")
	local MogMoves = t.load("src/shared/MogMoves.luau")
	local Config = t.load("src/shared/Config.luau")
	local Catalog = t.load("src/shared/Catalog.luau")

	local A, B = 101, 202
	local window = Config.Mog.PickSeconds
	local grace = Config.Mog.PickGraceSeconds

	-- One read at time 0 with the given picks; returns the match and the result.
	local function play(match, pickA, pickB, tieBreak)
		match:openRead(0)
		if pickA then
			match:commit(A, pickA[1], pickA[2], 1)
		end
		if pickB then
			match:commit(B, pickB[1], pickB[2], 1)
		end
		return match:resolve(window + grace + 1, tieBreak)
	end

	-- The cycle: Aura beats Disrespect beats Goofy beats Aura.
	local beats = { { "Aura", "Disrespect" }, { "Disrespect", "Goofy" }, { "Goofy", "Aura" } }
	for _, pair in beats do
		local win, lose = pair[1], pair[2]
		local r1 = play(MogRules.new(A, B), { win }, { lose })
		t.equal(win .. " beats " .. lose .. " as A", r1.winner, A)
		t.equal(win .. " beats " .. lose .. " loser", r1.loser, B)
		t.equal(win .. " beats " .. lose .. " reason", r1.reason, "cycle")
		local r2 = play(MogRules.new(A, B), { lose }, { win })
		t.equal(lose .. " loses to " .. win .. " as A", r2.winner, B)
	end
	t.check("a move does not beat itself", not MogMoves.beats("Aura", "Aura"))
	t.check("every move beats exactly one other", #MogMoves.Order == 3)

	-- Commit then reveal: the opponent's pick stays hidden until resolve.
	do
		local m = MogRules.new(A, B)
		m:openRead(0)
		t.check("A commits", m:commit(A, "Goofy", false, 1))
		local vb = m:view(B)
		t.check("B sees A has committed", vb.opponentCommitted)
		t.check("B does not see A's move", vb.mine == nil and next(vb) ~= nil and vb.opponentCommitted == true)
		t.check("not ready with one pick inside the window", not m:ready(2))
		t.equal("resolve refuses to reveal early", m:resolve(2), nil)
		t.check("B commits", m:commit(B, "Aura", false, 2))
		t.check("ready with both picks", m:ready(2))
		local r = m:resolve(2)
		t.equal("both picks revealed together", r.picks[A].move .. "/" .. r.picks[B].move, "Goofy/Aura")
		t.equal("Goofy beats Aura", r.winner, A)
		t.equal("the pick buffer is cleared", m:view(A).mine, nil)
	end

	-- The pick window.
	do
		local m = MogRules.new(A, B)
		local ok, why = m:commit(A, "Aura", false, 0)
		t.check("no pick before a read opens", not ok and why == "NoRead")
		m:openRead(10)
		ok, why = m:commit(A, "Aura", false, 9.9)
		t.check("a pick before the window opens is rejected", not ok and why == "TooEarly")
		ok = m:commit(A, "Aura", false, 10 + window)
		t.check("a pick at the end of the window is accepted", ok)
		ok, why = m:commit(B, "Aura", false, 10 + window + grace + 0.01)
		t.check("a pick after the grace is rejected", not ok and why == "TooLate")
		ok, why = m:commit(A, "Goofy", false, 11)
		t.check("a second pick is rejected", not ok and why == "Already")
		ok, why = m:commit(999, "Aura", false, 11)
		t.check("a stranger is rejected", not ok and why == "NotInMatch")
		t.check("not ready inside the window", not m:ready(10 + window))
		t.check("ready once the window and grace pass", m:ready(10 + window + grace + 0.01))
		local r = m:resolve(10 + window + grace + 0.01)
		t.equal("a missed pick forfeits the read", r.winner, A)
		t.equal("forfeit reason", r.reason, "forfeit")
		t.equal("the missed pick is nil in the reveal", r.picks[B], nil)
	end

	-- No free text and no junk picks.
	do
		local m = MogRules.new(A, B)
		m:openRead(0)
		for _, bad in { "", "Rock", "aura", "Aura Farm", "hello world", 1, true, {} } do
			local ok, why = m:commit(A, bad, false, 1)
			t.check("move " .. tostring(bad) .. " is rejected", not ok and why == "BadMove")
		end
		local ok, why = m:commit(A, "Aura", "yes please", 1)
		t.check("a text signature flag is rejected", not ok and why == "BadSignature")
		t.check("a bad pick leaves the player free to pick", m:commit(A, "Aura", nil, 1))
	end

	-- A neither-picked read is a wash.
	do
		local r = play(MogRules.new(A, B), nil, nil)
		t.equal("nobody picked is a wash", r.winner, nil)
		t.equal("wash reason", r.reason, "wash")
	end

	-- The signature move: once per match, wins a clash the same way for everyone.
	do
		local r = play(MogRules.new(A, B), { "Aura", true }, { "Aura", false })
		t.equal("A's signature wins a clash", r.winner, A)
		t.equal("signature reason", r.reason, "signature")
		r = play(MogRules.new(A, B), { "Goofy", false }, { "Goofy", true })
		t.equal("B's signature wins a clash too", r.winner, B)
		r = play(MogRules.new(A, B), { "Disrespect", true }, { "Disrespect", true }, function()
			return nil
		end)
		t.equal("both signatures cancel out and fall to the flourish", r.reason, "wash")
		r = play(MogRules.new(A, B), { "Disrespect", true }, { "Disrespect", true }, function(info)
			return info.players[2]
		end)
		t.equal("both signatures: the flourish decides", r.winner, B)
		t.equal("flourish reason", r.reason, "flourish")

		-- A signature does not beat the cycle.
		r = play(MogRules.new(A, B), { "Disrespect", true }, { "Aura", false })
		t.equal("a signature does not override the cycle", r.winner, B)

		-- One per match.
		local m = MogRules.new(A, B)
		play(m, { "Aura", true }, { "Disrespect", false })
		t.check("the signature shows as spent", not m:view(A).signatureAvailable and m:view(B).signatureAvailable)
		m:openRead(100)
		local ok, why = m:commit(A, "Aura", true, 101)
		t.check("a second signature is rejected", not ok and why == "SignatureUsed")
		t.check("the same player can still pick without it", m:commit(A, "Aura", false, 101))
	end

	-- The timing-flourish hook decides an open clash from a supplied input.
	do
		local called = 0
		local function hook(info)
			called += 1
			return MogRules.lowerErrorWins({ [A] = 40, [B] = 85 })(info)
		end
		local r = play(MogRules.new(A, B), { "Goofy" }, { "Goofy" }, hook)
		t.equal("the hook is called on an open clash", called, 1)
		t.equal("lower flourish error wins", r.winner, A)
		r = play(MogRules.new(A, B), { "Goofy" }, { "Goofy" }, MogRules.lowerErrorWins({ [A] = 85, [B] = 40 }))
		t.equal("lower flourish error wins as B", r.winner, B)
		r = play(MogRules.new(A, B), { "Goofy" }, { "Goofy" }, MogRules.lowerErrorWins({ [A] = 50, [B] = 50 }))
		t.equal("an equal flourish is a wash", r.winner, nil)
		r = play(MogRules.new(A, B), { "Goofy" }, { "Goofy" }, MogRules.lowerErrorWins({ [A] = 50 }))
		t.equal("a missing flourish is a wash", r.winner, nil)
		r = play(MogRules.new(A, B), { "Goofy" }, { "Goofy" })
		t.equal("no hook means a wash", r.winner, nil)
		r = play(MogRules.new(A, B), { "Goofy" }, { "Goofy" }, function()
			return 12345
		end)
		t.equal("a hook naming a stranger is ignored", r.winner, nil)
		called = 0
		play(MogRules.new(A, B), { "Aura" }, { "Disrespect" }, hook)
		play(MogRules.new(A, B), { "Aura", true }, { "Aura" }, hook)
		t.equal("the hook is not called when the cycle or signature decides", called, 0)
	end

	-- Best of 3, washes and draws.
	do
		local m = MogRules.new(A, B)
		local r = play(m, { "Aura" }, { "Disrespect" })
		t.check("one read is not the match", not r.matchOver and r.wins[A] == 1)
		m:openRead(100)
		m:commit(A, "Aura", false, 101)
		m:commit(B, "Goofy", false, 101)
		r = m:resolve(101)
		t.check("B takes the second read, so a third is needed", not r.matchOver and r.wins[B] == 1)
		m:openRead(200)
		m:commit(A, "Disrespect", false, 201)
		m:commit(B, "Goofy", false, 201)
		r = m:resolve(201)
		t.check("first to two reads wins the mog", r.matchOver and r.matchWinner == A and not r.drawn)
		t.check("the open window is closed afterwards", not m:openRead(300))
		t.equal("the view reports the winner", m:view(B).matchWinner, A)

		local sweep = MogRules.new(A, B)
		play(sweep, { "Aura" }, { "Disrespect" })
		sweep:openRead(100)
		sweep:commit(A, "Aura", false, 101)
		sweep:commit(B, "Disrespect", false, 101)
		r = sweep:resolve(101)
		t.check("a 2-0 sweep ends after two reads", r.matchOver and r.read == 2)

		-- A read of washes at time `base`, used to burn reads.
		local function wash(match, base)
			match:openRead(base)
			match:commit(A, "Aura", false, base + 1)
			match:commit(B, "Aura", false, base + 1)
			return match:resolve(base + 1)
		end
		local function winRead(match, base, pickA, pickB)
			match:openRead(base)
			match:commit(A, pickA, false, base + 1)
			match:commit(B, pickB, false, base + 1)
			return match:resolve(base + 1)
		end

		-- Washes replay until MaxReads; level at that point is a draw.
		local d = MogRules.new(A, B)
		for i = 1, Config.Mog.MaxReads do
			t.check("wash " .. i .. " is open before it is played", d:view(A).phase == "idle")
			r = wash(d, i * 100)
			t.check("wash " .. i .. " gives no point", r.winner == nil)
		end
		t.check("MaxReads washes make a draw", r.matchOver and r.drawn and r.matchWinner == nil)
		t.check("a drawn mog accepts no more reads", not d:openRead(900) and select(2, d:commit(A, "Aura", false, 901)) == "NoRead")

		-- A win after washes still counts and ends the mog at ReadsToWin.
		local late = MogRules.new(A, B)
		wash(late, 100)
		wash(late, 200)
		t.check("two washes do not end the mog", late:view(A).phase == "idle")
		r = winRead(late, 300, "Aura", "Disrespect")
		t.check("a win after washes counts", r.wins[A] == 1 and not r.matchOver)
		r = winRead(late, 400, "Goofy", "Aura")
		t.check("the second win after washes ends the mog", r.matchOver and r.matchWinner == A and r.read == 4)

		-- Out of reads while ahead: the leader wins, not a draw.
		local lead = MogRules.new(A, B)
		winRead(lead, 100, "Disrespect", "Aura") -- B 1-0
		for i = 2, Config.Mog.MaxReads do
			r = wash(lead, i * 100)
		end
		t.check("a 1-0 lead after MaxReads wins the mog", r.matchOver and r.matchWinner == B and not r.drawn)

		-- Calls out of phase do nothing.
		local idle = MogRules.new(A, B)
		t.check("not ready while idle", not idle:ready(50))
		t.equal("resolve while idle gives nothing", idle:resolve(50), nil)
		idle:openRead(0)
		t.check("a second openRead is refused", not idle:openRead(1))
		t.check(
			"a commit after the mog is over is refused",
			(function()
				local done = MogRules.new(A, B)
				winRead(done, 0, "Aura", "Disrespect")
				winRead(done, 100, "Aura", "Disrespect")
				local ok, why = done:commit(A, "Aura", false, 101)
				return not ok and why == "NoRead" and done:resolve(200) == nil and not done:forfeit(A)
			end)()
		)

		-- A rejected or late signature pick spends nothing.
		local sig = MogRules.new(A, B)
		sig:openRead(0)
		t.check("a late signature pick is rejected", not sig:commit(A, "Aura", true, 100))
		t.check("the signature is still available after a late pick", sig:view(A).signatureAvailable)
		t.check("a bad move with a signature is rejected", not sig:commit(A, "Nope", true, 1))
		t.check("the signature is still available after a bad move", sig:view(A).signatureAvailable)

		-- A forfeited read still spends a signature that was picked.
		local spent = MogRules.new(A, B)
		spent:openRead(0)
		spent:commit(A, "Aura", true, 1)
		r = spent:resolve(window + grace + 1)
		t.check("B missed, so A wins by forfeit", r.reason == "forfeit" and r.winner == A)
		t.check("A's signature is spent", not spent:view(A).signatureAvailable)

		-- Leaving mid-mog.
		local quit = MogRules.new(A, B)
		quit:openRead(0)
		quit:commit(A, "Aura", false, 1)
		t.equal("the leaver's opponent wins", quit:forfeit(B), A)
		t.check("the mog is over after a forfeit", quit:view(A).over and quit:view(A).matchWinner == A)
		t.equal("a stranger cannot forfeit", MogRules.new(A, B):forfeit(999), nil)

		-- Bad clocks are refused.
		local clock = MogRules.new(A, B)
		t.check("a NaN open time is refused", not clock:openRead(0 / 0))
		clock:openRead(0)
		local ok, why = clock:commit(A, "Aura", false, 0 / 0)
		t.check("a NaN pick time is rejected", not ok and why == "BadTime")
		ok, why = clock:commit(A, "Aura", false, "now")
		t.check("a text pick time is rejected", not ok and why == "BadTime")
		t.check("a NaN clock is never ready", not clock:ready(0 / 0))

		-- A throwing hook does not eat the picks.
		local boom = MogRules.new(A, B)
		boom:openRead(0)
		boom:commit(A, "Aura", false, 1)
		boom:commit(B, "Aura", false, 1)
		t.check("a throwing hook errors out", not pcall(boom.resolve, boom, 1, function()
			error("boom")
		end))
		t.check("the picks survive and the read resolves again", boom:resolve(1).reason == "wash")

		-- The view is a copy.
		local v = MogRules.new(A, B)
		v:openRead(0)
		v:commit(A, "Aura", false, 1)
		v:view(A).mine.move = "Goofy"
		v:commit(B, "Disrespect", false, 1)
		t.equal("changing a view does not change the pick", v:resolve(1).picks[A].move, "Aura")
	end

	-- Cosmetics add no score: the rules take no item and the result has no score.
	do
		local r = play(MogRules.new(A, B), { "Aura" }, { "Disrespect" })
		local allowed =
			{ read = true, winner = true, loser = true, reason = true, picks = true, wins = true, matchOver = true, matchWinner = true, drawn = true }
		for key in r do
			t.check("result field " .. key .. " is not a score", allowed[key] == true)
		end
		local pick = r.picks[A]
		local fields = 0
		for _ in pick do
			fields += 1
		end
		t.equal("a pick holds only a move and a signature flag", fields, 2)
	end

	-- Stunt-double cap.
	t.check("under the cap a clone may spawn", MogRules.canSpawnClone(Config.Mog.MaxClones - 1))
	t.check("at the cap no clone spawns", not MogRules.canSpawnClone(Config.Mog.MaxClones))
	t.check("over the cap no clone spawns", not MogRules.canSpawnClone(Config.Mog.MaxClones + 3))
	t.check("the clone cap is a sane number", Config.Mog.MaxClones >= 2 and Config.Mog.MaxClones <= 20)

	-- Move data: names are swappable, the cycle is closed, every player has free defaults.
	do
		for _, id in MogMoves.Order do
			local move = MogMoves.Moves[id]
			t.check(id .. " has a name", type(move.name) == "string" and move.name ~= "")
			t.check(id .. " beats a real move", MogMoves.isMove(move.beats) and move.beats ~= id)
			t.check(id .. " has a free default animation", move.defaultAnimation:match("^rbxassetid://%d+$") ~= nil)
		end
		t.check(
			"every move is beaten by exactly one move",
			(function()
				local beaten = {}
				for _, id in MogMoves.Order do
					beaten[MogMoves.Moves[id].beats] = (beaten[MogMoves.Moves[id].beats] or 0) + 1
				end
				for _, id in MogMoves.Order do
					if beaten[id] ~= 1 then
						return false
					end
				end
				return true
			end)()
		)
		t.check("the default signature is free and set", MogMoves.DefaultSignatureAnimation:match("^rbxassetid://%d+$") ~= nil)
		t.equal("no equipped emote falls back to the default signature", MogMoves.signatureAnimation(nil), MogMoves.DefaultSignatureAnimation)

		local wave = Catalog.get("BigWave")
		t.equal("BigWave skins the Goofy move", MogMoves.animationFor("Goofy", wave), wave.animationId)
		t.equal("a wrong-family emote falls back to the default", MogMoves.animationFor("Aura", wave), MogMoves.Moves.Aura.defaultAnimation)
		t.equal("no emote falls back to the default", MogMoves.animationFor("Disrespect", nil), MogMoves.Moves.Disrespect.defaultAnimation)
		t.equal("an emote with no animation falls back", MogMoves.animationFor("Goofy", { moveFamily = "Goofy" }), MogMoves.Moves.Goofy.defaultAnimation)
		t.equal("an unknown move has no animation", MogMoves.animationFor("Rock", wave), nil)
		t.equal("any family works as a signature", MogMoves.signatureAnimation(Catalog.get("ArcadeChampion")), Catalog.get("ArcadeChampion").animationId)
		t.equal("a hat is no signature", MogMoves.signatureAnimation(Catalog.get("EspressoBeanie")), MogMoves.DefaultSignatureAnimation)
		for key, text in MogMoves.Callouts do
			t.check("callout " .. key .. " is preset text", type(text) == "string" and text ~= "")
		end
	end
end
