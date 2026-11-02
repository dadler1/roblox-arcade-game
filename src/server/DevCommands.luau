--!nonstrict
-- Studio-only shortcuts for playtesting, so a test doesn't need several
-- manual steps. Not created in live servers.
--
-- From the server command bar (or a Studio MCP call) during a playtest:
--   local dev = game.ServerStorage.DevCommands
--   dev:Invoke("tickets", 500)              -- give the first player tickets
--   dev:Invoke("seat", "SnackDrop_1")       -- sit them at a station (seat 1)
--   dev:Invoke("seat", "Checkers_2", 2)     -- ...or at a given seat
--   dev:Invoke("stand")                     -- leave any seat or game
--   dev:Invoke("teleport", "SnackBar")      -- teleport into a venue zone (or "BO_Lobby", a staged VenueV2 zone)
--   dev:Invoke("state")                     -- a one-line status summary
--   dev:Invoke("resetProfile")              -- back to a new player (test store only)
--   dev:Invoke("profile")                   -- the loaded profile and lock id, as JSON
--   dev:Invoke("events")                    -- the last analytics events, as JSON
--   dev:Invoke("restricted", true)          -- pretend paid random items are restricted
--   dev:Invoke("clearInventory")            -- empty the inventory (saved to the test store)
--   dev:Invoke("forceRarity", "Legendary")  -- the next wheel spin lands on this rarity
--   dev:Invoke("cosmetics")                 -- asset contract problems for every catalog model
--   dev:Invoke("grant", "DicePup")          -- add a prize to the inventory (saved to the test store)
--   dev:Invoke("mog", "lose")             -- a mog against a practice bot ("win", "lose" or "random" for the player)
--   dev:Invoke("shot", "casual", "reveal") -- plays a mog camera shot/beat/"all" over the challenge pad ("shot" alone lists them)
--   dev:Invoke("regular", "PixelPete")   -- brings an NPC regular (name, key or 1-6) to you and starts a mog
--   dev:Invoke("regulars")                -- where each regular is and what it is doing
--   dev:Invoke("quest", "match", "Snake", "done") -- the quest board: "state", "unlock", "reset", "day" (+1 UTC day), "match", "mog"
--   dev:Invoke("uikit")                   -- opens the arcade kit gallery (client/UIKitGallery)
--   dev:Invoke("gift", "claim")          -- the daily gift: "state", "ready" (a counted match), "claim", "day" (+1 UTC day), "step" (n), "reset"
--   dev:Invoke("tournament", "go")        -- opens the mog tournament, signs you up and closes sign-up ("open", "join", "close", "state")
--   dev:Invoke("receipt", "TicketsSmall", "test-1") -- process a fake receipt
-- Every command takes an optional Player as its last argument; otherwise it
-- uses the first player in the server.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Analytics = require(script.Parent.Analytics)
local AnalyticsEvents = require(script.Parent.AnalyticsEvents)
local Catalog = require(game.ReplicatedStorage.Shared.Catalog)
local Config = require(game.ReplicatedStorage.Shared.Config)
local BoardService = require(script.Parent.BoardService)
local CosmeticAssets = require(script.Parent.CosmeticAssets)
local DataService = require(script.Parent.DataService)
local MogService = require(script.Parent.MogService)
local MogShots = require(game.ReplicatedStorage.Shared.MogShots)
local Net = require(game.ReplicatedStorage.Shared.Net)
local RegularService = require(script.Parent.RegularService)
local ShopService = require(script.Parent.ShopService)
local StationService = require(script.Parent.StationService)
local QuestService = require(script.Parent.QuestService)
local GiftService = require(script.Parent.GiftService)
local TournamentService = require(script.Parent.TournamentService)
local WheelService = require(script.Parent.WheelService)

local DevCommands = {}

local function pickPlayer(...): Player?
	for _, v in { ... } do
		if typeof(v) == "Instance" and v:IsA("Player") then
			return v
		end
	end
	return Players:GetPlayers()[1]
end

local function findStation(name: string): Model?
	for _, m in CollectionService:GetTagged("GameStation") do
		if m.Name == name then
			return m
		end
	end
	return nil
end

local commands = {}

function commands.tickets(amount: number?, ...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	DataService.addTickets(player, amount or 100, AnalyticsEvents.Dev)
	local p = DataService.get(player)
	return p and p.tickets
end

-- ("boardScore", "Snake", 12): records a score as if the server had validated it.
function commands.boardScore(game: string, score: number, ...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	local best = BoardService.record(player, game, score)
	return if best then ("new best %d (was %s)"):format(best.score, tostring(best.previous)) else "not a best"
end

-- ("mog", "lose"): starts a mog against a practice bot. The mode is the
-- player's result: "win", "lose" or "random".
function commands.mog(mode: string?, ...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	local playerMode = if mode == "win" then "lose" elseif mode == "lose" then "win" else "random"
	return if MogService.startPractice(player, playerMode) then "started" else "busy"
end

-- ("shot", "casual", "reveal"): plays a camera shot on your client over the challenge pad's two
-- marks (or a pair in front of you if the arena has no pad). The beat can be a beat name, a shot id
-- or "all" for the whole set in order. With no arguments it lists the sets and their beats.
function commands.shot(set: string?, beat: string?, ...)
	if not set then
		local out = {}
		for _, id in MogShots.SetIds do
			table.insert(out, id .. ": " .. table.concat(MogShots.beats(id), ","))
		end
		return table.concat(out, " | ")
	end
	if not MogShots.Sets[set] then
		return "no shot set " .. tostring(set) .. " (" .. table.concat(MogShots.SetIds, ", ") .. ")"
	end
	local want = beat or "all"
	if want ~= "all" and #MogShots.shotsFor(set, want) == 0 and not MogShots.get(set, want) then
		return "no beat or shot " .. tostring(want) .. " in " .. set
	end
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	local marks = MogService.padMarks()
	if not marks then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then
			return "no pad and no character"
		end
		local centre = root.Position + root.CFrame.LookVector * 10 - Vector3.new(0, 3, 0)
		local side = root.CFrame.RightVector * 2.6
		marks = { centre - side, centre + side }
	end
	Net.event("MogState"):FireClient(player, {
		kind = "devShot",
		set = set,
		beat = want,
		marks = { CFrame.new(marks[1]), CFrame.new(marks[2]) },
		seat = 1,
		winnerSeat = 1,
	})
	local seconds = 0
	local beats: { string } = if want == "all" then MogShots.beats(set) else { want }
	for _, b in beats do
		seconds += MogShots.beatSeconds(set, b, { role = "winner" })
	end
	return ("playing %s/%s (about %.1f s)"):format(set, want, seconds)
end

-- ("regular", "PixelPete"): the regular walks up (is placed in front of you) and the mog starts.
function commands.regular(which: any, ...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	return RegularService.devStart(player, which)
end

function commands.regulars()
	return RegularService.describe()
end

-- ("tournament", "go"): opens sign-up, joins you and closes it, so the bracket starts.
-- Also "open", "join", "close" and "state" (the default).
function commands.tournament(action: string?, ...)
	return TournamentService.dev(action or "state", pickPlayer(...))
end

-- ("uikit"): opens the arcade kit gallery on your client (every part, every state; client/UIKitGallery).
function commands.uikit(...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	player:SetAttribute("DevUIKit", os.clock())
	return "gallery opened"
end

-- ("quest", "state"): the quest board. Also "unlock" (game), "reset", "day" (shift the UTC day),
-- "match" (game, outcome) and "mog".
function commands.quest(action: string?, a: any?, b: any?, ...)
	return QuestService.dev(action or "state", pickPlayer(a, b, ...), if typeof(a) == "Instance" then nil else a, if typeof(b) == "Instance" then nil else b)
end

-- ("gift", "state"): the daily gift. Also "ready" (a counted match), "claim", "day" (shift the UTC day, shared with
-- the quest board), "step" (set the last stamp) and "reset".
function commands.gift(action: string?, a: any?, ...)
	local player = pickPlayer(a, ...)
	local result = GiftService.dev(action or "state", player, if typeof(a) == "Instance" then nil else a)
	if action == "day" then
		QuestService.dev("refresh", player) -- the shared day moved: the goals refill too
	end
	return result
end

function commands.seat(stationName: string, seatIndex: number?, ...)
	local player = pickPlayer(...)
	local station = findStation(stationName)
	if not player or not station then
		return "no player or no station named " .. tostring(stationName)
	end
	StationService.leave(player)
	return StationService.sitAt(station, seatIndex or 1, player)
end

function commands.stand(...)
	local player = pickPlayer(...)
	if player then
		StationService.leave(player)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Sit = false
		end
	end
	return "ok"
end

function commands.teleport(zoneName: string, ...)
	local player = pickPlayer(...)
	-- The live venue first, then the staged redesign (Workspace.VenueV2, before its cutover).
	local zone = nil
	for _, name in { "Venue", Config.Venue.StagedFolder } do
		local venue = workspace:FindFirstChild(name)
		zone = zone or (venue and venue:FindFirstChild(zoneName, true))
	end
	if not player or not player.Character or not zone then
		return "no player or no zone named " .. tostring(zoneName)
	end
	local cf: CFrame
	if zone:IsA("BasePart") then
		cf = zone.CFrame
	else
		local floor = zone:FindFirstChild("Floor", true)
		cf = if floor and floor:IsA("BasePart") then floor.CFrame else (zone :: any):GetPivot()
	end
	player.Character:PivotTo(CFrame.new(cf.Position + Vector3.new(0, 5, 0)))
	return "ok"
end

function commands.state(...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return ("%s: store=%s tickets=%s inGame=%s seat=%s"):format(
		player.Name,
		DataService.activeStoreName(),
		tostring(player:GetAttribute("Tickets")),
		tostring(player:GetAttribute("InGame")),
		if seat then seat:GetFullName() else "none"
	)
end

function commands.profile(...)
	local player = pickPlayer(...)
	local p = player and DataService.get(player)
	if not player or not p then
		return "no player or profile"
	end
	return HttpService:JSONEncode({
		session = DataService.sessionId(player),
		canSave = DataService.canSave(player),
		temporary = DataService.isTemporary(player),
		profile = p,
	})
end

function commands.resetProfile(...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	return DataService.resetProfile(player)
end

function commands.restricted(on: boolean?, ...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	ShopService.setRestricted(player, on ~= false)
	return "restricted=" .. tostring(on ~= false)
end

function commands.clearInventory(...)
	local player = pickPlayer(...)
	local p = player and DataService.get(player)
	if not player or not p then
		return "no player or profile"
	end
	table.clear(p.inventory)
	table.clear(p.equipped)
	DataService.push(player)
	return "cleared"
end

function commands.forceRarity(rarity: string, ...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	WheelService.forceRarity(player, rarity)
	return "next spin: " .. tostring(rarity)
end

function commands.cosmetics()
	return table.concat(CosmeticAssets.report(Catalog.Items), "\n")
end

function commands.grant(itemId: string, ...)
	local player = pickPlayer(...)
	local p = player and DataService.get(player)
	if not player or not p then
		return "no player or profile"
	end
	if not Catalog.get(itemId) then
		return "no catalog item " .. tostring(itemId)
	end
	p.inventory[itemId] = true
	DataService.push(player)
	return "granted " .. itemId
end

function commands.events()
	return HttpService:JSONEncode(Analytics.recent())
end

function commands.receipt(productKey: string, purchaseId: any, ...)
	local player = pickPlayer(purchaseId, ...)
	if not player then
		return "no player"
	end
	if type(purchaseId) ~= "string" then
		purchaseId = nil
	end
	return ShopService.testReceipt(player, productKey, purchaseId or ("test-" .. os.time()))
end

function DevCommands.start()
	if not RunService:IsStudio() then
		return
	end
	local hook = Instance.new("BindableFunction")
	hook.Name = "DevCommands"
	hook.OnInvoke = function(command: string, ...)
		local fn = commands[command]
		if not fn then
			return "unknown command " .. tostring(command)
		end
		return fn(...)
	end
	hook.Parent = game:GetService("ServerStorage")
end

return DevCommands
