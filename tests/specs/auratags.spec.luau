-- The source rules of the aura tags and the chip (card aura-battles P3, AC17, AC21, AC22, AC26): a model's AuraValue is
-- authoritative, nothing a client sends sets an aura, the passive path makes no sound, no leaderboard shows aura, the plate is
-- built from tokens and drawn icons, and every flip toast and card line stays inside the policy's word rules.

local fs = require("@lune/fs")

return function(t)
	t.layer("L1")
	t.tag("aura", "ui", "policy")
	local tags = fs.readFile("src/client/AuraTags.luau")
	local chip = fs.readFile("src/client/AuraChip.luau")
	local mog = fs.readFile("src/client/Mog.luau")
	local Config = t.load("src/shared/Config.luau")
	local AuraLayout = t.load("src/shared/AuraLayout.luau")

	-- AC26: which number a tag reads.
	t.check("AuraTags reads the number through AuraLayout.valueFor", tags:find("AuraLayout.valueFor", 1, true) ~= nil)
	t.check("a model's attribute name is the configured AuraValue", Config.Aura.ModelAttribute == "AuraValue")
	t.check("the plate says AURA in a word, no flame emoji", tags:find('Text = "AURA"', 1, true) ~= nil and tags:find('UI.icon("flame"', 1, true) == nil)
	t.check("a plate's title comes from AuraTitles.forPlate (0 is the starter)", tags:find("AuraTitles.forPlate(c.rung)", 1, true) ~= nil)
	t.equal("the starter title is drawn in the Mist tier", AuraLayout.titleTier(0), 1)
	t.check("there is no AuraOwner attribute", tags:find("AuraOwner", 1, true) == nil and chip:find("AuraOwner", 1, true) == nil)
	t.check("only the player's character may read the Player attribute", tags:find('other:GetAttribute("Aura")', 1, true) ~= nil)
	t.check("the stand-in and NPC models are read without a player", tags:find("valueFor(model:GetAttribute(A.ModelAttribute), nil, false)", 1, true) ~= nil)

	-- AC17: the client never writes an aura.
	for name, source in { AuraTags = tags, AuraChip = chip } do
		t.check(name .. " sets no attribute", source:find(':SetAttribute("Aura', 1, true) == nil)
		t.check(name .. " fires no remote", source:find(":FireServer", 1, true) == nil)
	end

	-- AC21: the passive path is silent and calm.
	do
		local a = chip:find("function AuraChip.onTick", 1, true)
		local b = chip:find("-- The owner's profile push", 1, true)
		local body = chip:sub(a, b - 1)
		t.check("the passive tick plays no sound itself", body:find("Sfx.play", 1, true) == nil)
		t.check("the passive daily-max toast is silent", body:find('"gauge", UI.Colors.Muted, nil, false', 1, true) ~= nil)
		t.check(
			"a passive tick pulses through the rule, not directly",
			body:find("AuraLayout.pulseAdd", 1, true) ~= nil and body:find("tryPulse", 1, true) ~= nil
		)
		t.check("no red and no minus on a loss", chip:find("UI.Colors.Bad", 1, true) == nil and chip:find("UI.Colors.Red", 1, true) == nil)
		t.check("the loser's line says kept, never lost", chip:find("You kept", 1, true) ~= nil and chip:lower():find("you lost", 1, true) == nil)
	end

	-- Tokens and drawn icons only.
	for name, source in { AuraTags = tags, AuraChip = chip } do
		t.check(name .. " has no raw colour", source:find("Color3.fromRGB", 1, true) == nil and source:find("Color3.new", 1, true) == nil)
		t.check(name .. " uses no Gold on an aura surface", source:find("UI.Colors.Accent", 1, true) == nil)
		t.check(
			name .. " has no emoji or text arrow",
			(function()
				for _, codepoint in utf8.codes(source) do
					if codepoint >= 0x2190 and codepoint ~= 0x00B7 and codepoint ~= 0x2026 then
						return false
					end
				end
				return true
			end)()
		)
	end

	-- AC22: nothing publishes aura on a leaderboard.
	do
		local hits = {}
		local function scan(dir)
			for _, entry in fs.readDir(dir) do
				local path = dir .. "/" .. entry
				if fs.isDir(path) then
					scan(path)
				elseif path:sub(-5) == ".luau" then
					local text = fs.readFile(path)
					if text:find("leaderstats", 1, true) and text:lower():find("aura", 1, true) and not path:find("Aura", 1, true) then
						table.insert(hits, path)
					end
				end
			end
		end
		scan("src")
		t.equal("no leaderstats file mentions aura", #hits, 0)
	end

	-- Policy words on the player-facing aura text (no wagering, no stealing).
	do
		local banned = { "bet", "wager", "stake", "gamble", "steal", "rob", "loot", "destroy", "pwned" }
		local texts = { Config.Aura.StakeLine, Config.Aura.RematchTakeHint, Config.Aura.RematchNoTakeHint }
		for _, source in { chip, mog } do
			for literal in source:gmatch('toast%("([^"]*)"') do
				table.insert(texts, literal)
			end
		end
		for _, text in texts do
			local words = text:lower()
			for _, word in banned do
				t.check(('"%s" has no banned word %s'):format(text, word), words:find("%f[%a]" .. word .. "%f[%A]") == nil)
			end
		end
		t.check(
			"every aura toast is six words or fewer",
			(function()
				for literal in chip:gmatch('toast%("([^"]*)"') do
					local n = select(2, literal:gsub("%S+", ""))
					if n > 6 then
						return false
					end
				end
				return true
			end)()
		)
	end

	-- The stake line is on the card before Send and before Accept, and the gate is open only then.
	do
		t.check("the incoming card shows the stake line", mog:find("stakeLine(frame, stake", 1, true) ~= nil)
		t.check("the menu shows the stake line above the Challenge buttons", mog:find("AuraRules.stakeLine()", 1, true) ~= nil)
		t.equal("the take is live with that text", Config.Aura.TakeLive, true)
		t.check(
			"the line itself names the friends-only rule and the cap",
			Config.Aura.StakeLine:find("Friends only", 1, true) ~= nil and Config.Aura.StakeLine:find("max", 1, true) ~= nil
		)
	end

	-- The pool and the quality gate.
	do
		t.check("the plate pool is 8", Config.Aura.Tag.Pool == 8)
		t.check("plates go off at graphics quality 3 or below", tags:find("OffQualityMax", 1, true) ~= nil)
		t.check(
			"the declutter is a single Heartbeat loop at the configured rate",
			tags:find("DeclutterHz", 1, true) ~= nil and select(2, tags:gsub("Heartbeat:Connect", "")) == 1
		)
		t.check("plates are hidden during a battle cutscene", tags:find("MogCutscene.isActive()", 1, true) ~= nil)
	end
end
