--!nonstrict
-- The playtest rig's bot player (R-0054 criterion 3, docs/cards/playtest-rig.md P3): one loop per seed, run in the Client datamodel of a
-- playtest, that plays the way a player does where a real path exists and uses a dev hook only to skip waiting. A loop (Rig.plan(seed)):
-- reset the profile (new, mid or rich start), then 2 or 3 solo cabinets (teleport next to it, sit, play with seed-made noise through the
-- real ArcadeInput remote, leave through the real LeaveSeat remote), a wheel spin through the real SpinWheel function, the goals
-- (QuestRequest) and the daily gift (GiftClaim) through their real remotes, the five menus opened through the real Menus module (the
-- DevOpenMenu attribute) and, on even seeds, a casual aura battle won against the practice bot. After every step the detectors run
-- (tests/adapters/rig_common.luau): no progress for 20 s (stuck), still seated or InGame or a frozen character (softlock), a window with
-- nothing in it (empty panel), a window off the screen's centre or a label off its button's centre (off-centre), console errors that are
-- not on the allowlist. Each finding takes one capture of the game view (CaptureService, the P1 mechanism); scripts/rig/run.py copies
-- the PNGs next to the report.
--
-- Not done by the bot (stated in every report): sitting through the real ProximityPrompt (a server cannot press it and a client cannot
-- be pressed through the MCP without input), clicking the Goals and Gift buttons (the panels are driven through their remotes and read
-- through server state, not opened), real arcade play (the inputs are noise, so no cabinet pays a prize), walking with the
-- nav graph (the bot teleports next to the cabinet).
--
-- Phases: bot_open (Server: the relay and the RbxtestRig function the bot's dev calls go through, Studio playtest only),
-- bot_start (Client: starts the seeds in a thread; options.seeds = { 1, 2, 3 }), bot_read (Client: waits for them and says how they went),
-- bot_console (Server: the server's console against the allowlist), bot_close (Server: removes the function).

local kit = game:GetService("ReplicatedStorage"):WaitForChild("RbxtestKit")
local Rig = require(kit:WaitForChild("rig_common"):Clone())

local Adapter = { phases = {} }
local P = Adapter.phases

local SOLO_GAMES = { "Snake", "SnackDrop", "BasketToss", "RunEscape", "FizzFloat" }
local ALLOWED_DEV = {
	seat = true,
	stand = true,
	teleport = true,
	tickets = true,
	resetProfile = true,
	mog = true,
	aura = true,
	gift = true,
	quest = true,
	menu = true,
	botstate = true,
	state = true,
	forceRarity = true,
}
local RIG_FUNCTION = "RbxtestRig"

local function service(name: string): any
	return game:GetService(name)
end

local function decode(ctx, text: any): any
	local ok, value = pcall(ctx.json.decode, tostring(text))
	return if ok then value else nil
end

-- Server ---------------------------------------------------------------------------------------------------------------------

P.bot_open = {
	datamodel = "Server",
	run = function(ctx)
		local RS = service("ReplicatedStorage")
		ctx.rt.openRelay()
		local hooked = ctx.waitFor(function()
			return service("ServerStorage"):FindFirstChild("DevCommands") ~= nil
		end, 40)
		ctx.check("bot_hook", hooked, if hooked then "DevCommands is up" else "no ServerStorage.DevCommands after 40 s")
		if not hooked then
			return
		end
		local player
		local ready = ctx.waitFor(function()
			player = service("Players"):GetPlayers()[1]
			return player ~= nil
				and player.Character ~= nil
				and player.Character:FindFirstChild("HumanoidRootPart") ~= nil
				and player:GetAttribute("Tickets") ~= nil
		end, 40)
		ctx.check("bot_player", ready, if ready then "player, character and profile are ready" else "no player with a loaded profile after 40 s")
		if not ready then
			return
		end
		local hook = service("ServerStorage").DevCommands
		local old = RS:FindFirstChild(RIG_FUNCTION)
		if old then
			old:Destroy()
		end
		local fn = Instance.new("RemoteFunction")
		fn.Name = RIG_FUNCTION
		fn.OnServerInvoke = function(_caller, kind, command, ...)
			if kind == "stations" then -- the names of the stations of one game type, sorted (the client only has the ones streamed in)
				local names = {}
				for _, m in service("CollectionService"):GetTagged("GameStation") do
					if m:GetAttribute("GameType") == command then
						table.insert(names, m.Name)
					end
				end
				table.sort(names)
				return table.concat(names, ",")
			end
			if kind ~= "dev" or type(command) ~= "string" or not ALLOWED_DEV[command] then
				return "refused " .. tostring(command)
			end
			local ok, answer = pcall(hook.Invoke, hook, command, ...) -- the commands fall back to the first player: the only one
			return if ok then tostring(answer) else "error: " .. tostring(answer)
		end
		fn.Parent = RS
		ctx.state.botConsole = nil
		local Console = ctx.use("console")
		local logService = service("LogService")
		local entries = Console.snapshot(logService)
		ctx.state.botConsole = { entries = entries, connection = Console.attach(logService, entries) }
		ctx.check(
			"bot_function",
			RS:FindFirstChild(RIG_FUNCTION) ~= nil,
			"ReplicatedStorage." .. RIG_FUNCTION .. " is the bot's way to the dev hooks (Studio playtest only; nothing in src/)"
		)
	end,
}

P.bot_console = {
	datamodel = "Server",
	run = function(ctx)
		local Console = ctx.use("console")
		local state = ctx.state.botConsole
		ctx.check("console_state", state ~= nil, if state then "console captured since bot_open" else "bot_open did not run")
		if not state then
			return
		end
		local own = {}
		for _, e in state.entries do
			if not string.find(e.message, "sabuiltin_Assistant", 1, true) then -- the Studio MCP's own plugin warnings, not the game's
				table.insert(own, e)
			end
		end
		ctx.add(Console.audit("console_server", own, ctx.adapterJson("console-allowlist.json")))
		if state.connection then
			state.connection:Disconnect()
		end
		ctx.state.botConsole = nil
	end,
}

P.bot_close = {
	datamodel = "Server",
	run = function(ctx)
		local fn = service("ReplicatedStorage"):FindFirstChild(RIG_FUNCTION)
		if fn then
			fn:Destroy()
		end
		ctx.check("bot_closed", service("ReplicatedStorage"):FindFirstChild(RIG_FUNCTION) == nil, "the bot's function is gone")
	end,
}

-- Client ---------------------------------------------------------------------------------------------------------------------

-- The capture of the game view a finding carries: { id = rbxtemp number, ms = epoch ms when it came back }.
local function shot(): any
	local done, id = false, nil
	local ok = pcall(function()
		service("CaptureService"):CaptureScreenshot(function(contentId)
			id = tonumber(string.match(tostring(contentId), "(%d+)$"))
			done = true
		end)
	end)
	if not ok then
		return nil
	end
	local waited = 0
	while not done and waited < 3 do
		task.wait(0.05)
		waited += 0.05
	end
	if not id then
		return nil
	end
	return { id = id, ms = DateTime.now().UnixTimestampMillis }
end

local function visibleChain(o: Instance, root: Instance): boolean
	local p = o
	while p and p ~= root do
		if p:IsA("GuiObject") and not p.Visible then
			return false
		end
		if p:IsA("LayerCollector") and not p.Enabled then
			return false
		end
		p = p.Parent
	end
	return true
end

-- Reads the windows on screen: { panels = { { name, w, h, texts, images, buttons } }, rects = { { name, kind, cx, cy, ... } }, viewport }.
-- A window is a visible GuiObject child of an enabled ScreenGui that is at least 200 x 50 px (a banner counts), is not the full screen and is a Frame
-- or ImageLabel (HUD chips and toasts are smaller or are TextLabels); only the ScreenGuis in `only` when given.
local function scanUi(pg: Instance, viewport: Vector2, only: { string }?)
	local panels, rects = {}, {}
	for _, gui in pg:GetChildren() do
		if gui:IsA("ScreenGui") and gui.Enabled and not string.find(gui.Name, "Rbxtest", 1, true) and (not only or table.find(only, gui.Name)) then
			for _, win in gui:GetChildren() do
				if win:IsA("GuiObject") and win.Visible and (win:IsA("ImageLabel") or (win:IsA("Frame") and win.BackgroundTransparency < 0.99)) then
					local size = win.AbsoluteSize
					if size.X >= 200 and size.Y >= 50 and not (size.X >= viewport.X - 4 and size.Y >= viewport.Y - 4) then
						local texts, images, buttons = 0, 0, 0
						for _, d in win:GetDescendants() do
							if d:IsA("GuiObject") and visibleChain(d, win) then
								if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and d.TextTransparency < 1 then
									texts += 1
								elseif (d:IsA("ImageLabel") or d:IsA("ImageButton")) and d.Image ~= "" and d.ImageTransparency < 1 then
									images += 1
								elseif d:IsA("ViewportFrame") then
									images += 1
								end
								if d:IsA("GuiButton") then
									buttons += 1
								end
							end
						end
						local pos = win.AbsolutePosition
						table.insert(panels, {
							name = gui.Name .. "/" .. win.Name,
							w = math.floor(size.X),
							h = math.floor(size.Y),
							texts = texts,
							images = images,
							buttons = buttons,
						})
						table.insert(
							rects,
							{ name = gui.Name .. "/" .. win.Name, kind = "window", cx = pos.X + size.X / 2, cy = pos.Y + size.Y / 2, w = size.X, h = size.Y }
						)
						-- labels inside a button: the label's centre against the button's
						for _, d in win:GetDescendants() do
							if
								d:IsA("TextLabel")
								and d.Text ~= ""
								and d.Parent
								and d.Parent:IsA("GuiButton")
								and d.TextXAlignment == Enum.TextXAlignment.Center
								and visibleChain(d, win)
							then
								local lp, ls, bp, bs = d.AbsolutePosition, d.AbsoluteSize, d.Parent.AbsolutePosition, d.Parent.AbsoluteSize
								if ls.X >= bs.X * 0.6 and ls.Y >= bs.Y * 0.6 then -- a small tag placed on purpose is not a label that should fill its button
									table.insert(rects, {
										name = d.Parent.Name .. "/" .. d.Name,
										kind = "label",
										cx = lp.X + ls.X / 2,
										cy = lp.Y + ls.Y / 2,
										parentCx = bp.X + bs.X / 2,
										parentCy = bp.Y + bs.Y / 2,
									})
								end
							end
						end
					end
				end
			end
		end
	end
	return { panels = panels, rects = rects, viewport = { x = viewport.X, y = viewport.Y } }
end

local function runSeeds(ctx, run: string, seeds: { number }, store: StringValue)
	local Players = service("Players")
	local RS = service("ReplicatedStorage")
	local LogService = service("LogService")
	local Audit = ctx.use("audit")
	local Console = ctx.use("console")
	local allowlist = ctx.adapterJson("console-allowlist.json")
	local player = Players.LocalPlayer
	local pg = player:WaitForChild("PlayerGui")
	local remotes = RS:WaitForChild("Remotes")
	local rigFunction = RS:WaitForChild(RIG_FUNCTION, 10)
	local started = {}
	local summary = { seeds = 0, crashes = 0, findings = 0, rows = {} }

	local function dev(command: string, ...)
		return rigFunction:InvokeServer("dev", command, ...)
	end
	local function botState(): any
		local ok, value = pcall(function()
			return ctx.json.decode(dev("botstate"))
		end)
		return if ok then value else nil
	end

	for _, seed in seeds do
		local plan = Rig.plan(seed, SOLO_GAMES)
		local began = os.clock()
		local startedAt = ctx.rt.time()
		local rows, findings, steps = {}, 0, 0
		local lastProgress = os.clock()
		local crashed = nil
		local sink = {}
		local connection = Console.attach(LogService, sink)
		local matchId = nil
		local matchConnection = remotes:WaitForChild("MatchStart").OnClientEvent:Connect(function(info)
			matchId = info and info.matchId
		end)
		local shots = 0
		local function report(found: { any }, step: string)
			for _, f in found do
				findings += 1
				shots += 1
				table.insert(rows, Rig.finding(seed, findings, f, step, if shots <= 12 then shot() else nil)) -- at most 12 captures a seed
			end
		end
		local function progress()
			lastProgress = os.clock()
		end
		local function waitFor(fn: () -> any, timeout: number, step: string): boolean
			local waited = 0
			while not fn() and waited < timeout do
				task.wait(0.1)
				waited += 0.1
			end
			local ok = fn() and true or false
			if not ok then
				report(Rig.detectStuck(step, os.clock() - waited - 1, os.clock(), 0), step) -- a wait that ran out is a stuck step
			else
				progress()
			end
			return ok
		end
		local function uiChecks(step: string, only: { string }?)
			local scan = scanUi(pg, workspace.CurrentCamera.ViewportSize, only)
			for _, panel in scan.panels do
				report(Rig.detectEmptyPanel(panel), step)
			end
			report(Rig.detectOffCentre(scan.rects, scan.viewport), step)
		end
		local function standing(step: string)
			local s = botState()
			if s then
				report(
					Rig.detectSoftlock(step, {
						expectSeated = false,
						seated = s.seated,
						inGame = s.inGame,
						health = s.health,
						walkSpeed = s.walkSpeed,
						platformStand = s.platformStand,
					}),
					step
				)
			end
		end
		local function freshStart()
			dev("stand")
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if humanoid and humanoid.SeatPart then -- the client owns its character's physics: a server stand-up leaves the weld
				humanoid.Sit = false
				humanoid.Jump = true
			end
			dev("menu", "close")
			task.wait(0.3)
		end

		local ok, err = pcall(function()
			-- the calibration capture: where this run's capture ids sit in Studio's capture folder
			local calib = shot()
			if calib then
				table.insert(
					rows,
					{ id = ("bot-calib-%d"):format(seed), ok = true, detail = "capture calibration", numbers = { id = calib.id, ms = calib.ms } }
				)
			end
			freshStart()
			dev("resetProfile")
			if plan.tickets > 20 then
				dev("tickets", plan.tickets - 20)
			end
			task.wait(0.5)
			for _, step in plan.steps do
				steps += 1
				local label = step.kind .. (if step.game then " " .. step.game else "")
				progress()
				if step.kind == "play" then
					local names = {}
					for name in string.gmatch(rigFunction:InvokeServer("stations", step.game), "[^,]+") do
						table.insert(names, name)
					end
					if #names == 0 then
						report({ { kind = "world", severity = "major", detail = "the server has no station of type " .. step.game } }, label)
					else
						local model = { Name = names[step.noise % #names + 1] }
						dev("teleport", model.Name)
						task.wait(0.6)
						local seatAnswer = dev("seat", model.Name, 1)
						if
							waitFor(function()
								return player:GetAttribute("InGame") == true
							end, 8, label .. ": sit and start (seat answered " .. tostring(seatAnswer) .. ")")
						then
							local until_ = os.clock() + step.seconds
							local n = 0
							while os.clock() < until_ do
								n += 1
								if matchId then
									-- seed-made noise through the real input remote; the server must ignore what it cannot use
									pcall(function()
										remotes
											:WaitForChild("ArcadeInput")
											:FireServer(matchId, { x = (step.noise + n) % 7 - 3, y = (step.noise * n) % 5 - 2, t = n })
									end)
								end
								task.wait(0.25)
							end
							uiChecks(label .. ": during play")
							remotes:WaitForChild("LeaveSeat"):FireServer()
							waitFor(function()
								return player:GetAttribute("InGame") ~= true
							end, 8, label .. ": leave")
						end
						task.wait(0.4)
						standing(label .. ": after leaving")
						-- a server-side stand does not free a character the client owns: respawn when the seat stays
						local s = botState()
						if s and s.seated then
							dev("stand")
							task.wait(1)
						end
					end
				elseif step.kind == "spin" then
					local okSpin, a, b = pcall(function()
						return remotes:WaitForChild("SpinWheel"):InvokeServer(step.wheel)
					end)
					if not okSpin then
						report({ { kind = "crash", severity = "blocker", detail = "SpinWheel raised: " .. tostring(a) } }, label)
					elseif a ~= true and type(b) ~= "string" then
						report({ { kind = "spin", severity = "major", detail = "SpinWheel failed with no message" } }, label)
					end
					task.wait(2.5)
					dev("menu", "close")
					task.wait(0.3)
					uiChecks(label .. ": after the reveal")
					progress()
				elseif step.kind == "goals" then
					local got = false
					local c = remotes:WaitForChild("QuestState").OnClientEvent:Connect(function()
						got = true
					end)
					dev("quest", "match", "Snake", "done")
					remotes:WaitForChild("QuestRequest"):FireServer()
					waitFor(function()
						return got
					end, 5, label .. ": QuestState")
					c:Disconnect()
				elseif step.kind == "gift" then
					local got = false
					local c = remotes:WaitForChild("GiftState").OnClientEvent:Connect(function()
						got = true
					end)
					dev("gift", "ready")
					local before = botState()
					remotes:WaitForChild("GiftClaim"):FireServer()
					waitFor(function()
						return got
					end, 5, label .. ": GiftState")
					c:Disconnect()
					local after = botState()
					if before and after and after.tickets < before.tickets then
						report({
							{
								kind = "economy",
								severity = "major",
								detail = ("tickets fell after the gift claim (%s to %s)"):format(tostring(before.tickets), tostring(after.tickets)),
							},
						}, label)
					end
				elseif step.kind == "menus" then
					for _, name in step.names do
						dev("menu", name)
						task.wait(1.4)
						uiChecks("menu " .. name, { "Menus" })
						dev("menu", "close")
						task.wait(0.4)
						progress()
					end
				elseif step.kind == "mog" then
					dev("stand")
					task.wait(0.5)
					local answer = dev("mog", "win")
					if answer ~= "started" then
						report({ { kind = "mog", severity = "major", detail = "mog win answered " .. tostring(answer) } }, label)
					else
						local reachedRing = false
						waitFor(function()
							local st = decode(ctx, dev("aura", "state"))
							reachedRing = reachedRing or (st ~= nil and st.inRing ~= nil and st.inRing ~= false)
							return reachedRing
						end, 12, label .. ": reach the ring")
						waitFor(function()
							local st = decode(ctx, dev("aura", "state"))
							return st ~= nil and (st.inRing == nil or st.inRing == false)
						end, 60, label .. ": back from the ring")
						task.wait(2)
						standing(label .. ": after the battle")
					end
				end
				report(Rig.detectStuck(label, lastProgress, os.clock()), label)
			end
		end)
		if not ok then
			crashed = tostring(err)
			report({ { kind = "crash", severity = "blocker", detail = tostring(err):sub(1, 200) } }, "seed " .. seed)
		end
		freshStart()
		matchConnection:Disconnect()
		connection:Disconnect()
		local own = {}
		for _, e in sink do
			if not string.find(e.message, "sabuiltin_Assistant", 1, true) then -- the Studio MCP's own warning (camera type reset), not the game's
				table.insert(own, e)
			end
		end
		report(Rig.detectConsole(own, allowlist, Console.classify), "console during seed " .. seed)
		table.insert(rows, 1, Rig.seedRow(seed, plan, findings, steps, os.clock() - began, crashed))
		local doc = Audit.report({ phase = "bot_seed_" .. seed, datamodel = "Client", run = run }, rows, startedAt, ctx.rt.time())
		doc.seconds = math.floor((os.clock() - began) * 10 + 0.5) / 10
		ctx.rt.post(run, "bot_seed_" .. seed, Audit.sanitize(doc))
		summary.seeds += 1
		summary.findings += findings
		if crashed then
			summary.crashes += 1
		end
		table.insert(
			started,
			("seed %d: %s, %d steps, %d findings, %.0f s%s"):format(
				seed,
				plan.profile,
				steps,
				findings,
				os.clock() - began,
				if crashed then ", CRASHED " .. crashed else ""
			)
		)
		store.Value = table.concat(started, "\n")
	end
	store:SetAttribute("Summary", ("%d seeds, %d crashes, %d findings"):format(summary.seeds, summary.crashes, summary.findings))
	store:SetAttribute("Done", true)
end

P.bot_start = {
	datamodel = "Client",
	report = false,
	run = function(ctx)
		local RS = service("ReplicatedStorage")
		local options = ctx.state.options or {}
		local seeds = options.seeds or { 1 }
		local old = RS:FindFirstChild("BotRun")
		if old and not old:GetAttribute("Done") then
			ctx.note("a bot run is still going: call bot_read")
			return
		end
		if old then
			old:Destroy()
		end
		local store = Instance.new("StringValue")
		store.Name = "BotRun"
		store.Parent = RS
		task.spawn(function()
			local ok, err = pcall(runSeeds, ctx, ctx.run, seeds, store)
			if not ok then
				store.Value ..= "\nBOT ERROR: " .. tostring(err)
				store:SetAttribute("Summary", "bot error: " .. tostring(err):sub(1, 160))
				store:SetAttribute("Done", true)
			end
		end)
		ctx.note(("bot started for seeds %s: call bot_read (the run id is %s)"):format(table.concat(seeds, ","), ctx.run))
	end,
}

P.bot_read = {
	datamodel = "Client",
	report = false,
	run = function(ctx)
		local store = service("ReplicatedStorage"):FindFirstChild("BotRun")
		if not store then
			ctx.note("no bot run: call bot_start first")
			return
		end
		local limit = (ctx.state.options and ctx.state.options.wait) or 50
		ctx.waitFor(function()
			return store:GetAttribute("Done")
		end, limit, 0.5)
		ctx.note(if store:GetAttribute("Done") then "DONE: " .. tostring(store:GetAttribute("Summary")) else "NOT FINISHED yet (call bot_read again)")
		for line in string.gmatch(store.Value, "[^\n]+") do
			ctx.note(line)
		end
	end,
}

return Adapter
