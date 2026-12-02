--!nonstrict
-- Studio-only shortcuts for playtesting, so a test doesn't need several
-- manual steps. Not created in live servers.
--
-- From the server command bar (or a Studio MCP call) during a playtest:
--   local dev = game.ServerStorage.DevCommands
--   dev:Invoke("tickets", 500)              -- give the first player tickets
--   dev:Invoke("seat", "SnackDrop_1")       -- sit them at a station (seat 1)
--   dev:Invoke("seat", "Checkers_2", 2)     -- ...or at a given seat
--   dev:Invoke("botseat")                   -- fills the empty seat of the Checkers, Four in a Row or Mancala table you sit at with a bot (random legal moves, 0.8 s apart, never paid) and starts the match; leaving or forfeiting ends it as usual
--   dev:Invoke("stand")                     -- leave any seat or game
--   dev:Invoke("teleport", "SnackBar")      -- teleport into a venue zone (or "BO_Lobby", a staged VenueV2 zone)
--   dev:Invoke("state")                     -- a one-line status summary
--   dev:Invoke("resetProfile")              -- back to a new player (test store only)
--   dev:Invoke("profile")                   -- the loaded profile and lock id, as JSON
--   dev:Invoke("events")                    -- the last analytics events, as JSON
--   dev:Invoke("restricted", true)          -- pretend paid random items are restricted
--   dev:Invoke("clearInventory")            -- empty the inventory (saved to the test store)
--   dev:Invoke("forceRarity", "Legendary")  -- the next wheel spin lands on this rarity
--   dev:Invoke("menu", "wheels")           -- opens a menu on the client through the real Menus ("wheels", "shop", "customize", "emotes", "help", "snack", "goals", "close")
--   dev:Invoke("wheelresult", "Epic", "ClawCrab", false, 0) -- plays the wheel spin and reveal for a made-up result (wheel, item id, duplicate, refund; nothing is granted)
--   dev:Invoke("cosmetics")                 -- asset contract problems for every catalog model
--   dev:Invoke("grant", "DicePup")          -- add a prize to the inventory (saved to the test store)
--   dev:Invoke("mog", "lose")             -- a mog against a practice bot ("win", "lose" or "random" for the player)
--   dev:Invoke("shot", "casual", "reveal") -- plays a mog camera shot/beat/"all" over the challenge pad ("shot" alone lists them)
--   dev:Invoke("regular", "PixelPete")   -- brings an NPC regular (name, key or 1-6) to you and starts a mog
--   dev:Invoke("regulars")                -- where each regular is and what it is doing
--   dev:Invoke("quest", "match", "Snake", "done") -- the quest board: "state", "unlock", "reset", "day" (+1 UTC day), "match", "mog"
--   dev:Invoke("uikit")                   -- opens the arcade kit gallery (client/UIKitGallery)
--   dev:Invoke("petmilestone", "own", 10) -- Pet Book goals (R-0084): "own" n (the first n listed pets), "claim" id, "state", "reset"
--   dev:Invoke("gift", "claim")          -- the daily gift: "state", "ready" (a counted match), "claim", "day" (+1 UTC day), "step" (n), "reset"
--   dev:Invoke("tournament", "go")        -- opens the mog tournament, signs you up and closes sign-up ("open", "join", "close", "state")
--   dev:Invoke("tournament", "auto")      -- ...and plays your own matches to the champion with server-made picks ("result", "rebind")
--   dev:Invoke("regulars", "restart")     -- rebuilds the regulars' aisle graph and rigs against the world as it is now
--   dev:Invoke("npchats")                 -- JSON: the worst hat width against its wearer's head over the walkers, and every hat over the limit
--   dev:Invoke("regulars", "press", 8)    -- presses E on 8 walkers through the prompt's own handler; ("regulars", "pressResult") reads JSON rows
--   dev:Invoke("regulars", "stats")       -- JSON: corners, dropped, spots per game, places, rigs, walking, animated, parts, looks matched
--   dev:Invoke("audit")                   -- one JSON string: stations, seats, tags, wheel, pad, regulars, layout and a list of problems
--   dev:Invoke("bumper")                  -- JSON: every bumper bay (state, prompt, owner, group) and the problems; ("bumper", "drive", 3) seats you in car 3 through the prompt's own handler
--   dev:Invoke("hint")                    -- JSON: the first-session hint's stage and the cabinet it should point at (the client's side is the FirstHintTarget attribute)
--   dev:Invoke("redress")                 -- rebuilds the Prize Hall of Workspace.VenueV2 from the current code (then "cutover")
--   dev:Invoke("preview")                 -- the cutover plus a fresh spawn, the tournament and the regulars pointed at the new world (runs by itself when PreviewRedesign is on)
--   dev:Invoke("cutover")                 -- VenueV2.cutover(Workspace.VenueV2, { retireOld = true }) on the playtest copy (the rehearsal)
--   dev:Invoke("pool", 90)                -- sets today's shared arcade pool to 90 tickets earned (done: the Earned today card shows Mastery); ("pool", 0) empties it
--   dev:Invoke("pool", 20, 0, "Snake")    -- ...with Snake's full-rate share used up (its next payout is half rate); ("pool", 90, -1) is a pool from yesterday (the next payout starts a new day)
--   dev:Invoke("receipt", "TicketsSmall", "test-1") -- process a fake receipt
--   dev:Invoke("results", "win")          -- shows a Results card for a won board match with its payout (made up, nothing is granted; shots P1 and P2)
--   dev:Invoke("snakepose", "Snake_1")    -- sits you at a Snake cabinet with a seed whose first fruit lies straight ahead (a real match; shots G2, G3)
--   dev:Invoke("aurapose", "PixelPete")   -- starts an aura battle with that regular, shows both contestants and answers when the meter sweeps (shot G4)
--   dev:Invoke("botstate")                -- JSON: seat, InGame, health, walk speed, tickets and position (the playtest rig's detectors)
-- Every command takes an optional Player as its last argument; otherwise it
-- uses the first player in the server.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Analytics = require(script.Parent.Analytics)
local Telemetry = require(script.Parent.Telemetry)
local AnalyticsEvents = require(script.Parent.AnalyticsEvents)
local AuraRooms = require(script.Parent.AuraRooms)
local AuraRoomPlan = require(game.ReplicatedStorage.Shared.AuraRoomPlan)
local Catalog = require(game.ReplicatedStorage.Shared.Catalog)
local Config = require(game.ReplicatedStorage.Shared.Config)
local BoardService = require(script.Parent.BoardService)
local BumperCarService = require(script.Parent.BumperCarService)
local CosmeticAssets = require(script.Parent.CosmeticAssets)
local NpcRig = require(script.Parent.NpcRig)
local WearScale = require(game.ReplicatedStorage.Shared.WearScale)
local DataService = require(script.Parent.DataService)
local PayoutRules = require(script.Parent.PayoutRules)
local Regulars = require(game.ReplicatedStorage.Shared.Regulars)
local FirstSteps = require(game.ReplicatedStorage.Shared.FirstSteps)
local VenueLayout = require(game.ReplicatedStorage.Shared.VenueLayout)
local SnakeSim = require(game.ReplicatedStorage.Shared.Sim.Snake)
local SnakeGame = require(script.Parent.Games.Snake)
local MogService = require(script.Parent.MogService)
local MogShots = require(game.ReplicatedStorage.Shared.MogShots)
local Net = require(game.ReplicatedStorage.Shared.Net)
local RegularService = require(script.Parent.RegularService)
local ShopService = require(script.Parent.ShopService)
local StationService = require(script.Parent.StationService)
local QuestService = require(script.Parent.QuestService)
local GiftService = require(script.Parent.GiftService)
local PetMilestoneService = require(script.Parent.PetMilestoneService)
local PetMilestones = require(game.ReplicatedStorage.Shared.PetMilestones)
local PetBook = require(game.ReplicatedStorage.Shared.PetBook)
local TournamentService = require(script.Parent.TournamentService)
local WheelService = require(script.Parent.WheelService)

local DevCommands = {}

local function pickPlayer(...): Player?
	for _, v in { ... } do
		if typeof(v) == "Instance" and v:IsA("Player") then
			return v
		end
	end
	return Players:GetPlayers()[1]
end

local function findStation(name: string): Model?
	for _, m in CollectionService:GetTagged("GameStation") do
		if m.Name == name then
			return m
		end
	end
	return nil
end

local commands = {}

-- ("menu", "wheels"): the client opens that menu through its real Menus module (client/Main listens for the attribute).
function commands.menu(name: string?, ...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	player:SetAttribute("DevOpenMenu", (name or "close") .. ":" .. os.clock())
	return "asked for " .. tostring(name)
end

-- ("wheelresult", "Epic", "ClawCrab", false, 0): the wheel spin and reveal for a made-up result, for layout checks.
function commands.wheelresult(wheel: string?, itemId: string?, duplicate: boolean?, refund: number?, ...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	local result = { wheel = wheel or "Basic", itemId = itemId or "none", duplicate = duplicate == true, refund = refund or 0 }
	player:SetAttribute("DevWheelResult", game:GetService("HttpService"):JSONEncode(result) .. "|" .. os.clock())
	return "sent"
end

function commands.tickets(amount: number?, ...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	DataService.addTickets(player, amount or 100, AnalyticsEvents.Dev)
	local p = DataService.get(player)
	return p and p.tickets
end

-- ("boardScore", "Snake", 12): records a score as if the server had validated it.
function commands.boardScore(game: string, score: number, ...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	local best = BoardService.record(player, game, score)
	return if best then ("new best %d (was %s)"):format(best.score, tostring(best.previous)) else "not a best"
end

-- ("mog", "lose"): starts an aura battle against a practice bot. The mode is the
-- player's result: "win" (the bot plays at the Rookie level), "lose" (an Ace) or "random" (a Regular).
function commands.mog(mode: string?, ...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	local playerMode = if mode == "win" then "lose" elseif mode == "lose" then "win" else "random"
	return if MogService.startPractice(player, playerMode) then "started" else "busy"
end

-- ("aura", "where"): where the player stands now, as "x,y,z" (the rehearsal compares the stand-in with it).
-- ("aura", "state"): what the rehearsal's aura rows read, as JSON: the player's battle (layout, ring, whether they are
-- inside a ring), their stand-in (where, how still it is, scripts on it), whether the main arena is empty (nobody within
-- 12 studs of the stage or pad marks, no stage match), the rings (built, held) and the budget of the rings built.
-- ("aura", "budget"): the same budget line only.
function commands.aura(action: string?, ...)
	local player = pickPlayer(...)
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if action == "where" then
		return if root then ("%f,%f,%f"):format(root.Position.X, root.Position.Y, root.Position.Z) else "no character"
	end
	local cfg = Config.AuraRooms
	local budget = { rings = 0, parts = 0, lights = 0, guis = 0, maxPartsInOne = 0, farthestFromArena = 0, insideVenue = 0 }
	local folder = workspace:FindFirstChild(cfg.FolderName)
	local venue = workspace:FindFirstChild("Venue")
	local arena = venue and venue:FindFirstChild("MogArena", true)
	local arenaPosition = arena and arena:GetPivot().Position or Vector3.zero
	if folder then
		for _, ring in folder:GetChildren() do
			budget.rings += 1
			local parts = 0
			for _, d in ring:GetDescendants() do
				if d:IsA("BasePart") then
					parts += 1
				elseif d:IsA("Light") then
					budget.lights += 1
				elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") then
					budget.guis += 1
				end
			end
			budget.parts += parts
			budget.maxPartsInOne = math.max(budget.maxPartsInOne, parts)
			budget.farthestFromArena = math.max(budget.farthestFromArena, (ring:GetPivot().Position - arenaPosition).Magnitude)
			if venue and ring:IsDescendantOf(venue) then
				budget.insideVenue += 1
			end
		end
	end
	if action == "budget" then
		return HttpService:JSONEncode(budget)
	end
	-- The main arena: nobody on the stage or the pad, no stage match.
	local spots: { Vector3 } = {}
	local stage = arena and arena:FindFirstChild("Stage")
	for _, child in if stage then stage:GetChildren() else {} do
		if child:GetAttribute("Contestant") and child:IsA("BasePart") then
			table.insert(spots, child.Position)
		end
	end
	local padMarks = MogService.padMarks()
	if padMarks then
		for _, mark in padMarks do
			table.insert(spots, mark)
		end
	end
	local occupants, stageMatch = 0, false
	local bodies: { Instance } = {}
	for _, p in Players:GetPlayers() do
		table.insert(bodies, p.Character)
		local m = MogService.matchOf(p)
		if m and m.layout ~= "room" and m.layout ~= "inPlace" then
			stageMatch = true
		end
	end
	local regulars = workspace:FindFirstChild("Regulars")
	for _, rig in if regulars then regulars:GetChildren() else {} do
		table.insert(bodies, rig)
	end
	for _, body in bodies do
		local r = body:FindFirstChild("HumanoidRootPart")
		for _, spot in spots do
			if r and (r.Position - spot).Magnitude < 12 then
				occupants += 1
				break
			end
		end
	end
	local m = player and MogService.matchOf(player)
	local standIn = player and AuraRooms.standInOf(player.UserId)
	local loose, scripts = 0, 0
	if standIn then
		for _, d in standIn:GetDescendants() do
			if d:IsA("BasePart") and ((d.Name == "HumanoidRootPart" and not d.Anchored) or d.CanCollide or d.CanQuery or d.CanTouch) then -- only the root is anchored on purpose, so the idle animation plays
				loose += 1
			elseif d:IsA("LuaSourceContainer") then
				scripts += 1
			end
		end
	end
	local standPosition = player and AuraRooms.standInPosition(player.UserId)
	local pets = workspace:FindFirstChild("Pets")
	local pet = pets and player and pets:FindFirstChild(player.Name .. "_Pet")
	local petPosition = pet and pet:GetPivot().Position
	return HttpService:JSONEncode({
		layout = m and m.layout or nil,
		room = m and m.room or nil,
		inRing = if root then AuraRoomPlan.indexAt(root.Position, cfg) else nil,
		health = if player
				and player.Character
				and player.Character:FindFirstChildOfClass("Humanoid")
			then player.Character:FindFirstChildOfClass("Humanoid").Health
			else nil,
		standIn = standIn ~= nil,
		standInAt = if standPosition then { standPosition.X, standPosition.Y, standPosition.Z } else nil,
		standInLoose = loose,
		standInScripts = scripts,
		standInName = if standIn then standIn:FindFirstChildOfClass("Humanoid").DisplayName else nil,
		standIns = AuraRooms.stats().standIns,
		petInRing = if petPosition then AuraRoomPlan.indexAt(petPosition, cfg) else nil,
		rootY = root and root.Position.Y or nil,
		arenaOccupants = occupants,
		stageMatch = stageMatch,
		held = AuraRooms.stats().used,
		budget = budget,
	})
end

-- ("shot", "casual", "reveal"): plays a camera shot on your client over the challenge pad's two
-- marks (or a pair in front of you if the arena has no pad). The beat can be a beat name, a shot id
-- or "all" for the whole set in order. With no arguments it lists the sets and their beats.
function commands.shot(set: string?, beat: string?, ...)
	if not set then
		local out = {}
		for _, id in MogShots.SetIds do
			table.insert(out, id .. ": " .. table.concat(MogShots.beats(id), ","))
		end
		return table.concat(out, " | ")
	end
	if not MogShots.Sets[set] then
		return "no shot set " .. tostring(set) .. " (" .. table.concat(MogShots.SetIds, ", ") .. ")"
	end
	local want = beat or "all"
	if want ~= "all" and #MogShots.shotsFor(set, want) == 0 and not MogShots.get(set, want) then
		return "no beat or shot " .. tostring(want) .. " in " .. set
	end
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	local marks = MogService.padMarks()
	if not marks then
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if not root then
			return "no pad and no character"
		end
		local centre = root.Position + root.CFrame.LookVector * 10 - Vector3.new(0, 3, 0)
		local side = root.CFrame.RightVector * 2.6
		marks = { centre - side, centre + side }
	end
	Net.event("MogState"):FireClient(player, {
		kind = "devShot",
		set = set,
		beat = want,
		marks = { CFrame.new(marks[1]), CFrame.new(marks[2]) },
		seat = 1,
		winnerSeat = 1,
	})
	local seconds = 0
	local beats: { string } = if want == "all" then MogShots.beats(set) else { want }
	for _, b in beats do
		seconds += MogShots.beatSeconds(set, b, { role = "winner" })
	end
	return ("playing %s/%s (about %.1f s)"):format(set, want, seconds)
end

-- ("regular", "PixelPete"): the regular walks up (is placed in front of you) and the mog starts.
function commands.regular(which: any, ...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	return RegularService.devStart(player, which)
end

-- ("regulars"): where each regular is. ("regulars", "restart"): builds the aisle graph and the rigs again
-- against the world as it is now (after a cutover in a playtest).
function commands.regulars(action: any?, ...)
	if action == "restart" then
		return RegularService.devRestart()
	end
	-- ("regulars", "press", n): presses E on n walkers in turn (the real prompt handler), in the background; ("regulars", "pressResult"):
	-- JSON { running, rows } of what each press did (R-0021, the rehearsal's regulars_press row).
	if action == "press" then
		local player = pickPlayer(...)
		local count = nil
		for _, v in { ... } do
			if type(v) == "number" then
				count = v
			end
		end
		return if player then RegularService.devPressAudit(player, count) else "no player"
	end
	if action == "pressResult" then
		return HttpService:JSONEncode(RegularService.devPressResult())
	end
	if action == "stats" then
		return HttpService:JSONEncode(RegularService.stats())
	end
	return RegularService.describe()
end

-- ("npchats"): how big the hats of the walkers are against their heads (ratio = hat width / head width), as JSON:
-- the worst ratio, the limit (WearScale.maxHatRatio) and every hat over it.
function commands.npchats()
	local all = {}
	for _, name in { "Regulars" } do
		local folder = workspace:FindFirstChild(name)
		if folder then
			for _, r in NpcRig.hatRatios(folder) do
				table.insert(all, r)
			end
		end
	end
	local limit = WearScale.maxHatRatio()
	local worst, over = 0, {}
	for _, r in all do
		worst = math.max(worst, r.ratio)
		if r.ratio > limit then
			table.insert(over, r)
		end
	end
	return HttpService:JSONEncode({ hats = #all, worst = worst, limit = limit, over = over })
end

-- ("tournament", "go"): opens sign-up, joins you and closes it, so the bracket starts.
-- Also "open", "join", "close" and "state" (the default).
-- "auto" plays the bracket to a champion; "rebind" finds the arena again after a cutover; "result" is a JSON summary.
function commands.tournament(action: string?, ...)
	return TournamentService.dev(action or "state", pickPlayer(...))
end

-- ("cutover"): the VR9 cutover on the playtest copy (Workspace.VenueV2 becomes Workspace.Venue and the old
-- venue is retired). Playtest changes vanish when it stops. It runs inside the game's own scripts, so the
-- plugin context never requires a server module.
function commands.cutover()
	local staged = workspace:FindFirstChild(Config.Venue.StagedFolder)
	if not staged then
		return "no Workspace." .. Config.Venue.StagedFolder
	end
	local VenueV2 = require(script.Parent.VenueV2)
	return VenueV2.cutover(staged, { retireOld = true })
end

-- ("preview"): everything the rehearsal's boot phase does after the cutover, for a person who wants to walk the redesigned
-- venue in a Studio playtest: the cutover, a fresh character at the new spawn, the tournament and the regulars pointed at the new
-- world. Runs by itself at the start of a playtest when ReplicatedStorage has PreviewRedesign = true (Config.Venue.Layout is
-- "redesign" then); nothing is saved.
function commands.preview()
	local message = commands.cutover()
	print("[DevCommands] preview of the redesigned venue: " .. tostring(message))
	task.wait(3) -- StationService and the boards pick the tags up
	for _, player in Players:GetPlayers() do
		player:LoadCharacter() -- the old spawn went with the old venue
	end
	task.wait(2)
	commands.tournament("rebind")
	commands.regulars("restart")
	return message
end

-- ("redress"): rebuilds the Prize Hall of Workspace.VenueV2 from the current code in this playtest (the saved place's
-- staged copy was built by older code, and a rebuild from a plugin keeps a cached Config). Then ("cutover") as usual.
function commands.redress()
	local staged = workspace:FindFirstChild(Config.Venue.StagedFolder)
	if not staged then
		return "no Workspace." .. Config.Venue.StagedFolder
	end
	local PrizeHallDress = require(script.Parent.PrizeHallDress)
	local ctx = { off = staged:GetAttribute("OffsetX") or Config.Venue.StagedOffsetX, layout = VenueLayout.get("redesign"), staged = true }
	local ok, err = pcall(function()
		PrizeHallDress.dress(staged, ctx)
		PrizeHallDress.finish(staged)
	end)
	return if ok then "hall redressed" else "redress failed: " .. tostring(err)
end

-- ("audit"): how the services see the world, as one JSON string (the rehearsal's input).
function commands.audit()
	local problems = {}
	local function problem(text: string)
		table.insert(problems, text)
	end
	local venue = workspace:FindFirstChild("Venue")
	local expected = VenueLayout.get(Config.Venue.Layout).version
	local stored = venue and venue:GetAttribute("LayoutVersion")
	if not venue then
		problem("no Workspace.Venue")
	elseif VenueLayout.versionStatus(stored, expected) ~= "ok" then
		problem(("venue layout %s but the build expects %d"):format(tostring(stored or 1), expected))
	end

	-- Stations by game type, and whether StationService took each seat (CanTouch off, a SitPrompt).
	local byType, seatsByType = {}, {}
	local seatsTotal, seatsOk, flagged = 0, 0, {}
	local stations = CollectionService:GetTagged(Config.Venue.StationTag)
	table.sort(stations, function(a, b)
		return a.Name < b.Name
	end)
	for _, model in stations do
		local gameType = model:GetAttribute("GameType")
		local need = if type(gameType) == "string" then Config.SeatsRequired[gameType] else nil
		if not need then
			table.insert(flagged, model.Name .. ": unknown GameType " .. tostring(gameType))
		else
			byType[gameType] = (byType[gameType] or 0) + 1
			for i = 1, need do
				local seat = model:FindFirstChild("Seat" .. i)
				seatsTotal += 1
				seatsByType[gameType] = (seatsByType[gameType] or 0) + 1
				if not seat or not seat:IsA("Seat") then
					table.insert(flagged, model.Name .. ".Seat" .. i .. ": missing")
				elseif seat.CanTouch or not seat:FindFirstChild("SitPrompt") then
					table.insert(flagged, model.Name .. ".Seat" .. i .. ": not registered (CanTouch " .. tostring(seat.CanTouch) .. ")")
				else
					seatsOk += 1
				end
			end
		end
	end
	for _, line in flagged do
		problem(line)
	end

	-- The wheel (found by its tag) and the challenge pad.
	local wheel = CollectionService:GetTagged(Config.Venue.WheelTag)[1]
	local wheelInfo = { found = wheel ~= nil }
	if wheel then
		wheelInfo.path = wheel:GetFullName()
		local prompt = wheel:FindFirstChildWhichIsA("ProximityPrompt", true)
		wheelInfo.prompt = if prompt then ("%s / %s"):format(prompt.ActionText, prompt.ObjectText) else nil
		if not prompt then
			problem("the wheel has no prompt")
		end
	else
		problem("no " .. Config.Venue.WheelTag .. " tag")
	end
	-- The claws (R-0074): the hero (under the wheel's tag) and the six cabinets (Config.Venue.ClawTag), each with a prompt that must be on.
	local clawInfo = { cabinets = #CollectionService:GetTagged(Config.Venue.ClawTag), prompts = 0, enabled = 0, texts = {} }
	local clawRoots = CollectionService:GetTagged(Config.Venue.ClawTag)
	if wheel then
		table.insert(clawRoots, wheel)
	end
	for _, root in clawRoots do
		local prompt = root:FindFirstChildWhichIsA("ProximityPrompt", true)
		if prompt then
			clawInfo.prompts += 1
			clawInfo.enabled += if prompt.Enabled then 1 else 0
			local text = ("%s / %s"):format(prompt.ActionText, prompt.ObjectText)
			clawInfo.texts[text] = (clawInfo.texts[text] or 0) + 1
		else
			problem(root.Name .. " has no claw prompt")
		end
	end
	local pad = CollectionService:GetTagged(Config.Venue.ChallengePadTag)[1]
	local padInfo = { found = pad ~= nil }
	if pad then
		padInfo.path = pad:GetFullName()
		padInfo.ring = pad:FindFirstChild("RingInner") ~= nil
		if not padInfo.ring then
			problem("the challenge pad has no RingInner")
		end
	else
		problem("no " .. Config.Venue.ChallengePadTag .. " tag")
	end

	local regulars = RegularService.count()
	if regulars == 0 then
		problem("no regulars")
	end
	local folder = workspace:FindFirstChild("Regulars")
	return HttpService:JSONEncode({
		layout = { configured = Config.Venue.Layout, expectedVersion = expected, venueVersion = stored, venue = venue ~= nil },
		stations = { total = #stations, byType = byType, seatsByType = seatsByType, seats = seatsTotal, seatsRegistered = seatsOk, flagged = #flagged },
		tags = {
			[Config.Venue.StationTag] = #stations,
			[Config.Venue.WheelTag] = #CollectionService:GetTagged(Config.Venue.WheelTag),
			[Config.Venue.ClawTag] = #CollectionService:GetTagged(Config.Venue.ClawTag),
			[Config.Venue.ChallengePadTag] = #CollectionService:GetTagged(Config.Venue.ChallengePadTag),
		},
		wheel = wheelInfo,
		claws = clawInfo,
		pad = padInfo,
		regulars = { count = regulars, rigs = if folder then #folder:GetChildren() else 0, stats = RegularService.stats() },
		tournament = TournamentService.dev("state", nil),
		problems = problems,
		ok = #problems == 0,
	})
end

-- ("bumper"): the bumper rink as the service sees it, as one JSON string (the rehearsal's input). ("bumper", "drive", n) seats the
-- player in car n through the handler the bay's Drive prompt calls, so the interaction audit can fire every bay; it answers "true" or "false".
function commands.bumper(action: any?, index: any?, ...)
	if action == "bounce" then
		return HttpService:JSONEncode(BumperCarService.dev("bounce"))
	elseif action == "destroy" then
		return tostring(BumperCarService.dev("destroy", nil, index))
	end
	if action == "drive" then
		local player = pickPlayer(...)
		if not player then
			return "no player"
		end
		return tostring(BumperCarService.dev("drive", player, index))
	end
	return HttpService:JSONEncode(BumperCarService.audit())
end

-- ("hint"): the first-session hint as the server would aim it: the player's stage and the nearest free
-- solo cabinet by FirstSteps.pickTarget from where the player stands. What the client actually targets is the
-- FirstHintTarget attribute on the LocalPlayer (set in Studio only; read it in the Client datamodel, because
-- an attribute set on a client does not reach the server).
function commands.hint(...)
	local player = pickPlayer(...)
	local root = player and player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not player or not root then
		return HttpService:JSONEncode({ error = "no player or character" })
	end
	local profile = DataService.get(player)
	local onboarding = profile and profile.onboarding
	local stage = if profile
		then FirstSteps.stage({
			seen = if type(onboarding) == "table" and type(onboarding.seen) == "table" then onboarding.seen else nil,
			inventory = profile.inventory,
			offeredThisSession = false,
		})
		else nil
	local candidates = {}
	for _, model in CollectionService:GetTagged(Config.Venue.StationTag) do
		local gameType = model:GetAttribute("GameType")
		local seat = model:FindFirstChild("Seat1")
		if type(gameType) == "string" and seat and seat:IsA("BasePart") then
			local prompt = seat:FindFirstChild("SitPrompt")
			local p = seat.Position
			table.insert(candidates, { name = model.Name, gameType = gameType, x = p.X, y = p.Y, z = p.Z, free = prompt ~= nil and prompt.Enabled })
		end
	end
	local at = root.Position
	local target = FirstSteps.pickTarget(candidates, { x = at.X, y = at.Y, z = at.Z })
	return HttpService:JSONEncode({
		stage = stage,
		target = target and target.name,
		gameType = target and target.gameType,
		candidates = #candidates,
	})
end

-- ("uikit"): opens the arcade kit gallery on your client (every part, every state; client/UIKitGallery).
function commands.uikit(...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	player:SetAttribute("DevUIKit", os.clock())
	return "gallery opened"
end

-- ("quest", "state"): the quest board. Also "unlock" (game), "reset", "day" (shift the UTC day),
-- "match" (game, outcome) and "mog".
function commands.quest(action: string?, a: any?, b: any?, ...)
	return QuestService.dev(action or "state", pickPlayer(a, b, ...), if typeof(a) == "Instance" then nil else a, if typeof(b) == "Instance" then nil else b)
end

-- ("gift", "state"): the daily gift. Also "ready" (a counted match), "claim", "day" (shift the UTC day, shared with
-- the quest board), "step" (set the last stamp) and "reset".
function commands.gift(action: string?, a: any?, ...)
	local player = pickPlayer(a, ...)
	local result = GiftService.dev(action or "state", player, if typeof(a) == "Instance" then nil else a)
	if action == "day" then
		QuestService.dev("refresh", player) -- the shared day moved: the goals refill too
	end
	return result
end

-- ("pool", amount, dayOffset, games): sets the calling player's shared arcade pool (PayoutRules, R-0048) so a playtest can reach the
-- full-pool state (the Earned today card's Mastery button) and the half-rate taper. `amount` is tickets earned today, clamped to
-- 0..Config.Payouts.ArcadePool.Daily (default: the whole pool). `dayOffset` moves the record's UTC day (0 = today, -1 = yesterday:
-- the next payout starts a new day). `games` is a game key ("Snake": its full-rate share used up) or a table { Snake = 20 }; with
-- none the per-game counts are emptied. It writes the record only (never tickets or aura; the balance is untouched) and pushes the
-- profile so the client redraws the bar.
function DevCommands.poolRecord(amount: any, dayOffset: any, games: any, now: number): any
	local cfg = Config.Payouts.ArcadePool
	local used = {}
	if type(games) == "string" then
		used[games] = cfg.Share[games] -- an unknown key is dropped by cleanPool
	elseif type(games) == "table" then
		for game, n in games do
			used[game] = n
		end
	end
	local want = if type(amount) == "number" and amount == amount then amount else cfg.Daily
	local raw = {
		day = PayoutRules.utcDay(now) + (if type(dayOffset) == "number" and dayOffset == dayOffset then math.floor(dayOffset) else 0),
		earned = want,
		games = used,
	}
	local clean = PayoutRules.cleanPool(raw) -- whole numbers, inside [0, Daily], known games inside their share
	local sum = 0
	for _, n in clean.games do
		sum += n
	end
	clean.earned = math.clamp(math.max(clean.earned, sum), 0, cfg.Daily) -- a game cannot have used more than the pool earned
	return clean
end

function commands.pool(amount: any, dayOffset: any, games: any, ...)
	local player = pickPlayer(amount, dayOffset, games, ...)
	local p = player and DataService.get(player)
	if not player or not p then
		return "no player or profile"
	end
	p.arcadePool = DevCommands.poolRecord(amount, dayOffset, games, os.time())
	DataService.push(player)
	local rec = p.arcadePool
	return ("pool earned %d of %d, day %d%s"):format(
		rec.earned,
		Config.Payouts.ArcadePool.Daily,
		rec.day,
		if PayoutRules.utcDay(os.time()) == rec.day then " (today)" else " (not today)"
	)
end

function commands.seat(stationName: string, seatIndex: number?, ...)
	local player = pickPlayer(...)
	local station = findStation(stationName)
	if not player or not station then
		return "no player or no station named " .. tostring(stationName)
	end
	StationService.leave(player)
	return StationService.sitAt(station, seatIndex or 1, player)
end

-- ("botseat"): the empty seat of the board-game station the player sits at gets a scripted bot, through StationService's own match start (LB1).
function commands.botseat(...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	return StationService.seatBot(player)
end

function commands.stand(...)
	local player = pickPlayer(...)
	if player then
		StationService.leave(player)
		local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.Sit = false
		end
	end
	return "ok"
end

function commands.teleport(zoneName: string, ...)
	local player = pickPlayer(...)
	-- The live venue first, then the staged redesign (Workspace.VenueV2, before its cutover).
	local zone = nil
	for _, name in { "Venue", Config.Venue.StagedFolder } do
		local venue = workspace:FindFirstChild(name)
		zone = zone or (venue and venue:FindFirstChild(zoneName, true))
	end
	if not player or not player.Character or not zone then
		return "no player or no zone named " .. tostring(zoneName)
	end
	local cf: CFrame
	if zone:IsA("BasePart") then
		cf = zone.CFrame
	else
		local floor = zone:FindFirstChild("Floor", true)
		cf = if floor and floor:IsA("BasePart") then floor.CFrame else (zone :: any):GetPivot()
	end
	player.Character:PivotTo(CFrame.new(cf.Position + Vector3.new(0, 5, 0)))
	return "ok"
end

-- ("gate", "on" | "pose" | "off"): the visual release gate's capture mode (R-0055). "on" and "pose" put the player at one fixed place, still
-- and hidden, and freeze and hide every other rig (regulars, crowd) so two captures of one build match; "off" gives it all back.
-- Client side (toasts, idle spins) is scripts/studio/gate-mode.luau. Studio only (DevCommands.run refuses elsewhere).
local GATE_ZONE = "Lobby"
local GATE_ATTR = "GateOrigT"

local function gateHide(model: Instance, hide: boolean)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			if hide then
				if d:GetAttribute(GATE_ATTR) == nil then
					d:SetAttribute(GATE_ATTR, d.Transparency)
				end
				d.Transparency = 1
			else
				local orig = d:GetAttribute(GATE_ATTR)
				if orig ~= nil then
					d.Transparency = orig
					d:SetAttribute(GATE_ATTR, nil)
				end
			end
		elseif d:IsA("BillboardGui") then
			d.Enabled = not hide
		end
	end
end

local function gateFreeze(model: Model, freeze: boolean)
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	if humanoid then
		local animator = humanoid:FindFirstChildOfClass("Animator")
		if animator and freeze then
			for _, track in animator:GetPlayingAnimationTracks() do
				track:Stop(0)
			end
		end
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			if freeze then
				if d:GetAttribute("GateOrigA") == nil then
					d:SetAttribute("GateOrigA", d.Anchored)
				end
				d.Anchored = true
			else
				local orig = d:GetAttribute("GateOrigA")
				if orig ~= nil then
					d.Anchored = orig
					d:SetAttribute("GateOrigA", nil)
				end
			end
		end
	end
end

function commands.gate(action: string?, ...)
	local on = action ~= "off"
	local player = pickPlayer(...)
	if on and not player then
		return "no player"
	end
	local count = 0
	for _, d in workspace:GetDescendants() do
		if d:IsA("Humanoid") and d.Parent and d.Parent:IsA("Model") then
			local model = d.Parent :: Model
			local owner = Players:GetPlayerFromCharacter(model)
			if owner == nil or owner == player then
				if owner ~= nil and on then
					StationService.leave(owner)
					d.Sit = false
					local venue = workspace:FindFirstChild("Venue") or workspace:FindFirstChild(Config.Venue.StagedFolder)
					local zone = venue and venue:FindFirstChild(GATE_ZONE, true)
					-- stand on the lowest point at the middle of the zone's parts (a zone is a Folder; its Floor can be a Model)
					local mn, mx = nil, nil
					for _, p in if zone then zone:GetDescendants() else {} do
						if p:IsA("BasePart") then
							mn = if mn then mn:Min(p.Position) else p.Position
							mx = if mx then mx:Max(p.Position) else p.Position
						end
					end
					if mn and mx then
						gateFreeze(model, false)
						model:PivotTo(CFrame.new((mn.X + mx.X) / 2, mn.Y + 4, (mn.Z + mx.Z) / 2))
						local root = model:FindFirstChild("HumanoidRootPart")
						if root and root:IsA("BasePart") then
							root.AssemblyLinearVelocity = Vector3.zero
							root.AssemblyAngularVelocity = Vector3.zero
						end
					end
				end
				gateFreeze(model, on)
				gateHide(model, on)
				count += 1
			end
		end
	end
	game:GetService("ReplicatedStorage"):SetAttribute("GateMode", if on then true else nil)
	return ("gate %s: %d rigs"):format(if on then "on" else "off", count)
end

-- The shot states of the visual release gate (R-0058, docs/releases/README.md). Each one drives the real client screen to a state a
-- player sees often. Studio only, like every command.

-- ("results", "win"): the Results card of a won board match. The message is made up and nothing is granted, as with "wheelresult", so
-- every capture shows the same card.
function commands.results(...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	local tickets = Config.Payouts.Checkers.win
	Net.event("MatchResult"):FireClient(player, {
		title = "You win!",
		detail = "You beat Pixel Pete.",
		tickets = tickets,
		game = Config.GameNames.Checkers,
	})
	return "results: win, " .. tickets .. " tickets"
end

-- A Snake seed whose first fruit lies on the starting row, 3 to 5 steps ahead: with no turn the snake eats it, then has more than a
-- second before the wall. Returns the seed and the step of that fruit.
local SNAKE_POSE = { FirstStep = 3, LastStep = 5, Tries = 5000, Spread = 104729 } -- the seeds tried: Spread, 2 x Spread and on

local function snakeSeed(): (number?, number?)
	for i = 1, SNAKE_POSE.Tries do
		local seed = i * SNAKE_POSE.Spread
		local sim = SnakeSim.new(seed)
		while sim.step < SNAKE_POSE.LastStep do
			if SnakeSim.step(sim) then
				if sim.step >= SNAKE_POSE.FirstStep then
					return seed, sim.step
				end
				break
			end
		end
	end
	return nil, nil
end

-- ("snakepose", "Snake_1"): a real Snake match (the server replays it as always) that starts with that seed. The seed is set on the one
-- match this command starts; the game module gets its own constructor back at once.
function commands.snakepose(stationName: any, ...)
	local player = pickPlayer(stationName, ...)
	local station = findStation(if type(stationName) == "string" then stationName else "Snake_1")
	if not player or not station or station:GetAttribute("GameType") ~= "Snake" then
		return "no player or no Snake station named " .. tostring(stationName)
	end
	local seed, step = snakeSeed()
	if not seed then
		return "no seed with a fruit ahead"
	end
	local original = SnakeGame.new
	local used = false
	SnakeGame.new = function(ctx)
		SnakeGame.new = original
		used = true
		local match = original(ctx)
		match.seed = seed
		match.sim = SnakeSim.new(seed)
		return match
	end
	local ok, answer = pcall(StationService.sitAt, station, 1, player)
	SnakeGame.new = original
	if not ok or not used then
		return "snake pose did not start: " .. tostring(answer)
	end
	return ("snake pose: seed %d, first fruit at step %d"):format(seed, step :: number)
end

-- ("aurapose", "PixelPete"): an aura battle against a regular (a practice bot has no body to show). It answers when the first meter
-- sweeps; scripts/studio/gate-mode.luau "armclash", run before it, freezes the meter on the client. Gate mode hid every rig, and the
-- ring clone copies the regular's rig, so that rig is shown before the battle starts and hidden again once the clone stands in the
-- ring. The player is shown when the round opens (the "gate pose" teardown step hides them again).
local AURA_POSE_WAIT = 20 -- seconds: the intro camera and the first round open well inside this

function commands.aurapose(which: any, ...)
	local player = pickPlayer(which, ...)
	if not player then
		return "no player"
	end
	local who = if type(which) == "string" or type(which) == "number" then which else nil
	local def = Regulars.byName(who or 1)
	local source = def and RegularService.model(def.id)
	local gated = game:GetService("ReplicatedStorage"):GetAttribute("GateMode") == true
	if gated and source then
		gateHide(source, false)
	end
	local started = RegularService.devStart(player, who)
	local deadline = os.clock() + AURA_POSE_WAIT
	local shown = false
	local answer = nil
	while not answer do
		local match = MogService.matchOf(player)
		if not match then
			answer = "aura pose: no battle (" .. started .. ")"
		else
			if match.clash and match.clash.phase == "sweep" then
				if not shown then
					shown = true
					local sourceFights = false
					for _, part in match.parts do
						local character = part.character or (part.player and part.player.Character)
						if character then
							gateHide(character, false)
							sourceFights = sourceFights or character == source
						end
					end
					if gated and source and not sourceFights then
						gateHide(source, true)
					end
				end
				if os.clock() >= match.sweepAt then
					answer = "aura pose: the meter sweeps (" .. started .. ")"
				end
			end
			if not answer and os.clock() >= deadline then
				answer = "aura pose: the meter did not sweep in time (" .. started .. ")"
			end
		end
		if not answer then
			task.wait(0.1)
		end
	end
	if gated and source and not shown then
		gateHide(source, true)
	end
	return answer
end

function commands.state(...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	return ("%s: store=%s tickets=%s inGame=%s seat=%s"):format(
		player.Name,
		DataService.activeStoreName(),
		tostring(player:GetAttribute("Tickets")),
		tostring(player:GetAttribute("InGame")),
		if seat then seat:GetFullName() else "none"
	)
end

function commands.profile(...)
	local player = pickPlayer(...)
	local p = player and DataService.get(player)
	if not player or not p then
		return "no player or profile"
	end
	return HttpService:JSONEncode({
		session = DataService.sessionId(player),
		canSave = DataService.canSave(player),
		temporary = DataService.isTemporary(player),
		profile = p,
	})
end

function commands.resetProfile(...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	return DataService.resetProfile(player)
end

function commands.restricted(on: boolean?, ...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	ShopService.setRestricted(player, on ~= false)
	return "restricted=" .. tostring(on ~= false)
end

function commands.clearInventory(...)
	local player = pickPlayer(...)
	local p = player and DataService.get(player)
	if not player or not p then
		return "no player or profile"
	end
	table.clear(p.inventory)
	table.clear(p.equipped)
	DataService.push(player)
	return "cleared"
end

function commands.forceRarity(rarity: string, ...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	WheelService.forceRarity(player, rarity)
	return "next spin: " .. tostring(rarity)
end

function commands.cosmetics()
	return table.concat(CosmeticAssets.report(Catalog.Items), "\n")
end

-- ("petmilestone", "state"): the Pet Book goals (R-0084). "own", n: the player owns exactly the first n listed pets (Catalog order;
-- the worn pet stays owned). "claim", id: the real claim (no rate limit). "reset": no goal claimed. Saved to the test store.
function commands.petmilestone(action: string?, a: any?, ...)
	local player = pickPlayer(...) -- `a` is the pet count or the goal id, never the player
	local p = player and DataService.get(player)
	if not player or not p then
		return "no player or profile"
	end
	if action == "own" then
		local n = if type(a) == "number" then math.floor(a) else 10
		local worn = p.equipped.Pet
		for _, item in PetBook.pets(Catalog.Items) do
			p.inventory[item.id] = nil
		end
		for i, item in PetBook.pets(Catalog.Items) do
			if i <= n then
				p.inventory[item.id] = true
			end
		end
		if type(worn) == "string" and Catalog.get(worn) then
			p.inventory[worn] = true
		end
		DataService.push(player)
	elseif action == "claim" then
		local tickets, why = PetMilestoneService.claim(player, a)
		return if tickets then ("paid %d"):format(tickets) else "refused " .. tostring(why)
	elseif action == "reset" then
		p.petBookClaimed = {}
		DataService.push(player)
	end
	local owned = PetMilestones.owned(Catalog.Items, p.inventory)
	local parts = {}
	for _, s in PetMilestones.state(owned, p.petBookClaimed) do
		table.insert(parts, s.id .. "=" .. s.status)
	end
	return ("owned %d: %s"):format(owned, table.concat(parts, " "))
end

function commands.grant(itemId: string, ...)
	local player = pickPlayer(...)
	local p = player and DataService.get(player)
	if not player or not p then
		return "no player or profile"
	end
	if not Catalog.get(itemId) then
		return "no catalog item " .. tostring(itemId)
	end
	p.inventory[itemId] = true
	DataService.push(player)
	return "granted " .. itemId
end

function commands.events()
	return HttpService:JSONEncode(Analytics.recent())
end

-- Live telemetry P2: the client reports the server dropped (by reason) and accepted (by kind) since the server started.
function commands.telemetry()
	return HttpService:JSONEncode({ drops = Telemetry.drops(), accepted = Telemetry.acceptedCounts() })
end

function commands.receipt(productKey: string, purchaseId: any, ...)
	local player = pickPlayer(purchaseId, ...)
	if not player then
		return "no player"
	end
	if type(purchaseId) ~= "string" then
		purchaseId = nil
	end
	return ShopService.testReceipt(player, productKey, purchaseId or ("test-" .. os.time()))
end

-- ("botstate"): one JSON line of what the playtest rig's detectors read (tests/adapters/rig_bot.luau, R-0054): seat, InGame, health,
-- walk speed, tickets and position. Read-only; like every command it is refused outside Studio.
function commands.botstate(...)
	local player = pickPlayer(...)
	if not player then
		return "no player"
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local seat = humanoid and humanoid.SeatPart
	local profile = DataService.get(player)
	return HttpService:JSONEncode({
		player = player.Name,
		tickets = profile and profile.tickets,
		inGame = player:GetAttribute("InGame") == true,
		seated = seat ~= nil,
		seat = if seat then seat:GetFullName() else nil,
		health = humanoid and humanoid.Health,
		walkSpeed = humanoid and humanoid.WalkSpeed,
		platformStand = humanoid ~= nil and humanoid.PlatformStand,
		pos = if root then { math.floor(root.Position.X + 0.5), math.floor(root.Position.Y + 0.5), math.floor(root.Position.Z + 0.5) } else nil,
	})
end

-- Runs one command. Studio only: outside Studio every command is refused (and start() makes no hook), so a live server has no way in.
function DevCommands.run(command: string, ...)
	if not RunService:IsStudio() then
		return "dev commands run in Studio only"
	end
	local fn = commands[command]
	if not fn then
		return "unknown command " .. tostring(command)
	end
	return fn(...)
end

function DevCommands.start()
	if not RunService:IsStudio() then
		return
	end
	local hook = Instance.new("BindableFunction")
	hook.Name = "DevCommands"
	hook.OnInvoke = DevCommands.run
	hook.Parent = game:GetService("ServerStorage")
	if game:GetService("ReplicatedStorage"):GetAttribute("PreviewRedesign") == true and Config.Venue.Layout == "redesign" then
		task.spawn(function()
			local waited = 0
			while waited < 60 do -- the first player and their profile
				local p = Players:GetPlayers()[1]
				if p and p.Character and p.Character:FindFirstChild("HumanoidRootPart") and p:GetAttribute("Tickets") ~= nil then
					break
				end
				task.wait(0.5)
				waited += 0.5
			end
			commands.preview()
		end)
	end
end

return DevCommands
