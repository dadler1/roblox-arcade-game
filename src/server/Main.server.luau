--!strict
-- Server entry point.

local Players = game:GetService("Players")

require(game.ReplicatedStorage.Shared.Net) -- creates the remotes first

local Venue = require(script.Parent.Venue)
local DataService = require(script.Parent.DataService)
local StationService = require(script.Parent.StationService)
local WheelService = require(script.Parent.WheelService)
local CosmeticService = require(script.Parent.CosmeticService)
local ShopService = require(script.Parent.ShopService)
local SnackService = require(script.Parent.SnackService)

Players.CharacterAutoLoads = true

Venue.ensure()
DataService.start()
StationService.start()
WheelService.start()
CosmeticService.start()
ShopService.start()
SnackService.start()

-- Studio-only test hook: ServerStorage.DevCommands:Invoke("tickets", player, 500)
if game:GetService("RunService"):IsStudio() then
	local hook = Instance.new("BindableFunction")
	hook.Name = "DevCommands"
	hook.OnInvoke = function(command: string, player: Player, amount: number?)
		if command == "tickets" then
			DataService.addTickets(player, amount or 100)
			local p = DataService.get(player)
			return p and p.tickets
		end
		return nil
	end
	hook.Parent = game:GetService("ServerStorage")
end
