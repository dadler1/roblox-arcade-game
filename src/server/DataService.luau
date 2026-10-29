--!nonstrict
-- Loads and saves each player's profile: tickets, owned items, equipped
-- items, boost timer, opponent history, Snake cap and processed receipts.
-- Every write goes through retries so purchases are never lost.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Net = require(game.ReplicatedStorage.Shared.Net)
local PayoutRules = require(script.Parent.PayoutRules)

local STORE_NAME = "PlayerData_v1"
local AUTOSAVE_SECONDS = 120
local MAX_RECEIPTS = 50

export type Profile = {
	tickets: number,
	inventory: { [string]: boolean },
	equipped: { [string]: string },
	boostUntil: number,
	pairs: { [string]: { t: number, n: number } },
	snake: { t: number, earned: number },
	snackDrop: { t: number, earned: number },
	basketToss: { t: number, earned: number },
	runEscape: { t: number, earned: number },
	racePractice: { t: number, earned: number },
	receipts: { string },
}

local DataService = {}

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

local profiles: { [Player]: Profile } = {}
local saveable: { [Player]: boolean } = {}
local loadedSignal = Instance.new("BindableEvent")

local function newProfile(): Profile
	return {
		tickets = 0,
		inventory = {},
		equipped = {},
		boostUntil = 0,
		pairs = {},
		snake = { t = 0, earned = 0 },
		snackDrop = { t = 0, earned = 0 },
		basketToss = { t = 0, earned = 0 },
		runEscape = { t = 0, earned = 0 },
		racePractice = { t = 0, earned = 0 },
		receipts = {},
	}
end

local function reconcile(data: any): Profile
	local p = newProfile()
	if type(data) ~= "table" then
		return p
	end
	for k, v in data do
		if (p :: any)[k] ~= nil and type(v) == type((p :: any)[k]) then
			(p :: any)[k] = v
		end
	end
	return p
end

local function withRetries<T>(label: string, fn: () -> T): (boolean, T?)
	for attempt = 1, 4 do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(("[DataService] %s failed (attempt %d): %s"):format(label, attempt, tostring(result)))
		task.wait(attempt * 2)
	end
	return false, nil
end

local function key(player: Player): string
	return "u_" .. player.UserId
end

local function pruneOld(p: Profile)
	PayoutRules.prune(p.pairs, os.time())
end

function DataService.push(player: Player)
	local p = profiles[player]
	if not p then
		return
	end
	Net.event("Profile"):FireClient(player, {
		tickets = p.tickets,
		inventory = p.inventory,
		equipped = p.equipped,
		boostUntil = p.boostUntil,
	})
end

function DataService.get(player: Player): Profile?
	return profiles[player]
end

-- Yields until the player's profile has loaded (or they left).
function DataService.waitFor(player: Player): Profile?
	while player.Parent and not profiles[player] do
		loadedSignal.Event:Wait()
	end
	return profiles[player]
end

function DataService.save(player: Player): boolean
	local p = profiles[player]
	if not p or not saveable[player] or not store then
		return not store -- treat "no datastore" as success so Studio still works
	end
	local s = store :: DataStore
	local ok = withRetries("save " .. player.UserId, function()
		s:UpdateAsync(key(player), function()
			return p
		end)
		return true
	end)
	return ok
end

function DataService.addTickets(player: Player, amount: number)
	local p = profiles[player]
	if not p then
		return
	end
	p.tickets = math.max(0, p.tickets + amount)
	player:SetAttribute("Tickets", p.tickets)
	DataService.push(player)
end

local function load(player: Player)
	local data: any = nil
	local canSave = false
	if store then
		local s = store :: DataStore
		local ok, result = withRetries("load " .. player.UserId, function()
			return s:GetAsync(key(player))
		end)
		if ok then
			data = result
			canSave = true
		else
			-- Never overwrite a save we failed to read.
			warn("[DataService] Using a temporary profile for", player.Name)
		end
	end
	if not player.Parent then
		return
	end
	local p = reconcile(data)
	pruneOld(p)
	while #p.receipts > MAX_RECEIPTS do
		table.remove(p.receipts, 1)
	end
	profiles[player] = p
	saveable[player] = canSave
	player:SetAttribute("Tickets", p.tickets)
	loadedSignal:Fire(player)
	DataService.push(player)
end

function DataService.start()
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		-- Give match code a moment to pay out before the final save.
		task.wait(0.5)
		DataService.save(player)
		profiles[player] = nil
		saveable[player] = nil
		loadedSignal:Fire(player)
	end)

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_SECONDS)
			for player in profiles do
				task.spawn(DataService.save, player)
			end
		end
	end)

	game:BindToClose(function()
		if RunService:IsStudio() and not store then
			return
		end
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				DataService.save(player)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

DataService.MAX_RECEIPTS = MAX_RECEIPTS

return DataService
