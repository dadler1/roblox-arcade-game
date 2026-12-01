-- How to Play tiles (ticket ui-art-and-content, R-0039, UI-20): every guide has the cabinet's own sprite, a drawn fallback icon and a
-- player count, and Menus draws them. The sprite names are the pack's list (criterion 1) and must exist in the uploaded sheets.

local fs = require("@lune/fs")

return function(t)
	t.tag("ui")
	local HowToPlay = t.load("src/client/HowToPlay.luau")
	local Config = t.load("src/shared/Config.luau")
	local Data = t.load("src/client/GameAssetData.luau")
	local DrawnIcons = t.load("src/client/DrawnIcons.luau")

	local EXPECTED = {
		Checkers = "boards.manRed",
		Mancala = "boards.stoneCoral",
		FourInRow = "boards.discBlue",
		Snake = "snake.head",
		SpellVolley = "balls.bagel",
		BrickBuddies = "balls.brickCoral",
		SnackDrop = "snacks.donut",
		BasketToss = "balls.hoop",
		RunEscape = "runner.stand",
		MountainRacers = "racers.carCoral",
		FizzFloat = "common.bulbOn", -- placeholder tile art until the rfizz sheet is cut and uploaded
		MoleMallet = "common.coin", -- placeholder tile art until the rmole sheet is cut and uploaded (R-0073)
		BottleSplash = "common.star", -- placeholder tile art until the rbottle sheet is cut and uploaded (R-0073)
		TowerStack = "common.crown", -- placeholder tile art until the rtower sheet is cut and uploaded (R-0073)
		SnackTray = "common.heart", -- placeholder tile art until the rtray sheet is cut and uploaded (R-0073)
	}
	t.equal("fifteen guides", #HowToPlay, 15)
	local seen, seenArt = {}, {}
	for _, guide in HowToPlay do
		local label = guide.gameType .. ": "
		t.check(label .. "is a named game", Config.GameNames[guide.gameType] ~= nil)
		seen[guide.gameType] = true
		t.check(label .. "has an art key", type(guide.art) == "table" and type(guide.art.sheet) == "string" and type(guide.art.sprite) == "string")
		local sheet = guide.art and Data.Sheets[guide.art.sheet]
		t.check(label .. "its sheet exists", sheet ~= nil)
		t.check(label .. "its sprite exists in the sheet", sheet ~= nil and sheet.rects[guide.art.sprite] ~= nil)
		t.check(label .. "its sheet is uploaded (a real image, not the stand-in)", sheet ~= nil and type(sheet.id) == "string")
		t.equal(label .. "the pack's sprite", guide.art.sheet .. "." .. guide.art.sprite, EXPECTED[guide.gameType])
		t.check(label .. "has a drawn fallback icon", table.find(DrawnIcons.Kinds, guide.icon) ~= nil)
		t.check(label .. "has a player count", type(guide.players) == "string" and guide.players:find("player") ~= nil)
		seenArt[guide.art.sheet .. "." .. guide.art.sprite] = (seenArt[guide.art.sheet .. "." .. guide.art.sprite] or 0) + 1
	end
	for gameType in EXPECTED do
		t.check(gameType .. " has a guide", seen[gameType] == true)
	end
	local duplicates = 0
	for _, count in seenArt do
		if count > 1 then
			duplicates += 1
		end
	end
	t.equal("each tile has a different sprite (the cover-the-words test)", duplicates, 0)

	-- the player count line says 1 or 2 where the guide's "where" line does
	local first = HowToPlay[1]
	t.check("Checkers is 2 players", first.players == "2 players")

	-- Menus draws the art, the icon fallback and a two-line name
	local menus = fs.readFile("src/client/Menus.luau")
	t.check("the tile draws the guide's art through GameArt", menus:find("GameArt.sprite(", 1, true) ~= nil and menus:find("guide.art", 1, true) ~= nil)
	t.check("a missing sheet draws the fallback icon", menus:find("guide.icon", 1, true) ~= nil and menus:find("GameAssets.sprite(", 1, true) ~= nil)
	t.check("the tile's second line is the player count", menus:find("guide.players", 1, true) ~= nil)
	local nameStart = menus:find('Name = "GameName"', 1, true)
	local nameEnd = menus:find('Name = "Players"', 1, true)
	local nameLabel = if nameStart and nameEnd then menus:sub(nameStart, nameEnd) else ""
	t.check(
		"tile names wrap (to two lines where needed) and grow the label",
		nameLabel:find("TextWrapped = true", 1, true) ~= nil and nameLabel:find("AutomaticSize = Enum.AutomaticSize.Y", 1, true) ~= nil
	)
	t.check("the name is held to HowToPlayUI.NameLines lines", nameLabel:find("H.NameLines", 1, true) ~= nil and nameLabel:find("TextTruncate", 1, true) ~= nil)
	t.check("tile text is 16 px", nameLabel:find("TextSize = H.TextSize", 1, true) ~= nil and menus:find("Text = guide.players,", 1, true) ~= nil)
	t.check("the old text-only tile is gone", menus:find('Config.GameNames[guide.gameType] .. "\\n" .. guide.where', 1, true) == nil)
end
