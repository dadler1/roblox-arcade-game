--!nonstrict
-- Scenario: the mog and arena analytics events (card 76c422), with the real Analytics, DataService, MogService, RegularService and
-- TournamentService on the virtual clock: MogStarted, MogFinished, MogRematch, MogMoveSet, ArenaVisit and TournamentSignup. The
-- events hold fixed words and the playtime bucket only (checked in analytics.spec); here the server logs the right one at the right time.

local roblox = require("@lune/roblox")
local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("mog", "tournament", "analytics")

	local SERVICES = { "Analytics", "DataService", "QuestService", "MogService", "RegularService", "TournamentService" }

	local function boot(w)
		local arena = Game.arena(w)
		local svc = Game.start(w, SERVICES)
		return svc, Game.config(w), arena
	end

	-- The custom events with this name logged for a user, oldest first (each is { name, value, fields }).
	local function logged(svc, userId: number, name: string)
		local out = {}
		for _, e in svc.Analytics.recent() do
			if e.kind == "custom" and e.player == userId and e.args.name == name then
				table.insert(out, e.args)
			end
		end
		return out
	end

	local function count(w, player, kind: string): number
		local n = 0
		for _, e in w:events(player, "MogState") do
			if e.args[1].kind == kind then
				n += 1
			end
		end
		return n
	end

	local function until_(w, cond, maxSeconds: number): boolean
		local waited = 0
		while not cond() and waited < maxSeconds do
			w:advance(0.5)
			waited += 0.5
		end
		return cond()
	end

	scenario(t, "a casual battle logs MogStarted, MogFinished and a timed-out rematch for each player", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1, friends = { 2 } })
		local bea = Game.join(w, "Bea", { userId = 2, friends = { 1 } })
		Game.winLose(w, ann, bea)
		w:fire(ann, "MogChallenge", bea.UserId)
		w:advance(0.6)
		w:fire(bea, "MogRespond", ann.UserId, true)
		w:advance(0.2)
		local started = logged(svc, 1, "MogStarted")
		w:expectEqual("Ann has one MogStarted", #started, 1)
		w:expectEqual("it is a casual battle", started[1].fields.CustomField01, "casual")
		w:expectEqual("and a new one, not a rematch", started[1].fields.CustomField02, "new")
		w:expectEqual("Bea has one too", #logged(svc, 2, "MogStarted"), 1)

		w:expect(
			"the battle ended for both",
			until_(w, function()
				return count(w, ann, "exit") > 0 and count(w, bea, "exit") > 0
			end, 200)
		)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		local annEnd, beaEnd = logged(svc, 1, "MogFinished"), logged(svc, 2, "MogFinished")
		w:expectEqual("Ann has one MogFinished", #annEnd, 1)
		w:expectEqual("the winner logs win", annEnd[1].fields.CustomField02, "win")
		w:expectEqual("the loser logs loss", beaEnd[1].fields.CustomField02, "loss")
		w:expectEqual("with the kind", annEnd[1].fields.CustomField01, "casual")
		w:expect("the value is the battle's seconds", annEnd[1].value >= 1)
		local rematch = logged(svc, 1, "MogRematch")
		w:expectEqual("the unanswered rematch window logs once", #rematch, 1)
		w:expectEqual("as a timeout", rematch[1].fields.CustomField01, "timeout")
		w:expect("no handler raised", #w.scheduler.errors == 0)
	end)

	scenario(t, "ArenaVisit is logged once, the first time a player stands in the arena", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		Config.Venue.Layout = "redesign" -- the scenarios pin the old layout, which has no arena rotunda; the live place runs the redesign
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		w:advance(3)
		w:expectEqual("nobody in the arena: no visit", #logged(svc, 1, "ArenaVisit"), 0)
		ann.Character.HumanoidRootPart.Position = roblox.Vector3.new(100, 0, -58) -- the rotunda's centre
		w:advance(3)
		w:expectEqual("one visit", #logged(svc, 1, "ArenaVisit"), 1)
		w:advance(5)
		w:expectEqual("not again while she stays", #logged(svc, 1, "ArenaVisit"), 1)
		ann.Character.HumanoidRootPart.Position = roblox.Vector3.new(1000, 0, 1000)
		w:advance(3)
		ann.Character.HumanoidRootPart.Position = roblox.Vector3.new(100, 0, -58)
		w:advance(3)
		w:expectEqual("not again after a second visit", #logged(svc, 1, "ArenaVisit"), 1)
		w:expectEqual("Bea never went", #logged(svc, 2, "ArenaVisit"), 0)
		w:expect("no handler raised", #w.scheduler.errors == 0)
		w:expect("Bea joined", bea ~= nil)
	end)

	scenario(t, "setting and clearing a battle move slot logs MogMoveSet with the slot and no item id", { isStudio = true }, function(w)
		local svc = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local Catalog = w:require("src/shared/Catalog.luau")
		local emote = nil
		for _, item in Catalog.Items do
			if item.kind == "Emote" and type(item.animationId) == "string" and item.animationId ~= "" then
				emote = item
				break
			end
		end
		w:expect("the catalog has an emote", emote ~= nil)
		Game.profile(w, ann).inventory[emote.id] = true
		local Config = w:require("src/shared/Config.luau")
		local gap = Config.Mog.MoveSetLogGapSeconds
		w:fire(ann, "MogSlot", "Goofy", emote.id)
		w:advance(gap + 1)
		w:fire(ann, "MogSlot", "Goofy", nil)
		w:advance(gap + 1)
		local events = logged(svc, 1, "MogMoveSet")
		w:expectEqual("two events", #events, 2)
		w:expectEqual("the slot is the field", events[1].fields.CustomField01, "Goofy")
		w:expectEqual("set", events[1].fields.CustomField02, "set")
		w:expectEqual("cleared", events[2].fields.CustomField02, "cleared")
		for _, e in events do
			for _, v in e.fields do
				w:expect("no item id in " .. v, v ~= emote.id)
			end
		end

		-- Clearing an empty slot changes nothing, so it logs nothing.
		w:fire(ann, "MogSlot", "Goofy", nil)
		w:advance(gap + 1)
		w:expectEqual("clearing an empty slot logs nothing", #logged(svc, 1, "MogMoveSet"), 2)

		-- A flood of real changes: set and clear every half second for 12 s. The gap keeps it to about one event per gap.
		for _ = 1, 12 do
			w:fire(ann, "MogSlot", "Aura", emote.id)
			w:advance(Config.Mog.SettingGapSeconds + 0.1)
			w:fire(ann, "MogSlot", "Aura", nil)
			w:advance(Config.Mog.SettingGapSeconds + 0.1)
		end
		local flood = #logged(svc, 1, "MogMoveSet") - 2
		w:expect(("24 changes in 14 s logged at most 2 events (%d)"):format(flood), flood >= 1 and flood <= 2)

		-- A slot the game does not have logs nothing.
		w:fire(ann, "MogSlot", "Pixel Pete", emote.id)
		w:advance(1)
		w:expectEqual("a made-up slot is refused", #logged(svc, 1, "MogMoveSet") - 2 - flood, 0)
	end)

	scenario(t, "TournamentSignup is logged when a player signs up and when they leave", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		w:expect(
			"sign-up opens",
			until_(w, function()
				local state = Game.tournament(w, ann)
				return state ~= nil and state.phase == "signup"
			end, Config.Tournament.FirstSignupDelay + 30)
		)
		w:fire(ann, "TournamentJoin", true)
		local events = logged(svc, 1, "TournamentSignup")
		w:expectEqual("one event after signing up", #events, 1)
		w:expectEqual("signedUp", events[1].fields.CustomField01, "signedUp")
		w:advance(Config.Tournament.JoinGapSeconds + 0.1)
		w:fire(ann, "TournamentJoin", false)
		events = logged(svc, 1, "TournamentSignup")
		w:expectEqual("a second event after leaving", #events, 2)
		w:expectEqual("withdrew", events[2].fields.CustomField01, "withdrew")
		-- A refused sign-up (Sign-up closed or already in) logs nothing more.
		w:advance(Config.Tournament.JoinGapSeconds + 0.1)
		w:fire(ann, "TournamentJoin", false)
		w:expectEqual("leaving twice logs once", #logged(svc, 1, "TournamentSignup"), 2)
	end)
end
