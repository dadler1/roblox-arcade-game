-- Clean-up rules of the two live arcade duel screens (card 53aad5, review G3 minors). Source pins: the screens need the engine to run,
-- so the spec reads the files. Brick Buddies sends the paddle at Config.GameShell.ArcadeSendHz (no literal 30 Hz), keeps an alive flag
-- that its delayed clean-ups check, and both Brick Buddies and Bagel Tennis disconnect the court's resize listener in destroy.
-- (Neither file is in the replay contract: they are live games, the server runs the rules.)

local fs = require("@lune/fs")

return function(t)
	t.tag("ui")
	local Config = t.load("src/shared/Config.luau")
	local brick = fs.readFile("src/client/Games/BrickBuddies.luau")
	local bagel = fs.readFile("src/client/Games/SpellVolley.luau")
	local function has(source: string, text: string): boolean
		return source:find(text, 1, true) ~= nil
	end

	t.equal("the arcade send rate is 30 a second", Config.GameShell.ArcadeSendHz, 30)
	t.check("Brick Buddies keeps no literal 1 / 30", not has(brick, "1 / 30"))
	t.check("Brick Buddies derives its send gap from ArcadeSendHz", has(brick, "local SEND_GAP = 1 / Config.GameShell.ArcadeSendHz"))
	t.check("Brick Buddies sends no faster than that gap", has(brick, "if sendAcc >= SEND_GAP and target ~= lastSent then"))

	-- the alive flag is declared before the delayed clean-ups that read it, and destroy lowers it
	local flagAt = brick:find("local alive = true", 1, true)
	local shardAt = brick:find("shard:Destroy()", 1, true)
	local starAt = brick:find("star:Destroy()", 1, true)
	t.check("Brick Buddies declares alive", flagAt ~= nil)
	t.check(
		"alive is declared before the shard and star clean-ups",
		flagAt ~= nil and shardAt ~= nil and starAt ~= nil and flagAt < shardAt and flagAt < starAt
	)
	t.check(
		"the shard clean-up checks alive",
		has(brick, "if alive then\n\t\t\t\t\t\tshard:Destroy()") or has(brick, "if alive then\r\n\t\t\t\t\t\tshard:Destroy()")
	)
	t.check("the star clean-up checks alive", has(brick, "if alive then\n\t\t\t\t\tstar:Destroy()") or has(brick, "if alive then\r\n\t\t\t\t\tstar:Destroy()"))

	for name, source in { ["Brick Buddies"] = brick, ["Bagel Tennis"] = bagel } do
		t.check(name .. " keeps its resize connection", has(source, 'local resizeConn = court:GetPropertyChangedSignal("AbsoluteSize"):Connect(sizeArt)'))
		t.check(name .. " has no resize listener it cannot disconnect", select(2, source:gsub('GetPropertyChangedSignal%("AbsoluteSize"%):Connect', "")) == 1)
		local destroyAt = source:find("destroy = function()", 1, true)
		local body = destroyAt and source:sub(destroyAt, destroyAt + 200) or ""
		t.check(name .. " disconnects the resize connection in destroy", has(body, "resizeConn:Disconnect()"))
		t.check(name .. " lowers alive in destroy", has(body, "alive = false"))
	end
end
