-- Hit feel and haptics (R-0081): the shared punch plan, the calm-motion flag, the haptic caps and gates, and the call sites.
-- Pure: GameFxRules runs under Lune; the client files (GameFx, Haptics, the games) are read as source for the rules that need no Instances.

local fs = require("@lune/fs")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local GameFxRules = t.load("src/shared/GameFxRules.luau")
	local ArcadePalette = t.load("src/shared/ArcadePalette.luau")
	local ClawReveal = t.load("src/shared/ClawReveal.luau")
	local H = Config.HitFeel
	local AP = Config.ArcadeHud.AP

	local function read(path: string): string
		return fs.readFile(path)
	end

	-- 1a: a small punch --------------------------------------------------------------------------------------------------------------
	for game in Config.GameNames do
		local plan = GameFxRules.punchPlan("small", game, 300)
		t.equal(game .. ": small shake is 3 px", plan.shakePx, 3)
		t.equal(game .. ": small squash is 1 AP", plan.squashPx, AP)
		t.equal(game .. ": small has no hold", plan.holdMs, 0)
		t.equal(game .. ": small has no flash", plan.flashAlpha, 0)
	end

	-- 1b: a big punch in a hold game -------------------------------------------------------------------------------------------------
	for _, game in { "MoleMallet", "BasketToss", "BottleSplash" } do
		local plan = GameFxRules.punchPlan("big", game, 300)
		t.equal(game .. ": big shake is 6 px", plan.shakePx, 6)
		t.equal(game .. ": big squash is 2 AP", plan.squashPx, 2 * AP)
		t.equal(game .. ": big hold is 45 ms", plan.holdMs, 45)
		t.equal(game .. ": big flash alpha", plan.flashAlpha, 0.18)
	end
	t.equal("Tower Stack holds 30 ms", GameFxRules.punchPlan("big", "TowerStack", 300).holdMs, 30)
	for game in Config.GameNames do
		for _, strength in { "small", "big" } do
			local plan = GameFxRules.punchPlan(strength, game, 300)
			t.check(game .. " " .. strength .. ": hold is 0 or 30 to 60", plan.holdMs == 0 or (plan.holdMs >= 30 and plan.holdMs <= 60))
			t.check(game .. " " .. strength .. ": flash never above 0.25", plan.flashAlpha <= 0.25)
			t.check(game .. " " .. strength .. ": shake and squash are whole art pixels", plan.shakePx % AP == 0 and plan.squashPx % AP == 0)
		end
	end
	t.check("a short frame gets a smaller squash", GameFxRules.punchPlan("big", "MoleMallet", 12).squashPx <= 3)

	-- 1c: no hold in a timing game ---------------------------------------------------------------------------------------------------
	for _, game in { "FizzFloat", "RunEscape", "MountainRacers", "Snake", "SnackDrop", "SpellVolley", "BrickBuddies" } do
		for _, strength in { "small", "big" } do
			t.equal(game .. " " .. strength .. ": no hold", GameFxRules.punchPlan(strength, game, 300).holdMs, 0)
		end
	end
	local holdKeys = 0
	for _ in H.HoldGames do
		holdKeys += 1
	end
	t.equal("four hold games", holdKeys, 4)

	-- 1d: the hold gap and the flash gap ---------------------------------------------------------------------------------------------
	t.equal("a big hit 0.5 s after a hold gets no hold", GameFxRules.punchPlan("big", "MoleMallet", 300, { hold = 0.5 }).holdMs, 0)
	t.equal("a big hit 0.7 s after a hold holds", GameFxRules.punchPlan("big", "MoleMallet", 300, { hold = 0.7 }).holdMs, 45)
	t.equal("a big hit 0.3 s after a flash gets no flash", GameFxRules.punchPlan("big", "MoleMallet", 300, { flash = 0.3 }).flashAlpha, 0)
	t.equal("a big hit 0.4 s after a flash flashes", GameFxRules.punchPlan("big", "MoleMallet", 300, { flash = 0.4 }).flashAlpha, 0.18)
	t.equal("a flash gap stops a flash and keeps the hold", GameFxRules.punchPlan("big", "MoleMallet", 300, { flash = 0.1 }).holdMs, 45)

	-- the pose settles in whole steps down to 0 -------------------------------------------------------------------------------------
	t.equal("2 AP settles to 1 then 0", GameFxRules.settleAP(2, 1, 2) .. "," .. GameFxRules.settleAP(2, 2, 2), "1,0")
	t.equal("1 AP settles to 1 then 0", GameFxRules.settleAP(1, 1, 2) .. "," .. GameFxRules.settleAP(1, 2, 2), "1,0")

	-- 1e: the flash colour is the palette token --------------------------------------------------------------------------------------
	local gamefx = read("src/client/GameFx.luau")
	t.check("the flash is ArcadePalette.Sun", gamefx:find("BackgroundColor3 = ArcadePalette.Sun", 1, true) ~= nil)
	t.check("Sun is not white", ArcadePalette.Sun ~= "#FFFFFF" and ArcadePalette.Sun ~= "#ffffff")
	t.check("the flash alpha cap is low", H.FlashMaxAlpha <= 0.25 and H.Punch.Big.FlashAlpha <= H.FlashMaxAlpha)

	-- 1f: only four events are big ---------------------------------------------------------------------------------------------------
	local bigIn = { MoleMallet = 1, BasketToss = 1, BottleSplash = 1, TowerStack = 1 }
	for _, name in { "MoleMallet", "BasketToss", "BottleSplash", "TowerStack", "BrickBuddies", "FizzFloat", "RunEscape", "SnackDrop", "Snake", "SpellVolley" } do
		local src = read("src/client/Games/" .. name .. ".luau")
		local count = select(2, src:gsub("big = ", ""))
		t.equal(name .. ": number of big events", count, if bigIn[name] then 1 else 0)
	end
	t.check("Mole Mallet: big only for gold", read("src/client/Games/MoleMallet.luau"):find('big = e.kind == "gold"', 1, true) ~= nil)
	t.check("Basket Toss: big above the base points", read("src/client/Games/BasketToss.luau"):find("big = shot.points > C.Points", 1, true) ~= nil)
	t.check("Bottle Splash: big for the double", read("src/client/Games/BottleSplash.luau"):find("2, pointOf(id), 0, 1, { big = true", 1, true) ~= nil)
	t.check("Tower Stack: big for a perfect", read("src/client/Games/TowerStack.luau"):find("{ big = true }", 1, true) ~= nil)
	t.check("a pal's score is marked other", read("src/client/Games/SpellVolley.luau"):find("other = not mine", 1, true) ~= nil)
	local shell = read("src/client/ArcadeShell.luau")
	t.check("the shell punches on a score", shell:find("GameFx.punch(self.body", 1, true) ~= nil)
	t.check("the shell taps only for my own score", shell:find("if not other then\n\t\tHaptics.tap", 1, true) ~= nil)

	-- 3: the calm-motion flag --------------------------------------------------------------------------------------------------------
	t.equal("no choice, no dev, no device: not calm", GameFxRules.calmMotion(nil, false, false), false)
	t.equal("no choice, device on: calm", GameFxRules.calmMotion(nil, false, true), true)
	t.equal("choice on wins", GameFxRules.calmMotion(true, false, false), true)
	t.equal("choice on, dev and device on", GameFxRules.calmMotion(true, true, true), true)
	t.equal("choice off beats the device", GameFxRules.calmMotion(false, false, true), false)
	t.equal("choice off beats dev", GameFxRules.calmMotion(false, true, true), false)
	t.equal("dev flag: calm", GameFxRules.calmMotion(nil, true, false), true)
	t.equal("the attribute names", H.CalmMotionAttribute .. "," .. H.HapticsOffAttribute, "CalmMotion,HapticsOff")

	-- 4a, 4b: haptic gates and caps --------------------------------------------------------------------------------------------------
	local ok = { off = false, touch = true, supported = true, now = 10 }
	t.check("a tap passes every gate", GameFxRules.hapticGate("hit", ok) ~= nil)
	local function blocked(label: string, change: any, why: string)
		local s = table.clone(ok)
		for k, v in change do
			s[k] = v
		end
		local plan, reason = GameFxRules.hapticGate("hit", s)
		t.check(label .. ": no tap", plan == nil)
		t.equal(label .. ": reason", reason, why)
	end
	blocked("switch off", { off = true }, "off")
	blocked("no touch", { touch = false }, "no touch")
	blocked("no support", { supported = false }, "unsupported")
	blocked("inside the gap", { last = 9.95 }, "gap")
	t.check(
		"the dev force skips the support gate",
		GameFxRules.hapticGate("hit", { off = false, touch = true, supported = false, force = true, now = 10 }) ~= nil
	)
	t.check("the dev force does not skip the switch", GameFxRules.hapticGate("hit", { off = true, touch = true, force = true, now = 10 }) == nil)
	t.check("after the gap a tap passes", GameFxRules.hapticGate("hit", { off = false, touch = true, supported = true, last = 9.8, now = 10 }) ~= nil)
	for kind in H.Haptics.Kinds do
		local plan = GameFxRules.hapticPlan(kind)
		t.check(kind .. ": strength at most 0.6", plan.strength <= 0.6)
		t.check(kind .. ": length at most 0.15 s", plan.seconds <= 0.15)
	end
	t.equal("light hit", GameFxRules.hapticPlan("hit").strength, 0.25)
	t.equal("win length", GameFxRules.hapticPlan("win").seconds, 0.12)
	t.check("an unknown kind is nil", GameFxRules.hapticPlan("explode") == nil)
	t.check("the gap is at least 0.12 s", H.Haptics.MinGapSeconds >= 0.12)
	local haptics = read("src/client/Haptics.luau")
	t.check("Haptics has one switch", haptics:find("function Haptics.setEnabled", 1, true) ~= nil)
	t.check("Haptics reads the HapticsOff attribute", haptics:find("HapticsOffAttribute", 1, true) ~= nil)

	-- 4c: call sites -----------------------------------------------------------------------------------------------------------------
	local results = read("src/client/Results.luau")
	t.check("a win taps once", select(2, results:gsub('Haptics.tap%("win"%)', "")) == 1)
	t.check("the win tap is inside the won check", results:find('if won then\n\t\tHaptics.tap("win")', 1, true) ~= nil)
	local wheel = read("src/client/WheelMenu.luau")
	t.check("the claw crack taps", wheel:find('Haptics.tap("crack")', 1, true) ~= nil)
	t.check("the claw punch has no flash", wheel:find('GameFx.punch(claw.frame, "small", nil, { flash = false })', 1, true) ~= nil)
	for _, tap in { "hit", "big", "win", "crack" } do
		t.check(tap .. " is a haptic kind", H.Haptics.Kinds[tap] ~= nil)
	end
	-- no tap on a loss, a near-miss or a menu
	t.check("no tap in the near-miss", select(2, shell:gsub("Haptics.tap", "")) == 1)

	-- 4d: the crack is the same for every rarity -------------------------------------------------------------------------------------
	local first
	for _, rarity in Config.Rarities do
		local named = 0
		for _, cue in ClawReveal.cues(ClawReveal.plan(rarity, 1)) do
			if cue.name == "crack" then
				named += 1
			end
		end
		t.equal(rarity .. ": exactly one crack cue", named, 1)
		first = first or GameFxRules.hapticPlan("crack")
		t.equal(rarity .. ": the crack tap is the same", GameFxRules.hapticPlan("crack").strength, first.strength)
	end

	-- 6: no camera --------------------------------------------------------------------------------------------------------------------
	t.check("GameFx never touches the camera", not gamefx:find("CurrentCamera", 1, true))
	t.check("Haptics never touches the camera", not haptics:find("CurrentCamera", 1, true))
	t.check("Bumper Drive gets no punch", not read("src/client/BumperDrive.luau"):find("GameFx.punch", 1, true))
end
