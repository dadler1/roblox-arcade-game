-- RemoteGuard (cards 6bf58e and dea276): the token bucket and the payload size check.

return function(t)
	local RemoteGuard = t.load("src/server/RemoteGuard.luau")
	local Config = t.load("src/shared/Config.luau").RemoteGuard

	-- Bucket ---------------------------------------------------------------------------------------
	local limiter = RemoteGuard.limiter({ PerSecond = 10, Burst = 5 })
	local passed = 0
	for _ = 1, 100 do
		if limiter:allow("a", 0) then
			passed += 1
		end
	end
	t.equal("the first burst is the bucket size", passed, 5)
	t.check("then a call is refused", not limiter:allow("a", 0))
	t.check("a tenth of a second gives one token", limiter:allow("a", 0.1))
	t.check("and only one", not limiter:allow("a", 0.1))
	t.check("half a token is not a call", not limiter:allow("a", 0.15))
	t.check("a full token after the rest", limiter:allow("a", 0.2))

	passed = 0
	for _ = 1, 100 do
		if limiter:allow("a", 100) then
			passed += 1
		end
	end
	t.equal("a long rest refills only to the burst, not beyond", passed, 5)

	t.check("another key has its own full bucket", limiter:allow("b", 100))
	limiter:clear("a")
	passed = 0
	for _ = 1, 100 do
		if limiter:allow("a", 100) then
			passed += 1
		end
	end
	t.equal("a cleared key starts with a full bucket", passed, 5)

	-- A steady caller below the rate is never refused.
	local steady = RemoteGuard.limiter({ PerSecond = 10, Burst = 5 })
	local refused = 0
	for i = 0, 1000 do
		if not steady:allow("k", i * 0.09) then
			refused += 1
		end
	end
	t.check("a caller at 11 calls a second is cut by a 10 a second bucket", refused > 0)
	steady = RemoteGuard.limiter({ PerSecond = 10, Burst = 5 })
	refused = 0
	for i = 0, 1000 do
		if not steady:allow("k", i * 0.11) then
			refused += 1
		end
	end
	t.equal("a caller at 9 calls a second is never refused", refused, 0)

	-- Time going backwards does not mint tokens.
	local back = RemoteGuard.limiter({ PerSecond = 10, Burst = 2 })
	back:allow("k", 10)
	back:allow("k", 10)
	t.check("an earlier time gives no token", not back:allow("k", 5))

	-- The configured numbers cover the client's send rate.
	local shell = t.load("src/shared/Config.luau").GameShell
	t.check("the arcade bucket refills faster than the client sends", Config.ArcadeInput.PerSecond > shell.ArcadeSendHz)
	t.check("the arcade burst is at least a second of sending", Config.ArcadeInput.Burst >= shell.ArcadeSendHz)
	-- Reliable messages queue during a network stall and arrive together: the burst must cover the fastest honest sender.
	local fastestHonestHz = 10 -- Mountain Racers sends its batch every 0.1 s
	t.check("the match rate is at least twice the fastest honest sender", Config.MatchInput.PerSecond >= 2 * fastestHonestHz)
	t.check("the match burst covers a 10 second stall of the fastest sender", Config.MatchInput.Burst >= 10 * fastestHonestHz)

	-- Honest play at the configured numbers is never refused, for 10 s (LB4): the arcade bucket at 30 Hz (the client's send
	-- rate) and at 60 Hz (a sender with no cap on a 60 frame a second client), the match bucket at 30 Hz.
	local function refusedAt(spec, hz: number, seconds: number): number
		local limiter = RemoteGuard.limiter(spec)
		local dropped = 0
		for i = 1, hz * seconds do
			if not limiter:allow("p", i / hz) then
				dropped += 1
			end
		end
		return dropped
	end
	t.equal("ArcadeInput at 30 Hz for 10 s drops nothing", refusedAt(Config.ArcadeInput, 30, 10), 0)
	t.equal("ArcadeInput at 60 Hz for 10 s drops nothing", refusedAt(Config.ArcadeInput, 60, 10), 0)
	t.equal("MatchInput at 30 Hz for 10 s drops nothing", refusedAt(Config.MatchInput, 30, 10), 0)
	t.check("ArcadeInput at 200 Hz does drop calls", refusedAt(Config.ArcadeInput, 200, 10) > 0)

	-- Size -----------------------------------------------------------------------------------------
	t.check("an empty table is within limits", RemoteGuard.withinSize({}, 10, 3))
	t.check("a flat table at the limit passes", RemoteGuard.withinSize({ 1, 2, 3, 4, 5, 6, 7, 8, 9 }, 10, 3))
	t.check("a flat table over the limit fails", not RemoteGuard.withinSize({ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10 }, 10, 3))
	t.check("nested values count", not RemoteGuard.withinSize({ { 1, 2, 3 }, { 4, 5, 6 }, { 7, 8 } }, 10, 3))
	t.check("string keys count as entries", not RemoteGuard.withinSize({ a = 1, b = 2, c = 3, d = 4, e = 5, f = 6, g = 7, h = 8, i = 9, j = 10 }, 10, 3))
	t.check("depth at the limit passes", RemoteGuard.withinSize({ { { 1 } } }, 100, 3))
	t.check("depth past the limit fails", not RemoteGuard.withinSize({ { { { 1 } } } }, 100, 3))
	t.check("a plain value is one value", RemoteGuard.withinSize(5, 1, 1))

	-- A huge table is refused without walking all of it.
	local big = {}
	for i = 1, 200000 do
		big[i] = i
	end
	local visited = 0
	local counted = setmetatable({}, {
		__iter = function()
			return function(_, k)
				k = (k or 0) + 1
				visited += 1
				if k > 200000 then
					return nil
				end
				return k, 1
			end
		end,
	})
	t.check("a 200,000-entry table fails", not RemoteGuard.withinSize(big, Config.MaxPayloadValues, Config.MaxPayloadDepth))
	RemoteGuard.withinSize(counted, 100, 3)
	t.check("the walk stops soon after the limit", visited <= 150)

	-- Every limiter a service makes is cleared when its player leaves (card 336), or the bucket table grows for ever. The services need
	-- the engine, so this reads their source: each limiter name must appear in a :clear(player) call inside a PlayerRemoving handler.
	local fs = require("@lune/fs")
	local limiterNames = {
		["src/server/StationService.luau"] = { "matchLimiter", "arcadeLimiter" },
		["src/server/CosmeticService.luau"] = { "equipLimiter", "equipLogLimiter" },
	}
	for file, names in limiterNames do
		local source = fs.readFile(file)
		local at = source:find("PlayerRemoving:Connect(function(player)", 1, true)
		local removing = if at then source:sub(at, at + 400) else ""
		t.check(file .. " has a PlayerRemoving handler", removing ~= "")
		for _, name in names do
			t.check(file .. ": " .. name .. " is cleared on PlayerRemoving", removing:find(name .. ":clear(player)", 1, true) ~= nil)
		end
	end

	-- Config sanity: the legit payloads are far below the cap.
	t.check("the value cap leaves room for a 60-sample Snack Drop batch", Config.MaxPayloadValues >= 60 * 4 + 10)
end
