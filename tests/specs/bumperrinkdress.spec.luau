--!nonstrict
-- The bumper rink built into the world (src/server/BumperRinkDress.luau, card bumper-cars R-0044, phase P3): every part carries its plan
-- prop id and the counts match the plan (AC18), the cars are what BumperCarService wires (AC1), nothing walkable hangs below the door
-- clearance (AC17), the keep-out is invisible and in its own group (AC5), the colours are palette tokens (AC15), no GUI, beam or reward
-- code (AC11, AC18), the Sky door opens, and a second ensure adds nothing.

local roblox = require("@lune/roblox")
local Vector3 = roblox.Vector3
local Enum = roblox.Enum

return function(t)
	t.tag("bumper")

	local Config = t.load("src/shared/Config.luau")
	local Plan = t.load("src/shared/BumperRinkPlan.luau")
	local Palette = t.load("src/shared/VenuePalette.luau")
	local Dress = t.load("src/server/BumperRinkDress.luau")
	local cfg = Config.BumperCars
	cfg.Enabled = true -- off for launch; this spec builds the rink, so it switches the ride on

	local function venueWithPanel()
		local venue = roblox.Instance.new("Folder")
		venue.Name = "Venue"
		local shell = roblox.Instance.new("Folder")
		shell.Name = "Shell"
		shell.Parent = venue
		local panel = roblox.Instance.new("Part")
		panel.Name = "SkyDoorPanel"
		panel.Parent = shell
		return venue, shell
	end

	local function countProps(rink)
		local counts = {}
		for _, d in rink:GetDescendants() do
			if d:IsA("BasePart") then
				local id = d:GetAttribute("Prop")
				counts[id or "?"] = (counts[id or "?"] or 0) + 1
			end
		end
		return counts
	end

	local venue = venueWithPanel()
	local storage = roblox.Instance.new("Folder") -- stands in for ServerStorage
	local function noKit()
		return nil -- no ArcadeKit in the test: the plain shapes stand in for the meshes
	end
	local rink = Dress.ensure(venue, noKit, storage)

	t.test("the rink is built into the venue", function()
		t.check("ensure returns the model", rink ~= nil and rink.Name == Plan.Folder and rink.Parent == venue)
		t.check("a second ensure returns the same model", Dress.ensure(venue, noKit, storage) == rink)
		local template = storage:FindFirstChild(Plan.CarTemplate)
		t.check(
			"the car template is in storage, with no Bay and no tag",
			template ~= nil and template:GetAttribute("Bay") == nil and not tostring(template:GetAttribute("__tags") or ""):find(cfg.CarTag, 1, true)
		)
		t.check(
			"the template is a whole car",
			template:FindFirstChild("Puck") ~= nil
				and template:FindFirstChild("Seat"):IsA("VehicleSeat")
				and template.PrimaryPart == template:FindFirstChild("Puck")
		)
		t.equal("a second ensure keeps one template", #storage:GetChildren(), 1)
		local models = 0
		for _, c in venue:GetChildren() do
			if c.Name == Plan.Folder then
				models += 1
			end
		end
		t.equal("there is one rink", models, 1)
	end)

	t.test("every prop has the plan's parts and lights", function()
		local counts = countProps(rink)
		local planned = 0
		for _, prop in Plan.Props do
			t.equal(prop.id .. " parts", counts[prop.id] or 0, prop.parts)
			planned += prop.parts
		end
		t.equal("no part belongs to no prop", counts["?"], nil)
		local lights, guis, beams, emitters = 0, 0, 0, 0
		for _, d in rink:GetDescendants() do
			if d:IsA("Light") then
				lights += 1
			elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") or d:IsA("ScreenGui") then
				guis += 1
			elseif d:IsA("Beam") then
				beams += 1
			elseif d:IsA("ParticleEmitter") then
				emitters += 1
			end
		end
		local parts, planLights = Plan.totals()
		t.equal("the parts are the plan's total", planned, parts)
		t.check(("the rink stays under the part cap (%d of %d)"):format(parts, cfg.PartCap), parts <= cfg.PartCap)
		t.equal("two lights", lights, planLights)
		t.check("the lights stay under the cap", lights <= cfg.LightCap)
		t.equal("no SurfaceGui or any other GUI (the budget is full)", guis, 0)
		t.equal("no Beam", beams, Plan.Budget.beams)
		t.equal("no emitter in the venue's build (the spark pool is the client's)", emitters, 0)
		for _, d in rink:GetDescendants() do
			if d:IsA("Light") then
				t.check("the light casts no shadow", d.Shadows == false)
			end
		end
	end)

	t.test("the cars are what BumperCarService wires", function()
		for _, bay in Plan.Bays do
			local car = rink:FindFirstChild("Car" .. bay.index)
			t.check("car " .. bay.index .. " exists", car ~= nil)
			if car then
				t.equal("car " .. bay.index .. " Bay attribute", car:GetAttribute("Bay"), bay.index)
				t.equal("car " .. bay.index .. " tint", car:GetAttribute("Tint"), bay.tint)
				local puck, seat, body, glow = car:FindFirstChild("Puck"), car:FindFirstChild("Seat"), car:FindFirstChild("Body"), car:FindFirstChild("Glow")
				t.check("car has a Puck, a VehicleSeat Seat, a Body and a Glow", puck and seat and seat:IsA("VehicleSeat") and body and glow)
				t.equal("four parts", #car:GetDescendants() - 3, 4) -- the three welds are descendants too
				t.check("the Puck is the PrimaryPart", car.PrimaryPart == puck)
				t.check("the Puck stands at the bay's home", (puck.CFrame.Position - Vector3.new(bay.car.x, bay.car.y, bay.car.z)).Magnitude < 1e-3)
				t.check("the Puck is the collider", puck.CanCollide and puck.Transparency == 1)
				t.check("the Puck's diameter", math.abs(puck.Size.Y - cfg.PuckDiameter) < 1e-3)
				t.check("the Puck's height", math.abs(puck.Size.X - cfg.PuckHeight) < 1e-3)
				t.check(
					"the Puck has the bounce and no friction",
					math.abs(puck.CustomPhysicalProperties.Elasticity - cfg.Elasticity) < 1e-3 and puck.CustomPhysicalProperties.Friction == 0
				)
				t.check("seat input only: no speed, no torque, no HUD", seat.MaxSpeed == 0 and seat.Torque == 0 and not seat.HeadsUpDisplay)
				for _, part in { seat, body, glow } do
					t.check(
						part.Name .. " is weightless, soft and welded to the Puck",
						part.Massless and not part.CanCollide and part:FindFirstChildOfClass("Weld") ~= nil
					)
					t.check(part.Name .. " is not anchored itself (it rides the Puck's weld)", not part.Anchored)
				end
				t.check("the Puck is anchored while parked", puck.Anchored)
				t.check("the body wears the bay's tint", body.Color == Palette[bay.tint])
				t.check("the car's lowest point is above the floor inset", puck.CFrame.Position.Y - cfg.PuckHeight / 2 >= Plan.FloorY + Plan.FloorLift - 1e-6)
			end
		end
		local tagged = 0
		for _, c in rink:GetChildren() do
			if string.find(tostring(c:GetAttribute("__tags") or ""), cfg.CarTag, 1, true) then
				tagged += 1
			end
		end
		t.equal("six cars are tagged", tagged, 6)
	end)

	t.test("the bay posts carry the tag and the number", function()
		for _, bay in Plan.Bays do
			local model = rink:FindFirstChild("Bay_" .. bay.index)
			local post = model and model:FindFirstChild("Post")
			local lamp = model and model:FindFirstChild("Lamp")
			t.check("bay " .. bay.index .. " has a Post and a Lamp", post ~= nil and lamp ~= nil)
			if post then
				t.equal("bay " .. bay.index .. " Post Bay attribute", post:GetAttribute("Bay"), bay.index)
				t.check(
					"the post stands on the deck at its plan spot",
					math.abs(post.CFrame.Position.X - bay.post.x) < 1e-3 and math.abs(post.CFrame.Position.Z - bay.post.z) < 1e-3
				)
				t.check(
					"the post's foot is on the deck's top",
					math.abs(post.CFrame.Position.Y - post.Size.X / 2 - Plan.DeckTop) < 1e-3
						or math.abs(post.CFrame.Position.Y - post.Size.Y / 2 - Plan.DeckTop) < 1e-3
				)
				t.check("the post is solid", post.CanCollide)
			end
			if lamp then
				t.check("the lamp wears the car's tint and glows", lamp.Color == Palette[bay.tint] and lamp.Material == Enum.Material.Neon)
			end
		end
	end)

	t.test("the keep-out is invisible, solid and in its own group", function()
		local n = 0
		for _, d in rink:GetDescendants() do
			if d:IsA("BasePart") and d:GetAttribute("Prop") == "KeepOutPanels" then
				n += 1
				t.check(d.Name .. " is invisible", d.Transparency == 1)
				t.check(d.Name .. " collides, and is queryable so the rehearsal's rays see it", d.CanCollide and d.CanQuery)
				t.check(d.Name .. " reaches the keep-out height", d.Size.Y >= cfg.KeepOutHeight and d.CFrame.Position.Y - d.Size.Y / 2 <= 0.01)
				t.equal(d.Name .. " is in the keep-out group", d.CollisionGroup, cfg.KeepOutGroup)
			end
		end
		t.equal("four panels", n, 4)
	end)

	t.test("nothing walkable hangs below the door clearance, and everything stands inside the rink's room", function()
		local clearance = Config.Venue.DoorClearance
		local O = Plan.Outer
		for _, d in rink:GetDescendants() do
			if d:IsA("BasePart") then
				local id = d:GetAttribute("Prop")
				local bottom = d.CFrame.Position.Y - d.Size.Y / 2
				if id == "Truss" or id == "Pictogram" then
					t.check(d.Name .. " (" .. id .. ") is overhead, above the clearance", bottom >= clearance)
				end
				if id == "Truss" or id == "Pictogram" or id == "TrussPosts" then
					t.check(
						d.Name .. " (" .. id .. ") stays in the Sky Climb atrium (x -118..-40, z -200..-90)",
						d.CFrame.Position.X > -118 and d.CFrame.Position.X < -40 and d.CFrame.Position.Z > -200 and d.CFrame.Position.Z < -90
					)
				end
				if id == "RailStraights" or id == "RailCorners" or id == "RailTop" then
					t.check(
						d.Name .. " is within the outer rail",
						d.CFrame.Position.X >= O.minX - 0.5
							and d.CFrame.Position.X <= O.maxX + 0.5
							and d.CFrame.Position.Z >= O.minZ - 0.5
							and d.CFrame.Position.Z <= O.maxZ + 0.5
					)
				end
			end
		end
	end)

	t.test("the colours are palette tokens (no Cyan surface, no Gold)", function()
		local function key(c)
			return ("%d,%d,%d"):format(math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5))
		end
		local allowed = {}
		for _, token in { "Lime", "Steel", "Ink", "Wall", "Purple", "Magenta", "Orange", "Sun", "Pink", "Pearl" } do
			allowed[key(Palette[token])] = token
		end
		for _, d in rink:GetDescendants() do
			if d:IsA("BasePart") then
				t.check(d:GetFullName() .. " wears a rink palette colour", allowed[key(d.Color)] ~= nil)
			elseif d:IsA("Light") then
				t.check("the light wears a rink palette colour", allowed[key(d.Color)] ~= nil)
			end
		end
	end)

	t.test("the benches are real seats and the deck is a step up", function()
		local seats = 0
		for _, d in rink:GetDescendants() do
			if d:IsA("Seat") and not d:IsA("VehicleSeat") then
				seats += 1
				t.check(d.Name .. " is a CouchSeat with a Sit prompt", d:GetAttribute("CouchSeat") == true and d:FindFirstChild("SitPrompt") ~= nil)
			end
		end
		t.equal("six bench seats", seats, 6)
		local deck = rink:FindFirstChild("DeckSlab")
		t.check("the deck's top is the plan's", math.abs(deck.CFrame.Position.Y + deck.Size.Y / 2 - Plan.DeckTop) < 1e-3)
		local floor = rink:FindFirstChild("RinkFloor")
		t.check(
			"the rink floor stands a hair above the zone floor",
			math.abs(floor.CFrame.Position.Y + floor.Size.Y / 2 - (Plan.FloorY + Plan.FloorLift)) < 1e-3
		)
		t.check("friction 0", floor.CustomPhysicalProperties.Friction == 0)
	end)

	t.test("the Sky door opens and the panel stays away", function()
		local v, shell = venueWithPanel()
		t.check("the panel is there first", shell:FindFirstChild("SkyDoorPanel") ~= nil)
		Dress.ensure(v, noKit, roblox.Instance.new("Folder"))
		t.check("the panel is gone", shell:FindFirstChild("SkyDoorPanel") == nil)
		t.equal("the venue says the door is open", v:GetAttribute(Plan.SkyDoorOpenAttribute), true)
		t.equal("the attribute is the one WestAnnexBuild reads", Plan.SkyDoorOpenAttribute, t.load("src/shared/WestAnnexPlan.luau").SkyOpenAttribute)
	end)

	t.test("the ride switch builds nothing and shuts the Sky door", function()
		local v, shell = venueWithPanel()
		v:SetAttribute(Plan.SkyDoorOpenAttribute, true) -- a saved venue with the door open
		local doorways = roblox.Instance.new("Folder")
		doorways.Name = "Doorways"
		doorways.Parent = v
		for _, name in { "Frame_LoungeSkyWall_opening1", "Sign_LoungeSkyWall_opening1_WestAnnex", "Sign_DoorB_SportsCourt" } do
			local model = roblox.Instance.new("Model")
			model.Name = name
			model.Parent = doorways
		end
		cfg.Enabled = false
		local ok, result = pcall(Dress.ensure, v, noKit, roblox.Instance.new("Folder"))
		cfg.Enabled = true
		t.check("ensure did not error", ok)
		t.check("no rink, the panel stays", result == nil and v:FindFirstChild(Plan.Folder) == nil and shell:FindFirstChild("SkyDoorPanel") ~= nil)
		t.equal("the door is not open, so WestAnnexBuild panels it", v:GetAttribute(Plan.SkyDoorOpenAttribute), nil)
		t.equal("the Sky door's frame and plate are gone, the other doors keep theirs", #doorways:GetChildren(), 1)
	end)

	t.test("with the kit's meshes the rink uses them and counts the same", function()
		local function template(name)
			local model = roblox.Instance.new("Model")
			model.Name = name
			local mesh = roblox.Instance.new("MeshPart")
			mesh.Name = "Mesh"
			mesh.Size = Vector3.new(4, 3, 6) -- a toy proportion: wider than tall, long
			mesh.Parent = model
			return model
		end
		local v = venueWithPanel()
		local withKit = Dress.build(v, template)
		local counts = countProps(withKit)
		for _, prop in Plan.Props do
			t.equal(prop.id .. " parts with the kit", counts[prop.id] or 0, prop.parts)
		end
		local body = withKit:FindFirstChild("Car1"):FindFirstChild("Body")
		t.check("the car body is a MeshPart", body:IsA("MeshPart"))
		t.check(
			"scaled to the puck's footprint, proportions kept",
			math.abs(math.max(body.Size.X, body.Size.Z) - (cfg.PuckDiameter - 0.2)) < 1e-3 and math.abs(body.Size.X / body.Size.Z - 4 / 6) < 1e-3
		)
		t.check("the body stands on the floor inset", math.abs(body.CFrame.Position.Y - body.Size.Y / 2 - (Plan.FloorY + Plan.FloorLift)) < 1e-3)
		local corner = withKit:FindFirstChild("CornerNW")
		t.check(
			"the corner pad is a collidable MeshPart the size of the plan's pad",
			corner:IsA("MeshPart")
				and corner.CanCollide
				and math.abs(corner.Size.X - Plan.CornerSize) < 1e-3
				and math.abs(corner.Size.Z - Plan.CornerSize) < 1e-3
		)
		local post = withKit:FindFirstChild("Bay_1"):FindFirstChild("Post")
		t.check("the post is a MeshPart that keeps the tag", post:IsA("MeshPart") and post:GetAttribute("Bay") == 1)
	end)
end
