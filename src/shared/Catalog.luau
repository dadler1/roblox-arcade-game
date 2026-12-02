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
-- ServerStorage.Assets.Cosmetics; see CosmeticAssets for the contract.
-- Without one, the item is built from color and shape. `icon` is an
-- rbxassetid for the wheel reveal, Customize and prize tiles.
--
-- `perk` (Pet, Hat and Back only) is a key of Config.Perks.Kinds: a small perk the item gives while worn, the same
-- size at every rarity (PerkRules). Items without one are purely cosmetic.
--
-- `starter = true` (R-0067) marks the free starter pet (Config.Aura.Passive.StarterPet): every profile with no pet gets it, so no
-- wheel drops it (a spin would only roll a duplicate). It is never sold or gifted: there is no item trade.
--
-- `test = true` marks a placeholder; the shop's release gate stays closed
-- while any ticket-wheel item is one. Ids never change once released, and
-- items are never removed (saved inventories reference them).
--
-- `retired = true` (R-0070, pets only): every item that is not a Pet. Players keep their own avatar look, so pets are the only
-- thing to collect. A retired item stays here and in saved inventories, but no wheel drops it (pool), nobody wears it
-- (EquipRules, ProfileSchema.clearRetiredSlots) and it gives no perk (PerkRules) or aura. It is set below, after the list.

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
	starter: boolean?,
	retired: boolean?,
}

local items: { Item } = {}

local function add(item: Item)
	table.insert(items, item)
end

-- WAVE 1 (A4b, A4c): 3D models made with Studio generate_mesh, under
-- ServerStorage.Assets.Cosmetics.<id>, and animations owned by the group
-- that owns the place (Aether Sim Studio), so every player sees them.

-- Pets
add({ id = "DicePup", name = "Dice Pup", kind = "Pet", rarity = "Common", model = "DicePup", icon = "rbxassetid://127797389901263", starter = true })
add({ id = "GumballSnail", name = "Gumball Snail", kind = "Pet", rarity = "Rare", model = "GumballSnail", icon = "rbxassetid://100900632108125" })
add({ id = "ClawCrab", name = "Claw Crab", kind = "Pet", rarity = "Epic", model = "ClawCrab", icon = "rbxassetid://93532495837019" })
add({ id = "ArcadeDragon", name = "Arcade Dragon", kind = "Pet", rarity = "Legendary", model = "ArcadeDragon", icon = "rbxassetid://127136571007158" })

-- Launch pets, batch 3: Cafe Corner (R-0071, pack pets-90). Models under ServerStorage.Assets.Cosmetics.
add({
	id = "BiscuitBeagle",
	name = "Biscuit Beagle",
	kind = "Pet",
	rarity = "Common",
	model = "BiscuitBeagle",
	icon = "rbxassetid://119969620378999",
})
add({
	id = "MuffinMole",
	name = "Muffin Mole",
	kind = "Pet",
	rarity = "Common",
	model = "MuffinMole",
	icon = "rbxassetid://103884224700252",
})
add({
	id = "CocoaGoat",
	name = "Cocoa Goat",
	kind = "Pet",
	rarity = "Common",
	model = "CocoaGoat",
	icon = "rbxassetid://139510737489077",
})
add({
	id = "HoneyHamster",
	name = "Honey Hamster",
	kind = "Pet",
	rarity = "Common",
	model = "HoneyHamster",
	icon = "rbxassetid://124369156676572",
})
add({
	id = "ChaiChinchilla",
	name = "Chai Chinchilla",
	kind = "Pet",
	rarity = "Common",
	model = "ChaiChinchilla",
	icon = "rbxassetid://83682730854121",
})
add({
	id = "BaristaBadger",
	name = "Barista Badger",
	kind = "Pet",
	rarity = "Rare",
	model = "BaristaBadger",
	icon = "rbxassetid://95256298977166",
})
add({
	id = "MatchaDormouse",
	name = "Matcha Dormouse",
	kind = "Pet",
	rarity = "Rare",
	model = "MatchaDormouse",
	icon = "rbxassetid://123383631368932",
})
add({
	id = "PastryParrot",
	name = "Pastry Parrot",
	kind = "Pet",
	rarity = "Rare",
	model = "PastryParrot",
	icon = "rbxassetid://106487170157730",
})
add({
	id = "KettleKoala",
	name = "Kettle Koala",
	kind = "Pet",
	rarity = "Rare",
	model = "KettleKoala",
	icon = "rbxassetid://95271213022482",
})
add({
	id = "FoamManatee",
	name = "Foam Manatee",
	kind = "Pet",
	rarity = "Rare",
	model = "FoamManatee",
	icon = "rbxassetid://96277213279038",
})
add({
	id = "ChandelierMoth",
	name = "Chandelier Moth",
	kind = "Pet",
	rarity = "Epic",
	model = "ChandelierMoth",
	icon = "rbxassetid://114382644610179",
})
add({
	id = "TeapotSeahorse",
	name = "Teapot Seahorse",
	kind = "Pet",
	rarity = "Epic",
	model = "TeapotSeahorse",
	icon = "rbxassetid://84981049499161",
})
add({
	id = "LatteArtLynx",
	name = "Latte Art Lynx",
	kind = "Pet",
	rarity = "Epic",
	model = "LatteArtLynx",
	icon = "rbxassetid://105752142995353",
})
add({
	id = "BruleeTortoise",
	name = "Brulee Tortoise",
	kind = "Pet",
	rarity = "Legendary",
	model = "BruleeTortoise",
	icon = "rbxassetid://124332523270825",
})
add({
	id = "GildedHeron",
	name = "Gilded Heron",
	kind = "Pet",
	rarity = "Legendary",
	model = "GildedHeron",
	icon = "rbxassetid://73889691153205",
})

-- Launch pets, batch 4: Game Night (R-0071, pack pets-90). Models under ServerStorage.Assets.Cosmetics.
add({
	id = "CardMagpie",
	name = "Card Magpie",
	kind = "Pet",
	rarity = "Common",
	model = "CardMagpie",
	icon = "rbxassetid://95531538476218",
})
add({
	id = "DominoDalmatian",
	name = "Domino Dalmatian",
	kind = "Pet",
	rarity = "Common",
	model = "DominoDalmatian",
	icon = "rbxassetid://139034508081492",
})
add({
	id = "SpinnerHare",
	name = "Spinner Hare",
	kind = "Pet",
	rarity = "Common",
	model = "SpinnerHare",
	icon = "rbxassetid://97525696449888",
})
add({
	id = "CheckerZebra",
	name = "Checker Zebra",
	kind = "Pet",
	rarity = "Common",
	model = "CheckerZebra",
	icon = "rbxassetid://135538520599675",
})
add({
	id = "MeepleFerret",
	name = "Meeple Ferret",
	kind = "Pet",
	rarity = "Common",
	model = "MeepleFerret",
	icon = "rbxassetid://118362292892324",
})
add({
	id = "KnightPony",
	name = "Knight Pony",
	kind = "Pet",
	rarity = "Rare",
	model = "KnightPony",
	icon = "rbxassetid://80236710185945",
})
add({
	id = "JigsawJaguar",
	name = "Jigsaw Jaguar",
	kind = "Pet",
	rarity = "Rare",
	model = "JigsawJaguar",
	icon = "rbxassetid://125147931285724",
})
add({
	id = "TileTanuki",
	name = "Tile Tanuki",
	kind = "Pet",
	rarity = "Rare",
	model = "TileTanuki",
	icon = "rbxassetid://108991895367785",
})
add({
	id = "RiddleRaven",
	name = "Riddle Raven",
	kind = "Pet",
	rarity = "Rare",
	model = "RiddleRaven",
	icon = "rbxassetid://71588663680526",
})
add({
	id = "QuestQuokka",
	name = "Quest Quokka",
	kind = "Pet",
	rarity = "Rare",
	model = "QuestQuokka",
	icon = "rbxassetid://77515156248013",
})
add({
	id = "WizardWallaby",
	name = "Wizard Wallaby",
	kind = "Pet",
	rarity = "Epic",
	model = "WizardWallaby",
	icon = "rbxassetid://126962120384272",
})
add({
	id = "DiceDragonfly",
	name = "Dice Dragonfly",
	kind = "Pet",
	rarity = "Epic",
	model = "DiceDragonfly",
	icon = "rbxassetid://81939620844370",
})
add({
	id = "StorybookStoat",
	name = "Storybook Stoat",
	kind = "Pet",
	rarity = "Epic",
	model = "StorybookStoat",
	icon = "rbxassetid://83162343630724",
})
add({
	id = "CrownLion",
	name = "Crown Lion",
	kind = "Pet",
	rarity = "Legendary",
	model = "CrownLion",
	icon = "rbxassetid://127647438462302",
})
add({
	id = "GildedDodo",
	name = "Gilded Dodo",
	kind = "Pet",
	rarity = "Legendary",
	model = "GildedDodo",
	icon = "rbxassetid://127705819432126",
})

-- Launch pets, batch 5: Bold and Sporty (R-0071, pack pets-90). Models under ServerStorage.Assets.Cosmetics.
add({
	id = "HelmetBison",
	name = "Helmet Bison",
	kind = "Pet",
	rarity = "Common",
	model = "HelmetBison",
	icon = "rbxassetid://71564332559756",
})
add({
	id = "GoggleEmu",
	name = "Goggle Emu",
	kind = "Pet",
	rarity = "Common",
	model = "GoggleEmu",
	icon = "rbxassetid://120764802888455",
})
add({
	id = "ScarfRam",
	name = "Scarf Ram",
	kind = "Pet",
	rarity = "Common",
	model = "ScarfRam",
	icon = "rbxassetid://80707899004327",
})
add({
	id = "SkateIguana",
	name = "Skate Iguana",
	kind = "Pet",
	rarity = "Common",
	model = "SkateIguana",
	icon = "rbxassetid://92020347823440",
})
add({
	id = "KickKiwi",
	name = "Kick Kiwi",
	kind = "Pet",
	rarity = "Common",
	model = "KickKiwi",
	icon = "rbxassetid://93703793683454",
})
add({
	id = "DashKangaroo",
	name = "Dash Kangaroo",
	kind = "Pet",
	rarity = "Rare",
	model = "DashKangaroo",
	icon = "rbxassetid://106810862458597",
})
add({
	id = "BoltCheetah",
	name = "Bolt Cheetah",
	kind = "Pet",
	rarity = "Rare",
	model = "BoltCheetah",
	icon = "rbxassetid://129498864261421",
})
add({
	id = "SurfDolphin",
	name = "Surf Dolphin",
	kind = "Pet",
	rarity = "Rare",
	model = "SurfDolphin",
	icon = "rbxassetid://101718778413992",
})
add({
	id = "VisorOstrich",
	name = "Visor Ostrich",
	kind = "Pet",
	rarity = "Rare",
	model = "VisorOstrich",
	icon = "rbxassetid://73297243166379",
})
add({
	id = "ThrusterTerrapin",
	name = "Thruster Terrapin",
	kind = "Pet",
	rarity = "Epic",
	model = "ThrusterTerrapin",
	icon = "rbxassetid://137782305274215",
})
add({
	id = "SummitIbex",
	name = "Summit Ibex",
	kind = "Pet",
	rarity = "Epic",
	model = "SummitIbex",
	icon = "rbxassetid://114128858806688",
})
add({
	id = "LeapSpringbok",
	name = "Leap Springbok",
	kind = "Pet",
	rarity = "Epic",
	model = "LeapSpringbok",
	icon = "rbxassetid://94654994350299",
})
add({
	id = "VisorCondor",
	name = "Visor Condor",
	kind = "Pet",
	rarity = "Epic",
	model = "VisorCondor",
	icon = "rbxassetid://130008930478337",
})
add({
	id = "ChromeStallion",
	name = "Chrome Stallion",
	kind = "Pet",
	rarity = "Legendary",
	model = "ChromeStallion",
	icon = "rbxassetid://128455952571881",
})
add({
	id = "ChampionOx",
	name = "Champion Ox",
	kind = "Pet",
	rarity = "Legendary",
	model = "ChampionOx",
	icon = "rbxassetid://126097299557966",
})
add({
	id = "SnowGoose",
	name = "Snow Goose",
	kind = "Pet",
	rarity = "Common",
	model = "SnowGoose",
	icon = "rbxassetid://107716184538676",
})
add({
	id = "MittenMarmot",
	name = "Mitten Marmot",
	kind = "Pet",
	rarity = "Common",
	model = "MittenMarmot",
	icon = "rbxassetid://89263406728517",
})
add({
	id = "SatelliteSheep",
	name = "Satellite Sheep",
	kind = "Pet",
	rarity = "Common",
	model = "SatelliteSheep",
	icon = "rbxassetid://134910895625926",
})
add({
	id = "KitePigeon",
	name = "Kite Pigeon",
	kind = "Pet",
	rarity = "Common",
	model = "KitePigeon",
	icon = "rbxassetid://130275204225006",
})
add({
	id = "OrbitQuail",
	name = "Orbit Quail",
	kind = "Pet",
	rarity = "Common",
	model = "OrbitQuail",
	icon = "rbxassetid://126750647536805",
})
add({
	id = "AuroraNarwhal",
	name = "Aurora Narwhal",
	kind = "Pet",
	rarity = "Rare",
	model = "AuroraNarwhal",
	icon = "rbxassetid://83855084013241",
})
add({
	id = "CometPika",
	name = "Comet Pika",
	kind = "Pet",
	rarity = "Rare",
	model = "CometPika",
	icon = "rbxassetid://117154335414718",
})
add({
	id = "SnowYeti",
	name = "Snow Yeti",
	kind = "Pet",
	rarity = "Rare",
	model = "SnowYeti",
	icon = "rbxassetid://86035112733092",
})
add({
	id = "LunarLoris",
	name = "Lunar Loris",
	kind = "Pet",
	rarity = "Rare",
	model = "LunarLoris",
	icon = "rbxassetid://125867243532716",
})
add({
	id = "SnowglobeLemming",
	name = "Snowglobe Lemming",
	kind = "Pet",
	rarity = "Epic",
	model = "SnowglobeLemming",
	icon = "rbxassetid://107018513617248",
})
add({
	id = "PlanetPlatypus",
	name = "Planet Platypus",
	kind = "Pet",
	rarity = "Epic",
	model = "PlanetPlatypus",
	icon = "rbxassetid://137646041780396",
})
add({
	id = "AuroraCaribou",
	name = "Aurora Caribou",
	kind = "Pet",
	rarity = "Epic",
	model = "AuroraCaribou",
	icon = "rbxassetid://107707912478949",
})
add({
	id = "WindmillStork",
	name = "Windmill Stork",
	kind = "Pet",
	rarity = "Epic",
	model = "WindmillStork",
	icon = "rbxassetid://110949194510560",
})
add({
	id = "EclipsePanther",
	name = "Eclipse Panther",
	kind = "Pet",
	rarity = "Legendary",
	model = "EclipsePanther",
	icon = "rbxassetid://124530550966974",
})
add({
	id = "GoldenCometHare",
	name = "Golden Comet Hare",
	kind = "Pet",
	rarity = "Legendary",
	model = "GoldenCometHare",
	icon = "rbxassetid://122567319127013",
})
-- Hats
add({
	id = "EspressoBeanie",
	name = "Espresso Beanie",
	kind = "Hat",
	rarity = "Common",
	model = "EspressoBeanie",
	icon = "rbxassetid://85230311914762",
	perk = "walk",
})
add({ id = "SnackBarCap", name = "Snack Bar Cap", kind = "Hat", rarity = "Common", model = "SnackBarCap", icon = "rbxassetid://112713016576222" })
add({ id = "CheckersCrown", name = "Checkers Crown", kind = "Hat", rarity = "Rare", model = "CheckersCrown", icon = "rbxassetid://89095900537873" })

-- Back items
add({ id = "PopcornPack", name = "Popcorn Pack", kind = "Back", rarity = "Common", model = "PopcornPack", icon = "rbxassetid://136298759466336" })
add({
	id = "JoystickJetpack",
	name = "Joystick Jetpack",
	kind = "Back",
	rarity = "Rare",
	model = "JoystickJetpack",
	icon = "rbxassetid://115201072415621",
	perk = "walk",
})
add({ id = "PaddleWings", name = "Paddle Wings", kind = "Back", rarity = "Epic", model = "PaddleWings", icon = "rbxassetid://121616586383303", perk = "walk" })

-- WAVE 2 (the 150 plan, docs/cosmetics-plan-150.md and docs/cosmetics-waves.md): 135 more 3D items made with
-- Studio generate_mesh, under ServerStorage.Assets.Cosmetics.<id> like wave 1. Every item has an icon
-- (scripts/studio/cosmetic-icons.py). `perk` is set only for kinds that are switched on in Config.Perks.

-- Pets
add({ id = "BalloonBuddy", name = "Balloon Buddy", kind = "Pet", rarity = "Common", model = "BalloonBuddy", icon = "rbxassetid://113512853097765" })
add({ id = "BathDuck", name = "Bath Duck", kind = "Pet", rarity = "Common", model = "BathDuck", icon = "rbxassetid://72317101866820" })
add({ id = "BobaFrog", name = "Boba Frog", kind = "Pet", rarity = "Common", model = "BobaFrog", icon = "rbxassetid://112764551584330" })
add({ id = "BubblegumJelly", name = "Bubblegum Jelly", kind = "Pet", rarity = "Common", model = "BubblegumJelly", icon = "rbxassetid://96992054135600" })
add({ id = "CloudPuff", name = "Cloud Puff", kind = "Pet", rarity = "Common", model = "CloudPuff", icon = "rbxassetid://84052367405234" })
add({ id = "DonutDrone", name = "Donut Drone", kind = "Pet", rarity = "Common", model = "DonutDrone", icon = "rbxassetid://130398739591476" })
add({ id = "EggChick", name = "Egg Chick", kind = "Pet", rarity = "Common", model = "EggChick", icon = "rbxassetid://122835829403094" })
add({ id = "HamsterBall", name = "Hamster Ball", kind = "Pet", rarity = "Common", model = "HamsterBall", icon = "rbxassetid://74937496725650" })
add({ id = "HoverRacer", name = "Hover Racer", kind = "Pet", rarity = "Common", model = "HoverRacer", icon = "rbxassetid://117803448132592" })
add({ id = "HoverRex", name = "Hover Rex", kind = "Pet", rarity = "Common", model = "HoverRex", icon = "rbxassetid://76151891004134" })
add({ id = "KitFox", name = "Kit Fox", kind = "Pet", rarity = "Common", model = "KitFox", icon = "rbxassetid://89797911906305", perk = "friendFinder" })
add({ id = "MiniPenguin", name = "Mini Penguin", kind = "Pet", rarity = "Common", model = "MiniPenguin", icon = "rbxassetid://128534941245552" })
add({ id = "PopcornBee", name = "Popcorn Bee", kind = "Pet", rarity = "Common", model = "PopcornBee", icon = "rbxassetid://128029083597722" })
add({ id = "RivetBot", name = "Rivet Bot", kind = "Pet", rarity = "Common", model = "RivetBot", icon = "rbxassetid://75850430258206" })
add({ id = "SleepySloth", name = "Sleepy Sloth", kind = "Pet", rarity = "Common", model = "SleepySloth", icon = "rbxassetid://71672100023996" })
add({ id = "SnackPanda", name = "Snack Panda", kind = "Pet", rarity = "Common", model = "SnackPanda", icon = "rbxassetid://100297840478409" })
add({ id = "SprintPup", name = "Sprint Pup", kind = "Pet", rarity = "Common", model = "SprintPup", icon = "rbxassetid://129647506418873", perk = "walk" })
add({ id = "TabbyCat", name = "Tabby Cat", kind = "Pet", rarity = "Common", model = "TabbyCat", icon = "rbxassetid://84896213463933" })
add({ id = "TicketMouse", name = "Ticket Mouse", kind = "Pet", rarity = "Common", model = "TicketMouse", icon = "rbxassetid://103759925839029" })
add({ id = "Axolotl", name = "Axolotl", kind = "Pet", rarity = "Rare", model = "Axolotl", icon = "rbxassetid://111559106298139" })
add({ id = "CandyUfo", name = "Candy UFO", kind = "Pet", rarity = "Rare", model = "CandyUfo", icon = "rbxassetid://111393877930452" })
add({ id = "Capybara", name = "Capybara", kind = "Pet", rarity = "Rare", model = "Capybara", icon = "rbxassetid://137323309546101" })
add({ id = "CosmicWhale", name = "Cosmic Whale", kind = "Pet", rarity = "Rare", model = "CosmicWhale", icon = "rbxassetid://106719631092681" })
add({ id = "GamerGorilla", name = "Gamer Gorilla", kind = "Pet", rarity = "Rare", model = "GamerGorilla", icon = "rbxassetid://87767500232572" })
add({ id = "GentleRhino", name = "Gentle Rhino", kind = "Pet", rarity = "Rare", model = "GentleRhino", icon = "rbxassetid://127979593686318" })
add({ id = "KiteKitty", name = "Kite Kitty", kind = "Pet", rarity = "Rare", model = "KiteKitty", icon = "rbxassetid://129799449604739" })
add({ id = "OrcaPal", name = "Orca Pal", kind = "Pet", rarity = "Rare", model = "OrcaPal", icon = "rbxassetid://113600139439922" })
add({ id = "PinballHedgehog", name = "Pinball Hedgehog", kind = "Pet", rarity = "Rare", model = "PinballHedgehog", icon = "rbxassetid://92672868124638" })
add({ id = "PulseWolf", name = "Pulse Wolf", kind = "Pet", rarity = "Rare", model = "PulseWolf", icon = "rbxassetid://82144328172960", perk = "walk" })
add({ id = "RedPanda", name = "Red Panda", kind = "Pet", rarity = "Rare", model = "RedPanda", icon = "rbxassetid://129440174555279" })
add({ id = "RoboPup", name = "Robo Pup", kind = "Pet", rarity = "Rare", model = "RoboPup", icon = "rbxassetid://118894334945943" })
add({ id = "ShadesShark", name = "Shades Shark", kind = "Pet", rarity = "Rare", model = "ShadesShark", icon = "rbxassetid://120533794600081" })
add({ id = "SpaceCorgi", name = "Space Corgi", kind = "Pet", rarity = "Rare", model = "SpaceCorgi", icon = "rbxassetid://87986947313935" })
add({ id = "StarSprite", name = "Star Sprite", kind = "Pet", rarity = "Rare", model = "StarSprite", icon = "rbxassetid://106421804700352" })
add({ id = "StegoBuddy", name = "Stego Buddy", kind = "Pet", rarity = "Rare", model = "StegoBuddy", icon = "rbxassetid://97464990143015" })
add({ id = "TigerCub", name = "Tiger Cub", kind = "Pet", rarity = "Rare", model = "TigerCub", icon = "rbxassetid://92921653015860" })
add({ id = "CabinetBot", name = "Cabinet Bot", kind = "Pet", rarity = "Epic", model = "CabinetBot", icon = "rbxassetid://136621521458924" })
add({ id = "CraneBot", name = "Crane Bot", kind = "Pet", rarity = "Epic", model = "CraneBot", icon = "rbxassetid://82860339553962" })
add({ id = "CrystalTurtle", name = "Crystal Turtle", kind = "Pet", rarity = "Epic", model = "CrystalTurtle", icon = "rbxassetid://120477006552686" })
add({ id = "DiscoOwl", name = "Disco Owl", kind = "Pet", rarity = "Epic", model = "DiscoOwl", icon = "rbxassetid://100138382299693" })
add({ id = "LanternKoi", name = "Lantern Koi", kind = "Pet", rarity = "Epic", model = "LanternKoi", icon = "rbxassetid://139082667196728" })
add({ id = "LavaLampSlime", name = "Lava Lamp Slime", kind = "Pet", rarity = "Epic", model = "LavaLampSlime", icon = "rbxassetid://120272928793039" })
add({ id = "MechRaptor", name = "Mech Raptor", kind = "Pet", rarity = "Epic", model = "MechRaptor", icon = "rbxassetid://78648827014996" })
add({ id = "PixelOtter", name = "Pixel Otter", kind = "Pet", rarity = "Epic", model = "PixelOtter", icon = "rbxassetid://118129664707140" })
add({ id = "Scoopus", name = "Scoopus", kind = "Pet", rarity = "Epic", model = "Scoopus", icon = "rbxassetid://119123834646726" })
add({ id = "SparkFox", name = "Spark Fox", kind = "Pet", rarity = "Epic", model = "SparkFox", icon = "rbxassetid://84548403785750", perk = "fastReveal" })
add({ id = "StarBunny", name = "Star Bunny", kind = "Pet", rarity = "Epic", model = "StarBunny", icon = "rbxassetid://108432116307013" })
add({ id = "VoltEagle", name = "Volt Eagle", kind = "Pet", rarity = "Epic", model = "VoltEagle", icon = "rbxassetid://122669619141683", perk = "walk" })
add({ id = "ArcadeMascot", name = "Arcade Mascot", kind = "Pet", rarity = "Legendary", model = "ArcadeMascot", icon = "rbxassetid://85181565226523" })
add({ id = "CosmicStag", name = "Cosmic Stag", kind = "Pet", rarity = "Legendary", model = "CosmicStag", icon = "rbxassetid://85858497795303" })
add({ id = "GoldenElephant", name = "Golden Elephant", kind = "Pet", rarity = "Legendary", model = "GoldenElephant", icon = "rbxassetid://97209760897181" })
add({ id = "PrizeBear", name = "Prize Bear", kind = "Pet", rarity = "Legendary", model = "PrizeBear", icon = "rbxassetid://129729493471798" })
add({
	id = "StarlightUnicorn",
	name = "Starlight Unicorn",
	kind = "Pet",
	rarity = "Legendary",
	model = "StarlightUnicorn",
	icon = "rbxassetid://75453038532673",
})
add({ id = "TrophyTitan", name = "Trophy Titan", kind = "Pet", rarity = "Legendary", model = "TrophyTitan", icon = "rbxassetid://130326310756328" })

-- Launch pets, batch 1: Arcade Floor (R-0071, pack pets-90). Models under ServerStorage.Assets.Cosmetics.
add({ id = "JoystickNewt", name = "Joystick Newt", kind = "Pet", rarity = "Common", model = "JoystickNewt", icon = "rbxassetid://94539827090866" })
add({ id = "TokenGecko", name = "Token Gecko", kind = "Pet", rarity = "Common", model = "TokenGecko", icon = "rbxassetid://104692851585605" })
add({ id = "PixelPig", name = "Pixel Pig", kind = "Pet", rarity = "Common", model = "PixelPig", icon = "rbxassetid://110476682401448" })
add({ id = "ScoreSeal", name = "Score Seal", kind = "Pet", rarity = "Common", model = "ScoreSeal", icon = "rbxassetid://86368096834569" })
add({ id = "ButtonBeetle", name = "Button Beetle", kind = "Pet", rarity = "Common", model = "ButtonBeetle", icon = "rbxassetid://122448557794079" })
add({ id = "TicketTapir", name = "Ticket Tapir", kind = "Pet", rarity = "Rare", model = "TicketTapir", icon = "rbxassetid://118848892954735" })
add({ id = "PrizePug", name = "Prize Pug", kind = "Pet", rarity = "Rare", model = "PrizePug", icon = "rbxassetid://137603174028222" })
add({ id = "BumperPuffin", name = "Bumper Puffin", kind = "Pet", rarity = "Rare", model = "BumperPuffin", icon = "rbxassetid://123374782139358" })
add({ id = "RhythmRaccoon", name = "Rhythm Raccoon", kind = "Pet", rarity = "Rare", model = "RhythmRaccoon", icon = "rbxassetid://89243063949519" })
add({ id = "QuarterLlama", name = "Quarter Llama", kind = "Pet", rarity = "Rare", model = "QuarterLlama", icon = "rbxassetid://79774287714932" })
add({ id = "JoystickOctopus", name = "Joystick Octopus", kind = "Pet", rarity = "Epic", model = "JoystickOctopus", icon = "rbxassetid://82519034541759" })
add({ id = "MarqueeManta", name = "Marquee Manta", kind = "Pet", rarity = "Epic", model = "MarqueeManta", icon = "rbxassetid://80703032285209" })
add({ id = "CartSalamander", name = "Cart Salamander", kind = "Pet", rarity = "Epic", model = "CartSalamander", icon = "rbxassetid://125149765290516" })
add({ id = "GildedClawMoose", name = "Gilded Claw Moose", kind = "Pet", rarity = "Legendary", model = "GildedClawMoose", icon = "rbxassetid://82369309988860" })
add({
	id = "HighscoreGiraffe",
	name = "Highscore Giraffe",
	kind = "Pet",
	rarity = "Legendary",
	model = "HighscoreGiraffe",
	icon = "rbxassetid://133793442340841",
})

-- Launch pets, batch 2: Snack Bar (R-0071, pack pets-90). Models under ServerStorage.Assets.Cosmetics.
add({ id = "PretzelDoxie", name = "Pretzel Doxie", kind = "Pet", rarity = "Common", model = "PretzelDoxie", icon = "rbxassetid://112507038986228" })
add({
	id = "NachoArmadillo",
	name = "Nacho Armadillo",
	kind = "Pet",
	rarity = "Common",
	model = "NachoArmadillo",
	icon = "rbxassetid://138391969402545",
})
add({ id = "SodaHippo", name = "Soda Hippo", kind = "Pet", rarity = "Common", model = "SodaHippo", icon = "rbxassetid://74148893878525" })
add({ id = "FryFinch", name = "Fry Finch", kind = "Pet", rarity = "Common", model = "FryFinch", icon = "rbxassetid://125974505600215" })
add({ id = "CottonLamb", name = "Cotton Lamb", kind = "Pet", rarity = "Common", model = "CottonLamb", icon = "rbxassetid://71407232087484" })
add({ id = "WaffleWombat", name = "Waffle Wombat", kind = "Pet", rarity = "Rare", model = "WaffleWombat", icon = "rbxassetid://90871735797066" })
add({
	id = "ChurroChameleon",
	name = "Churro Chameleon",
	kind = "Pet",
	rarity = "Rare",
	model = "ChurroChameleon",
	icon = "rbxassetid://92791496306137",
})
add({ id = "SlushieYak", name = "Slushie Yak", kind = "Pet", rarity = "Rare", model = "SlushieYak", icon = "rbxassetid://109098690234233" })
add({ id = "TacoToucan", name = "Taco Toucan", kind = "Pet", rarity = "Rare", model = "TacoToucan", icon = "rbxassetid://123124173327963" })
add({ id = "ShakeCow", name = "Shake Cow", kind = "Pet", rarity = "Rare", model = "ShakeCow", icon = "rbxassetid://122114880361735" })
add({
	id = "PopcornPeacock",
	name = "Popcorn Peacock",
	kind = "Pet",
	rarity = "Epic",
	model = "PopcornPeacock",
	icon = "rbxassetid://74629848917159",
})
add({ id = "FizzFennec", name = "Fizz Fennec", kind = "Pet", rarity = "Epic", model = "FizzFennec", icon = "rbxassetid://107459283972530" })
add({
	id = "PretzelPangolin",
	name = "Pretzel Pangolin",
	kind = "Pet",
	rarity = "Epic",
	model = "PretzelPangolin",
	icon = "rbxassetid://91765784631904",
})
add({ id = "SundaeSwan", name = "Sundae Swan", kind = "Pet", rarity = "Legendary", model = "SundaeSwan", icon = "rbxassetid://78722226659719" })
add({
	id = "CaramelCamel",
	name = "Caramel Camel",
	kind = "Pet",
	rarity = "Legendary",
	model = "CaramelCamel",
	icon = "rbxassetid://111168198852335",
})
-- Hats
add({ id = "BearEarHeadband", name = "Bear Ear Headband", kind = "Hat", rarity = "Common", model = "BearEarHeadband", icon = "rbxassetid://131964884527005" })
add({ id = "BucketHat", name = "Bucket Hat", kind = "Hat", rarity = "Common", model = "BucketHat", icon = "rbxassetid://124030180129251" })
add({ id = "BunnyEarHeadband", name = "Bunny Ear Headband", kind = "Hat", rarity = "Common", model = "BunnyEarHeadband", icon = "rbxassetid://88307635129957" })
add({ id = "ButterflyHairClip", name = "Butterfly Clip", kind = "Hat", rarity = "Common", model = "ButterflyHairClip", icon = "rbxassetid://117642748396419" })
add({ id = "ChefToque", name = "Chef Toque", kind = "Hat", rarity = "Common", model = "ChefToque", icon = "rbxassetid://96323302930868" })
add({ id = "CowboyHat", name = "Cowboy Hat", kind = "Hat", rarity = "Common", model = "CowboyHat", icon = "rbxassetid://85565073920926" })
add({ id = "CupcakeHat", name = "Cupcake Hat", kind = "Hat", rarity = "Common", model = "CupcakeHat", icon = "rbxassetid://101586277910130" })
add({ id = "DetectiveCap", name = "Detective Cap", kind = "Hat", rarity = "Common", model = "DetectiveCap", icon = "rbxassetid://139520232749073" })
add({ id = "FizzCap", name = "Fizz Cap", kind = "Hat", rarity = "Common", model = "FizzCap", icon = "rbxassetid://83806280254868" })
add({ id = "FoxEarHeadband", name = "Fox Ear Headband", kind = "Hat", rarity = "Common", model = "FoxEarHeadband", icon = "rbxassetid://101815544202606" })
add({ id = "GoggleCap", name = "Goggle Cap", kind = "Hat", rarity = "Common", model = "GoggleCap", icon = "rbxassetid://139009413885066" })
add({ id = "PancakeStackHat", name = "Pancake Stack Hat", kind = "Hat", rarity = "Common", model = "PancakeStackHat", icon = "rbxassetid://138911056677007" })
add({ id = "PaperBoatHat", name = "Paper Boat Hat", kind = "Hat", rarity = "Common", model = "PaperBoatHat", icon = "rbxassetid://132294834579937" })
add({ id = "PartyConeHat", name = "Party Cone Hat", kind = "Hat", rarity = "Common", model = "PartyConeHat", icon = "rbxassetid://99676935424168" })
add({ id = "PixelHeadband", name = "Pixel Headband", kind = "Hat", rarity = "Common", model = "PixelHeadband", icon = "rbxassetid://128040410664144" })
add({ id = "PizzaSliceHat", name = "Pizza Slice Hat", kind = "Hat", rarity = "Common", model = "PizzaSliceHat", icon = "rbxassetid://79792700545535" })
add({
	id = "PropellerCap",
	name = "Propeller Cap",
	kind = "Hat",
	rarity = "Common",
	model = "PropellerCap",
	icon = "rbxassetid://109570898800875",
	perk = "fastReveal",
})
add({ id = "SafariHat", name = "Safari Hat", kind = "Hat", rarity = "Common", model = "SafariHat", icon = "rbxassetid://77195072053002" })
add({ id = "SnowBeanie", name = "Snow Beanie", kind = "Hat", rarity = "Common", model = "SnowBeanie", icon = "rbxassetid://95573292395152" })
add({ id = "SunVisor", name = "Sun Visor", kind = "Hat", rarity = "Common", model = "SunVisor", icon = "rbxassetid://116686949116790" })
add({ id = "AstroBubbleHelmet", name = "Astro Helmet", kind = "Hat", rarity = "Rare", model = "AstroBubbleHelmet", icon = "rbxassetid://100968769396881" })
add({ id = "BuilderHardHat", name = "Builder Hard Hat", kind = "Hat", rarity = "Rare", model = "BuilderHardHat", icon = "rbxassetid://133204475934401" })
add({ id = "CaptainHat", name = "Captain Hat", kind = "Hat", rarity = "Rare", model = "CaptainHat", icon = "rbxassetid://139067203078697" })
add({ id = "CatEarHeadset", name = "Cat Ear Headset", kind = "Hat", rarity = "Rare", model = "CatEarHeadset", icon = "rbxassetid://131334214249248" })
add({ id = "DaisyCrown", name = "Daisy Crown", kind = "Hat", rarity = "Rare", model = "DaisyCrown", icon = "rbxassetid://137164474808717" })
add({ id = "DinoHood", name = "Dino Hood", kind = "Hat", rarity = "Rare", model = "DinoHood", icon = "rbxassetid://117380372464144" })
add({ id = "GamerVisor", name = "Gamer Visor", kind = "Hat", rarity = "Rare", model = "GamerVisor", icon = "rbxassetid://71357803370165" })
add({ id = "IceCreamConeHat", name = "Ice Cream Cone Hat", kind = "Hat", rarity = "Rare", model = "IceCreamConeHat", icon = "rbxassetid://96366829715282" })
add({ id = "NeonTopHat", name = "Neon Top Hat", kind = "Hat", rarity = "Rare", model = "NeonTopHat", icon = "rbxassetid://133566970546269" })
add({ id = "NinjaHeadband", name = "Ninja Headband", kind = "Hat", rarity = "Rare", model = "NinjaHeadband", icon = "rbxassetid://135261875389379" })
add({ id = "PainterBeret", name = "Painter Beret", kind = "Hat", rarity = "Rare", model = "PainterBeret", icon = "rbxassetid://71065827145520" })
add({ id = "RacingHelmet", name = "Racing Helmet", kind = "Hat", rarity = "Rare", model = "RacingHelmet", icon = "rbxassetid://71027202289828" })
add({ id = "SoftHalo", name = "Soft Halo", kind = "Hat", rarity = "Rare", model = "SoftHalo", icon = "rbxassetid://103500549057231" })
add({ id = "AuroraHood", name = "Aurora Hood", kind = "Hat", rarity = "Epic", model = "AuroraHood", icon = "rbxassetid://138028762867318" })
add({ id = "FlameCrown", name = "Flame Crown", kind = "Hat", rarity = "Epic", model = "FlameCrown", icon = "rbxassetid://118501630515629" })
add({ id = "FrostCrown", name = "Frost Crown", kind = "Hat", rarity = "Epic", model = "FrostCrown", icon = "rbxassetid://85979327815505" })
add({ id = "JesterHat", name = "Jester Hat", kind = "Hat", rarity = "Epic", model = "JesterHat", icon = "rbxassetid://76183776100105" })
add({ id = "NeonWizardHat", name = "Neon Wizard Hat", kind = "Hat", rarity = "Epic", model = "NeonWizardHat", icon = "rbxassetid://91452085975980" })
add({ id = "PixelCrown", name = "Pixel Crown", kind = "Hat", rarity = "Epic", model = "PixelCrown", icon = "rbxassetid://91611314864707" })
add({
	id = "PlanetRingHat",
	name = "Planet Ring Hat",
	kind = "Hat",
	rarity = "Epic",
	model = "PlanetRingHat",
	icon = "rbxassetid://74628503592315",
	perk = "friendFinder",
})
add({ id = "RocketHelmet", name = "Rocket Helmet", kind = "Hat", rarity = "Epic", model = "RocketHelmet", icon = "rbxassetid://85626432197802" })
add({ id = "StormCloudHat", name = "Storm Cloud Hat", kind = "Hat", rarity = "Epic", model = "StormCloudHat", icon = "rbxassetid://90846016314619" })
add({ id = "GalaxyTopHat", name = "Galaxy Top Hat", kind = "Hat", rarity = "Legendary", model = "GalaxyTopHat", icon = "rbxassetid://89972560776340" })
add({ id = "InfinityHalo", name = "Infinity Halo", kind = "Hat", rarity = "Legendary", model = "InfinityHalo", icon = "rbxassetid://108179853611247" })
add({ id = "MiniCabinetHat", name = "Mini Cabinet Hat", kind = "Hat", rarity = "Legendary", model = "MiniCabinetHat", icon = "rbxassetid://139905581889161" })
add({ id = "TicketCrown", name = "Ticket Crown", kind = "Hat", rarity = "Legendary", model = "TicketCrown", icon = "rbxassetid://105337673087226" })

-- Back items
add({ id = "BlanketCape", name = "Blanket Cape", kind = "Back", rarity = "Common", model = "BlanketCape", icon = "rbxassetid://116605403595185" })
add({ id = "Boombox", name = "Boombox", kind = "Back", rarity = "Common", model = "Boombox", icon = "rbxassetid://100149130873958" })
add({ id = "FishBowlPack", name = "Fish Bowl Pack", kind = "Back", rarity = "Common", model = "FishBowlPack", icon = "rbxassetid://92957390067540" })
add({ id = "GiantCoffeeCup", name = "Giant Coffee Cup", kind = "Back", rarity = "Common", model = "GiantCoffeeCup", icon = "rbxassetid://120289375106802" })
add({ id = "GiantPretzel", name = "Giant Pretzel", kind = "Back", rarity = "Common", model = "GiantPretzel", icon = "rbxassetid://115839603246423" })
add({ id = "GiantToken", name = "Giant Token", kind = "Back", rarity = "Common", model = "GiantToken", icon = "rbxassetid://105171377011844" })
add({ id = "GuitarCase", name = "Guitar Case", kind = "Back", rarity = "Common", model = "GuitarCase", icon = "rbxassetid://92658799734075" })
add({ id = "PicnicBasket", name = "Picnic Basket", kind = "Back", rarity = "Common", model = "PicnicBasket", icon = "rbxassetid://119532768287484" })
add({ id = "PixelBackpack", name = "Pixel Backpack", kind = "Back", rarity = "Common", model = "PixelBackpack", icon = "rbxassetid://79812823976539" })
add({ id = "PlushBackpack", name = "Plush Backpack", kind = "Back", rarity = "Common", model = "PlushBackpack", icon = "rbxassetid://98953293949925" })
add({ id = "PoolFloatRing", name = "Pool Float Ring", kind = "Back", rarity = "Common", model = "PoolFloatRing", icon = "rbxassetid://83976765444281" })
add({ id = "RoundBookbag", name = "Round Bookbag", kind = "Back", rarity = "Common", model = "RoundBookbag", icon = "rbxassetid://103644827941189" })
add({ id = "SkateDeck", name = "Skate Deck", kind = "Back", rarity = "Common", model = "SkateDeck", icon = "rbxassetid://105170028215740" })
add({ id = "TicketRollPack", name = "Ticket Roll Pack", kind = "Back", rarity = "Common", model = "TicketRollPack", icon = "rbxassetid://128998929836179" })
add({ id = "TokenSack", name = "Token Sack", kind = "Back", rarity = "Common", model = "TokenSack", icon = "rbxassetid://93663289372342" })
add({ id = "BalloonBunch", name = "Balloon Bunch", kind = "Back", rarity = "Rare", model = "BalloonBunch", icon = "rbxassetid://103064591894956" })
add({ id = "ButterflyWings", name = "Butterfly Wings", kind = "Back", rarity = "Rare", model = "ButterflyWings", icon = "rbxassetid://114567300472994" })
add({ id = "ClawPack", name = "Claw Pack", kind = "Back", rarity = "Rare", model = "ClawPack", icon = "rbxassetid://137046803699165" })
add({ id = "CloudSurfboard", name = "Cloud Surfboard", kind = "Back", rarity = "Rare", model = "CloudSurfboard", icon = "rbxassetid://78384585667088" })
add({ id = "CozyTurtleShell", name = "Cozy Turtle Shell", kind = "Back", rarity = "Rare", model = "CozyTurtleShell", icon = "rbxassetid://124939045800160" })
add({ id = "DragonflyWings", name = "Dragonfly Wings", kind = "Back", rarity = "Rare", model = "DragonflyWings", icon = "rbxassetid://118436330425458" })
add({
	id = "LanternPack",
	name = "Lantern Pack",
	kind = "Back",
	rarity = "Rare",
	model = "LanternPack",
	icon = "rbxassetid://110662747214993",
	perk = "friendFinder",
})
add({ id = "PinballPack", name = "Pinball Pack", kind = "Back", rarity = "Rare", model = "PinballPack", icon = "rbxassetid://102371009415034" })
add({ id = "RetroCassette", name = "Retro Cassette", kind = "Back", rarity = "Rare", model = "RetroCassette", icon = "rbxassetid://125277495808424" })
add({
	id = "RocketPack",
	name = "Rocket Pack",
	kind = "Back",
	rarity = "Rare",
	model = "RocketPack",
	icon = "rbxassetid://135222539000096",
	perk = "fastReveal",
})
add({ id = "StarryCape", name = "Starry Cape", kind = "Back", rarity = "Rare", model = "StarryCape", icon = "rbxassetid://97480295801821" })
add({ id = "AuroraCape", name = "Aurora Cape", kind = "Back", rarity = "Epic", model = "AuroraCape", icon = "rbxassetid://96693951049755" })
add({ id = "ClockworkPack", name = "Clockwork Pack", kind = "Back", rarity = "Epic", model = "ClockworkPack", icon = "rbxassetid://91705200203459" })
add({ id = "CrystalWings", name = "Crystal Wings", kind = "Back", rarity = "Epic", model = "CrystalWings", icon = "rbxassetid://125580083022631" })
add({ id = "HoloWings", name = "Holo Wings", kind = "Back", rarity = "Epic", model = "HoloWings", icon = "rbxassetid://86770608579692" })
add({ id = "JellyfishFloat", name = "Jellyfish Float", kind = "Back", rarity = "Epic", model = "JellyfishFloat", icon = "rbxassetid://132651354888304" })
add({ id = "PanelWings", name = "Panel Wings", kind = "Back", rarity = "Epic", model = "PanelWings", icon = "rbxassetid://79035678474800" })
add({ id = "CometCape", name = "Comet Cape", kind = "Back", rarity = "Legendary", model = "CometCape", icon = "rbxassetid://101691225136790" })
add({ id = "GoldenCape", name = "Golden Cape", kind = "Back", rarity = "Legendary", model = "GoldenCape", icon = "rbxassetid://130050490910917" })
add({ id = "RainbowWings", name = "Rainbow Wings", kind = "Back", rarity = "Legendary", model = "RainbowWings", icon = "rbxassetid://96139255746761" })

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

-- Pets only (R-0070): every hat, back item, animation and emote is retired. Their ids stay (saved inventories refer to them).
for _, item in items do
	if item.kind ~= "Pet" then
		item.retired = true
	end
end

local byId: { [string]: Item } = {}
for _, item in items do
	assert(not byId[item.id], "Duplicate catalog id " .. item.id)
	byId[item.id] = item
end

local Catalog = {}

Catalog.Items = items

-- The word a prize tile's placeholder art shows for an item's kind while its icon loads: the word the wheels already use for animations
-- ("Moves"), and short enough to fit the 72 px art at 16 px (the raw kind "Animation" scaled down to 15.0 px; card 6af5dc44).
Catalog.KindWords = { Pet = "Pet", Hat = "Hat", Back = "Back", Animation = "Moves", Emote = "Emote" }

function Catalog.kindWord(kind: string): string
	return Catalog.KindWords[kind] or kind
end

function Catalog.get(id: string): Item?
	return byId[id]
end

-- Is the item retired (R-0070)? An unknown id is not: it is not an item at all, and the callers refuse it on their own.
function Catalog.isRetired(id: any): boolean
	local item = if type(id) == "string" then byId[id] else nil
	return item ~= nil and item.retired == true
end

-- Whether a claw of `season` (nil: the ticket claws) can drop `item`: the one filter of Catalog.pool, also used by the pick meter
-- (PityRules.pickable). The starter pet is never in a pool (R-0067), and neither is a retired item (R-0070).
function Catalog.inPool(item: Item, season: string?): boolean
	return item.season == season
		and (item.rarity == "Common" or item.rarity == "Rare" or item.rarity == "Epic" or item.rarity == "Legendary")
		and item.starter ~= true
		and item.retired ~= true
end

-- Items a wheel can drop, grouped by rarity. season = nil for ticket wheels. The starter pet is never in a pool (R-0067), and
-- neither is a retired item (R-0070), so every wheel draws pets only.
function Catalog.pool(season: string?): { [string]: { Item } }
	local pool: { [string]: { Item } } = { Common = {}, Rare = {}, Epic = {}, Legendary = {} }
	for _, item in items do
		if Catalog.inPool(item, season) then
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
