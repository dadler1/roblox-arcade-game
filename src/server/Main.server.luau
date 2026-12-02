--!nonstrict
-- Server entry point.

local Players = game:GetService("Players")

require(game.ReplicatedStorage.Shared.Net) -- creates the remotes first

local Venue = require(script.Parent.Venue)
local Analytics = require(script.Parent.Analytics)
local Telemetry = require(script.Parent.Telemetry)
local DataService = require(script.Parent.DataService)
local StationService = require(script.Parent.StationService)
local WheelService = require(script.Parent.WheelService)
local CosmeticService = require(script.Parent.CosmeticService)
local ShopService = require(script.Parent.ShopService)
local SnackService = require(script.Parent.SnackService)
local BoardService = require(script.Parent.BoardService)
local MogService = require(script.Parent.MogService)
local RegularService = require(script.Parent.RegularService)
local SeatDress = require(script.Parent.SeatDress)
local BumperCarService = require(script.Parent.BumperCarService)
local TournamentService = require(script.Parent.TournamentService)
local AuraService = require(script.Parent.AuraService)
local MasteryService = require(script.Parent.MasteryService)
local QuestService = require(script.Parent.QuestService)
local GiftService = require(script.Parent.GiftService)
local PetMilestoneService = require(script.Parent.PetMilestoneService)
local PerkService = require(script.Parent.PerkService)
local SettingsService = require(script.Parent.SettingsService)
local WheelShowcaseService = require(script.Parent.WheelShowcaseService)
local BallPitService = require(script.Parent.BallPitService)
local VenueRemovals = require(script.Parent.VenueRemovals)
local DevCommands = require(script.Parent.DevCommands)

Players.CharacterAutoLoads = true

Venue.ensure()
VenueRemovals.apply(nil, function(v) -- R-0068, R-0075: the stadium and the ball pit are off for launch (their switches); this moves a saved model away
	return require(script.Parent.VenueV2).closeBowl(v)
end)
Analytics.start() -- before DataService, so it sees every profile load
Telemetry.start() -- before DataService too: its leave handler runs while the profile still exists (off unless Config.Telemetry.Enabled)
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
TournamentService.start()
QuestService.start()
MasteryService.start() -- Mastery levels from counted finishes (prestige only; no tickets, no aura)
GiftService.start()
PetMilestoneService.start() -- the Pet Book goals' PetMilestoneClaim remote (R-0084): one-time tickets by pets owned
PerkService.start()
SettingsService.start() -- the settings panel's SaveSettings remote (R-0083): writes profile.settings only
WheelShowcaseService.start() -- the prize pedestals beside the Prize Hall wheel
BallPitService.start() -- counts ball pit visits for analytics (the pit is built by Venue.ensure)

-- Studio-only playtest shortcuts (see DevCommands.luau)
DevCommands.start()
