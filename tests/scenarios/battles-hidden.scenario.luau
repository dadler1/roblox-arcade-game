--!nonstrict
-- Scenario: aura battles are hidden for launch (R-0066, Config.AuraBattles.Live = false). The server is the gate: a challenge, an
-- accept, a rematch vote, a tournament sign-up, a press on a regular and a tournament match all do nothing, with no notice, no
-- state message and no error; no regular carries a battle prompt; the quest board never deals the battle goal.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("mog", "launch")

	local SERVICES = { "Analytics", "DataService", "QuestService", "StationService", "BoardService", "MogService", "RegularService", "TournamentService" }

	local function boot(w)
		Game.arena(w)
		local svc = Game.start(w, SERVICES, { battlesOff = true })
		return svc, Game.config(w)
	end

	scenario(t, "the shipped switch is off", { isStudio = true }, function(w)
		local _, Config = boot(w)
		w:expectEqual("aura battles are not live at launch", Config.AuraBattles.Live, false)
	end)

	scenario(t, "a challenge, an accept and a rematch vote are refused with the switch off", { isStudio = true }, function(w)
		boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		w:advance(1)
		w:fire(ann, "MogChallenge", bea.UserId)
		w:advance(0.6)
		w:expectEqual("Bea sees no challenge", #w:events(bea, "MogState"), 0)
		w:expectEqual("Ann sees no outgoing card", #w:events(ann, "MogState"), 0)
		w:expectEqual("neither gets a notice", #w:events(ann, "Notice") + #w:events(bea, "Notice"), 0)
		w:fire(bea, "MogRespond", ann.UserId, true)
		w:fire(ann, "MogRematchVote", true)
		w:advance(1)
		w:expectEqual("an accept starts nothing", #w:events(ann, "MogState") + #w:events(bea, "MogState"), 0)
		w:expect("nobody is in a match", w.svc.MogService.matchOf(ann) == nil and w.svc.MogService.matchOf(bea) == nil)
	end)

	scenario(t, "a tournament sign-up is refused and no sign-up ever opens", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		w:advance(Config.Tournament.FirstSignupDelay + 5)
		w:fire(ann, "TournamentJoin", true)
		w:advance(1)
		w:expectEqual("no tournament message at all", #w:events(ann, "TournamentState"), 0)
		w:expectEqual("no notice either", #w:events(ann, "Notice"), 0)
		w:expect("a tournament match is refused", select(1, w.svc.MogService.startTournament({ player = ann }, { player = ann }, function() end)) == nil)
	end)

	scenario(t, "a press on a regular does nothing and no regular has a battle prompt", { isStudio = true }, function(w)
		boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		w:advance(3)
		w.svc.RegularService.challenge(ann, 1)
		w.svc.RegularService.challenge(ann, -1)
		w:advance(1)
		w:expectEqual("no state message", #w:events(ann, "MogState"), 0)
		w:expectEqual("no notice", #w:events(ann, "Notice"), 0)
		w:expect("Ann is in no match", w.svc.MogService.matchOf(ann) == nil)
		local prompts = 0
		for _, d in w.workspace:GetDescendants() do
			if d.Name == "MogPrompt" then
				prompts += 1
			end
		end
		w:expectEqual("no regular carries a MogPrompt", prompts, 0)
	end)

	scenario(t, "the quest board never deals the battle goal", { isStudio = true }, function(w)
		boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		w.svc.QuestService.dev("unlock", ann, "Snake")
		local sawMog = false
		for _ = 1, 40 do
			if string.find(w.svc.QuestService.dev("day", ann, 1), "finishMog", 1, true) then
				sawMog = true
			end
		end
		w:expect("no day brings a finishMog goal", not sawMog)
	end)
end
