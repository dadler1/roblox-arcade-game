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
--   dev:Invoke("teleport", "SnackBar")      -- teleport into a venue zone
--   dev:Invoke("state")                     -- a one-line status summary
-- Every command takes an optional Player as its last argument; otherwise it
-- uses the first player in the server.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DataService = require(script.Parent.DataService)
local StationService = require(script.Parent.StationService)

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
	DataService.addTickets(player, amount or 100)
	local p = DataService.get(player)
	return p and p.tickets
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
	local venue = workspace:FindFirstChild("Venue")
	local zone = venue and venue:FindFirstChild(zoneName, true)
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
	return ("%s: tickets=%s inGame=%s seat=%s"):format(
		player.Name,
		tostring(player:GetAttribute("Tickets")),
		tostring(player:GetAttribute("InGame")),
		if seat then seat:GetFullName() else "none"
	)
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
