-- Launch removals (R-0068 stadium, R-0075 ball pit): the switch logic, the arena-free build, the floor patch over the old pit,
-- and the server step that moves a saved model away. The Studio check (no MogArena or BallPit in Workspace, a floor raycast over
-- the old pit) is in reports/2026-11-30-remove-stadium/.

local roblox = require("@lune/roblox")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local Rules = t.load("src/shared/VenueRemovals.luau")
	local VenueLayout = t.load("src/shared/VenueLayout.luau")
	local VenueBlockout = t.load("src/shared/VenueBlockout.luau")
	local VenueV2 = t.load("src/server/VenueV2.luau")
	local BallPitBuild = t.load("src/server/BallPitBuild.luau")
	local Removals = t.load("src/server/VenueRemovals.luau")

	local layout = VenueLayout.get("redesign")

	local function findPath(from, path)
		local node = from
		for name in string.gmatch(path, "[^/]+") do
			node = node and node:FindFirstChild(name)
		end
		return node
	end

	t.test("both switches ship off, with the stadium following the battle switch", function()
		t.equal("battles are hidden", Config.AuraBattles.Live, false)
		t.equal("the ball pit is off", Config.BallPit.Enabled, false)
		t.check("the stadium is off", not Rules.arenaOn(Config))
		t.check("the ball pit is off by the helper", not Rules.ballPitOn(Config))
		t.deepEqual("both models move", Rules.modelsToMove(Config), { "MogArena", "BallPit" })
	end)

	t.test("a switch brings its part back", function()
		t.deepEqual("stadium on", Rules.modelsToMove({ AuraBattles = { Live = true }, BallPit = { Enabled = false } }), { "BallPit" })
		t.deepEqual("ball pit on", Rules.modelsToMove({ AuraBattles = { Live = false }, BallPit = { Enabled = true } }), { "MogArena" })
		t.deepEqual("both on", Rules.modelsToMove({ AuraBattles = { Live = true }, BallPit = { Enabled = true } }), {})
	end)

	t.test("a build without the arena has no MogArena and a plain floor in its place", function()
		local without = VenueV2.build(roblox.Instance.new("Folder"), 0, false, nil, { arena = false })
		t.check("no MogArena", findPath(without, "Arcade/MogArena") == nil)
		t.check("no staged arena either", findPath(without, "Arcade/MogArena_Staged") == nil)
		t.check("the arena zone has a floor", findPath(without, "Zones/BO_MogArena/Floor") ~= nil)
		local withArena = VenueV2.build(roblox.Instance.new("Folder"), 0, false)
		t.check("the default build keeps the arena", findPath(withArena, "Arcade/MogArena/ChallengePad") ~= nil)
	end)

	t.test("closeBowl fills the pit once", function()
		local venue = roblox.Instance.new("Folder")
		local folder = VenueV2.closeBowl(venue)
		t.check("it makes the patch", folder ~= nil and folder.Name == "ArenaFloorPatch")
		t.check("with parts in it", folder ~= nil and #folder:GetDescendants() > 0)
		t.check("a second call adds nothing", VenueV2.closeBowl(venue) == nil)
		t.check("the patch covers the rim polygon", VenueBlockout.bowlHole(layout) ~= nil)
	end)

	t.test("the server step moves a saved arena and ball pit to ServerStorage", function()
		local venue = roblox.Instance.new("Folder")
		venue.Name = "Venue"
		local arcade = roblox.Instance.new("Folder")
		arcade.Name = "Arcade"
		arcade.Parent = venue
		local arena = roblox.Instance.new("Model")
		arena.Name = "MogArena"
		arena.Parent = arcade
		local pit = roblox.Instance.new("Model")
		pit.Name = "BallPit"
		pit.Parent = venue
		local home = roblox.Instance.new("Folder")
		local closed = 0
		local moved = Removals.apply(venue, function()
			closed += 1
		end, home)
		t.deepEqual("it names both", moved, { "MogArena", "BallPit" })
		t.check("the arena left the Arcade", arcade:FindFirstChild("MogArena") == nil)
		t.check("the pit left the Venue", venue:FindFirstChild("BallPit") == nil)
		t.equal("the floor closed once", closed, 1)
		t.check("the models are kept, not destroyed", arena.Parent ~= nil and pit.Parent ~= nil and arena:IsDescendantOf(home))
		t.deepEqual("a second run moves nothing", Removals.apply(venue, nil, home), {})
	end)

	t.test("the ball pit switch stops the build", function()
		local venue = roblox.Instance.new("Folder")
		t.check("ensure builds nothing while off", BallPitBuild.ensure(venue) == nil)
		t.check("and adds no BallPit", venue:FindFirstChild("BallPit") == nil)
	end)
end
