--!nonstrict
-- Guards for remotes a client fires (card 6bf58e, security audit M1 and M2): a token bucket for each
-- player and remote, and a size check for the table a client sends. Pure: the caller gives the time,
-- so Lune can test it. The numbers are in Config.RemoteGuard.
--
--  * A bucket holds up to `burst` tokens and refills `perSecond` tokens a second. Each call takes one
--    token. With no token, the call is dropped. Normal play never runs out: the numbers sit above
--    the client's own send rate.
--  * A payload is walked once, and the walk stops as soon as it passes the limit, so a table with
--    100,000 entries costs about as much as one with `maxValues` entries.

local RemoteGuard = {}

export type Spec = { PerSecond: number, Burst: number }

-- One limiter holds a bucket for each key (a Player, or a user id).
local Limiter = {}
Limiter.__index = Limiter

function RemoteGuard.limiter(spec: Spec)
	return setmetatable({ spec = spec, buckets = {} }, Limiter)
end

-- True if `key` may make a call at time `now` (seconds). The first call of a key finds a full bucket.
function Limiter:allow(key: any, now: number): boolean
	local spec = self.spec
	local bucket = self.buckets[key]
	if not bucket then
		bucket = { tokens = spec.Burst, at = now }
		self.buckets[key] = bucket
	end
	local elapsed = now - bucket.at
	if elapsed > 0 then
		bucket.tokens = math.min(spec.Burst, bucket.tokens + elapsed * spec.PerSecond)
		bucket.at = now
	end
	if bucket.tokens >= 1 then
		bucket.tokens -= 1
		return true
	end
	return false
end

-- Forget a key (the player left).
function Limiter:clear(key: any)
	self.buckets[key] = nil
end

-- Does `value` hold at most `maxValues` values in total (every table entry, however deep, counts as
-- one), and nest no deeper than `maxDepth` tables? A non-table is one value.
function RemoteGuard.withinSize(value: any, maxValues: number, maxDepth: number): boolean
	local count = 0
	local function walk(v: any, depth: number): boolean
		count += 1
		if count > maxValues then
			return false
		end
		if type(v) ~= "table" then
			return true
		end
		if depth > maxDepth then
			return false
		end
		for _, child in v do
			if not walk(child, depth + 1) then
				return false
			end
		end
		return true
	end
	return walk(value, 1)
end

return RemoteGuard
