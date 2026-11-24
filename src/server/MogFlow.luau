--!nonstrict
-- The rules around a mog, before it starts (see docs/review-policy-mog.md):
-- who may challenge whom, the answer window, the cooldown after a decline, the
-- per-player rate limit and gap, remote throttles, and the preset lines a mog
-- may show. Pure: no players, remotes or clock, so Lune can test it. The
-- caller (MogService) supplies ids, the time and the facts about a pair.
--
--  * Every mog is opt-in each time: a challenge waits for an explicit accept.
--  * A challenge is refused for a block either way, Duels off on either side,
--    a player who is busy, a non-friend while Config.Mog.FriendsOnly, a pair
--    still cooling down after a decline or no answer, a player over the rate
--    limit or inside the gap, or when either already has a challenge pending.
--  * What the challenger is told never reveals a block, a decline or Duels
--    off (publicReason): they all read as "Unavailable".
--  * Lines shown in a battle come only from MogMoves.Callouts; nothing names the
--    loser negatively.

local Config = require(game.ReplicatedStorage.Shared.Config)
local MogMoves = require(game.ReplicatedStorage.Shared.MogMoves)

local MogFlow = {}
MogFlow.__index = MogFlow

-- Facts about a pair the caller looks up (all booleans):
--   blocked, friends, fromDuelsOff, toDuelsOff, fromInGame, toInGame
export type PairFacts = {
	blocked: boolean?,
	friends: boolean?,
	fromDuelsOff: boolean?,
	toDuelsOff: boolean?,
	fromInGame: boolean?,
	toInGame: boolean?,
}

local function pairKey(a: number, b: number): string
	if a > b then
		a, b = b, a
	end
	return a .. ":" .. b
end

function MogFlow.new()
	return setmetatable({
		pending = {} :: { [number]: { from: number, expiresAt: number } }, -- keyed by the one challenged
		outgoing = {} :: { [number]: number }, -- challenger -> challenged
		cooldownUntil = {} :: { [string]: number }, -- pair -> time
		sentAt = {} :: { [number]: { number } }, -- challenger -> send times inside the window
		busy = {} :: { [number]: boolean }, -- ids in a mog
		lastCall = {} :: { [string]: number }, -- remote throttles
	}, MogFlow)
end

-- What a challenger may be told. Blocks, declines and Duels off all read the same.
function MogFlow.publicReason(reason: string): string
	if reason == "Blocked" or reason == "DuelsOff" or reason == "Cooldown" then
		return "Unavailable"
	end
	return reason
end

function MogFlow:isBusy(id: number): boolean
	return self.busy[id] == true
end

-- Can `from` challenge `to` right now? Returns true, or false and a reason:
-- "Self" | "YouDuelsOff" | "Blocked" | "DuelsOff" | "Busy" | "TargetBusy" |
-- "NotFriends" | "Cooldown" | "Gap" | "RateLimit" | "Pending" | "TargetPending".
function MogFlow:check(from: number, to: number, facts: PairFacts, now: number): (boolean, string?)
	if from == to then
		return false, "Self"
	end
	if facts.fromDuelsOff then
		return false, "YouDuelsOff"
	end
	if facts.blocked then
		return false, "Blocked"
	end
	if facts.toDuelsOff then
		return false, "DuelsOff"
	end
	if self.busy[from] or facts.fromInGame or self.pending[from] then
		return false, "Busy"
	end
	if self.busy[to] or facts.toInGame then
		return false, "TargetBusy"
	end
	if Config.Mog.FriendsOnly and not facts.friends then
		return false, "NotFriends"
	end
	if (self.cooldownUntil[pairKey(from, to)] or 0) > now then
		return false, "Cooldown"
	end
	if self.outgoing[from] ~= nil then
		return false, "Pending"
	end
	if self.pending[to] ~= nil or self.outgoing[to] ~= nil then
		return false, "TargetPending"
	end
	local times = self.sentAt[from]
	if times then
		local gap = Config.Mog.ChallengeGapSeconds
		local cutoff = now - Config.Mog.ChallengeWindowSeconds
		local recent = 0
		for _, t in times do
			if t > cutoff then
				recent += 1
			end
			if now - t < gap then
				return false, "Gap"
			end
		end
		if recent >= Config.Mog.MaxChallengesPerWindow then
			return false, "RateLimit"
		end
	end
	return true
end

-- Sends the challenge if `check` passes. Returns true, or false and a reason.
function MogFlow:challenge(from: number, to: number, facts: PairFacts, now: number): (boolean, string?)
	local ok, reason = self:check(from, to, facts, now)
	if not ok then
		return false, reason
	end
	self.pending[to] = { from = from, expiresAt = now + Config.Mog.ChallengeSeconds }
	self.outgoing[from] = to
	local times = self.sentAt[from]
	if not times then
		times = {}
		self.sentAt[from] = times
	end
	-- Keep only what the window still needs.
	local cutoff = now - Config.Mog.ChallengeWindowSeconds
	for i = #times, 1, -1 do
		if times[i] <= cutoff then
			table.remove(times, i)
		end
	end
	table.insert(times, now)
	return true
end

function MogFlow:_clear(from: number, to: number)
	self.pending[to] = nil
	self.outgoing[from] = nil
end

-- The one challenged answers `from`'s challenge. Returns "accepted",
-- "declined" or, when there is no live challenge from `from`, "None" /
-- "Expired" / "Busy" (someone started another mog first).
function MogFlow:respond(to: number, from: number, accept: boolean, now: number): string
	local p = self.pending[to]
	if not p or p.from ~= from then
		return "None"
	end
	if p.expiresAt < now then
		self:_clear(from, to)
		self.cooldownUntil[pairKey(from, to)] = now + Config.Mog.TimeoutCooldownSeconds
		return "Expired"
	end
	self:_clear(from, to)
	if not accept then
		self.cooldownUntil[pairKey(from, to)] = now + Config.Mog.DeclineCooldownSeconds
		return "declined"
	end
	if not self:begin(from, to) then
		return "Busy"
	end
	return "accepted"
end

-- The challenger takes the challenge back: no cooldown.
function MogFlow:cancel(from: number): number?
	local to = self.outgoing[from]
	if to then
		self:_clear(from, to)
	end
	return to
end

-- Challenges nobody answered in time: returns { { from, to } } and starts the
-- pair's shorter cooldown. Call it every second or so.
function MogFlow:expire(now: number): { { from: number, to: number } }
	local out = {}
	for to, p in self.pending do
		if p.expiresAt < now then
			table.insert(out, { from = p.from, to = to })
		end
	end
	for _, e in out do
		self:_clear(e.from, e.to)
		self.cooldownUntil[pairKey(e.from, e.to)] = now + Config.Mog.TimeoutCooldownSeconds
	end
	return out
end

-- Who has challenged `id` (nil if nobody), and whom `id` has challenged.
function MogFlow:incomingFrom(id: number): number?
	local p = self.pending[id]
	return if p then p.from else nil
end

function MogFlow:outgoingTo(id: number): number?
	return self.outgoing[id]
end

-- Marks two players busy without a challenge (a practice opponent, an NPC
-- regular). False if either is already in a mog.
function MogFlow:begin(a: number, b: number): boolean
	if self.busy[a] or self.busy[b] then
		return false
	end
	self.busy[a] = true
	self.busy[b] = true
	return true
end

-- A mog ended (or never started): both are free again.
function MogFlow:finish(a: number, b: number)
	self.busy[a] = nil
	self.busy[b] = nil
end

-- A player left the server: drop everything of theirs. Returns the ids whose
-- challenge was cancelled by it.
function MogFlow:clearPlayer(id: number): { number }
	local others = {}
	local out = self.outgoing[id]
	if out then
		self:_clear(id, out)
		table.insert(others, out)
	end
	local p = self.pending[id]
	if p then
		self:_clear(p.from, id)
		table.insert(others, p.from)
	end
	self.busy[id] = nil
	self.sentAt[id] = nil
	for key in self.lastCall do
		if key:sub(1, #tostring(id) + 1) == id .. ":" then
			self.lastCall[key] = nil
		end
	end
	return others
end

-- Cooldowns only matter until they pass; drop the old ones.
function MogFlow:prune(now: number)
	for key, t in self.cooldownUntil do
		if t <= now then
			self.cooldownUntil[key] = nil
		end
	end
end

-- Remote throttle: true if `id` may call `name` now (at least `gap` seconds
-- after their last allowed call).
function MogFlow:allow(id: number, name: string, gap: number, now: number): boolean
	local key = id .. ":" .. name
	local last = self.lastCall[key]
	if last and now - last < gap then
		return false
	end
	self.lastCall[key] = now
	return true
end

-- A report ends a mog that is still running, unless the reporter is losing it (security audit M3). A player who is
-- behind could otherwise report to dodge the loss and the aura take. The report is still filed and the pair is still kept
-- apart; the mog just carries on. A tie or a lead has nothing to dodge, so there the report ends the mog.
function MogFlow.reportEndsMog(reporterWins: number, reportedWins: number): boolean
	return reporterWins >= reportedWins
end

-- A report that ends a mog voids it for both players. One player cannot do that without limit (security audit M3): a
-- griefer would end every mog they join. `times` holds the times (seconds) of this reporter's earlier voids. Returns
-- whether one more is allowed at `now`, and the list without the voids older than `window`.
function MogFlow.reportVoidAllowed(times: { number }, now: number, limit: number, window: number): (boolean, { number })
	local kept = {}
	for _, at in times do
		if now - at < window then
			table.insert(kept, at)
		end
	end
	return #kept < limit, kept
end

-- Drops from `lists` (UserId to void times) every void older than `window`, and every list left empty. Returns how many lists it
-- removed. MogService calls it when a player leaves, so the table cannot grow for the life of the server (LB4 minor).
function MogFlow.pruneVoids(lists: { [number]: { number } }, now: number, window: number): number
	local removed = 0
	for userId, times in lists do
		local live = false
		for _, at in times do
			if now - at < window then
				live = true
				break
			end
		end
		if not live then
			lists[userId] = nil
			removed += 1
		end
	end
	return removed
end

-- Block lists --------------------------------------------------------------

-- Cleans a block list a client reports: numbers only, whole, positive, unique,
-- and no more than Config.Mog.MaxBlockedIds. Anything else is dropped.
function MogFlow.cleanBlocked(list: any): { [number]: boolean }
	local out = {}
	if type(list) ~= "table" then
		return out
	end
	local count, seen = 0, 0
	for _, v in list do
		seen += 1
		if seen > 4 * Config.Mog.MaxBlockedIds then
			break
		end
		if type(v) == "number" and v == v and v > 0 and v < 2 ^ 53 and v == math.floor(v) and not out[v] then
			out[v] = true
			count += 1
			if count >= Config.Mog.MaxBlockedIds then
				break
			end
		end
	end
	return out
end

-- Callouts -----------------------------------------------------------------

local Callouts = MogMoves.Callouts

-- The closing lines of a mog: who took it (nil winner: a draw), and the friendly line
-- for everyone. Nothing names the loser.
function MogFlow.endLines(matchWinner: any?, nameOf: (any) -> string): { headline: string, consolation: string }
	local headline = if matchWinner ~= nil then Callouts.MatchWon:format(nameOf(matchWinner)) else Callouts.MatchDrawn
	return { headline = headline, consolation = Callouts.Consolation }
end

return MogFlow
