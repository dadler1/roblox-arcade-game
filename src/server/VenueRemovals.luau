--!nonstrict
-- Launch removals (R-0068 stadium, R-0075 ball pit). At server start, with a switch off, the saved venue's model moves to
-- ServerStorage (kept, not destroyed, so the switch brings it back) and the stadium's floor hole is closed with a plain floor.
-- The place file does not change: a play session never saves it. Call apply() after Venue.ensure().

local ServerStorage = game:GetService("ServerStorage")

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Rules = require(Shared.VenueRemovals)

local VenueRemovals = {}

local STORE = "RemovedVenueParts"

local function store(home: Instance): Instance
	local folder = home:FindFirstChild(STORE)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = STORE
		folder.Parent = home
	end
	return folder
end

-- Moves `model` to ServerStorage; a second model of the same name replaces the one kept earlier.
local function stash(model: Instance, home: Instance)
	local folder = store(home)
	local kept = folder:FindFirstChild(model.Name)
	if kept then
		kept:Destroy()
	end
	model.Parent = folder
end

-- Returns the names of the models it moved. `venue` defaults to Workspace.Venue; `closeBowl` is VenueV2.closeBowl (passed in
-- by Main.server so this module does not load the whole venue builder in tests). `home` is ServerStorage (tests pass a folder).
function VenueRemovals.apply(venue: Instance?, closeBowl: ((Instance) -> any)?, home: Instance?): { string }
	local keep = home or ServerStorage
	local v = venue or workspace:FindFirstChild("Venue")
	local moved = {}
	if not v then
		return moved
	end
	if not Rules.arenaOn(Config) then
		local arcade = v:FindFirstChild("Arcade") or v:FindFirstChild("ArcadeWing")
		local arena = arcade and arcade:FindFirstChild("MogArena")
		if arena then
			stash(arena, keep)
			table.insert(moved, "MogArena")
			if closeBowl then
				closeBowl(v)
			end
		end
	end
	if not Rules.ballPitOn(Config) then
		local pit = v:FindFirstChild("BallPit")
		if pit then
			stash(pit, keep)
			table.insert(moved, "BallPit")
		end
	end
	return moved
end

return VenueRemovals
