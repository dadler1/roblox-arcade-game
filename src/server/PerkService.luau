--!nonstrict
-- Cosmetic perks, server side (card cosmetic-perks). Works out each player's situation (hub, seated, in a
-- game, in a mog, a tournament entrant) and which perks the worn pet, hat and back item switch on there
-- (Shared/PerkRules), and publishes the result as player attributes the client reads:
--   PerkContext  "hub" | "seated" | "game" | "mog" | "tournament"
--   PerkWalk     walk and sprint speed multiplier (1 when off)
--   PerkOn       comma list of the perk kinds working now
--   PerkPaused   comma list of worn kinds that are paused here (shown dimmed)
-- Perks never change a score, a payout, a wheel's odds or a match. The server decides; the client only shows
-- and, for walk, applies the speed (Sprint.luau).

local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local Catalog = require(Shared.Catalog)
local PerkRules = require(Shared.PerkRules)
local DataService = require(script.Parent.DataService)
local EquipRules = require(script.Parent.EquipRules)
local MogService = require(script.Parent.MogService)
local TournamentService = require(script.Parent.TournamentService)

local PerkService = {}

local POLL_SECONDS = 0.5 -- mogs and tournaments have no event to watch; read this often so a pause shows within a second

local function wornItems(player: Player): { any }
	local p = DataService.get(player)
	local items = {}
	if p then
		for _, entry in EquipRules.toApply(p.equipped, p.inventory, Catalog.get) do
			table.insert(items, entry.item)
		end
	end
	return items
end

local function situation(player: Player): any
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return {
		tournament = TournamentService.isEntrant(player),
		mog = MogService.matchOf(player) ~= nil,
		inGame = player:GetAttribute("InGame") == true,
		seated = humanoid ~= nil and humanoid.SeatPart ~= nil,
	}
end

-- The perk kinds of a player's worn items working right now, as { [kind] = value }, for other services.
function PerkService.active(player: Player): { [string]: number }
	return PerkRules.effective(wornItems(player), PerkRules.contextFor(situation(player)))
end

-- Recomputes and publishes a player's perk attributes (SetAttribute does nothing when the value is unchanged).
function PerkService.refresh(player: Player)
	if player.Parent == nil then
		return
	end
	local items = wornItems(player)
	local context = PerkRules.contextFor(situation(player))
	local status = PerkRules.status(items, context)
	player:SetAttribute("PerkContext", context)
	player:SetAttribute("PerkWalk", PerkRules.walkMultiplier(items, context))
	player:SetAttribute("PerkOn", table.concat(status.on, ","))
	local paused = {}
	for _, entry in status.paused do
		table.insert(paused, entry.kind)
	end
	player:SetAttribute("PerkPaused", table.concat(paused, ","))
end

function PerkService.start()
	local function watch(player: Player)
		player:GetAttributeChangedSignal("InGame"):Connect(function()
			PerkService.refresh(player)
		end)
		player.CharacterAdded:Connect(function(character)
			local humanoid = character:WaitForChild("Humanoid", 10)
			if humanoid then
				humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
					PerkService.refresh(player)
				end)
			end
			PerkService.refresh(player)
		end)
		PerkService.refresh(player)
	end
	Players.PlayerAdded:Connect(watch)
	for _, player in Players:GetPlayers() do
		watch(player)
	end
	task.spawn(function()
		while true do
			task.wait(POLL_SECONDS)
			for _, player in Players:GetPlayers() do
				PerkService.refresh(player)
			end
		end
	end)
end

return PerkService
