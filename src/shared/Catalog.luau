--!nonstrict
-- Every wheel prize. Items without a season drop from the ticket wheels;
-- items with season = Config.Season.id are for the seasonal wheel, which is
-- parked until it returns as a ticket wheel (A3c), so they can't be won yet.
--
-- Kinds and what they need:
--   Pet        model, or color, shape ("Ball" | "Block"), material (optional)
--   Hat        model, or color, shape         -- worn on the head
--   Back       model, or color, shape         -- worn on the back
--   Animation  slot ("idle" | "walk" | "sit"), animationId
--   Emote      animationId
--
-- `moveFamily` ("Aura" | "Disrespect" | "Goofy", ids in MogMoves) lets an emote or
-- animation be equipped as that mog move's skin. It never changes who wins.
--
-- `model` names a Model (pets) or Accessory (hats, back items) under
-- ReplicatedStorage.Assets.Cosmetics; see CosmeticAssets for the contract.
-- Without one, the item is built from color and shape. `icon` is an
-- rbxassetid for the wheel reveal, Customize and prize tiles.
--
-- `perk` (Pet, Hat and Back only) is a key of Config.Perks.Kinds: a small perk the item gives while worn, the same
-- size at every rarity (PerkRules). Items without one are purely cosmetic.
--
-- `test = true` marks a placeholder; the shop's release gate stays closed
-- while any ticket-wheel item is one. Ids never change once released, and
-- items are never removed (saved inventories reference them).

export type Item = {
	id: string,
	name: string,
	kind: string,
	rarity: string,
	season: string?,
	test: boolean?,
	color: Color3?,
	shape: string?,
	material: Enum.Material?,
	slot: string?,
	animationId: string?,
	moveFamily: string?,
	model: string?,
	icon: string?,
	perk: string?,
}

local items: { Item } = {}

local function add(item: Item)
	table.insert(items, item)
end

-- WAVE 1 (A4b, A4c): 3D models made with Studio generate_mesh, under
-- ReplicatedStorage.Assets.Cosmetics.<id>, and animations owned by the group
-- that owns the place (Aether Sim Studio), so every player sees them.

-- Pets
add({ id = "DicePup", name = "Dice Pup", kind = "Pet", rarity = "Common", model = "DicePup", icon = "rbxassetid://113713613426140" })
add({ id = "GumballSnail", name = "Gumball Snail", kind = "Pet", rarity = "Rare", model = "GumballSnail", icon = "rbxassetid://100900632108125" })
add({ id = "ClawCrab", name = "Claw Crab", kind = "Pet", rarity = "Epic", model = "ClawCrab", icon = "rbxassetid://93532495837019" })
add({ id = "ArcadeDragon", name = "Arcade Dragon", kind = "Pet", rarity = "Legendary", model = "ArcadeDragon", icon = "rbxassetid://125305089798742" })

-- Hats
add({
	id = "EspressoBeanie",
	name = "Espresso Beanie",
	kind = "Hat",
	rarity = "Common",
	model = "EspressoBeanie",
	icon = "rbxassetid://79896105314384",
	perk = "walk",
})
add({ id = "SnackBarCap", name = "Snack Bar Cap", kind = "Hat", rarity = "Common", model = "SnackBarCap", icon = "rbxassetid://84032325904286" })
add({ id = "CheckersCrown", name = "Checkers Crown", kind = "Hat", rarity = "Rare", model = "CheckersCrown", icon = "rbxassetid://76841103426600" })

-- Back items
add({ id = "PopcornPack", name = "Popcorn Pack", kind = "Back", rarity = "Common", model = "PopcornPack", icon = "rbxassetid://93516979269731" })
add({
	id = "JoystickJetpack",
	name = "Joystick Jetpack",
	kind = "Back",
	rarity = "Rare",
	model = "JoystickJetpack",
	icon = "rbxassetid://101034834685579",
	perk = "walk",
})
add({ id = "PaddleWings", name = "Paddle Wings", kind = "Back", rarity = "Epic", model = "PaddleWings", icon = "rbxassetid://106206401977348", perk = "walk" })

-- WAVE 2 (the 150 plan, docs/cosmetics-plan-150.md and docs/cosmetics-waves.md): 135 more 3D items made with
-- Studio generate_mesh, under ReplicatedStorage.Assets.Cosmetics.<id> like wave 1. No icons yet (the tiles show the
-- kind until each icon is captured). `perk` is set only for kinds that are switched on in Config.Perks.

-- Pets
add({ id = "BalloonBuddy", name = "Balloon Buddy", kind = "Pet", rarity = "Common", model = "BalloonBuddy" })
add({ id = "BathDuck", name = "Bath Duck", kind = "Pet", rarity = "Common", model = "BathDuck" })
add({ id = "BobaFrog", name = "Boba Frog", kind = "Pet", rarity = "Common", model = "BobaFrog" })
add({ id = "BubblegumJelly", name = "Bubblegum Jelly", kind = "Pet", rarity = "Common", model = "BubblegumJelly" })
add({ id = "CloudPuff", name = "Cloud Puff", kind = "Pet", rarity = "Common", model = "CloudPuff" })
add({ id = "DonutDrone", name = "Donut Drone", kind = "Pet", rarity = "Common", model = "DonutDrone" })
add({ id = "EggChick", name = "Egg Chick", kind = "Pet", rarity = "Common", model = "EggChick" })
add({ id = "HamsterBall", name = "Hamster Ball", kind = "Pet", rarity = "Common", model = "HamsterBall" })
add({ id = "HoverRacer", name = "Hover Racer", kind = "Pet", rarity = "Common", model = "HoverRacer" })
add({ id = "HoverRex", name = "Hover Rex", kind = "Pet", rarity = "Common", model = "HoverRex" })
add({ id = "KitFox", name = "Kit Fox", kind = "Pet", rarity = "Common", model = "KitFox", perk = "friendFinder" })
add({ id = "MiniPenguin", name = "Mini Penguin", kind = "Pet", rarity = "Common", model = "MiniPenguin" })
add({ id = "PopcornBee", name = "Popcorn Bee", kind = "Pet", rarity = "Common", model = "PopcornBee" })
add({ id = "RivetBot", name = "Rivet Bot", kind = "Pet", rarity = "Common", model = "RivetBot" })
add({ id = "SleepySloth", name = "Sleepy Sloth", kind = "Pet", rarity = "Common", model = "SleepySloth" })
add({ id = "SnackPanda", name = "Snack Panda", kind = "Pet", rarity = "Common", model = "SnackPanda" })
add({ id = "SprintPup", name = "Sprint Pup", kind = "Pet", rarity = "Common", model = "SprintPup", perk = "walk" })
add({ id = "TabbyCat", name = "Tabby Cat", kind = "Pet", rarity = "Common", model = "TabbyCat" })
add({ id = "TicketMouse", name = "Ticket Mouse", kind = "Pet", rarity = "Common", model = "TicketMouse" })
add({ id = "Axolotl", name = "Axolotl", kind = "Pet", rarity = "Rare", model = "Axolotl" })
add({ id = "CandyUfo", name = "Candy UFO", kind = "Pet", rarity = "Rare", model = "CandyUfo" })
add({ id = "Capybara", name = "Capybara", kind = "Pet", rarity = "Rare", model = "Capybara" })
add({ id = "CosmicWhale", name = "Cosmic Whale", kind = "Pet", rarity = "Rare", model = "CosmicWhale" })
add({ id = "GamerGorilla", name = "Gamer Gorilla", kind = "Pet", rarity = "Rare", model = "GamerGorilla" })
add({ id = "GentleRhino", name = "Gentle Rhino", kind = "Pet", rarity = "Rare", model = "GentleRhino" })
add({ id = "KiteKitty", name = "Kite Kitty", kind = "Pet", rarity = "Rare", model = "KiteKitty" })
add({ id = "OrcaPal", name = "Orca Pal", kind = "Pet", rarity = "Rare", model = "OrcaPal" })
add({ id = "PinballHedgehog", name = "Pinball Hedgehog", kind = "Pet", rarity = "Rare", model = "PinballHedgehog" })
add({ id = "PulseWolf", name = "Pulse Wolf", kind = "Pet", rarity = "Rare", model = "PulseWolf", perk = "walk" })
add({ id = "RedPanda", name = "Red Panda", kind = "Pet", rarity = "Rare", model = "RedPanda" })
add({ id = "RoboPup", name = "Robo Pup", kind = "Pet", rarity = "Rare", model = "RoboPup" })
add({ id = "ShadesShark", name = "Shades Shark", kind = "Pet", rarity = "Rare", model = "ShadesShark" })
add({ id = "SpaceCorgi", name = "Space Corgi", kind = "Pet", rarity = "Rare", model = "SpaceCorgi" })
add({ id = "StarSprite", name = "Star Sprite", kind = "Pet", rarity = "Rare", model = "StarSprite" })
add({ id = "StegoBuddy", name = "Stego Buddy", kind = "Pet", rarity = "Rare", model = "StegoBuddy" })
add({ id = "TigerCub", name = "Tiger Cub", kind = "Pet", rarity = "Rare", model = "TigerCub" })
add({ id = "CabinetBot", name = "Cabinet Bot", kind = "Pet", rarity = "Epic", model = "CabinetBot" })
add({ id = "CraneBot", name = "Crane Bot", kind = "Pet", rarity = "Epic", model = "CraneBot" })
add({ id = "CrystalTurtle", name = "Crystal Turtle", kind = "Pet", rarity = "Epic", model = "CrystalTurtle" })
add({ id = "DiscoOwl", name = "Disco Owl", kind = "Pet", rarity = "Epic", model = "DiscoOwl" })
add({ id = "LanternKoi", name = "Lantern Koi", kind = "Pet", rarity = "Epic", model = "LanternKoi" })
add({ id = "LavaLampSlime", name = "Lava Lamp Slime", kind = "Pet", rarity = "Epic", model = "LavaLampSlime" })
add({ id = "MechRaptor", name = "Mech Raptor", kind = "Pet", rarity = "Epic", model = "MechRaptor" })
add({ id = "PixelOtter", name = "Pixel Otter", kind = "Pet", rarity = "Epic", model = "PixelOtter" })
add({ id = "Scoopus", name = "Scoopus", kind = "Pet", rarity = "Epic", model = "Scoopus" })
add({ id = "SparkFox", name = "Spark Fox", kind = "Pet", rarity = "Epic", model = "SparkFox", perk = "fastReveal" })
add({ id = "StarBunny", name = "Star Bunny", kind = "Pet", rarity = "Epic", model = "StarBunny" })
add({ id = "VoltEagle", name = "Volt Eagle", kind = "Pet", rarity = "Epic", model = "VoltEagle", perk = "walk" })
add({ id = "ArcadeMascot", name = "Arcade Mascot", kind = "Pet", rarity = "Legendary", model = "ArcadeMascot" })
add({ id = "CosmicStag", name = "Cosmic Stag", kind = "Pet", rarity = "Legendary", model = "CosmicStag" })
add({ id = "GoldenElephant", name = "Golden Elephant", kind = "Pet", rarity = "Legendary", model = "GoldenElephant" })
add({ id = "PrizeBear", name = "Prize Bear", kind = "Pet", rarity = "Legendary", model = "PrizeBear" })
add({ id = "StarlightUnicorn", name = "Starlight Unicorn", kind = "Pet", rarity = "Legendary", model = "StarlightUnicorn" })
add({ id = "TrophyTitan", name = "Trophy Titan", kind = "Pet", rarity = "Legendary", model = "TrophyTitan" })

-- Hats
add({ id = "BearEarHeadband", name = "Bear Ear Headband", kind = "Hat", rarity = "Common", model = "BearEarHeadband" })
add({ id = "BucketHat", name = "Bucket Hat", kind = "Hat", rarity = "Common", model = "BucketHat" })
add({ id = "BunnyEarHeadband", name = "Bunny Ear Headband", kind = "Hat", rarity = "Common", model = "BunnyEarHeadband" })
add({ id = "ButterflyHairClip", name = "Butterfly Clip", kind = "Hat", rarity = "Common", model = "ButterflyHairClip" })
add({ id = "ChefToque", name = "Chef Toque", kind = "Hat", rarity = "Common", model = "ChefToque" })
add({ id = "CowboyHat", name = "Cowboy Hat", kind = "Hat", rarity = "Common", model = "CowboyHat" })
add({ id = "CupcakeHat", name = "Cupcake Hat", kind = "Hat", rarity = "Common", model = "CupcakeHat" })
add({ id = "DetectiveCap", name = "Detective Cap", kind = "Hat", rarity = "Common", model = "DetectiveCap" })
add({ id = "FizzCap", name = "Fizz Cap", kind = "Hat", rarity = "Common", model = "FizzCap" })
add({ id = "FoxEarHeadband", name = "Fox Ear Headband", kind = "Hat", rarity = "Common", model = "FoxEarHeadband" })
add({ id = "GoggleCap", name = "Goggle Cap", kind = "Hat", rarity = "Common", model = "GoggleCap" })
add({ id = "PancakeStackHat", name = "Pancake Stack Hat", kind = "Hat", rarity = "Common", model = "PancakeStackHat" })
add({ id = "PaperBoatHat", name = "Paper Boat Hat", kind = "Hat", rarity = "Common", model = "PaperBoatHat" })
add({ id = "PartyConeHat", name = "Party Cone Hat", kind = "Hat", rarity = "Common", model = "PartyConeHat" })
add({ id = "PixelHeadband", name = "Pixel Headband", kind = "Hat", rarity = "Common", model = "PixelHeadband" })
add({ id = "PizzaSliceHat", name = "Pizza Slice Hat", kind = "Hat", rarity = "Common", model = "PizzaSliceHat" })
add({ id = "PropellerCap", name = "Propeller Cap", kind = "Hat", rarity = "Common", model = "PropellerCap", perk = "fastReveal" })
add({ id = "SafariHat", name = "Safari Hat", kind = "Hat", rarity = "Common", model = "SafariHat" })
add({ id = "SnowBeanie", name = "Snow Beanie", kind = "Hat", rarity = "Common", model = "SnowBeanie" })
add({ id = "SunVisor", name = "Sun Visor", kind = "Hat", rarity = "Common", model = "SunVisor" })
add({ id = "AstroBubbleHelmet", name = "Astro Helmet", kind = "Hat", rarity = "Rare", model = "AstroBubbleHelmet" })
add({ id = "BuilderHardHat", name = "Builder Hard Hat", kind = "Hat", rarity = "Rare", model = "BuilderHardHat" })
add({ id = "CaptainHat", name = "Captain Hat", kind = "Hat", rarity = "Rare", model = "CaptainHat" })
add({ id = "CatEarHeadset", name = "Cat Ear Headset", kind = "Hat", rarity = "Rare", model = "CatEarHeadset" })
add({ id = "DaisyCrown", name = "Daisy Crown", kind = "Hat", rarity = "Rare", model = "DaisyCrown" })
add({ id = "DinoHood", name = "Dino Hood", kind = "Hat", rarity = "Rare", model = "DinoHood" })
add({ id = "GamerVisor", name = "Gamer Visor", kind = "Hat", rarity = "Rare", model = "GamerVisor" })
add({ id = "IceCreamConeHat", name = "Ice Cream Cone Hat", kind = "Hat", rarity = "Rare", model = "IceCreamConeHat" })
add({ id = "NeonTopHat", name = "Neon Top Hat", kind = "Hat", rarity = "Rare", model = "NeonTopHat" })
add({ id = "NinjaHeadband", name = "Ninja Headband", kind = "Hat", rarity = "Rare", model = "NinjaHeadband" })
add({ id = "PainterBeret", name = "Painter Beret", kind = "Hat", rarity = "Rare", model = "PainterBeret" })
add({ id = "RacingHelmet", name = "Racing Helmet", kind = "Hat", rarity = "Rare", model = "RacingHelmet" })
add({ id = "SoftHalo", name = "Soft Halo", kind = "Hat", rarity = "Rare", model = "SoftHalo" })
add({ id = "AuroraHood", name = "Aurora Hood", kind = "Hat", rarity = "Epic", model = "AuroraHood" })
add({ id = "FlameCrown", name = "Flame Crown", kind = "Hat", rarity = "Epic", model = "FlameCrown" })
add({ id = "FrostCrown", name = "Frost Crown", kind = "Hat", rarity = "Epic", model = "FrostCrown" })
add({ id = "JesterHat", name = "Jester Hat", kind = "Hat", rarity = "Epic", model = "JesterHat" })
add({ id = "NeonWizardHat", name = "Neon Wizard Hat", kind = "Hat", rarity = "Epic", model = "NeonWizardHat" })
add({ id = "PixelCrown", name = "Pixel Crown", kind = "Hat", rarity = "Epic", model = "PixelCrown" })
add({ id = "PlanetRingHat", name = "Planet Ring Hat", kind = "Hat", rarity = "Epic", model = "PlanetRingHat", perk = "friendFinder" })
add({ id = "RocketHelmet", name = "Rocket Helmet", kind = "Hat", rarity = "Epic", model = "RocketHelmet" })
add({ id = "StormCloudHat", name = "Storm Cloud Hat", kind = "Hat", rarity = "Epic", model = "StormCloudHat" })
add({ id = "GalaxyTopHat", name = "Galaxy Top Hat", kind = "Hat", rarity = "Legendary", model = "GalaxyTopHat" })
add({ id = "InfinityHalo", name = "Infinity Halo", kind = "Hat", rarity = "Legendary", model = "InfinityHalo" })
add({ id = "MiniCabinetHat", name = "Mini Cabinet Hat", kind = "Hat", rarity = "Legendary", model = "MiniCabinetHat" })
add({ id = "TicketCrown", name = "Ticket Crown", kind = "Hat", rarity = "Legendary", model = "TicketCrown" })

-- Back items
add({ id = "BlanketCape", name = "Blanket Cape", kind = "Back", rarity = "Common", model = "BlanketCape" })
add({ id = "Boombox", name = "Boombox", kind = "Back", rarity = "Common", model = "Boombox" })
add({ id = "FishBowlPack", name = "Fish Bowl Pack", kind = "Back", rarity = "Common", model = "FishBowlPack" })
add({ id = "GiantCoffeeCup", name = "Giant Coffee Cup", kind = "Back", rarity = "Common", model = "GiantCoffeeCup" })
add({ id = "GiantPretzel", name = "Giant Pretzel", kind = "Back", rarity = "Common", model = "GiantPretzel" })
add({ id = "GiantToken", name = "Giant Token", kind = "Back", rarity = "Common", model = "GiantToken" })
add({ id = "GuitarCase", name = "Guitar Case", kind = "Back", rarity = "Common", model = "GuitarCase" })
add({ id = "PicnicBasket", name = "Picnic Basket", kind = "Back", rarity = "Common", model = "PicnicBasket" })
add({ id = "PixelBackpack", name = "Pixel Backpack", kind = "Back", rarity = "Common", model = "PixelBackpack" })
add({ id = "PlushBackpack", name = "Plush Backpack", kind = "Back", rarity = "Common", model = "PlushBackpack" })
add({ id = "PoolFloatRing", name = "Pool Float Ring", kind = "Back", rarity = "Common", model = "PoolFloatRing" })
add({ id = "RoundBookbag", name = "Round Bookbag", kind = "Back", rarity = "Common", model = "RoundBookbag" })
add({ id = "SkateDeck", name = "Skate Deck", kind = "Back", rarity = "Common", model = "SkateDeck" })
add({ id = "TicketRollPack", name = "Ticket Roll Pack", kind = "Back", rarity = "Common", model = "TicketRollPack" })
add({ id = "TokenSack", name = "Token Sack", kind = "Back", rarity = "Common", model = "TokenSack" })
add({ id = "BalloonBunch", name = "Balloon Bunch", kind = "Back", rarity = "Rare", model = "BalloonBunch" })
add({ id = "ButterflyWings", name = "Butterfly Wings", kind = "Back", rarity = "Rare", model = "ButterflyWings" })
add({ id = "ClawPack", name = "Claw Pack", kind = "Back", rarity = "Rare", model = "ClawPack" })
add({ id = "CloudSurfboard", name = "Cloud Surfboard", kind = "Back", rarity = "Rare", model = "CloudSurfboard" })
add({ id = "CozyTurtleShell", name = "Cozy Turtle Shell", kind = "Back", rarity = "Rare", model = "CozyTurtleShell" })
add({ id = "DragonflyWings", name = "Dragonfly Wings", kind = "Back", rarity = "Rare", model = "DragonflyWings" })
add({ id = "LanternPack", name = "Lantern Pack", kind = "Back", rarity = "Rare", model = "LanternPack", perk = "friendFinder" })
add({ id = "PinballPack", name = "Pinball Pack", kind = "Back", rarity = "Rare", model = "PinballPack" })
add({ id = "RetroCassette", name = "Retro Cassette", kind = "Back", rarity = "Rare", model = "RetroCassette" })
add({ id = "RocketPack", name = "Rocket Pack", kind = "Back", rarity = "Rare", model = "RocketPack", perk = "fastReveal" })
add({ id = "StarryCape", name = "Starry Cape", kind = "Back", rarity = "Rare", model = "StarryCape" })
add({ id = "AuroraCape", name = "Aurora Cape", kind = "Back", rarity = "Epic", model = "AuroraCape" })
add({ id = "ClockworkPack", name = "Clockwork Pack", kind = "Back", rarity = "Epic", model = "ClockworkPack" })
add({ id = "CrystalWings", name = "Crystal Wings", kind = "Back", rarity = "Epic", model = "CrystalWings" })
add({ id = "HoloWings", name = "Holo Wings", kind = "Back", rarity = "Epic", model = "HoloWings" })
add({ id = "JellyfishFloat", name = "Jellyfish Float", kind = "Back", rarity = "Epic", model = "JellyfishFloat" })
add({ id = "PanelWings", name = "Panel Wings", kind = "Back", rarity = "Epic", model = "PanelWings" })
add({ id = "CometCape", name = "Comet Cape", kind = "Back", rarity = "Legendary", model = "CometCape" })
add({ id = "GoldenCape", name = "Golden Cape", kind = "Back", rarity = "Legendary", model = "GoldenCape" })
add({ id = "RainbowWings", name = "Rainbow Wings", kind = "Back", rarity = "Legendary", model = "RainbowWings" })

-- Animations
add({
	id = "FootTapper",
	name = "Foot Tapper",
	kind = "Animation",
	rarity = "Common",
	slot = "idle",
	animationId = "rbxassetid://123611036376423",
	moveFamily = "Disrespect",
})
add({
	id = "ArcadeStrut",
	name = "Arcade Strut",
	kind = "Animation",
	rarity = "Rare",
	slot = "walk",
	animationId = "rbxassetid://138627654798259",
	moveFamily = "Aura",
})

-- Emotes
add({ id = "BigWave", name = "Big Wave", kind = "Emote", rarity = "Common", animationId = "rbxassetid://102420266640876", moveFamily = "Goofy" })
add({ id = "VictorySpin", name = "Victory Spin", kind = "Emote", rarity = "Epic", animationId = "rbxassetid://131184264936896", moveFamily = "Goofy" })
add({ id = "ArcadeChampion", name = "Arcade Champion", kind = "Emote", rarity = "Legendary", animationId = "rbxassetid://131804340697701", moveFamily = "Aura" })

local byId: { [string]: Item } = {}
for _, item in items do
	assert(not byId[item.id], "Duplicate catalog id " .. item.id)
	byId[item.id] = item
end

local Catalog = {}

Catalog.Items = items

function Catalog.get(id: string): Item?
	return byId[id]
end

-- Items a wheel can drop, grouped by rarity. season = nil for ticket wheels.
function Catalog.pool(season: string?): { [string]: { Item } }
	local pool: { [string]: { Item } } = { Common = {}, Rare = {}, Epic = {}, Legendary = {} }
	for _, item in items do
		if item.season == season and pool[item.rarity] then
			table.insert(pool[item.rarity], item)
		end
	end
	return pool
end

-- Kinds that occupy an equip slot, and which slot. Emotes are not equipped.
function Catalog.slotFor(item: Item): string?
	if item.kind == "Pet" or item.kind == "Hat" or item.kind == "Back" then
		return item.kind
	elseif item.kind == "Animation" then
		return "Anim_" .. (item.slot or "idle")
	end
	return nil
end

return Catalog
