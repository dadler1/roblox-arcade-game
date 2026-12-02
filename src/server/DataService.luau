--!nonstrict
-- Loads and saves each player's profile: tickets, owned items, equipped
-- items, opponent history, daily caps and processed receipts.
--
-- Each save is locked to one server (SessionLock). A joining server waits for
-- the previous one to release the lock, and a server whose lock was taken
-- over stops saving and closes the player's session. Every autosave is also
-- the lock's heartbeat. Saves for one player run one at a time.
--
-- If the data store can't be read, the player gets a temporary profile that
-- is never saved: wheels and purchases are paused, games and snacks still work.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local AuraRules = require(Shared.AuraRules)
local Config = require(Shared.Config)
local FirstSteps = require(Shared.FirstSteps)
local Net = require(Shared.Net)
local PityRules = require(Shared.PityRules)
local PayoutRules = require(script.Parent.PayoutRules)
local ProfileSchema = require(script.Parent.ProfileSchema)
local ReceiptRules = require(script.Parent.ReceiptRules)
local SessionLock = require(script.Parent.SessionLock)
local StoreRules = require(script.Parent.StoreRules)
local TicketWallet = require(script.Parent.TicketWallet)

local STORE_BASE = "PlayerData_v1"

local MESSAGES = {
	stillSaving = "Your tickets are still saving from your last visit. Please rejoin in a minute. Nothing is lost.",
	outOfDate = "This server is out of date. Please rejoin to get the latest version.",
	lostLock = "You've joined from another server, so this one has closed. Your tickets are safe there.",
	tempProfile = "We couldn't load your tickets right now. They're safe! Anything you earn this visit won't be saved.",
}

export type Profile = ProfileSchema.Profile

type Session = {
	profile: Profile,
	extras: { [string]: any }, -- stored fields this build doesn't know, kept as they were
	id: string, -- this load's lock id (a GUID: JobId is "" in Studio)
	temporary: boolean, -- the data store couldn't be read; never saved
	lost: boolean, -- another server took the lock; never saved again
	released: boolean, -- the final save cleared the lock
	leaving: boolean, -- a final save was requested; no later save may re-lock
	saving: boolean,
	saved: BindableEvent, -- fires when a save finishes
	since: number, -- os.clock() when playSeconds was last added up
	arenaOffered: boolean?, -- the first-steps arena hint was sent this session
	clawOffered: boolean?, -- the first-steps claw hint was sent this session (R-0076)
}

type TicketObserver = (player: Player, delta: number, balance: number, reason: any) -> ()
type SessionObserver = (player: Player, outcome: string, waited: number, fromV1: boolean) -> ()

local DataService = {}

-- Every store goes through this, so Studio playtests never touch a live one.
function DataService.storeName(base: string): string
	return StoreRules.storeName(base, Config.Data.StudioStoreSuffix, RunService:IsStudio(), Config.Data.UseLiveStoreInStudio)
end

local STORE_NAME = DataService.storeName(STORE_BASE)
print("[DataService] using data store", STORE_NAME)

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[DataService] DataStores unavailable, progress will not save:", result)
	end
end

local sessions: { [Player]: Session } = {}
local loadedSignal = Instance.new("BindableEvent")
local shuttingDown = false
local loading = 0
local onTickets: TicketObserver? = nil
local onSession: SessionObserver? = nil

-- Analytics listens here, so DataService doesn't depend on it. Observers run
-- in their own thread and never delay or break a save or a grant.
function DataService.observe(tickets: TicketObserver, session: SessionObserver)
	onTickets, onSession = tickets, session
end

local function notifySession(player: Player, outcome: string, waited: number, fromV1: boolean)
	if onSession then
		task.spawn(onSession :: SessionObserver, player, outcome, waited, fromV1)
	end
end

local function withRetries<T>(label: string, fn: () -> T): (boolean, T?)
	for attempt = 1, 4 do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(("[DataService] %s failed (attempt %d): %s"):format(label, attempt, tostring(result)))
		if attempt < 4 then
			task.wait(attempt * 2)
		end
	end
	return false, nil
end

local function key(player: Player): string
	return "u_" .. player.UserId
end

-- The first-steps stage for this player ("cabinet", "arena", "claw" or nil). The
-- arena and claw stages are offered in one session only: the first time one is
-- sent, the profile notes it (onboarding.seen.ArenaOffered or ClawOffered), and
-- later sessions skip it. With aura battles hidden there is no arena stage, so
-- ArenaOffered is never written then (R-0076). Old profiles need no default:
-- a missing key reads as "not offered yet".
local function guideStage(s: Session, player: Player): string?
	if s.temporary then
		-- An outage profile is a blank default: a veteran would get the new-player hints, and Analytics.step logs
		-- nothing for it, so the FirstSpin push that ends the claw stage never comes. No hint at all.
		return nil
	end
	local p = s.profile
	local onboarding = p.onboarding
	local seen = if type(onboarding) == "table" and type(onboarding.seen) == "table" then onboarding.seen else nil
	local stage = FirstSteps.stage({
		seen = seen,
		inventory = p.inventory,
		offeredThisSession = s.arenaOffered,
		battlesLive = Config.AuraBattles.Live == true,
		clawThisSession = s.clawOffered,
	})
	if stage == "arena" and not s.arenaOffered then
		s.arenaOffered = true
		if seen then
			seen[FirstSteps.OFFERED_KEY] = math.floor(DataService.playSeconds(player))
		end
	elseif stage == "claw" and not s.clawOffered then
		s.clawOffered = true
		if seen and seen[FirstSteps.CLAW_OFFERED_KEY] == nil then
			seen[FirstSteps.CLAW_OFFERED_KEY] = math.floor(DataService.playSeconds(player))
		end
	end
	return stage
end

function DataService.push(player: Player)
	local s = sessions[player]
	if not s then
		return
	end
	local p = s.profile
	Net.event("Profile"):FireClient(player, {
		tickets = p.tickets,
		paidTickets = p.paidTickets,
		inventory = p.inventory,
		equipped = p.equipped,
		bests = p.bests,
		duelsOff = p.duelsOff,
		auraHidden = p.auraHidden, -- the aura settings rows (Hide aura, On board)
		auraBoardOptIn = p.auraBoardOptIn,
		aura = AuraRules.shownAura(p.flex, p.auraPassive), -- the owner's own number (the public attribute is nil while hidden), best and rest
		auraBest = p.auraBest,
		auraRest = AuraRules.remaining(p.auraPassiveToday, os.time(), Config.Aura.Passive.DailyCap * Config.Aura.Passive.StoreScale) <= 0,
		mogSlots = p.mogSlots,
		pool = PayoutRules.poolView(p.arcadePool, os.time()), -- today's shared arcade pool (HUD bar, Earned today card)
		guide = guideStage(s, player), -- the first-session hint's stage: "cabinet", "arena", "claw" or nil
		settings = p.settings, -- the settings panel (R-0083); the client applies it from the first push
		pity = PityRules.view(p.pity), -- the pick meter (fair-claws): target, points, size and today's game points
		petBookClaimed = p.petBookClaimed, -- the Pet Book goals claimed (R-0084): the rack and the Pets door "!" read it
	})
end

function DataService.get(player: Player): Profile?
	local s = sessions[player]
	return s and s.profile
end

-- Yields until the player's profile has loaded (or they left).
function DataService.waitFor(player: Player): Profile?
	while player.Parent and not sessions[player] do
		loadedSignal.Event:Wait()
	end
	return DataService.get(player)
end

-- True while the player's progress is being kept: the profile is loaded and
-- this server still holds its lock. False for temporary profiles.
function DataService.canSave(player: Player): boolean
	local s = sessions[player]
	return s ~= nil and not s.temporary and not s.lost and not s.released
end

-- True once the player's final save has been requested (they left) or the server is closing: nothing changed after this
-- reaches the saved copy, so a change that has to match another player's save (aura moved between two) must not be made.
function DataService.isLeaving(player: Player): boolean
	local s = sessions[player]
	return shuttingDown or s == nil or s.leaving
end

-- True when the data store couldn't be read and this visit isn't saved.
function DataService.isTemporary(player: Player): boolean
	local s = sessions[player]
	return s ~= nil and s.temporary
end

-- How many of the player's tickets were bought with Robux.
function DataService.paidTickets(player: Player): number
	local s = sessions[player]
	return if s then s.profile.paidTickets else 0
end

-- Total time played, including this visit.
function DataService.playSeconds(player: Player): number
	local s = sessions[player]
	if not s then
		return 0
	end
	return s.profile.playSeconds + (os.clock() - s.since)
end

-- The name of the store this server saves to (dev commands).
function DataService.activeStoreName(): string
	return STORE_NAME
end

-- Dev only: puts the player's profile back to a new player's state. The
-- session lock stays; the next save writes the defaults. Refuses on the live
-- store.
function DataService.resetProfile(player: Player): string
	local s = sessions[player]
	if not s then
		return "no profile"
	end
	if not RunService:IsStudio() or STORE_NAME == STORE_BASE then
		return "error: resetProfile refuses to run on the live store"
	end
	ProfileSchema.resetInPlace(s.profile, Config.StartingTickets)
	s.extras = {}
	s.since = os.clock()
	s.arenaOffered = nil -- the first-steps arena and claw hints are new again
	s.clawOffered = nil
	player:SetAttribute("Tickets", s.profile.tickets)
	DataService.push(player)
	if DataService.canSave(player) and DataService.save(player) then
		return "reset"
	end
	return "reset (not saved yet)"
end

-- The lock id this server holds for the player (dev commands and tests).
function DataService.sessionId(player: Player): string?
	local s = sessions[player]
	return s and s.id
end

-- One save per player at a time; a waiting save runs after the current one.
local function acquire(s: Session)
	while s.saving do
		s.saved.Event:Wait()
	end
	s.saving = true
end

local function releaseQueue(s: Session)
	s.saving = false
	s.saved:Fire()
end

local function lostLock(player: Player, s: Session)
	if s.lost then
		return
	end
	s.lost = true
	warn("[DataService] Lock taken by another server for", player.UserId, "- this server stops saving it")
	notifySession(player, "lostLock", 0, false)
	if player.Parent then
		player:Kick(MESSAGES.lostLock)
	end
end

-- Writes the profile if this server still holds the lock. `final` releases
-- the lock. Returns true once a save holding the current profile succeeded.
local function write(player: Player, s: Session, final: boolean): boolean
	local s_store = store :: DataStore
	local userId = player.UserId
	local outcome: string? = nil
	local ok = withRetries("save " .. userId, function()
		outcome = nil
		s_store:UpdateAsync(key(player), function(stored)
			if not SessionLock.canSave(stored, s.id) then
				-- A final save whose earlier attempt committed but then threw
				-- finds the lock already released.
				if final and type(stored) == "table" and SessionLock.decide(stored, s.id, os.time()) == "free" then
					outcome = "released"
				else
					outcome = "lost"
				end
				return nil
			end
			outcome = "saved"
			local session = if final then nil else SessionLock.claim(s.id, game.JobId, os.time())
			return ProfileSchema.serialize(s.profile, session, s.extras), { userId }
		end)
		return true
	end)
	if outcome == "lost" then
		lostLock(player, s)
		return false
	end
	return ok and (outcome == "saved" or outcome == "released")
end

local function save(player: Player, s: Session, final: boolean): boolean
	if final then
		s.leaving = true
	end
	if not store then
		return true -- no data store at all (Studio only; live servers get a temporary profile)
	end
	acquire(s)
	local result = false
	if s.released then
		result = final -- already released: a second final save is a no-op
	elseif not final and s.leaving then
		result = false -- never re-lock for a player who is leaving
	elseif not s.temporary and not s.lost then
		local now = os.clock()
		s.profile.playSeconds += now - s.since
		s.since = now
		result = write(player, s, final)
		if result and final then
			s.released = true
		end
	end
	releaseQueue(s)
	return result
end

function DataService.save(player: Player): boolean
	local s = sessions[player]
	if not s then
		return false
	end
	return save(player, s, false)
end

-- Every ticket change goes through here, with a reason from AnalyticsEvents
-- (play, purchase, refund, wheel, snack or Dev). Never yields. Returns true only when it
-- applied the change; a player without a session or an amount that is not a finite number
-- changes nothing and returns false (callers that don't care can ignore the result).
function DataService.addTickets(player: Player, amount: number, reason: any): boolean
	local s = sessions[player]
	if not s then
		return false
	end
	-- NaN or infinity would poison the balance, and the data store refuses to save it.
	if not TicketWallet.isAmount(amount) then
		warn("[DataService] refused a ticket change that is not a finite number:", tostring(amount))
		return false
	end
	local p = s.profile
	local before = p.tickets
	p.tickets, p.paidTickets = TicketWallet.apply(p.tickets, p.paidTickets, amount, reason)
	player:SetAttribute("Tickets", p.tickets)
	DataService.push(player)
	if onTickets then
		task.spawn(onTickets :: TicketObserver, player, p.tickets - before, p.tickets, reason)
	end
	return true
end

type ClaimInfo = { waited: number, stale: boolean, migrated: boolean }

-- Reads the stored value and takes its lock in one UpdateAsync. Retries a
-- held lock for LockWaitSeconds. Returns the profile, the stored fields this
-- build doesn't know, how it went ("ok", "held", "newer" or "unavailable")
-- and what happened on the way.
local function claim(player: Player, id: string): (Profile?, { [string]: any }, string, ClaimInfo)
	local s_store = store :: DataStore
	local userId = player.UserId
	local deadline = os.clock() + Config.Data.LockWaitSeconds
	local started = os.clock()
	local retried = false
	while true do
		local outcome: string? = nil
		local status: string? = nil
		local profile: Profile? = nil
		local extras = {}
		local ok = withRetries("load " .. userId, function()
			outcome, status, profile, extras = nil, nil, nil, {}
			s_store:UpdateAsync(key(player), function(stored)
				local data, migration = ProfileSchema.migrate(stored)
				if migration == "newer" then
					outcome = "newer"
					return nil
				end
				local decision = SessionLock.decide(stored, id, os.time())
				if decision == "held" then
					outcome = "held"
					return nil
				end
				local p = if migration == "new" then ProfileSchema.newPlayer(Config.StartingTickets) else ProfileSchema.reconcile(data)
				outcome, status, profile, extras = decision, migration, p, ProfileSchema.extras(data)
				return ProfileSchema.serialize(p, SessionLock.claim(id, game.JobId, os.time()), extras), { userId }
			end)
			return true
		end)
		local info = { waited = os.clock() - started, stale = outcome == "stale", migrated = status == "migrated" }
		if not ok or outcome == nil then
			return nil, {}, "unavailable", info
		end
		if outcome == "newer" then
			return nil, {}, "newer", info
		end
		if outcome ~= "held" then
			if outcome == "stale" then
				warn("[DataService] Took over a stale lock for", userId)
			end
			if status == "migrated" then
				print("[DataService] Migrated save to version", ProfileSchema.VERSION, "for", userId)
			end
			if retried then
				local waited = os.clock() - started
				warn(("[DataService] Waited %.0f s for the lock for %d"):format(waited, userId))
			end
			return profile, extras, "ok", info
		end
		if os.clock() + Config.Data.LockRetrySeconds > deadline or shuttingDown or not player.Parent then
			return nil, {}, "held", info
		end
		retried = true
		task.wait(Config.Data.LockRetrySeconds)
		if shuttingDown or not player.Parent then
			return nil, {}, "held", info
		end
	end
end

local function load(player: Player)
	local id = HttpService:GenerateGUID(false)
	local profile: Profile? = nil
	local extras = {}
	local temporary = false
	local info: ClaimInfo = { waited = 0, stale = false, migrated = false }
	if not store and not RunService:IsStudio() then
		warn("[DataService] No data store, using a temporary profile for", player.UserId)
		temporary = true
	elseif store then
		local result
		profile, extras, result, info = claim(player, id)
		if result == "held" then
			if player.Parent and not shuttingDown then
				warn("[DataService] Lock still held, kicking", player.UserId)
				notifySession(player, "kicked", info.waited, false)
				player:Kick(MESSAGES.stillSaving)
			end
			return
		elseif result == "newer" then
			warn("[DataService] Save is from a newer version, kicking", player.UserId)
			player:Kick(MESSAGES.outOfDate)
			return
		elseif result == "unavailable" then
			-- Never overwrite a save we failed to read.
			warn("[DataService] Using a temporary profile for", player.UserId)
			temporary = true
		end
	end
	local p = profile or ProfileSchema.new()
	PayoutRules.prune(p.pairs, os.time())
	ReceiptRules.trim(p)

	local s: Session = {
		profile = p,
		extras = extras,
		id = id,
		temporary = temporary,
		lost = false,
		released = false,
		leaving = false,
		saving = false,
		saved = Instance.new("BindableEvent"),
		since = os.clock(),
	}
	if not player.Parent or shuttingDown then
		-- They left (or the server closed) while we were taking the lock.
		if store and not temporary then
			save(player, s, true)
		end
		return
	end
	sessions[player] = s
	player:SetAttribute("Tickets", p.tickets)
	loadedSignal:Fire(player)
	DataService.push(player)
	local outcome = if temporary then "tempProfile" elseif info.stale then "tookOver" else "acquired"
	notifySession(player, outcome, info.waited, info.migrated)
	if temporary then
		Net.event("Notice"):FireClient(player, MESSAGES.tempProfile, 8)
	end
end

-- Counts loads in flight, so BindToClose also waits for a load that is
-- releasing a lock it took while the server was closing.
local function tracked(player: Player)
	loading += 1
	local ok, err = pcall(load, player)
	loading -= 1
	if not ok then
		warn("[DataService] Loading", player.UserId, "errored:", err)
	end
end

function DataService.start()
	Players.PlayerAdded:Connect(tracked)
	for _, player in Players:GetPlayers() do
		task.spawn(tracked, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		-- Give match code a moment to pay out before the final save.
		task.wait(0.5)
		local s = sessions[player]
		if s then
			save(player, s, true)
		end
		sessions[player] = nil
		loadedSignal:Fire(player)
	end)

	-- Autosave doubles as the lock heartbeat, so it runs even when nothing
	-- changed.
	task.spawn(function()
		while true do
			task.wait(Config.Data.AutosaveSeconds)
			for player, s in sessions do
				-- Skip a player whose last save is still running (throttled).
				if not s.saving then
					task.spawn(save, player, s, false)
				end
			end
		end
	end)

	game:BindToClose(function()
		shuttingDown = true
		if RunService:IsStudio() and not store then
			return
		end
		local pending = 0
		for player, s in sessions do
			pending += 1
			task.spawn(function()
				save(player, s, true)
				pending -= 1
			end)
		end
		local deadline = os.clock() + Config.Data.ShutdownSaveSeconds
		while (pending > 0 or loading > 0) and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
