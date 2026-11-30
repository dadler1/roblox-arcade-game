--!nonstrict
-- Aura on the server (card aura-battles, P2; docs/review-policy-aura.md gates G1 to G6). The ledgers and their rules are
-- AuraLedger and AuraRules (pure); this wires them to players:
--  * the passive tick: every Passive.TickSeconds of server time each player earns the base plus the worn pet, Hat and Back
--    by rarity, against the daily passive cap; a missed tick is never paid later; nothing from a client is read;
--  * the shown number: the server-only Player attribute `Aura` (battle + passive, whole; nil while the player hides it);
--    nothing on a client ever writes it, and no remote takes an aura amount;
--  * a finished casual battle: the base award and, between friends only, the bounded take (MogService passes its own
--    friend, block and Battles-off verdict; draws, no-contests, early leavers and tournaments never take);
--  * tournament placings through the same battle ledger, inside the tournament sub-cap;
--  * the regulars' server-only pools (never shown, never taking);
--  * the set bonus (R-0043 P5): a complete worn set (one Hat, Back and Pet of one CosmeticSets set) adds a share of a casual
--    battle's base to the passive ledger, counted on the battle cap in exact milli-aura (AuraLedger.setBonus).
-- Aura is not a currency: nothing here calls DataService.addTickets, and aura never changes a battle result.

local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local AuraRules = require(Shared.AuraRules)
local AuraTitles = require(Shared.AuraTitles)
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local CosmeticSets = require(Shared.CosmeticSets)
local Net = require(Shared.Net)
local Analytics = require(script.Parent.Analytics)
local AuraLedger = require(script.Parent.AuraLedger)
local DataService = require(script.Parent.DataService)

local A = Config.Aura
local AuraService = {}

local PLACINGS = { champion = 1, finalist = 2, semi = 3 }
local RECENT_TAKES = 50

local nextTickAt: { [Player]: number } = {} -- os.clock() of each player's next passive tick
local capReported: { [Player]: number } = {} -- the passive window start whose cap-reached event was logged
local pools: { [number]: any } = {} -- regular id -> its pool (server memory only, never shown)
local recentTakes: { { winner: number, loser: number, amount: number, limited: boolean, at: number } } = {}
local rng = Random.new()

-- The attribute ----------------------------------------------------------------------------------------------------

-- The number other players see for this player, or nil while Hide aura is on (or the profile has not loaded).
function AuraService.shownTo(player: Player): number?
	local p = DataService.get(player)
	if not p or p.auraHidden then
		return nil
	end
	return AuraLedger.shown(p)
end

-- Writes the server-only attribute from the profile. Clients cannot write it; a stray value is overwritten here.
local function publish(player: Player)
	local value = AuraService.shownTo(player)
	if player:GetAttribute("Aura") ~= value then
		player:SetAttribute("Aura", value)
	end
	-- Beside the number, two more public facts for the plate (nil while the number is hidden): the title rung reached (keyed to the
	-- best aura ever) and whether Battles off is on (a shield: nobody can challenge this player).
	local p = DataService.get(player)
	local rung = if value ~= nil and p then AuraTitles.forBest(p.auraBest) else nil
	local rungIndex = if value == nil or not p then nil elseif rung then rung.index else AuraTitles.Starter.index -- 0 below the first rung
	if player:GetAttribute("AuraRung") ~= rungIndex then
		player:SetAttribute("AuraRung", rungIndex)
	end
	-- R-0067 AC9: no shield while battles are hidden (R-0066): nobody can challenge anyone, so a shield would mean nothing.
	local shield = if value ~= nil and p and p.duelsOff == true and Config.AuraBattles.Live == true then true else nil
	if player:GetAttribute("AuraShield") ~= shield then
		player:SetAttribute("AuraShield", shield)
	end
end

function AuraService.publish(player: Player)
	publish(player)
end

-- The player's own number, hidden or not (the HUD chip and the "total" in a toast).
function AuraService.ownTotal(player: Player): number
	local p = DataService.get(player)
	return if p then AuraLedger.shown(p) else 0
end

-- What the owner's own HUD needs besides the number: the best aura ever (the title bar) and whether nothing more can be earned
-- today (the passive daily maximum, which makes the chip rest).
function AuraService.ownView(player: Player): { shown: number, best: number, rest: boolean }
	local p = DataService.get(player)
	if not p then
		return { shown = 0, best = 0, rest = false }
	end
	local now = os.time()
	local rest = AuraRules.remaining(p.auraPassiveToday, now, A.Passive.DailyCap * A.Passive.StoreScale) <= 0
	return { shown = AuraLedger.shown(p), best = p.auraBest, rest = rest }
end

-- The stake line a challenge shows before it is sent or accepted; nil while the take is switched off.
function AuraService.stakeText(): string?
	return AuraLedger.stakeText()
end

-- Settings ---------------------------------------------------------------------------------------------------------

-- Hide aura: no number is published. Turning it on also takes the player off the hall of fame.
function AuraService.setHidden(player: Player, hidden: boolean)
	local p = DataService.get(player)
	if not p then
		return
	end
	p.auraHidden = hidden == true
	if p.auraHidden then
		p.auraBoardOptIn = false
	end
	publish(player)
end

-- The hall of fame opt-in (default off; refused while hidden). The board itself is a later phase.
function AuraService.setBoardOptIn(player: Player, optIn: boolean)
	local p = DataService.get(player)
	if not p then
		return
	end
	p.auraBoardOptIn = optIn == true and not p.auraHidden
end

-- The passive tick -------------------------------------------------------------------------------------------------

local function rarityOf(p: any, slot: string): string?
	local id = p.equipped[slot]
	if type(id) ~= "string" or p.inventory[id] ~= true then
		return nil
	end
	return AuraRules.itemRarity(Catalog.get(id), slot)
end

-- Is a complete themed set worn now (one OWNED Hat, Back and Pet of the same set)? Read from the profile on the server only.
function AuraService.wornSet(p: any): any?
	local ids = {}
	for _, slot in { "Hat", "Back", "Pet" } do
		local id = p.equipped[slot]
		if type(id) ~= "string" or p.inventory[id] ~= true then
			return nil
		end
		local item = Catalog.get(id)
		if item == nil or item.kind ~= slot then
			return nil
		end
		ids[slot] = id
	end
	return CosmeticSets.completeFor(ids.Hat, ids.Back, ids.Pet)
end

-- Does a battle that finishes now earn the set bonus for this profile? Yes when a complete set is worn (the disclosure is the
-- client's, P6).
local function setBonusFor(p: any): boolean
	return AuraService.wornSet(p) ~= nil
end

-- The rarities of the OWNED pets the player does not wear (the collection bonus, R-0067). The worn pet counts once, as the worn
-- pet; ids the Catalog does not know and items of other kinds count for nothing. Read from the saved profile only.
function AuraService.otherPets(p: any): { string }
	local worn = p.equipped.Pet
	local out = {}
	for id, owned in p.inventory do
		if owned == true and id ~= worn then
			local rarity = AuraRules.itemRarity(Catalog.get(id), "Pet")
			if rarity then
				table.insert(out, rarity)
			end
		end
	end
	return out
end

-- One tick in milli-aura for what the profile has on now, plus the capped collection bonus of the other owned pets.
function AuraService.tickFor(p: any): number
	return AuraRules.tickMilli(rarityOf(p, "Pet"), rarityOf(p, "Hat"), rarityOf(p, "Back"), AuraService.otherPets(p))
end

local function tick(player: Player)
	local p = DataService.get(player)
	if not p then
		return
	end
	local now = os.time()
	local before = AuraLedger.shown(p)
	local granted = AuraLedger.passive(p, AuraService.tickFor(p), now)
	if granted > 0 or player:GetAttribute("Aura") ~= AuraService.shownTo(player) then
		publish(player)
	end
	if granted > 0 then
		-- The owner's HUD follows quietly: the whole aura this tick added (often 0), the new total and best, and whether the
		-- passive maximum is now reached. No sound and no toast comes from this message (the chip pulses at most once a minute).
		local view = AuraService.ownView(player)
		local maxed = view.rest and capReported[player] ~= p.auraPassiveToday.t
		Net.event("MogState")
			:FireClient(
				player,
				{ kind = "auraTick", gained = view.shown - before, shown = view.shown, best = view.best, rest = view.rest, maxed = maxed or nil }
			)
	end
	-- Telemetry for the macro check (PA-3.10): the day the cap was reached, and whether any battle was played in it.
	if p.auraPassiveToday.earned >= A.Passive.DailyCap * A.Passive.StoreScale and capReported[player] ~= p.auraPassiveToday.t then
		capReported[player] = p.auraPassiveToday.t
		local battles = AuraRules.remaining(p.flexToday, now, A.BattleDailyCap) < A.BattleDailyCap
		Analytics.custom(player, "AuraPassiveDay", A.Passive.DailyCap, "capReached", if battles then "battles" else "noBattles", Analytics.bucket(player))
	end
end

local function track(player: Player)
	task.spawn(function()
		local p = DataService.waitFor(player)
		if not p or not player.Parent then
			return
		end
		nextTickAt[player] = os.clock() + A.Passive.TickSeconds
		publish(player)
	end)
end

local function runTicks()
	while true do
		task.wait(1)
		local clock = os.clock()
		for player, due in nextTickAt do
			-- One tick per interval: a late one is not made up (AuraLedger.nextDue).
			local pay, nextAt = AuraLedger.nextDue(due, clock, A.Passive.TickSeconds)
			if pay then
				if player.Parent then
					local ok, err = pcall(tick, player)
					if not ok then
						warn("[AuraService] passive tick failed:", err)
					end
				end
				nextTickAt[player] = nextAt
			end
		end
	end
end

-- Battles ------------------------------------------------------------------------------------------------------------

local function remember(winner: number, loser: number, amount: number, limited: boolean)
	table.insert(recentTakes, { winner = winner, loser = loser, amount = amount, limited = limited, at = os.time() })
	while #recentTakes > RECENT_TAKES do
		table.remove(recentTakes, 1)
	end
end

-- The last takes with both user ids, oldest first (policy PA-2.10: for the developer's eyes, never shown in game).
function AuraService.recentTakes()
	return table.clone(recentTakes)
end

local function tellPlayer(player: Player, payload: any)
	if player.Parent then
		Net.event("MogState"):FireClient(player, payload)
	end
end

-- A finished casual battle between two real players. `winnerId` is nil for a draw. `canTake` is MogService's verdict that
-- they are friends, not blocked and neither has Battles off; `leaverId` left after the first reveal (paid no base). The
-- caller has already ruled out a no-contest, a tournament and a leaver before the first reveal. No yield in here.
function AuraService.settlePlayers(a: Player, b: Player, winnerId: number?, canTake: boolean, leaverId: number?)
	local pa, pb = DataService.get(a), DataService.get(b)
	local now = os.time()
	-- A take also needs both profiles to be kept: a temporary profile is never saved, so a take involving one would mint or
	-- destroy aura on one side only.
	local keeps = pa ~= nil
		and pb ~= nil
		and DataService.canSave(a)
		and DataService.canSave(b)
		and not DataService.isLeaving(a)
		and not DataService.isLeaving(b)
	local roomA = if pa then AuraLedger.battleRoom(pa, now) else 0
	local roomB = if pb then AuraLedger.battleRoom(pb, now) else 0
	local setA = pa ~= nil and setBonusFor(pa)
	local setB = pb ~= nil and setBonusFor(pb)
	local result = AuraLedger.settleBattle(pa, pb, a.UserId, b.UserId, winnerId, canTake and keeps, leaverId, now, setA, setB)
	if result.taken > 0 then
		local aWon = winnerId == a.UserId
		local winner, loser = if aWon then a else b, if aWon then b else a
		local loserP = if aWon then pb else pa
		-- "Limited": the take was clipped by the floor or the winner's cap (the ledger before the battle, less nothing).
		local before = loserP.flex + result.taken - (if aWon then result.bBase else result.aBase)
		local limited = result.taken < math.min(math.floor(before * A.TakePercent + 1e-9), A.TakeMax)
		remember(winner.UserId, loser.UserId, result.taken, limited)
		Analytics.custom(winner, "AuraTake", result.taken, if limited then "limited" else "full", "player", Analytics.bucket(winner))
	end
	for _, entry in { { a, pa, result.aBase, roomA, result.aBonus }, { b, pb, result.bBase, roomB, result.bBonus } } do
		local player, profile, base, roomBefore, bonus = entry[1], entry[2], entry[3], entry[4], entry[5]
		if profile then
			local won = winnerId == player.UserId
			publish(player)
			-- Each player hears only their own part: what they gained, and (the winner) what they took; the loser's message
			-- says what they kept, never a loss (policy PA-1.5).
			tellPlayer(player, {
				kind = "aura",
				outcome = if winnerId == nil then "draw" elseif won then "win" else "loss",
				gained = base,
				setBonus = if bonus > 0 then bonus / A.Passive.StoreScale else nil, -- aura, passive ledger; nil when none
				took = if won then result.taken else nil,
				kept = if winnerId ~= nil and not won and result.taken > 0 then profile.flex else nil,
				shown = AuraLedger.shown(profile),
				best = profile.auraBest,
				maxed = if roomBefore > 0 and AuraLedger.battleRoom(profile, now) <= 0 then true else nil, -- THIS battle reached the daily maximum
			})
		end
	end
end

-- Policy PA-2.4: may the rematch these two are voting on still move aura? Call it after settlePlayers (the ledgers then hold the
-- battle just played). nil while the take is off (nothing to say), false when neither player could take from the other, true
-- otherwise. `canTake` is MogService's verdict on friends, blocks and Battles off, as for the battle itself.
function AuraService.rematchTakes(a: Player, b: Player, canTake: boolean): boolean?
	if AuraLedger.stakeText() == nil then
		return nil
	end
	local pa, pb = DataService.get(a), DataService.get(b)
	local keeps = pa ~= nil
		and pb ~= nil
		and DataService.canSave(a)
		and DataService.canSave(b)
		and not DataService.isLeaving(a)
		and not DataService.isLeaving(b)
	-- Asked at the latest moment the rematch can end (its vote window, a whole session and a minute to spare): the daily windows
	-- only run out, never fill, so a record that will be gone by then is already counted as gone. "No take today" can then never
	-- be followed by a take because a window ran out in between.
	local lookahead = Config.MogCutscene.RematchSeconds + Config.AuraRooms.MaxSessionSeconds + 60
	return AuraLedger.rematchTakes(pa, pb, a.UserId, b.UserId, canTake and keeps, os.time() + lookahead)
end

-- The pool of a regular NPC, made on first use (server memory only).
local function poolFor(regularId: number, now: number)
	local pool = pools[regularId]
	if not pool then
		pool = AuraRules.npcPoolNew(rng:NextNumber(), now)
		pools[regularId] = pool
	end
	return pool
end

-- A finished battle between a player and a regular. `outcome` is "win", "draw" or "loss" for the player. A win also takes
-- from the regular's pool (bounded; a regular never takes).
function AuraService.settleRegular(player: Player, regularId: number, outcome: string)
	local p = DataService.get(player)
	if not p then
		return
	end
	local now = os.time()
	local roomBefore = AuraLedger.battleRoom(p, now)
	local result = AuraLedger.settleVsRegular(p, regularId, outcome, if outcome == "win" then poolFor(regularId, now) else nil, now, setBonusFor(p))
	if result.taken > 0 then
		remember(player.UserId, regularId, result.taken, false)
		Analytics.custom(player, "AuraTake", result.taken, "full", "regular", Analytics.bucket(player))
	end
	publish(player)
	tellPlayer(player, {
		kind = "aura",
		outcome = outcome,
		gained = result.base,
		setBonus = if result.bonus > 0 then result.bonus / A.Passive.StoreScale else nil,
		took = if result.taken > 0 then result.taken else nil,
		shown = AuraLedger.shown(p),
		best = p.auraBest,
		maxed = if roomBefore > 0 and AuraLedger.battleRoom(p, now) <= 0 then true else nil,
	})
end

-- A regular's pool now, for the tests and the dev commands (nil before its first battle).
function AuraService.poolOf(regularId: number): any?
	return pools[regularId]
end

-- Tournaments --------------------------------------------------------------------------------------------------------

-- A tournament placing ("champion", "finalist" or "semi") through the battle ledger, inside the tournament sub-cap and the
-- battle cap. Returns what was granted and the player's shown total.
function AuraService.awardPlacing(player: Player, place: string): (number, number)
	local p = DataService.get(player)
	local index = PLACINGS[place]
	if not p or not index then
		return 0, 0
	end
	local granted = AuraLedger.placing(p, index, os.time())
	publish(player)
	DataService.push(player)
	return granted, AuraLedger.shown(p)
end

-- Start --------------------------------------------------------------------------------------------------------------

function AuraService.start()
	Players.PlayerAdded:Connect(track)
	for _, player in Players:GetPlayers() do
		track(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		nextTickAt[player] = nil
		capReported[player] = nil
	end)
	task.spawn(runTicks)
end

return AuraService
