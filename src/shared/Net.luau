--!nonstrict
-- All remotes live in ReplicatedStorage.Remotes. The server creates them;
-- clients wait for them by name.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

-- Reliable events (server <-> client)
Net.Events = {
	"StationState", -- server -> client: waiting panel / cleared
	"LeaveSeat", -- client -> server
	"MatchStart", -- server -> client: game type, players, initial state
	"MatchState", -- server -> client: turn-based state or arcade snapshot
	"MatchInput", -- client -> server: a move or arcade input
	"MatchResult", -- server -> client: results panel
	"Profile", -- server -> client: tickets, inventory, equipped, boost
	"Equip", -- client -> server
	"Announce", -- server -> all: system chat line
	"WheelResult", -- server -> client: spin outcome to animate
	"VenueWheelSpin", -- server -> all: turn the lobby wheel (no payload)
	"VenueWheelWin", -- server -> all: Legendary win text for the lobby wheel sign
	"Notice", -- server -> client: short toast
	"SnackUsed", -- server -> client: play the eat/drink sound
	"PlayAgain", -- client -> server: no payload sits back down at the last single-player cabinet; Net.PracticeNow while seated alone at a co-op practice game is "Play with bot" (R-0078: start practice now)
	"BoardData", -- server -> client: the cabinet score boards (today and all-time top lists)
	"MogChallenge", -- client -> server: challenge a player (their UserId)
	"MogRespond", -- client -> server: answer a challenge (challenger UserId, accept)
	"MogPick", -- client -> server: a Timing Clash stop: the round number only, never a time, position or score (the name is from the retired rock-paper-scissors pick)
	"MogLeave", -- client -> server: leave the mog (or take back a challenge)
	"MogReport", -- client -> server: report the other player (UserId, preset reason)
	"MogSetting", -- client -> server: Battles off on or off (a boolean), or { battlesOff, hideAura, boardOptIn } switches
	"MogSlot", -- client -> server: equip an emote in a move slot (slot, item id or nil)
	"MogBlocked", -- client -> server: the Roblox block list (UserIds)
	"MogSkip", -- client -> server: press Skip during the intro or the winner moment (no payload; the server needs both players)
	"MogRematchVote", -- client -> server: yes (true) or no (false) to a rematch while the end is showing
	"MogShow", -- server -> nearby clients: the public view of a tournament battle (names, the score, the stops from the round result on)
	"MogState", -- server -> client: challenge, read, reveal and end messages
	"TournamentJoin", -- client -> server: join (true) or leave (false) the mog tournament
	"TournamentState", -- server -> client: the tournament's phase, timer and this player's place in it
	"QuestRequest", -- client -> server: send my goals (no payload)
	"QuestSwap", -- client -> server: swap the goal in this slot (slot number)
	"QuestState", -- server -> client: my goals, and what just changed (progress, done, new goal, tickets)
	"GiftRequest", -- client -> server: send my daily gift (no payload)
	"GiftClaim", -- client -> server: claim today's gift (no payload; the server decides the amount)
	"GiftState", -- server -> client: my gift calendar, and whether it just became ready or was just claimed
	"MasteryRequest", -- client -> server: send my Mastery (no payload)
	"MasteryTitle", -- client -> server: show this earned title in my Mastery list (an id, or "" for none; the server checks it is earned)
	"MasteryState", -- server -> client: my Mastery list (levels, titles, today's XP) and, after a match, what it just earned
	"PlayTogether", -- client -> server: yes (true) or no (false) to "Play again together" after a two-human match; server -> client: { state = "partnerReady" | "waiting" | "start" | "ended" } (R-0082)
	"SetPityTarget", -- client -> server: the pick meter's target (a Legendary pet id, or "" for none); the server checks it (fair-claws)
	"PetMilestoneClaim", -- client -> server: claim a Pet Book goal (its id string only; the server counts the pets and decides the amount, R-0084)
	"PetMilestoneResult", -- server -> client: { id, tickets } after a claim, or { id, refused = reason } ("claimed", "short", "id", "saving", "error")
	"SaveSettings", -- client -> server: a settings patch { music, sfx, ambience, calmMotion, cameraMode, haptics } (SettingsRules; no answer)
	"TelemetryReport", -- client -> server: a sampled client's device or perf numbers (live telemetry P2; ignored while Config.Telemetry.ClientReports is false)
}

-- Unreliable events for high-rate arcade snapshots
Net.Unreliable = {
	"ArcadeFrame", -- server -> client
	"ArcadeInput", -- client -> server
}

Net.Functions = {
	"SpinWheel", -- client -> server: returns ok, message
	"GetShop", -- client -> server: product availability for this player
	"BuyProduct", -- client -> server: prompts a purchase
	"BuySnack", -- client -> server: buy a snack bar item with tickets
}

-- The one argument the waiting panel sends with PlayAgain for "Play with bot" (R-0078). A results card's Play Again sends none, so
-- an old card tapped while seated cannot start practice.
Net.PracticeNow = "practiceNow"

local folder: Folder

if RunService:IsServer() then
	local existing = ReplicatedStorage:FindFirstChild("Remotes")
	if existing then
		existing:Destroy()
	end
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in Net.Events do
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = folder
	end
	for _, name in Net.Unreliable do
		local r = Instance.new("UnreliableRemoteEvent")
		r.Name = name
		r.Parent = folder
	end
	for _, name in Net.Functions do
		local r = Instance.new("RemoteFunction")
		r.Name = name
		r.Parent = folder
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

function Net.event(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

function Net.unreliable(name: string): UnreliableRemoteEvent
	return folder:WaitForChild(name) :: UnreliableRemoteEvent
end

function Net.func(name: string): RemoteFunction
	return folder:WaitForChild(name) :: RemoteFunction
end

return Net
