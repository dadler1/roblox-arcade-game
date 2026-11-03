-- The idle stand-in's rules (docs/cards/aura-private-arena.md, src/shared/AuraStandIn): who may have one, what it
-- is made of, where it stands and when it goes.

local roblox = require("@lune/roblox")
local fs = require("@lune/fs")

local Vector3, CFrame = roblox.Vector3, roblox.CFrame

return function(t)
	local Stand = t.load("src/shared/AuraStandIn.luau")
	local Config = t.load("src/shared/Config.luau")

	-- What is stripped -------------------------------------------------------------------------------------------
	for _, class in
		{
			"Script",
			"LocalScript",
			"ModuleScript",
			"Sound",
			"ProximityPrompt",
			"BillboardGui",
			"SurfaceGui",
			"Tool",
			"ForceField",
			"ParticleEmitter",
			"Trail",
			"PointLight",
			"AlignPosition",
		}
	do
		t.check(class .. " is taken off the clone", Stand.shouldStrip(class))
	end
	for _, class in { "Part", "MeshPart", "Humanoid", "Animator", "Accessory", "Shirt", "Pants", "Decal", "Motor6D", "Attachment", "SpecialMesh", "BodyColors" } do
		t.check(class .. " stays on the clone", not Stand.shouldStrip(class))
	end
	t.check(
		"the clone touches nothing and cannot be queried",
		Stand.PartProps.CanCollide == false and Stand.PartProps.CanQuery == false and Stand.PartProps.CanTouch == false
	)
	t.equal("only the root is anchored, so the limbs can play the idle animation", Stand.AnchorOnly, "HumanoidRootPart")
	t.check("(an anchored limb would freeze the stand-in in its last pose)", Stand.PartProps.Anchored == nil)

	-- Eligibility -------------------------------------------------------------------------------------------------------
	local function facts(changes)
		local f = { enabled = true, inGame = false, entrant = false, hasStandIn = false, bodyReady = true, active = 0, max = 12 }
		for k, v in changes or {} do
			f[k] = v
		end
		return f
	end
	t.check("an ordinary player gets one", (Stand.eligible(facts())))
	local ok, why = Stand.eligible(facts({ enabled = false }))
	t.check("switched off: none", not ok and why == "off")
	ok, why = Stand.eligible(facts({ inGame = true }))
	t.check("a player at a cabinet is not eligible", not ok and why == "ingame")
	ok, why = Stand.eligible(facts({ entrant = true }))
	t.check("a tournament entrant is not eligible", not ok and why == "entrant")
	ok, why = Stand.eligible(facts({ hasStandIn = true }))
	t.check("one per player", not ok and why == "has")
	ok, why = Stand.eligible(facts({ bodyReady = false }))
	t.check("no body, no stand-in", not ok and why == "body")
	ok, why = Stand.eligible(facts({ active = 12 }))
	t.check("the cap is hard", not ok and why == "cap")
	t.check("the cap is two per ring at most", Config.AuraStandIn.MaxActive <= 2 * Config.AuraRooms.MaxRooms)

	-- Where it stands -----------------------------------------------------------------------------------------------------
	local standing = CFrame.new(10, 5, 20)
	t.check("a standing player returns exactly where they were", Stand.standSpot(standing, false, 3) == standing)
	local seated = CFrame.lookAt(Vector3.new(10, 5, 20), Vector3.new(10, 5, 10)) -- looks along -Z
	local out = Stand.standSpot(seated, true, 3)
	t.check(
		"a seated player steps 3 studs forward of the seat, flat",
		math.abs(out.Position.Z - 17) < 1e-6 and math.abs(out.Position.X - 10) < 1e-6 and math.abs(out.Position.Y - 5) < 1e-6
	)
	t.check("...still facing the way they faced", out.LookVector.Z < -0.99)
	local straightUp = CFrame.lookAt(Vector3.new(0, 5, 0), Vector3.new(0, 15, 0.0001))
	t.check("a degenerate facing still gives a finite spot", (Stand.standSpot(straightUp, true, 3).Position - Vector3.zero).Magnitude < 10)

	-- The aura score it shows ---------------------------------------------------------------------------------------------------
	t.equal("a whole score is kept", Stand.frozenAura(42), 42)
	t.equal("a fraction is floored", Stand.frozenAura(42.9), 42)
	t.equal("no score yet: none", Stand.frozenAura(nil), nil)
	t.equal("NaN is none", Stand.frozenAura(0 / 0), nil)
	t.equal("text is none", Stand.frozenAura("5"), nil)
	t.equal("the tag reads the AuraValue attribute", Stand.AuraAttribute, "AuraValue")

	-- The book ------------------------------------------------------------------------------------------------------------------------
	local book = Stand.newBook(2)
	t.check("add one", book:add(1, "a") and book:has(1) and book:count() == 1)
	t.check("not twice", not book:add(1, "again"))
	t.check("add another", book:add(2, "b") and book:count() == 2)
	t.check("the cap holds", not book:add(3, "c") and not book:has(3))
	t.equal("remove returns the entry", book:remove(1), "a")
	t.check("removing twice is harmless", book:remove(1) == nil and book:count() == 1)
	t.check("a freed place can be used", book:add(3, "c") and #book:ids() == 2)

	-- When it goes ---------------------------------------------------------------------------------------------------------------------
	local function remove(changes)
		local f = { ownerPresent = true, inBattle = false, pendingReturn = false, idleFor = 0, grace = 3, pendingMax = 18 }
		for k, v in changes or {} do
			f[k] = v
		end
		return Stand.shouldRemove(f)
	end
	local r, reason = remove({ ownerPresent = false, inBattle = true })
	t.check("the owner left: gone at once, whatever else", r and reason == "gone")
	t.check("a battle holds it", not (remove({ inBattle = true, idleFor = 999 })))
	t.check("a fresh gap does not remove it", not (remove({ idleFor = 2 })))
	r, reason = remove({ idleFor = 3.5 })
	t.check("an orphan goes after the grace", r and reason == "orphan")
	t.check("a pending return (died or reset) waits for the respawn", not (remove({ pendingReturn = true, idleFor = 10 })))
	r, reason = remove({ pendingReturn = true, idleFor = 19 })
	t.check("...but not forever", r and reason == "expired")

	-- No ticket can come from a stand-in or a ring (the card changes no economy) --------------------------------------------------------
	for _, path in { "src/shared/AuraStandIn.luau", "src/shared/AuraRoomPlan.luau", "src/server/AuraRooms.luau" } do
		local source = fs.readFile(path)
		t.check(
			path .. " never touches tickets, saved data or purchases",
			not string.find(source, "addTickets", 1, true)
				and not string.find(source, "DataService", 1, true)
				and not string.find(source, "MarketplaceService", 1, true)
		)
	end
	local rooms = fs.readFile("src/server/AuraRooms.luau")
	t.check(
		"the stand-in gets no gui of its own (the client draws the aura tag from AuraValue)",
		not string.find(rooms, 'Instance.new("BillboardGui")', 1, true) and not string.find(rooms, 'Instance.new("SurfaceGui")', 1, true)
	)
	t.check("rings are never put in Workspace.Venue", not string.find(rooms, '"Venue"', 1, true) and not string.find(rooms, "workspace.Venue", 1, true))
end
