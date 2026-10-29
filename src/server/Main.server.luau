--!nonstrict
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
local DevCommands = require(script.Parent.DevCommands)

Players.CharacterAutoLoads = true

Venue.ensure()
DataService.start()
StationService.start()
WheelService.start()
CosmeticService.start()
ShopService.start()
SnackService.start()

-- Studio-only playtest shortcuts (see DevCommands.luau)
DevCommands.start()
