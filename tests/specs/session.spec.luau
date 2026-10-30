-- Session lock decisions: free, mine, held, stale (old or in the future),
-- malformed locks, and who may save.

return function(t)
	local SessionLock = t.load("src/server/SessionLock.luau")
	local Config = t.load("src/shared/Config.luau")
	local STALE = Config.Data.LockStaleSeconds
	local now = 1_000_000

	local function stored(session: any)
		return { tickets = 5, session = session }
	end

	t.equal("no save is free", SessionLock.decide(nil, "me", now), "free")
	t.equal("save without session is free", SessionLock.decide(stored(nil), "me", now), "free")
	t.equal("malformed session string is free", SessionLock.decide(stored("locked"), "me", now), "free")
	t.equal("session without id is free", SessionLock.decide(stored({ t = now }), "me", now), "free")
	t.equal("own session is mine", SessionLock.decide(stored({ id = "me", job = "", t = now - 10_000 }), "me", now), "mine")
	t.equal("fresh foreign lock is held", SessionLock.decide(stored({ id = "other", job = "j", t = now - 10 }), "me", now), "held")
	t.equal("lock just under the limit is held", SessionLock.decide(stored({ id = "other", t = now - STALE + 1 }), "me", now), "held")
	t.equal("lock at exactly the limit is stale", SessionLock.decide(stored({ id = "other", t = now - STALE }), "me", now), "stale")
	t.equal("lock far in the future is stale", SessionLock.decide(stored({ id = "other", t = now + STALE }), "me", now), "stale")
	t.equal("lock slightly in the future is held", SessionLock.decide(stored({ id = "other", t = now + 5 }), "me", now), "held")
	t.equal("lock without a time is stale", SessionLock.decide(stored({ id = "other" }), "me", now), "stale")

	do
		local data = stored(SessionLock.claim("me", "job", now))
		t.check("claim holds my id", SessionLock.canSave(data, "me"))
		t.check("another server can't save", not SessionLock.canSave(data, "other"))
		-- Another server takes over the stale lock.
		data.session = SessionLock.claim("other", "job2", now + STALE)
		t.check("after a takeover I can't save", not SessionLock.canSave(data, "me"))
		SessionLock.release(data)
		t.equal("release clears the session", data.session, nil)
		t.check("nobody can save a released lock", not SessionLock.canSave(data, "other"))
		t.check("a missing save can't be written", not SessionLock.canSave(nil, "me"))
	end
end
