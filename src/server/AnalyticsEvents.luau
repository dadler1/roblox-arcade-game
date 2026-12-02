--!nonstrict
-- The analytics event plan: allowed event names, onboarding steps, economy
-- reasons and SKUs, playtime buckets and argument builders. Pure, so Lune
-- can test it against AnalyticsService's limits. Analytics.luau sends them.

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Snacks = require(Shared.Snacks)
local MogMoves = require(Shared.MogMoves)

local AnalyticsEvents = {}

AnalyticsEvents.CURRENCY = "Tickets"

-- One-time onboarding funnel, in order. No purchase step, on purpose.
-- Saved progress counts positions in this list, so steps may only ever be
-- added at the end: never reorder or remove one.
AnalyticsEvents.STEPS = {
	"Joined",
	"FirstSit",
	"FirstMatchStarted",
	"FirstMatchFinished",
	"CanAffordSpin",
	"FirstSpin",
	"FirstEquip",
	"FirstMogFinished", -- a mog played to the end (any opponent); also ends the first-steps hint
}

AnalyticsEvents.CUSTOM_EVENTS = {
	MatchStarted = true,
	MatchFinished = true,
	MatchScore = true,
	SeatWaited = true,
	PayoutLimited = true,
	WheelPrize = true,
	CosmeticEquipped = true,
	PerkEquipped = true, -- a perk item was worn: kind, slot, playtime bucket (no item id)
	OnboardingTime = true,
	DataSession = true,
	QuestDone = true, -- a quest goal finished (X2)
	DailyGift = true, -- the daily gift made ready or claimed (B1b)
	AuraTake = true, -- aura moved in a casual win: the amount, whether it was clipped, from a player or a regular, playtime bucket (no ids)
	AuraPassiveDay = true, -- the passive cap was reached in a window, with or without a battle in it, playtime bucket
	BallPitVisit = true, -- a player first stood in the ball pit this session (R-0045): playtime bucket
	BallPitSeconds = true, -- the value is the seconds they spent in the pit, logged as they leave: playtime bucket
	TournamentSignup = true, -- a player signed up for or left a tournament sign-up (card 76c422): which, playtime bucket
	MogStarted = true, -- a battle started: kind (casual, tournament, regular, practice), new or rematch, playtime bucket
	MogFinished = true, -- a battle ended for a player; the value is seconds: kind, win/loss/draw/left/noResult, playtime bucket
	MogRematch = true, -- the rematch window closed: accepted, declined or timed out, playtime bucket
	MogMoveSet = true, -- a player set or cleared a battle move slot: the slot, set or cleared, playtime bucket (no item id)
	ArenaVisit = true, -- a player first stood in the arena rotunda this session: playtime bucket
	SessionEnd = true, -- live telemetry P1: a session ended; the value is whole minutes; device class, games-played word, playtime bucket
	PerfPing = true, -- live telemetry P1: the server-measured ping of a sampled player in ms; context, device class, ping word
	DeviceInfo = true, -- live telemetry P2: the one device report of a sampled session: the short side in px; device class, input, screen word
	PerfFps = true, -- live telemetry P2: average fps of a sampled player; context, device class, low-fps word
	PerfMemory = true, -- live telemetry P2: client memory in MB of a sampled player; context, device class, memory word
	PlayTogether = true, -- a "Play again together" vote closed (R-0082): game, accepted/declined/timeout/taken/left, playtime bucket (no ids)
	JoinedFromInvite = true, -- a join carried the results-card invite tag (R-0082): playtime bucket only (never the inviter)
}

local GAME_TYPES = {}
for gameType in Config.GameNames do
	table.insert(GAME_TYPES, gameType)
end
table.insert(GAME_TYPES, "MountainRacersPractice")
table.sort(GAME_TYPES)
local BUCKETS = { "under20m", "under1h", "under5h", "5hPlus" }
local MOG_KINDS = { "casual", "tournament", "regular", "practice" }
local RUN_WORDS = { "run1", "run2", "run3plus" }
-- Live telemetry words (TelemetryRules makes them from Config.Telemetry). DEV is the device class: P1 has no device report, so "unknown".
local DEVICE_WORDS = { "phone", "tablet", "desktop", "console", "unknown" }
local GAMES_WORDS = { "g0", "g1", "g2to4", "g5plus" }
local INPUT_WORDS = { "touch", "keyboard", "gamepad" }
local PING_WORDS = {}
for _, limit in Config.Telemetry.PingBandsMs do
	table.insert(PING_WORDS, "under" .. limit)
end
table.insert(PING_WORDS, Config.Telemetry.PingBandsMs[#Config.Telemetry.PingBandsMs] .. "plus")
local function bandWords(bands: { number }): { string }
	local words = {}
	for _, limit in bands do
		table.insert(words, "under" .. limit)
	end
	table.insert(words, bands[#bands] .. "plus")
	return words
end
local FPS_WORDS = bandWords(Config.Telemetry.FpsBands)
local MEMORY_WORDS = bandWords(Config.Telemetry.MemoryBandsMb)
local SCREEN_WORDS = bandWords(Config.Telemetry.ScreenBands)
local CONTEXTS = { "lobby", "mog" } -- where a sampled player is: the lobby, a mog, or one of the games below
for _, gameType in GAME_TYPES do
	table.insert(CONTEXTS, gameType)
end
local QUEST_KINDS = { "weekly" }
for _, goal in Config.Quests.Pool do
	if not table.find(QUEST_KINDS, goal.kind) then
		table.insert(QUEST_KINDS, goal.kind)
	end
end
table.sort(QUEST_KINDS)
local GIFT_STEPS = {}
for step = 1, Config.DailyGift.Steps do
	table.insert(GIFT_STEPS, tostring(step))
end
local WHEELS = { Config.Season.id }
for _, wheel in Config.Wheels do
	table.insert(WHEELS, wheel.id)
end

-- The values each custom event's fields may take (CustomField01-03), in
-- order. Fields never hold names, UserIds or item ids.
AnalyticsEvents.FIELDS = {
	MatchStarted = { GAME_TYPES, RUN_WORDS, BUCKETS }, -- F2 is the game's run number in the session; set only while Config.Telemetry.Enabled (Telemetry.runWord)
	MatchFinished = { GAME_TYPES, { "win", "loss", "draw", "forfeitWin", "forfeit", "left", "done", "dnf", "idle" }, BUCKETS },
	MatchScore = { GAME_TYPES, nil, BUCKETS },
	SeatWaited = { GAME_TYPES, { "started", "gaveUp" }, BUCKETS },
	PayoutLimited = { GAME_TYPES, { "taper", "pool", "repeatOpponent", "versusCap" }, BUCKETS },
	WheelPrize = { WHEELS, Config.Rarities, { "new", "duplicate", "meter" } }, -- "meter": the pick meter's prize (fair-claws), never a duplicate
	CosmeticEquipped = { { "Pet", "Hat", "Back", "Animation", "Emote" }, Config.Rarities, BUCKETS },
	PerkEquipped = { Config.Perks.Order, { "Pet", "Hat", "Back" }, BUCKETS },
	OnboardingTime = { AnalyticsEvents.STEPS },
	DataSession = { { "acquired", "tookOver", "kicked", "tempProfile", "lostLock" }, { "fromV1", "current" } },
	QuestDone = { { "daily", "weekly" }, QUEST_KINDS, BUCKETS },
	DailyGift = { { "ready", "claimed" }, GIFT_STEPS, BUCKETS },
	AuraTake = { { "full", "limited" }, { "player", "regular" }, BUCKETS },
	AuraPassiveDay = { { "capReached" }, { "battles", "noBattles" }, BUCKETS },
	BallPitVisit = { BUCKETS },
	BallPitSeconds = { BUCKETS },
	TournamentSignup = { { "signedUp", "withdrew" }, nil, BUCKETS },
	MogStarted = { MOG_KINDS, { "new", "rematch" }, BUCKETS },
	MogFinished = { MOG_KINDS, { "win", "loss", "draw", "left", "noResult" }, BUCKETS },
	MogRematch = { { "accepted", "declined", "timeout" }, nil, BUCKETS },
	MogMoveSet = { MogMoves.Slots, { "set", "cleared" }, BUCKETS },
	ArenaVisit = { BUCKETS },
	SessionEnd = { DEVICE_WORDS, GAMES_WORDS, BUCKETS },
	PerfPing = { CONTEXTS, DEVICE_WORDS, PING_WORDS },
	DeviceInfo = { DEVICE_WORDS, INPUT_WORDS, SCREEN_WORDS },
	PerfFps = { CONTEXTS, DEVICE_WORDS, FPS_WORDS },
	PerfMemory = { CONTEXTS, DEVICE_WORDS, MEMORY_WORDS },
	PlayTogether = { GAME_TYPES, { "accepted", "declined", "timeout", "taken", "left" }, BUCKETS },
	JoinedFromInvite = { BUCKETS },
} :: { [string]: any }

-- Economy transaction types: Roblox's own names plus one custom ("Refund").
AnalyticsEvents.TRANSACTION_TYPES = { Gameplay = true, IAP = true, Shop = true, Refund = true }

-- `earnedOnly`: a spend that may not use bought tickets. `paid`: how much of
-- a gain counts as bought (TicketWallet).
export type Reason = { type: string, sku: string?, earnedOnly: boolean?, paid: number? }

-- Reasons for DataService.addTickets. Dev grants are never logged.
AnalyticsEvents.Dev = { type = "Dev" } :: Reason

function AnalyticsEvents.play(gameType: string): Reason
	return { type = "Gameplay", sku = "Play_" .. gameType }
end

function AnalyticsEvents.purchase(productKey: string): Reason
	return { type = "IAP", sku = productKey }
end

function AnalyticsEvents.refund(rarity: string, paid: number?): Reason
	return { type = "Refund", sku = "Refund_" .. rarity, paid = paid }
end

function AnalyticsEvents.wheel(wheelId: string, earnedOnly: boolean?): Reason
	return { type = "Shop", sku = "Wheel_" .. wheelId, earnedOnly = earnedOnly }
end

function AnalyticsEvents.snack(snackId: string): Reason
	return { type = "Shop", sku = "Snack_" .. snackId }
end

-- Quest tickets (X2): "Daily" or "Weekly". Earned tickets, like play payouts.
function AnalyticsEvents.quest(kind: string): Reason
	return { type = "Gameplay", sku = "Quest_" .. kind }
end

-- The daily gift (B1b): "Daily". Earned tickets, like play payouts and quests.
function AnalyticsEvents.gift(kind: string): Reason
	return { type = "Gameplay", sku = "Gift_" .. kind }
end

-- A Pet Book milestone (R-0084): the goal's id ("m10"). Earned tickets, like the gift: never marked as bought.
function AnalyticsEvents.petBook(id: string): Reason
	return { type = "Gameplay", sku = "PetBook_" .. id }
end

-- Every SKU the game can log, for the limits check.
function AnalyticsEvents.allSkus(): { string }
	local out: { string } = {}
	local function add(reason: Reason)
		table.insert(out, reason.sku :: string)
	end
	for gameType in Config.GameNames do
		add(AnalyticsEvents.play(gameType))
	end
	add(AnalyticsEvents.play("MountainRacersPractice"))
	add(AnalyticsEvents.quest("Daily"))
	add(AnalyticsEvents.quest("Weekly"))
	add(AnalyticsEvents.gift("Daily"))
	for _, goal in Config.PetBook.Milestones do
		add(AnalyticsEvents.petBook(goal.id))
	end
	for key in Config.Products do
		add(AnalyticsEvents.purchase(key))
	end
	for _, rarity in Config.Rarities do
		add(AnalyticsEvents.refund(rarity))
	end
	for _, wheel in Config.Wheels do
		add(AnalyticsEvents.wheel(wheel.id))
	end
	add(AnalyticsEvents.wheel(Config.Season.id))
	for _, snack in Snacks.list do
		add(AnalyticsEvents.snack(snack.id))
	end
	return out
end

export type EconomyArgs = {
	flow: string, -- "Source" | "Sink" (Enum.AnalyticsEconomyFlowType names)
	amount: number,
	endingBalance: number,
	transactionType: string,
	sku: string?,
}

-- The economy event for a ticket change, or nil when nothing is logged
-- (no change, or a dev grant). `delta` is the actual change after clamping.
function AnalyticsEvents.economy(delta: number, endingBalance: number, reason: Reason?): EconomyArgs?
	if type(reason) ~= "table" or type(reason.type) ~= "string" then
		error("addTickets needs a reason")
	end
	if reason.type == "Dev" or delta == 0 then
		return nil
	end
	if not AnalyticsEvents.TRANSACTION_TYPES[reason.type] then
		error("unknown transaction type " .. tostring(reason.type))
	end
	return {
		flow = if delta > 0 then "Source" else "Sink",
		amount = math.abs(delta),
		endingBalance = endingBalance,
		transactionType = reason.type,
		sku = reason.sku,
	}
end

-- Saved onboarding state: { logged = <steps logged so far>, seen = { [stepName] = <playtime when reached> } }.
-- Marks `step` as reached at playtime `at` and returns the steps to log now,
-- in order, each with the playtime it was first reached. A step is logged
-- only once every earlier step has been, so Roblox's auto-completion of
-- skipped steps never distorts the funnel.
function AnalyticsEvents.reach(state: any, step: string, at: number): { { index: number, name: string, at: number } }
	if type(state.seen) ~= "table" then
		state.seen = {}
	end
	if type(state.logged) ~= "number" then
		state.logged = 0
	end
	if state.seen[step] == nil then
		state.seen[step] = at
	end
	local out = {}
	while state.logged < #AnalyticsEvents.STEPS do
		local name = AnalyticsEvents.STEPS[state.logged + 1]
		local reachedAt = state.seen[name]
		if reachedAt == nil then
			break
		end
		state.logged += 1
		table.insert(out, { index = state.logged, name = name, at = if type(reachedAt) == "number" then reachedAt else at })
	end
	return out
end

-- "under20m", "under1h", "under5h" or "5hPlus" of total playtime.
function AnalyticsEvents.bucket(playSeconds: number): string
	local limits = Config.Analytics.PlaytimeBuckets
	if playSeconds < limits[1] then
		return "under20m"
	elseif playSeconds < limits[2] then
		return "under1h"
	elseif playSeconds < limits[3] then
		return "under5h"
	end
	return "5hPlus"
end

-- Custom event arguments: checks the name and that each field holds one of
-- its listed values, and builds the CustomField01-03 table.
function AnalyticsEvents.custom(name: string, value: number?, f1: string?, f2: string?, f3: string?): (string, number, { [string]: string })
	local allowed = AnalyticsEvents.FIELDS[name]
	if not AnalyticsEvents.CUSTOM_EVENTS[name] or not allowed then
		error("unlisted analytics event " .. tostring(name))
	end
	local fields = {}
	local given = { f1, f2, f3 }
	for i = 1, 3 do
		local v = given[i]
		if v ~= nil then
			local values = allowed[i]
			if not values or not table.find(values, v) then
				error(("%s field %d: unlisted value %s"):format(name, i, tostring(v)))
			end
			fields[("CustomField%02d"):format(i)] = v
		end
	end
	return name, value or 1, fields
end

return AnalyticsEvents
