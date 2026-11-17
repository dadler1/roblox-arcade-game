--!nonstrict
-- Server entry point.

local Players = game:GetService("Players")

require(game.ReplicatedStorage.Shared.Net) -- creates the remotes first
local Config = require(game.ReplicatedStorage.Shared.Config)

local Venue = require(script.Parent.Venue)
local Analytics = require(script.Parent.Analytics)
local DataService = require(script.Parent.DataService)
local StationService = require(script.Parent.StationService)
local WheelService = require(script.Parent.WheelService)
local CosmeticService = require(script.Parent.CosmeticService)
local ShopService = require(script.Parent.ShopService)
local SnackService = require(script.Parent.SnackService)
local BoardService = require(script.Parent.BoardService)
local MogService = require(script.Parent.MogService)
local RegularService = require(script.Parent.RegularService)
local DanceService = require(script.Parent.DanceService)
local SeatDress = require(script.Parent.SeatDress)
local BumperCarService = require(script.Parent.BumperCarService)
local TournamentService = require(script.Parent.TournamentService)
local AuraService = require(script.Parent.AuraService)
local MasteryService = require(script.Parent.MasteryService)
local QuestService = require(script.Parent.QuestService)
local GiftService = require(script.Parent.GiftService)
local PerkService = require(script.Parent.PerkService)
local WheelShowcaseService = require(script.Parent.WheelShowcaseService)
local BallPitService = require(script.Parent.BallPitService)
local DevCommands = require(script.Parent.DevCommands)

Players.CharacterAutoLoads = true

Venue.ensure()
Analytics.start() -- before DataService, so it sees every profile load
DataService.start()
StationService.start()
WheelService.start()
CosmeticService.start()
ShopService.start()
SnackService.start()
BoardService.start()
MogService.start()
AuraService.start() -- the passive tick and the Aura attribute; battles and placings reach it through MogService and TournamentService
RegularService.start()
SeatDress.start() -- the "Sit" prompts on the couches and poufs
BumperCarService.start() -- the free bumper cars of the Sky Climb atrium (R-0044): wires the tagged cars and bays, if the venue has them
if Config.Venue.WestLounge then
	DanceService.start() -- the Show Lounge's DJ and dancers (the client moves their joints); retired by R-0026, so off (no Workspace.Dancers)
end
TournamentService.start()
QuestService.start()
MasteryService.start() -- Mastery levels from counted finishes (prestige only; no tickets, no aura)
GiftService.start()
PerkService.start()
WheelShowcaseService.start() -- the prize pedestals beside the Prize Hall wheel
BallPitService.start() -- counts ball pit visits for analytics (the pit is built by Venue.ensure)

-- Studio-only playtest shortcuts (see DevCommands.luau)
DevCommands.start()
