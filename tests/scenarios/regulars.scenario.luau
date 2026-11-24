--!nonstrict
-- Scenario 6b: RegularService's aisle graph against a grid world. The service links aisle corners
-- only where a body-sized sweep along the leg is clear (legClear), then keeps the biggest
-- connected group and drops the rest with a warning. Here the workspace queries are answered by a
-- box world (tools/rbxtest/lune/gridworld.luau), so an aisle that is walled off, or a wall that
-- is taken away, can be tested without Studio.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("regulars", "venue")

	-- The active layout's aisle corners, as RegularService builds them.
	local function corners(w)
		local Config = Game.config(w)
		local VenueLayout = w:require("src/shared/VenueLayout.luau")
		return (VenueLayout.aisleNodes(VenueLayout.get(Config.Venue.Layout), Config.Regulars.LinkDistance)), Config
	end

	-- Four thin walls round a point, close enough to box it in.
	local function wallIn(world, x: number, z: number, reach: number?)
		local r = reach or 7
		local t0 = 0.5
		return {
			world:addBox(x - r - t0, z - r - t0, x + r + t0, z - r + t0, { name = "WallS" }),
			world:addBox(x - r - t0, z + r - t0, x + r + t0, z + r + t0, { name = "WallN" }),
			world:addBox(x - r - t0, z - r, x - r + t0, z + r, { name = "WallW" }),
			world:addBox(x + r - t0, z - r, x + r + t0, z + r, { name = "WallE" }),
		}
	end

	local function boot(w)
		Game.arena(w)
		return Game.start(w, { "Analytics", "DataService", "QuestService", "MogService", "RegularService" })
	end

	scenario(t, "with open floor every aisle corner is linked and six regulars are built", { isStudio = true }, function(w)
		w:gridWorld()
		local svc = boot(w)
		w:advance(1)
		w:expectEqual("six regulars", svc.RegularService.count(), 6)
		w:expectEqual("no corner was dropped", #w:warnings("cut off"), 0)
		local folder = w.workspace:FindFirstChild("Regulars")
		w:expect("they live in Workspace.Regulars", folder ~= nil and #folder:GetChildren() == 6)
		for _, rig in folder:GetChildren() do
			w:expect(rig.Name .. " is marked as a regular", rig:GetAttribute("Regular") == true and rig:GetAttribute("RegularId") < 0)
			w:expect(rig.Name .. " has a mog prompt", rig.HumanoidRootPart:FindFirstChild("MogPrompt") ~= nil)
		end
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "a corner boxed in by walls is dropped, and nobody is placed on it", { isStudio = true }, function(w)
		local nodes = corners(w)
		w:expect("the layout has aisle corners", #nodes > 6)
		local world = w:gridWorld()
		local pick = nodes[math.ceil(#nodes / 2)]
		wallIn(world, pick[1], pick[2])
		local svc = boot(w)
		w:advance(1)
		local warned = w:warnings("aisle corners are cut off")
		w:expectEqual("one warning names the dropped corners", #warned, 1)
		w:expect("it counts one corner of the whole", string.find(warned[1], ("1 of %d"):format(#nodes), 1, true) ~= nil)
		w:expectEqual("the regulars are still built", svc.RegularService.count(), 6)
		-- Nobody starts on the boxed-in corner.
		local near = 0
		for _, rig in w.workspace.Regulars:GetChildren() do
			local p = rig.HumanoidRootPart.Position
			if math.abs(p.X - pick[1]) < 3 and math.abs(p.Z - pick[2]) < 3 then
				near += 1
			end
		end
		w:expectEqual("no regular stands on it", near, 0)
	end)

	scenario(t, "taking the wall away restores the corner", { isStudio = true }, function(w)
		local nodes = corners(w)
		local world = w:gridWorld()
		local pick = nodes[2]
		local walls = wallIn(world, pick[1], pick[2])
		for _, wall in walls do
			world:remove(wall)
		end
		boot(w)
		w:advance(1)
		w:expectEqual("with the wall gone nothing is dropped", #w:warnings("cut off"), 0)
	end)

	scenario(t, "a wall that does not reach the sweep height does not block an aisle", { isStudio = true }, function(w)
		local nodes = corners(w)
		local world = w:gridWorld()
		local pick = nodes[2]
		-- Knee-high rails: the 4-stud body sweep at 3.5 studs passes over their top.
		for _, part in wallIn(world, pick[1], pick[2]) do
			part.CanCollide = true
		end
		for _, box in world.boxes do
			box.y1 = 1
		end
		boot(w)
		w:advance(1)
		w:expectEqual("low walls cut nothing off", #w:warnings("cut off"), 0)
	end)

	scenario(t, "a wall that does not collide is stepped through", { isStudio = true }, function(w)
		local nodes = corners(w)
		local world = w:gridWorld()
		local pick = nodes[2]
		-- legClear keeps casting past a hit with CanCollide off (a decal-like part).
		for _, part in wallIn(world, pick[1], pick[2]) do
			part.CanCollide = false
		end
		boot(w)
		w:advance(1)
		w:expectEqual("non-colliding parts cut nothing off", #w:warnings("cut off"), 0)
	end)

	-- The crowd waits for the venue it was built for (card arcade-life-crowd): a venue of another layout version gets no graph, no
	-- rigs and no cut-off warning; when the version matches the crowd is built once.
	scenario(t, "a venue of another layout waits, and the crowd is built once it matches", { isStudio = true }, function(w)
		w:gridWorld()
		Game.arena(w)
		local venue = w.workspace:FindFirstChild("Venue")
		local VenueLayout = w:require("src/shared/VenueLayout.luau")
		local expected = VenueLayout.get(Game.config(w).Venue.Layout).version
		venue:SetAttribute("LayoutVersion", expected + 5)
		local svc = Game.start(w, { "Analytics", "DataService", "QuestService", "MogService", "RegularService" })
		w:advance(4)
		w:expectEqual("no regulars while the venue is of another layout", svc.RegularService.count(), 0)
		w:expect("the crowd says it is waiting", svc.RegularService.stats().waiting == true)
		w:expectEqual("...and no cut-off warning", #w:warnings("cut off"), 0)
		venue:SetAttribute("LayoutVersion", expected)
		w:advance(5)
		w:expectEqual("once the version matches the six regulars are built", svc.RegularService.count(), 6)
		w:expect("...and it is no longer waiting", svc.RegularService.stats().waiting == false)
		w:expectEqual("...built once", #w.workspace:FindFirstChild("Regulars"):GetChildren(), 6)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "the old venue keeps six regulars, all named, and the stats say how the crowd stands", { isStudio = true }, function(w)
		w:gridWorld()
		local svc = boot(w)
		w:advance(1)
		local st = svc.RegularService.stats()
		w:expectEqual("six named", st.rigs.named, 6)
		w:expectEqual("no extras before the cutover", st.rigs.extras, 0)
		w:expect("the corner counts are reported", st.corners > 6 and st.kept == st.corners and st.dropped == 0)
		w:expectEqual("the six available for a bracket are the named ones", #svc.RegularService.available(), 6)
		-- No extras are built in the old venue, so an extra's id is no challenge there.
		local ann = Game.join(w, "Ann")
		svc.RegularService.challenge(ann, -201)
		w:expect("an extra's id starts nothing before the cutover", svc.MogService.matchOf(ann) == nil)
	end)

	-- Card walker-clock: nobody is frozen. With nobody in the server every walker is far, and still plans and walks trips on the shared
	-- clock; a player coming close brings the nearest walkers to mid and near.
	scenario(t, "walkers far from every player still plan trips, and a player nearby brings them in", { isStudio = true }, function(w)
		w:gridWorld()
		local svc = boot(w)
		w:advance(5)
		local before = svc.RegularService.stats()
		w:expectEqual("with nobody in the server all six are far", before.tiers.far, 6)
		w:advance(90)
		local after = svc.RegularService.stats()
		w:expect("they plan trips and keep walking them (not frozen)", after.trips > before.trips and after.trips >= 3)
		w:expect("a walker on a trip is far and has a published plan", after.planned >= 1)
		for _, rig in w.workspace:FindFirstChild("Regulars"):GetChildren() do
			w:expect(rig.Name .. " says its tier", rig:GetAttribute("WalkTier") == "far")
		end
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	-- Daniel's playtest of the redesigned venue: he could not challenge the walkers he saw, because only the six named regulars had a
	-- prompt and the 18 extras were scenery. Every walker has a prompt now and accepts.
	scenario(t, "in the redesigned venue every walker has a challenge prompt and accepts a challenge", { isStudio = true }, function(w)
		w:gridWorld()
		local Config = Game.config(w)
		Config.Venue.Layout = "redesign"
		Game.arena(w)
		w.workspace:FindFirstChild("Venue"):SetAttribute("LayoutVersion", w:require("src/shared/VenueLayout.luau").get("redesign").version)
		local svc = Game.start(w, { "Analytics", "DataService", "QuestService", "MogService", "RegularService" })
		w:advance(2)
		local st = svc.RegularService.stats()
		w:expectEqual("six named and eighteen extras", st.rigs.named * 100 + st.rigs.extras, 618)
		w:expectEqual("every walker has a prompt", st.prompts, 24)
		w:expectEqual("...and every prompt is usable (on, no hold, reach, words, handler)", st.promptsUsable, 24)
		w:expectEqual("...but only the named six are available for a bracket", #svc.RegularService.available(), 6)
		local folder = w.workspace:FindFirstChild("Regulars")
		for _, rig in folder:GetChildren() do
			w:expect(rig.Name .. " has a mog prompt", rig.HumanoidRootPart:FindFirstChild("MogPrompt") ~= nil)
		end
		-- Walk up to an extra and tap it.
		local ann = Game.join(w, "Ann")
		local rig = folder:FindFirstChild("Walker_PinballPia")
		w:expect("a walker is there to challenge", rig ~= nil)
		local V3 = require("@lune/roblox").Vector3
		ann.Character.HumanoidRootPart.Position = rig.HumanoidRootPart.Position + V3.new(3, 0, 0)
		svc.RegularService.challenge(ann, -201)
		w:expect("the challenge starts a match", svc.MogService.matchOf(ann) ~= nil)
		w:expect("the walker is busy for the match", svc.MogService.isBusy(-201))
		w:advance(1)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	-- R-0021 (came back 2026-11-13: "if i hit e on them nothing happens"). The scenarios above call RegularService.challenge directly, which is
	-- what the prompt's Triggered handler calls, so none of them proved the prompt itself reaches a challenge. These fire the prompt, the way
	-- a player's E does (the fake's _trigger: nothing happens on a disabled prompt), for every walker, and every press must start the
	-- challenge or show a refusal; never nothing.
	local V3 = require("@lune/roblox").Vector3

	local function bootRedesign(w)
		w:gridWorld()
		local Config = Game.config(w)
		Config.Venue.Layout = "redesign"
		Game.arena(w)
		w.workspace:FindFirstChild("Venue"):SetAttribute("LayoutVersion", w:require("src/shared/VenueLayout.luau").get("redesign").version)
		return Game.start(w, { "Analytics", "DataService", "QuestService", "MogService", "RegularService" })
	end

	-- A player walks up to a rig and presses E on its prompt. Returns what the press did: "started" (a match), "refused" (a Notice
	-- reached them) or "silent" (nothing), plus whether the prompt could be pressed at all.
	local function press(w, svc, name: string, rig)
		local player = Game.join(w, name)
		local notices = {}
		w.net:onClient(player, "Notice", function(text)
			table.insert(notices, text)
		end)
		local root = rig:FindFirstChild("HumanoidRootPart")
		player.Character.HumanoidRootPart.Position = root.Position + V3.new(3, 0, 0)
		local prompt = root:FindFirstChild("MogPrompt")
		local fired = prompt ~= nil and prompt:_trigger(player)
		w:advance(0.1)
		local what = if svc.MogService.matchOf(player) ~= nil then "started" elseif #notices > 0 then "refused" else "silent"
		return what, fired, notices[1], player
	end

	local function pressEveryone(w, svc, label: string)
		local folder = w.workspace:FindFirstChild("Regulars")
		local n = 0
		for _, rig in folder:GetChildren() do
			n += 1
			local what, fired, text, player = press(w, svc, label .. n, rig)
			w:expect(("%s: %s's prompt can be pressed (it is enabled)"):format(label, rig.Name), fired == true)
			w:expect(("%s: pressing E on %s starts the challenge (it %s %s)"):format(label, rig.Name, what, tostring(text)), what == "started")
			-- Free the ring and the walker for the next press.
			Game.leave(w, label .. n, 1)
			w:advance(Game.config(w).Regulars.AfterMogSeconds + 3)
		end
		return n
	end

	scenario(t, "pressing E on every walker starts the challenge, before and after a restart of the crowd", { isStudio = true }, function(w)
		local svc = bootRedesign(w)
		w:advance(2)
		w:expectEqual("24 walkers", pressEveryone(w, svc, "first"), 24)
		w:expectEqual("the crowd restarts", svc.RegularService.devRestart(), "restarted")
		w:advance(2)
		w:expectEqual("24 walkers again", pressEveryone(w, svc, "rebuilt"), 24)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "pressing E on every walker starts the challenge", { isStudio = true }, function(w)
		local svc = bootRedesign(w)
		w:advance(2)
		w:expectEqual("24 walkers", pressEveryone(w, svc, "clash"), 24)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "pressing E on a walker mid-trip starts the challenge from where the walker is", { isStudio = true }, function(w)
		local svc = bootRedesign(w)
		w:advance(60)
		local folder = w.workspace:FindFirstChild("Regulars")
		local walking = 0
		for i, rig in folder:GetChildren() do
			if rig:GetAttribute("WalkPlan") ~= "" and rig:GetAttribute("WalkPlan") ~= nil then
				walking += 1
				local what, fired, text = press(w, svc, "walk" .. i, rig)
				w:expect(("%s is mid-trip and its prompt is usable"):format(rig.Name), fired == true)
				w:expect(("pressing E on %s mid-trip is answered (%s %s)"):format(rig.Name, what, tostring(text)), what ~= "silent")
			end
		end
		w:expect("some walkers were mid-trip: " .. walking, walking >= 3)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "pressing E on a walker already in a challenge, or just challenged, is answered, never ignored", { isStudio = true }, function(w)
		local svc = bootRedesign(w)
		w:advance(2)
		local rig = w.workspace:FindFirstChild("Regulars"):FindFirstChild("Walker_PinballPia")
		local prompt = rig.HumanoidRootPart:FindFirstChild("MogPrompt")
		w:expectEqual("a free walker's prompt invites a battle", prompt.ActionText, "Aura battle")
		local what1, fired1, _, ann = press(w, svc, "Ann", rig)
		w:expect("Ann's press starts the challenge", what1 == "started" and fired1 == true)
		-- A second player presses E on the same walker mid-challenge: the prompt stays on, says why, and the press is refused
		-- with the busy words (not "walk up to them").
		local bob = Game.join(w, "Bob")
		local notes = {}
		w.net:onClient(bob, "Notice", function(text)
			table.insert(notes, text)
		end)
		bob.Character.HumanoidRootPart.Position = rig.HumanoidRootPart.Position + V3.new(-3, 0, 0)
		w:advance(0.5)
		w:expect("a busy walker's prompt stays on (never a dead E)", prompt.Enabled == true)
		w:expectEqual("...and says it is in a challenge", prompt.ActionText, "In a challenge")
		w:expect("...and is not offered as free to the hints", prompt:GetAttribute("Free") == false)
		w:expect("Bob can press it", prompt:_trigger(bob) == true)
		w:advance(0.1)
		w:expectEqual("Bob is told they are busy", notes[1], "They're busy right now.")
		w:expectEqual("...once", #notes, 1)
		w:expect("no challenge started for Bob", svc.MogService.matchOf(bob) == nil)
		-- Ann ends her match; the walker rests a moment ("just challenged"), then is free again.
		Game.leave(w, "Ann", 1)
		w:advance(1)
		local cat = Game.join(w, "Cat")
		local told = {}
		w.net:onClient(cat, "Notice", function(text)
			table.insert(told, text)
		end)
		cat.Character.HumanoidRootPart.Position = rig.HumanoidRootPart.Position + V3.new(3, 0, 0)
		w:expectEqual("just after a challenge the prompt says they are catching their breath", prompt.ActionText, "Catching their breath")
		w:expect("it is still on", prompt.Enabled == true and prompt:GetAttribute("Free") == false)
		w:expect("Cat can press it", prompt:_trigger(cat) == true)
		w:advance(0.1)
		w:expectEqual("Cat is told, not ignored", told[1], "They're catching their breath.")
		w:expect("no challenge started during the rest", svc.MogService.matchOf(cat) == nil)
		-- An id that is no walker (a rebuilt crowd) is answered too.
		svc.RegularService.challenge(cat, -999)
		w:expectEqual("an unknown walker is answered with a notice", told[2], "They've stepped out. Try someone else.")
		w:advance(Game.config(w).Regulars.AfterMogSeconds + 3)
		w:expectEqual("once the walker has settled the prompt invites a battle again", prompt.ActionText, "Aura battle")
		local what3, fired3 = press(w, svc, "Dan", rig)
		w:expect("a press then starts a challenge", fired3 == true and what3 == "started")
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	-- "After an aura change": the aura moves for real (AuraService settles a regular battle: the player's aura and the walker's pool
	-- change), then every walker is pressed.
	scenario(t, "pressing E on every walker still starts the challenge after the aura has changed", { isStudio = true }, function(w)
		w:gridWorld()
		local Config = Game.config(w)
		Config.Venue.Layout = "redesign"
		Game.arena(w)
		w.workspace:FindFirstChild("Venue"):SetAttribute("LayoutVersion", w:require("src/shared/VenueLayout.luau").get("redesign").version)
		local svc = Game.start(w, { "Analytics", "DataService", "QuestService", "AuraService", "MogService", "RegularService" })
		w:advance(2)
		local ann = Game.join(w, "Ann")
		local before = svc.AuraService.ownTotal(ann)
		svc.AuraService.settleRegular(ann, -3, "win")
		svc.AuraService.settleRegular(ann, -201, "win")
		svc.AuraService.settleRegular(ann, -5, "lose")
		w:advance(35)
		w:expect("the aura really changed: " .. before .. " to " .. svc.AuraService.ownTotal(ann), svc.AuraService.ownTotal(ann) ~= before)
		w:expectEqual("24 walkers", pressEveryone(w, svc, "aura"), 24)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	-- The Studio press audit (rehearsal row regulars_press) runs the prompt's own handler for a walker and reports what happened.
	scenario(t, "the press audit runs the prompt's handler and reports a started challenge", { isStudio = true }, function(w)
		local svc = bootRedesign(w)
		w:advance(2)
		local ann = Game.join(w, "Ann")
		local row
		w.scheduler:spawn(function()
			row = svc.RegularService.devPress(ann, "PixelPete")
		end)
		w:advance(5)
		w:expect("the audit answered", row ~= nil)
		w:expect("it says the challenge started: " .. tostring(row and row.why), row ~= nil and row.ok == true and row.started == true)
		w:expect("it saw an enabled prompt with a reach and a text", row ~= nil and row.promptEnabled == true and row.promptReach >= 8 and row.actionText ~= "")
		local missing = nil
		w.scheduler:spawn(function()
			missing = svc.RegularService.devPress(ann, "Nobody")
		end)
		w:advance(1)
		w:expect("an unknown walker is reported, not raised", missing ~= nil and missing.ok == false)
		-- A prompt taken off the walker (what a rebuild that dropped it would leave) fails the audit.
		local pia = w.workspace:FindFirstChild("Regulars"):FindFirstChild("Walker_PinballPia")
		pia.HumanoidRootPart.MogPrompt.Enabled = false
		local bad = nil
		w.scheduler:spawn(function()
			bad = svc.RegularService.devPress(ann, "PinballPia")
		end)
		w:advance(2)
		w:expect("a switched-off prompt fails the audit", bad ~= nil and bad.ok == false and bad.started == false)
		-- A prompt with a hold time, or the wrong words, fails it too (a long hold is a press that never completes).
		local cat = Game.join(w, "Cat")
		local nico = w.workspace:FindFirstChild("Regulars"):FindFirstChild("Walker_NeonNico")
		nico.HumanoidRootPart.MogPrompt.HoldDuration = 2
		local held = nil
		w.scheduler:spawn(function()
			held = svc.RegularService.devPress(cat, "NeonNico")
		end)
		w:advance(8)
		w:expect("a prompt with a hold time fails the audit although the challenge started", held ~= nil and held.started == true and held.ok == false)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	-- A walker must not be left "mogging" for good: when the challenger leaves at any moment of a match, the walker is free again and its
	-- prompt comes back (a walker stuck busy shows no prompt, which is "nothing happens" to a player who runs up to it).
	local function leaveAt(w, svc, label: string, seconds: number)
		local rig = w.workspace:FindFirstChild("Regulars"):FindFirstChild("Walker_PinballPia")
		local what, fired, text = press(w, svc, label, rig)
		w:expect(label .. ": the challenge starts (" .. what .. " " .. tostring(text) .. ")", what == "started" and fired == true)
		w:expect(label .. ": the walker is busy while it plays", svc.MogService.isBusy(-201))
		w:advance(seconds)
		Game.leave(w, label, 1)
		w:advance(Game.config(w).Regulars.AfterMogSeconds + 20)
		w:expect(label .. ": the walker is free after the challenger left", not svc.MogService.isBusy(-201))
		w:expect(label .. ": its prompt is back on", rig.HumanoidRootPart.MogPrompt.Enabled == true)
	end

	for _, at in { 0.2, 3, 8, 20, 45, 90 } do
		scenario(
			t,
			("a challenger who leaves %s s into the match leaves the walker free with its prompt on"):format(tostring(at)),
			{ isStudio = true },
			function(w)
				local svc = bootRedesign(w)
				w:advance(2)
				leaveAt(w, svc, "Leaver", at)
				w:expect("no error", #w.scheduler.errors == 0)
			end
		)
	end

	scenario(t, "a match played to its end leaves the walker free with its prompt on", { isStudio = true }, function(w)
		local svc = bootRedesign(w)
		w:advance(2)
		local rig = w.workspace:FindFirstChild("Regulars"):FindFirstChild("Walker_PinballPia")
		local what, _, _, ann = press(w, svc, "Ann", rig)
		w:expect("the challenge starts", what == "started")
		Game.autoStop(w, ann, Game.crossing)
		w:advance(400)
		w:expect("the match is over or its players are out: the walker is free", not svc.MogService.isBusy(-201))
		w:expect("its prompt is back on", rig.HumanoidRootPart.MogPrompt.Enabled == true)
		-- The same player runs up to a walker again and presses E: the second challenge starts like the first.
		w:expect("the player is free to play again", svc.MogService.matchOf(ann) == nil)
		local other = w.workspace:FindFirstChild("Regulars"):FindFirstChild("Walker_NeonNico")
		ann.Character.HumanoidRootPart.Position = other.HumanoidRootPart.Position + V3.new(3, 0, 0)
		local fired = other.HumanoidRootPart.MogPrompt:_trigger(ann)
		w:advance(0.1)
		w:expect("a second E from the same player starts a second challenge", fired and svc.MogService.matchOf(ann) ~= nil)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	-- A restart builds the crowd once (the rehearsal's cutover does this).
	scenario(t, "a restart builds the crowd once", { isStudio = true }, function(w)
		w:gridWorld()
		local svc = boot(w)
		w:advance(1)
		w:expectEqual("six built", svc.RegularService.count(), 6)
		w:expectEqual("the restart says so", svc.RegularService.devRestart(), "restarted")
		w:advance(2)
		w:expectEqual("six again, not twelve", svc.RegularService.count(), 6)
		w:expectEqual("one folder with six rigs", #w.workspace:FindFirstChild("Regulars"):GetChildren(), 6)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	-- A cabinet with a player in its seat is left alone: nobody stands at it, however long they wander.
	scenario(t, "a walker never stands at a cabinet that has a player in its seat", { isStudio = true }, function(w)
		local I = w.instances
		local V3 = require("@lune/roblox").Vector3
		local CF = require("@lune/roblox").CFrame
		local nodes = corners(w)
		w:gridWorld()
		Game.arena(w)
		local arcade = w.workspace.Venue.Arcade
		local function cabinet(name, x, z, occupied)
			local model = I.new("Model")
			model.Name = name
			model:SetAttribute("GameType", "Snake")
			local body = I.new("Part")
			body.Name = "Body"
			body.Size = V3.new(5, 8, 3)
			body.CFrame = CF.new(x, 4.5, z)
			body.Parent = model
			local screen = I.new("Part")
			screen.Name = "Screen"
			screen.Position = V3.new(x, 6, z)
			screen.Parent = model
			local seat = I.new("Seat")
			seat.Name = "Seat1"
			seat.Position = V3.new(x, 1, z + 40)
			seat.Parent = model
			model.Parent = arcade
			return model, seat
		end
		local a = nodes[3]
		local b = nodes[5]
		cabinet("Snake_free", a[1], a[2] - 6, false)
		local _, seat = cabinet("Snake_taken", b[1], b[2] - 6, true)
		seat.Occupant = I.new("Humanoid")
		local svc = Game.start(w, { "Analytics", "DataService", "QuestService", "MogService", "RegularService" })
		local ann = Game.join(w, "Ann")
		local root = ann.Character:FindFirstChild("HumanoidRootPart")
		if root then
			root.Position = V3.new(a[1], 3, a[2] + 20)
		end
		w:advance(1)
		local at = svc.RegularService.stats().spots.Snake or 0
		w:expect("the world gave the crowd cabinet spots: " .. tostring(at), at >= 2)
		local sawTaken, sawFree = false, false
		for _ = 1, 600 do
			w:advance(1)
			for _, id in svc.RegularService.stats().spotsInUse do
				sawTaken = sawTaken or id == "Snake_taken"
				sawFree = sawFree or id == "Snake_free"
			end
		end
		w:expect("(control) the free cabinet was visited", sawFree)
		w:expect("no walker was ever sent to the taken cabinet", not sawTaken)
	end)

	-- R-0021, LS4 Studio run: one player pressing E on walker after walker. The third challenge in a row did not start (Tess, Tam,
	-- Bo ...). The earlier scenarios use a new player for every press, so none saw state that one player carries from match to match.
	scenario(t, "one player pressing E on walker after walker: every challenge starts, however many in a row", { isStudio = true }, function(w)
		local svc = bootRedesign(w)
		w:advance(2)
		local Config = Game.config(w)
		local ann = Game.join(w, "Ann")
		local notices = {}
		w.net:onClient(ann, "Notice", function(text)
			table.insert(notices, text)
		end)
		local rigs = w.workspace:FindFirstChild("Regulars"):GetChildren()
		local home = ann.Character.HumanoidRootPart.Position
		for i = 1, 9 do
			local rig = rigs[i]
			local root = rig:FindFirstChild("HumanoidRootPart")
			local prompt = root:FindFirstChild("MogPrompt")
			-- E is pressed every 1.5 s until the match starts (the Studio run: up to 25 s).
			local started, tried = false, 0
			notices = {}
			while not started and tried < 16 do
				tried += 1
				ann.Character.HumanoidRootPart.Position = root.Position + V3.new(3, 0, 0)
				prompt:_trigger(ann)
				w:advance(0.1)
				started = svc.MogService.matchOf(ann) ~= nil
				if not started then
					w:advance(1.4)
				end
			end
			w:expect(
				("challenge %d (%s): the match starts after %d presses (notices: %s)"):format(i, rig.Name, tried, table.concat(notices, " | ")),
				started and tried == 1
			)
			w:advance(1)
			-- The harness way out: the avatar is lost, the match is forfeited and the player respawns, then waits 4.5 s.
			ann.Character:FindFirstChildOfClass("Humanoid").Health = 0
			w:advance(0.5)
			ann:LoadCharacter()
			w:advance(4)
			ann.Character.HumanoidRootPart.Position = home
		end
		w:expect("no error", #w.scheduler.errors == 0)
	end)
end
