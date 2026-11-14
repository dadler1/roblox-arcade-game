--!nonstrict
-- Scenario 7: the private aura rings and the idle stand-in (docs/cards/aura-private-arena.md), on the virtual clock with
-- the real MogService, MogRules, MogTimeline, RegularService and AuraRooms behind it. A casual aura battle is played in a
-- ring far from the venue; the arena shows nobody; a stand-in idles where each player stood; and every way out
-- (end, leave, disconnect, death, timeout, a fault) brings the player home and frees the ring. Nobody is ever trapped.

local roblox = require("@lune/roblox")
local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

local Vector3 = roblox.Vector3

return function(t)
	t.layer("L2")
	t.tag("mog", "aura", "policy")

	local SERVICES = { "Analytics", "DataService", "QuestService", "StationService", "BoardService", "MogService", "RegularService" }

	-- `tune(Config)` runs before the services load (the pool size is read when AuraRooms loads).
	local function boot(w, tune)
		Game.arena(w)
		local Config = Game.config(w)
		if tune then
			tune(Config)
		end
		local svc = Game.start(w, SERVICES)
		svc.AuraRooms = w:require("src/server/AuraRooms.luau")
		return svc, Config, w:require("src/shared/AuraRoomPlan.luau")
	end

	local function until_(w, cond, maxSeconds: number): boolean
		local waited = 0
		while not cond() and waited < maxSeconds do
			w:advance(0.25)
			waited += 0.25
		end
		return cond()
	end

	local function message(w, player, kind: string)
		for _, e in w:events(player, "MogState") do
			if e.args[1].kind == kind then
				return e.args[1]
			end
		end
		return nil
	end

	local function messages(w, player, kind: string): { any }
		local out = {}
		for _, e in w:events(player, "MogState") do
			if e.args[1].kind == kind then
				table.insert(out, e.args[1])
			end
		end
		return out
	end

	local function lastNotice(w, player): string?
		local last = nil
		for _, e in w:events(player, "Notice") do
			last = e.args[1]
		end
		return last
	end

	local function start(w, from, to)
		w:fire(from, "MogChallenge", to.UserId)
		w:advance(0.6)
		w:fire(to, "MogRespond", from.UserId, true)
		w:advance(0.2)
	end

	-- Puts an avatar somewhere the way the engine does (the fake model keeps its pivot apart from Position).
	local function place(player, position: Vector3)
		player.Character:PivotTo(roblox.CFrame.new(position))
	end

	local function rootPosition(player): Vector3
		return player.Character.HumanoidRootPart.Position
	end

	local function standInsFolder(w)
		return w.workspace:FindFirstChild("AuraStandIns")
	end

	local function standInCount(w): number
		local folder = standInsFolder(w)
		return if folder then #folder:GetChildren() else 0
	end

	-- The whole battle: ring, stand-ins, privacy, return --------------------------------------------------------------

	scenario(t, "a casual aura battle is played in a private ring while stand-ins idle where the players stood", { isStudio = true }, function(w)
		local svc, Config, Plan = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		local cal = Game.join(w, "Cal", { userId = 3 })
		Game.autoPick(w, ann)
		Game.autoPick(w, bea, function()
			return "Goofy", false
		end)
		-- Ann's avatar wears things a stand-in must not copy.
		local script = w.instances.new("LocalScript")
		script.Name = "Animate"
		script.Parent = ann.Character
		local sound = w.instances.new("Sound")
		sound.Parent = ann.Character.HumanoidRootPart
		ann.Character:SetAttribute("Secret", "x")
		ann:SetAttribute("Aura", 42)
		place(ann, Vector3.new(30, 5, 30))
		place(bea, Vector3.new(-30, 5, 30))
		place(cal, Vector3.new(34, 5, 30))
		local annHome, beaHome = rootPosition(ann), rootPosition(bea)

		start(w, ann, bea)
		local started = message(w, ann, "start")
		w:expectEqual("a casual battle is in a ring", started.layout, "room")
		w:expect(
			"the marks are in ring 1",
			Plan.indexAt(started.marks[1].Position, Config.AuraRooms) == 1 and Plan.indexAt(started.marks[2].Position, Config.AuraRooms) == 1
		)
		w:expect("the marks are 18 apart", math.abs((started.marks[1].Position - started.marks[2].Position).Magnitude - Config.AuraRooms.MarkSpacing) < 0.01)

		w:advance(1.5)
		w:expectEqual("Ann is in ring 1", Plan.indexAt(rootPosition(ann), Config.AuraRooms), 1)
		w:expectEqual("Bea is in ring 1", Plan.indexAt(rootPosition(bea), Config.AuraRooms), 1)
		w:expect("they are far from the arcade", (rootPosition(ann) - annHome).Magnitude > 3000)
		w:expectEqual("ring 1 is held", svc.AuraRooms.stats().used, 1)

		-- The stand-ins.
		local standAnn, standBea = svc.AuraRooms.standInOf(1), svc.AuraRooms.standInOf(2)
		w:expect("each has a stand-in", standAnn ~= nil and standBea ~= nil and standInCount(w) == 2)
		w:expect("Ann's stands where she stood", (standAnn.HumanoidRootPart.Position - annHome).Magnitude < 0.5)
		w:expect("Bea's stands where she stood", (standBea.HumanoidRootPart.Position - beaHome).Magnitude < 0.5)
		local solid, scripts, sounds = 0, 0, 0
		for _, d in standAnn:GetDescendants() do
			if d:IsA("BasePart") then
				if (d.Anchored == (d.Name == "HumanoidRootPart")) and not d.CanCollide and not d.CanQuery and not d.CanTouch then
					solid += 1
				else
					solid -= 100
				end
			elseif d:IsA("LuaSourceContainer") then
				scripts += 1
			elseif d:IsA("Sound") then
				sounds += 1
			end
		end
		w:expect("the stand-in root is anchored (the limbs hang from it so they can animate) and no part touches anything", solid > 0)
		w:expectEqual("no scripts on the stand-in", scripts, 0)
		w:expectEqual("no sounds on the stand-in", sounds, 0)
		w:expect("it keeps no attribute of the avatar", standAnn:GetAttribute("Secret") == nil)
		w:expectEqual("its name tag is her display name", standAnn:FindFirstChildOfClass("Humanoid").DisplayName, "Ann")
		w:expectEqual("it shows her aura as it was", standAnn:GetAttribute("AuraValue"), 42)
		ann:SetAttribute("Aura", 50) -- the end of a battle changes the real score ...
		w:advance(0.5)
		w:expectEqual("... but never the stand-in's (that would show the result)", standAnn:GetAttribute("AuraValue"), 42)
		w:expect(
			"the stand-in has no opponent and no result on it",
			standAnn:GetAttribute("Opponent") == nil and standAnn:FindFirstChildWhichIsA("BillboardGui", true) == nil
		)

		-- The ring: built from the plan, outside the venue.
		local ring = w.workspace:FindFirstChild("AuraRooms") and w.workspace.AuraRooms:FindFirstChild("AuraRoom1")
		w:expect(
			"ring 1 was built, lazily, in Workspace.AuraRooms",
			ring ~= nil and w.workspace:FindFirstChild("Venue"):FindFirstChild("AuraRoom1", true) == nil
		)
		local parts, lights = 0, 0
		for _, d in ring:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
			elseif d:IsA("Light") or d:IsA("PointLight") then
				lights += 1
			end
		end
		w:expect("within the ring budget", parts <= Config.AuraRooms.PartCap and lights <= Config.AuraRooms.LightCap)
		w:expectEqual("only ring 1 exists", #w.workspace.AuraRooms:GetChildren(), 1)

		-- The arcade sees nothing: no spectator message, nobody on the arena.
		w:expectEqual("Cal, standing right there, is sent no MogShow", #w:events(cal, "MogShow"), 0)
		local stageMark = w.workspace.Venue.Arcade.MogArena.Stage.Mark1.Position
		w:expect(
			"nobody is within 40 studs of the arena stage",
			(rootPosition(ann) - stageMark).Magnitude > 40 and (rootPosition(bea) - stageMark).Magnitude > 40
		)
		w:expect("the match is not on the stage", svc.MogService.matchOf(ann).layout == "room")
		w:expect("neither can be signed up for a bracket meanwhile", not svc.MogService.isFree(ann) and not svc.MogService.isFree(bea))

		-- It plays out and everyone goes home.
		w:expect(
			"it ends",
			until_(w, function()
				return message(w, ann, "exit") ~= nil and message(w, bea, "exit") ~= nil
			end, 150)
		)
		w:advance(1)
		w:expect("Ann is back where she stood", (rootPosition(ann) - annHome).Magnitude < 1)
		w:expect("Bea is back where she stood", (rootPosition(bea) - beaHome).Magnitude < 1)
		w:expectEqual("the stand-ins are gone", standInCount(w), 0)
		w:expectEqual("the ring is free", svc.AuraRooms.stats().used, 0)
		w:expect("both are free again", svc.MogService.isFree(ann) and svc.MogService.isFree(bea))
		w:expectEqual("Cal was never sent a mog message", #w:events(cal, "MogShow"), 0)
		local beatLines = 0
		for _, e in w:events(ann, "Notice") do
			if e.args[1] == "Aura battle!" then
				beatLines += 1
			end
		end
		w:expectEqual("the 'Aura battle!' beat line showed once on the way in, nothing on the way back", beatLines, 1)
		w:expect("no error escaped", #w.scheduler.errors == 0)
		w:expectEqual("no tickets were paid", Game.tickets(w, ann), Config.StartingTickets)
	end)

	-- A regular -------------------------------------------------------------------------------------------------------

	scenario(t, "against a regular the real rig stays in the arcade and a clone of it fights in the ring", { isStudio = true }, function(w)
		local svc, Config, Plan = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		Game.autoPick(w, ann)
		local def = w:require("src/shared/Regulars.luau").List[1]
		local model = svc.RegularService.model(def.id)
		place(ann, model.HumanoidRootPart.Position + Vector3.new(2, 0, 0))
		local annHome = rootPosition(ann)
		local rigHome = model.HumanoidRootPart.Position
		w:fire(ann, "MogChallenge", def.id)
		w:advance(1.5)
		w:expectEqual("the battle is in a ring", message(w, ann, "start").layout, "room")
		w:expectEqual("Ann is in the ring", Plan.indexAt(rootPosition(ann), Config.AuraRooms), 1)
		w:expect("the real regular is still where it was", (model.HumanoidRootPart.Position - rigHome).Magnitude < 3)
		local prompt = model.HumanoidRootPart.MogPrompt
		w:expect("its prompt stays on while it battles and says so (R-0021: never a dead E)", prompt.Enabled == true and prompt.ActionText == "In a challenge")
		local clone = w.workspace.AuraRooms.AuraRoom1:FindFirstChild(model.Name .. "_Ring")
		w:expect("a clone of the rig stands in the ring", clone ~= nil and Plan.indexAt(clone.HumanoidRootPart.Position, Config.AuraRooms) == 1)
		w:expect("Ann's stand-in is where she stood", svc.AuraRooms.standInOf(1) ~= nil and (svc.AuraRooms.standInPosition(1) - annHome).Magnitude < 3)
		w:expect(
			"it ends",
			until_(w, function()
				return message(w, ann, "exit") ~= nil
			end, 150)
		)
		w:advance(1)
		w:expect("the clone is destroyed at release", w.workspace.AuraRooms.AuraRoom1:FindFirstChild(model.Name .. "_Ring") == nil)
		w:expect("Ann is home and the regular is free", (rootPosition(ann) - annHome).Magnitude < 1 and not svc.MogService.isBusy(def.id))
		w:expectEqual("no stand-in is left", standInCount(w), 0)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	-- All rings busy -----------------------------------------------------------------------------------------------------

	scenario(t, "when every ring is busy a battle is refused with a notice and nobody is moved", { isStudio = true }, function(w)
		local svc, Config = boot(w, function(c)
			c.AuraRooms.MaxRooms = 1
		end)
		local names = { "Ann", "Bea", "Cal", "Dan" }
		local p = {}
		for i, name in names do
			p[i] = Game.join(w, name, { userId = i })
			place(p[i], Vector3.new(i * 20, 5, 60))
		end
		start(w, p[1], p[2])
		w:advance(1.5)
		w:expect("ring 1 is held and rings are full", svc.MogService.roomsFull())
		local calHome = rootPosition(p[3])
		w:fire(p[3], "MogChallenge", p[4].UserId)
		w:advance(0.2)
		w:expectEqual("the challenger is told", lastNotice(w, p[3]), "All aura rings busy. Try again soon!")
		w:expect("the other player was never asked", message(w, p[4], "incoming") == nil)
		w:expect("nobody moved and nobody has a stand-in", (rootPosition(p[3]) - calHome).Magnitude < 0.1 and standInCount(w) == 2)
		-- A regular is refused the same way.
		local def = w:require("src/shared/Regulars.luau").List[1]
		local model = svc.RegularService.model(def.id)
		place(p[3], model.HumanoidRootPart.Position + Vector3.new(2, 0, 0))
		w:advance(Config.Mog.ChallengeCallGapSeconds + Config.Regulars.ChallengeGapSeconds)
		w:fire(p[3], "MogChallenge", def.id)
		w:advance(0.2)
		w:expectEqual("a regular battle is refused the same way", lastNotice(w, p[3]), "All aura rings busy. Try again soon!")
		w:expect("no match was made for Cal", svc.MogService.matchOf(p[3]) == nil)
		-- When the first battle ends the ring is reused.
		w:expect(
			"the first battle ends",
			until_(w, function()
				return message(w, p[1], "exit") ~= nil and message(w, p[2], "exit") ~= nil
			end, 150)
		)
		w:advance(Config.Mog.ChallengeGapSeconds + 1)
		w:expect("the ring is free again", not svc.MogService.roomsFull())
		start(w, p[3], p[4])
		w:advance(1.5)
		w:expectEqual("the next battle gets ring 1", svc.MogService.roomOf(p[3]), 1)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	-- The ways out -----------------------------------------------------------------------------------------------------------

	scenario(t, "leaving mid-battle: the one who leaves is home at once, the other after the end beat, and the ring is freed", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		place(ann, Vector3.new(30, 5, 30))
		place(bea, Vector3.new(-30, 5, 30))
		local annHome, beaHome = rootPosition(ann), rootPosition(bea)
		start(w, ann, bea)
		w:advance(3)
		w:expect("both are away", (rootPosition(ann) - annHome).Magnitude > 3000 and standInCount(w) == 2)
		w:fire(bea, "MogLeave")
		w:advance(0.5)
		w:expect("Bea is home at once", (rootPosition(bea) - beaHome).Magnitude < 1)
		w:expectEqual("her stand-in is gone", svc.AuraRooms.standInOf(2), nil)
		w:expect("Ann's stays while she is away", svc.AuraRooms.standInOf(1) ~= nil)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expect("Ann is home after the end", (rootPosition(ann) - annHome).Magnitude < 1)
		w:expectEqual("no stand-in is left", standInCount(w), 0)
		w:expectEqual("the ring is free", svc.AuraRooms.stats().used, 0)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "disconnecting mid-battle removes that player's stand-in and frees the ring", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		place(ann, Vector3.new(30, 5, 30))
		local annHome = rootPosition(ann)
		start(w, ann, bea)
		w:advance(2)
		w:leave("Bea")
		w:advance(0.5)
		w:expectEqual("her stand-in is removed at once", svc.AuraRooms.standInOf(2), nil)
		w:expect("Ann got the forfeit win", message(w, ann, "over") ~= nil and message(w, ann, "over").forfeit == true)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expect("Ann is home", (rootPosition(ann) - annHome).Magnitude < 1)
		w:expect("nothing is left", standInCount(w) == 0 and svc.AuraRooms.stats().used == 0)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "dying in the ring: the stand-in waits, the respawn is put back where they stood, and the stand-in goes", { isStudio = true }, function(w)
		local svc, Config, Plan = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		place(bea, Vector3.new(-30, 5, 30))
		local beaHome = rootPosition(bea)
		start(w, ann, bea)
		w:advance(2)
		w:expectEqual("Bea is in the ring", Plan.indexAt(rootPosition(bea), Config.AuraRooms), 1)
		bea.Character:FindFirstChildOfClass("Humanoid").Health = 0
		w:advance(0.5)
		w:expect("dying forfeits", message(w, ann, "over") ~= nil and message(w, ann, "over").forfeit == true)
		w:expect("her stand-in waits for her return", svc.AuraRooms.standInOf(2) ~= nil)
		bea:LoadCharacter()
		w:advance(1)
		w:expect("the new avatar is put back where she stood, never left in the ring", (rootPosition(bea) - beaHome).Magnitude < 1)
		w:expectEqual("and her stand-in is gone", svc.AuraRooms.standInOf(2), nil)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expect("the ring is free and no error", svc.AuraRooms.stats().used == 0 and #w.scheduler.errors == 0)
	end)

	scenario(t, "dying and never respawning: the stand-in does not stay forever", { isStudio = true }, function(w)
		local svc, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		start(w, ann, bea)
		w:advance(2)
		bea.Character:FindFirstChildOfClass("Humanoid").Health = 0
		w:advance(0.5)
		w:expect("the stand-in is there", svc.AuraRooms.standInOf(2) ~= nil)
		-- Dead, waiting to respawn: the sweep does not treat the body as stranded (it would show a corpse in the hall).
		local bodyAt = rootPosition(bea)
		w:advance(Config.AuraRooms.StrandGraceSeconds + 0.5) -- (the fake respawns after 5 s)
		w:expect("the stand-in stays while a return is pending", svc.AuraRooms.standInOf(2) ~= nil)
		w:expect("and the dead avatar was not moved", (rootPosition(bea) - bodyAt).Magnitude < 0.1)
		-- A respawn that comes after the return window is not sent back (the avatar spawns at the normal spawn).
		w:advance(Config.MogCutscene.ReturnPendingSeconds + Config.AuraStandIn.OrphanGraceSeconds + 3)
		w:expectEqual("the sweep removed it", svc.AuraRooms.standInOf(2), nil)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "a battle past the session limit ends with no result and both go home", { isStudio = true }, function(w)
		local svc, Config = boot(w, function(c)
			c.AuraRooms.MaxSessionSeconds = 6
		end)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		place(ann, Vector3.new(30, 5, 30))
		place(bea, Vector3.new(-30, 5, 30))
		local annHome, beaHome = rootPosition(ann), rootPosition(bea)
		start(w, ann, bea)
		w:advance(3)
		w:expect("they are away", (rootPosition(ann) - annHome).Magnitude > 3000)
		w:advance(8)
		local closed = message(w, ann, "closed")
		w:expect("both are closed out with the reason timeout", closed ~= nil and closed.reason == "timeout" and message(w, bea, "closed") ~= nil)
		w:expect("nobody is declared the winner", message(w, ann, "over") == nil and message(w, bea, "over") == nil)
		w:advance(1)
		w:expect("both are home", (rootPosition(ann) - annHome).Magnitude < 1 and (rootPosition(bea) - beaHome).Magnitude < 1)
		w:expect("nothing is left", standInCount(w) == 0 and svc.AuraRooms.stats().used == 0 and svc.MogService.matchOf(ann) == nil)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "a player left in a ring with no battle is sent back by the sweep, whether or not a match let go of them", { isStudio = true }, function(w)
		local svc, Config, Plan = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local cal = Game.join(w, "Cal", { userId = 3 })
		-- Cal ends up in ring 3 for no reason (a bug elsewhere, an exploit): no battle holds him.
		local ringCentre = Plan.origin(3, Config.AuraRooms)
		place(cal, ringCentre + Vector3.new(0, 3, 0))
		w:expectEqual("he is in a ring", Plan.indexAt(rootPosition(cal), Config.AuraRooms), 3)
		w:advance(Config.AuraRooms.StrandGraceSeconds + Config.AuraRooms.SweepSeconds + 2)
		w:expectEqual("the sweep took him out of it", Plan.indexAt(rootPosition(cal), Config.AuraRooms), nil)
		w:expect("Ann, who was in the arcade the whole time, was not touched", Plan.indexAt(rootPosition(ann), Config.AuraRooms) == nil)

		-- A real occupant whose return fails (the fault is injected into the match's own way home): the match still
		-- finishes and frees the ring, and the sweep brings her back to the spot the stand-in holds.
		local bea = Game.join(w, "Bea", { userId = 2 })
		place(bea, Vector3.new(-30, 5, 30))
		local beaHome = rootPosition(bea)
		start(w, ann, bea)
		w:advance(2)
		w:expectEqual("Bea is in the ring", Plan.indexAt(rootPosition(bea), Config.AuraRooms), 1)
		local MogPlacement = w:require("src/server/MogPlacement.luau")
		local original = MogPlacement.returnPlan
		MogPlacement.returnPlan = function()
			error("injected: the way home failed")
		end
		w:fire(bea, "MogLeave")
		w:advance(1)
		w:expectEqual("with the fault she is still in the ring a second later", Plan.indexAt(rootPosition(bea), Config.AuraRooms), 1)
		w:expect("her stand-in is still there to hold her spot", svc.AuraRooms.standInOf(2) ~= nil)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		MogPlacement.returnPlan = original
		w:expect("the match finished anyway and freed the ring", svc.AuraRooms.stats().used == 0 and svc.MogService.matchOf(bea) == nil)
		w:advance(Config.AuraRooms.StrandGraceSeconds + Config.AuraRooms.SweepSeconds + 2)
		w:expect("the sweep brought her back to where she stood", (rootPosition(bea) - beaHome).Magnitude < 1)
		w:expectEqual("and her stand-in is gone", svc.AuraRooms.standInOf(2), nil)
		w:expect("Ann is home too", Plan.indexAt(rootPosition(ann), Config.AuraRooms) == nil)
	end)

	-- Rematch -------------------------------------------------------------------------------------------------------------------

	scenario(t, "a rematch stays in the same ring with no second warp and the stand-ins stay", { isStudio = true }, function(w)
		local svc, Config, Plan = boot(w)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		Game.autoPick(w, ann)
		Game.autoPick(w, bea, function()
			return "Goofy", false
		end)
		place(ann, Vector3.new(30, 5, 30))
		local annHome = rootPosition(ann)
		start(w, ann, bea)
		w:expect(
			"the first battle reaches its end",
			until_(w, function()
				return message(w, ann, "over") ~= nil
			end, 150)
		)
		w:advance(2)
		w:fire(ann, "MogRematchVote", true)
		w:fire(bea, "MogRematchVote", true)
		w:expect(
			"a second match starts",
			until_(w, function()
				return #messages(w, ann, "start") == 2
			end, 20)
		)
		local second = messages(w, ann, "start")[2]
		w:expectEqual("in the same layout", second.layout, "room")
		w:expect("with no warp", second.warpAt == nil and second.rematch == true)
		w:expect("on the same marks", (second.marks[1].Position - messages(w, ann, "start")[1].marks[1].Position).Magnitude < 0.01)
		w:expectEqual("still in ring 1 (one ring held)", svc.AuraRooms.stats().used, 1)
		w:expectEqual("Ann is still in the ring", Plan.indexAt(rootPosition(ann), Config.AuraRooms), 1)
		w:expect("both stand-ins are still there", standInCount(w) == 2)
		w:expect(
			"the second ends",
			until_(w, function()
				return message(w, ann, "exit") ~= nil
			end, 200)
		)
		w:advance(Config.MogCutscene.RematchSeconds + 20)
		w:expect("Ann goes home at the end", (rootPosition(ann) - annHome).Magnitude < 1)
		w:expect("nothing is left", standInCount(w) == 0 and svc.AuraRooms.stats().used == 0)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	scenario(t, "no ring is held longer than the absolute limit, however many rematches renew the session clock", { isStudio = true }, function(w)
		local svc = boot(w, function(c)
			c.AuraRooms.MaxSessionSeconds = 1000
			c.AuraRooms.MaxRingSeconds = 8
		end)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		place(ann, Vector3.new(30, 5, 30))
		local annHome = rootPosition(ann)
		start(w, ann, bea)
		w:advance(3)
		w:expectEqual("the ring is held", svc.AuraRooms.stats().used, 1)
		svc.AuraRooms.renew(1) -- a rematch resets the session clock but not the ring's own
		w:advance(8)
		local closed = message(w, ann, "closed")
		w:expect("the battle was ended at the absolute limit", closed ~= nil and closed.reason == "timeout")
		w:advance(1)
		w:expect("Ann is home and the ring is free", (rootPosition(ann) - annHome).Magnitude < 1 and svc.AuraRooms.stats().used == 0)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	-- A tournament and a ring battle -------------------------------------------------------------------------------------------

	scenario(t, "a player away in a ring battle cannot sign up for a tournament, and a signed-up player cannot start a battle", { isStudio = true }, function(w)
		Game.arena(w)
		local svc =
			Game.start(w, { "Analytics", "DataService", "QuestService", "StationService", "BoardService", "MogService", "RegularService", "TournamentService" })
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		local cal = Game.join(w, "Cal", { userId = 3 })
		local dan = Game.join(w, "Dan", { userId = 4 })
		start(w, ann, bea)
		w:advance(2)
		w:expect("the battle is in a ring", svc.MogService.roomOf(ann) == 1)
		svc.TournamentService.dev("open", nil)
		w:advance(1)
		w:fire(ann, "TournamentJoin", true)
		w:advance(0.5)
		w:expect("Ann, away in a ring, is not signed up", not svc.TournamentService.isEntrant(ann))
		-- Cal signs up; he is then not free for a casual battle.
		w:fire(cal, "TournamentJoin", true)
		w:advance(0.5)
		w:expect("Cal is signed up", svc.TournamentService.isEntrant(cal))
		local sent = #w:events(dan, "MogState")
		w:advance(Game.config(w).Mog.ChallengeCallGapSeconds + 1)
		w:fire(cal, "MogChallenge", dan.UserId)
		w:advance(0.3)
		w:expect("a signed-up player cannot challenge", #w:events(dan, "MogState") == sent and svc.MogService.roomOf(cal) == nil)
		w:expectEqual("and gets no stand-in (only the two in the ring have one)", standInCount(w), 2)
		w:expect("no error", #w.scheduler.errors == 0)
	end)

	-- The kill switch ---------------------------------------------------------------------------------------------------------------

	scenario(t, "with rings switched off a casual battle is played in place: no ring, no stand-in, the arena still empty", { isStudio = true }, function(w)
		local svc, Config = boot(w, function(c)
			c.AuraRooms.Enabled = false
		end)
		local ann = Game.join(w, "Ann", { userId = 1 })
		local bea = Game.join(w, "Bea", { userId = 2 })
		place(ann, Vector3.new(30, 5, 30))
		local annHome = rootPosition(ann)
		start(w, ann, bea)
		w:advance(3)
		w:expectEqual("in place", message(w, ann, "start").layout, "inPlace")
		w:expect("nobody moved", (rootPosition(ann) - annHome).Magnitude < 1)
		w:expect("no stand-in and no ring", standInCount(w) == 0 and w.workspace:FindFirstChild("AuraRooms") == nil)
		w:expect("it is never the stage", svc.MogService.matchOf(ann).layout ~= "stage")
		w:expect("rings are never 'full' when off, so nothing is refused", not svc.MogService.roomsFull())
		_ = Config
	end)
end
