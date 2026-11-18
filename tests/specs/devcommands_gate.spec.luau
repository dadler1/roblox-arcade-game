--!nonstrict
-- Every dev command refuses outside Studio, and a new hook cannot sit outside the `commands` table (R-0054 AC9, docs/cards/playtest-rig.md).
-- A source scan lists the commands and the module's own functions; the engine half loads the real DevCommands with IsStudio false
-- (the fake RunService) and runs every command, expecting the refusal string, no BindableFunction and no change to the player's
-- tickets or profile; the same module with IsStudio true answers (so the refusal is not vacuous).

local fs = require("@lune/fs")
local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("../scenarios/lib/game")

local REFUSAL = "dev commands run in Studio only"
local PATH = "src/server/DevCommands.luau"
-- Functions the module may have besides the `commands` table: the runner, the starter and the pure pool-record helper
-- (a spec of its own, devpool.scenario, covers it). A new one needs a reason here.
local OWN_FUNCTIONS = { run = true, start = true, poolRecord = true }

local function strip(source: string): string
	return (source:gsub("%-%-[^\n]*", ""))
end

return function(t)
	t.layer("L2")
	t.tag("devcommands", "security", "rig")

	local source = strip(fs.readFile(PATH))
	local commandNames = {}
	for name in string.gmatch(source, "\nfunction commands%.([%w_]+)") do
		table.insert(commandNames, name)
	end
	table.sort(commandNames)

	t.test("the scan finds the commands, including the rig's", function()
		t.check("at least 30 commands are listed", #commandNames >= 30)
		t.check("botstate is one of them", table.find(commandNames, "botstate") ~= nil)
	end)

	t.test("nothing but the commands table and the runner is defined on the module", function()
		for name in string.gmatch(source, "\nfunction DevCommands%.([%w_]+)") do
			t.check("DevCommands." .. name .. " is a known own function (add a hook to the `commands` table instead)", OWN_FUNCTIONS[name] == true)
		end
		for name in string.gmatch(source, "\nDevCommands%.([%w_]+)%s*=") do
			t.check("DevCommands." .. name .. " is not assigned outside the commands table", false)
		end
		t.check("the module keeps its two gates", select(2, string.gsub(source, "if not RunService:IsStudio%(%) then", "")) >= 2)
		t.check(
			"run and start gate before they touch a command",
			string.find(source, "function DevCommands.run(command: string, ...)\n\tif not RunService:IsStudio() then\n\t\treturn", 1, true) ~= nil
		)
	end)

	local function boot(w)
		Game.start(w, { "Analytics", "DataService", "StationService", "BoardService", "QuestService" })
		return w:require(PATH)
	end

	scenario(t, "outside Studio every command is refused and nothing changes", { isStudio = false }, function(w)
		local dev = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local profile = Game.profile(w, ann)
		local ticketsBefore = profile.tickets
		local refused = 0
		for _, name in commandNames do
			local answer = dev.run(name, w:player(ann))
			if answer == REFUSAL then
				refused += 1
			else
				w:expect(("command %s is refused outside Studio (answered %s)"):format(name, tostring(answer)), false)
			end
		end
		w:expectEqual("every command was refused", refused, #commandNames)
		w:expectEqual("an unknown command is refused too", dev.run("noSuchCommand"), REFUSAL)
		w:expectEqual("no ticket moved", profile.tickets, ticketsBefore)
		dev.start()
		w:expect("start makes no hook", w.serverStorage == nil or w.serverStorage:FindFirstChild("DevCommands") == nil)
	end)

	scenario(t, "in Studio the same commands answer (the refusal test is not vacuous), and botstate is read-only JSON", { isStudio = true }, function(w)
		local dev = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local profile = Game.profile(w, ann)
		local ticketsBefore = profile.tickets
		w:expect("state answers", dev.run("state", w:player(ann)) ~= REFUSAL)
		local answer = dev.run("botstate", w:player(ann))
		w:expect(
			"botstate answers a JSON line",
			type(answer) == "string" and string.sub(answer, 1, 1) == "{" and string.find(answer, '"inGame"', 1, true) ~= nil
		)
		w:expect(
			"it names the player and the tickets",
			string.find(answer, '"player":"Ann"', 1, true) ~= nil and string.find(answer, '"tickets":', 1, true) ~= nil
		)
		w:expectEqual("it changed nothing", profile.tickets, ticketsBefore)
		w:expect("without a Player argument it reads the first player", string.find(dev.run("botstate"), '"player":"Ann"', 1, true) ~= nil)
	end)
end
