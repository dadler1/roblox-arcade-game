--!nonstrict
-- Aura rules as pure maths (card aura-battles, P1). The passive tick, the daily caps, the battle awards, the take,
-- the shown number, its short format and its tier, and the regular NPCs' pools. No Instances, so Lune tests it.
-- Units: the battle ledger is whole aura (the only stakeable pool); the passive ledger is whole milli-aura, so a 0.2
-- tick loses no fraction. Aura is never an input to a battle result: nothing here takes a battle state.

local Config = require(script.Parent.Config)

local A = Config.Aura
local AuraRules = {}

local function finite(value: any): boolean
	return type(value) == "number" and value == value and math.abs(value) < math.huge
end

-- A whole number of at least 0; anything that is not a finite number is 0.
local function whole(value: any): number
	if not finite(value) then
		return 0
	end
	return math.max(0, math.floor(value))
end

local function milli(aura: number): number
	return math.floor(aura * A.Passive.StoreScale + 0.5)
end

-- The most one account can be granted in one window of every capped record at once.
function AuraRules.dailyCeiling(): number
	return A.BattleDailyCap + A.Passive.DailyCap
end

-- Daily records -------------------------------------------------------------------------------------------------

-- A record's window starts at its first grant and renews after A.WindowSeconds; a damaged record starts a fresh window. The
-- set bonus (`bonus`, whole milli-aura, only on the battle record) belongs to the same window, so it renews with it.
local function rollWindow(rec: any, now: number)
	if not finite(rec.t) or not finite(rec.earned) or rec.earned < 0 or now - rec.t >= A.WindowSeconds then
		rec.t = now
		rec.earned = 0
		rec.bonus = nil
	end
end

-- Whole aura the record's set bonus holds back from its cap: ceil(bonus / 1000), so a fraction of an aura still takes a whole
-- one out of the room left for base awards, takes and placings (they are whole). 0 on a record without a bonus.
local function reserved(rec: any): number
	return math.ceil(whole(rec.bonus) / A.Passive.StoreScale - 1e-9)
end

-- Grants up to `wanted` (whole) from a budget of `cap`, tracked in `rec` ({ t = window start, earned, bonus? }). The window
-- starts at the first grant and renews after A.WindowSeconds; a damaged record starts a fresh window. A set bonus already paid
-- in the window is reserved out of the room. Returns the amount granted.
function AuraRules.grantCapped(rec: any, now: number, wanted: number, cap: number): number
	rollWindow(rec, now)
	local amount = math.max(0, math.min(whole(wanted), whole(cap) - rec.earned - reserved(rec)))
	rec.earned += amount
	return amount
end

-- What is left in a record's window, without changing it (the set bonus paid in the window already counts as spent).
function AuraRules.remaining(rec: any, now: number, cap: number): number
	if not finite(rec.t) or not finite(rec.earned) or rec.earned < 0 or now - rec.t >= A.WindowSeconds then
		return whole(cap)
	end
	return math.max(0, whole(cap) - rec.earned - reserved(rec))
end

-- Battle aura (base, takes, tournament placings) against the battle cap.
function AuraRules.battleGrant(rec: { t: number, earned: number }, now: number, amount: number): number
	return AuraRules.grantCapped(rec, now, amount, A.BattleDailyCap)
end

-- A tournament placing (1 champion, 2 finalist, 3 semi-finalist): it counts against both the tournament sub-cap and the
-- battle cap, and pays only what both allow. Any other placing pays 0.
function AuraRules.tournamentGrant(battleRec: { t: number, earned: number }, tourneyRec: { t: number, earned: number }, now: number, placing: number): number
	local wanted = A.Placings[placing] or 0
	local room = math.min(AuraRules.remaining(battleRec, now, A.BattleDailyCap), AuraRules.remaining(tourneyRec, now, A.TournamentDailyCap))
	local amount = math.min(wanted, room)
	if amount <= 0 then
		return 0
	end
	AuraRules.grantCapped(battleRec, now, amount, A.BattleDailyCap)
	AuraRules.grantCapped(tourneyRec, now, amount, A.TournamentDailyCap)
	return amount
end

-- Passive aura against the passive cap. `milliAmount` is whole milli-aura; returns the milli-aura granted.
function AuraRules.passiveGrant(rec: { t: number, earned: number }, now: number, milliAmount: number): number
	return AuraRules.grantCapped(rec, now, milliAmount, A.Passive.DailyCap * A.Passive.StoreScale)
end

-- The passive tick --------------------------------------------------------------------------------------------------

-- The rarity of an item for a slot ("Pet", "Hat", "Back"), or nil: a missing item, or one of another kind (an Animation
-- or an Emote, or a Hat offered as the Pet), gives nothing.
function AuraRules.itemRarity(item: any, slot: string): string?
	if type(item) == "table" and item.kind == slot and type(item.rarity) == "string" then
		return item.rarity
	end
	return nil
end

-- The aura a minute a pet earns while worn, by rarity: its tick (Config.Aura.Passive.Pet) times the ticks in a minute. The Pet Book
-- shows it on an owned card (0.8, 1.0, 1.2, 1.4). An unknown rarity is 0.
function AuraRules.petRate(rarity: string?): number
	local tick = if type(rarity) == "string" then A.Passive.Pet[rarity] else nil
	if not finite(tick) then
		return 0
	end
	return tick * 60 / A.Passive.TickSeconds
end

-- The collection part of a tick (R-0067, option B) in whole milli-aura: Collection[rarity] for each owned pet that is NOT worn
-- (the caller leaves the worn one out), at most CollectionMax in all. `rarities` is a list of rarity names; a nil list, a
-- non-string or an unknown rarity adds nothing.
function AuraRules.collectionMilli(rarities: { any }?): number
	if type(rarities) ~= "table" then
		return 0
	end
	local total = 0
	for _, rarity in rarities do
		if type(rarity) == "string" and finite(A.Passive.Collection[rarity]) then
			total += milli(A.Passive.Collection[rarity])
		end
	end
	return math.min(total, milli(A.Passive.CollectionMax))
end

-- One tick in whole milli-aura: the base, the worn pet (any rarity), the worn Hat and the worn Back (one each), and the capped
-- collection bonus of the other owned pets (`otherPets`, their rarities; see collectionMilli). A nil or unknown rarity adds nothing.
function AuraRules.tickMilli(petRarity: string?, hatRarity: string?, backRarity: string?, otherPets: { any }?): number
	local total = milli(A.Passive.Base) + AuraRules.collectionMilli(otherPets)
	if type(petRarity) == "string" and A.Passive.Pet[petRarity] then
		total += milli(A.Passive.Pet[petRarity])
	end
	if type(hatRarity) == "string" and A.Passive.Gear[hatRarity] then
		total += milli(A.Passive.Gear[hatRarity])
	end
	if type(backRarity) == "string" and A.Passive.Gear[backRarity] then
		total += milli(A.Passive.Gear[backRarity])
	end
	return total
end

-- The same tick in aura (0.2 with nothing worn).
function AuraRules.tickValue(petRarity: string?, hatRarity: string?, backRarity: string?, otherPets: { any }?): number
	return AuraRules.tickMilli(petRarity, hatRarity, backRarity, otherPets) / A.Passive.StoreScale
end

-- Battle awards and the take ---------------------------------------------------------------------------------------

-- Base aura for a finished casual battle. `outcome` is "win", "draw" or "loss" (anything else, such as a leaver before the
-- reveal, pays 0). `repeatCount` is how many finished battles against this opponent the window already holds.
function AuraRules.battleAward(outcome: string, repeatCount: number): number
	local base
	if outcome == "win" then
		base = A.WinBase
	elseif outcome == "draw" then
		base = A.DrawBase
	elseif outcome == "loss" then
		base = A.LossBase
	else
		return 0
	end
	local factor = A.RepeatFactors[whole(repeatCount) + 1] or 0
	return math.floor(base * factor + 1e-9)
end

-- The set bonus (R-0043, Daniel D2 = A): a complete worn set adds SetBonus of the battle's base award, in whole milli-aura, to
-- the PASSIVE ledger. `base` is the award after the repeat factor (0 stays 0). It never reads a rarity, an outcome or a battle
-- state, so a Legendary outfit and a Common set pay the same.
function AuraRules.setBonusMilli(base: number, wornSetComplete: boolean?): number
	if wornSetComplete ~= true or not finite(base) or base <= 0 or not (Config.AuraClash.SetBonus > 0) then
		return 0
	end
	return math.floor(base * Config.AuraClash.SetBonus * A.Passive.StoreScale + 1e-9)
end

-- Pays a set bonus (`wantedMilli`, whole milli-aura) against the battle cap in EXACT milli-aura (economy finding B1): the
-- window's room is cap x 1000 - earned x 1000 - bonus already paid, so a 0.5 or 0.75 bonus is never rounded down to a free 0.
-- Counts on `rec` (the battle record), never on the passive record. Returns the milli-aura granted.
function AuraRules.setBonusGrant(rec: any, now: number, wantedMilli: number): number
	rollWindow(rec, now)
	local scale = A.Passive.StoreScale
	local room = math.max(0, whole(A.BattleDailyCap) * scale - rec.earned * scale - whole(rec.bonus))
	local amount = math.min(whole(wantedMilli), room)
	rec.bonus = whole(rec.bonus) + amount
	return amount
end

-- The perfect-window perk (presentation only, D1 = A): how far the shown Perfect window widens for the worn Hat, Back and Pet,
-- PerkCap x mean rank / 3 (an empty slot counts as Common). 0 while PerksLive is false; never above PerkCap. Nothing that
-- scores a round may call this (Perk.ScoresOutcome = false).
function AuraRules.perfectWiden(hatRarity: string?, backRarity: string?, petRarity: string?): number
	local perk = Config.AuraClash.Perk
	if perk.PerksLive ~= true then
		return 0
	end
	local total = 0
	for _, rarity in { hatRarity, backRarity, petRarity } do
		local rank = if type(rarity) == "string" then perk.RarityRank[rarity] else nil
		total += if finite(rank) then math.clamp(rank, 0, 3) else 0
	end
	return math.clamp(perk.PerkCap * (total / 3) / 3, 0, perk.PerkCap)
end

-- The least a take can leave a loser: max(FloorMin, half of the best battle aura ever).
function AuraRules.floorOf(loserBest: number): number
	return math.max(A.FloorMin, math.floor(whole(loserBest) * A.FloorShareOfBest + 1e-9))
end

-- What a casual win moves from the loser's BATTLE ledger to the winner. `mode` is "casualWin" (or nil); a draw, a loss,
-- a no-contest and a tournament match pass anything else and move 0. Passive aura is not an input at all.
function AuraRules.takeAmount(
	loserBattleAura: number,
	loserBest: number,
	victimTakesInWindow: number,
	pairTookToday: any,
	winnerRemainingCap: number,
	mode: string?
): number
	if mode ~= nil and mode ~= "casualWin" then
		return 0
	end
	local loser = whole(loserBattleAura)
	if loser < A.TakeMinLoserAura then
		return 0
	end
	if whole(victimTakesInWindow) >= A.LoserTakesPerDay then
		return 0
	end
	if pairTookToday == true or (type(pairTookToday) == "number" and pairTookToday >= A.PairTakesPerDay) then
		return 0
	end
	local amount = math.min(math.floor(loser * A.TakePercent + 1e-9), A.TakeMax)
	amount = math.min(amount, loser - AuraRules.floorOf(loserBest))
	amount = math.min(amount, whole(winnerRemainingCap))
	return math.max(0, amount)
end

-- The best ever only rises.
function AuraRules.bestOf(best: number, ...: number): number
	local top = whole(best)
	for _, value in { ... } do
		top = math.max(top, whole(value))
	end
	return top
end

-- The shown number and how it looks ---------------------------------------------------------------------------------

-- Shown aura: the battle ledger (whole aura) plus the passive ledger (whole milli-aura), as a whole number.
function AuraRules.shownAura(battleLedger: number, passiveLedgerMilli: number): number
	return whole(battleLedger) + math.floor(whole(passiveLedgerMilli) / A.Passive.StoreScale)
end

-- 999, 1.2K, 12K, 1.2M. It rounds down, so the plate never shows more than the player has, and a trailing .0 is dropped.
function AuraRules.format(n: number): string
	local value = whole(n)
	local step
	for _, candidate in A.Format do
		if value >= candidate.at then
			step = candidate
		end
	end
	if step == nil then
		return string.format("%d", value)
	end
	if value < step.at * 10 then
		local tenths = (value * 10) // step.at
		if tenths % 10 == 0 then
			return string.format("%d%s", tenths // 10, step.suffix)
		end
		return string.format("%d.%d%s", tenths // 10, tenths % 10, step.suffix)
	end
	return string.format("%d%s", value // step.at, step.suffix)
end

-- The stake line a challenge card shows before it is sent or accepted (policy PA-2.1): what a win can move, in one sentence.
-- nil while the take is off (the kill switch TakePercent = 0, or TakeLive false). The server and the client read this one function.
function AuraRules.stakeLine(): string?
	if not (A.TakePercent > 0 and A.TakeLive == true) then
		return nil
	end
	return string.format(A.StakeLine, math.floor(A.TakePercent * 100 + 0.5), A.TakeMax)
end

-- The second line under the Rematch pedestal (policy PA-2.4). `takes` is the server's answer (the `rematchTake` message):
-- true when a rematch could still move aura, false when it cannot. nil (no answer, or the take is off) shows nothing.
function AuraRules.rematchHint(takes: boolean?): string?
	if type(takes) ~= "boolean" or AuraRules.stakeLine() == nil then
		return nil
	end
	return if takes then A.RematchTakeHint else A.RematchNoTakeHint
end

-- The plate tier for a shown number: its index (1 Mist to 5 Magenta, also the flame size) and its name.
function AuraRules.tierFor(shown: number): (number, string)
	local value = whole(shown)
	local index = 1
	for i, tier in A.Tiers do
		if value >= tier.min then
			index = i
		end
	end
	return index, A.Tiers[index].name
end

-- Regular NPC pools -------------------------------------------------------------------------------------------------

-- A new pool: a size picked from `roll` (0 up to but not including 1), full now. { aura, max, t }
function AuraRules.npcPoolNew(roll: number, now: number)
	local R = A.Regulars
	local r = finite(roll) and math.clamp(roll, 0, 0.999999) or 0
	local size = R.PoolMin + math.floor(r * (R.PoolMax - R.PoolMin + 1))
	return { aura = size, max = size, t = now }
end

-- Refills a pool by RefillAmount per whole RefillSeconds since its last refill, up to its size. A full pool restarts its
-- clock. Changes `pool`; returns the amount added.
function AuraRules.npcRefill(pool: { aura: number, max: number, t: number }, now: number): number
	local R = A.Regulars
	if pool.aura >= pool.max then
		pool.aura = pool.max
		pool.t = now
		return 0
	end
	local intervals = math.floor((now - pool.t) / R.RefillSeconds)
	if intervals <= 0 then
		return 0
	end
	local added = math.min(intervals * R.RefillAmount, pool.max - pool.aura)
	pool.aura += added
	pool.t = if pool.aura >= pool.max then now else pool.t + intervals * R.RefillSeconds
	return added
end

-- What a player takes from a regular's pool on a win: the same 10% (at most TakeMax) as a player take, never leaving the
-- pool under Regulars.Floor, at most TakesPerDay a window per player, never more than the winner's remaining battle cap.
-- Refills first, deducts the amount from the pool and returns it. A regular never takes.
function AuraRules.npcPoolTake(pool: { aura: number, max: number, t: number }, now: number, playerTakesToday: number, winnerRemainingCap: number): number
	local R = A.Regulars
	AuraRules.npcRefill(pool, now)
	if whole(playerTakesToday) >= R.TakesPerDay then
		return 0
	end
	local amount = math.min(math.floor(pool.aura * A.TakePercent + 1e-9), A.TakeMax)
	amount = math.min(amount, pool.aura - R.Floor)
	amount = math.min(amount, whole(winnerRemainingCap))
	amount = math.max(0, amount)
	pool.aura -= amount
	return amount
end

return AuraRules
