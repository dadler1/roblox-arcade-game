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

	-- Pets only (R-0070): an owned retired item (a hat, a back item, an emote, an animation) is never worn. The request is dropped
	-- with no error and no push; a pet still equips.
	scenario(t, "an equip for a retired item is refused with no error; a pet still equips", { isStudio = true }, function(w)
		local _, petId = boot(w)
		local Catalog = w:require("src/shared/Catalog.luau")
		local ann = Game.join(w, "Ann", { userId = 1 })
		local p = Game.profile(w, ann)
		local retired = { "EspressoBeanie", "PopcornPack", "FootTapper", "BigWave" }
		for _, id in retired do
			w:expect(id .. " is retired", Catalog.isRetired(id))
			p.inventory[id] = true
		end
		local before = pushes(w, ann)
		for _, id in retired do
			w:advance(0.5)
			w:fire(ann, "Equip", id)
		end
		w:expectEqual("no retired equip pushed the profile", pushes(w, ann) - before, 0)
		w:expectEqual("no Hat slot", p.equipped.Hat, nil)
		w:expectEqual("no Back slot", p.equipped.Back, nil)
		w:expectEqual("no Anim_idle slot", p.equipped.Anim_idle, nil)
		local character = w:player(ann).Character
		w:expect("no hat accessory on the character", character == nil or character:FindFirstChild("Cosmetic_Hat") == nil)
		w:expect("no handler raised", #w.scheduler.errors == 0)

		p.inventory[petId] = true
		p.equipped.Pet = nil
		w:advance(0.5)
		before = pushes(w, ann)
		w:fire(ann, "Equip", petId)
		w:expectEqual("a pet equips", p.equipped.Pet, petId)
		w:expectEqual("and pushes the profile once", pushes(w, ann) - before, 1)
	end)
end
