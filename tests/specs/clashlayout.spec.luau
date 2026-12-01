-- The Timing Clash overlay's numbers and rules (R-0043 P6, docs/ui/aura-timing-clash-overlay.md): the four devices' geometry, the
-- tap and text minimums, the share of the view, the needle and the clock, the lock lamp rule, the result plates and the set bonus
-- disclosure. Pure (ClashLayout), so every device is checked here; the Studio audit measures the same boxes on the real build.

local fs = require("@lune/fs")

return function(t)
	t.tag("ui", "aura")
	local ClashLayout = t.load("src/shared/ClashLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local V2 = t.Vector2
	local kit, u = Config.UIKit, Config.AuraClash.UI

	-- The four devices, as the overlay's ScreenGui sees them (the Roblox top bar, 58 px, already taken off).
	local DEVICES = {
		{ name = "phone landscape 750x381", size = V2.new(750, 323), scale = 1, compact = true, stack = false },
		{ name = "phone portrait 401x778", size = V2.new(401, 720), scale = 1, compact = false, stack = true },
		{ name = "tablet landscape 1375x1032", size = V2.new(1375, 974), scale = 1.25, compact = false, stack = false },
		{ name = "tablet portrait 1032x1375", size = V2.new(1032, 1317), scale = 1.25, compact = false, stack = false },
	}

	for _, d in DEVICES do
		local m = ClashLayout.metrics(d.size)
		local n = d.name .. ": "
		t.equal(n .. "scale", m.scale, d.scale)
		t.equal(n .. "compact", m.compact, d.compact)
		t.equal(n .. "stacked top row", m.stack, d.stack)
		t.near(n .. "design width", m.W, d.size.X / d.scale, 1e-9)
		-- the block: 380 wide (or the width less the margins), centred, the margin above the bottom
		t.equal(n .. "block width", m.BW, math.min(u.BlockWidth, m.W - 2 * u.SideMargin))
		t.near(n .. "block centred", m.blockX * 2 + m.BW, m.W, 1e-9)
		t.near(n .. "block sits on the margin", m.blockY + m.blockH + u.Margin, m.H, 1e-9)
		-- touch and text minimums
		t.check(n .. "Stop is at least a tap target tall", m.stop >= kit.MinTap)
		t.check(n .. "Stop is at least a tap target wide", m.BW >= kit.MinTap)
		t.check(n .. "Leave, Report and Skip are tap targets", m.sideW >= kit.MinTap and m.sideH >= kit.MinTap)
		t.check(n .. "the lamps and the track are inside the block", m.trackX >= m.lamp and m.trackX + m.trackW <= m.BW - m.lamp + 1e-9)
		t.check(n .. "the group is above Stop", m.stopY >= m.grp)
		t.equal(n .. "Stop under the group, one gap", m.stopY, m.grp + u.StopGap)
		t.equal(n .. "block height", m.blockH, m.grp + u.StopGap + m.stop)
		-- the track
		t.check(n .. "the needle's whole travel fits the inner track", m.half * 2 + u.NeedleWidth <= m.innerW)
		t.near(n .. "needle at the centre is the track's middle", ClashLayout.needleCentre(m, 0), m.innerW / 2, 1e-9)
		t.near(n .. "needle at the left end", ClashLayout.needleCentre(m, -1), m.innerW / 2 - m.half, 1e-9)
		t.near(
			n .. "needle left edge is its centre less half its width",
			ClashLayout.needleLeft(m, 0.5),
			ClashLayout.needleCentre(m, 0.5) - u.NeedleWidth / 2,
			1e-9
		)
		-- the gold band is +-CentreBand of the half travel, the core +-PerfectWindow
		local band, core = ClashLayout.band(m), ClashLayout.core(m)
		t.near(n .. "band is centred", band.left + band.width / 2, m.innerW / 2, 1e-9)
		t.near(n .. "band is +-CentreBand points", band.width, 2 * Config.AuraClash.CentreBand * m.ppp, 1e-9)
		t.near(n .. "core is +-PerfectWindow points", core.width, 2 * Config.AuraClash.PerfectWindow * m.ppp, 1e-9)
		-- the ribbons sit above the block and never cover the meter
		t.check(n .. "the ribbon is above the meter", m.ribbonY + m.ribbonH <= m.blockY - u.RibbonGap + 1e-9)
		t.check(n .. "the ribbon is under the top row", m.ribbonY >= u.TopRow + 44)
	end

	-- Phone landscape is the binding layout: the numbers of the approved mockup.
	do
		local m = ClashLayout.metrics(V2.new(750, 323))
		t.equal("750x381: block height 87", m.blockH, 87)
		t.equal("750x381: block x", m.blockX, 185)
		t.equal("750x381: Stop 44", m.stop, 44)
		t.equal("750x381: track 22", m.track, 22)
		t.equal("750x381: lamp 24", m.lamp, 24)
		t.equal("750x381: bulb 8", m.bulb, 8)
		t.equal("750x381: track width 324", m.trackW, 324)
		t.equal("750x381: inner 320", m.innerW, 320)
		t.check("750x381: the block is at most a quarter of the view height", m.blockH / 381 <= u.MaxBlockShare)
		t.check("750x381: the block with its margin is at most a quarter of the view height", ClashLayout.blockShare(m, 381) <= u.MaxBlockShare)
		t.check("750x381: the round pill shares the top row", m.scoreY == u.TopRow)
		-- the avatars sit outside x 185 to 565: the block never reaches past them
		t.check("750x381: the block stays inside the middle strip", m.blockX >= 185 - 1e-9 and m.blockX + m.BW <= 565 + 1e-9)
	end
	do
		local m = ClashLayout.metrics(V2.new(401, 720))
		t.equal("401x778: block is the width less 24", m.BW, 401 - 24)
		t.equal("401x778: Stop 56", m.stop, 56)
		t.equal("401x778: track 28", m.track, 28)
		t.equal("401x778: lamp 32", m.lamp, 32)
		t.equal("401x778: block height 108", m.blockH, 108)
		t.equal("401x778: the round pill drops to its own row", m.scoreY, u.StackedScoreRow)
		t.check("401x778: at most 15 percent of the height", ClashLayout.blockShare(m, 778) <= 0.15)
	end
	do
		local m = ClashLayout.metrics(V2.new(1375, 974))
		t.equal("tablet: the block is 380 design px wide", m.BW, 380)
		t.equal("tablet: Stop 56", m.stop, 56)
		t.near("tablet: 475 screen px wide", m.BW * m.scale, 475, 1e-9)
		t.near("tablet: Stop 70 screen px tall", m.stop * m.scale, 70, 1e-9)
	end

	-- The clock: ceil(20 x remaining / 3), the last 5 hot ------------------------------------------------------------------------
	t.equal("a full window lights all 20 bulbs", ClashLayout.bulbsLit(3), 20)
	t.equal("no time left lights none", ClashLayout.bulbsLit(0), 0)
	t.equal("a sliver of time still lights one bulb", ClashLayout.bulbsLit(0.01), 1)
	t.equal("half the window is ten bulbs", ClashLayout.bulbsLit(1.5), 10)
	t.equal("bulbs are never more than 20 or fewer than 0", ClashLayout.bulbsLit(99), 20)
	t.equal("a bad value is dark", ClashLayout.bulbsLit(0 / 0), 0)
	t.equal("bulbs follow ceil(20 x r / 3)", ClashLayout.bulbsLit(1.0), math.ceil(20 * 1.0 / 3))
	t.check("5 lit bulbs are hot", ClashLayout.bulbHot(5))
	t.check("6 lit bulbs are not", not ClashLayout.bulbHot(6))
	t.check("no bulbs are not hot", not ClashLayout.bulbHot(0))
	t.equal("the start lamps are dark at the open", ClashLayout.readyLamps(0), 0)
	t.equal("one start lamp after the first third", ClashLayout.readyLamps(0.01), 1)
	t.equal("all three lit before the sweep", ClashLayout.readyLamps(Config.AuraClash.GetReadySeconds - 0.01), u.ReadyLamps)
	t.equal("the remaining time clamps to the window", ClashLayout.remaining(100, 90), 0)
	t.equal("the remaining time is the whole window at the sweep start", ClashLayout.remaining(10, 10), Config.AuraClash.StopWindowSeconds)

	-- The needle is the server's meter: the same function ---------------------------------------------------------------------------
	local ClashRules = t.load("src/shared/ClashRules.luau")
	for _, elapsed in { -1, 0, 0.1, 0.5, 1, 1.7, 2.9 } do
		t.near(
			"needle position at " .. elapsed .. " s is ClashRules.position",
			ClashLayout.positionAt(100 + elapsed, 100, 0.85),
			ClashRules.position(elapsed, 0.85),
			1e-9
		)
	end

	-- One decision per state: the face, and whether it takes a tap --------------------------------------------------------------------
	t.equal("waiting is a wait face", ClashLayout.faceFor("waiting"), "wait")
	t.equal("ready is a wait face", ClashLayout.faceFor("ready"), "wait")
	t.equal("a shut window is a wait face", ClashLayout.faceFor("closed"), "wait")
	t.equal("the sweep is a live Stop", ClashLayout.faceFor("sweep"), "go")
	t.equal("locked reads Locked", ClashLayout.faceFor("locked"), "locked")
	t.equal("a round result is two plates", ClashLayout.faceFor("round"), "plates")
	t.equal("a finished match is Rematch and Done", ClashLayout.faceFor("match"), "choice")
	t.equal("the intro shows no block", ClashLayout.faceFor("intro"), "none")
	for _, phase in ClashLayout.Phases do
		t.check(phase .. ": only the sweep takes a Stop tap", ClashLayout.stopLive(phase) == (phase == "sweep"))
	end

	-- The lock lamp rule: theirs lights only after your own lock or the close ---------------------------------------------------------------
	for _, youLocked in { false, true } do
		for _, closed in { false, true } do
			for _, oppStopped in { false, true } do
				local lamps = ClashLayout.lampsFor(youLocked, oppStopped, closed)
				local label = ("lamps (you %s, closed %s, they %s)"):format(tostring(youLocked), tostring(closed), tostring(oppStopped))
				t.equal(label .. ": yours is your own lock", lamps.you, youLocked)
				t.equal(label .. ": theirs", lamps.opp, oppStopped and (youLocked or closed))
				if not youLocked and not closed then
					t.check(label .. ": theirs stays dark before your lock", not lamps.opp)
				end
			end
		end
	end

	-- The result plates -----------------------------------------------------------------------------------------------------------------------------
	local result = { offs = { 9, 4 }, positions = { 0.09, -0.04 }, missed = { false, false }, perfect = { false, false }, winnerSeat = 2 }
	local plates = ClashLayout.plates(result, 1)
	t.equal("your plate shows your off", plates.you.text, "9")
	t.equal("their plate shows theirs", plates.opp.text, "4")
	t.check("the closer stop wins the plate", plates.opp.win and not plates.you.win)
	local seat2 = ClashLayout.plates(result, 2)
	t.equal("from seat 2 your plate is seat 2's off", seat2.you.text, "4")
	t.check("...and it is the winner", seat2.you.win)
	local missed =
		ClashLayout.plates({ offs = { 100, 7 }, positions = { false, 0.07 }, missed = { true, false }, perfect = { false, false }, winnerSeat = 2 }, 1)
	t.equal("a missed stop reads Missed", missed.you.text, ClashLayout.Copy.Missed)
	t.equal("a missed stop has no pin", missed.you.x, nil)
	t.check("the plate text is never red-coded", missed.you.missed and not missed.you.win)
	t.check("a perfect stop shows the ribbon", ClashLayout.perfectRibbon({ perfect = { true, false }, positions = { 0.02, 0.2 } }, 2, 0))
	t.check("a clean round has no ribbon", not ClashLayout.perfectRibbon(result, 1, 0))
	t.check("the ribbon follows the raw stop under the limit", ClashLayout.perfectRibbon({ perfect = { false, false }, positions = { 0.03, 0.5 } }, 1, 0))
	t.check("...and not one just over it", not ClashLayout.perfectRibbon({ perfect = { false, false }, positions = { 0.036, 0.5 } }, 1, 0))
	t.check("a missed stop is never perfect", not ClashLayout.perfectRibbon({ perfect = { false, false }, positions = { false, 0.5 } }, 1, 0))

	-- The verdict: never a loss colour --------------------------------------------------------------------------------------------------------------
	t.equal("winning reads You win!", ClashLayout.verdict(1, 1, false).text, "You win!")
	t.equal("winning is the gold tone", ClashLayout.verdict(1, 1, false).tone, "win")
	t.equal("losing reads Good match", ClashLayout.verdict(2, 1, false).text, "Good match")
	t.equal("losing is the quiet tone, not a loss tone", ClashLayout.verdict(2, 1, false).tone, "keep")
	t.equal("a draw reads Draw", ClashLayout.verdict(nil, 1, true).text, "Draw")
	local words = table.concat({ ClashLayout.Copy.Keep, ClashLayout.Copy.Missed, ClashLayout.Copy.Draw }, " "):lower()
	for _, bad in { "lose", "lost", "loss", "defeat", "fail", "wrong" } do
		t.check("no word '" .. bad .. "' on the overlay", not string.find(words, bad, 1, true))
	end

	-- Numbers on the aura strip ------------------------------------------------------------------------------------------------------------------------
	t.equal("a whole number is plain", ClashLayout.formatAura(5), "5")
	t.equal("a fraction has one decimal", ClashLayout.formatAura(1.2), "1.2")
	t.equal("a tiny bonus rounds to one decimal", ClashLayout.formatAura(0.75), "0.8")
	t.equal("zero is 0", ClashLayout.formatAura(0), "0")
	t.equal("a bad value is 0", ClashLayout.formatAura(0 / 0), "0")
	local win = ClashLayout.auraStrip({ gained = 5, setBonus = 1.2, shown = 17, best = 108 }, true)
	t.equal("a win shows what it earned", win.primary, "+5")
	t.check("...not as kept", not win.kept)
	t.equal("the set bonus rides as a chip", win.setBonus, "+1.2")
	t.check("the goal bar is a share", win.goal >= 0 and win.goal <= 1)
	local keep = ClashLayout.auraStrip({ gained = 0, shown = 120, best = 120 }, false)
	t.check("a finished loss says what was kept", keep.kept)
	t.equal("...the shown total", keep.primary, "120")
	t.equal("no bonus, no chip", keep.setBonus, nil)
	t.equal("no aura message yet shows a plain zero gain", ClashLayout.auraStrip(nil, true).primary, "+0")

	-- The disclosure: the line exists, says what the bonus is and that it is never taken -------------------------------------------------------------
	local line = ClashLayout.setBonusLine()
	t.check("the line states the bonus", string.find(line, "25%", 1, true) ~= nil)
	t.check("the line says it is never taken", string.find(line:lower(), "never taken", 1, true) ~= nil)
	t.equal("the percent comes from Config", ClashLayout.setBonusPercent(), math.floor(Config.AuraClash.SetBonus * 100 + 0.5))
	t.equal("the disclosure reads exactly as the policy words say", line, "Worn set bonus +25% aura, never taken.")
	t.check("the disclosure is not a bare switch: the line is long enough to mean something", #line >= 30 and #line <= 60)
	t.check("the disclosure flag is on", Config.AuraClash.DisclosureShown == true)
	-- the plates carry the unit that says lower wins, and the pill ends on Final
	t.equal("a plate says off beside its number", ClashLayout.Copy.Off, "off")
	t.equal("the pill says Final at the end", ClashLayout.Copy.Final, "Final")
	t.check(
		"the plate unit and the Final pill are drawn",
		string.find(fs.readFile("src/client/ClashMeter.luau"), "COPY.Off", 1, true) ~= nil
			and string.find(fs.readFile("src/client/ClashMeter.luau"), "COPY.Final", 1, true) ~= nil
	)
	-- The bonus can never pay unseen: it pays whenever a complete set is worn, so the disclosure must always be built and mounted
	-- in the client (the scan below).
	t.check("the set bonus pays unconditionally, so DisclosureShown must stay true", Config.AuraClash.DisclosureShown == true)
	-- The rematch notice (policy PA-2.4) is on the result: the server's `rematchTake` answer reaches the player as words, and only
	-- while the take is on.
	local wasLive = Config.Aura.TakeLive
	Config.Aura.TakeLive = true
	t.equal("no take today reads as the policy says", ClashLayout.rematchNotice(false), "Rematch (no take today)")
	t.equal("a take that is still possible says so", ClashLayout.rematchNotice(true), "Rematch: winner may take aura")
	t.equal("no answer shows nothing", ClashLayout.rematchNotice(nil), nil)
	t.equal("a forged answer shows nothing", ClashLayout.rematchNotice("yes"), nil)
	Config.Aura.TakeLive = false
	t.equal("with the take switched off nothing is shown", ClashLayout.rematchNotice(false), nil)
	Config.Aura.TakeLive = wasLive
	local cutsceneSource = fs.readFile("src/client/MogCutscene.luau")
	t.check(
		"the cutscene turns a rematchTake message into the notice",
		string.find(cutsceneSource, 'kind == "rematchTake"', 1, true) ~= nil
			and string.find(cutsceneSource, "ClashLayout.rematchNotice(msg.takes)", 1, true) ~= nil
	)
	local mog = fs.readFile("src/client/Mog.luau")
	local meter = fs.readFile("src/client/ClashMeter.luau")
	t.check("the challenge cards and the menu mount the disclosure", select(2, string.gsub(mog, "bonusDisclosure%(%)", "")) >= 4)
	t.check("the menu mounts the set list", string.find(mog, "ClashLayout.setBonusLine()", 1, true) ~= nil)
	t.check("the result mounts the disclosure", string.find(meter, "ClashLayout.setBonusLine()", 1, true) ~= nil)
	t.check("the result shows the line when a set is worn or paid", string.find(meter, "setLine = self:_wearsSet()", 1, true) ~= nil)

	-- The worn gear: only an owned item in its right slot counts (AuraRules M4) ---------------------------------------------------------------------------
	local Catalog = t.load("src/shared/Catalog.luau")
	local CosmeticSets = t.load("src/shared/CosmeticSets.luau")
	local set = CosmeticSets.List[1]
	-- Sets ship switched off (pets only, R-0070); these rules are checked with them on.
	local setsWere = Config.AuraClash.SetsLive
	Config.AuraClash.SetsLive = true
	-- Restored however the block ends, so a failing check cannot leave sets on for the specs after it.
	local ok, err = pcall(function()
		local equipped = { Hat = set.hats[1], Back = set.backs[1], Pet = set.pets[1] }
		local inventory = { [set.hats[1]] = true, [set.backs[1]] = true, [set.pets[1]] = true }
		t.equal("a full owned set is worn", ClashLayout.wornSetId(equipped, inventory), set.id)
		t.equal("...and shows 3 of 3", ClashLayout.setProgress(set.id, equipped, inventory), 3)
		local notOwned = { [set.hats[1]] = true, [set.backs[1]] = true }
		t.equal("an unowned pet breaks the set", ClashLayout.wornSetId(equipped, notOwned), nil)
		t.equal("...and the progress is 2", ClashLayout.setProgress(set.id, equipped, notOwned), 2)
		Config.AuraClash.SetsLive = setsWere
		t.equal("with sets off a full set is not worn", ClashLayout.wornSetId(equipped, inventory), nil)
		Config.AuraClash.SetsLive = true
		local wrongSlot = { Hat = set.backs[1], Back = set.hats[1], Pet = set.pets[1] }
		t.equal("a back item in the hat slot counts for nothing", ClashLayout.wornSetId(wrongSlot, inventory), nil)
		local h, b, p = ClashLayout.wornRarities(wrongSlot, inventory)
		t.equal("...no rarity from the wrong slot (hat)", h, nil)
		t.equal("...no rarity from the wrong slot (back)", b, nil)
		t.check("...but the right slot still reads", p ~= nil and Catalog.get(set.pets[1]).rarity == p)
		t.equal("the widening is 0 while the perk is not live", ClashLayout.wornWiden(equipped, inventory), 0)
		t.check("the perk is not live", Config.AuraClash.Perk.PerksLive == false)
	end)
	Config.AuraClash.SetsLive = setsWere
	if not ok then
		error(err, 0)
	end
end
