--!nonstrict
-- Scenario: the Equip remote is rate limited (card dea276, security audit M1), with the real CosmeticService and DataService on the
-- virtual clock. A flood of Equip from one player does a bounded amount of work (each applied call pushes the whole profile),
-- another player is not slowed down, and a player who taps at a human rate is never cut.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("cosmetics", "security")

	local function boot(w)
		Game.start(w, { "Analytics", "DataService", "CosmeticService" })
		local Config = Game.config(w)
		local Catalog = w:require("src/shared/Catalog.luau")
		return Config, Catalog.Items[1].id
	end

	-- How many times the server pushed the profile to a player (one per Equip call that did any work).
	local function pushes(w, player): number
		return #w:events(player, "Profile")
	end

	scenario(t, "a flood of Equip is cut to the bucket and other players are not slowed", { isStudio = true }, function(w)
		local Config, itemId = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		Game.profile(w, ann).inventory[itemId] = true
		Game.profile(w, bea).inventory[itemId] = true
		local limit = Config.RemoteGuard.Equip

		local before = pushes(w, ann)
		for _ = 1, 1000 do
			w:fire(ann, "Equip", itemId)
		end
		w:expectEqual("1,000 calls in one instant: only the burst did any work", pushes(w, ann) - before, limit.Burst)

		before = pushes(w, bea)
		w:fire(bea, "Equip", itemId)
		w:expectEqual("Bea's call still works", pushes(w, bea) - before, 1)

		-- A second later the bucket holds PerSecond calls again.
		w:advance(1)
		before = pushes(w, ann)
		for _ = 1, 100 do
			w:fire(ann, "Equip", itemId)
		end
		w:expectEqual("one second later: PerSecond more calls", pushes(w, ann) - before, limit.PerSecond)
		w:expect("no handler raised", #w.scheduler.errors == 0)
	end)

	scenario(t, "a player who toggles in a loop logs only a few equip events", { isStudio = true }, function(w)
		local Config, itemId = boot(w)
		local Analytics = w:require("src/server/Analytics.luau")
		local logged = 0
		local original = Analytics.custom
		Analytics.custom = function(player, name, ...)
			if name == "CosmeticEquipped" then
				logged += 1
			end
			return original(player, name, ...)
		end
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.profile(w, ann).inventory[itemId] = true
		for _ = 1, 100 do
			w:advance(0.3)
			w:fire(ann, "Equip", itemId)
		end
		w:expect("some equips were logged", logged >= 1)
		w:expect(
			"but at most the burst plus one every 10 s (30 s of play)",
			logged <= Config.RemoteGuard.EquipAnalytics.Burst + 30 * Config.RemoteGuard.EquipAnalytics.PerSecond + 1
		)
	end)

	scenario(t, "taps at a human rate are never cut", { isStudio = true }, function(w)
		local _, itemId = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.profile(w, ann).inventory[itemId] = true
		local before = pushes(w, ann)
		for _ = 1, 60 do
			w:advance(0.4)
			w:fire(ann, "Equip", itemId)
		end
		w:expectEqual("60 taps, one every 0.4 s, all applied", pushes(w, ann) - before, 60)
	end)
end
