-- The prize claws of the Prize Hall (R-0074, slice C): the plan data (Shared/ClawHallPlan), the build and the Venue.ensure step
-- (server/ClawHallBuild). One hero claw and six cabinets in place of the prize wheel; the step changes a saved venue once and a second boot not at all.

local roblox = require("@lune/roblox")

return function(t)
	t.tag("venue")
	local Config = t.load("src/shared/Config.luau")
	local Palette = t.load("src/shared/VenuePalette.luau")
	local Plan = t.load("src/shared/ClawHallPlan.luau")
	local Build = t.load("src/server/ClawHallBuild.luau")
	local VenueLayout = t.load("src/shared/VenueLayout.luau")

	-- The plan: three looks, two cabinets each, the colours in the palette, a neutral pile ----------------------------------------------------
	t.equal("three tier looks", #Plan.Tiers, 3)
	for i, wheel in Config.Wheels do
		t.equal("the tier " .. i .. " is the wheel id " .. wheel.id, Plan.Tiers[i], wheel.id)
		t.check(wheel.id .. " has a look", Plan.Looks[wheel.id] ~= nil)
	end
	for n = 1, 6 do
		t.equal("slot " .. n .. " has the tier of its pair", Plan.tierOfSlot(n), Plan.Tiers[math.ceil(n / 2)])
	end
	local function names(parts: { any }): { [string]: boolean }
		local out = {}
		for _, p in parts do
			t.check(p.name .. " is a unique part name", out[p.name] == nil)
			out[p.name] = true
		end
		return out
	end
	for _, tier in Plan.Tiers do
		local parts = Plan.cabinetParts(tier)
		local have = names(parts)
		for _, need in { "Base", "Back", "Window", "Marquee", "Rail", "Head", "Cable", "PromptPart", "Pile1" } do
			t.check(tier .. " cabinet has a " .. need, have[need])
		end
		for _, p in parts do
			t.check(("%s %s uses the palette token %s"):format(tier, p.name, p.color), Palette[p.color] ~= nil)
			t.check(("%s %s has a size and a place in studs"):format(tier, p.name), type(p.sx) == "number" and type(p.x) == "number" and p.sx > 0)
			if string.sub(p.name, 1, 4) == "Pile" then
				t.equal(tier .. " " .. p.name .. " is the neutral colour (a pile never shows odds)", p.color, Plan.Neutral)
			end
			t.check(tier .. " " .. p.name .. " is not gold (gold is for tickets)", p.color ~= "Gold" and p.color ~= "GoldDeep")
			t.check(tier .. " " .. p.name .. " is no taller than the cabinet", p.y + p.sy / 2 <= Plan.CabinetSize.h + 0.6)
		end
	end
	local hero = Plan.heroParts()
	local heroNames = names(hero)
	for _, need in { "Base", "Marquee", "Crown", "Head", "Cable", "Capsule", "Pile8" } do
		t.check("the hero has a " .. need, heroNames[need])
	end
	t.check("the hero claw is 16 tall or less", Plan.HeroSize.h <= 16)
	local flash, moving = 0, 0
	for _, p in hero do
		flash += if p.flash then 1 else 0
		moving += if p.moving == "Claw" then 1 else 0
		if p.role == "capsule" then
			t.equal("the held capsule is hidden until the grab", p.transparency, 1)
			t.check("the held capsule has no prize colour (neutral)", p.color == Plan.Neutral)
		end
	end
	t.check("the hero has neon to flash gold", flash >= 2)
	t.equal("the head, the cable, two prongs and the capsule move", moving, 5)
	t.equal("six cabinets and the hero make the claws' part count", Plan.partCount(6), 6 * #Plan.cabinetParts("Basic") + #hero)

	-- The words (C5) --------------------------------------------------------------------------------------------------------------------------------
	t.equal("sign", Plan.Words.sign, "PRIZE CLAWS")
	t.equal("plinth", Plan.Words.plinth, "ODDS SHOWN BEFORE EVERY PLAY")
	t.equal("prompt action", Plan.Words.action, "Play")
	t.equal("prompt object", Plan.Words.object, "Prize Claws")
	for _, word in Plan.Words do
		t.check(word .. " has no wheel or spin", not word:lower():find("wheel", 1, true) and not word:lower():find("spin", 1, true))
	end

	-- The dip (C4) ------------------------------------------------------------------------------------------------------------------------------
	local c = Config.VenueClaw
	t.equal("a dip is 2.4 s", c.DipSeconds, 2.4)
	t.check("down, hold and lift shares make the whole dip", c.DownShare + c.HoldShare < 1 and c.DownShare > 0 and c.HoldShare > 0)
	local d0, h0 = Plan.dipAt(0)
	local dDown, hDown = Plan.dipAt(c.DownShare)
	local dEnd, hEnd = Plan.dipAt(1)
	t.check("the dip starts at the top, empty", d0 == 0 and not h0)
	t.check("it reaches full depth when the claw closes, still empty", math.abs(dDown - 1) < 1e-9 and not hDown)
	t.check("it ends at the top again", math.abs(dEnd) < 1e-9 and hEnd)
	local held, last = false, 0
	local monotonicDown, monotonicUp = true, true
	for i = 0, 100 do
		local depth, isHeld = Plan.dipAt(i / 100)
		held = held or isHeld
		if i / 100 <= c.DownShare and depth < last then
			monotonicDown = false
		elseif i / 100 > c.DownShare + c.HoldShare and depth > last then
			monotonicUp = false
		end
		if isHeld then
			t.check("the capsule is held only on the way up", i / 100 >= c.DownShare + c.HoldShare)
		end
		last = depth
	end
	t.check("the claw goes only down, then only up, and lifts a capsule", monotonicDown and monotonicUp and held)
	t.check("the dip is deep enough to reach the pile (3.6 base + 1.5 capsule) from the head's rest", c.DipDepth >= 3 and c.DipDepth <= Plan.HeroSize.h - 6)
	t.check("the gold pulses stay under MaxFlashHz", c.GoldPulses / Config.VenueWheel.CelebrateSeconds <= c.MaxFlashHz)

	-- The venue step (C1, C2, C3, C7): build the old hall, run the step twice ---------------------------------------------------------------------------
	local layout = VenueLayout.get(Config.Venue.Layout)
	local function part(parent: any, name: string): any
		local p = roblox.Instance.new("Part")
		p.Name = name
		p.Parent = parent
		return p
	end
	local function label(parent: any, text: string): any
		local l = roblox.Instance.new("TextLabel")
		l.Text = text
		l.Parent = parent
		return l
	end
	local venue = roblox.Instance.new("Folder")
	venue.Name = "Venue"
	local arcade = roblox.Instance.new("Folder")
	arcade.Name = "Arcade"
	arcade.Parent = venue
	local hall = roblox.Instance.new("Folder")
	hall.Name = "PrizeHall"
	hall.Parent = arcade
	local corner = roblox.Instance.new("Model")
	corner.Name = "PrizeCorner"
	corner.Parent = hall
	local wheel = roblox.Instance.new("Model")
	wheel.Name = "Wheel"
	wheel.Parent = corner
	part(wheel, "Hub")
	part(corner, "Pointer")
	part(corner, "Glow")
	local promptPart = part(corner, "WheelPromptPart")
	local oldPrompt = roblox.Instance.new("ProximityPrompt")
	oldPrompt.Name = "WheelPrompt"
	oldPrompt.ActionText = "Open"
	oldPrompt.ObjectText = "Prize Wheels"
	oldPrompt.Parent = promptPart
	local sign = part(corner, "Sign")
	label(sign, "PRIZE WHEELS")
	label(sign, "PRIZE WHEELS")
	local dress = roblox.Instance.new("Model")
	dress.Name = "PrizeHallDress"
	dress.Parent = arcade
	local wheelGroup = roblox.Instance.new("Model")
	wheelGroup.Name = "Wheel"
	wheelGroup.Parent = dress
	for _, name in { "Wheel_BackPlate", "Wheel_BackRing", "Wheel_Post1", "Wheel_Post2", "Wheel_PostCap1", "Wheel_PostCap2", "Wheel_Dais", "Wheel_Plinth" } do
		part(wheelGroup, name)
	end
	label(wheelGroup.Wheel_Plinth, "ODDS SHOWN BEFORE EVERY SPIN")
	local benches = roblox.Instance.new("Model")
	benches.Name = "SlotBenches"
	benches.Parent = dress
	for n = 1, 6 do
		local bench = roblox.Instance.new("Model")
		bench.Name = "ClawBench_" .. n
		bench.Parent = benches
	end
	for _, slot in layout.reserved do
		if slot.gameType == "Claw" then
			part(hall, slot.name)
		end
	end

	local first = Build.ensure(venue)
	t.check("the first boot changes the venue", first > 0)
	t.check("the wheel's disc and pointer are gone", corner:FindFirstChild("Wheel") == nil and corner:FindFirstChild("Pointer") == nil)
	for _, name in { "Wheel_BackPlate", "Wheel_BackRing", "Wheel_Post1", "Wheel_Post2", "Wheel_PostCap1", "Wheel_PostCap2" } do
		t.check(name .. " is gone", wheelGroup:FindFirstChild(name) == nil)
	end
	t.check("the dais and the plinth stay", wheelGroup:FindFirstChild("Wheel_Dais") ~= nil and wheelGroup:FindFirstChild("Wheel_Plinth") ~= nil)
	t.check("the six benches are gone", dress:FindFirstChild("SlotBenches") == nil)
	local heroClaw = corner:FindFirstChild("HeroClaw")
	t.check("one hero claw is in the corner, with a primary part", heroClaw ~= nil and heroClaw.PrimaryPart ~= nil)
	local cabinets = 0
	for _, d in hall:GetChildren() do
		if string.sub(d.Name, 1, 12) == "ClawCabinet_" then
			cabinets += 1
			local prompt = d:FindFirstChild("PromptPart") and d.PromptPart:FindFirstChild("ClawPrompt")
			t.check(d.Name .. " has a prompt", prompt ~= nil)
			t.equal(d.Name .. " prompt reads Play / Prize Claws", prompt.ActionText .. " / " .. prompt.ObjectText, "Play / Prize Claws")
			t.check(d.Name .. " has a tier", d:GetAttribute(Plan.TagAttribute) == Plan.tierOfSlot(d:GetAttribute("Slot")))
		end
	end
	t.equal("six cabinets stand in the six slots", cabinets, 6)
	t.equal("the hero's prompt reads Play / Prize Claws", oldPrompt.ActionText .. " / " .. oldPrompt.ObjectText, "Play / Prize Claws")
	for _, l in sign:GetChildren() do
		t.equal("the sign says PRIZE CLAWS", l.Text, "PRIZE CLAWS")
	end
	t.equal("the plinth says PLAY", wheelGroup.Wheel_Plinth:GetChildren()[1].Text, "ODDS SHOWN BEFORE EVERY PLAY")
	t.equal("the corner is marked", corner:GetAttribute("ClawVersion"), Config.VenueClaw.Version)
	local count = 0
	for _, d in venue:GetDescendants() do
		count += 1
	end
	t.equal("a second boot changes nothing", Build.ensure(venue), 0)
	local after = 0
	for _, d in venue:GetDescendants() do
		after += 1
	end
	t.equal("and adds no instance (no duplicates)", after, count)
	t.equal("a third boot is the same", Build.ensure(venue), 0)
	t.equal("a venue with no hall is left alone", Build.ensure(roblox.Instance.new("Folder")), 0)
end
