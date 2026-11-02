-- Mog flow (MG1): challenge and accept, Duels off, blocks, the cooldown after a
-- decline, the rate limit and gap, remote throttles, preset callouts, the
-- seeded tie-break and the move slots. Pure rules; MogService wires them up.

return function(t)
	local MogFlow = t.load("src/server/MogFlow.luau")
	local MogMoves = t.load("src/shared/MogMoves.luau")
	local MogRules = t.load("src/server/MogRules.luau")
	local Config = t.load("src/shared/Config.luau")
	local Catalog = t.load("src/shared/Catalog.luau")

	local A, B, C = 101, 202, 303
	local friends = { friends = true }
	local cfg = Config.Mog

	-- The happy path: challenge, accept, both busy, finish frees them.
	local f = MogFlow.new()
	t.check("a challenge between friends is sent", (f:challenge(A, B, friends, 0)))
	t.check("the target can see a pending challenge", f.pending[B] ~= nil and f.pending[B].from == A)
	t.equal("accepting starts the mog", f:respond(B, A, true, 1), "accepted")
	t.check("both players are busy", f:isBusy(A) and f:isBusy(B))
	t.check("a busy player can't be challenged", not (f:check(C, A, friends, 2)))
	local _, why = f:check(C, A, friends, 2)
	t.equal("...reason TargetBusy", why, "TargetBusy")
	f:finish(A, B)
	t.check("finishing frees both", not f:isBusy(A) and not f:isBusy(B))

	-- Opt-in every time: nothing starts without an accept.
	f = MogFlow.new()
	f:challenge(A, B, friends, 0)
	t.equal("a stranger can't accept for the target", f:respond(B, C, true, 1), "None")
	t.check("nobody is busy before the accept", not f:isBusy(A) and not f:isBusy(B))
	t.equal("a second challenge is a fresh opt-in", f:respond(B, A, true, 1), "accepted")
	f:finish(A, B)
	f:challenge(A, B, friends, 100)
	t.check("after a finished mog the next one needs another accept", not f:isBusy(A))

	-- Refusals.
	f = MogFlow.new()
	local function reason(facts, from, to, now)
		local ok, r = f:check(from or A, to or B, facts, now or 0)
		return if ok then "ok" else r
	end
	t.equal("not yourself", reason(friends, A, A), "Self")
	t.equal("a block either way", reason({ friends = true, blocked = true }), "Blocked")
	t.equal("Duels off for the target", reason({ friends = true, toDuelsOff = true }), "DuelsOff")
	t.equal("Duels off for you", reason({ friends = true, fromDuelsOff = true }), "YouDuelsOff")
	t.equal("target mid-game", reason({ friends = true, toInGame = true }), "TargetBusy")
	t.equal("you mid-game", reason({ friends = true, fromInGame = true }), "Busy")
	t.equal("friends only by default", reason({ friends = false }), "NotFriends")
	t.equal("friends pass", reason(friends), "ok")
	t.check("the friends-only default is on", cfg.FriendsOnly == true)

	-- What the challenger is told hides blocks, declines and Duels off.
	t.equal("a block reads Unavailable", MogFlow.publicReason("Blocked"), "Unavailable")
	t.equal("Duels off reads Unavailable", MogFlow.publicReason("DuelsOff"), "Unavailable")
	t.equal("a cooldown reads Unavailable", MogFlow.publicReason("Cooldown"), "Unavailable")
	t.equal("a rate limit is honest", MogFlow.publicReason("RateLimit"), "RateLimit")

	-- Decline: the pair cools down, both ways, for the configured time only.
	f = MogFlow.new()
	f:challenge(A, B, friends, 0)
	t.equal("decline", f:respond(B, A, false, 1), "declined")
	t.check("the challenge is gone after a decline", f.pending[B] == nil and f.outgoing[A] == nil)
	t.equal("A can't challenge B again", reason(friends, A, B, 10), "Cooldown")
	t.equal("B can't challenge A either", reason(friends, B, A, 10), "Cooldown")
	t.equal("a different pair is unaffected", reason(friends, A, C, 10), "ok")
	t.equal("still cooling just before the end", reason(friends, A, B, 1 + cfg.DeclineCooldownSeconds - 1), "Cooldown")
	t.equal("allowed once the cooldown has passed", reason(friends, A, B, 1 + cfg.DeclineCooldownSeconds + 1), "ok")

	-- No answer: the challenge expires with a shorter cooldown.
	f = MogFlow.new()
	f:challenge(A, B, friends, 0)
	t.equal("nothing expires early", #f:expire(cfg.ChallengeSeconds - 1), 0)
	local expired = f:expire(cfg.ChallengeSeconds + 1)
	t.equal("an unanswered challenge expires", #expired, 1)
	t.check("...naming both players", expired[1].from == A and expired[1].to == B)
	t.equal("the pair waits the timeout cooldown", reason(friends, A, B, cfg.ChallengeSeconds + 2), "Cooldown")
	t.equal("...which is shorter than a decline", reason(friends, A, B, cfg.ChallengeSeconds + 1 + cfg.TimeoutCooldownSeconds + 1), "ok")
	f = MogFlow.new()
	f:challenge(A, B, friends, 0)
	t.equal("a late accept is refused", f:respond(B, A, true, cfg.ChallengeSeconds + 1), "Expired")
	t.check("...and nobody becomes busy", not f:isBusy(A) and not f:isBusy(B))

	-- Taking a challenge back costs no cooldown.
	f = MogFlow.new()
	f:challenge(A, B, friends, 0)
	t.equal("cancel returns the target", f:cancel(A), B)
	t.equal("...and clears it", f.pending[B], nil)
	t.equal("no cooldown after a cancel", reason(friends, A, B, cfg.ChallengeGapSeconds + 1), "ok")

	-- One challenge at a time each way.
	f = MogFlow.new()
	f:challenge(A, B, friends, 0)
	t.equal("A can't send a second at once", reason(friends, A, C, 10), "Pending")
	t.equal("B can't take a second at once", reason(friends, C, B, 10), "TargetPending")
	t.equal("B can't start one while holding one", reason(friends, B, C, 10), "Busy")

	-- A player who has challenged someone can't be challenged meanwhile.
	f = MogFlow.new()
	f:challenge(A, B, friends, 0)
	t.equal("not while they are waiting on an answer", reason(friends, C, A, 10), "TargetPending")

	-- Accepting when someone started another mog first is refused, not silent.
	f = MogFlow.new()
	f:challenge(A, B, friends, 0)
	t.check("B joins another mog", f:begin(B, C))
	t.equal("a late accept reports Busy", f:respond(B, A, true, 1), "Busy")
	t.check("...and no one is marked busy for it", not f:isBusy(A))
	t.check("begin refuses a busy player", not f:begin(B, A))

	-- The gap and the rate limit are per challenger, across targets.
	f = MogFlow.new()
	f:challenge(A, B, friends, 0)
	f:cancel(A)
	t.equal("a second challenge inside the gap", reason(friends, A, C, cfg.ChallengeGapSeconds - 1), "Gap")
	t.equal("after the gap", reason(friends, A, C, cfg.ChallengeGapSeconds + 0.01), "ok")
	f = MogFlow.new()
	local now = 0
	local sent = 0
	for _ = 1, cfg.MaxChallengesPerWindow do
		local ok = f:challenge(A, B, friends, now)
		if ok then
			sent += 1
			f:cancel(A)
		end
		now += cfg.ChallengeGapSeconds + 0.5
	end
	t.equal("the rate limit allows its quota", sent, cfg.MaxChallengesPerWindow)
	t.check("the quota fits in one window (test setup)", now < cfg.ChallengeWindowSeconds)
	t.equal("the next one is limited", reason(friends, A, C, now), "RateLimit")
	t.equal("the window rolls", reason(friends, A, C, cfg.ChallengeWindowSeconds + cfg.ChallengeGapSeconds + 1), "ok")
	t.equal("another player has their own quota", reason(friends, B, C, now), "ok")

	-- Leaving drops everything of a player's.
	f = MogFlow.new()
	f:challenge(A, B, friends, 0)
	local freed = f:clearPlayer(B)
	t.check("the challenger is told", freed[1] == A)
	t.check("the challenge is gone", f.pending[B] == nil and f.outgoing[A] == nil)
	f = MogFlow.new()
	f:challenge(A, B, friends, 0)
	f:respond(B, A, true, 1)
	f:clearPlayer(A)
	t.check("a leaver stops being busy", not f:isBusy(A))
	f:finish(A, B)

	-- Remote throttles.
	f = MogFlow.new()
	t.check("first call passes", f:allow(A, "pick", 0.1, 0))
	t.check("a call inside the gap is dropped", not f:allow(A, "pick", 0.1, 0.05))
	t.check("a different remote is separate", f:allow(A, "respond", 0.1, 0.05))
	t.check("a different player is separate", f:allow(B, "pick", 0.1, 0.05))
	t.check("after the gap", f:allow(A, "pick", 0.1, 0.2))

	-- Block lists reported by a client are cleaned and capped.
	local cleaned = MogFlow.cleanBlocked({ 5, 5, "x", -3, 2.5, 0 / 0, 7, {}, 9 })
	t.check("valid ids kept once", cleaned[5] and cleaned[7] and cleaned[9])
	t.check("junk dropped", not cleaned[-3] and not cleaned[2.5] and not cleaned["x"])
	t.equal("not a table", next(MogFlow.cleanBlocked("evil")), nil)
	local big = {}
	for i = 1, cfg.MaxBlockedIds + 50 do
		big[i] = i
	end
	local n = 0
	for _ in MogFlow.cleanBlocked(big) do
		n += 1
	end
	t.equal("the list is capped", n, cfg.MaxBlockedIds)
	local junk = {}
	for i = 1, 20000 do
		junk[i] = "x"
	end
	junk[20000] = 77
	t.check("a huge junk table is not walked in full", MogFlow.cleanBlocked(junk)[77] == nil)

	-- Preset lines: only Callouts templates, never negative about the loser.
	local names = { [A] = "Ann", [B] = "Bo" }
	local nameOf = function(id)
		return names[id]
	end
	local allowed = {}
	for _, template in MogMoves.Callouts do
		allowed[template] = true
	end
	local function fromTemplate(line)
		for template in allowed do
			local pattern = "^" .. template:gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"):gsub("%%s", ".+") .. "$"
			if line:match(pattern) then
				return true
			end
		end
		return false
	end
	local linesChecked = 0
	for _, ma in MogMoves.Order do
		for _, mb in MogMoves.Order do
			local match = MogRules.new(A, B)
			match:openRead(0)
			match:commit(A, ma, false, 0.5)
			match:commit(B, mb, false, 0.5)
			local result = match:resolve(1, function(info)
				return MogFlow.flourishWinner(7, info.read, info.players)
			end)
			local lines = MogFlow.readLines(result, nameOf)
			for _, line in { lines.effect, lines.won, lines.moves[A], lines.moves[B] } do
				linesChecked += 1
				t.check("read line is a preset: " .. line, fromTemplate(line))
			end
			t.check("a read line never names the loser", not (lines.won and result.loser and lines.won:find(names[result.loser], 1, true)))
		end
	end
	t.check("lines were checked", linesChecked > 0)
	local over = MogFlow.endLines(A, nameOf)
	t.check("the end headline is a preset", fromTemplate(over.headline) and fromTemplate(over.consolation))
	t.check("the end headline names the winner only", over.headline:find("Ann", 1, true) and not over.headline:find("Bo", 1, true))
	t.equal("a draw has its own preset", MogFlow.endLines(nil, nameOf).headline, MogMoves.Callouts.MatchDrawn)
	for _, template in MogMoves.Callouts do
		local lower = template:lower()
		for _, bad in { "lose", "lost", "loser", "fail", "dead", "die", "kill", "hit", "hurt", "bad", "noob", "trash" } do
			-- "Dead even" is the wash line: a tie, about nobody.
			if template ~= MogMoves.Callouts.Wash then
				t.check(("callout %q has no negative word %q"):format(template, bad), not lower:find("%f[%a]" .. bad .. "%f[%A]"))
			end
		end
	end

	-- The tie-break is a seeded draw: repeatable, no ping, both sides can win.
	local players = { A, B }
	t.equal("same seed and read, same winner", MogFlow.flourishWinner(5, 1, players), MogFlow.flourishWinner(5, 1, players))
	local seen = {}
	t.forSeeds("flourish draw", 60, function(seed)
		seen[MogFlow.flourishWinner(seed, 1, players)] = true
	end)
	t.check("either player can win the draw", t.singleSeed or (seen[A] and seen[B]))
	local reads = {}
	for read = 1, 30 do
		reads[MogFlow.flourishWinner(5, read, players)] = true
	end
	t.check("different reads of one mog can differ", reads[A] and reads[B])

	-- A clash with the flourish wired in still decides the read.
	local m = MogRules.new(A, B)
	m:openRead(0)
	m:commit(A, "Aura", false, 0.5)
	m:commit(B, "Aura", false, 0.5)
	local clash = m:resolve(1, function(info)
		return MogFlow.flourishWinner(11, info.read, info.players)
	end)
	t.equal("the flourish decides a clash", clash.reason, "flourish")
	t.check("...for one of the two", clash.winner == A or clash.winner == B)

	-- Move slots: emotes only, own family for a move, any family for the signature.
	local wave = Catalog.get("BigWave") -- Goofy emote
	local champ = Catalog.get("ArcadeChampion") -- Aura emote
	local tapper = Catalog.get("FootTapper") -- an idle Animation tagged Disrespect
	local pet = Catalog.get("DicePup")
	t.check("an emote fits its own family slot", MogMoves.fitsSlot("Goofy", wave))
	t.check("an emote does not fit another family slot", not MogMoves.fitsSlot("Aura", wave))
	t.check("any emote fits the signature slot", MogMoves.fitsSlot("Signature", wave) and MogMoves.fitsSlot("Signature", champ))
	t.check("an idle animation is not a move skin", not MogMoves.fitsSlot("Disrespect", tapper))
	t.check("...nor a signature", not MogMoves.fitsSlot("Signature", tapper))
	t.check("a pet fits nowhere", not MogMoves.fitsSlot("Signature", pet))
	t.check("an unknown slot fits nothing", not MogMoves.fitsSlot("Mew", wave) and not MogMoves.fitsSlot(nil, wave) and not MogMoves.fitsSlot("Aura", nil))
	t.equal("four slots", #MogMoves.Slots, 4)
	for _, slot in MogMoves.Slots do
		t.check("slot " .. slot .. " is a move or the signature", slot == "Signature" or MogMoves.isMove(slot))
	end
	t.check("free default animations exist for the extras", MogMoves.ConsolationAnimation ~= nil and MogMoves.VictoryAnimation ~= nil)

	-- The clone cap still comes from MogRules.
	t.check("clones are allowed under the cap", MogRules.canSpawnClone(cfg.MaxClones - 1))
	t.check("...and not at it", not MogRules.canSpawnClone(cfg.MaxClones))
end
