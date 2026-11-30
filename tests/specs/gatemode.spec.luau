--!nonstrict
-- Gate mode (R-0055): the capture-stability hook exists, is a `commands` entry (so DevCommands.run refuses it outside Studio, see
-- devcommands_gate.spec) and has a way back; the client script exists and names the things it freezes.

local fs = require("@lune/fs")

return function(t)
	t.layer("L1")
	t.tag("rig", "visualgate")

	local dev = fs.readFile("src/server/DevCommands.luau")
	local client = fs.readFile("scripts/studio/gate-mode.luau")

	t.test("the server hook is a command with an on and an off path", function()
		t.check("commands.gate exists", string.find(dev, "\nfunction commands.gate(", 1, true) ~= nil)
		t.check("it takes the off action", string.find(dev, 'action ~= "off"', 1, true) ~= nil)
		t.check("it restores what it hid", string.find(dev, "GateOrigT", 1, true) ~= nil and string.find(dev, "GateOrigA", 1, true) ~= nil)
		t.check("it sets the GateMode attribute", string.find(dev, '"GateMode"', 1, true) ~= nil)
	end)

	t.test("the idle motions and the arena clock stand still in gate mode (R-0058)", function()
		local clock = fs.readFile("src/shared/GateClock.luau")
		t.check("GateClock reads the GateMode attribute", string.find(clock, '"GateMode"', 1, true) ~= nil)
		for path, call in
			{
				["src/client/ArcadeAttract.luau"] = "ArcadeAttract.step(GateClock.now()",
				["src/client/ArcadeSigns.luau"] = "ArcadeSigns.step(GateClock.now()",
				["src/client/ArenaCrowd.luau"] = "ArenaCrowd.step(GateClock.now()",
				["src/client/Boards.luau"] = "if GateClock.frozen() then",
				["src/client/Games/Snake.luau"] = "not GateClock.frozen()",
				["src/client/CeilingDrift.luau"] = "Drift.step(GateClock.now()",
				["src/client/Door.luau"] = "if GateClock.frozen() then",
				["src/client/LightShafts.luau"] = "not GateClock.frozen()",
				["src/server/TournamentService.luau"] = "GateClock.countdown(lines.timer)",
			}
		do
			t.check(path .. " uses the still clock", string.find(fs.readFile(path), call, 1, true) ~= nil)
		end
	end)

	t.test("the client script covers toasts, the wheel, the crowd and the camera", function()
		for _, word in { "Toast", "WheelShowcaseModel", "Regulars", "CurrentCamera", "restore", "FirstHintBeam", "AuraTags", "GateCamera" } do
			t.check("gate-mode.luau mentions " .. word, string.find(client, word, 1, true) ~= nil)
		end
		t.check("it starts with --!nonstrict", string.sub(client, 1, 12) == "--!nonstrict")
	end)
end
