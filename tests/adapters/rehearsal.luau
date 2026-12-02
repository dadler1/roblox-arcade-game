--!nonstrict
-- This game's L3 rehearsal: the sequence the kit's rehearsal_core runs, one phase per execute_luau call
-- (see .claude/skills/studio-rehearsal/SKILL.md for the order and the exact lines). It replaces the
-- hand-driven cutover rehearsal of 2026-11-02 (vr-rehearsal-report.md).
--
-- Order:  four stretches, each prepare (Edit) -> start play -> boot (Server) -> its phases -> server_console, client_console -> stop play
--         -> restore, finish (Edit); the plan, with the phases of each, is Adapter.stretches below (world and stations; living venue
--         and regulars; casual mog; tournament). One stretch is one Studio lock of at most 5 minutes.
--
-- Loaded by the bootstrap with loadstring and served by tools/rbxtest/python/report-receiver.py, so it is
-- one self-contained file. It never requires a game module: it talks to the running game through the
-- DevCommands BindableFunction (server) and through plain instance reads (client), because requiring
-- Shared.Net from the plugin context re-creates the Remotes and hangs every later remote call.
--
-- What is simulated, and what is not:
--  * The baseline is the post-cutover place (since 2026-11-03): Config.Venue.Layout "redesign", Workspace.Venue at
--    LayoutVersion 2, no VenueV2, ServerStorage.Venue_Retired present. prepare refuses any other place (Adapter.classifyBaseline),
--    boot does not run the cutover again, and nothing is patched, so restore only compares the place with the snapshot.
--  * The tournament is real except that the player's own picks are made by the server through
--    MogService.devPick (the handler a client's pick reaches); regulars play their own picks.
--  * Nobody clicks: the wheel is spun through the same remote the client uses, seats through StationService.

local Adapter = { phases = {} }
local P = Adapter.phases

-- Expectations that are not in contract.json -------------------------------------------------------------
local EXPECT = {
	regulars = 24, -- Shared.Regulars.List (6 named) plus Shared.Regulars.Extras (18) in the redesigned venue
	regularsNamed = 6,
	regularParts = 480, -- AisleWalkPlan.Tuning.PartBudget: BaseParts in Workspace.Regulars
	regularWalking = 8, -- AisleWalkPlan.Tuning.MaxWalking
	regularAnimated = 16, -- AisleWalkPlan.Tuning.MaxAnimated
	regularSamples = 20, -- one a second
	pressWalkers = 6, -- walkers E is pressed on (regulars_press); about 8 s each
	regularGames = { "Snake", "RunEscape", "SnackDrop", "BrickBuddies" },
	wheelPrompt = "Play / Prize Claws", -- the hero claw's prompt, and every claw cabinet's (R-0074)
	clawCabinets = 6,
	firstHintType = "Snake", -- the nearest free solo cabinet from the spawn
	wheelIds = { "Basic", "Epic", "SuperEpic" },
	soloTypes = { Snake = true, SnackDrop = true, BasketToss = true, RunEscape = true, FizzFloat = true, MoleMallet = true },
	-- The zone grade (Daniel, 2026-11-02: the Prize Hall is dimmed to match the arcade). Before it, the hall was bright
	-- (brightness 2.0, ambient 130/120/130, the venue's own) against the loop's 1.3 and (62, 52, 92). Now both are the
	-- dark look; the hall is the same brightness within a tolerance and a touch warmer (more red against blue).
	loopBrightnessMax = 1.5, -- the arcade loop and the Prize Hall: the dark look (Config.ArcadeLook.Brightness = 1.3, the hall's 1.4)
	hallBrightnessTolerance = 0.2, -- the hall's brightness is within this of the loop's
	hallWarmerBy = 0.08, -- (red - blue) of the hall's ambient exceeds the loop's by at least this (0 to 1 scale; configured 0.14)
	hallAmbientMaxLuminance = 0.3, -- and the hall's ambient is dark (the venue's own is about 0.5)
	beatToleranceMs = 25, -- every cutscene beat starts this close to its plan (the spread between clients must stay under 200 ms; the reveal lead gives the first beat of a read the same headroom as the others)
	beatSteadyMs = 25, -- the beats counted as late in the report line
	beatsMin = 5,
	beatWaitSeconds = 45, -- one mog_beats call waits at most this long (the call tool gives up near 60 s and then files nothing)
	beatFinal = { winner = true, ["end"] = true, exit = true }, -- the last beat of a battle: the winner moment (the Final panel then waits for Done, so no "end" beat follows)
	registerSeconds = 40,
	tournamentSeconds = 50, -- one tournament_wait call (under the call tool's 60 s; "call again" continues the same wait)
	perfSeconds = 3,
}

-- The phase plan ------------------------------------------------------------------------------------------------------
-- The rehearsal is run as four stretches, each one a Studio lock of at most 5 minutes (docs/studio-gotchas.md): each is its own
-- prepare .. restore with its own playtest. A step is a phase id, or "@start_play" / "@stop_play" for the play tool. `signature`
-- is the first phase after boot that a stretch files: finish reads which stretch a run was from it and files a FAIL row for every
-- phase of that stretch that left no part (a call that timed out). The seconds are the worst times in reports/ (phases) plus
-- CALL_SECONDS of tool round trip per step; the first verifier run replaces them with its own clock.
Adapter.stretchLimitSeconds = 300
Adapter.stretchMarginSeconds = 45
Adapter.callSeconds = 8
Adapter.phaseSeconds = {
	["@start_play"] = 15,
	["@stop_play"] = 8,
	prepare = 5, -- compares every script with the repo and snapshots the place: unmeasured, booked generously
	boot = 5,
	client_attach = 1,
	world = 48, -- 48.3 s in the last run (docs/reviews/1118-rerun-verify/rehearsal.txt)
	client_world = 30, -- 27.3 s last run, 27 s typical (one run took 67 s)
	stations = 26, -- 25.9 s last run
	living = 62,
	regulars_press = 50,
	mog_start = 1,
	aura_checks = 1,
	mog_beats = 45,
	aura_return = 42,
	tournament_start = 25,
	tournament_wait = 50, -- the first call; a second call is booked at repeatSeconds
	server_console = 1,
	client_console = 1,
	restore = 1,
	finish = 1,
}
-- A phase listed twice in a stretch is a "call it again": the second call is booked at this, not at the full bound (a tournament takes
-- 25 to 55 s in all, so the first call's 50 s leaves a few seconds).
Adapter.repeatSeconds = { tournament_wait = 25 }
-- The steps every stretch has: they do not say which stretch a run was. A stretch is recognised by its own phases.
local COMMON = { prepare = true, boot = true, client_attach = true, server_console = true, client_console = true, restore = true, finish = true }
Adapter.stretches = {
	{
		id = "world",
		title = "world and stations",
		signature = "world",
		steps = {
			"prepare",
			"@start_play",
			"boot",
			"client_attach",
			"world",
			"client_world",
			"stations",
			"server_console",
			"client_console",
			"@stop_play",
			"restore",
			"finish",
		},
	},
	{
		id = "living",
		title = "living venue and regulars",
		signature = "living",
		steps = {
			"prepare",
			"@start_play",
			"boot",
			"client_attach",
			"living",
			"regulars_press",
			"server_console",
			"client_console",
			"@stop_play",
			"restore",
			"finish",
		},
	},
	{
		id = "mog",
		title = "casual mog",
		signature = "mog_start",
		steps = {
			"prepare",
			"@start_play",
			"boot",
			"client_attach",
			"mog_start",
			"aura_checks",
			"mog_beats",
			"aura_return",
			"server_console",
			"client_console",
			"@stop_play",
			"restore",
			"finish",
		},
	},
	{
		id = "tournament",
		title = "tournament",
		signature = "tournament_start",
		steps = {
			"prepare",
			"@start_play",
			"boot",
			"client_attach",
			"tournament_start",
			"tournament_wait",
			"tournament_wait",
			"server_console",
			"client_console",
			"@stop_play",
			"restore",
			"finish",
		},
	},
}
-- The row to file when a phase left no part: the phase's headline row where it has one, else "<phase>/missing".
Adapter.primaryRow = {
	regulars_press = "regulars_press",
	mog_start = "mog_start",
	mog_beats = "mog_beats",
	aura_return = "mog_return",
	tournament_wait = "tournament_champion",
	server_console = "console_server",
	client_console = "console_client",
}

-- Estimated wall seconds of a stretch from the table above.
function Adapter.estimateSeconds(stretch: any): number
	local total, seen = 0, {}
	for _, step in stretch.steps do
		local seconds = Adapter.phaseSeconds[step] or 30
		if seen[step] then
			seconds = Adapter.repeatSeconds[step] or seconds
		end
		seen[step] = true
		total += seconds + Adapter.callSeconds
	end
	return total
end

-- The phases only this stretch has (a stretch's own phases: the ones that say what the run was).
function Adapter.ownPhases(stretch: any): { string }
	local out = {}
	for _, step in stretch.steps do
		if string.sub(step, 1, 1) ~= "@" and not COMMON[step] and not table.find(out, step) then
			table.insert(out, step)
		end
	end
	return out
end

-- The stretches a run belongs to: those of which it filed ANY own phase (so a signature call that timed out does not hide the
-- stretch). A full old-style run matches all of them.
function Adapter.stretchesFiled(filed: { string }): { any }
	local set = {}
	for _, id in filed do
		set[id] = true
	end
	local out = {}
	for _, stretch in Adapter.stretches do
		for _, phase in Adapter.ownPhases(stretch) do
			if set[phase] then
				table.insert(out, stretch)
				break
			end
		end
	end
	return out
end

-- FAIL rows { id, ok = false, detail } for every phase of the run's stretch that filed no part. A phase that raised still
-- filed its `<phase>/error` row, so it counts as filed; so does a phase whose call is asked again (the latest part wins).
-- A run in which no phase of any stretch filed (every call after boot timed out, or it is not one of the stretches) is one FAIL
-- row `finish/stretch_unknown`: never a note only.
function Adapter.missingRows(filed: { string }): { any }
	local set = {}
	for _, id in filed do
		set[id] = true
	end
	local rows, seen = {}, {}
	local stretches = Adapter.stretchesFiled(filed)
	if #stretches == 0 then
		return {
			{
				id = "finish/stretch_unknown",
				ok = false,
				detail = ("no phase of any stretch filed a part (only: %s): every call after boot timed out or was never made, or the report was not posted; the stretch cannot be told, run it again"):format(
					if #filed > 0 then table.concat(filed, ", ") else "nothing"
				),
				numbers = {},
			},
		}
	end
	for _, stretch in stretches do
		for _, step in stretch.steps do
			if string.sub(step, 1, 1) ~= "@" and step ~= "finish" and not set[step] and not seen[step] then
				seen[step] = true
				table.insert(rows, {
					id = Adapter.primaryRow[step] or (step .. "/missing"),
					ok = false,
					detail = ("phase %s of the %s stretch filed no part: its call timed out, was never made, or the report was not posted (rows copied by hand?): run it again"):format(
						step,
						stretch.id
					),
					numbers = {},
				})
			end
		end
	end
	return rows
end

-- The client console is audited from the moment it is attached. When client_console itself had to attach it (no client phase ran
-- before it, so client_attach was skipped), the window is empty and a pass would mean nothing: that is a FAIL row.
function Adapter.consoleWindowRow(attachedBy: string?): any?
	if attachedBy == "client_console" then
		return {
			id = "console_client",
			ok = false,
			detail = "the client console was first attached by client_console itself, so it audited an empty window: run client_attach right after boot, before the stretch's other phases",
			numbers = {},
		}
	end
	return nil
end

-- The mog_beats row from the client's [MogCutscene] lines. `beats` is a list of captures { name, at, planned, offsetMs } (strings)
-- in log order; `waited` is the seconds the call waited. A battle that has not reached its last beat, or that logged nothing, is a
-- FAIL with the reason (never no row).
function Adapter.lastBeatRun(beats: { { string } }): { { string } }
	-- a cutscene's planned times only grow: when one drops, a new battle began (a rematch, an earlier mog)
	local first, previous = 1, -math.huge
	for i, b in beats do
		local planned = tonumber(b[3]) or previous
		if planned < previous then
			first = i
		end
		previous = planned
	end
	return table.move(beats, first, #beats, 1, {})
end

function Adapter.beatsVerdict(beats: { { string } }, waited: number): (boolean, string, { [string]: number })
	local run = Adapter.lastBeatRun(beats)
	local names, worst, late, steadyWorst = {}, 0, {}, 0
	for _, b in run do
		local ms = tonumber(b[4]) or 0
		worst = math.max(worst, math.abs(ms))
		if math.abs(ms) > EXPECT.beatSteadyMs then
			table.insert(late, ("%s %+d"):format(b[1], ms))
		else
			steadyWorst = math.max(steadyWorst, math.abs(ms))
		end
		table.insert(names, b[1])
	end
	local last = run[#run] and run[#run][1]
	local numbers = { beats = #run, worstMs = worst, steadyWorstMs = steadyWorst, overSteady = #late }
	if #run == 0 then
		numbers.pending = 1
		return false,
			("no [MogCutscene] beat line on the client in %d s: the battle sent no cutscene here, or the client log does not hold its lines (the beats are only printed in Studio)"):format(
				math.floor(waited)
			),
			numbers
	elseif not EXPECT.beatFinal[last] then
		numbers.pending = 1
		return false,
			("cutscene still running after %d s: %d beats so far (last '%s'), the final beat 'winner' not reached; this call stops at %d s because the call tool times out near 60 s: call mog_beats again (the latest row counts)"):format(
				math.floor(waited),
				#run,
				tostring(last),
				EXPECT.beatWaitSeconds
			),
			numbers
	end
	local ok = #run >= EXPECT.beatsMin and worst <= EXPECT.beatToleranceMs
	return ok,
		("%d beats (%s), worst offset %d ms, %d over %d ms%s"):format(
			#run,
			table.concat(names, " "),
			worst,
			#late,
			EXPECT.beatSteadyMs,
			if #late > 0 then ": " .. table.concat(late, ", ") else ""
		),
		numbers
end

local function service(name: string): any
	return game:GetService(name)
end

-- "a=1 b=2" for a table of counts, in key order.
local function counts(t: any): string
	local out = {}
	for k, v in t do
		table.insert(out, k .. "=" .. tostring(v))
	end
	table.sort(out)
	return table.concat(out, " ")
end

-- R-0066: with Config.AuraBattles.Live off (launch) aura battles and the tournament are hidden. The battle and tournament phases
-- file their rows as passed with "skipped (R-0066)" and do nothing else, so a launch build shows no false failure.
local function battlesHidden(): boolean
	return require(service("ReplicatedStorage").Shared.Config).AuraBattles.Live ~= true
end

-- R-0068, R-0075: the stadium follows the battle switch; the ball pit has its own (Config.BallPit.Enabled). Rows about either one
-- file as passed with "skipped (R-0068)" or "skipped (R-0075)".
local function ballPitHidden(): boolean
	return require(service("ReplicatedStorage").Shared.Config).BallPit.Enabled ~= true
end

-- The contract with the stadium's paths and tag left out, when the stadium is off (a copy; the file stays as it is).
local function contractWithoutArena(contract: any, layoutKey: string): any
	if not battlesHidden() then
		return contract
	end
	local copy = table.clone(contract)
	copy.layouts = table.clone(contract.layouts)
	local layout = table.clone(copy.layouts[layoutKey])
	local paths = {}
	for _, path in layout.paths do
		if not string.find(path, "^Arcade/MogArena") then
			table.insert(paths, path)
		end
	end
	layout.paths = paths
	layout.tags = table.clone(layout.tags)
	layout.tags.MogChallengePad = nil
	copy.layouts[layoutKey] = layout
	return copy
end

-- The budgets with the rows rooted in the stadium left out, when the stadium is off (card 501): the root is not in the venue,
-- so those rows cannot be measured. A copy; the file keeps them for the day the battle switch goes back on.
function Adapter.budgetsWithoutArena(spec: any, hidden: boolean): any
	if not hidden then
		return spec
	end
	local copy = table.clone(spec)
	local rows = {}
	for _, row in spec.budgets do
		if not string.find(row.path, "^Arcade/MogArena") then
			table.insert(rows, row)
		end
	end
	copy.budgets = rows
	return copy
end

local function skipBattleRows(ctx, ids: { string }): boolean
	if not battlesHidden() then
		return false
	end
	for _, id in ids do
		ctx.check(id, true, "skipped (R-0066)")
	end
	return true
end

local function decode(ctx, text: any): any
	local ok, value = pcall(ctx.json.decode, tostring(text))
	return if ok then value else nil
end

-- The hook the game's own scripts offer (a BindableFunction): the only way into server modules.
local function devHook(ctx): any
	local hook = service("ServerStorage"):FindFirstChild("DevCommands")
	assert(hook, "no ServerStorage.DevCommands: is this a playtest of the game, and is the Server datamodel selected?")
	return function(...)
		return hook:Invoke(...)
	end
end

-- Console capture: the log so far, then every new line, kept in rt.state across phases.
local function console(ctx): any
	local state = ctx.state
	if not state.console then
		local Console = ctx.use("console")
		local logService = service("LogService")
		local entries = Console.snapshot(logService)
		state.console = { entries = entries, connection = Console.attach(logService, entries), attachedBy = ctx.phase }
		if ctx.datamodel == "Client" then
			print("[rbxtest] marker cutover") -- the console audit's boundary: lines before it are the boot's (the server prints its own in boot)
		end
	end
	return state.console
end

local function firstPlayer(): Player?
	return service("Players"):GetPlayers()[1]
end

local function rootOf(player: Player?): BasePart?
	local character = player and player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

-- Edit ----------------------------------------------------------------------------------------------------------

local function scriptHashes(): { [string]: string }
	local out = {}
	local function hash(src: string): string
		src = src:gsub("\r\n", "\n")
		local h = 0
		for i = 1, #src do
			h = (h * 31 + string.byte(src, i)) % 2147483629
		end
		return h .. ":" .. #src
	end
	local function walk(inst: Instance, path: string)
		for _, child in inst:GetChildren() do
			if child:IsA("LuaSourceContainer") then
				out[path .. "/" .. child.Name] = hash(child.Source)
			end
			if #child:GetChildren() > 0 then
				walk(child, path .. "/" .. child.Name)
			end
		end
	end
	walk(game.ReplicatedStorage.Shared, "shared")
	walk(game.ServerScriptService.Server, "server")
	walk(game.StarterPlayer.StarterPlayerScripts.Client, "client")
	return out
end

local function fingerprint(root: Instance?): string
	if not root then
		return "absent"
	end
	local names = {}
	for _, d in root:GetDescendants() do
		table.insert(names, d:GetFullName() .. ":" .. d.ClassName)
	end
	table.sort(names)
	local h = 0
	for _, line in names do
		for i = 1, #line do
			h = (h * 31 + string.byte(line, i)) % 2147483629
		end
	end
	return ("%d:%d"):format(#names, h)
end

local function childNames(inst: Instance): string
	local names = {}
	for _, c in inst:GetChildren() do
		table.insert(names, c.Name)
	end
	table.sort(names)
	return table.concat(names, ",")
end

-- Everything the Edit place must look like again at the end.
local function editSnapshot(): any
	local config = game.ReplicatedStorage.Shared.Config
	return {
		workspace = childNames(workspace),
		serverStorage = childNames(service("ServerStorage")),
		replicated = childNames(game.ReplicatedStorage),
		venue = fingerprint(workspace:FindFirstChild("Venue")),
		staged = fingerprint(workspace:FindFirstChild("VenueV2")),
		retired = fingerprint(service("ServerStorage"):FindFirstChild("Venue_Retired")),
		layout = config.Source:match('Layout = "(%w+)"'),
	}
end

-- The baseline (decided here, in plain Luau, so tests/specs/adapters.spec.luau can test it without Studio).
-- Since the VR9 cutover (2026-11-03) the saved place is already the redesigned venue: Workspace.Venue is
-- LayoutVersion 2, Workspace.VenueV2 is gone, ServerStorage.Venue_Retired holds the old venue and
-- Config.Venue.Layout reads "redesign". That is the only state the rehearsal runs on; the cutover step of
-- `boot` is skipped when the world is already past it, and nothing in Config is patched or put back.
local BASELINE_LAYOUT = "redesign"

-- snap is editSnapshot(): fingerprints ("absent" or "<count>:<hash>") and the layout word in Config.
function Adapter.classifyBaseline(snap: any): { ok: boolean, mode: string, detail: string }
	local detail = ("live Venue %s, staged VenueV2 %s, Venue_Retired %s, Config layout %s"):format(
		tostring(snap.venue),
		tostring(snap.staged),
		tostring(snap.retired),
		tostring(snap.layout)
	)
	local post = snap.venue ~= "absent" and snap.staged == "absent" and snap.retired ~= "absent" and snap.layout == BASELINE_LAYOUT
	if post then
		return { ok = true, mode = "post-cutover", detail = detail .. " (past the cutover: the baseline)" }
	end
	local pre = snap.staged ~= "absent" or snap.layout == "current"
	return {
		ok = false,
		mode = if pre then "pre-cutover" else "unknown",
		detail = detail
			.. "; the rehearsal expects the post-cutover place (live Venue, no staged VenueV2, Venue_Retired present, Layout "
			.. BASELINE_LAYOUT
			.. ")"
			.. (if pre then ": this place is before the cutover" else ""),
	}
end

-- R-0026 (remove-west-wing-annex, W2): the three rows that prove the west wing is closed up. Pure decisions, so Lune tests them.
-- The probes lie west of the annex wall (x -128): the sealed lounge, the Jam Rooms. None may be reachable from the spawn.
Adapter.sealedProbes = {
	{ name = "lounge@-170,-28", x = -170, y = 3, z = -28 },
	{ name = "loungeWest@-222,-28", x = -222, y = 3, z = -28 },
	{ name = "jam@-195,-140", x = -195, y = 3, z = -140 },
}
-- Plate text that must be gone from the saved venue (AC7; the Sky door's plate itself is bumper-cars P3, until then its panel has none).
Adapter.oldNames = { "SHOW LOUNGE", "JAM ROOMS", "SKY CLIMB" }
-- The Sky door's panel (AC14): the lounge's Sky wall opening is 16 wide at x -95, z -90, 14 high (Config.Venue.Heights.Door).
Adapter.skyPanel = { name = "SkyDoorPanel", x = -95, z = -90, width = 16, height = 14, tolerance = 1 }

-- The texts (plate and sign labels) that read an old room name, case and spacing ignored.
function Adapter.oldNameHits(texts: { string }): { string }
	local out = {}
	for _, text in texts do
		local flat = string.upper((string.gsub(text, "%s+", " ")))
		for _, name in Adapter.oldNames do
			if string.find(flat, name, 1, true) then
				table.insert(out, text)
				break
			end
		end
	end
	return out
end

-- What is wrong with the Sky door's panel. `info` is { found, collide, x, z, width, height, guis } read from the part (nil when absent).
function Adapter.skyPanelProblems(info: any): { string }
	local want = Adapter.skyPanel
	if not info or not info.found then
		return { "no " .. want.name }
	end
	local out = {}
	if not info.collide then
		table.insert(out, "it does not collide, so it does not close the door")
	end
	if math.abs(info.x - want.x) > want.tolerance or math.abs(info.z - want.z) > want.tolerance then
		table.insert(out, ("it stands at (%g, %g), not on the opening (%g, %g)"):format(info.x, info.z, want.x, want.z))
	end
	if info.width < want.width then
		table.insert(out, ("it is %g wide, the opening is %g"):format(info.width, want.width))
	end
	if info.height < want.height then
		table.insert(out, ("it is %g high, the opening is %g"):format(info.height, want.height))
	end
	if (info.guis or 0) > 0 then
		table.insert(out, ("it carries %d plates or GUIs (it has none until the rink)"):format(info.guis))
	end
	return out
end

-- What is wrong with the Sky door now that the bumper rink is behind it (bumper-cars P3). `info` is { panel, attribute }: whether a
-- SkyDoorPanel still stands in the venue and the venue's SkyDoorOpen attribute.
function Adapter.skyDoorProblems(info: any): { string }
	if not info then
		return { "no venue to read" }
	end
	local out = {}
	if info.panel then
		table.insert(out, "a SkyDoorPanel still closes the Sky door")
	end
	if info.attribute ~= true then
		table.insert(out, "the venue's SkyDoorOpen attribute is not true, so a rebuild would put the panel back")
	end
	return out
end

-- What is wrong with the head-on test (BumperCarService.dev "bounce"): the reading is { speed, contactAt, reversedAt, maxSpeed, upA, upB, noContact? } or { error }.
-- upA and upB are the Seat's UpVector.Y (the puck is an upright cylinder on its side, so its own UpVector is horizontal and always reads about 0).
-- AC4: both cars reverse within 0.2 s of contact (0.1 s of sampling slack), stay upright (UpVector.Y at least 0.9) and none passes MaxBumpSpeed.
function Adapter.bounceProblems(reading: any, maxBumpSpeed: number): { string }
	if type(reading) ~= "table" then
		return { "no reading from DevCommands bumper bounce" }
	end
	if reading.error then
		return { tostring(reading.error) }
	end
	local out = {}
	if not reading.reversedAt then
		table.insert(
			out,
			("the two cars never reversed along x within 1 s (last x velocities %.1f and %.1f; moved %.1f and %.1f studs toward each other%s)%s"):format(
				reading.endA or 0,
				reading.endB or 0,
				reading.movedA or 0,
				reading.movedB or 0,
				if reading.relaunched then ", launch repeated " .. tostring(reading.relaunched) .. "x" else "",
				if reading.noContact then "; no contact: " .. tostring(reading.noContact) else ""
			)
		)
	elseif reading.reversedAt > reading.contactAt + 0.2 + 0.1 then
		table.insert(out, ("they reversed %.2f s after contact, not within 0.2 s"):format(reading.reversedAt - reading.contactAt))
	end
	if reading.upA < 0.9 or reading.upB < 0.9 then
		table.insert(out, ("a car tipped (UpVector.Y %.2f and %.2f, at least 0.9 wanted)"):format(reading.upA, reading.upB))
	end
	if reading.maxSpeed > maxBumpSpeed then
		table.insert(out, ("a car reached %.1f studs/s, over MaxBumpSpeed %g"):format(reading.maxSpeed, maxBumpSpeed))
	end
	return out
end

-- Splits the contract's extra walk targets into the ones the audit must reach and the ones that must be shut for now
-- (`expectClosed`, a reason; none today: the Back Hall was one until bumper-cars P3 opened the Sky door).
function Adapter.splitTargets(list: { any }): ({ any }, { any })
	local open, closed = {}, {}
	for _, w in list do
		table.insert(if w.expectClosed then closed else open, w)
	end
	return open, closed
end

-- Temp instances an abandoned run or a build left behind. Venue_Retired is no leftover: it is part of the baseline.
local LEFTOVER_STORAGE = { "VenueV2Temp", "KitTemp", "RegularService2" }
local LEFTOVER_WORKSPACE = { "VenueV2Temp", "KitTemp", "Regulars" }

function Adapter.leftovers(storageNames: { string }, workspaceNames: { string }): { string }
	local out = {}
	local function scan(where: string, names: { string }, bad: { string })
		for _, name in bad do
			if table.find(names, name) then
				table.insert(out, where .. "." .. name)
			end
		end
	end
	scan("ServerStorage", storageNames, LEFTOVER_STORAGE)
	scan("Workspace", workspaceNames, LEFTOVER_WORKSPACE)
	return out
end

-- Keys of the Edit snapshot that differ between prepare and restore.
function Adapter.differences(base: any, snap: any): { string }
	local differs = {}
	for key, value in base do
		if snap[key] ~= value then
			table.insert(differs, key)
		end
	end
	table.sort(differs)
	return differs
end

-- The saved hall against the repo's plan (row `hall_redressed`). The place file holds the Prize Hall, not git, so a hall built by older
-- code can sit in the saved place while the repo moved on. The old rehearsal rebuilt the hall from current code (redress) and so
-- caught it; the post-cutover rehearsal no longer rebuilds anything. It now compares: every part of Shared/PrizeHallPlan (name,
-- centre, size) must stand in the saved hall. This costs one pass over about 300 parts, with no rebuild and no cutover.
local HALL_TOLERANCE = 0.05 -- studs: the place file keeps float32

-- The size a plan part has once PrizeHallDress.buildPart made it (a cylinder's axis is its X, so its size is turned).
local function hallSize(p: any): (number, number, number)
	if p.shape == "ball" then
		return p.sx, p.sx, p.sx
	elseif p.shape == "cyl" then
		return p.sy, p.sx, p.sx
	elseif p.shape == "cylx" then
		return p.sx, p.sy, p.sy
	elseif p.shape == "cylz" then
		return p.sz, p.sx, p.sx
	end
	return p.sx, p.sy, p.sz
end

-- `plan` is PrizeHallPlan.build(layout); `off` is the venue's OffsetX (0 once live). Returns { name, x, y, z, a, b, c } for each part.
function Adapter.hallExpected(plan: any, off: number): { any }
	local out = {}
	for _, p in plan.parts do
		local a, b, c = hallSize(p)
		table.insert(out, { name = p.name, x = p.x + off, y = p.y, z = p.z, a = a, b = b, c = c })
	end
	return out
end

-- Compares the expected list with what the saved hall holds (same row shape). A part is `missing` when no saved part has its name,
-- and `moved` when a part of that name exists but none is within HALL_TOLERANCE of it (position and size). Extra saved parts do not
-- count: the wheel's own parts and the sign plates are not in the plan.
function Adapter.hallProblems(expected: { any }, observed: { any }): { missing: { string }, moved: { string }, matched: number }
	local byName: { [string]: { any } } = {}
	for _, o in observed do
		byName[o.name] = byName[o.name] or {}
		table.insert(byName[o.name], o)
	end
	local missing, moved, matched = {}, {}, 0
	for _, e in expected do
		local list = byName[e.name]
		local hit = nil
		if list then
			for i, o in list do
				if
					math.abs(o.x - e.x) <= HALL_TOLERANCE
					and math.abs(o.y - e.y) <= HALL_TOLERANCE
					and math.abs(o.z - e.z) <= HALL_TOLERANCE
					and math.abs(o.a - e.a) <= HALL_TOLERANCE
					and math.abs(o.b - e.b) <= HALL_TOLERANCE
					and math.abs(o.c - e.c) <= HALL_TOLERANCE
				then
					hit = i
					break
				end
			end
		end
		if hit then
			table.remove(list, hit) -- one saved part answers one planned part
			matched += 1
		elseif list and #list > 0 then
			table.insert(moved, e.name)
		else
			table.insert(missing, e.name)
		end
	end
	return { missing = missing, moved = moved, matched = matched }
end

-- Engine side: the parts of the saved hall as { name, x, y, z, a, b, c } (PrizeHallDress's model and the wheel's PrizeCorner).
local function hallObserved(venue: Instance?): { any }
	local out = {}
	local arcade = venue and (venue:FindFirstChild("Arcade") or venue)
	if not arcade then
		return out
	end
	for _, rootName in { "PrizeHallDress", "PrizeHall" } do
		local root = arcade:FindFirstChild(rootName)
		if root then
			for _, d in root:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(out, { name = d.Name, x = d.Position.X, y = d.Position.Y, z = d.Position.Z, a = d.Size.X, b = d.Size.Y, c = d.Size.Z })
				end
			end
		end
	end
	return out
end

P.prepare = {
	datamodel = "Edit",
	run = function(ctx)
		local state = ctx.state
		if service("RunService"):IsRunning() then
			ctx.check("prepare/not_playing", false, "Studio is playing: stop the playtest first")
			return
		end

		-- 0. A kit left behind by an abandoned run goes first, so the baseline below is the place itself.
		local hadKit = ctx.rt.removeKit()

		-- 1. Studio holds the code in the repo (a playtest copies the Edit scripts when it starts).
		local want = ctx.json.decode(ctx.get("/sync"))
		local have = scriptHashes()
		local differ = {}
		for name, h in want do
			if have[name] ~= h then
				table.insert(differ, name)
			end
		end
		for name in have do
			if want[name] == nil then
				table.insert(differ, name .. " (only in Studio)")
			end
		end
		table.sort(differ)
		ctx.check(
			"sync",
			#differ == 0,
			if #differ == 0 then "Studio scripts equal the repo" else ("%d differ: %s"):format(#differ, table.concat(differ, ", ", 1, math.min(#differ, 6))),
			{ scripts = 0 + (function()
				local n = 0
				for _ in have do
					n += 1
				end
				return n
			end)(), differ = #differ }
		)

		-- 2. The place as it is now, to prove it is the same at the end. It must be the post-cutover place (see
		-- Adapter.classifyBaseline); on any other place the run stops here, before anything is installed.
		local snap = editSnapshot()
		state.baseline = snap
		local venue, staged = workspace:FindFirstChild("Venue"), workspace:FindFirstChild("VenueV2")
		local verdict = Adapter.classifyBaseline(snap)
		ctx.check(
			"edit_baseline",
			verdict.ok,
			verdict.detail,
			{ liveDescendants = #(venue and venue:GetDescendants() or {}), stagedDescendants = #(staged and staged:GetDescendants() or {}) }
		)
		local storageNames, workspaceNames = {}, {}
		for _, c in service("ServerStorage"):GetChildren() do
			table.insert(storageNames, c.Name)
		end
		for _, c in workspace:GetChildren() do
			table.insert(workspaceNames, c.Name)
		end
		local leftovers = Adapter.leftovers(storageNames, workspaceNames)
		ctx.check(
			"edit_no_leftovers",
			#leftovers == 0,
			if #leftovers == 0 then "no temp instances" else "found " .. table.concat(leftovers, ", "),
			{ leftovers = #leftovers }
		)
		if not verdict.ok then
			state.baseline = nil
			return
		end

		-- 3. Config already says "redesign" (the cutover put it there): nothing is patched, so there is nothing to put back.
		ctx.check(
			"config_patched",
			snap.layout == BASELINE_LAYOUT,
			"Studio Config.Venue.Layout is " .. tostring(snap.layout) .. " as saved; the rehearsal does not patch it"
		)

		-- 4. The kit goes into ReplicatedStorage.RbxtestKit: loadstring is off in a playtest, ModuleScripts are not.
		local installed = ctx.rt.installKit()
		ctx.check(
			"kit_installed",
			installed >= 12,
			("%d kit modules and files installed in ReplicatedStorage.RbxtestKit (removed again by restore)%s"):format(
				installed,
				if hadKit then "; an earlier run's kit was replaced" else ""
			),
			{ installed = installed }
		)
		ctx.note("RUN " .. ctx.run)
	end,
}

P.restore = {
	datamodel = "Edit",
	run = function(ctx)
		local state = ctx.state
		if service("RunService"):IsRunning() then
			ctx.check("restore/not_playing", false, "Studio is still playing: stop the playtest first")
			return
		end
		ctx.rt.removeKit()
		-- Nothing in Config was patched (the place starts at Layout "redesign"), so nothing is put back: the check is that
		-- the layout still reads like the baseline's, and that the place is what prepare saw.
		local snap = editSnapshot()
		local base = state.baseline
		ctx.check(
			"config_restored",
			snap.layout == BASELINE_LAYOUT and (base == nil or snap.layout == base.layout),
			"Config.Venue.Layout is " .. tostring(snap.layout) .. " (the post-cutover baseline: " .. BASELINE_LAYOUT .. ")"
		)
		local differs = if base then Adapter.differences(base, snap) else {}
		ctx.check(
			"edit_place_unchanged",
			base ~= nil and #differs == 0,
			if not base
				then "no baseline (prepare ran in another Studio session, or stopped on a place that is not the post-cutover one)"
				elseif #differs == 0 then ("live Venue %s, Venue_Retired %s, workspace and storage unchanged"):format(snap.venue, snap.retired)
				else "changed: " .. table.concat(differs, ", "),
			{ differs = #differs }
		)
		-- And the scripts are the repo's again (Config included).
		local want = ctx.json.decode(ctx.get("/sync"))
		local have = scriptHashes()
		local differ = {}
		for name, h in want do
			if have[name] ~= h then
				table.insert(differ, name)
			end
		end
		table.sort(differ)
		ctx.check("sync_after", #differ == 0, if #differ == 0 then "Studio scripts equal the repo" else table.concat(differ, ", "), { differ = #differ })
	end,
}

P.finish = {
	datamodel = "Edit",
	report = false,
	run = function(ctx)
		-- The receiver merges every part of the run into reports/<date>/<run>/report.json and answers with the table and the list of
		-- phases it holds. A phase of the run's stretch with no part (its call timed out, or was skipped) gets a FAIL row of its own,
		-- filed as the part "finish", so the table never shows a silent gap.
		local text = ctx.get("/report/summary?run=" .. ctx.run)
		local filed = {}
		for name in string.gmatch(string.match(text, "\nPhases filed: ([^\n]*)") or "", "[^, ]+") do
			table.insert(filed, name)
		end
		local missing = Adapter.missingRows(filed)
		if #missing > 0 then
			local Audit = ctx.use("audit")
			local now = ctx.rt.time()
			local doc = Audit.report({ phase = "finish", datamodel = "Edit", run = ctx.run }, missing, now, now)
			ctx.rt.post(ctx.run, "finish", Audit.sanitize(doc))
			text = ctx.get("/report/summary?run=" .. ctx.run)
		end
		local lines = {}
		for line in string.gmatch(text, "[^\n]+") do
			if line:find("^PASS") or line:find("^FAIL") or line:find("| FAIL |", 1, true) then
				table.insert(lines, line)
			end
		end
		ctx.note(table.concat(lines, "\n"))
	end,
}

-- Server ----------------------------------------------------------------------------------------------------------

P.boot = {
	datamodel = "Server",
	run = function(ctx)
		local Players = service("Players")
		console(ctx)
		ctx.rt.openRelay() -- clients file their parts through it
		local hooked = ctx.waitFor(function()
			return service("ServerStorage"):FindFirstChild("DevCommands") ~= nil
		end, 40)
		ctx.check("boot_hook", hooked, if hooked then "DevCommands is up" else "no ServerStorage.DevCommands after 40 s")
		if not hooked then
			return
		end
		local dev = devHook(ctx)
		local ready = ctx.waitFor(function()
			local p = firstPlayer()
			return p ~= nil and rootOf(p) ~= nil and p:GetAttribute("Tickets") ~= nil
		end, 40)
		ctx.check("boot_player", ready, if ready then "player, character and profile are ready" else "no player with a loaded profile after 40 s")
		if not ready then
			return
		end

		-- The place is past the cutover already (Adapter.classifyBaseline): the redesign is configured and Workspace.Venue is
		-- LayoutVersion 2. A place that still has its old venue and a staged VenueV2 is refused here as in prepare: the cutover
		-- would be re-run on the wrong baseline, and this row says so.
		local pre = decode(ctx, dev("audit"))
		local past = pre ~= nil and pre.layout.configured == "redesign" and (pre.layout.venueVersion == 2 or pre.layout.venueVersion == 3) -- 3 after W3 of R-0026 (the annex)
		local retired = service("ServerStorage"):FindFirstChild("Venue_Retired") ~= nil
		ctx.check(
			"boot_postcutover",
			past and retired and workspace:FindFirstChild("VenueV2") == nil,
			pre
					and ("configured layout %s, venue layout %s, Venue_Retired %s, %d stations, %d regulars"):format(
						tostring(pre.layout.configured),
						tostring(pre.layout.venueVersion),
						tostring(retired),
						pre.stations.total,
						pre.regulars.count
					)
				or "no audit",
			{ stations = pre and pre.stations.total or 0, regulars = pre and pre.regulars.count or 0 }
		)
		if not past then
			return
		end
		-- The saved hall must be what the current code would build (the place file is not in git: see hallProblems). One pass over the
		-- plan's parts, no rebuild, so it fits the stretch.
		do
			local venue = workspace:FindFirstChild("Venue")
			local ok, plan = pcall(function()
				local Shared = game.ReplicatedStorage.Shared
				return require(Shared.PrizeHallPlan).build(require(Shared.VenueLayout).get(BASELINE_LAYOUT))
			end)
			if ok and venue then
				local expected = Adapter.hallExpected(plan, venue:GetAttribute("OffsetX") or 0)
				local found = Adapter.hallProblems(expected, hallObserved(venue))
				local bad = #found.missing + #found.moved
				ctx.check(
					"hall_redressed",
					#expected > 0 and bad == 0,
					if #expected == 0
						then "the plan has no hall parts"
						elseif bad == 0 then ("all %d planned hall parts stand in the saved hall, in place and at size"):format(found.matched)
						else ("the saved hall differs from the repo's plan (built by older code?): %d of %d parts missing (%s), %d moved or resized (%s); rebuild the hall from current code and save the place"):format(
							#found.missing,
							#expected,
							table.concat(found.missing, ", ", 1, math.min(#found.missing, 6)),
							#found.moved,
							table.concat(found.moved, ", ", 1, math.min(#found.moved, 6))
						),
					{ expected = #expected, matched = found.matched, missing = #found.missing, moved = #found.moved }
				)
			else
				ctx.check("hall_redressed", false, if venue then "no hall plan: " .. tostring(plan) else "no Workspace.Venue")
			end
		end

		-- The cutover marker still goes out: the console audit counts the lines after it.
		print("[rbxtest] marker cutover")

		-- The services pick the new stations up from the tags.
		local registered = ctx.waitFor(function()
			local a = decode(ctx, dev("audit"))
			return a ~= nil and a.stations.total >= 59 and a.stations.seatsRegistered == a.stations.seats
		end, EXPECT.registerSeconds, 1)
		local a = decode(ctx, dev("audit"))
		ctx.check(
			"stations_register",
			registered,
			a and ("%d stations, %d of %d seats registered after the cutover"):format(a.stations.total, a.stations.seatsRegistered, a.stations.seats)
				or "no audit",
			{ stations = a and a.stations.total or 0, seats = a and a.stations.seats or 0, seatsRegistered = a and a.stations.seatsRegistered or 0 }
		)

		-- A fresh character spawns at the new spawn (the old one went with the old venue).
		local player = firstPlayer()
		if player then
			player:LoadCharacter()
			ctx.waitFor(function()
				return rootOf(player) ~= nil and player:GetAttribute("Tickets") ~= nil
			end, 20, 0.5)
			task.wait(1)
		end
		local spawn = workspace.Venue:FindFirstChild("Lobby") and workspace.Venue.Lobby:FindFirstChild("Spawn")
		local root = rootOf(player)
		local distance = if root and spawn
			then (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(spawn.Position.X, 0, spawn.Position.Z)).Magnitude
			else -1
		ctx.check(
			"respawn_at_spawn",
			distance >= 0 and distance < 30 and root.Position.Y > 0,
			("spawned %.1f studs from Lobby/Spawn at y %.1f"):format(distance, root and root.Position.Y or -1),
			{ distance = distance }
		)

		-- The services that cache the world get it again.
		if battlesHidden() then
			ctx.check("tournament_rebind", true, "skipped (R-0066)")
		else
			ctx.check("tournament_rebind", dev("tournament", "rebind") == "rebound", "TournamentService found the new arena")
		end
		local restart = dev("regulars", "restart")
		local built = ctx.waitFor(function()
			local b = decode(ctx, dev("audit"))
			return b ~= nil and b.regulars.count >= EXPECT.regulars
		end, 40, 1)
		local b = decode(ctx, dev("audit"))
		ctx.check(
			"regulars_restart",
			restart == "restarted" and built,
			("restart %s, %d regulars (expected %d)"):format(tostring(restart), b and b.regulars.count or 0, EXPECT.regulars),
			{ regulars = b and b.regulars.count or 0 }
		)
		print("[rbxtest] marker regulars")
	end,
}

P.world = {
	datamodel = "Server",
	run = function(ctx)
		local CollectionService = service("CollectionService")
		local dev = devHook(ctx)
		local contractJson = ctx.adapterJson("contract.json")
		-- The contract entry of the layout the saved venue is at: 2 before the west annex (R-0026, W3 sets LayoutVersion 3), 3 after.
		local venueNow = workspace:FindFirstChild("Venue")
		local layoutKey = tostring(venueNow and venueNow:GetAttribute("LayoutVersion") or 2)
		if contractJson.layouts[layoutKey] == nil then
			layoutKey = "2"
		end
		local expect = contractJson.layouts[layoutKey].tags.GameStation

		-- The game's own audit: how the services see the world.
		local a = decode(ctx, dev("audit"))
		if not a then
			ctx.check("audit", false, "DevCommands audit returned no JSON")
			return
		end
		local typeMismatch = {}
		for gameType, count in expect.groups do
			if (a.stations.byType[gameType] or 0) ~= count then
				table.insert(typeMismatch, ("%s %d/%d"):format(gameType, a.stations.byType[gameType] or 0, count))
			end
		end
		ctx.check(
			"stations_by_type",
			a.stations.total == expect.count and #typeMismatch == 0,
			("%d stations (contract %d)%s"):format(
				a.stations.total,
				expect.count,
				if #typeMismatch > 0 then "; differ: " .. table.concat(typeMismatch, ", ") else ""
			),
			{ stations = a.stations.total }
		)
		ctx.check(
			"seats_registered",
			a.stations.flagged == 0 and a.stations.seatsRegistered == a.stations.seats,
			("%d seats, %d registered, %d flagged"):format(a.stations.seats, a.stations.seatsRegistered, a.stations.flagged),
			{ seats = a.stations.seats, flagged = a.stations.flagged }
		)
		ctx.check(
			"wheel",
			a.wheel.found and a.wheel.prompt == EXPECT.wheelPrompt and a.tags.VenueWheel == 1,
			("wheel %s, prompt '%s'"):format(tostring(a.wheel.path), tostring(a.wheel.prompt)),
			{ tagged = a.tags.VenueWheel }
		)
		ctx.check(
			"claws_prompts",
			a.claws ~= nil
				and a.claws.cabinets == EXPECT.clawCabinets
				and a.claws.prompts == EXPECT.clawCabinets + 1
				and a.claws.enabled == EXPECT.clawCabinets + 1
				and a.claws.texts[EXPECT.wheelPrompt] == EXPECT.clawCabinets + 1,
			a.claws
					and ("%d cabinets, %d prompts (%d enabled), texts %s"):format(
						a.claws.cabinets,
						a.claws.prompts,
						a.claws.enabled,
						ctx.json.encode(a.claws.texts)
					)
				or "the audit has no claws",
			{ cabinets = a.claws and a.claws.cabinets }
		)
		ctx.check(
			"pad",
			a.pad.found and a.pad.ring and a.tags.MogChallengePad == 1,
			("pad %s, ring %s"):format(tostring(a.pad.path), tostring(a.pad.ring)),
			{ tagged = a.tags.MogChallengePad }
		)
		ctx.check(
			"regulars",
			a.regulars.count == EXPECT.regulars and a.regulars.rigs == EXPECT.regulars,
			("%d regulars, %d rigs"):format(a.regulars.count, a.regulars.rigs),
			{ regulars = a.regulars.count }
		)
		-- The crowd (card arcade-life-crowd): the aisle graph, the budgets, who wears what and what moves.
		local st = a.regulars.stats
		if st then
			local missing = {}
			for _, game in EXPECT.regularGames do
				if (st.spots[game] or 0) < 1 then
					table.insert(missing, game)
				end
			end
			ctx.check(
				"regulars_stats",
				not st.waiting and st.corners >= 30 and st.dropped == 0 and #missing == 0,
				("%d corners, %d dropped, spots %s, places %s%s"):format(
					st.corners,
					st.dropped,
					counts(st.spots),
					counts(st.places),
					if #missing > 0 then ", no spot for " .. table.concat(missing, ", ") else ""
				),
				{ corners = st.corners, dropped = st.dropped, spots = st.spots, places = st.places }
			)
			ctx.check(
				"regulars_parts",
				st.parts <= EXPECT.regularParts,
				("%d BaseParts in Workspace.Regulars (budget %d)"):format(st.parts, EXPECT.regularParts),
				{ parts = st.parts }
			)
			ctx.check(
				"regulars_prompts",
				st.rigs.named == EXPECT.regularsNamed
					and st.rigs.extras == EXPECT.regulars - EXPECT.regularsNamed
					and st.prompts == (if battlesHidden() then 0 else EXPECT.regulars) -- R-0066: no battle prompt while battles are hidden
					and st.promptsUsable == (if battlesHidden() then 0 else EXPECT.regulars)
					and st.tags == EXPECT.regularsNamed
					and st.atomic == EXPECT.regulars,
				("%d named and %d extras; %d prompts (every walker), %d usable (on, no hold, reach, words, handler: it does not press E, regulars_press does), %d name tags (named only); %d rigs stream atomically"):format(
					st.rigs.named,
					st.rigs.extras,
					st.prompts,
					st.promptsUsable,
					st.tags,
					st.atomic
				),
				{ named = st.rigs.named, extras = st.rigs.extras, prompts = st.prompts, usable = st.promptsUsable, tags = st.tags, atomic = st.atomic }
			)
			ctx.check(
				"regulars_looks",
				st.looksOk == EXPECT.regulars,
				("%d of %d rigs wear their look (part colours and height)"):format(st.looksOk, EXPECT.regulars),
				{ looksOk = st.looksOk }
			)
			-- Twenty seconds of the crowd, one sample a second: how many walk, how many animate, who stands still in a keep-out shape.
			-- Stand the player in the plaza for the sample, so the walkers around them are near and mid (the tiers are by distance;
			-- every walker moves at every distance, see regulars_far_moves). The player goes back afterwards (the hint row below
			-- reads where they stand).
			local sampler = firstPlayer()
			local samplerRoot = sampler and rootOf(sampler)
			local home = samplerRoot and samplerRoot.CFrame
			if samplerRoot then
				samplerRoot.CFrame = CFrame.new(100, 5, 62)
			end
			local maxWalking, maxAnimated = 0, 0
			local stillRun, stuck = {}, {}
			local facingWorst, facingSeen, maxOffFloor = 0, 0, 0
			for _ = 1, EXPECT.regularSamples do
				task.wait(1)
				local s = decode(ctx, dev("regulars", "stats"))
				if s then
					maxWalking = math.max(maxWalking, s.walking)
					maxAnimated = math.max(maxAnimated, s.animated)
					facingWorst = math.max(facingWorst, s.facingWorst)
					facingSeen = math.max(facingSeen, s.facingCount)
					maxOffFloor = math.max(maxOffFloor, s.offFloor)
					local now = {}
					for _, name in s.stillInKeepOut do
						now[name] = (stillRun[name] or 0) + 1
						if now[name] >= 4 then
							stuck[name] = true
						end
					end
					stillRun = now
				end
			end
			if samplerRoot and home then
				samplerRoot.CFrame = home
			end
			-- Card walker-clock: with the player back in the lobby, beyond the reach of nearly every walker, the crowd still walks: most
			-- walkers are far (placed from their plan), and the number of trips planned keeps rising.
			local farBefore = decode(ctx, dev("regulars", "stats"))
			task.wait(15)
			local farAfter = decode(ctx, dev("regulars", "stats"))
			local farTrips = if farBefore and farAfter then farAfter.trips - farBefore.trips else 0
			ctx.check(
				"regulars_far_moves",
				farAfter ~= nil and farAfter.tiers.far >= 16 and farTrips >= 1 and farAfter.planned >= 1,
				("player in the lobby: %d walkers far, %d on a trip, %d trips planned in 15 s, %d moved along their plan by the stuck rule over the run"):format(
					if farAfter then farAfter.tiers.far else -1,
					if farAfter then farAfter.planned else -1,
					farTrips,
					if farAfter then farAfter.unstuck else -1
				),
				{ far = farAfter and farAfter.tiers.far, planned = farAfter and farAfter.planned, trips = farTrips }
			)
			local stuckNames = {}
			for name in stuck do
				table.insert(stuckNames, name)
			end
			ctx.check(
				"regulars_tiers",
				maxWalking <= EXPECT.regularWalking and maxAnimated <= EXPECT.regularAnimated,
				("over %d s at most %d walk (cap %d) and %d animate (cap %d)"):format(
					EXPECT.regularSamples,
					maxWalking,
					EXPECT.regularWalking,
					maxAnimated,
					EXPECT.regularAnimated
				),
				{ walking = maxWalking, animated = maxAnimated }
			)
			ctx.check(
				"regulars_facing",
				facingSeen >= 1 and facingWorst <= 3,
				("%d walkers sampled at a cabinet, watch spot or bench; the worst faced %.1f degrees off its focus (limit 3)"):format(facingSeen, facingWorst),
				{ sampled = facingSeen, worst = facingWorst }
			)
			local c = st.collide or {}
			ctx.check(
				"regulars_collide",
				c.rigsPlayers == false
					and c.rigsRigs == false
					and c.rigsWorld == true
					and c.playersPlayers == true
					and c.playersWorld == true
					and maxOffFloor == 0,
				("rigs vs players %s, rigs vs rigs %s, rigs vs world %s, players vs players %s, players vs world %s; %d standing rigs off their floor"):format(
					tostring(c.rigsPlayers),
					tostring(c.rigsRigs),
					tostring(c.rigsWorld),
					tostring(c.playersPlayers),
					tostring(c.playersWorld),
					maxOffFloor
				),
				{ offFloor = maxOffFloor }
			)
			ctx.check(
				"regulars_keepout",
				#stuckNames == 0,
				if #stuckNames == 0
					then "no walker stood still in a keep-out shape for 4 s"
					else "standing in a keep-out shape: " .. table.concat(stuckNames, ", "),
				{ stuck = #stuckNames }
			)
		else
			ctx.check("regulars_stats", false, "the audit has no regulars.stats")
		end
		ctx.check("audit_problems", a.ok, if a.ok then "the game's audit lists no problems" else table.concat(a.problems, "; "), { problems = #a.problems })

		-- The contract: names, tags and counts the layout promises.
		local Contract = ctx.use("contract")
		ctx.check("arena_removed", true, if battlesHidden() then "skipped (R-0068)" else "the stadium is live")
		ctx.check("ball_pit_removed", true, if ballPitHidden() then "skipped (R-0075)" else "the ball pit is live")
		ctx.add(Contract.audit("contract", contractWithoutArena(contractJson, layoutKey), {
			container = workspace,
			getTagged = function(tag)
				return CollectionService:GetTagged(tag)
			end,
		}))

		-- Every part under Workspace.Venue.Zones is anchored (the Sports Court was saved unanchored once and its Floor marker fell out of the world, card 7a7693).
		ctx.add(
			Contract.anchoredAudit("zones_anchored", workspace:FindFirstChild("Venue") and workspace.Venue:FindFirstChild("Zones"), "Workspace.Venue.Zones")
		)

		-- Budgets.
		local Budgets = ctx.use("budgets")
		local venue = workspace:FindFirstChild("Venue")
		if venue then
			ctx.add(Budgets.audit("budgets", venue, Adapter.budgetsWithoutArena(ctx.adapterJson("budgets.json"), battlesHidden())))
		else
			ctx.check("budgets", false, "no Workspace.Venue")
		end

		-- Reachability from the spawn to every seat, the wheel, the pad, the stage podium, and the
		-- layout's doors and alcove ends (the contract's walkTargets, kept equal to VenueLayout by adapters.spec).
		local Nav = ctx.use("nav")
		local spawn = venue and venue.Lobby and venue.Lobby:FindFirstChild("Spawn")
		if spawn then
			local targets = {}
			for _, model in CollectionService:GetTagged("GameStation") do
				for _, seat in model:GetChildren() do
					if seat:IsA("Seat") then
						table.insert(targets, { name = model.Name .. "." .. seat.Name, pos = seat.Position, radius = 8 })
					end
				end
			end
			table.sort(targets, function(x, y)
				return x.name < y.name
			end)
			local wheel = CollectionService:GetTagged("VenueWheel")[1]
			if wheel then
				table.insert(targets, { name = "wheel", pos = wheel:GetPivot().Position, radius = 8 })
			end
			local pad = CollectionService:GetTagged("MogChallengePad")[1]
			local ring = pad and pad:FindFirstChild("RingInner")
			if ring then
				table.insert(targets, { name = "pad", pos = ring.Position, radius = ring.Size.X / 2 + 2 })
			end
			local arenaModel = venue.Arcade:FindFirstChild("MogArena")
			local podium = arenaModel and arenaModel:FindFirstChild("Podium")
			local anchor = podium and podium:FindFirstChild("PromptAnchor")
			if anchor then
				table.insert(targets, { name = "podium", pos = anchor.Position, radius = 8 })
			end
			for _, w in contractJson.layouts[layoutKey].walkTargets or {} do
				table.insert(targets, { name = w.name, pos = Vector3.new(w.x, w.y, w.z), radius = w.radius or 0 })
			end
			-- VR7: more places a player must reach that are no door or alcove end: the DJ stage and the Back Hall (the Sky Climb's perch was climbed by a scripted character; that script went with the tower, R-0026 W4).
			-- R-0026: a target marked `expectClosed` (the Back Hall, behind the Sky door's panel until bumper-cars P3) is not walked to
			-- here; the row `reachability_closed` below proves it is shut.
			-- With the bumper ride off (launch) the Sky door is shut, so the targets behind it are expected shut.
			local rideOn = require(service("ReplicatedStorage").Shared.Config).BumperCars.Enabled
			local extras = {}
			for _, w in contractJson.layouts[layoutKey].extraWalkTargets or {} do
				local behind = not rideOn and (w.name == "backHall@-132,-150" or w.name == "bumperDeck@-70,-126")
				local copy = table.clone(w)
				copy.expectClosed = w.expectClosed or if behind then "the bumper ride is off" else nil
				table.insert(extras, copy)
			end
			local openExtras, closedExtras = Adapter.splitTargets(extras)
			for _, w in openExtras do
				table.insert(targets, { name = w.name, pos = Vector3.new(w.x, w.y, w.z), radius = w.radius or 0 })
			end
			local start = spawn.Position + Vector3.new(0, 3, 0)
			local navOptions = { agent = { AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = false }, ringPoints = 8 }
			local navEnv = { pathfinding = service("PathfindingService"), vector = Vector3.new }
			ctx.add(Nav.audit("reachability", start, targets, navOptions, navEnv))
			if #closedExtras > 0 then
				local shut = {}
				for _, w in closedExtras do
					table.insert(shut, { name = w.name, pos = Vector3.new(w.x, w.y, w.z), radius = w.radius or 0 })
				end
				local opened = {}
				for _, row in Nav.reach(start, shut, navOptions, navEnv) do
					if row.ok then
						table.insert(opened, row.name)
					end
				end
				ctx.check(
					"reachability_closed",
					#opened == 0,
					if #opened == 0
						then ("%d target(s) behind the Sky door's panel are shut, as expected: %s"):format(#closedExtras, closedExtras[1].name)
						else "reachable although the contract expects them shut: "
							.. table.concat(opened, ", ")
							.. " (the Sky door must be shut while the ride is off)",
					{ shut = #closedExtras, opened = #opened }
				)
			end
			if layoutKey == "3" then
				-- AC3: the old lounge's west part and the Jam Rooms are sealed: no probe west of the annex wall is reachable.
				local probes = {}
				for _, p in Adapter.sealedProbes do
					table.insert(probes, { name = p.name, pos = Vector3.new(p.x, p.y, p.z), radius = 0 })
				end
				local reached = {}
				for _, row in Nav.reach(start, probes, navOptions, navEnv) do
					if row.ok then
						table.insert(reached, row.name)
					end
				end
				ctx.check(
					"west_sealed",
					#reached == 0,
					if #reached == 0
						then ("none of the %d probes west of x -128 can be reached from the spawn"):format(#probes)
						else "reachable from the spawn: " .. table.concat(reached, ", "),
					{ probes = #probes, reached = #reached }
				)
				-- AC7: no plate in the saved venue reads an old room name.
				local texts = {}
				for _, d in venue:GetDescendants() do
					if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
						table.insert(texts, d.Text)
					end
				end
				local hits = Adapter.oldNameHits(texts)
				ctx.check(
					"old_names",
					#hits == 0,
					if #hits == 0
						then ("%d texts read none of %s"):format(#texts, table.concat(Adapter.oldNames, ", "))
						else ("%d text(s) still read an old name: %s"):format(#hits, table.concat(hits, "; ", 1, math.min(#hits, 5))),
					{ texts = #texts, hits = #hits }
				)
				-- bumper-cars P3 (R-0044): the Sky door is open. The panel R-0026 W3 put in the opening is gone and the venue says so, which is
				-- what keeps Venue.ensure (WestAnnexBuild) from putting it back. (Until P3 this row was `sky_panel`: AC14 of the annex pack.)
				local doorProblems = Adapter.skyDoorProblems({
					panel = venue:FindFirstChild(Adapter.skyPanel.name, true) ~= nil,
					attribute = venue:GetAttribute("SkyDoorOpen"),
				})
				if not require(service("ReplicatedStorage").Shared.Config).BumperCars.Enabled then
					local shut = venue:FindFirstChild(Adapter.skyPanel.name, true) ~= nil and venue:GetAttribute("SkyDoorOpen") ~= true
					doorProblems = if shut then {} else { "the ride is off but no SkyDoorPanel shuts the Sky door" }
				end
				ctx.check(
					"sky_door_open",
					#doorProblems == 0,
					if #doorProblems == 0
						then "the Sky door matches Config.BumperCars.Enabled (open with the ride, panelled without it)"
						else table.concat(doorProblems, "; "),
					{ problems = #doorProblems }
				)
			else
				ctx.note(
					"west_sealed, old_names and sky_door_open run on a layout 3 place only; this one is layout " .. layoutKey .. " (R-0026 W3 not run yet)"
				)
			end
		else
			ctx.check("reachability", false, "no Lobby/Spawn")
		end

		-- The server's view of the first-session hint (a fresh profile, standing at the spawn).
		local dev2 = dev
		dev2("resetProfile")
		task.wait(1)
		dev2("tickets", 2000)
		local hint = decode(ctx, dev2("hint"))
		ctx.check(
			"hint_server",
			hint ~= nil and hint.stage == "cabinet" and hint.gameType == EXPECT.firstHintType,
			hint
					and ("stage %s, nearest free cabinet %s (%s) of %d"):format(
						tostring(hint.stage),
						tostring(hint.target),
						tostring(hint.gameType),
						hint.candidates or 0
					)
				or "no hint",
			{ candidates = hint and hint.candidates or 0 }
		)
	end,
}

-- R-0021 (2026-11-13: "if i hit e on them nothing happens"): the regulars_prompts row only counts that a prompt exists. This row
-- presses E: for walkers spread over the crowd (named and extras) the player is put 3 studs in front of one and the function the
-- prompt's Triggered calls is run (DevCommands ("regulars","press") -> RegularService.devPress); the challenge must start. The handler is
-- called directly, so a touch or gamepad press, line of sight and a nearer competing prompt are not exercised (the Studio casual-mog
-- step on four devices covers those). It takes
-- about 8 s a walker, in the background of the game; if the call times out before it ends, call it again to read the rest.
P.regulars_press = {
	datamodel = "Server",
	run = function(ctx)
		if skipBattleRows(ctx, { "regulars_press" }) then
			return
		end
		local dev = devHook(ctx)
		if not ctx.state.pressStarted then
			dev("stand")
			task.wait(0.5)
			ctx.state.pressStarted = tostring(dev("regulars", "press", EXPECT.pressWalkers))
		end
		local last
		local done = ctx.waitFor(function()
			last = decode(ctx, dev("regulars", "pressResult"))
			return last ~= nil and last.running == false
		end, 50, 2)
		local rows = last and last.rows or {}
		local failed, extras, started = {}, 0, 0
		for _, row in rows do
			if row.extra then
				extras += 1
			end
			if row.started then
				started += 1
			end
			if not row.ok then
				table.insert(failed, ("%s: %s"):format(tostring(row.key), tostring(row.why)))
			end
		end
		ctx.check(
			"regulars_press",
			done and #rows >= EXPECT.pressWalkers and #failed == 0 and extras >= 1,
			if not done
				then ("not finished after %d presses: call regulars_press again"):format(#rows)
				else ("handler of the prompt run directly on %d walkers (%d extras; not a real key, tap or pad press): %d started a challenge%s"):format(
					#rows,
					extras,
					started,
					if #failed > 0 then "; " .. table.concat(failed, "; ") else ""
				),
			{ presses = #rows, started = started, failed = #failed }
		)
	end,
}

-- The bumper rink's four rows (bumper-cars P3, R-0044). They run inside the stations phase (one player, DevCommands up): prompts seats the player in
-- each bay's car through the Drive prompt's own handler, bounce sends two server-owned cars at each other, avatar checks the collision matrix, the
-- keep-out and the sweep, park checks the car goes home (reset, another service unseating, a destroyed car rebuilt from its template).
local function bumperRows(ctx, dev, player, freshCharacter)
	local CollectionService = service("CollectionService")
	local PhysicsService = service("PhysicsService")
	local cfg = require(service("ReplicatedStorage").Shared.Config).BumperCars
	local plan = require(service("ReplicatedStorage").Shared.BumperRinkPlan)
	local function auditNow()
		return decode(ctx, dev("bumper"))
	end
	local function carOf(n: number): Model?
		for _, car in CollectionService:GetTagged(cfg.CarTag) do
			if car:GetAttribute("Bay") == n and car:IsDescendantOf(workspace) then
				return car
			end
		end
		return nil
	end
	local function humanoidOf(): Humanoid?
		return player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	end
	local function bay(a: any, n: number): any
		return a and a.bays and a.bays[n]
	end
	-- A player who walked up to bay n stands on the deck by its post (the Drive prompt needs them within reach).
	local function toBay(n: number)
		local root = rootOf(player)
		local spot = plan.Bays[n].exit
		if root then
			root.CFrame = CFrame.new(spot.x, spot.y, spot.z)
		end
		task.wait(0.2)
	end
	local pre = auditNow()
	if not cfg.Enabled then
		local open = 0
		for _, row in pre and pre.bays or {} do
			open += if row.promptEnabled then 1 else 0
		end
		for _, id in { "bumper_prompts", "bumper_bounce", "bumper_avatar", "bumper_park" } do
			ctx.check(id, pre ~= nil and open == 0, ("the ride is off for launch: %d Drive prompt(s) on"):format(open))
		end
		return
	end
	if not pre or pre.cars ~= cfg.Cars then
		for _, id in { "bumper_prompts", "bumper_bounce", "bumper_avatar", "bumper_park" } do
			ctx.check(id, false, ("the bumper audit sees %s of %d cars wired"):format(tostring(pre and pre.cars), cfg.Cars))
		end
		return
	end

	-- bumper_prompts (AC1): each bay's prompt seats the player in that bay's car within 1 s, and the prompt is off while it is taken.
	local problems = {}
	for n = 1, cfg.Cars do
		freshCharacter()
		toBay(n)
		local answer = tostring(dev("bumper", "drive", n))
		local car = carOf(n)
		local seat = car and car:FindFirstChild("Seat")
		local started = os.clock()
		local seated = ctx.waitFor(function()
			local h = humanoidOf()
			return h ~= nil and seat ~= nil and h.SeatPart == seat
		end, 1.5, 0.05)
		local took = os.clock() - started
		local row = bay(auditNow(), n)
		if answer ~= "true" or not seated or took > 1.05 then
			table.insert(problems, ("bay %d: drive answered %s, seated %s after %.2f s"):format(n, answer, tostring(seated), took))
		elseif not row or row.state ~= "taken" or row.promptEnabled then
			table.insert(problems, ("bay %d: state %s, prompt %s while taken"):format(n, tostring(row and row.state), tostring(row and row.promptEnabled)))
		end
	end
	freshCharacter()
	ctx.waitFor(function()
		local a = auditNow()
		return a ~= nil and a.ok == true
	end, cfg.ParkDelay + cfg.ReturnSeconds + 2, 0.25)
	local after = auditNow()
	if not after or not after.ok then
		table.insert(problems, "after the last ride the audit lists: " .. table.concat(after and after.problems or { "nothing" }, "; "))
	end
	ctx.check(
		"bumper_prompts",
		#problems == 0,
		if #problems == 0
			then ("all %d bay prompts seated the player in under 1 s, were off while taken and back on after"):format(cfg.Cars)
			else table.concat(problems, "; ", 1, math.min(#problems, 3)),
		{ problems = #problems }
	)

	-- bumper_bounce (AC4): the engine's own head-on bounce between two parked cars.
	local reading = decode(ctx, dev("bumper", "bounce"))
	local bounceProblems = Adapter.bounceProblems(reading, cfg.MaxBumpSpeed)
	ctx.check(
		"bumper_bounce",
		#bounceProblems == 0,
		if #bounceProblems == 0
			then ("head-on at %g studs/s each: reversed %.2f s after contact, upright (%.2f, %.2f), fastest %.1f studs/s%s"):format(
				reading.speed,
				reading.reversedAt - reading.contactAt,
				reading.upA,
				reading.upB,
				reading.maxSpeed,
				if reading.relaunched then " (the first launch did not take, repeated " .. tostring(reading.relaunched) .. "x)" else ""
			)
			else table.concat(bounceProblems, "; "),
		{ problems = #bounceProblems }
	)

	-- bumper_avatar (AC5): cars never touch avatars or regulars; the keep-out stops avatars above the rail; an avatar on the floor goes to the deck.
	local avatar = {}
	local function collidable(a: string, b: string): boolean?
		local ok, value = pcall(function()
			return PhysicsService:CollisionGroupsAreCollidable(a, b)
		end)
		return if ok then value else nil
	end
	if collidable(cfg.CollisionGroup, "Players") ~= false then
		table.insert(avatar, "cars collide with Players")
	end
	if collidable(cfg.CollisionGroup, "Regulars") ~= false then
		table.insert(avatar, "cars collide with Regulars")
	end
	if collidable(cfg.KeepOutGroup, "Players") ~= true then
		table.insert(avatar, "the keep-out does not collide with Players")
	end
	if collidable(cfg.KeepOutGroup, "Default") ~= false or collidable(cfg.KeepOutGroup, cfg.CollisionGroup) ~= false then
		table.insert(avatar, "the keep-out collides with the floor or the cars")
	end
	local deckX, deckZ = (plan.Deck.minX + plan.Deck.maxX) / 2, plan.Deck.minZ + 3
	for _, height in { 3, 6, 8.5 } do
		local function cast(group: string)
			local params = RaycastParams.new()
			params.CollisionGroup = group
			return workspace:Raycast(Vector3.new(deckX, height, deckZ), Vector3.new(0, 0, -10), params)
		end
		if cast("Players") == nil then
			table.insert(avatar, ("an avatar walking at height %g from the deck meets nothing before the rink"):format(height))
		end
		if height > plan.Rail.height + 0.5 and cast(cfg.CollisionGroup) ~= nil then
			table.insert(avatar, ("a car-height ray at %g meets something over the rail (the keep-out blocks cars)"):format(height))
		end
	end
	freshCharacter()
	local root = rootOf(player)
	local floorAt = Vector3.new((plan.Inner.minX + plan.Inner.maxX) / 2, 5, (plan.Inner.minZ + plan.Inner.maxZ) / 2)
	local moved = false
	local took = 0
	if root then
		root.CFrame = CFrame.new(floorAt)
		local started = os.clock()
		moved = ctx.waitFor(function()
			local r = rootOf(player)
			return r ~= nil and r.Position.Z >= plan.Outer.maxZ
		end, 2, 0.05)
		took = os.clock() - started
	end
	if not moved or took > 1.1 then
		table.insert(avatar, ("an avatar put on the rink floor was %s after %.2f s"):format(if moved then "moved to the deck" else "not moved", took))
	end
	ctx.check(
		"bumper_avatar",
		#avatar == 0,
		if #avatar == 0
			then ("cars ignore avatars and regulars, the keep-out holds at 3, 6 and 8.5 studs, and an avatar on the floor reached the deck in %.2f s"):format(
				took
			)
			else table.concat(avatar, "; ", 1, math.min(#avatar, 3)),
		{ problems = #avatar }
	)

	-- bumper_park (AC7): the car goes home after a reset, after another service unseats the driver, and a destroyed car is rebuilt.
	local park = {}
	local function parked(n: number): (boolean, number)
		local started = os.clock()
		local ok = ctx.waitFor(function()
			local row = bay(auditNow(), n)
			return row ~= nil and row.state == "free" and row.promptEnabled == true and row.anchored == true
		end, cfg.ParkDelay + cfg.ReturnSeconds + 1.5, 0.1)
		return ok, os.clock() - started
	end
	local limit = cfg.ParkDelay + cfg.ReturnSeconds + 0.5
	freshCharacter()
	toBay(1)
	dev("bumper", "drive", 1)
	ctx.waitFor(function()
		local h = humanoidOf()
		return h ~= nil and h.SeatPart ~= nil
	end, 1.5, 0.05)
	local first = humanoidOf()
	if not (first and first.SeatPart) then
		table.insert(park, "the player never sat in car 1, so the reset proves nothing")
	end
	player:LoadCharacter() -- reset: the driver is gone
	local ok1, t1 = parked(1)
	if not ok1 or t1 > limit then
		table.insert(park, ("after a reset car 1 was %s after %.1f s (limit %.1f)"):format(if ok1 then "home" else "not home", t1, limit))
	end
	ctx.waitFor(function()
		return rootOf(player) ~= nil
	end, 6, 0.1)
	task.wait(0.5)
	toBay(2)
	dev("bumper", "drive", 2)
	ctx.waitFor(function()
		local h = humanoidOf()
		return h ~= nil and h.SeatPart ~= nil
	end, 1.5, 0.05)
	task.wait(1.2) -- a rider drives for a moment before anything unseats them (an unseat inside the seat check's first second is a known race, see the P3 build note)
	local h = humanoidOf()
	if not (h and h.SeatPart) then
		table.insert(park, "the player never sat in car 2, so the unseat proves nothing")
	end
	if h then
		h.Sit = false -- another service unseating the player (the aura battle does this)
	end
	local ok2, t2 = parked(2)
	if not ok2 or t2 > limit then
		table.insert(park, ("after an unseat car 2 was %s after %.1f s (limit %.1f)"):format(if ok2 then "home" else "not home", t2, limit))
	end
	local destroyed = dev("bumper", "destroy", 3)
	local rebuilt = ctx.waitFor(function()
		local row = bay(auditNow(), 3)
		return row ~= nil and row.wired == true and row.promptEnabled == true and carOf(3) ~= nil
	end, 2, 0.1)
	if tostring(destroyed) ~= "true" or not rebuilt then
		table.insert(park, ("a destroyed car 3 was %s"):format(if rebuilt then "rebuilt" else "not rebuilt from the template"))
	end
	freshCharacter()
	local final = auditNow()
	if not final or not final.ok then
		table.insert(park, "the final audit lists: " .. table.concat(final and final.problems or { "nothing" }, "; "))
	end
	ctx.check(
		"bumper_park",
		#park == 0,
		if #park == 0
			then ("home within %.1f s after a reset and after an unseat, and a destroyed car was rebuilt at its bay"):format(limit)
			else table.concat(park, "; ", 1, math.min(#park, 3)),
		{ problems = #park }
	)
end

P.stations = {
	datamodel = "Server",
	run = function(ctx)
		local CollectionService = service("CollectionService")
		local dev = devHook(ctx)
		local player = firstPlayer()
		local firstOfType = {}
		local models = CollectionService:GetTagged("GameStation")
		table.sort(models, function(x, y)
			return x.Name < y.Name
		end)
		for _, model in models do
			local gameType = model:GetAttribute("GameType")
			if gameType and not firstOfType[gameType] then
				firstOfType[gameType] = model
			end
		end
		local types = {}
		for gameType in firstOfType do
			table.insert(types, gameType)
		end
		table.sort(types)
		-- A server-side stand-up does not free a character whose physics a client owns (its seat weld stays),
		-- so each station starts from a fresh character, as a player who walked up would.
		local function freshCharacter()
			dev("stand")
			player:LoadCharacter()
			ctx.waitFor(function()
				local h = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				return h ~= nil and h.SeatPart == nil and rootOf(player) ~= nil and player:GetAttribute("InGame") ~= true
			end, 8, 0.1)
			task.wait(0.5)
		end
		for _, gameType in types do
			local model = firstOfType[gameType]
			freshCharacter()
			local answer = tostring(dev("seat", model.Name))
			local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			local seated = ctx.waitFor(function()
				return humanoid ~= nil and humanoid.SeatPart ~= nil and humanoid.SeatPart.Parent == model
			end, 4, 0.25)
			local solo = EXPECT.soloTypes[gameType] == true
			local playing = true
			if solo then
				playing = ctx.waitFor(function()
					return player:GetAttribute("InGame") == true
				end, 6, 0.25)
			end
			local ok = seated and playing
			ctx.check(
				"station_" .. gameType,
				ok,
				("%s: seat answer '%s', seated %s%s"):format(
					model.Name,
					answer,
					tostring(seated),
					if solo then ", in game " .. tostring(playing) else " (needs a second seat to start)"
				),
				{ seated = if seated then 1 else 0, started = if solo and playing then 1 else 0 }
			)
		end
		bumperRows(ctx, dev, player, freshCharacter)
		freshCharacter()
	end,
}

-- A casual aura battle is played in a private ring (docs/cards/aura-private-arena.md): the practice bot, the player moved
-- to a ring far from the venue, the arena untouched. mog_start starts it and sees the player arrive; aura_checks (the same
-- battle, still running) reads the arena, the stand-in and the ring budget; aura_return (after mog_beats) sees the player home.
P.mog_start = {
	datamodel = "Server",
	run = function(ctx)
		if skipBattleRows(ctx, { "mog_start" }) then
			return
		end
		local dev = devHook(ctx)
		dev("stand")
		task.wait(0.5)
		ctx.state.auraHome = tostring(dev("aura", "where"))
		print("[rbxtest] marker mog")
		local answer = tostring(dev("mog", "win"))
		local state
		local arrived = ctx.waitFor(function()
			state = decode(ctx, dev("aura", "state"))
			return state ~= nil and state.inRing ~= nil
		end, 12, 0.25)
		ctx.check(
			"mog_start",
			answer == "started" and arrived and state ~= nil and state.layout == "room",
			("casual aura battle against the practice bot: %s; layout %s, in ring %s"):format(
				answer,
				tostring(state and state.layout),
				tostring(state and state.inRing)
			)
		)
	end,
}

local function parsePoint(text: string): { number }?
	local x, y, z = string.match(text or "", "^([%-%d%.e%+]+),([%-%d%.e%+]+),([%-%d%.e%+]+)$")
	if not x then
		return nil
	end
	return { tonumber(x), tonumber(y), tonumber(z) }
end

local function distance(a: { number }, b: { number }): number
	return math.sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2)
end

P.aura_checks = {
	datamodel = "Server",
	run = function(ctx)
		if skipBattleRows(ctx, { "arena_empty", "standin_present", "ring_budget" }) then
			return
		end
		local dev = devHook(ctx)
		local state = decode(ctx, dev("aura", "state"))
		local tournament = tostring(dev("tournament", "state"))
		if not state then
			ctx.check("arena_empty", false, "no aura state from DevCommands")
			ctx.check("standin_present", false, "no aura state from DevCommands")
			ctx.check("ring_budget", false, "no aura state from DevCommands")
			return
		end
		-- The main arena shows nobody while a casual battle runs and no tournament is on the stage.
		ctx.check(
			"arena_empty",
			state.arenaOccupants == 0 and state.stageMatch == false and state.layout == "room",
			("%d people within 12 studs of the stage or pad marks, stage match %s, layout %s, tournament %s"):format(
				state.arenaOccupants or -1,
				tostring(state.stageMatch),
				tostring(state.layout),
				tournament:sub(1, 24)
			),
			{ occupants = state.arenaOccupants }
		)
		-- The idle double: a still copy where the player stood, no scripts, nothing about the battle.
		local home = parsePoint(ctx.state.auraHome)
		local at = state.standInAt
		local away = if home and at then distance(home, at) else math.huge
		ctx.check(
			"standin_present",
			state.standIn == true
				and state.standIns == 1
				and away < 3
				and state.standInLoose == 0
				and state.standInScripts == 0
				and (state.standInName or "") ~= "",
			("stand-in %s, %.1f studs from where the player stood, %d loose parts, %d scripts, name tag '%s', pet in ring %s"):format(
				tostring(state.standIn),
				away,
				state.standInLoose or -1,
				state.standInScripts or -1,
				tostring(state.standInName),
				tostring(state.petInRing)
			),
			{ awayStuds = math.floor(away * 10) / 10 }
		)
		-- The rings' own budget row (docs/arcade-redesign.md section 5).
		local b = state.budget or {}
		ctx.check(
			"ring_budget",
			(b.rings or 0) >= 1 and b.maxPartsInOne <= 70 and b.lights <= 3 * b.rings and b.guis == 0 and b.insideVenue == 0 and b.farthestFromArena > 2000,
			("%d ring(s): %d parts (most in one %d of 70), %d lights, %d guis, %d inside the venue, %.0f studs from the arena"):format(
				b.rings or 0,
				b.parts or 0,
				b.maxPartsInOne or 0,
				b.lights or 0,
				b.guis or 0,
				b.insideVenue or 0,
				b.farthestFromArena or 0
			),
			b
		)
	end,
}

P.tournament_start = {
	datamodel = "Server",
	run = function(ctx)
		if skipBattleRows(ctx, { "tournament_start" }) then
			return
		end
		local dev = devHook(ctx)
		dev("stand")
		-- The casual mog just before keeps the player busy through its 8 s rematch window, and a busy player cannot join
		-- (the sign-up then closes empty and the tournament goes back to idle), so ask again until the bracket stands.
		local answer, state = "", ""
		local started = ctx.waitFor(function()
			answer = tostring(dev("tournament", "auto"))
			state = tostring(dev("tournament", "state"))
			return state:find("^bracket") ~= nil
		end, 25, 2)
		ctx.state.tournamentStarted = os.clock()
		ctx.check("tournament_start", started and answer == "auto", "sign-up opened, joined and closed: " .. answer .. "; " .. state:sub(1, 40))
	end,
}

P.tournament_wait = {
	datamodel = "Server",
	run = function(ctx)
		if skipBattleRows(ctx, { "tournament_bracket", "tournament_champion", "tournament_flex" }) then
			return
		end
		local dev = devHook(ctx)
		local last
		local done = ctx.waitFor(function()
			last = decode(ctx, dev("tournament", "result"))
			return last ~= nil and (last.phase == "results" or last.champion ~= nil)
		end, EXPECT.tournamentSeconds, 2)
		local matches = last and last.matches or {}
		local played, total = 0, #matches
		for _, m in matches do
			if m.state == "done" or m.winner ~= nil then
				played += 1
			end
		end
		ctx.check("tournament_bracket", total >= 3, ("%d matches in the bracket, %d decided"):format(total, played), { matches = total, decided = played })
		ctx.check(
			"tournament_champion",
			done and last ~= nil and last.champion ~= nil,
			if done and last
				then ("champion %s after %.0f s"):format(tostring(last.champion), os.clock() - (ctx.state.tournamentStarted or os.clock()))
				else ("no champion yet (phase %s): call tournament_wait again"):format(last and last.phase or "?"),
			{ seconds = math.floor(os.clock() - (ctx.state.tournamentStarted or os.clock())) }
		)
		local player = firstPlayer()
		local reward = last and player and last.rewards and last.rewards[tostring(player.UserId)]
		if done then
			ctx.check(
				"tournament_flex",
				true,
				reward and ("placed %s, +%s Flex"):format(tostring(reward.place), tostring(reward.flex)) or "the player did not place (a regular won)"
			)
		end
	end,
}

P.server_console = {
	datamodel = "Server",
	run = function(ctx)
		local Console = ctx.use("console")
		local entries = console(ctx).entries
		Console.markPhases(entries, "[rbxtest] marker cutover", { "boot", "run" })
		ctx.add(Console.audit("console_server", entries, ctx.adapterJson("console-allowlist.json")))
		-- Regulars: no aisle corner may be cut off in the new world (the boot warning is the old venue's).
		local cutOff = 0
		for _, e in entries do
			if e.phase == "run" and e.message:find("aisle corners are cut off", 1, true) then
				cutOff += 1
			end
		end
		ctx.check(
			"regulars_no_cutoff",
			cutOff == 0,
			if cutOff == 0 then "no cut-off warning after the restart" else cutOff .. " cut-off warnings after the restart",
			{ warnings = cutOff }
		)
		local connection = ctx.state.console.connection
		if connection then
			connection:Disconnect()
		end
		ctx.state.console = nil
	end,
}

-- Client ----------------------------------------------------------------------------------------------------------

P.client_world = {
	datamodel = "Client",
	run = function(ctx)
		local Players = service("Players")
		local CollectionService = service("CollectionService")
		local player = Players.LocalPlayer
		console(ctx) -- prints the client's "marker cutover" the first time

		-- The first-session hint points at the nearest free solo cabinet (a beacon the client sets in Studio).
		local got = ctx.waitFor(function()
			local target = player:GetAttribute("FirstHintTarget")
			return type(target) == "string" and target ~= ""
		end, 15, 0.5)
		local target = player:GetAttribute("FirstHintTarget")
		local gameType
		for _, model in CollectionService:GetTagged("GameStation") do
			if model.Name == target then
				gameType = model:GetAttribute("GameType")
			end
		end
		ctx.check("hint_client", got and gameType == EXPECT.firstHintType, ("FirstHint targets '%s' (%s)"):format(tostring(target), tostring(gameType)))

		-- The client finds the wheel by tag.
		local wheel = CollectionService:GetTagged("VenueWheel")[1]
		local prompt = wheel and wheel:FindFirstChildWhichIsA("ProximityPrompt", true)
		ctx.check(
			"wheel_client",
			prompt ~= nil and (prompt.ActionText .. " / " .. prompt.ObjectText) == EXPECT.wheelPrompt,
			wheel and ("found at %s"):format(tostring(wheel:GetPivot().Position)) or "no VenueWheel tag on the client"
		)

		-- Assets: everything the venue refers to loads.
		local Assets = ctx.use("assets")
		local venue = workspace:FindFirstChild("Venue")
		if venue then
			local collected = Assets.collect(venue)
			local loaded = Assets.preload(collected.holders, { contentProvider = service("ContentProvider") }, 200, os.clock)
			ctx.add(Assets.audit("assets", collected, loaded))
		end

		-- The zone grade: the Prize Hall wears the dark look with a warmer tint, like the loop.
		local Lighting = service("Lighting")
		local function floorOf(zone: string): BasePart?
			local z = venue and venue.Zones and venue.Zones:FindFirstChild("BO_" .. zone)
			return z and z:FindFirstChild("Floor")
		end
		local startRoot = rootOf(player)
		local spawnAt = startRoot and startRoot.CFrame
		local function standAt(part: BasePart?)
			local root = rootOf(player)
			if root and part then
				root.CFrame = CFrame.new(part.Position + Vector3.new(0, 5, 0))
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end
		standAt(floorOf("PrizeHall"))
		task.wait(3)
		local hall = { brightness = Lighting.Brightness, ambient = Lighting.Ambient }
		standAt(floorOf("EntrancePlaza")) -- the plain Arcade look (the Video Alley has a near-black grade of its own since VR8)
		task.wait(3)
		local loop = { brightness = Lighting.Brightness, ambient = Lighting.Ambient }
		local function warmth(c: Color3): number
			return c.R - c.B
		end
		local function luminance(c: Color3): number
			return 0.2126 * c.R + 0.7152 * c.G + 0.0722 * c.B
		end
		local warmerBy = warmth(hall.ambient) - warmth(loop.ambient)
		ctx.check(
			"zone_grade",
			math.abs(hall.brightness - loop.brightness) <= EXPECT.hallBrightnessTolerance
				and hall.brightness <= EXPECT.loopBrightnessMax
				and loop.brightness <= EXPECT.loopBrightnessMax
				and warmerBy >= EXPECT.hallWarmerBy
				and luminance(hall.ambient) <= EXPECT.hallAmbientMaxLuminance,
			("Prize Hall brightness %.2f (ambient %s, %.2f warmer than the loop), arcade loop %.2f (ambient %s): both dark"):format(
				hall.brightness,
				tostring(hall.ambient),
				warmerBy,
				loop.brightness,
				tostring(loop.ambient)
			),
			{ hallBrightness = hall.brightness, loopBrightness = loop.brightness, hallWarmerBy = warmerBy, hallAmbientLuminance = luminance(hall.ambient) }
		)
		local backRoot = rootOf(player)
		if spawnAt and backRoot then
			backRoot.CFrame = spawnAt
		end

		-- The wheel, spun through the remote the client uses.
		local remote = game.ReplicatedStorage:FindFirstChild("Remotes") and game.ReplicatedStorage.Remotes:FindFirstChild("SpinWheel")
		for i, id in EXPECT.wheelIds do
			if not remote then
				ctx.check("wheel_" .. id, false, "no Remotes.SpinWheel")
			else
				if i > 1 then
					task.wait(3.3) -- the server's short cooldown after a spin
				end
				local ok, success, message = pcall(function()
					return remote:InvokeServer(id)
				end)
				ctx.check(
					"wheel_" .. id,
					ok and success == true,
					ok and ("spin returned %s %s"):format(tostring(success), tostring(message or "")) or tostring(success)
				)
			end
		end

		-- Performance at the worst views, a few seconds each.
		local Perf = ctx.use("perf")
		local camera = workspace.CurrentCamera
		local spots = {}
		local spawnPart = venue and venue.Lobby and venue.Lobby:FindFirstChild("Spawn")
		if spawnPart then
			table.insert(spots, { name = "spawn", from = spawnPart.Position + Vector3.new(0, 6, 0), to = spawnPart.Position + Vector3.new(0, 6, -60) })
		end
		local plaza = floorOf("EntrancePlaza")
		if plaza then
			table.insert(spots, { name = "plaza", from = plaza.Position + Vector3.new(0, 6, 20), to = plaza.Position + Vector3.new(0, 6, -40) })
		end
		local arenaModel = venue and venue.Arcade:FindFirstChild("MogArena") -- gone while the stadium is off (R-0068)
		local wide = arenaModel and arenaModel.CameraSpots:FindFirstChild("CameraSpot_Wide")
		local stage = arenaModel and arenaModel:FindFirstChild("Stage")
		if wide and stage then
			table.insert(spots, { name = "arena_wide", from = wide.Position, to = stage:GetPivot().Position })
		end
		local rows = Perf.sample(spots, { seconds = EXPECT.perfSeconds, settle = 1 }, {
			camera = camera,
			heartbeat = service("RunService").Heartbeat,
			stats = service("Stats"),
			wait = task.wait,
			cframe = CFrame.lookAt,
			scriptable = Enum.CameraType.Scriptable,
		})
		camera.CameraType = Enum.CameraType.Custom
		ctx.add(Perf.audit("perf", rows, { maxP95Ms = 50 }))
	end,
}

P.living = {
	datamodel = "Client",
	run = function(ctx)
		local Players = service("Players")
		local CollectionService = service("CollectionService")
		local player = Players.LocalPlayer
		console(ctx)
		local venue = workspace:FindFirstChild("Venue")
		local function floorOf(zone: string): BasePart?
			local z = venue and venue.Zones and venue.Zones:FindFirstChild("BO_" .. zone)
			return z and z:FindFirstChild("Floor")
		end
		local startRoot = rootOf(player)
		local spawnPart = venue and venue.Lobby and venue.Lobby:FindFirstChild("Spawn")
		-- the lobby's spawn, not wherever the player happens to stand (an earlier phase or a perf route may have moved them)
		local spawnAt = if spawnPart then CFrame.new(spawnPart.Position + Vector3.new(0, 4.5, 0)) else (startRoot and startRoot.CFrame)
		local Lighting = service("Lighting")
		local cfgLook = require(game.ReplicatedStorage.Shared.Config).ArcadeLook
		-- VR8: every graded zone wears its own tint (Config.ArcadeLook.RoomTints), within a hair of the configured brightness
		do
			local bad, seen, graded = {}, 0, 0
			for name, tintInfo in cfgLook.RoomTints do
				graded += 1 -- the count comes from the data: a room that leaves Config.ArcadeLook.RoomTints leaves this check too
				local floor = floorOf(name)
				local root = rootOf(player)
				if floor and root then
					root.CFrame = CFrame.new(floor.Position + Vector3.new(0, 5, 0))
					root.AssemblyLinearVelocity = Vector3.zero
					task.wait(2.2)
					seen += 1
					if math.abs(Lighting.Brightness - tintInfo.Brightness) > 0.05 then
						table.insert(bad, ("%s %.2f (want %.2f)"):format(name, Lighting.Brightness, tintInfo.Brightness))
					end
				else
					table.insert(bad, name .. " has no floor")
				end
			end
			local root = rootOf(player)
			if spawnAt and root then
				root.CFrame = spawnAt
			end
			ctx.check(
				"zone_grades",
				#bad == 0 and graded > 0 and seen == graded,
				("%d of %d graded rooms checked, each at its own brightness%s"):format(seen, graded, if #bad > 0 then ": " .. table.concat(bad, "; ") else ""),
				{ rooms = seen }
			)
		end
		-- The living venue (VR8): attract screens and the scoreboard mirrors are active after the cutover, in range only.
		do
			local cam = workspace.CurrentCamera
			local Cfg = require(game.ReplicatedStorage.Shared.Config)
			cam.CameraType = Enum.CameraType.Scriptable
			local function guisNamed(prefix: string): { SurfaceGui }
				local out = {}
				if venue then
					for _, d in venue:GetDescendants() do
						if d:IsA("SurfaceGui") and string.sub(d.Name, 1, #prefix) == prefix then
							table.insert(out, d)
						end
					end
				end
				return out
			end
			-- a Snake cabinet's screen
			local screenPart
			for _, model in CollectionService:GetTagged("GameStation") do
				local sc = model:GetAttribute("GameType") == "Snake" and model:FindFirstChild("Screen")
				if sc and sc:IsA("BasePart") then
					screenPart = sc
					break
				end
			end
			if screenPart then
				cam.CFrame = CFrame.lookAt(screenPart.Position + screenPart.CFrame.ZVector * 9 + Vector3.new(0, 1, 0), screenPart.Position)
				task.wait(2.5)
				local attract = guisNamed("Attract")
				local first = attract[1]
				local changes, last, perScreen = 0, nil, true
				local seen = {}
				for _, g in attract do
					seen[g.Parent] = (seen[g.Parent] or 0) + 1
					if seen[g.Parent] > 1 then
						perScreen = false
					end
				end
				local function signature(): string
					local parts = {}
					if first and first.Parent then
						for _, f in first.Back:GetChildren() do
							if f:IsA("Frame") and f.Visible then
								table.insert(parts, tostring(f.Position))
							end
						end
					end
					return table.concat(parts, ";")
				end
				local connection = service("RunService").Heartbeat:Connect(function()
					local now = signature()
					if last ~= nil and now ~= last then
						changes += 1
					end
					last = now
				end)
				task.wait(3)
				connection:Disconnect()
				local rate = changes / 3
				ctx.check(
					"attract_active",
					#attract >= 1 and #attract <= Cfg.ArcadeAttract.MaxScreens and perScreen and rate >= 2 and rate <= 10.5,
					("%d attract guis (pool %d), one per screen: %s, the scene changes %.1f times a second (limit 10)"):format(
						#attract,
						Cfg.ArcadeAttract.MaxScreens,
						tostring(perScreen),
						rate
					),
					{ guis = #attract, changesPerSecond = rate }
				)
			else
				ctx.check("attract_active", false, "no Snake cabinet with a Screen part on the client")
			end
			-- the arena scoreboard and ribbons copy the big screen
			local arenaForMirrors = venue and venue.Arcade:FindFirstChild("MogArena")
			local mirrorsModel = arenaForMirrors and arenaForMirrors:FindFirstChild("ScreenMirrors")
			local board = mirrorsModel and mirrorsModel:FindFirstChild("Scoreboard")
			if board and board:IsA("BasePart") then
				cam.CFrame = CFrame.lookAt(board.Position + Vector3.new(0, -20, 50), board.Position)
				task.wait(2.5)
				local mirrorGuis = guisNamed("Mirror")
				local source = venue.Arcade.MogArena.Screen.Display.ScreenGui
				local timer = source:FindFirstChild("Timer")
				local matches = 0
				for _, g in mirrorGuis do
					local label = g:FindFirstChild("Timer") or g:FindFirstChild("Line")
					if label and timer and string.find(label.Text, timer.Text, 1, true) then
						matches += 1
					end
				end
				ctx.check(
					"mirrors_active",
					#mirrorGuis >= 4 and #mirrorGuis <= 10 and matches == #mirrorGuis and timer ~= nil,
					("%d mirror guis (budget 10), %d show the big screen's timer '%s'"):format(#mirrorGuis, matches, timer and timer.Text or "?"),
					{ guis = #mirrorGuis, matching = matches }
				)
			elseif battlesHidden() then
				ctx.check("mirrors_active", true, "skipped (R-0068)")
			else
				ctx.check("mirrors_active", false, "no ScreenMirrors.Scoreboard in the arena")
			end
			-- the ceiling drift and the light shafts in the plaza
			local plazaFloor = floorOf("EntrancePlaza")
			local tagged = CollectionService:GetTagged("CeilingDrift")[1]
			local bar = tagged and tagged:FindFirstChildWhichIsA("BasePart")
			for _, d in if tagged then tagged:GetChildren() else {} do
				if d:IsA("BasePart") and string.find(d.Name, "_Bar1", 1, true) and plazaFloor and (d.Position - plazaFloor.Position).Magnitude < 60 then
					bar = d
					break
				end
			end
			if plazaFloor and bar then
				cam.CFrame = CFrame.lookAt(plazaFloor.Position + Vector3.new(0, 8, 30), plazaFloor.Position + Vector3.new(0, 26, 0))
				task.wait(1.5)
				local first = bar.CFrame
				local firstColor = bar.Color
				task.wait(6)
				local moved = (bar.Position - first.Position).Magnitude
				local turned = bar.CFrame ~= first
				local folderLS = workspace:FindFirstChild("LightShafts")
				local beamsOn, emittersOn, beamsAll, emittersAll = 0, 0, 0, 0
				for _, d in if folderLS then folderLS:GetDescendants() else {} do
					if d:IsA("Beam") then
						beamsAll += 1
						beamsOn += if d.Enabled then 1 else 0
					elseif d:IsA("ParticleEmitter") then
						emittersAll += 1
						emittersOn += if d.Enabled then 1 else 0
					end
				end
				ctx.check(
					"ambience_active",
					turned
						and beamsOn >= 1
						and beamsOn <= Cfg.LightShafts.BeamBudget
						and beamsAll <= Cfg.LightShafts.BeamBudget
						and emittersAll <= Cfg.LightShafts.EmitterBudget
						and emittersOn >= 1,
					("a Memphis bar moved %.2f studs (colour %s -> %s); %d of %d beams and %d of %d emitters are on in the plaza (budgets %d beams, %d emitters)"):format(
						moved,
						tostring(firstColor),
						tostring(bar.Color),
						beamsOn,
						beamsAll,
						emittersOn,
						emittersAll,
						Cfg.LightShafts.BeamBudget,
						Cfg.LightShafts.EmitterBudget
					),
					{ beamsOn = beamsOn, beams = beamsAll, emittersOn = emittersOn, emitters = emittersAll, moved = moved }
				)
			else
				ctx.check("ambience_active", false, "no CeilingDrift tag or no Memphis bar near the plaza on the client")
			end
			-- the sound beds: one manager, a few Sounds in the Mix SoundGroups, every id loads, nothing loud, a doorway blends two
			local homeFolder = game:GetService("SoundService"):FindFirstChild("VenueBeds")
			if spawnAt then
				cam.CFrame = CFrame.new(spawnAt.Position + Vector3.new(0, 4, 0))
				task.wait(6)
				local lobbyBed = homeFolder and homeFolder:FindFirstChild("MallMurmur")
				local lobbyUp = lobbyBed ~= nil and lobbyBed.Playing and lobbyBed.Volume > 0.001 and lobbyBed.Volume <= 0.1
				-- a doorway: just inside the lobby at the Arcade gate (z 130), where the mall and the arcade blend
				cam.CFrame = CFrame.new(Vector3.new(spawnAt.Position.X, spawnAt.Position.Y + 4, 134))
				task.wait(6)
				-- R-0080: the beds play through a SoundGroup of client/Sfx (SoundService.Mix: Ambience, or Music for a music bed), not through
				-- a group of their own inside VenueBeds; `groups` counts the beds routed to one of those.
				local mixFolder = game:GetService("SoundService"):FindFirstChild("Mix")
				local sounds, groups, names, loaded, loud = 0, 0, {}, 0, 0
				for _, d in if homeFolder then homeFolder:GetDescendants() else {} do
					if d:IsA("Sound") then
						sounds += 1
						table.insert(names, ("%s=%.3f%s"):format(d.Name, d.Volume, if d.IsLoaded then "" else "(loading)"))
						loaded += if d.IsLoaded and d.TimeLength > 5 then 1 else 0
						loud += if d.Volume > 0.1 then 1 else 0
						if d.SoundGroup ~= nil and mixFolder ~= nil and d.SoundGroup.Parent == mixFolder then
							groups += 1
						end
					end
				end
				ctx.check(
					"audio_beds",
					lobbyUp and sounds >= 2 and sounds <= Cfg.VenueAudio.MaxBeds and groups == sounds and loaded == sounds and loud == 0,
					("at the spawn the mall bed plays %s; at the arcade gate %d beds (budget %d), %d in the Mix SoundGroups, %d of %d loaded with a length over 5 s, none louder than 0.1: %s"):format(
						tostring(lobbyUp),
						sounds,
						Cfg.VenueAudio.MaxBeds,
						groups,
						loaded,
						sounds,
						table.concat(names, ", ")
					),
					{ beds = sounds, groups = groups, loaded = loaded }
				)
			else
				ctx.check("audio_beds", false, "no spawn position")
			end
			-- far from everything: nothing is drawn
			if spawnAt then
				cam.CFrame = spawnAt + Vector3.new(0, 300, 0)
				task.wait(2.5)
				local left = #guisNamed("Attract") + #guisNamed("Mirror")
				local lit = 0
				for _, d in workspace:FindFirstChild("LightShafts") and workspace.LightShafts:GetDescendants() or {} do
					if (d:IsA("Beam") or d:IsA("ParticleEmitter")) and d.Enabled then
						lit += 1
					end
				end
				local restPose = bar and bar.CFrame
				task.wait(1)
				ctx.check(
					"living_range",
					left == 0 and lit == 0 and (not bar or bar.CFrame == restPose),
					("%d attract or mirror guis and %d beams or emitters on 300 studs above the spawn (must be 0); the Memphis shape rests"):format(left, lit),
					{ guis = left, lit = lit }
				)
			end
			cam.CameraType = Enum.CameraType.Custom
		end
	end,
}

P.mog_beats = {
	datamodel = "Client",
	run = function(ctx)
		local Console = ctx.use("console")
		local logService = service("LogService")
		console(ctx) -- the console audit of this stretch starts here when no earlier client phase attached it
		if skipBattleRows(ctx, { "mog_beats" }) then
			return
		end
		local pattern = "%[MogCutscene%] (%S+) at ([%d%.]+) %(planned ([%d%.]+), ([%+%-]?%d+) ms%)"
		local beats = {}
		local function read()
			local entries = Console.snapshot(logService)
			local start = 1
			for i, e in entries do
				if e.message:find("[rbxtest] marker mog", 1, true) then
					start = i
				end
			end
			beats = Adapter.lastBeatRun(Console.extract(table.move(entries, start, #entries, 1, {}), pattern))
			local last = beats[#beats]
			return last ~= nil and EXPECT.beatFinal[last[1]] == true
		end
		-- Bounded: the call tool gives up near 60 s and then no row is filed, so a battle that is still running gets a FAIL row with the
		-- reason after beatWaitSeconds, and the call is made again.
		local began = os.clock()
		ctx.waitFor(read, EXPECT.beatWaitSeconds, 1)
		read()
		local ok, detail, numbers = Adapter.beatsVerdict(beats, os.clock() - began)
		ctx.check("mog_beats", ok, detail, numbers)
	end,
}

P.aura_return = {
	datamodel = "Server",
	run = function(ctx)
		if skipBattleRows(ctx, { "mog_return" }) then
			return
		end
		local dev = devHook(ctx)
		local state
		local home = ctx.waitFor(function()
			state = decode(ctx, dev("aura", "state"))
			return state ~= nil and state.layout == nil and state.inRing == nil and state.held == 0 and state.standIns == 0
		end, 40, 1)
		task.wait(2) -- two seconds after the return, the player stands on the floor
		state = decode(ctx, dev("aura", "state")) or state
		local before = parsePoint(ctx.state.auraHome)
		local now = parsePoint(tostring(dev("aura", "where")))
		local away = if before and now then distance(before, now) else math.huge
		local dropY = if before and now then math.abs(now[2] - before[2]) else math.huge
		ctx.check(
			"mog_return",
			home and away < 4 and dropY < 1.5 and state ~= nil and state.standIns == 0 and state.held == 0,
			("back %.1f studs from where they stood (height off by %.1f), %s stand-ins, %s rings held"):format(
				away,
				dropY,
				tostring(state and state.standIns),
				tostring(state and state.held)
			)
		)
	end,
}

-- Attaches the client console right after boot, so console_client audits the whole stretch (the first client phase used to do it, and a
-- stretch whose first client phase is its last had nothing to audit).
P.client_attach = {
	datamodel = "Client",
	run = function(ctx)
		console(ctx)
		ctx.check(
			"client_attached",
			ctx.state.console ~= nil,
			"client console attached right after boot (marker cutover printed): console_client audits from here"
		)
	end,
}

P.client_console = {
	datamodel = "Client",
	run = function(ctx)
		local Console = ctx.use("console")
		local state = console(ctx)
		local entries = state.entries
		local windowRow = Adapter.consoleWindowRow(state.attachedBy)
		if windowRow then
			ctx.add(windowRow)
		else
			Console.markPhases(entries, "[rbxtest] marker cutover", { "boot", "run" })
			ctx.add(Console.audit("console_client", entries, ctx.adapterJson("console-allowlist.json")))
		end
		local connection = ctx.state.console.connection
		if connection then
			connection:Disconnect()
		end
		ctx.state.console = nil
	end,
}

Adapter.bumperRows = bumperRows -- the bumper rink rows, run alone by scripts/studio (P3 build note)
Adapter.baselineLayout = BASELINE_LAYOUT -- read by tests/specs/rehearsal-baseline.spec.luau
Adapter.expect = EXPECT -- read by tests/specs/adapters.spec.luau, which keeps these numbers in step with the game's data

return Adapter
