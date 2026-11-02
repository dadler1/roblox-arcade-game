-- Tests of the L2 kit itself (tools/rbxtest/lune): the virtual scheduler, the fake instance tree,
-- signals, remotes, data store, marketplace, collection service and the fuzz generators. A fake is
-- only trusted after these pass; the scenarios in tests/scenarios build on them.

local Scheduler = require("../../tools/rbxtest/lune/scheduler")
local Instances = require("../../tools/rbxtest/lune/fakes/instance")
local Signal = require("../../tools/rbxtest/lune/fakes/signal")
local FakeNet = require("../../tools/rbxtest/lune/fakes/net")
local FakeDataStore = require("../../tools/rbxtest/lune/fakes/datastore")
local FakeMarketplace = require("../../tools/rbxtest/lune/fakes/marketplace")
local FakeCollection = require("../../tools/rbxtest/lune/fakes/collection")
local FakePlayers = require("../../tools/rbxtest/lune/fakes/player")
local FakeRunService = require("../../tools/rbxtest/lune/fakes/runservice")
local Fuzz = require("../../tools/rbxtest/lune/fuzz")
local GridWorld = require("../../tools/rbxtest/lune/gridworld")
local Asserts = require("../../tools/rbxtest/lune/asserts")
local roblox = require("@lune/roblox")

return function(t)
	t.tag("meta", "rbxtest")

	t.test("scheduler: timers run in time order, then creation order", function()
		local s = Scheduler.new()
		local order = {}
		s.task.delay(2, function()
			table.insert(order, "c")
		end)
		s.task.delay(1, function()
			table.insert(order, "a")
		end)
		s.task.delay(1, function()
			table.insert(order, "b")
		end)
		s:advance(0.5)
		t.deepEqual("nothing is due yet", order, {})
		s:advance(1)
		t.deepEqual("1 s: the two timers in creation order", order, { "a", "b" })
		s:advance(1)
		t.deepEqual("2 s: the last one", order, { "a", "b", "c" })
		t.equal("the clock moved with it", s:elapsed(), 2.5)
	end)

	t.test("scheduler: a timer that schedules a timer runs it in the same advance", function()
		local s = Scheduler.new()
		local seen = {}
		s.task.delay(1, function()
			table.insert(seen, s:elapsed())
			s.task.delay(1, function()
				table.insert(seen, s:elapsed())
			end)
		end)
		s:advance(5)
		t.deepEqual("both ran, at their own times", seen, { 1, 2 })
		t.equal("and the clock ends at the target", s:elapsed(), 5)
	end)

	t.test("scheduler: task.wait yields and wakes on the virtual clock", function()
		local s = Scheduler.new()
		local log = {}
		s.task.spawn(function()
			table.insert(log, "start")
			local waited = s.task.wait(3)
			table.insert(log, ("woke after %g"):format(waited))
			s.task.wait()
			table.insert(log, "second")
		end)
		t.deepEqual("spawn runs until the first yield", log, { "start" })
		s:advance(2.9)
		t.equal("not woken early", #log, 1)
		s:advance(0.1)
		t.deepEqual("woken at 3 s", log, { "start", "woke after 3" })
		s:advance(0.1)
		t.equal("a bare wait is one frame", #log, 3)
	end)

	t.test("scheduler: os.clock, os.time and the server time share the clock", function()
		local s = Scheduler.new({ start = 500, epoch = 1000000 })
		t.equal("os.clock starts at the start", s.os.clock(), 500)
		s:advance(12.5)
		t.equal("os.clock follows", s.os.clock(), 512.5)
		t.equal("os.time is epoch plus elapsed, whole seconds", s.os.time(), 1000012)
		t.near("the server time is a float", s:unixNow(), 1000012.5, 1e-9)
		t.equal("time() counts from the start", s:globals().time(), 12.5)
	end)

	t.test("scheduler: cancel stops a delayed thread", function()
		local s = Scheduler.new()
		local ran = false
		local thread = s.task.delay(1, function()
			ran = true
		end)
		s.task.cancel(thread)
		s:advance(2)
		t.check("it never ran", not ran)
	end)

	t.test("scheduler: an error in a thread is recorded, not raised", function()
		local s = Scheduler.new()
		s.task.spawn(function()
			error("boom")
		end)
		s.task.delay(1, function()
			error("later")
		end)
		s:advance(2)
		t.equal("both recorded", #s.errors, 2)
		t.check("with the message", string.find(s.errors[1].message, "boom", 1, true) ~= nil)
		t.check("and a traceback", string.find(s.errors[2].traceback, "later", 1, true) ~= nil)
	end)

	t.test("scheduler: the loop guard stops a zero-time loop", function()
		local s = Scheduler.new({ maxEvents = 100 })
		local function again()
			s.task.defer(again)
		end
		s.task.defer(again)
		t.throws("advance errors instead of hanging", function()
			s:advance(1)
		end, "loop guard")
	end)

	t.test("scheduler: wait on the main thread is an error, call lets a function wait", function()
		local s = Scheduler.new()
		t.throws("main thread cannot wait", function()
			s.task.wait(1)
		end, "outside a scheduler thread")
		local ok, value = s:call(function()
			s.task.wait(5)
			return "done"
		end)
		t.check("call ran the waiting function", ok and value == "done")
		t.equal("and moved time", s:elapsed(), 5)
		local stuck, why = s:callFor(2, function()
			s.task.wait(100)
		end)
		t.check("a function that waits too long reports it", stuck == false and string.find(why, "still waiting", 1, true) ~= nil)
	end)

	t.test("scheduler: frame callbacks run once per frame", function()
		local s = Scheduler.new()
		local frames = 0
		local stop = s:onFrame(function()
			frames += 1
		end)
		s:advance(1)
		t.check("about 60 frames in a second", frames >= 59 and frames <= 61)
		stop()
		local before = frames
		s:advance(1)
		t.equal("stopped", frames, before)
	end)

	t.test("signal: handlers run in order, Wait resumes, Disconnect works", function()
		local s = Scheduler.new()
		local sig = Signal.new(s)
		local log = {}
		local first = sig:Connect(function(x)
			table.insert(log, "a" .. x)
		end)
		sig:Connect(function(x)
			table.insert(log, "b" .. x)
		end)
		s.task.spawn(function()
			local got = sig:Wait()
			table.insert(log, "w" .. got)
		end)
		sig:Fire(1)
		t.deepEqual("connection order, then the waiter", log, { "a1", "b1", "w1" })
		first:Disconnect()
		sig:Fire(2)
		t.deepEqual("a disconnected handler is gone", log, { "a1", "b1", "w1", "b2" })
		t.check("Connected is false", first.Connected == false)
		sig:Connect(function()
			error("handler failed")
		end)
		sig:Fire(3)
		t.equal("a handler error is recorded, the others still ran", #s.errors, 1)
	end)

	t.test("instance: parenting, children, names, FindFirstChild", function()
		local s = Scheduler.new()
		local I = Instances.new(s)
		local model = I.new("Model")
		model.Name = "Station"
		local seat = I.new("Seat")
		seat.Name = "Seat1"
		seat.Parent = model
		t.equal("Parent is set", seat.Parent, model)
		t.equal("FindFirstChild by name", model:FindFirstChild("Seat1"), seat)
		t.equal("indexing a child by name", model.Seat1, seat)
		t.check("IsA walks the class tree", seat:IsA("BasePart") and seat:IsA("Instance") and not seat:IsA("Model"))
		t.equal("GetFullName", seat:GetFullName(), "Station.Seat1")
		t.equal("FindFirstChildOfClass", model:FindFirstChildOfClass("Seat"), seat)
		local deep = I.new("Part")
		deep.Name = "Deep"
		deep.Parent = seat
		t.check("recursive find", model:FindFirstChild("Deep") == nil and model:FindFirstChild("Deep", true) == deep)
		t.equal("descendants", #model:GetDescendants(), 2)
		model:Destroy()
		t.check("destroy unparents the children", seat.Parent == nil)
		t.throws("a destroyed instance cannot be reparented", function()
			seat.Parent = I.new("Folder")
		end, "locked")
	end)

	t.test("instance: signals for children, attributes and properties", function()
		local s = Scheduler.new()
		local I = Instances.new(s)
		local folder = I.new("Folder")
		local added, removed, attr, prop = {}, {}, {}, {}
		folder.ChildAdded:Connect(function(c)
			table.insert(added, c.Name)
		end)
		folder.ChildRemoved:Connect(function(c)
			table.insert(removed, c.Name)
		end)
		folder:GetAttributeChangedSignal("Hp"):Connect(function()
			table.insert(attr, folder:GetAttribute("Hp"))
		end)
		folder:GetPropertyChangedSignal("Name"):Connect(function()
			table.insert(prop, folder.Name)
		end)
		local part = I.new("Part")
		part.Name = "P"
		part.Parent = folder
		part.Parent = nil
		folder:SetAttribute("Hp", 5)
		folder:SetAttribute("Hp", 5)
		folder:SetAttribute("Hp", 6)
		folder.Name = "Renamed"
		t.deepEqual("ChildAdded", added, { "P" })
		t.deepEqual("ChildRemoved", removed, { "P" })
		t.deepEqual("an attribute signal fires on change only", attr, { 5, 6 })
		t.deepEqual("a property signal", prop, { "Renamed" })
	end)

	t.test("instance: WaitForChild yields until the child appears, or times out", function()
		local s = Scheduler.new()
		local I = Instances.new(s)
		local model = I.new("Model")
		local got, gotTimeout = "unset", "unset"
		s.task.spawn(function()
			got = model:WaitForChild("Late", 10)
		end)
		s.task.spawn(function()
			gotTimeout = model:WaitForChild("Never", 2)
		end)
		s:advance(1)
		local late = I.new("Part")
		late.Name = "Late"
		late.Parent = model
		s:advance(0)
		t.equal("the late child was returned", got, late)
		s:advance(2)
		t.equal("a missing child times out with nil", gotTimeout, nil)
	end)

	t.test("instance: Clone copies properties, attributes and children", function()
		local s = Scheduler.new()
		local I = Instances.new(s)
		local model = I.new("Model")
		model:SetAttribute("GameType", "Chess")
		local seat = I.new("Seat")
		seat.Name = "Seat1"
		seat.Parent = model
		local copy = model:Clone()
		t.equal("attribute copied", copy:GetAttribute("GameType"), "Chess")
		t.check("child copied, not shared", copy:FindFirstChild("Seat1") ~= nil and copy:FindFirstChild("Seat1") ~= seat)
		t.check("the clone has no parent", copy.Parent == nil)
	end)

	t.test("collection: tags, tagged lists and the added signal", function()
		local s = Scheduler.new()
		local I = Instances.new(s)
		local c = FakeCollection.new(s, I)
		I.collection = c
		local seen = {}
		c:GetInstanceAddedSignal("Station"):Connect(function(inst)
			table.insert(seen, inst.Name)
		end)
		local a, b = I.new("Model"), I.new("Model")
		a.Name, b.Name = "A", "B"
		c:AddTag(a, "Station")
		b:AddTag("Station")
		t.deepEqual("signal fired for both ways of tagging", seen, { "A", "B" })
		t.equal("GetTagged", #c:GetTagged("Station"), 2)
		t.check("HasTag", c:HasTag(a, "Station") and a:HasTag("Station") and not a:HasTag("Other"))
		b:Destroy()
		t.equal("destroy removes the tag", #c:GetTagged("Station"), 1)
	end)

	t.test("net: arguments are copied, functions and cycles are refused, calls are logged", function()
		local s = Scheduler.new()
		local I = Instances.new(s)
		local players = FakePlayers.new(I, s)
		local net = FakeNet.new(I, s)
		local root = I.new("Folder")
		net:setRoot(root)
		local event = I.new("RemoteEvent")
		event.Name = "Hello"
		event.Parent = root
		local fn = I.new("RemoteFunction")
		fn.Name = "Ask"
		fn.Parent = root
		local ann = players:join("Ann")
		local received
		event.OnServerEvent:Connect(function(player, payload)
			received = { player = player, payload = payload }
		end)
		local payload = { n = 1 }
		t.check("a plain fire is sent", net:clientFire(ann, "Hello", payload))
		payload.n = 2
		t.equal("the server got its own copy", received.payload.n, 1)
		t.equal("with the player first", received.player, ann)
		local cyclic = {}
		cyclic.me = cyclic
		local ok1 = net:clientFire(ann, "Hello", cyclic)
		local ok2 = net:clientFire(ann, "Hello", function() end)
		t.check("a cyclic table never reaches the server", ok1 == false)
		t.check("nor does a function", ok2 == false)
		t.equal("only the sent calls are logged", #net.calls.Hello, 1)
		fn.OnServerInvoke = function(player, x)
			s.task.wait(2)
			return x * 2, "extra"
		end
		local ok, a, b = net:clientInvoke(ann, "Ask", 21)
		t.check("invoke returns the callback's values", ok and a == 42 and b == "extra")
		t.equal("after its virtual wait", s:elapsed(), 2)
		-- server -> client
		local out = I.new("RemoteEvent")
		out.Name = "Out"
		out.Parent = root
		local data = { list = { 1, 2 } }
		out:FireClient(ann, "x", data)
		data.list[1] = 99
		out:FireAllClients("all")
		local sent = net:events(ann, "Out")
		t.equal("both sends are in the log", #sent, 2)
		t.equal("a FireClient argument is a snapshot", sent[1].args[2].list[1], 1)
		t.equal("FireAllClients has no player", sent[2].player, nil)
		t.equal("events for another player only include FireAllClients", #net:events(players:join("Bea"), "Out"), 1)
	end)

	t.test("players: join, character, seating, kick, leave", function()
		local s = Scheduler.new()
		local I = Instances.new(s)
		I.workspace = I.new("Folder")
		local players = FakePlayers.new(I, s)
		local added, removing = {}, {}
		players.service.PlayerAdded:Connect(function(p)
			table.insert(added, p.Name)
		end)
		players.service.PlayerRemoving:Connect(function(p)
			table.insert(removing, p.Name .. (if p.Parent then ":in" else ":out"))
		end)
		local ann = players:join("Ann", { userId = 7, friends = { 8 } })
		t.deepEqual("PlayerAdded", added, { "Ann" })
		t.equal("GetPlayerByUserId", players.service:GetPlayerByUserId(7), ann)
		t.check("IsFriendsWith", ann:IsFriendsWith(8) and not ann:IsFriendsWith(9))
		local humanoid = ann.Character:FindFirstChildOfClass("Humanoid")
		t.equal("GetPlayerFromCharacter", players.service:GetPlayerFromCharacter(ann.Character), ann)
		local seat = I.new("Seat")
		seat:Sit(humanoid)
		t.check("sitting sets SeatPart and Occupant", humanoid.SeatPart == seat and seat.Occupant == humanoid)
		t.equal("the state is Seated", humanoid:GetState(), roblox.Enum.HumanoidStateType.Seated)
		humanoid.Sit = false
		t.check("the seat is still held in the same step, as in the engine", humanoid.SeatPart == seat)
		s:advance(0)
		t.check("Sit = false clears the seat on the next step", humanoid.SeatPart == nil and seat.Occupant == nil)
		ann:Kick("bye")
		t.equal("the kick message is kept", players.kicks[7], "bye")
		t.deepEqual("PlayerRemoving fires while the player is still in", removing, { "Ann:in" })
		t.check("and the player is then gone", ann.Parent == nil and #players.service:GetPlayers() == 0)
		-- A death respawns after the delay.
		local bea = players:join("Bea")
		local old = bea.Character
		bea.Character:FindFirstChildOfClass("Humanoid").Health = 0
		s:advance(players.respawnSeconds + 1)
		t.check("a new character after the respawn time", bea.Character ~= nil and bea.Character ~= old)
	end)

	t.test("datastore: Get/Set/Update/Remove on copies, with validation", function()
		local s = Scheduler.new()
		local service = FakeDataStore.new(s)
		local store = service:GetDataStore("S")
		local ok = s:call(function()
			store:SetAsync("k", { n = 1, list = { 1, 2 } })
			local got = store:GetAsync("k")
			got.n = 99
			t.equal("reads are copies", store:GetAsync("k").n, 1)
			local updated = store:UpdateAsync("k", function(old)
				old.n += 1
				return old
			end)
			t.equal("UpdateAsync returns the new value", updated.n, 2)
			t.equal("and stores it", store:GetAsync("k").n, 2)
			t.equal(
				"returning nil cancels",
				store:UpdateAsync("k", function()
					return nil
				end),
				nil
			)
			t.equal("the cancelled update changed nothing", store:GetAsync("k").n, 2)
			store:RemoveAsync("k")
			t.equal("RemoveAsync", store:GetAsync("k"), nil)
		end)
		t.check("the calls ran", ok)
		local function sets(value)
			return s:call(function()
				return store:SetAsync("bad", value)
			end)
		end
		t.check("NaN is refused", select(1, sets(0 / 0)) == false)
		t.check("infinity is refused", select(1, sets({ x = math.huge })) == false)
		t.check("a function is refused", select(1, sets({ f = function() end })) == false)
		t.check("a mixed table is refused", select(1, sets({ 1, 2, a = 3 })) == false)
		t.check("a sparse array is refused", select(1, sets({ [1] = 1, [5] = 2 })) == false)
		t.check("a cyclic table is refused", select(
			1,
			(function()
				local c = {}
				c.c = c
				return sets(c)
			end)()
		) == false)
		t.check("a normal table is fine", select(1, sets({ a = { 1, 2, 3 }, b = "x" })) == true)
	end)

	t.test("datastore: failures, throttling, latency and a yielding transform", function()
		local s = Scheduler.new()
		local service = FakeDataStore.new(s, { latency = 0.5 })
		local store = service:GetDataStore("S")
		service:failNext("UpdateAsync", 2, "injected")
		local results = {}
		for i = 1, 3 do
			results[i] = select(
				1,
				s:call(function()
					return store:UpdateAsync("k", function()
						return { n = i }
					end)
				end)
			)
		end
		t.deepEqual("the first two fail, the third works", results, { false, false, true })
		t.equal("each call took the latency", s:elapsed(), 1.5)
		service:throttle("GetAsync", 2, 60)
		local gets = {}
		for i = 1, 3 do
			gets[i] = select(
				1,
				s:call(function()
					return store:GetAsync("k")
				end)
			)
		end
		t.deepEqual("the third read inside the window is throttled", gets, { true, true, false })
		s:advance(61)
		t.check(
			"the budget refills",
			select(
				1,
				s:call(function()
					return store:GetAsync("k")
				end)
			)
		)
		local yielded = select(
			2,
			s:call(function()
				return store:UpdateAsync("k", function(old)
					s.task.wait(1)
					return old
				end)
			end)
		)
		t.check("a transform that yields is an error", string.find(tostring(yielded), "yield", 1, true) ~= nil)
		service:plantLock("S", "owned", { id = "x", job = "j", t = 5 })
		t.equal("plantLock writes a session", service:peek("S", "owned").session.id, "x")
		service.available = false
		t.throws("an unavailable service raises on GetDataStore", function()
			service:GetDataStore("Other")
		end, "not available")
	end)

	t.test("marketplace: receipts, pending, redelivery and duplicates", function()
		local s = Scheduler.new()
		local market = FakeMarketplace.new(s)
		local granted = {}
		market.ProcessReceipt = function(receipt)
			if receipt.ProductId == 1 then
				granted[receipt.PurchaseId] = (granted[receipt.PurchaseId] or 0) + 1
				return roblox.Enum.ProductPurchaseDecision.PurchaseGranted
			end
			return roblox.Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local function deliver(...)
			local args = table.pack(...)
			return select(
				2,
				s:call(function()
					return market:deliverReceipt(table.unpack(args, 1, args.n))
				end)
			)
		end
		t.check("a good receipt is granted", FakeMarketplace.isGranted(deliver(5, 1, "a")))
		t.check("a bad product stays pending", not FakeMarketplace.isGranted(deliver(5, 2, "b")) and market.pending.b ~= nil)
		t.check(
			"a duplicate is delivered again",
			FakeMarketplace.isGranted(select(
				2,
				s:call(function()
					return market:deliverAgain("a")
				end)
			))
		)
		t.equal("the callback saw the duplicate", granted.a, 2)
		local again = select(
			2,
			s:call(function()
				return market:redeliver()
			end)
		)
		t.check("redeliver covers the pending one only", again.b ~= nil and again.a == nil)
		market.ProcessReceipt = function()
			error("callback failed")
		end
		local failed = deliver(5, 1, "c")
		t.check("a callback that raises counts as not processed", not FakeMarketplace.isGranted(failed) and #market.callbackErrors == 1)
		t.equal(
			"prompts are logged",
			(function()
				market:PromptProductPurchase({ UserId = 5 }, 1)
				return #market.prompts
			end)(),
			1
		)
		t.throws("an unknown product has no info", function()
			market:GetProductInfo(404)
		end, "does not exist")
	end)

	t.test("run service: Heartbeat is driven by the scheduler and only while connected", function()
		local s = Scheduler.new()
		local run = FakeRunService.new(s, { isStudio = true })
		t.check("IsStudio and IsServer", run:IsStudio() and run:IsServer() and not run:IsClient())
		local beats = 0
		local conn = run.Heartbeat:Connect(function()
			beats += 1
		end)
		s:advance(1)
		t.check("about a frame each 1/60 s", beats >= 59 and beats <= 61)
		conn:Disconnect()
		local before = beats
		s:advance(1)
		t.equal("disconnected", beats, before)
	end)

	t.test("fuzz: the junk set covers the hostile values", function()
		local s = Scheduler.new()
		local I = Instances.new(s)
		local junk = Fuzz.junk({ instances = I, players = FakePlayers.new(I, s) })
		local names = {}
		for _, j in junk do
			names[j.name] = true
		end
		for _, wanted in { "nil", "NaN", "infinity", "negative huge", "empty string", "very long string", "deep table", "wide array", "part", "empty table" } do
			t.check("junk includes " .. wanted, names[wanted] == true)
		end
		t.check(
			"the deep table really is deep",
			(function()
				for _, j in junk do
					if j.name == "deep table" then
						local depth, cursor = 0, j.value
						while cursor.next do
							depth += 1
							cursor = cursor.next
						end
						return depth >= 100
					end
				end
				return false
			end)()
		)
		local rng = roblox and require("../lib/loader").Random.new(3)
		local lists = Fuzz.argLists({ instances = I, players = FakePlayers.new(I, s) }, rng, table.pack("id", 5), {})
		t.check("lists are built around a valid call", #lists > 50)
		local hasShort, hasExtra = false, false
		for _, entry in lists do
			if entry.label == "only the first 0 args" then
				hasShort = true
			end
			if entry.label == "3 extra args" then
				hasExtra = true
			end
		end
		t.check("with missing and extra arguments", hasShort and hasExtra)
		t.equal("unsendable values are a function and a cycle", #Fuzz.unsendable(), 2)
	end)

	t.test("gridworld: rays and swept boxes hit axis-aligned obstacles", function()
		local s = Scheduler.new()
		local I = Instances.new(s)
		local world = GridWorld.new(I)
		local wall = world:addBox(10, -5, 12, 5, { name = "Wall", height = 8 })
		local hit = world:raycast(roblox.Vector3.new(0, 3, 0), roblox.Vector3.new(30, 0, 0), nil)
		t.check("a ray along x hits the wall", hit ~= nil and hit.Instance == wall)
		t.near("at the wall's near face", hit.Distance, 10, 1e-6)
		t.equal("a ray that stops short misses", world:raycast(roblox.Vector3.new(0, 3, 0), roblox.Vector3.new(9, 0, 0), nil), nil)
		t.equal("a ray above the wall misses", world:raycast(roblox.Vector3.new(0, 9, 0), roblox.Vector3.new(30, 0, 0), nil), nil)
		t.equal("a ray beside the wall misses", world:raycast(roblox.Vector3.new(0, 3, 8), roblox.Vector3.new(30, 0, 0), nil), nil)
		-- A body-sized sweep touches earlier than a ray, and catches a wall a ray would pass.
		local cast = world:blockcast(roblox.CFrame.new(0, 3, 0), roblox.Vector3.new(2, 4, 2), roblox.Vector3.new(30, 0, 0), nil)
		t.near("the sweep hits half its width sooner", cast.Distance, 9, 1e-6)
		t.check(
			"a sweep beside the wall clips its edge",
			world:blockcast(roblox.CFrame.new(0, 3, 5.5), roblox.Vector3.new(2, 4, 2), roblox.Vector3.new(30, 0, 0), nil) ~= nil
		)
		-- Filters.
		local exclude = { FilterType = roblox.Enum.RaycastFilterType.Exclude, FilterDescendantsInstances = { wall } }
		t.equal("an excluded part is not hit", world:raycast(roblox.Vector3.new(0, 3, 0), roblox.Vector3.new(30, 0, 0), exclude), nil)
		local include = { FilterType = roblox.Enum.RaycastFilterType.Include, FilterDescendantsInstances = {} }
		t.equal("an include list that omits the wall misses it", world:raycast(roblox.Vector3.new(0, 3, 0), roblox.Vector3.new(30, 0, 0), include), nil)
		t.equal("parts in a box", #world:partsInBox(roblox.CFrame.new(11, 3, 0), roblox.Vector3.new(2, 2, 2), nil), 1)
		t.equal("and none elsewhere", #world:partsInBox(roblox.CFrame.new(-11, 3, 0), roblox.Vector3.new(2, 2, 2), nil), 0)
		wall:Destroy()
		t.equal("a destroyed obstacle is gone", world:raycast(roblox.Vector3.new(0, 3, 0), roblox.Vector3.new(30, 0, 0), nil), nil)
		-- The workspace answers from the attached world.
		local workspace = require("../../tools/rbxtest/lune/fakes/services").workspace(I, s)
		local box = world:addBox(2, -1, 3, 1, { name = "Crate" })
		t.equal("Workspace:Raycast uses the grid world", workspace:Raycast(roblox.Vector3.new(0, 3, 0), roblox.Vector3.new(5, 0, 0), nil).Instance, box)
	end)

	t.test("asserts: pattern matching, snapshots and diffs", function()
		t.check("a subset pattern matches", Asserts.matches({ a = 1, b = { c = 2, d = 3 } }, { b = { c = 2 } }))
		t.check("a different value does not", not Asserts.matches({ a = 1 }, { a = 2 }))
		t.check(
			"a predicate matches",
			Asserts.matches({ n = 5 }, {
				n = function(v)
					return v > 3
				end,
			})
		)
		t.equal("find", Asserts.find({ { x = 1 }, { x = 2 } }, { x = 2 }).x, 2)
		t.equal("count", Asserts.count({ { x = 1 }, { x = 2 }, { x = 2 } }, { x = 2 }), 2)
		local original = { a = { b = 1 } }
		local copy = Asserts.snapshot(original)
		original.a.b = 2
		t.equal("a snapshot is deep", copy.a.b, 1)
		t.check("diff names the path", string.find(Asserts.diff(copy, original) or "", ".a.b", 1, true) ~= nil)
		t.equal("equal values have no diff", Asserts.diff({ a = 1 }, { a = 1 }), nil)
	end)
end
