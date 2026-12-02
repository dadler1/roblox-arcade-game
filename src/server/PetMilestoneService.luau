--!nonstrict
-- Pet Book milestones, server side (card pet-book-milestones, R-0084). The client sends one goal id on PetMilestoneClaim and nothing
-- else: the server counts the pets from its own saved inventory (PetMilestones.owned, the Pet Book header's N) and takes the amount
-- from Config.PetBook.Milestones. The claim runs PetMilestones.claim's fixed order without a yield: rate limit, id, a profile that
-- can be saved, not claimed yet, enough pets, set the flag, then one DataService.addTickets (SKU PetBook_<id>). A failed payment clears
-- the flag. The flag and the balance are in the same profile, so one save keeps both or neither: each goal pays once per profile, also
-- after a rejoin. The answer is PetMilestoneResult; the profile push carries the flags.

local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local PetMilestones = require(Shared.PetMilestones)
local AnalyticsEvents = require(script.Parent.AnalyticsEvents)
local DataService = require(script.Parent.DataService)
local RemoteGuard = require(script.Parent.RemoteGuard)

local PetMilestoneService = {}

local limiter = RemoteGuard.limiter(Config.RemoteGuard.PetMilestoneClaim)

local function send(player: Player, msg: any)
	if player.Parent then
		Net.event("PetMilestoneResult"):FireClient(player, msg)
	end
end

-- Claims the goal `id` for the player. No rate limit here (the remote handler has it; dev commands call this directly). Returns the
-- tickets paid, or nil and why: "id", "saving", "claimed", "short" or "error".
function PetMilestoneService.claim(player: Player, id: any): (number?, string?)
	local p = DataService.get(player)
	if not p then
		if type(id) ~= "string" or PetMilestones.find(id) == nil then
			return nil, "id"
		end
		return nil, "saving"
	end
	if type(p.petBookClaimed) ~= "table" then
		p.petBookClaimed = PetMilestones.sanitize(p.petBookClaimed)
	end
	local owned = PetMilestones.owned(Catalog.Items, p.inventory)
	local before = p.tickets
	return PetMilestones.claim(p.petBookClaimed, owned, id, DataService.canSave(player), function(amount)
		return DataService.addTickets(player, amount, AnalyticsEvents.petBook(id))
	end, function()
		return p.tickets ~= before
	end)
end

local function onClaim(player: Player, id: any)
	if not limiter:allow(player, os.clock()) then
		return -- a flood gets no answer; the client's pending stub settles after Config.PetBook.ClaimTimeout
	end
	local tickets, why = PetMilestoneService.claim(player, id)
	local safeId = if type(id) == "string" and PetMilestones.find(id) then id else nil
	if tickets then
		send(player, { id = safeId, tickets = tickets })
	else
		send(player, { id = safeId, refused = why })
	end
end

function PetMilestoneService.start()
	Net.event("PetMilestoneClaim").OnServerEvent:Connect(onClaim)
	Players.PlayerRemoving:Connect(function(player)
		limiter:clear(player)
	end)
end

return PetMilestoneService
