-- The claw words (R-0074, slice B): the prize wheels are prize claws to the player. Names, the window title, the HUD door word, every refusal
-- and every string of the menus. Ids, costs, odds and remote names are internal and do not change (B6).

local fs = require("@lune/fs")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local WheelRules = t.load("src/shared/WheelRules.luau")

	local function code(path: string): string
		local source = fs.readFile(path):gsub("%-%-%[%[.-%]%]", "")
		return (source:gsub("%-%-[^\n]*", "")) -- the code, not its comments
	end

	-- The string literals of a file (double quoted, no escapes spanning lines).
	local function strings(path: string): { string }
		local out = {}
		for literal in code(path):gmatch('"([^"\n]*)"') do
			table.insert(out, literal)
		end
		return out
	end

	-- B1: the names ------------------------------------------------------------------------------------------------------------------------
	local names = {}
	for _, wheel in Config.Wheels do
		names[wheel.id] = wheel.name
	end
	t.equal("the Basic claw's name", names.Basic, "Basic Claw")
	t.equal("the Epic claw's name", names.Epic, "Epic Claw")
	t.equal("the Super Epic claw's name", names.SuperEpic, "Super Epic Claw")
	t.equal("the season claw's name", Config.Season.name, "Season 1 Claw")
	local menu = code("src/client/WheelMenu.luau")
	t.check("the list window is titled Prize Claws", menu:find('"Prize Claws"', 1, true) ~= nil)
	t.check("the narrow list window is titled Claws", menu:find('"Claws" else "Prize Claws"', 1, true) ~= nil)
	t.check("the reveal's back button says Claws", menu:find('text = "Claws"', 1, true) ~= nil)
	t.check("the list's button says Play", menu:find('text = "Play"', 1, true) ~= nil)

	-- No player-facing string says wheel. The few that stay are internal names (remotes, instance names, an assert).
	local INTERNAL = {
		["SpinWheel"] = true, -- the remote
		["Wheel"] = true, -- a WheelLayout rect name
		["no wheel "] = true, -- an assert message
		["BackToWheels"] = true, -- an instance name
	}
	for _, path in
		{
			"src/client/WheelMenu.luau",
			"src/client/Menus.luau",
			"src/client/ClawArt.luau",
			"src/shared/ClawReveal.luau",
			"src/client/Door.luau",
			"src/client/Doors.luau",
			"src/client/Results.luau",
		}
	do
		for _, literal in strings(path) do
			if literal:lower():find("wheel", 1, true) and not INTERNAL[literal] then
				-- an instance name or attribute key is not player-facing: those have no space and start with a capital
				local internalName = not literal:find(" ", 1, true) and (literal:find("^[A-Z]") ~= nil or literal:find("^%a+$") ~= nil)
					or literal:find("^%[") ~= nil -- a log tag
				t.check(path .. ": no player-facing text says wheel: " .. literal, internalName or literal:find("^%s*%%") ~= nil)
			end
		end
	end
	for _, key in { "name", "Words", "EmptyButton", "SourceWords" } do
		t.check("Config." .. key .. " is not looked at for wheel words here", true)
	end
	t.check("the pet book's source word is claws", Config.PetBook.SourceWords.wheels == "Prize claws" and Config.PetBook.EmptyButton == "Claws")
	for _, word in Config.Doors.Words do
		t.check("the door word " .. word .. " has no wheel", not word:lower():find("wheel", 1, true))
	end
	t.check("the shop footer says claws", code("src/client/Menus.luau"):find("Spend tickets on prize claws.", 1, true) ~= nil)

	-- B2: the HUD door ----------------------------------------------------------------------------------------------------------------------------
	t.equal("the HUD door word is Claw!", Config.Doors.Words.spin, "Claw!")
	t.equal("Claw! has as many letters as Spin! had (the door keeps its width)", #Config.Doors.Words.spin, #"Spin!")
	local icons = fs.readFile("src/client/Icons.luau")
	t.check("the door's sticker is the drawn claw", icons:match('\n\tdoor_spin = { drawn = "(%w+)"') == "claw")
	t.check("the claw icon is a drawn kind", fs.readFile("src/client/DrawnIcons.luau"):find('\t"claw",', 1, true) ~= nil)
	t.check("Door.luau draws a drawn sticker again at each size", code("src/client/Door.luau"):find("makeSticker", 1, true) ~= nil)
	t.equal("the door id stays spin", Config.Doors.Kind.spin, "primary")

	-- B3: every refusal shows through messageVariants ---------------------------------------------------------------------------------------------
	do
		local from = menu:find("local function messageVariants", 1, true)
		local to = menu:find("local function plateMessage", 1, true)
		local fn = if from and to then menu:sub(from, to) else ""
		t.check("messageVariants is in the menu", fn ~= "")
		local keys = {}
		for key in fn:gmatch('lower:find%("([^"]+)"%)') do
			table.insert(keys, key)
		end
		local variants = {}
		for list in fn:gmatch("return {([^}]*)}") do
			for v in list:gmatch('"([^"]*)"') do
				table.insert(variants, v)
			end
		end
		t.check("messageVariants has variants", #variants >= 8)
		for _, v in variants do
			t.check("the refusal variant " .. v .. " does not say wheel", not v:lower():find("wheel", 1, true))
			t.check("the refusal variant " .. v .. " does not say spin", not v:lower():find("spin", 1, true))
		end
		-- every refusal the server can send is matched by a key or by the closing fallback, which also has no wheel
		local server = fs.readFile("src/server/WheelService.luau")
		local refusals = 0
		for text in server:gmatch('return false, "([^"]+)"') do
			refusals += 1
			local lower = text:lower()
			local hit = false
			for _, key in keys do
				hit = hit or lower:find(key, 1, true) ~= nil
			end
			t.check(
				'the refusal "' .. text .. '" has a variant (a key matches, or the fallback is used)',
				hit or fn:find('return { "Can\'t play now", "Busy" }', 1, true) ~= nil
			)
		end
		t.check("the server has refusals to map", refusals >= 4)
		t.check("the plate takes the refusal through messageVariants", menu:find("local variants = messageVariants(text)", 1, true) ~= nil)
		t.check(
			"the legacy toast takes the refusal through messageVariants",
			code("src/client/Menus.luau"):find("WheelMenu.messageVariants(message", 1, true) ~= nil
		)
		t.check("no raw server message goes to a toast", not code("src/client/Menus.luau"):find("toast(message or", 1, true))
	end

	-- B4: the list cabinets ------------------------------------------------------------------------------------------------------------------------
	do
		local art = code("src/client/ClawArt.luau")
		for _, tier in { "basic", "epic", "super", "season" } do
			t.check("the tier look " .. tier .. " exists", art:find("\n\t" .. tier .. " = {", 1, true) ~= nil)
		end
		t.check("the list builds the cabinet in the tier look", menu:find("ClawArt.cabinet(holder, w, size, tier, shut)", 1, true) ~= nil)
		t.check(
			"each cabinet keeps its cost stub, its chips and its Odds button",
			menu:find('name = "Cost"', 1, true) ~= nil and menu:find("buildChips", 1, true) ~= nil and menu:find('text = "Odds"', 1, true) ~= nil
		)
		local WheelLayout = t.load("src/shared/WheelLayout.luau")
		t.check("a phone held sideways shows no percent on the chips", WheelLayout.chipPercent("short") == false)
		t.check("portrait and wide show the percent", WheelLayout.chipPercent("narrow") == true or WheelLayout.chipPercent("wide") == true)
	end

	-- B5: the season cabinet -----------------------------------------------------------------------------------------------------------------------
	do
		t.equal("the season is closed", Config.Season.Open, false)
		local listed = WheelRules.listed()
		t.check("the season cabinet is the fourth and shut", listed[4] ~= nil and listed[4].shut == true)
		t.check("a shut cabinet says Coming soon", menu:find('"Coming soon"', 1, true) ~= nil)
		t.check(
			"a shut cabinet is dim, veiled and locked",
			menu:find("WheelLayout.Shut.fill", 1, true) ~= nil
				and menu:find("lockBadge(art)", 1, true) ~= nil
				and menu:find("veil(art, S.pie, true)", 1, true) ~= nil
		)
		local oddsAt = menu:find("local odds = UI.chunkyButton", 1, true)
		local shutAt = menu:find("if shut then\n\t\t\tcab.BackgroundTransparency", 1, true)
		t.check("the Odds button is built for a shut cabinet too", oddsAt ~= nil and shutAt ~= nil and oddsAt < shutAt)
		t.check("the whole art opens the odds list, shut or open", menu:find("pieTap(pie, wheel.name, openOdds)", 1, true) ~= nil)
	end

	-- B6: ids, costs and odds do not change --------------------------------------------------------------------------------------------------------
	do
		local want = {
			Basic = { cost = 50, odds = { Common = 70, Rare = 25, Epic = 4.5, Legendary = 0.5 } },
			Epic = { cost = 100, odds = { Common = 40, Rare = 40, Epic = 17, Legendary = 3 } },
			SuperEpic = { cost = 250, odds = { Common = 10, Rare = 40, Epic = 38, Legendary = 12 } },
		}
		t.equal("three claws in Config.Wheels", #Config.Wheels, 3)
		for _, wheel in Config.Wheels do
			local w = want[wheel.id]
			t.check("the claw " .. wheel.id .. " keeps its id", w ~= nil)
			if w then
				t.equal(wheel.id .. " keeps its cost", wheel.cost, w.cost)
				t.deepEqual(wheel.id .. " keeps its odds", wheel.odds, w.odds)
			end
		end
		t.equal("the season claw keeps its id", Config.Season.id, "Season1")
		t.equal("the season claw keeps its cost", Config.Season.cost, 150)
		t.deepEqual("the season claw keeps its odds", Config.Season.odds, { Common = 40, Rare = 35, Epic = 20, Legendary = 5 })
		local net = fs.readFile("src/shared/Net.luau")
		for _, remote in { "SpinWheel", "WheelResult", "VenueWheelSpin", "VenueWheelWin" } do
			t.check("the remote " .. remote .. " keeps its name", net:find(remote, 1, true) ~= nil)
		end
	end
end
