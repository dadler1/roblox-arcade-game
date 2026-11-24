-- The remote fuzz's "nothing earned on a malformed call" invariant and the paths that may pay a player (card 76ec66: the fuzz run once
-- reported "Flex changed 10 -> 20"; the cause is a legitimate payout in the same window, not a bug). Flex is written only by the
-- aura ledger, and the payouts the invariant excuses are exactly the ones the player is told about: a match result, an aura battle
-- (MogState "aura") and a tournament placing (TournamentState reward). Source pins: the run itself is the L2 scenario `fuzz`.

local fs = require("@lune/fs")

return function(t)
	t.tag("economy")
	local Config = t.load("src/shared/Config.luau")

	-- 10 -> 20: a new profile's aura plus one 10 Flex semi-finalist placing (a battle win of 10 gives the same figure)
	t.equal("the start aura is 10", Config.Aura.StartAura, 10)
	t.equal("a semi-finalist placing pays 10", Config.Tournament.Flex.semi, 10)

	-- Every write to a profile's flex is in the ledger (or the schema repair): a new writer must be added to this list on purpose.
	local ALLOWED = { ["AuraLedger.luau"] = true, ["ProfileSchema.luau"] = true }
	local writers = {}
	for _, name in fs.readDir("src/server") do
		if name:match("%.luau$") and not ALLOWED[name] then
			local source = fs.readFile("src/server/" .. name)
			for line in source:gmatch("[^\r\n]+") do
				local code = line:gsub("%-%-.*$", "")
				if code:match("%.flex%s*[%+%-]?=[^=]") then
					table.insert(writers, name .. ": " .. line)
				end
			end
		end
	end
	t.equal("no server file outside the ledger writes a profile's flex: " .. table.concat(writers, " | "), #writers, 0)

	local ledger = fs.readFile("src/server/AuraLedger.luau")
	local count = 0
	for _ in ledger:gmatch("%.flex%s*[%+%-]=") do
		count += 1
	end
	t.check("the ledger still writes flex (the pin above is not vacuous): " .. count, count >= 4)

	-- The payouts the fuzz invariant excuses are the ones the player is told about.
	local fuzz = fs.readFile("tests/scenarios/fuzz.scenario.luau")
	for _, pin in
		{
			'w:events(player, "MatchResult")',
			'event.args[1].kind == "aura"',
			'w:events(player, "TournamentState")',
			"event.args[1].reward ~= nil",
		}
	do
		t.check("the fuzz invariant excuses " .. pin, fuzz:find(pin, 1, true) ~= nil)
	end
	local service = fs.readFile("src/server/TournamentService.luau")
	t.check("a tournament placing reaches the player in TournamentState", service:find("reward = rewards[player.UserId]", 1, true) ~= nil)
	local aura = fs.readFile("src/server/AuraService.luau")
	local _, auraEvents = aura:gsub('kind = "aura"', "")
	t.check("AuraService tells the player about a battle payout (kind aura)", auraEvents >= 2)
end
