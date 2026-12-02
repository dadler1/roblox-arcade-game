--!nonstrict
-- Scenario 2: DataService end to end on a fake data store: profile load, the session lock as
-- implemented (held, stale, lost), schema migration v1 to v2 and "newer", save failure and retry,
-- temporary profiles, the final save on leave, BindToClose, and which store a server uses.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("data", "risk-high")

	local function boot(w, names)
		-- These scenarios count balances from a 20-ticket welcome grant; the shipped grant (40, R-0076) is checked in firsthint.scenario.
		w:require("src/shared/Config.luau").StartingTickets = 20
		Game.start(w, names or { "Analytics", "DataService" })
		return Game.data(w), Game.config(w)
	end

	local function now(w): number
		return math.floor(w.scheduler:unixNow())
	end

	local function storeOf(Data)
		return Data.activeStoreName()
	end

	-- The DataSession analytics outcomes logged so far.
	local function outcomes(w): { string }
		local out = {}
		for _, entry in w:require("src/server/Analytics.luau").recent() do
			if entry.kind == "custom" and entry.args.name == "DataSession" then
				table.insert(out, entry.args.fields.CustomField01 or "?")
			end
		end
		return out
	end

	scenario(t, "a new player gets the starting tickets and the server's lock", { isStudio = true }, function(w)
		local Data, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 11 })
		local profile = Data.get(ann)
		w:expect("a profile is loaded", profile ~= nil)
		w:expectEqual("starting tickets", profile.tickets, Config.StartingTickets)
		w:expectEqual("the Tickets attribute matches", ann:GetAttribute("Tickets"), Config.StartingTickets)
		local stored = Game.stored(w, ann)
		w:expectEqual("the claim wrote the profile", stored.tickets, Config.StartingTickets)
		w:expectEqual("with the current schema version", stored.schemaVersion, 2)
		w:expectEqual("locked to this session", stored.session.id, Data.sessionId(ann))
		w:expectEqual("naming this server", stored.session.job, "job-A")
		w:expect("with a fresh timestamp", stored.session.t <= now(w) and now(w) - stored.session.t <= 2)
		w:expect("the client was sent the profile", w:lastEvent(ann, "Profile") ~= nil)
		w:expect("the data session was logged as acquired", table.find(outcomes(w), "acquired") ~= nil)
	end)

	scenario(t, "Studio and live servers use different stores", {}, function(w)
		local Data = boot(w)
		w:expectEqual("a live server uses the live store", storeOf(Data), "PlayerData_v1")
	end)

	scenario(t, "a Studio server uses the test store unless asked for the live one", { isStudio = true }, function(w)
		local Data = boot(w)
		w:expectEqual("Studio gets the test store", storeOf(Data), "PlayerData_studio")
		local ann = Game.join(w, "Ann")
		w:expect("resetProfile works there", Data.resetProfile(ann) == "reset")
	end)

	scenario(t, "asking for the live store in Studio is honoured, and resetProfile then refuses", { isStudio = true }, function(w)
		w:require("src/shared/Config.luau").Data.UseLiveStoreInStudio = true
		local Data, Config = boot(w)
		w:expectEqual("the live store", storeOf(Data), "PlayerData_v1")
		local ann = Game.join(w, "Ann")
		w:expect("resetProfile refuses on the live store", string.find(Data.resetProfile(ann), "refuses", 1, true) ~= nil)
		w:expectEqual("the profile was left alone", Data.get(ann).tickets, Config.StartingTickets)
	end)

	scenario(t, "autosave rewrites the profile and refreshes the lock", { isStudio = true }, function(w)
		local Data, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 11 })
		local firstStamp = Game.stored(w, ann).session.t
		Data.addTickets(ann, 30, nil)
		w:advance(Config.Data.AutosaveSeconds + 1)
		local stored = Game.stored(w, ann)
		w:expectEqual("the autosave wrote the new balance", stored.tickets, 50)
		w:expect("and refreshed the lock", stored.session.t >= firstStamp + Config.Data.AutosaveSeconds)
		w:expectEqual("still this session's lock", stored.session.id, Data.sessionId(ann))
		w:expect("playtime was added up", stored.playSeconds >= Config.Data.AutosaveSeconds)
	end)

	scenario(t, "another server's fresh lock makes a joiner wait, then kicks them", { isStudio = true }, function(w)
		local Data, Config = boot(w)
		w.datastore:seed("PlayerData_studio", "u_11", { schemaVersion = 2, tickets = 77 })
		w.datastore:plantLock("PlayerData_studio", "u_11", { id = "other-server", job = "job-B", t = now(w) })
		local ann = w:join("Ann", { userId = 11 })
		w:advance(Config.Data.LockWaitSeconds - 1)
		w:expect("still waiting, not kicked yet", ann.Parent ~= nil and Data.get(ann) == nil)
		w:advance(5)
		w:expect("kicked after the wait", ann.Parent == nil)
		w:expect("with the saving message", string.find(w.players.kicks[11] or "", "still saving", 1, true) ~= nil)
		local tries = w.datastore:count("UpdateAsync")
		w:expect("it retried every few seconds (" .. tries .. " tries)", tries >= 8 and tries <= 12)
		w:expect("the other server's lock was left alone", w.datastore:peek("PlayerData_studio", "u_11").session.id == "other-server")
		w:expectEqual("and the save is untouched", w.datastore:peek("PlayerData_studio", "u_11").tickets, 77)
		w:expect("the kick was logged", table.find(outcomes(w), "kicked") ~= nil)
	end)

	scenario(t, "a lock released while the joiner waits lets them in", { isStudio = true }, function(w)
		local Data = boot(w)
		w.datastore:seed("PlayerData_studio", "u_11", { schemaVersion = 2, tickets = 77 })
		w.datastore:plantLock("PlayerData_studio", "u_11", { id = "other-server", job = "job-B", t = now(w) })
		local ann = w:join("Ann", { userId = 11 })
		w.scheduler:delay(7, function()
			w.datastore:plantLock("PlayerData_studio", "u_11", nil)
		end)
		w:advance(12)
		w:expect("the player is in", ann.Parent ~= nil and Data.get(ann) ~= nil)
		w:expectEqual("with the saved tickets", Data.get(ann).tickets, 77)
		w:expectEqual("and this server's lock", Game.stored(w, ann).session.id, Data.sessionId(ann))
		w:expect("the wait was logged as a warning", #w:warnings("Waited") == 1)
	end)

	scenario(t, "a stale lock, or one dated in the future, is taken over", { isStudio = true }, function(w)
		local Data, Config = boot(w)
		w.datastore:seed("PlayerData_studio", "u_11", { schemaVersion = 2, tickets = 41 })
		w.datastore:plantLock("PlayerData_studio", "u_11", { id = "dead-server", job = "job-B", t = now(w) - Config.Data.LockStaleSeconds - 5 })
		w.datastore:seed("PlayerData_studio", "u_12", { schemaVersion = 2, tickets = 42 })
		w.datastore:plantLock("PlayerData_studio", "u_12", { id = "odd-server", job = "job-C", t = now(w) + 100000 })
		local ann = Game.join(w, "Ann", { userId = 11 })
		local bea = Game.join(w, "Bea", { userId = 12 })
		w:expectEqual("Ann got her save", Data.get(ann).tickets, 41)
		w:expectEqual("Bea got hers", Data.get(bea).tickets, 42)
		w:expectEqual("the lock is now ours", Game.stored(w, ann).session.id, Data.sessionId(ann))
		w:expect("the takeover was logged", table.find(outcomes(w), "tookOver") ~= nil)
		w:expect("with a warning", #w:warnings("stale lock") == 2)
	end)

	scenario(t, "a server that loses the lock stops saving and closes the session", { isStudio = true }, function(w)
		local Data, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 11 })
		-- Another server takes the save over (as if this one was cut off for a while).
		w.datastore:plantLock("PlayerData_studio", "u_11", { id = "other-server", job = "job-B", t = now(w) })
		Data.addTickets(ann, 50, nil)
		w:advance(Config.Data.AutosaveSeconds + 1)
		w:expect("the player was kicked", ann.Parent == nil)
		w:expect("with the moved-servers message", string.find(w.players.kicks[11] or "", "another server", 1, true) ~= nil)
		local stored = w.datastore:peek("PlayerData_studio", "u_11")
		w:expectEqual("the other server's lock stays", stored.session.id, "other-server")
		w:expectEqual("tickets earned here were not written over the newer save", stored.tickets, 20)
		w:expect("the lost lock was logged", table.find(outcomes(w), "lostLock") ~= nil)
		w:advance(5)
		local writes = w.datastore:count("UpdateAsync")
		w:advance(Config.Data.AutosaveSeconds * 2)
		w:expectEqual("no later save for that player", w.datastore:count("UpdateAsync"), writes)
		w:expect("canSave is false", not Data.canSave(ann))
	end)

	scenario(t, "a v1 save is migrated, keeping its data and fields this build does not know", { isStudio = true }, function(w)
		local Data = boot(w)
		w.datastore:seed("PlayerData_studio", "u_11", {
			tickets = 77,
			paidTickets = 30,
			inventory = { Hat1 = true },
			receipts = { "old-1" },
			futureField = { note = "from a newer build" },
			flex = 12.7,
		})
		local ann = Game.join(w, "Ann", { userId = 11 })
		local profile = Data.get(ann)
		w:expectEqual("tickets survive", profile.tickets, 77)
		w:expectEqual("paid tickets survive", profile.paidTickets, 30)
		w:expect("inventory survives", profile.inventory.Hat1 == true)
		w:expect("receipts survive", table.find(profile.receipts, "old-1") ~= nil)
		w:expectEqual("flex is made whole", profile.flex, 12)
		w:expectEqual("missing fields get defaults", profile.duelsOff, false)
		local stored = Game.stored(w, ann)
		w:expectEqual("the claim wrote version 2", stored.schemaVersion, 2)
		w:expectEqual("the unknown field is written back as it was", stored.futureField.note, "from a newer build")
		w:expect("the migration was logged", table.find(outcomes(w), "acquired") ~= nil)
		local sessions = {}
		for _, entry in w:require("src/server/Analytics.luau").recent() do
			if entry.kind == "custom" and entry.args.name == "DataSession" then
				table.insert(sessions, entry.args.fields.CustomField02)
			end
		end
		w:expect("as fromV1", table.find(sessions, "fromV1") ~= nil)
	end)

	scenario(t, "wrongly typed fields in a save fall back to defaults instead of crashing", { isStudio = true }, function(w)
		local Data = boot(w)
		w.datastore:seed("PlayerData_studio", "u_11", {
			schemaVersion = 2,
			tickets = "lots",
			inventory = 5,
			boostUntil = "never",
			flex = -50,
			bests = { Checkers = "x" },
		})
		local ann = Game.join(w, "Ann", { userId = 11 })
		local profile = Data.get(ann)
		w:expectEqual("tickets fall back", profile.tickets, 0)
		w:expect("inventory falls back to a table", type(profile.inventory) == "table")
		w:expectEqual("the retired boost field is not loaded", profile.boostUntil, nil)
		w:expectEqual("negative flex becomes 0", profile.flex, 0)
		w:expect("the player was not kicked", ann.Parent ~= nil)
	end)

	scenario(t, "a save from a newer build kicks the player and is never overwritten", { isStudio = true }, function(w)
		local Data = boot(w)
		w.datastore:seed("PlayerData_studio", "u_11", { schemaVersion = 3, tickets = 500, shiny = true })
		local ann = Game.join(w, "Ann", { userId = 11 })
		w:expect("kicked", ann.Parent == nil)
		w:expect("with the out-of-date message", string.find(w.players.kicks[11] or "", "out of date", 1, true) ~= nil)
		w:expect("no profile", Data.get(ann) == nil)
		w:advance(5)
		local stored = w.datastore:peek("PlayerData_studio", "u_11")
		w:expectEqual("the newer save is untouched", stored.tickets, 500)
		w:expect("and still newer", stored.schemaVersion == 3 and stored.shiny == true)
	end)

	scenario(t, "a save that fails twice is retried inside the save and succeeds", { isStudio = true }, function(w)
		local Data = boot(w)
		local ann = Game.join(w, "Ann", { userId = 11 })
		Data.addTickets(ann, 25, nil)
		w.datastore:failNext("UpdateAsync", 2)
		local before = w.scheduler.now
		local ok = w:call(function()
			return Data.save(ann)
		end)
		w:expect("the save reports success", ok == true)
		w:expectEqual("the data store has the tickets", Game.stored(w, ann).tickets, 45)
		w:expect("the retries waited 2 s then 4 s", w.scheduler.now - before >= 6)
		w:expect("two failures were warned about", #w:warnings("save 11 failed") == 2)
	end)

	scenario(t, "a save that fails every time reports failure and the next one works", { isStudio = true }, function(w)
		local Data = boot(w)
		local ann = Game.join(w, "Ann", { userId = 11 })
		Data.addTickets(ann, 25, nil)
		w.datastore:failNext("UpdateAsync", 4)
		local ok = w:call(function()
			return Data.save(ann)
		end)
		w:expect("the save reports failure", ok == false)
		w:expectEqual("the store still has the old balance", Game.stored(w, ann).tickets, 20)
		w:expectEqual("memory has the new one", Data.get(ann).tickets, 45)
		w:expect("the player can still be saved", Data.canSave(ann))
		local again = w:call(function()
			return Data.save(ann)
		end)
		w:expect("a later save succeeds", again == true)
		w:expectEqual("with everything", Game.stored(w, ann).tickets, 45)
	end)

	scenario(t, "two saves for one player never overlap in the data store", { isStudio = true, latency = 1 }, function(w)
		local Data = boot(w)
		local ann = Game.join(w, "Ann", { userId = 11, settle = 3 })
		local results = {}
		for i = 1, 3 do
			w.scheduler:spawn(function()
				results[i] = Data.save(ann)
			end)
		end
		w:advance(10)
		w:expect("all three finished", results[1] ~= nil and results[2] ~= nil and results[3] ~= nil)
		local starts = {}
		for _, entry in w.datastore.log do
			if entry.op == "UpdateAsync" and entry.key == "u_11" then
				table.insert(starts, entry.t)
			end
		end
		-- starts[1] is the claim; the three saves follow, each at least one latency apart.
		for i = 3, #starts do
			w:expect(("save %d started after the previous one finished"):format(i - 1), starts[i] - starts[i - 1] >= 1)
		end
	end)

	scenario(t, "an unreadable save gives a temporary profile that is never written", { isStudio = true }, function(w)
		local Data, Config = boot(w)
		w.datastore:seed("PlayerData_studio", "u_11", { schemaVersion = 2, tickets = 321 })
		w.datastore:failNext("UpdateAsync", 4)
		local ann = Game.join(w, "Ann", { userId = 11, settle = 15 })
		w:expect("a temporary profile", Data.isTemporary(ann))
		w:expectEqual("the saved tickets were not replaced by defaults", w.datastore:peek("PlayerData_studio", "u_11").tickets, 321)
		w:expect("it cannot be saved", not Data.canSave(ann))
		w:expect("the player was told", w:lastEvent(ann, "Notice") ~= nil)
		w:expect("logged as a temp profile", table.find(outcomes(w), "tempProfile") ~= nil)
		Data.addTickets(ann, 100, nil)
		local writes = w.datastore:count("UpdateAsync")
		w:advance(Config.Data.AutosaveSeconds * 2)
		w:leave("Ann")
		w:advance(5)
		w:expectEqual("no write happened for it", w.datastore:count("UpdateAsync"), writes)
		w:expectEqual("the real save is intact", w.datastore:peek("PlayerData_studio", "u_11").tickets, 321)
	end)

	scenario(t, "leaving does a final save that releases the lock", { isStudio = true }, function(w)
		local Data = boot(w)
		local ann = Game.join(w, "Ann", { userId = 11 })
		Data.addTickets(ann, 60, nil)
		Game.leave(w, "Ann", 2)
		local stored = w.datastore:peek("PlayerData_studio", "u_11")
		w:expectEqual("the tickets were saved", stored.tickets, 80)
		w:expect("the lock was released", stored.session == nil)
		w:expect("memory forgot the player", Data.get(ann) == nil)
		-- Coming back works at once.
		local back = Game.join(w, "Ann", { userId = 11 })
		w:expectEqual("the next visit sees the save", Data.get(back).tickets, 80)
	end)

	scenario(t, "rejoining within the final-save delay waits for the lock, then loads the saved tickets", { isStudio = true }, function(w)
		local Data = boot(w)
		local ann = Game.join(w, "Ann", { userId = 11 })
		Data.addTickets(ann, 60, nil)
		w:leave("Ann")
		local back = w:join("Ann", { userId = 11 })
		w:advance(8)
		w:expect("the second visit loaded", Data.get(back) ~= nil)
		w:expectEqual("with the tickets from the first", Data.get(back).tickets, 80)
		w:expect("and not as a copy of the old value", Game.stored(w, back).session.id == Data.sessionId(back))
	end)

	scenario(t, "a player who leaves while their profile loads leaves no lock behind", { isStudio = true, latency = 5 }, function(w)
		local Data = boot(w)
		local ann = w:join("Ann", { userId = 11 })
		w:advance(1)
		w:leave("Ann")
		w:advance(20)
		w:expect("no profile in memory", Data.get(ann) == nil)
		local stored = w.datastore:peek("PlayerData_studio", "u_11")
		w:expect("the load's lock was released", stored == nil or stored.session == nil)
	end)

	scenario(t, "BindToClose saves every player and releases their locks", { isStudio = true, latency = 2 }, function(w)
		local Data = boot(w)
		local players = {}
		for i, name in { "Ann", "Bea", "Cal" } do
			players[i] = Game.join(w, name, { userId = 10 + i, settle = 3 })
			Data.addTickets(players[i], i * 10, nil)
		end
		local before = w.scheduler.now
		local finished = w:closeServer()
		w:expect("shutdown finished", finished)
		w:expect("within the shutdown budget", w.scheduler.now - before <= w:require("src/shared/Config.luau").Data.ShutdownSaveSeconds)
		for i = 1, 3 do
			local stored = w.datastore:peek("PlayerData_studio", "u_" .. (10 + i))
			w:expectEqual("player " .. i .. " saved", stored.tickets, 20 + i * 10)
			w:expect("and released", stored.session == nil)
		end
	end)

	scenario(t, "BindToClose gives up after the shutdown budget when the store is down", { isStudio = true }, function(w)
		local Data, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 11 })
		Data.addTickets(ann, 60, nil)
		w.datastore:failWhen(function()
			return true
		end)
		local before = w.scheduler.now
		w:closeServer(60)
		local took = w.scheduler.now - before
		w:expect("it stopped near the budget (" .. math.floor(took) .. " s)", took <= Config.Data.ShutdownSaveSeconds + 2)
		w:expectEqual("nothing new was stored", w.datastore:peek("PlayerData_studio", "u_11").tickets, 20)
	end)

	scenario(t, "a load still running at shutdown finishes and releases its lock", { isStudio = true, latency = 2 }, function(w)
		local Data = boot(w)
		local ann = w:join("Ann", { userId = 11 })
		w:advance(1)
		local finished = w:closeServer()
		w:expect("shutdown waited for the load", finished)
		local stored = w.datastore:peek("PlayerData_studio", "u_11")
		w:expect("the lock it took is released", stored ~= nil and stored.session == nil)
		w:expect("the player has no profile", Data.get(ann) == nil)
	end)

	scenario(t, "addTickets is the one place tickets change, clamps at zero and tracks bought tickets", { isStudio = true }, function(w)
		local Data = boot(w)
		local Events = w:require("src/server/AnalyticsEvents.luau")
		local ann = Game.join(w, "Ann", { userId = 11 })
		Data.addTickets(ann, 100, Events.purchase("TicketsSmall"))
		w:expectEqual("a purchase adds tickets", Data.get(ann).tickets, 120)
		w:expectEqual("and counts them as bought", Data.get(ann).paidTickets, 100)
		Data.addTickets(ann, -30, Events.play("Checkers"))
		w:expectEqual("a spend takes bought tickets first", Data.get(ann).paidTickets, 70)
		Data.addTickets(ann, -10000, Events.play("Checkers"))
		w:expectEqual("tickets never go below zero", Data.get(ann).tickets, 0)
		w:expectEqual("neither do bought ones", Data.get(ann).paidTickets, 0)
		w:expectEqual("the attribute follows", ann:GetAttribute("Tickets"), 0)
		local last = w:lastEvent(ann, "Profile")
		w:expectEqual("each change is pushed to the client", last.args[1].tickets, 0)
		-- A player with no profile is ignored, not an error.
		Data.addTickets(w.players:join("Ghost", { character = false }), 5, nil)
		w:expect("no thread raised", #w.scheduler.errors == 0)
	end)
end
