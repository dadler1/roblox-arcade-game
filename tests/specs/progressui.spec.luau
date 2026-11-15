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
end
