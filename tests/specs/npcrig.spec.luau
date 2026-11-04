-- Scenery wearers' accessories (NpcRig): every walker, dancer and DJ gets a hat or back item through NpcRig.addAccessory, which fits it to
-- the head with WearScale like CosmeticService does for players; nothing else in the scenery code puts an accessory straight on a rig.
-- (Studio proves the numbers: dev:Invoke("npchats") and scripts/studio/hat-audit.luau.)

return function(t)
	t.tag("regulars", "venue")
	local fs = require("@lune/fs")
	local rig = fs.readFile("src/server/NpcRig.luau")
	t.check(
		"NpcRig fits a worn accessory with WearScale.factor as scenery",
		string.find(rig, "WearScale.factor(slot, size, measureWearer(model, humanoid), true)", 1, true) ~= nil
	)
	for _, file in { "src/server/RegularService.luau", "src/server/DanceService.luau", "src/server/NpcRig.luau" } do
		local source = fs.readFile(file)
		local direct = 0
		for _ in string.gmatch(source, ":AddAccessory%(") do
			direct += 1
		end
		-- NpcRig.addAccessory itself holds the one direct call.
		t.equal(file .. " puts accessories on only through NpcRig.addAccessory", direct, if file == "src/server/NpcRig.luau" then 1 else 0)
	end
	local service = fs.readFile("src/server/RegularService.luau")
	t.check(
		"the walkers call NpcRig.addAccessory for the hat and the back item",
		string.find(service, 'NpcRig.addAccessory(humanoid, look.hat, "Hat")', 1, true) ~= nil
			and string.find(service, 'NpcRig.addAccessory(humanoid, look.back, "Back")', 1, true) ~= nil
	)
end
