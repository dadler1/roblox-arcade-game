--!nonstrict
-- Mastery's server side (R-0048 P3). MasteryRules decides; this wires it to the game: StationService reports each finished
-- match here, the XP goes into the player's profile and the client gets its own state through MasteryState. Mastery pays prestige
-- only: this module never grants tickets, never touches either aura ledger and has no purchase path. The one thing a client can
-- send is "show my Mastery" and "show this title" (a title it has earned), both validated and throttled. Progress comes only from
-- server results.

local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local MasteryAura = require(Shared.MasteryAura)
local MasteryRules = require(Shared.MasteryRules)
local Net = require(Shared.Net)
local DataService = require(script.Parent.DataService)
local DayClock = require(script.Parent.DayClock)
local PayoutRules = require(script.Parent.PayoutRules)

local MasteryService = {}

local lastCall: { [Player]: { [string]: number } } = {}

local function allow(player: Player, what: string, gap: number): boolean
	local calls = lastCall[player]
	if not calls then
		calls = {}
		lastCall[player] = calls
	end
	local now = os.clock()
	if calls[what] and now - calls[what] < gap then
		return false
	end
	calls[what] = now
	return true
end

-- The player's profile with a clean mastery state and title (a saved copy may be odd).
local function stateOf(player: Player): (any?, any?)
	local p = DataService.get(player)
	if not p then
		return nil, nil
	end
	if type(p.mastery) ~= "table" or type(p.mastery.xp) ~= "table" then
		p.mastery = MasteryRules.sanitize(p.mastery)
	end
	if type(p.titleShown) ~= "string" then
		p.titleShown = ""
	end
	return p, p.mastery
end

-- What the client draws: one view table (rows, total, trails, titles, shown title, today's XP, the Aura track).
local function viewOf(p: any, state: any): any
	return MasteryRules.view(state, DayClock.today(), p.titleShown, MasteryAura.track(p.auraBest))
end

local function send(player: Player, p: any, state: any, grant: any?)
	Net.event("MasteryState"):FireClient(player, { view = viewOf(p, state), grant = grant })
end

-- A finished match: { game, outcome, seconds, bonus, opponents }. `bonus` is a win, a podium place or a new personal best (the
-- caller decides from the server's own result). `opponents` are the other players' UserIds, for the same-opponent factor, which
-- reads the match count the ticket rules already keep (profile.pairs). Returns the grant for the results screen, or nil when the
-- finish earns nothing. A failure here never touches the match.
function MasteryService.onMatch(player: Player, info: any): any?
	-- Everything runs inside one pcall: a fault here (a bad save, a change in the code it reads) must never stop a match from
	-- ending, so StationService can always show the results and free the seats.
	local ok, grant = pcall(function()
		local p, state = stateOf(player)
		if not p then
			return nil
		end
		local count = 0
		if type(info.opponents) == "table" then
			for _, userId in info.opponents do
				local rec = p.pairs[PayoutRules.pairKey(info.game, userId)]
				if type(rec) == "table" and type(rec.n) == "number" then
					count = math.max(count, rec.n)
				end
			end
		end
		local made = MasteryRules.grant(state, DayClock.today(), info.game, info, count)
		if made and made.gained > 0 then
			send(player, p, state, made)
		end
		return made
	end)
	if not ok then
		warn("[MasteryService] match failed:", grant)
		return nil
	end
	return grant
end

-- The part of a grant the results card shows: XP gained, the level, how far to the next and whether this finish levelled up or
-- ran past the daily ceiling. nil when nothing was earned. Plain numbers and booleans only.
function MasteryService.resultLine(grant: any?): any?
	if type(grant) ~= "table" or grant.gained <= 0 then
		return nil
	end
	return {
		track = grant.track,
		gained = grant.gained,
		level = grant.level,
		levelUp = grant.levelUp,
		toNext = grant.toNext,
		fraction = grant.fraction,
		halved = grant.halved,
		ceiling = grant.ceiling,
	}
end

local function onRequest(player: Player)
	if not allow(player, "request", 0.5) then
		return
	end
	local p, state = stateOf(player)
	if p then
		send(player, p, state, nil)
	end
end

-- The player picks which earned title is shown in their Mastery list ("" clears it). Anything not earned is ignored.
local function onTitle(player: Player, id: any)
	if not allow(player, "title", 0.4) then
		return
	end
	if type(id) ~= "string" or #id > Config.Mastery.MaxTitleId then
		return
	end
	local p, state = stateOf(player)
	if not p then
		return
	end
	if MasteryRules.canShow(state, id, MasteryAura.track(p.auraBest)) then
		p.titleShown = id
		send(player, p, state, nil)
	end
end

function MasteryService.start()
	Net.event("MasteryRequest").OnServerEvent:Connect(onRequest)
	Net.event("MasteryTitle").OnServerEvent:Connect(onTitle)
	Players.PlayerRemoving:Connect(function(player)
		lastCall[player] = nil
	end)
end

-- The Net events this service owns, so a spec can check they are declared.
MasteryService.Events = { "MasteryRequest", "MasteryTitle", "MasteryState" }

return MasteryService
