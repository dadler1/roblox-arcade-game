--!nonstrict
-- Scenario: pets earn the aura score (R-0067, docs/cards/pet-aura.md) with aura battles hidden (R-0066, the shipped
-- Config.AuraBattles.Live = false), on the real DataService, AuraService and MogService and the virtual clock. Covers the free
-- starter pet (a new player and an old save with no pet own and wear it; an old save with a pet is unchanged; a reload adds
-- nothing), 16 aura after 10 ticks (AC4), the retired ticket boost not touching aura (AC5), no shield with battles off (AC9),
-- Hide aura clearing the attribute at once (AC10), the "maxed" message once in a window (AC12) and no offline earning (AC13).

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("aura", "launch", "data")

	local SERVICES = { "Analytics", "DataService", "QuestService", "AuraService", "MogService" }
	local STORE = "PlayerData_studio"

	local function boot(w)
		local svc = Game.start(w, SERVICES, { battlesOff = true }) -- the shipped switch: battles hidden
		return svc, Game.config(w)
	end

	local function until_(w, cond, maxSeconds: number): boolean
		local waited = 0
		while not cond() and waited < maxSeconds do
			w:advance(0.25)
			waited += 0.25
		end
		return cond()
	end

	local function ticks(w, player, field: string?): number
		local n = 0
		for _, e in w:events(player, "MogState") do
			local msg = e.args[1]
			if msg.kind == "auraTick" and (field == nil or msg[field]) then
				n += 1
			end
		end
		return n
	end

	scenario(t, "a new player owns and wears the starter pet and shows 16 aura after 10 ticks", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local A = Config.Aura
		w:expectEqual("battles are hidden", Config.AuraBattles.Live, false)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local p = Game.profile(w, ann)
		w:expectEqual("AC6 the new player owns the starter pet", p.inventory[A.Passive.StarterPet], true)
		w:expectEqual("AC6 and wears it", p.equipped.Pet, A.Passive.StarterPet)
		w:expectEqual(
			"AC6 it is the only item",
			(function()
				local n = 0
				for _ in p.inventory do
					n += 1
				end
				return n
			end)(),
			1
		)
		w:expectEqual("a tick with the starter pet is 0.6", svc.AuraService.tickFor(p), 600)
		w:expect(
			"ten ticks land",
			until_(w, function()
				return p.auraPassive >= 6000
			end, 10 * A.Passive.TickSeconds + 5)
		)
		w:expectEqual("AC4 ten ticks hold 6,000 milli", p.auraPassive, 6000)
		w:expectEqual("AC4 the shown aura is 16", ann:GetAttribute("Aura"), 16)
		w:expectEqual("AC4 the battle ledger does not change", p.flex, A.StartAura)
		w:expectEqual("ten silent tick messages", ticks(w, ann), 10)
		w:expectEqual("no ticket moved", Game.tickets(w, ann), Config.StartingTickets)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "an old save with no pet gets the starter pet once; one with a pet is unchanged", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local A = Config.Aura
		local STARTER = A.Passive.StarterPet
		w.datastore:seed(STORE, "u_21", { schemaVersion = 2, tickets = 77, inventory = { HatTop = true }, equipped = { Hat = "HatTop" }, flex = 40 })
		w.datastore:seed(STORE, "u_22", { schemaVersion = 2, tickets = 5, inventory = { GumballSnail = true }, equipped = {}, flex = 12 })
		local cat = Game.join(w, "Cat", { userId = 21 })
		local dan = Game.join(w, "Dan", { userId = 22 })
		local pc, pd = Game.profile(w, cat), Game.profile(w, dan)
		w:expectEqual("AC6 the old save with no pet owns the starter pet", pc.inventory[STARTER], true)
		w:expectEqual("AC6 and wears it in its empty Pet slot", pc.equipped.Pet, STARTER)
		w:expectEqual("pets only (R-0070): its hat is taken off at load", pc.equipped.Hat, nil)
		w:expectEqual("and the hat stays in the inventory", pc.inventory.HatTop, true)
		w:expectEqual("its tickets and battle aura load", pc.tickets + pc.flex, 77 + 40)
		w:expectEqual("AC6 the old save with a pet gets no starter pet", pd.inventory[STARTER], nil)
		w:expectEqual("AC6 and its empty Pet slot stays empty", pd.equipped.Pet, nil)
		w:expectEqual("its owned pet counts for the collection only", #w.svc.AuraService.otherPets(pd), 1)
		-- The load wrote the starter pet into the store; a rejoin adds nothing.
		Game.leave(w, "Cat", 3)
		local stored = Game.stored(w, cat)
		w:expectEqual("the saved inventory holds the starter pet", stored.inventory[STARTER], true)
		w:expectEqual("the saved slot holds it", stored.equipped.Pet, STARTER)
		local again = Game.join(w, "Cat", { userId = 21 })
		local pc2 = Game.profile(w, again)
		w:expectEqual("AC6 a rejoin keeps the same inventory", pc2.inventory.HatTop and pc2.inventory[STARTER], true)
		w:expectEqual("AC6 a rejoin keeps the same slot", pc2.equipped.Pet, STARTER)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "the retired ticket boost gives no aura", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local A = Config.Aura
		-- An old save that still holds the retired 2x boost (boostUntil, card A3d) far in the future, and one that does not.
		w.datastore:seed(STORE, "u_31", { schemaVersion = 2, boostUntil = os.time() + 86400 * 365 })
		w.datastore:seed(STORE, "u_32", { schemaVersion = 2 })
		local eve = Game.join(w, "Eve", { userId = 31 })
		local fay = Game.join(w, "Fay", { userId = 32 })
		local pe, pf = Game.profile(w, eve), Game.profile(w, fay)
		w:expect(
			"ten ticks land for both",
			until_(w, function()
				return pe.auraPassive >= 6000 and pf.auraPassive >= 6000
			end, 10 * A.Passive.TickSeconds + 5)
		)
		w:expectEqual("AC5 the boosted save earned the same over 10 ticks (0 difference)", pe.auraPassive - pf.auraPassive, 0)
	end)

	scenario(t, "with battles hidden there is no shield, and Hide aura clears the number at once", { isStudio = true }, function(w)
		local _, Config = boot(w)
		w.datastore:seed(STORE, "u_41", { schemaVersion = 2, duelsOff = true })
		local gus = Game.join(w, "Gus", { userId = 41 })
		w:expectEqual("Battles off is saved on", Game.profile(w, gus).duelsOff, true)
		w:expectEqual("AC9 no shield while battles are hidden", gus:GetAttribute("AuraShield"), nil)
		w:expect("the number is shown", type(gus:GetAttribute("Aura")) == "number")
		-- The Customize chip sends the same switch the Mog menu row sends.
		w:fire(gus, "MogSetting", { hideAura = true })
		w:advance(1)
		w:expectEqual("AC10 the attribute is nil within 1 s", gus:GetAttribute("Aura"), nil)
		w:expectEqual("AC10 the profile is hidden", Game.profile(w, gus).auraHidden, true)
		w:expectEqual("AC9 still no shield", gus:GetAttribute("AuraShield"), nil)
		w:fire(gus, "MogSetting", { hideAura = false })
		w:advance(Config.Mog.SettingGapSeconds + 1)
		w:fire(gus, "MogSetting", { hideAura = false })
		w:advance(1)
		w:expect("the number shows again", type(gus:GetAttribute("Aura")) == "number")
		w:expectEqual("AC9 no shield after showing again", gus:GetAttribute("AuraShield"), nil)
		-- With battles live again, Battles off shows its shield (the old behaviour).
		Config.AuraBattles.Live = true
		w:advance(Config.Aura.Passive.TickSeconds + 1)
		w:expectEqual("with battles live the shield returns", gus:GetAttribute("AuraShield"), true)
		Config.AuraBattles.Live = false
	end)

	scenario(t, "the daily maximum says maxed once and no aura is earned offline", { isStudio = true }, function(w)
		local _, Config = boot(w)
		local A = Config.Aura
		local cap = A.Passive.DailyCap * A.Passive.StoreScale
		local hal = Game.join(w, "Hal", { userId = 51 })
		local p = Game.profile(w, hal)
		p.auraPassiveToday = { t = os.time(), earned = cap - 900 }
		w:advance(A.Passive.TickSeconds * 6 + 1)
		w:expectEqual("the window is full", p.auraPassiveToday.earned, cap)
		w:expectEqual("AC12 maxed is said once in the window", ticks(w, hal, "maxed"), 1)
		w:expect(
			"AC12 the last tick says rest",
			(function()
				local lastTick
				for _, e in w:events(hal, "MogState") do
					if e.args[1].kind == "auraTick" then
						lastTick = e.args[1]
					end
				end
				return lastTick ~= nil and lastTick.rest == true
			end)()
		)
		-- AC13: leave, wait two hours, rejoin: the passive ledger is what it was at the leave.
		local atLeave = p.auraPassive
		Game.leave(w, "Hal", 3)
		w:expectEqual("the leave saved the passive ledger", Game.stored(w, hal).auraPassive, atLeave)
		w:advance(2 * 3600)
		local back = Game.join(w, "Hal", { userId = 51 })
		w:expectEqual("AC13 no aura was earned offline", Game.profile(w, back).auraPassive, atLeave)
	end)
end
