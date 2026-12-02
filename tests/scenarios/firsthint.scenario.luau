--!nonstrict
-- Scenario: the first-steps hint's claw stage (R-0076) through the real DataService, Analytics and WheelService. A new
-- profile gets Config.StartingTickets as earned tickets. After the first match the Profile push sends "claw" while aura
-- battles are hidden, notes seen.ClawOffered once and never writes ArenaOffered. The first claw play ends the hint at
-- once, and a later session does not offer the claw again. With battles live the arena stage still comes first.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("firsthint", "data", "risk-high")

	local function boot(w, battlesLive: boolean?)
		Game.start(w, { "Analytics", "DataService", "WheelService" }, { battlesOff = not battlesLive })
		return Game.config(w), w:require("src/shared/FirstSteps.luau")
	end

	local function guide(w, player)
		local last = w:lastEvent(player, "Profile")
		return if last then last.args[1].guide else "(no push)"
	end

	local function seen(w, player)
		return Game.profile(w, player).onboarding.seen
	end

	local function finishFirstMatch(w, player)
		w.svc.Analytics.step(player, "FirstMatchFinished")
		w:advance(0.25)
	end

	scenario(t, "a new profile gets the welcome grant as earned tickets", { isStudio = true }, function(w)
		local Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 31 })
		local p = Game.profile(w, ann)
		w:expectEqual("the welcome grant is 40 (Daniel, 2026-12-02)", Config.StartingTickets, 40)
		w:expectEqual("a new profile holds the grant", p.tickets, Config.StartingTickets)
		w:expectEqual("none of it counts as bought", p.paidTickets, 0)
		w:expect("the grant alone is less than a Basic Claw", p.tickets < Config.Wheels[1].cost)
		w:expectEqual("a new player starts on the cabinet stage", guide(w, ann), "cabinet")
	end)

	scenario(t, "with battles hidden the first match leads to the claw stage, noted once", { isStudio = true }, function(w)
		local Config, FirstSteps = boot(w)
		w:expectEqual("battles are hidden in the shipped Config", Config.AuraBattles.Live, false)
		local ann = Game.join(w, "Ann", { userId = 32 })
		w:advance(30)
		finishFirstMatch(w, ann)
		w:expectEqual("the push after the first match sends the claw stage", guide(w, ann), "claw")
		local offeredAt = seen(w, ann)[FirstSteps.CLAW_OFFERED_KEY]
		w:expect("ClawOffered is written", type(offeredAt) == "number")
		w:expectEqual("ArenaOffered is never written while battles are hidden", seen(w, ann)[FirstSteps.OFFERED_KEY], nil)
		w:advance(20)
		w.svc.DataService.push(ann)
		w:expectEqual("the claw stage stays on in this session", guide(w, ann), "claw")
		w:expectEqual("ClawOffered keeps its first value", seen(w, ann)[FirstSteps.CLAW_OFFERED_KEY], offeredAt)
		w:expectEqual("still no ArenaOffered", seen(w, ann)[FirstSteps.OFFERED_KEY], nil)
	end)

	scenario(t, "the first claw play ends the hint within 1 s", { isStudio = true }, function(w)
		local Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 33 })
		finishFirstMatch(w, ann)
		w:expectEqual("the claw stage is on", guide(w, ann), "claw")
		Game.data(w).addTickets(ann, Config.Wheels[1].cost - Game.tickets(w, ann), "test")
		w:expectEqual("the claw stage stays on while the player can pay", guide(w, ann), "claw")
		local ok = w:invoke("Ann", "SpinWheel", Config.Wheels[1].id)
		w:advance(1)
		w:expectEqual("the claw play works", ok, true)
		w:expect("FirstSpin is noted", type(seen(w, ann).FirstSpin) == "number")
		w:expectEqual("the push after the claw play ends the hint", guide(w, ann), nil)
	end)

	scenario(t, "a later session does not offer the claw again", { isStudio = true }, function(w)
		local _, FirstSteps = boot(w)
		local ann = Game.join(w, "Ann", { userId = 34 })
		finishFirstMatch(w, ann)
		w:expectEqual("the claw stage is on", guide(w, ann), "claw")
		Game.leave(w, "Ann", 3)
		local again = Game.join(w, "Ann", { userId = 34 })
		w:expect("the saved profile kept ClawOffered", type(seen(w, again)[FirstSteps.CLAW_OFFERED_KEY]) == "number")
		w:expectEqual("the next session shows no hint", guide(w, again), nil)
	end)

	scenario(t, "an old profile with no ClawOffered key gets the claw stage", { isStudio = true }, function(w)
		local _, FirstSteps = boot(w)
		local ann = Game.join(w, "Ann", { userId = 35 })
		-- An older build used up the arena offer while battles were hidden; the key ClawOffered does not exist yet.
		local s = seen(w, ann)
		s.FirstMatchFinished = 100
		s[FirstSteps.OFFERED_KEY] = 110
		w.svc.DataService.push(ann)
		w:expectEqual("the claw stage shows", guide(w, ann), "claw")
		w:expect("and is noted", type(s[FirstSteps.CLAW_OFFERED_KEY]) == "number")
	end)

	-- Review finding 1 (and roblox 4): an outage profile is a blank default, and Analytics logs no FirstSpin for it, so the
	-- claw stage could never end. It gets no hint at all.
	scenario(t, "a temporary profile gets no hint", { isStudio = true }, function(w)
		local Config = boot(w)
		w.datastore:seed("PlayerData_studio", "u_37", { schemaVersion = 2, tickets = 321 })
		w.datastore:failNext("UpdateAsync", 4)
		local ann = Game.join(w, "Ann", { userId = 37, settle = 15 })
		w:expect("a temporary profile", Game.data(w).isTemporary(ann))
		w:expectEqual("no hint on the first push", guide(w, ann), nil)
		finishFirstMatch(w, ann)
		w.svc.DataService.push(ann)
		w:expectEqual("no claw stage after a match either", guide(w, ann), nil)
		Game.data(w).addTickets(ann, Config.Wheels[1].cost, "test")
		w:expectEqual("nor once the player can pay", guide(w, ann), nil)
	end)

	scenario(t, "with battles live the arena stage comes first and the claw waits", { isStudio = true }, function(w)
		local _, FirstSteps = boot(w, true)
		local ann = Game.join(w, "Ann", { userId = 36 })
		finishFirstMatch(w, ann)
		w:expectEqual("the push sends the arena stage", guide(w, ann), "arena")
		w:expect("ArenaOffered is written", type(seen(w, ann)[FirstSteps.OFFERED_KEY]) == "number")
		w:expectEqual("ClawOffered is not written", seen(w, ann)[FirstSteps.CLAW_OFFERED_KEY], nil)
	end)
end
