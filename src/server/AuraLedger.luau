--!nonstrict
-- The aura ledgers on a profile (card aura-battles, P2): the only code that changes `flex` (the battle ledger),
-- `auraPassive` (the passive milli ledger) and their records. Pure on profile tables, so Lune tests it without players;
-- AuraService does the players, the clock, the attributes and the messages. The maths is AuraRules.
--
-- Rules kept here (docs/review-policy-aura.md, gates G1 to G6):
--  * Aura moves between players in exactly one place, `take`: from the loser's BATTLE ledger to the winner's, never more
--    than the winner's remaining battle cap, so what one loses the other gains. The passive ledger is never read by it.
--  * `Config.Aura.TakePercent = 0` is the kill switch: no take of any kind (players or regulars); the base awards, caps
--    and titles go on working.
--  * Nothing here sells aura or touches tickets, and no function takes a battle state: aura never decides a result.
--  * The set bonus (R-0043 P5, Daniel D2 = A) goes to the PASSIVE ledger, so it is never taken, never on the hall of fame (that
--    ranks `auraBestBattle`) and never the floor; it counts on the battle daily cap in exact milli-aura (`flexToday.bonus`,
--    AuraRules.setBonusGrant), and is paid last in a battle (base, take, then bonus). A forfeit pays no bonus to either side.

local Shared = game.ReplicatedStorage.Shared
local AuraRules = require(Shared.AuraRules)
local Config = require(Shared.Config)

local A = Config.Aura

local AuraLedger = {}

export type Profile = any

-- The key of the per-opponent record for a regular NPC's takes: one bucket for all regulars (a player takes at most
-- Regulars.TakesPerDay a window from them together, rejoins included).
AuraLedger.NPC_KEY = "npc"

-- Shown aura: the battle ledger plus the passive ledger, as a whole number.
function AuraLedger.shown(p: Profile): number
	return AuraRules.shownAura(p.flex, p.auraPassive)
end

-- Raises the two bests to what the ledgers hold now. They never fall.
function AuraLedger.noteBest(p: Profile)
	p.auraBestBattle = AuraRules.bestOf(p.auraBestBattle, p.flex)
	p.auraBest = AuraRules.bestOf(p.auraBest, AuraLedger.shown(p), p.auraBestBattle)
end

-- Is a take between players on? Off with the kill switch (TakePercent = 0) and until the client shows the stake line.
local function takeOn(): boolean
	return A.TakePercent > 0 and A.TakeLive == true
end

-- The stake line shown before a challenge is sent or accepted (policy PA-2.1); nil while the take is off.
function AuraLedger.stakeText(): string?
	if not takeOn() then
		return nil
	end
	return AuraRules.stakeLine()
end

-- Per-opponent records ---------------------------------------------------------------------------------------------

local function expired(rec: any, now: number): boolean
	return type(rec) ~= "table" or type(rec.t) ~= "number" or now - rec.t >= A.WindowSeconds
end

-- Drops expired records, then the oldest ones while there are more than MaxPairRecords. Records that hold a take (and the
-- regulars' bucket) go last, so a long list of opponents does not make the game forget who a winner already took from.
local function trim(p: Profile, now: number)
	local count = 0
	for key, rec in p.auraPairs do
		if expired(rec, now) then
			p.auraPairs[key] = nil
		else
			count += 1
		end
	end
	while count > A.MaxPairRecords do
		local oldestKey, oldestT, oldestKept = nil, math.huge, true
		for key, rec in p.auraPairs do
			local kept = rec.took > 0 or key == AuraLedger.NPC_KEY
			if (oldestKept and not kept) or (kept == oldestKept and (rec.t < oldestT or (rec.t == oldestT and key < oldestKey))) then
				oldestKey, oldestT, oldestKept = key, rec.t, kept
			end
		end
		p.auraPairs[oldestKey] = nil
		count -= 1
	end
end

-- The live record for an opponent (a fresh one when the old window ran out), created when it is missing.
local function pairRecord(p: Profile, key: string, now: number)
	local rec = p.auraPairs[key]
	if expired(rec, now) then
		rec = { t = now, n = 0, took = 0 }
		p.auraPairs[key] = rec
		trim(p, now)
	end
	return rec
end

-- Battles finished and takes made against this opponent in the current window (0, 0 when none), without changing anything.
function AuraLedger.pairView(p: Profile, key: string, now: number): (number, number)
	local rec = p.auraPairs[key]
	if expired(rec, now) then
		return 0, 0
	end
	return rec.n, rec.took
end

-- How many times this player has had aura taken in the current window.
function AuraLedger.lostCount(p: Profile, now: number): number
	if expired(p.auraLost, now) then
		return 0
	end
	return p.auraLost.n
end

-- What is left of the battle cap, the tournament sub-cap and the passive cap (milli-aura) in the current windows.
function AuraLedger.battleRoom(p: Profile, now: number): number
	return AuraRules.remaining(p.flexToday, now, A.BattleDailyCap)
end

-- Awards -------------------------------------------------------------------------------------------------------------

-- The base aura for a finished battle against `key` ("win", "draw" or "loss"), against the battle cap. Counts the battle
-- for the repeat factor. Returns what was granted and the award it was clipped from (the set bonus is a share of the award).
function AuraLedger.finishBattle(p: Profile, key: string, outcome: string, now: number): (number, number)
	local rec = pairRecord(p, key, now)
	local base = AuraRules.battleAward(outcome, rec.n)
	rec.n += 1
	local granted = AuraRules.battleGrant(p.flexToday, now, base)
	p.flex += granted
	AuraLedger.noteBest(p)
	return granted, base
end

-- The set bonus for a battle whose base award was `award` (after the repeat factor), when a complete set is worn: a share of
-- it in milli-aura into the passive ledger, charged to the battle cap in exact milli-aura. Returns the milli-aura granted.
function AuraLedger.setBonus(p: Profile, award: number, setWorn: boolean?, now: number): number
	local wanted = AuraRules.setBonusMilli(award, setWorn)
	if wanted <= 0 then
		return 0
	end
	local granted = AuraRules.setBonusGrant(p.flexToday, now, wanted)
	p.auraPassive += granted
	AuraLedger.noteBest(p)
	return granted
end

-- A tournament placing (1 champion, 2 finalist, 3 semi-finalist) against the tournament sub-cap and the battle cap.
function AuraLedger.placing(p: Profile, placing: number, now: number): number
	local granted = AuraRules.tournamentGrant(p.flexToday, p.auraTourneyToday, now, placing)
	p.flex += granted
	AuraLedger.noteBest(p)
	return granted
end

-- One passive tick (`milli` whole milli-aura) against the passive cap. Returns the milli-aura granted.
function AuraLedger.passive(p: Profile, milli: number, now: number): number
	local granted = AuraRules.passiveGrant(p.auraPassiveToday, now, milli)
	p.auraPassive += granted
	AuraLedger.noteBest(p)
	return granted
end

-- The take ----------------------------------------------------------------------------------------------------------

-- A casual win moves aura from the loser's battle ledger to the winner's. The winner's base must already be granted (so the
-- most one battle moves is the base plus the take, 60). Returns the amount moved (0 when the kill switch is on, the loser
-- is under the minimum, the floor, the per-victim limit, the per-pair limit or the winner's cap says so).
function AuraLedger.take(winner: Profile, loser: Profile, loserKey: string, now: number): number
	if not takeOn() then
		return 0
	end
	local _, pairTook = AuraLedger.pairView(winner, loserKey, now)
	local amount =
		AuraRules.takeAmount(loser.flex, loser.auraBestBattle, AuraLedger.lostCount(loser, now), pairTook, AuraLedger.battleRoom(winner, now), "casualWin")
	if amount <= 0 then
		return 0
	end
	-- The winner's grant cannot be smaller than `amount` (it was clipped to the room), but a grant that is would only move less.
	local granted = AuraRules.battleGrant(winner.flexToday, now, amount)
	loser.flex -= granted
	winner.flex += granted
	if expired(loser.auraLost, now) then
		loser.auraLost = { t = now, n = 0 }
	end
	loser.auraLost.n += 1
	pairRecord(winner, loserKey, now).took += 1
	AuraLedger.noteBest(winner)
	return granted
end

-- Could a rematch between these two still move aura? Read from the ledgers as they stand now (after the battle just settled),
-- in BOTH directions: the first battle's loser may win the rematch and take from the other, so "no take today" is true only
-- when neither direction can. Each direction is the take rule with the winner's room reduced by the rematch's own win base
-- (the base is paid first). `canTake` is the caller's verdict on friends, blocks and Battles off. Changes nothing.
function AuraLedger.rematchTakes(a: Profile, b: Profile, aId: number, bId: number, canTake: boolean, now: number): boolean
	if not takeOn() or not canTake or a == nil or b == nil then
		return false
	end
	local function direction(winner: Profile, loser: Profile, loserKey: string): boolean
		local repeats, pairTook = AuraLedger.pairView(winner, loserKey, now)
		local room = math.max(0, AuraLedger.battleRoom(winner, now) - AuraRules.battleAward("win", repeats))
		return AuraRules.takeAmount(loser.flex, loser.auraBestBattle, AuraLedger.lostCount(loser, now), pairTook, room, "casualWin") > 0
	end
	return direction(a, b, tostring(bId)) or direction(b, a, tostring(aId))
end

-- A finished casual battle between two players. `winnerId` is nil for a draw. `canTake` is the caller's verdict on every
-- server check (friends, blocks, Battles off, cool-down, rate limit); a draw never takes. A leaver (`leaverId`) is paid no
-- base. The winner's base comes first (it counts against the battle cap the take must fit in), then the take from the
-- loser's ledger as it stood before the battle, then the loser's base, then (last) each player's set bonus when `aSet` or `bSet`
-- (a complete worn set) is true and nobody left. Returns { aBase, bBase, taken, aBonus, bBonus } (bonuses in milli-aura).
function AuraLedger.settleBattle(
	a: Profile?,
	b: Profile?,
	aId: number,
	bId: number,
	winnerId: number?,
	canTake: boolean,
	leaverId: number?,
	now: number,
	aSet: boolean?,
	bSet: boolean?
)
	local result = { aBase = 0, bBase = 0, taken = 0, aBonus = 0, bBonus = 0 }
	local aKey, bKey = tostring(aId), tostring(bId)
	local aAward, bAward = 0, 0
	local function pay(profile: Profile?, id: number, otherKey: string, outcome: string): number
		if profile and leaverId ~= id then
			local granted, award = AuraLedger.finishBattle(profile, otherKey, outcome, now)
			if id == aId then
				aAward = award
			else
				bAward = award
			end
			return granted
		end
		return 0
	end
	local function bonuses()
		if leaverId == nil then
			if a then
				result.aBonus = AuraLedger.setBonus(a, aAward, aSet, now)
			end
			if b then
				result.bBonus = AuraLedger.setBonus(b, bAward, bSet, now)
			end
		end
	end
	if winnerId == nil then
		result.aBase = pay(a, aId, bKey, "draw")
		result.bBase = pay(b, bId, aKey, "draw")
		bonuses()
		return result
	end
	local aWon = winnerId == aId
	if aWon then
		result.aBase = pay(a, aId, bKey, "win")
	else
		result.bBase = pay(b, bId, aKey, "win")
	end
	-- A winner who left (the last reveal was already decided) is paid no base and takes nothing either.
	if canTake and a and b and leaverId ~= winnerId then
		if aWon then
			result.taken = AuraLedger.take(a, b, bKey, now)
		else
			result.taken = AuraLedger.take(b, a, aKey, now)
		end
	end
	if aWon then
		result.bBase = pay(b, bId, aKey, "loss")
	else
		result.aBase = pay(a, aId, bKey, "loss")
	end
	bonuses()
	return result
end

-- A finished battle against a regular NPC. `outcome` is "win", "draw" or "loss" for the player. A win also takes from the
-- regular's server-only pool (never from a player, and a regular never takes). A complete worn set (`setWorn`) adds its bonus
-- last, after the take. Returns { base, taken, bonus } (bonus in milli-aura).
function AuraLedger.settleVsRegular(p: Profile, regularId: number, outcome: string, pool: any?, now: number, setWorn: boolean?)
	local base, award = AuraLedger.finishBattle(p, tostring(regularId), outcome, now)
	local result = { base = base, taken = 0, bonus = 0 }
	if outcome == "win" and pool and A.TakePercent > 0 then
		local _, tookToday = AuraLedger.pairView(p, AuraLedger.NPC_KEY, now)
		local amount = AuraRules.npcPoolTake(pool, now, tookToday, AuraLedger.battleRoom(p, now))
		if amount > 0 then
			local granted = AuraRules.battleGrant(p.flexToday, now, amount)
			p.flex += granted
			pairRecord(p, AuraLedger.NPC_KEY, now).took += 1
			AuraLedger.noteBest(p)
			result.taken = granted
		end
	end
	result.bonus = AuraLedger.setBonus(p, award, setWorn, now)
	return result
end

-- The passive tick's clock: a player whose tick is due at `due` is paid ONE tick when `clock` has reached it, and the next is
-- due one interval after `due`; if that is already past (the loop stalled), it is due one interval from now. A stall never
-- repays the ticks it missed. Returns whether to pay now, and the next due time.
function AuraLedger.nextDue(due: number, clock: number, interval: number): (boolean, number)
	if clock < due then
		return false, due
	end
	local nextAt = due + interval
	if nextAt <= clock then
		nextAt = clock + interval
	end
	return true, nextAt
end

return AuraLedger
