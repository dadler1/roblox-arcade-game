--!nonstrict
-- The bumper cars pay nothing (card bumper-cars R-0044, acceptance criteria AC11 and AC13; economy check "no economy effect"):
-- a source scan proves that no ride module calls addTickets, requires a reward, data, shop or aura module, sets InGame, tags a
-- GameStation, feeds a quest, adds a Net remote or sends a payout-looking analytics event; that Config has no payout, game-name or
-- seat-count key for the ride and no reward word in its own block; and that the reward code never mentions the ride. The scan runs
-- on code with the comments taken out, so a comment may say what the module does NOT do. Modules of later phases are scanned the day
-- they exist. The runtime half (20 rides leave tickets, aura, quests, gift and the passive ledger untouched) is the L2 scenario
-- tests/scenarios/bumpercars.scenario.luau.

local fs = require("@lune/fs")

local RIDE_MODULES = {
	"src/shared/BumperRules.luau",
	"src/shared/BumperRinkPlan.luau",
	"src/shared/BumperHudLayout.luau",
	"src/server/BumperCarService.luau",
	"src/server/BumperRinkDress.luau",
	"src/client/BumperDrive.luau",
}

-- Modules a ride module may not require (the card's list, plus the services that award or gate things).
local BANNED_REQUIRES = {
	"DataService",
	"TicketService",
	"TicketWallet",
	"PayoutRules",
	"AuraService",
	"AuraLedger",
	"QuestService",
	"GiftService",
	"PerkService",
	"ShopService",
	"WheelService",
	"StationService",
	"TournamentService",
	"MogService",
	"BoardService",
	"CosmeticService",
	"SnackService",
	"ReceiptRules",
	"ProfileSchema",
}

-- Tokens that may not appear in ride code at all (whole words, case-sensitive).
local BANNED_TOKENS = {
	"addTickets",
	"InGame",
	"onMatch",
	"onMog",
	"GameStation",
	"StationTag",
	"RemoteEvent",
	"RemoteFunction",
	"UnreliableRemoteEvent",
	"FireClient",
	"FireAllClients",
	"FireServer",
	"InvokeServer",
	"OnServerEvent",
	"OnServerInvoke",
	"ProcessReceipt",
	"PromptProductPurchase",
	"PromptGamePassPurchase",
}

-- Words that may not appear in ride code or in the ride's Config block (whole words, any case).
local BANNED_WORDS = {
	"ticket",
	"tickets",
	"payout",
	"payouts",
	"aura",
	"quest",
	"quests",
	"reward",
	"rewards",
	"wallet",
	"robux",
	"gift",
	"perk",
	"prize",
	"prizes",
	"wheel",
	"coins",
	"xp",
}

-- The reward and data code that must never know about the ride.
local REWARD_MODULES = {
	"src/server/DataService.luau",
	"src/server/TicketService.luau",
	"src/server/TicketWallet.luau",
	"src/server/PayoutRules.luau",
	"src/server/AuraService.luau",
	"src/server/AuraLedger.luau",
	"src/server/QuestService.luau",
	"src/server/GiftService.luau",
	"src/server/PerkService.luau",
	"src/server/ShopService.luau",
	"src/server/WheelService.luau",
	"src/server/StationService.luau",
	"src/server/GamePayouts.luau",
	"src/server/ProfileSchema.luau",
	"src/server/ReceiptRules.luau",
}

-- The code of a Luau file with its comments taken out (line comments, block comments, and a `--` inside a string left alone).
local function stripComments(source: string): string
	local out = {}
	local i, n = 1, #source
	local quote
	while i <= n do
		local c = string.sub(source, i, i)
		if quote then
			table.insert(out, c)
			if c == "\\" then
				table.insert(out, string.sub(source, i + 1, i + 1))
				i += 1
			elseif c == quote then
				quote = nil
			end
			i += 1
		elseif c == '"' or c == "'" then
			quote = c
			table.insert(out, c)
			i += 1
		elseif string.sub(source, i, i + 1) == "--" then
			local long = string.match(source, "^%-%-%[(=*)%[", i)
			if long then
				local close = string.find(source, "]" .. long .. "]", i, true)
				i = if close then close + #long + 2 else n + 1
			else
				local eol = string.find(source, "\n", i, true)
				i = eol or n + 1
			end
		else
			table.insert(out, c)
			i += 1
		end
	end
	return table.concat(out)
end

local function hasWord(text: string, word: string): boolean
	return string.find(text, "%f[%w_]" .. word .. "%f[^%w_]") ~= nil
end

return function(t)
	t.tag("bumper", "economy")

	local Config = t.load("src/shared/Config.luau")

	-- The scan works (a scan that cannot fail proves nothing) ---------------------------------------------------------------------
	local sample = stripComments('local a = 1 -- addTickets here\n--[[ InGame\nonMatch ]] local b = "x -- addTickets" -- tail\nlocal c = 2')
	t.check("the comment stripper drops a line comment", string.find(sample, "here", 1, true) == nil)
	t.check("the comment stripper drops a block comment", string.find(sample, "InGame", 1, true) == nil and string.find(sample, "onMatch", 1, true) == nil)
	t.check("the comment stripper keeps a -- inside a string (so a hidden call there is still seen)", string.find(sample, '"x -- addTickets"', 1, true) ~= nil)
	t.check("the comment stripper keeps the code round a comment", string.find(sample, "local c = 2", 1, true) ~= nil)
	t.check("hasWord finds a whole word and skips a longer one", hasWord("x.addTickets(1)", "addTickets") and not hasWord("addTicketsLater", "addTickets"))
	t.check("hasWord is not fooled by 'aura' inside another word", not hasWord("laura", "aura") and hasWord("the aura", "aura"))

	-- The ride modules ---------------------------------------------------------------------------------------------------------------
	local scanned = 0
	for _, path in RIDE_MODULES do
		if fs.isFile(path) then
			scanned += 1
			local code = stripComments(fs.readFile(path))
			local lower = string.lower(code)
			for _, token in BANNED_TOKENS do
				t.check(path .. " has no `" .. token .. "`", not hasWord(code, token))
			end
			for _, word in BANNED_WORDS do
				t.check(path .. " has no word `" .. word .. "`", not hasWord(lower, word))
			end
			for line in string.gmatch(code, "[^\n]+") do
				if string.find(line, "require", 1, true) then
					for _, module in BANNED_REQUIRES do
						t.check(path .. " does not require " .. module .. " (" .. string.sub(line, 1, 60) .. ")", string.find(line, module, 1, true) == nil)
					end
					t.check(
						path .. " does not require Net (no remote: driving is a VehicleSeat, exit is Humanoid.Sit)",
						string.find(line, "Net%f[^%w_]") == nil
					)
				end
			end
			-- Analytics, if a module sends any, may not look like a payout (the card's metrics are counts of rides, never rewards).
			for line in string.gmatch(code, "[^\n]+") do
				if string.find(line, "Analytics", 1, true) then
					local lowerLine = string.lower(line)
					for _, word in { "earn", "win", "won", "grant", "award", "claim", "spend" } do
						t.check(path .. " analytics line has no `" .. word .. "`", not hasWord(lowerLine, word))
					end
				end
			end
		end
	end
	t.check("at least the rules, the plan and the server service were scanned", scanned >= 3)
	t.check("the server service exists", fs.isFile("src/server/BumperCarService.luau"))
	t.check("the rules module exists", fs.isFile("src/shared/BumperRules.luau"))
	t.check("the plan module exists", fs.isFile("src/shared/BumperRinkPlan.luau"))

	-- Config -------------------------------------------------------------------------------------------------------------------------
	t.check("Config.BumperCars exists", type(Config.BumperCars) == "table")
	t.check("Config.Payouts has no BumperCars key", Config.Payouts.BumperCars == nil)
	t.check("Config.GameNames has no BumperCars key", Config.GameNames.BumperCars == nil)
	t.check("Config.SeatsRequired has no BumperCars key", Config.SeatsRequired.BumperCars == nil)
	t.check(
		"no game type of the ride exists (it is not a station)",
		(function()
			for name in Config.GameNames do
				if string.find(string.lower(name), "bumper", 1, true) then
					return false
				end
			end
			return true
		end)()
	)
	local function scanTable(prefix: string, tbl: any)
		for key, value in tbl do
			local name = prefix .. "." .. tostring(key)
			local lowerKey = string.lower(tostring(key))
			for _, word in BANNED_WORDS do
				t.check("Config key " .. name .. " has no word `" .. word .. "`", not hasWord(lowerKey, word) and not string.find(lowerKey, word .. "$"))
			end
			if type(value) == "string" then
				local lowerValue = string.lower(value)
				for _, word in BANNED_WORDS do
					t.check("Config value " .. name .. " has no word `" .. word .. "`", not hasWord(lowerValue, word))
				end
			elseif type(value) == "table" then
				scanTable(name, value)
			end
		end
	end
	scanTable("BumperCars", Config.BumperCars)

	-- The reward code never mentions the ride ------------------------------------------------------------------------------------------
	for _, path in REWARD_MODULES do
		if fs.isFile(path) then
			local lower = string.lower(stripComments(fs.readFile(path)))
			t.check(path .. " does not mention the bumper cars", string.find(lower, "bumper", 1, true) == nil)
		end
	end
	local net = fs.readFile("src/shared/Net.luau")
	t.check("Net.luau has no bumper remote", string.find(string.lower(net), "bumper", 1, true) == nil)
end
