--!nonstrict
-- The playtest rig's L5 phases for one REAL Studio client (R-0054 criterion 2 as reworded by Daniel on 2026-11-18, docs/cards/playtest-rig.md
-- P2): the Studio MCP cannot start the Test tab's local server with more clients (docs/studio-gotchas.md), so more than one player is
-- exercised on the fakes (tests/scenarios/rig_l5.scenario.luau, 2 to 4 players, `lune run tests/run rig_l5`) and the engine facts that a
-- fake cannot show are checked here with the one real player: that the remotes really reach the client, that a real character really sits
-- and stands, and that the server's state is what the client was told. Asserts are server state through DevCommands plus what the client
-- received; no screenshots.
--
-- Order: l5_join (Server) -> l5_listen (Client) -> l5_sit (Server) -> l5_leave (Server) -> l5_results (Client)
--        -> l5_tournament_start, l5_tournament_wait (Server: the rehearsal's own, run as suite "rehearsal")
--        -> l5_console (Server), l5_console_client (Client)
-- The solo cabinet stands in for "play a match": it starts on sitting; the result reaches the client when the player leaves it (no tickets:
-- a left Snake pays nothing, the payouts of finished matches are the L2 half).

local Adapter = { phases = {} }
local P = Adapter.phases

local function service(name: string): any
	return game:GetService(name)
end

local function decode(ctx, text: any): any
	local ok, value = pcall(ctx.json.decode, tostring(text))
	return if ok then value else nil
end

local function devHook(): any
	local hook = service("ServerStorage"):FindFirstChild("DevCommands")
	assert(hook, "no ServerStorage.DevCommands: is this a playtest of the game, and is the Server datamodel selected?")
	return function(...)
		return hook:Invoke(...)
	end
end

local function firstPlayer(): Player?
	return service("Players"):GetPlayers()[1]
end

local function humanoidOf(player: Player?): Humanoid?
	local character = player and player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function stationOf(gameType: string): Model?
	local models = {}
	for _, m in service("CollectionService"):GetTagged("GameStation") do
		if m:GetAttribute("GameType") == gameType then
			table.insert(models, m)
		end
	end
	table.sort(models, function(a, b)
		return a.Name < b.Name
	end)
	return models[1]
end

-- A server-side stand-up does not free a character whose physics a client owns, so each step starts from a fresh character.
local function freshCharacter(ctx, dev: any, player: Player)
	dev("stand")
	local loadable: any = player
	loadable:LoadCharacter()
	ctx.waitFor(function()
		local h = humanoidOf(player)
		return h ~= nil
			and h.SeatPart == nil
			and player.Character ~= nil
			and player.Character:FindFirstChild("HumanoidRootPart") ~= nil
			and player:GetAttribute("InGame") ~= true
	end, 8, 0.1)
	task.wait(0.5)
end

P.l5_join = {
	datamodel = "Server",
	run = function(ctx)
		ctx.rt.openRelay()
		local hooked = ctx.waitFor(function()
			return service("ServerStorage"):FindFirstChild("DevCommands") ~= nil
		end, 40)
		ctx.check("l5_hook", hooked, if hooked then "DevCommands is up" else "no ServerStorage.DevCommands after 40 s")
		if not hooked then
			return
		end
		local dev = devHook()
		local player
		local ready = ctx.waitFor(function()
			player = firstPlayer()
			return player ~= nil
				and player.Character ~= nil
				and player.Character:FindFirstChild("HumanoidRootPart") ~= nil
				and player:GetAttribute("Tickets") ~= nil
		end, 40)
		ctx.check(
			"l5_join_player",
			ready,
			if ready then "a real client joined, with a character and a loaded profile" else "no player with a loaded profile after 40 s"
		)
		if not ready then
			return
		end
		ctx.check(
			"l5_players",
			#service("Players"):GetPlayers() == 1,
			("%d real player(s) in this local server; more are on the fakes (tests/scenarios/rig_l5.scenario.luau)"):format(#service("Players"):GetPlayers())
		)
		dev("resetProfile")
		task.wait(0.5)
		local state = decode(ctx, dev("botstate"))
		ctx.check(
			"l5_join_profile",
			state ~= nil and state.tickets == 20,
			("profile reset to a new player: tickets %s"):format(tostring(state and state.tickets)),
			{ tickets = state and state.tickets or -1 }
		)
		ctx.check("l5_join_free", state ~= nil and not state.seated and not state.inGame, "the player starts standing and not in a game")
		ctx.state.l5 = { console = true }
		local Console = ctx.use("console")
		local logService = service("LogService")
		local entries = Console.snapshot(logService)
		ctx.state.l5console = { entries = entries, connection = Console.attach(logService, entries) }
	end,
}

-- Client: remembers what the server tells this client from here on.
P.l5_listen = {
	datamodel = "Client",
	report = false,
	run = function(ctx)
		local remotes = service("ReplicatedStorage"):WaitForChild("Remotes")
		local got = { stationState = {}, matchStart = {}, matchResult = {} }
		ctx.state.l5got = got
		for name, list in { StationState = got.stationState, MatchStart = got.matchStart, MatchResult = got.matchResult } do
			remotes:WaitForChild(name).OnClientEvent:Connect(function(payload)
				table.insert(list, payload)
			end)
		end
		ctx.note("listening to StationState, MatchStart and MatchResult")
	end,
}

P.l5_sit = {
	datamodel = "Server",
	run = function(ctx)
		local dev = devHook()
		local player = firstPlayer()
		freshCharacter(ctx, dev, player)

		-- a two-seat table with one player: seated and waiting, no match, the seat taken
		local tableModel = stationOf("FourInRow")
		ctx.check("l5_sit_table_exists", tableModel ~= nil, if tableModel then "table " .. tableModel.Name else "no FourInRow station")
		if tableModel then
			local answer = tostring(dev("seat", tableModel.Name, 1))
			local h = humanoidOf(player)
			local seated = ctx.waitFor(function()
				return h ~= nil and h.SeatPart ~= nil and h.SeatPart.Parent == tableModel
			end, 4, 0.25)
			ctx.check("l5_sit_table", seated and answer == "seated", ("%s: seat answer '%s', seated %s"):format(tableModel.Name, answer, tostring(seated)))
			local prompt = tableModel:FindFirstChild("Seat1") and tableModel.Seat1:FindFirstChild("SitPrompt")
			ctx.check("l5_sit_prompt_off", prompt ~= nil and prompt.Enabled == false, "the taken seat's prompt is off while someone sits there")
			local other = tableModel:FindFirstChild("Seat2") and tableModel.Seat2:FindFirstChild("SitPrompt")
			ctx.check("l5_sit_other_prompt_on", other ~= nil and other.Enabled == true, "the free seat's prompt stays on")
			ctx.check(
				"l5_sit_no_match_alone",
				player:GetAttribute("InGame") == true and tableModel:GetAttribute("MatchId") == nil,
				"one player at a two-seat table waits: InGame set, no match yet"
			)
			freshCharacter(ctx, dev, player)
			ctx.check(
				"l5_sit_table_freed",
				prompt ~= nil and prompt.Enabled == true and tableModel.Seat1.Occupant == nil,
				"standing up frees the seat and turns the prompt back on"
			)
		end

		-- a solo cabinet: the match starts on sitting
		local cabinet = stationOf("Snake")
		ctx.check("l5_sit_cabinet_exists", cabinet ~= nil, if cabinet then "cabinet " .. cabinet.Name else "no Snake station")
		if cabinet then
			ctx.state.l5cabinet = cabinet.Name
			local answer = tostring(dev("seat", cabinet.Name))
			local playing = ctx.waitFor(function()
				local h = humanoidOf(player)
				return player:GetAttribute("InGame") == true and h ~= nil and h.SeatPart ~= nil
			end, 6, 0.25)
			ctx.check("l5_match_started", playing, ("%s: seat answer '%s', in game %s"):format(cabinet.Name, answer, tostring(playing)))
			task.wait(3) -- the match runs for a few seconds
			local state = decode(ctx, dev("botstate"))
			ctx.check("l5_match_running", state ~= nil and state.seated and state.inGame, "still seated and in game 3 s later")
		end
	end,
}

P.l5_leave = {
	datamodel = "Server",
	run = function(ctx)
		local dev = devHook()
		local player = firstPlayer()
		local name = ctx.state.l5cabinet
		ctx.check("l5_leave_ready", name ~= nil, if name then "leaving " .. name else "l5_sit did not run")
		if not name then
			return
		end
		local before = decode(ctx, dev("botstate"))
		local answer = tostring(dev("stand"))
		-- the engine frees the seat when the server stands the player up; the character may still be welded (client physics)
		local freed = ctx.waitFor(function()
			return player:GetAttribute("InGame") ~= true
		end, 5, 0.1)
		ctx.check("l5_leave_ingame_cleared", freed, "InGame clears after the stand-up (answer " .. answer .. ")")
		local model
		for _, m in service("CollectionService"):GetTagged("GameStation") do
			if m.Name == name then
				model = m
			end
		end
		local prompt = model and model:FindFirstChild("Seat1") and model.Seat1:FindFirstChild("SitPrompt")
		ctx.check("l5_leave_prompt_back", prompt ~= nil and prompt.Enabled == true, "the cabinet's prompt is on again (no orphan seat)")
		freshCharacter(ctx, dev, player)
		local after = decode(ctx, dev("botstate"))
		ctx.check(
			"l5_leave_free",
			after ~= nil and not after.seated and not after.inGame and (after.walkSpeed or 0) > 0,
			"after a fresh character the player is standing, out of game and can walk"
		)
		ctx.check(
			"l5_leave_tickets",
			before ~= nil and after ~= nil and after.tickets == before.tickets,
			("a left cabinet pays nothing: tickets %s then %s"):format(tostring(before and before.tickets), tostring(after and after.tickets))
		)
	end,
}

P.l5_results = {
	datamodel = "Client",
	run = function(ctx)
		local got = ctx.state.l5got
		ctx.check("l5_results_listened", got ~= nil, if got then "listening since l5_listen" else "run l5_listen before l5_sit")
		if not got then
			return
		end
		local states = {}
		for _, s in got.stationState do
			table.insert(states, tostring(type(s) == "table" and s.state))
		end
		ctx.check(
			"l5_client_station_states",
			table.find(states, "waiting") ~= nil or table.find(states, "playing") ~= nil,
			"the client was told: " .. table.concat(states, ",")
		)
		-- A left table sends StationState "none"; a finished match is closed by its MatchResult alone (StationService.endMatch), so the
		-- cabinet's end is asserted below, not as a state.
		local sawWaiting, noneAfterWaiting = false, false
		for _, state in states do
			if state == "waiting" then
				sawWaiting = true
			elseif state == "none" and sawWaiting then
				noneAfterWaiting = true
			end
		end
		ctx.check("l5_client_station_cleared", noneAfterWaiting, "the table's 'waiting' was followed by 'none' when the player stood up")
		local start = got.matchStart[#got.matchStart]
		ctx.check(
			"l5_client_match_start",
			start ~= nil and start.gameType == "Snake" and start.you == 1,
			start and ("MatchStart: %s, seat %s, seed %s"):format(tostring(start.gameType), tostring(start.you), tostring(start.seed))
				or "no MatchStart reached the client"
		)
		local result = got.matchResult[#got.matchResult]
		ctx.check(
			"l5_client_match_result",
			result ~= nil,
			result and ("MatchResult: title '%s', tickets %s"):format(tostring(result.title), tostring(result.tickets)) or "no MatchResult reached the client"
		)
		ctx.check("l5_client_result_unpaid", result ~= nil and (result.tickets or 0) == 0, "a left cabinet's result pays 0")
	end,
}

P.l5_console = {
	datamodel = "Server",
	run = function(ctx)
		local Console = ctx.use("console")
		local state = ctx.state.l5console
		ctx.check("l5_console_state", state ~= nil, if state then "console captured since l5_join" else "l5_join did not run")
		if not state then
			return
		end
		local own = {}
		for _, e in state.entries do
			if not string.find(e.message, "sabuiltin_Assistant", 1, true) then -- the Studio MCP's own plugin warnings, not the game's
				table.insert(own, e)
			end
		end
		ctx.add(Console.audit("l5_console_server", own, ctx.adapterJson("console-allowlist.json")))
		if state.connection then
			state.connection:Disconnect()
		end
		ctx.state.l5console = nil
	end,
}

P.l5_console_client = {
	datamodel = "Client",
	run = function(ctx)
		local Console = ctx.use("console")
		local entries = {}
		for _, e in Console.snapshot(service("LogService")) do
			if not string.find(e.message, "sabuiltin_Assistant", 1, true) then -- the Studio MCP's own plugin warnings, not the game's
				table.insert(entries, e)
			end
		end
		ctx.add(Console.audit("l5_console_client", entries, ctx.adapterJson("console-allowlist.json")))
	end,
}

return Adapter
