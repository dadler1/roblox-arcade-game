--!nonstrict
-- The ball pit's one server job (card ball-pit): count visits for analytics. Free play: this module never touches tickets,
-- items, quests or any remote, and shows no prompt. A poll every Config.BallPit.VisitPollSeconds (24 bounding-box checks) logs
-- BallPitVisit once per session when a player first stands inside the kerb, and BallPitSeconds (the whole in-pit time) when
-- they leave the server. The pit itself is BallPitBuild's, the balls and splash are each client's own.

local Players = game:GetService("Players")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local BallPitPlan = require(Shared.BallPitPlan)
local VenueLayout = require(Shared.VenueLayout)
local Analytics = require(script.Parent.Analytics)

local BallPitService = {}

local visits: { [Player]: any } = {}

local function bucket(player: Player): string
	local ok, name = pcall(Analytics.bucket, player)
	return if ok then name else "under20m"
end

-- One poll for one player: `inside` is whether they stand in the pit, `dt` the seconds since the last poll.
function BallPitService.step(player: Player, inside: boolean, dt: number)
	local visit = visits[player]
	if not visit then
		visit = BallPitPlan.newVisit()
		visits[player] = visit
	end
	if visit.step(inside, dt) then
		Analytics.custom(player, "BallPitVisit", 1, bucket(player))
	end
end

-- The player's last word, as they leave the server (nothing is logged for someone who never went in).
function BallPitService.leave(player: Player)
	local visit = visits[player]
	visits[player] = nil
	if visit and visit.visited then
		Analytics.custom(player, "BallPitSeconds", math.max(1, math.floor(visit.seconds + 0.5)), bucket(player))
	end
end

function BallPitService.start()
	if not Config.BallPit.Enabled then
		return
	end
	local entry = VenueLayout.get(Config.Venue.Layout).ballPit
	if not entry then
		return
	end
	local g = BallPitPlan.geometry(entry)
	Players.PlayerRemoving:Connect(BallPitService.leave)
	task.spawn(function()
		local dt = Config.BallPit.VisitPollSeconds
		while true do
			task.wait(dt)
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local root = character and character:FindFirstChild("HumanoidRootPart")
				local inside = root ~= nil and BallPitPlan.inInner(g, root.Position.X, root.Position.Z)
				if inside or visits[player] then
					BallPitService.step(player, inside, dt)
				end
			end
		end
	end)
end

return BallPitService
