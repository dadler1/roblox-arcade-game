-- The progress surfaces' wiring and rules (R-0048 P4; AC12, AC16, AC20): the client module is started by Main, listens to the
-- remotes the server owns, never links to the shop, and every button it builds says what it does.

local fs = require("@lune/fs")

return function(t)
	t.tag("ui")
	local main = fs.readFile("src/client/Main.client.luau")
	local progress = fs.readFile("src/client/Progress.luau")
	local results = fs.readFile("src/client/Results.luau")
	local Net = t.load("src/shared/Net.luau")
	local MasteryService = t.load("src/server/MasteryService.luau")

	t.check("Main starts Progress with the HUD and its own gui", main:find("Progress.start(hud, progressGui)", 1, true) ~= nil)
	t.check("Main steps the earned-today bar aside with the rest of the HUD", main:find("Progress.setBarVisible(on)", 1, true) ~= nil)
	t.check("Main closes the progress windows when a game starts", main:find("Progress.close()", 1, true) ~= nil)
	-- An aura battle (casual, tournament, practice bot: the server's one MogState "start") closes the card and the Mastery window
	-- (fix-earned-card-over-battles; R-0043.3, R-0048). The block must listen to MogState, test for "start" and call Progress.close().
	local mainLf = main:gsub("\r\n", "\n")
	local battleBlock = mainLf:match('Net%.event%("MogState"%)%.OnClientEvent:Connect%(function%(msg%)\n(.-)\nend%)')
	t.check("Main listens for the battle start (MogState)", battleBlock ~= nil)
	t.check(
		"a battle start closes the Earned-today card and the Mastery window",
		battleBlock ~= nil and battleBlock:find('msg.kind == "start"', 1, true) ~= nil and battleBlock:find("Progress.close()", 1, true) ~= nil
	)
	local MogService = fs.readFile("src/server/MogService.luau")
	t.check("the server sends one start message for every battle type", select(2, MogService:gsub('kind = "start"', "")) == 1)
	-- The bar stays hidden for the whole battle because it lives in the Hud gui, which the cutscene hides until it finishes
	-- (after the Final panel); HudStepAside's pool rule still applies on top.
	local Config = t.load("src/shared/Config.luau")
	t.check("the battle hides the Hud gui, so the earned-today bar", table.find(Config.MogCutscene.HideGuis, "Hud") ~= nil)
	t.check("the bar is built inside the Hud gui", progress:find("Parent = hudGui,", 1, true) ~= nil)
	t.check("the cutscene hands the guis back when it finishes", fs.readFile("src/client/MogCutscene.luau"):find("gui.Enabled = enabled", 1, true) ~= nil)
	t.check("Modal watches the two progress windows", main:find('Modal.watch("progress", "Progress"', 1, true) ~= nil)
	t.check("the results card shows the Mastery line", results:find("PoolLayout.xpLine(msg.xp)", 1, true) ~= nil)
	t.check("a spent day shows Done, never +0", results:find("PoolLayout.Copy.doneStub", 1, true) ~= nil)

	for _, name in MasteryService.Events do
		t.check("the remote " .. name .. " is declared in Net", table.find(Net.Events, name) ~= nil)
	end
	t.check("Progress listens for MasteryState", progress:find('Net.event("MasteryState")', 1, true) ~= nil)
	t.check(
		"and asks only to see Mastery and to show a title",
		progress:find('Net.event("MasteryRequest")', 1, true) ~= nil and progress:find('Net.event("MasteryTitle")', 1, true) ~= nil
	)

	-- No shop link, no buy control on these surfaces (AC16 for the meter, and the brief's rule for the bar and the card).
	local code = progress:gsub("%-%-[^\n]*", "")
	for _, word in { "openShop", "BuyProduct", "GetShop", "Menus", "Robux", "PromptProductPurchase" } do
		t.check("Progress never mentions " .. word, code:find(word, 1, true) == nil)
	end

	-- Every chunky button has words (U3), and the window family's Close comes from UI.window.
	local count = 0
	for block in code:gmatch("UI%.chunkyButton%b()") do
		count += 1
		t.check("a Progress button has text: " .. block:sub(1, 60):gsub("%s+", " "), block:find("text = ", 1, true) ~= nil)
	end
	t.check("Progress builds buttons through the kit (" .. count .. ")", count >= 3)
	t.check("both windows are UI.window (red Close, title tab)", select(2, code:gsub("UI%.window%(", "")) == 2)
	t.check("a reduced-motion player gets no tween", code:find("UI.reducedMotion()", 1, true) ~= nil)

	-- The card's tiles come from PoolLayout.tiles (one per pooled game, Fizz Float included), never a list typed into the card
	-- (fix-fizz-float-pool-tile; R-0048.4). Both the build and the refresh must read the layout's list.
	t.check("the card builds one tile per PoolLayout tile", code:find("PoolLayout.tiles(nil)", 1, true) ~= nil)
	t.check("the card refreshes each tile's rate from PoolLayout.tiles", code:find("PoolLayout.tiles(v.games)", 1, true) ~= nil)
	t.check("a tile is named after its PoolLayout name", code:find("Text = tile.name", 1, true) ~= nil)
	t.check("no game name is typed into the card", code:find('"FizzFloat"', 1, true) == nil and code:find('"Snake"', 1, true) == nil)

	-- Card 294c30: the medal and trail sockets sort by their place in the row, not by name ("Trail120" sorts before "Trail25").
	do
		local Mastery = Config.Mastery
		for _, list in { Mastery.Trails, Mastery.Badges } do
			local ascending = true
			for i = 2, #list do
				ascending = ascending and list[i] > list[i - 1]
			end
			t.check("the milestone list is ascending", ascending)
		end
		local names = {}
		for _, at in Mastery.Trails do
			table.insert(names, "Trail" .. at)
		end
		table.sort(names)
		t.check(
			"sorting the trail sockets by name would put them out of order (that is why they carry a LayoutOrder)",
			names[1] ~= "Trail" .. Mastery.Trails[1]
		)
		local flat = progress:gsub("\r\n", "\n")
		t.check("socket takes its index", flat:find("name: string, index: number, reached: boolean, words: string)", 1, true) ~= nil)
		t.check("socket sets its index as LayoutOrder", flat:find("\t\tLayoutOrder = index,", 1, true) ~= nil)
		t.check("the trail sockets pass their index", flat:find('socket(trails, "Trail" .. at, i, v.total >= at, tostring(at))', 1, true) ~= nil)
		t.check("the badge sockets pass their index", flat:find('socket(sockets, "Badge" .. at, i, entry.level >= at, tostring(at))', 1, true) ~= nil)
		t.check(
			"the socket rows sort by LayoutOrder",
			flat:find("FillDirection = Enum.FillDirection.Horizontal,\n\t\t\tSortOrder = Enum.SortOrder.LayoutOrder,", 1, true) ~= nil
		)
	end
end
