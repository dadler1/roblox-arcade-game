-- Aura battles are hidden for launch (R-0066). One switch, Config.AuraBattles.Live, is off; the quest rules deal no battle goal when
-- the board is told battles are off; How to play has no battle page; every client door into a battle reads the switch.

local fs = require("@lune/fs")

return function(t)
	t.tag("launch")
	local Config = t.load("src/shared/Config.luau")
	local QuestRules = t.load("src/shared/QuestRules.luau")
	local HowToPlay = t.load("src/client/HowToPlay.luau")

	t.equal("the switch ships off", Config.AuraBattles.Live, false)

	-- The quest pool keeps its battle goal (the code stays); the rules never deal it while the context says Duels are off, which is how
	-- QuestService reports a hidden battle (rulesContext).
	local hasMogGoal = false
	for _, goal in Config.Quests.Pool do
		if goal.kind == "mog" then
			hasMogGoal = true
		end
	end
	t.check("the pool still holds the battle goal for later", hasMogGoal)
	local dealt = {}
	for seed = 1, 60 do
		local q = QuestRules.new()
		local ctx = {
			firstGame = "Snake",
			duelsOff = true,
			pick = function(n: number): number
				return ((seed * 7) % n) + 1
			end,
		}
		QuestRules.unlock(q, 100, ctx)
		for index = 1, #Config.Quests.Slots do
			local slot = q.slots[index]
			if slot then
				dealt[slot.id] = true
			end
			for day = 101, 130 do
				QuestRules.refresh(q, day, ctx)
				local s = q.slots[index]
				if s then
					dealt[s.id] = true
				end
			end
		end
	end
	t.check("no battle goal is dealt with battles hidden", dealt.finishMog == nil)

	-- How to play has no battle page.
	for _, guide in HowToPlay do
		local text = string.lower(
			table.concat({ guide.gameType, guide.where, guide.goal, guide.win, guide.controls, guide.tickets, table.concat(guide.steps, " ") }, " ")
		)
		t.check(guide.gameType .. " has no battle text", string.find(text, "battle", 1, true) == nil and string.find(text, "challenge a", 1, true) == nil)
	end

	-- Each client entry reads the switch (a source scan, like the other launch specs).
	local function has(path: string, needle: string): boolean
		return string.find(fs.readFile(path), needle, 1, true) ~= nil
	end
	t.check("the HUD door is present only when battles are live", has("src/client/Main.client.luau", "present = Config.AuraBattles.Live == true"))
	t.check("the battle menu does not open while hidden", has("src/client/Mog.luau", "Config.AuraBattles.Live ~= true"))
	t.check("the arena hint stage is off while hidden", has("src/client/FirstHint.luau", "Config.AuraBattles.Live ~= true"))
	t.check("the regulars carry a prompt only when live", has("src/server/RegularService.luau", "Config.AuraBattles.Live == true"))
	t.check("the quest context reports battles hidden", has("src/server/QuestService.luau", "Config.AuraBattles.Live ~= true"))
	t.check("the tournament join checks the switch", has("src/server/TournamentService.luau", "Config.AuraBattles.Live ~= true"))
end
