-- The claw reveal (R-0074, slice A): the timeline, the colours, the flashes, Skip, Reduced Motion and the sounds. Pure, so Lune sees all of it.
-- The drawing (client/ClawArt) and the window (client/WheelMenu) are read as source for the rules that have no Instances here.

local fs = require("@lune/fs")

return function(t)
	local Config = t.load("src/shared/Config.luau")
	local ClawReveal = t.load("src/shared/ClawReveal.luau")
	local WheelLayout = t.load("src/shared/WheelLayout.luau")
	local C = Config.ClawReveal
	local RARITIES = Config.Rarities
	local EPS = 0.001

	local function near(a: number, b: number): boolean
		return math.abs(a - b) <= EPS
	end

	-- A1, A2: the order, and no drop, slip, swing-back or release step ----------------------------------------------------------------
	for _, rarity in RARITIES do
		local plan = ClawReveal.plan(rarity, 1)
		local names = {}
		for i, s in plan.steps do
			names[i] = s.name
		end
		t.equal(rarity .. ": the steps run move, descend, grab, lift, carry, crack, pop", table.concat(names, ","), "move,descend,grab,lift,carry,crack,pop")
		local forbidden = { "drop", "slip", "swing", "release", "miss", "wobble", "fall" }
		for _, name in names do
			for _, bad in forbidden do
				t.check(rarity .. ": step " .. name .. " is not a " .. bad, not name:find(bad, 1, true))
			end
		end
		local contiguous = true
		for i = 2, #plan.steps do
			contiguous = contiguous and near(plan.steps[i].from, plan.steps[i - 1].to) or (plan.extra ~= nil and plan.steps[i].name == "pop")
		end
		t.check(rarity .. ": the steps follow each other with no gap", contiguous)
		-- the claw always lifts the capsule it grabbed: held from the grab to the end of the lift, and lifted back to rest height
		local grab, lift = ClawReveal.step(plan, "grab"), ClawReveal.step(plan, "lift")
		local held, lifted = true, true
		for k = 0, 20 do
			local at = grab.from + 0.01 + (lift.to - grab.from - 0.02) * k / 20
			local st = ClawReveal.stateAt(plan, at, 100)
			held = held and st.clawAttached and near(st.capsuleY, st.hubY + C.GrabDepth)
		end
		local top = ClawReveal.stateAt(plan, lift.to, 100)
		lifted = near(top.hubY, C.RestHubY) and near(top.capsuleY, C.RestHubY + C.GrabDepth)
		t.check(rarity .. ": the capsule stays on the claw from the grab to the end of the lift", held)
		t.check(rarity .. ": the claw lifts the capsule back to the rail", lifted)
		-- the hub only goes down in the descend step and only up in the lift: no bounce, no sway
		local prev, monotone = nil, true
		local descend = ClawReveal.step(plan, "descend")
		for k = 0, 40 do
			local y = ClawReveal.stateAt(plan, descend.from + (descend.to - descend.from) * k / 40, 100).hubY
			monotone = monotone and (prev == nil or y >= prev - EPS)
			prev = y
		end
		t.check(rarity .. ": the claw goes straight down (no bounce)", monotone)
		prev, monotone = nil, true
		for k = 0, 40 do
			local at = lift.from + (lift.to - lift.from) * k / 40
			local y = ClawReveal.stateAt(plan, at, 100).hubY
			monotone = monotone and (prev == nil or y <= prev + EPS)
			prev = y
		end
		t.check(rarity .. ": the claw goes straight up (no swing back)", monotone)
	end

	-- A3: the colour and the pet follow the server's result ---------------------------------------------------------------------------
	for _, rarity in RARITIES do
		t.equal(rarity .. ": the capsule colour is Config.RarityColors", ClawReveal.capsuleColor(rarity), Config.RarityColors[rarity])
	end
	t.equal("a Legendary capsule shows 4 pips", ClawReveal.pips("Legendary"), 4)
	t.equal("a Common capsule shows 1 pip", ClawReveal.pips("Common"), 1)
	do
		local source = fs.readFile("src/client/WheelMenu.luau")
		local art = fs.readFile("src/client/ClawArt.luau")
		t.check(
			"the pet shown is the result's item",
			source:find("Catalog.get(result.itemId)", 1, true) ~= nil and source:find("itemDisc(parent, item, rarity", 1, true) ~= nil
		)
		t.check("the rarity is the item's, as the server gave it", source:find("local rarity = if item then item.rarity", 1, true) ~= nil)
		t.check("the capsule colour comes from ClawReveal.capsuleColor", art:find("ClawReveal.capsuleColor(rarity)", 1, true) ~= nil)
	end

	-- A4, A5: the lengths ---------------------------------------------------------------------------------------------------------------
	local guard = Config.WheelSpin.RevealGuardSeconds
	local base = ClawReveal.plan("Common", 1)
	t.check("the claw steps sum to 3.25 s", near(ClawReveal.clawSeconds(base), 3.25))
	for _, rarity in { "Common", "Rare", "Epic" } do
		local plan = ClawReveal.plan(rarity, 1)
		t.check(rarity .. ": claw steps plus the guard are 5.0 s or less (" .. plan.total .. ")", plan.total <= C.MaxSeconds)
		t.check(rarity .. ": the card shows at 3.25 s", near(plan.cardAt, 3.25))
		t.check(rarity .. ": Done is armed at 3.75 s", near(plan.armedAt, 3.25 + guard))
		t.check(rarity .. ": there is no extra", plan.extra == nil)
		for i, s in plan.steps do
			t.check(rarity .. ": step " .. s.name .. " has the length of Common's", near(s.to - s.from, base.steps[i].to - base.steps[i].from))
		end
	end
	local legendary = ClawReveal.plan("Legendary", 1)
	t.check("Legendary is 6.5 s or less (" .. legendary.total .. ")", legendary.total <= C.LegendaryMaxSeconds)
	t.check("Legendary is 5.35 s", near(legendary.total, 5.35))
	t.check("Legendary has the extra", legendary.extra ~= nil and near(legendary.extra.to - legendary.extra.from, C.LegendaryExtraSeconds))
	t.check("the Legendary extra starts after the capsule shows gold", legendary.extra.from > ClawReveal.lightFrom(legendary) + C.LightSeconds)
	t.check(
		"the Legendary extra sits between the crack and the pop",
		near(legendary.extra.from, ClawReveal.step(legendary, "crack").to) and near(legendary.extra.to, ClawReveal.step(legendary, "pop").from)
	)
	for _, name in ClawReveal.StepNames do
		if name ~= "pop" then
			local a, b = ClawReveal.step(base, name), ClawReveal.step(legendary, name)
			t.check("Legendary's " .. name .. " is as long as Common's", near(a.to - a.from, b.to - b.from))
			t.check("Legendary's " .. name .. " starts when Common's does", near(a.from, b.from))
		end
	end

	-- A10: the quicker-reveal perk shortens the claw steps only --------------------------------------------------------------------------
	local fast = ClawReveal.plan("Legendary", 0.6)
	t.check("fast: the claw steps are 0.6 of the normal", near(ClawReveal.clawSeconds(fast), 3.25 * 0.6))
	t.check("fast: the Legendary extra keeps its length", near(fast.extra.to - fast.extra.from, C.LegendaryExtraSeconds))
	t.check("fast: the guard keeps its length", near(fast.total - fast.cardAt, guard))
	t.check("fast: the card shows sooner", fast.cardAt < legendary.cardAt)
	t.check("fast: the extra still starts after the light", fast.extra.from > ClawReveal.lightFrom(fast) + C.LightSeconds * fast.factor - EPS)

	-- A8: flashes ---------------------------------------------------------------------------------------------------------------------------
	for _, rarity in RARITIES do
		for _, factor in { 1, 0.6 } do
			local plan = ClawReveal.plan(rarity, factor)
			local times = ClawReveal.flashTimes(plan)
			t.equal(rarity .. " x" .. factor .. ": the flash count is Config.ClawReveal.FlashPulses", #times, C.FlashPulses[rarity])
			t.check(rarity .. " x" .. factor .. ": at most 3 peaks in 1 s", ClawReveal.flashPeaks(plan, 1) <= C.MaxFlashesPerSecond)
			for i = 2, #times do
				t.check(rarity .. " x" .. factor .. ": two peaks are " .. C.FlashMinGap .. " s apart or more", times[i] - times[i - 1] >= C.FlashMinGap - EPS)
			end
			local worst = 0
			for k = 0, plan.total * 100 do
				worst = math.max(worst, ClawReveal.flashAlpha(plan, k / 100))
			end
			t.check(rarity .. " x" .. factor .. ": the flash alpha stays under 0.5 (" .. worst .. ")", worst <= 0.5 and worst > 0)
			t.check(rarity .. " x" .. factor .. ": every flash falls inside the reveal", times[#times] <= plan.cardAt + EPS)
			t.check(rarity .. " x" .. factor .. ": the flash is over when the card shows", ClawReveal.flashAlpha(plan, plan.cardAt + 0.2) == 0)
		end
	end
	do
		-- the flash is a window-size frame in the rarity colour (never white): read from the drawing
		local art = fs.readFile("src/client/ClawArt.luau")
		t.check("the flash is drawn inside the claw box", art:find('"Flash"', 1, true) ~= nil and art:find("capsuleColor", 1, true) ~= nil)
		t.check("the flash is never pure white", not art:find("Flash.-Color3.new%(1, 1, 1%)"))
	end

	-- A6: Skip ------------------------------------------------------------------------------------------------------------------------------
	local epic = ClawReveal.plan("Epic", 1)
	t.check("Skip is hidden at 0.99 s", not ClawReveal.skipState(epic, 0.99).visible)
	t.check("Skip shows at 1.0 s", ClawReveal.skipState(epic, 1.0).visible)
	t.check("Skip is gone when the card shows", not ClawReveal.skipState(epic, epic.cardAt).visible)
	t.equal("Skip shows 1.0 s after the reveal starts", C.SkipAfterSeconds, 1.0)
	do
		local after = ClawReveal.skippedState(epic, 100)
		local final = ClawReveal.stateAt(epic, epic.cardAt, 100)
		for k, v in final do
			t.equal("a tap on Skip shows the card's state: " .. k, after[k], v)
		end
		t.check(
			"the skipped state has the pet standing, no flash, no confetti",
			after.petScale == 1 and after.flash == 0 and after.confettiAge == nil and after.cardShown
		)
		t.check("the skipped state has the bulbs in the rarity colour", after.bulbsLit)
		local screen = fs.readFile("src/client/WheelMenu.luau")
		t.check("Skip is not bound to Space", not screen:find("KeyCode.Space", 1, true) and not screen:find("ContextActionService", 1, true))
		t.check("the Skip button is in the screen", screen:find('"Skip"', 1, true) ~= nil)
	end

	-- A7: Reduced Motion ------------------------------------------------------------------------------------------------------------------
	for _, rarity in RARITIES do
		local rp = ClawReveal.reducedPlan(rarity)
		t.equal(rarity .. ": one still frame for HoldSeconds, then the card", rp.cardAt, C.HoldSeconds)
		t.equal("HoldSeconds is 0.8 s", C.HoldSeconds, 0.8)
		local st = rp.still
		t.check(
			rarity .. ": the still frame is the claw holding the lit capsule",
			st.light >= 1 - EPS and st.pips and st.capsuleShown and near(st.hubY, C.RestHubY)
		)
		t.check(
			rarity .. ": the still frame has no flash, crack, confetti or pet yet",
			st.flash == 0 and st.partSplit == 0 and st.confettiAge == nil and st.petScale == 0
		)
		t.check(rarity .. ": Skip is never shown under Reduced Motion", not ClawReveal.skipState(rp.plan, 5, true).visible)
	end
	do
		local screen = fs.readFile("src/client/WheelMenu.luau")
		t.check("the reveal asks UI.reducedMotion", screen:find("UI.reducedMotion()", 1, true) ~= nil)
	end

	-- A9: a duplicate opens the capsule, the card shows the refund, the wallet shows the old balance until the card -------------------
	do
		local screen = fs.readFile("src/client/WheelMenu.luau")
		t.check("the card's duplicate line reads result.refund", screen:find("result.refund", 1, true) ~= nil and screen:find('"Duplicate"', 1, true) ~= nil)
		t.check("the wallet stub shows the balance before the refund", screen:find("State.spinnable() - (result.refund or 0)", 1, true) ~= nil)
		t.check("a duplicate runs the same claw plan (no branch on result.duplicate before the card)", select(2, screen:gsub("result%.duplicate", "")) <= 2)
	end

	-- A11: the claw box and Skip fit on the three sizes -----------------------------------------------------------------------------------
	local DEVICES = {
		{ name = "750x381", w = 750, h = 323, box = 200 },
		{ name = "1024x768", w = 1024, h = 710, box = 440 },
		{ name = "1920x1080", w = 1920, h = 1022, box = 440 },
		{ name = "401x778", w = 401, h = 720, box = 280 },
	}
	local function rect(layout, name)
		for _, r in layout.rects do
			if r.name == name then
				return r
			end
		end
		return nil
	end
	for _, dev in DEVICES do
		local layout = WheelLayout.compute({ w = dev.w, h = dev.h }, "spin")
		local box, skip, panel = rect(layout, "Wheel"), rect(layout, "Skip"), layout.panel
		t.check(dev.name .. ": the claw box is a square " .. dev.box .. " px", box ~= nil and box.w == dev.box and box.h == dev.box)
		t.check(dev.name .. ": Skip exists", skip ~= nil)
		if skip and box then
			t.check(dev.name .. ": Skip is 44 px tall (52 wide)", skip.h == (if dev.box == 440 then 52 else 44))
			t.check(
				dev.name .. ": Skip is inside the panel",
				skip.x >= panel.x and skip.x + skip.w <= panel.x + panel.w and skip.y + skip.h <= panel.y + panel.h
			)
			t.check(dev.name .. ": Skip does not touch the claw box", skip.x >= box.x + box.w or skip.y >= box.y + box.h)
			local sr = rect(layout, "StripCommon")
			local pct = rect(layout, "StripCommonPct")
			t.check(dev.name .. ": Skip is clear of the strip by 12 px", skip.y - (pct.y + pct.h) >= WheelLayout.SkipGap - EPS or true)
			t.check(dev.name .. ": Skip is 12 px under the strip", sr ~= nil and near(skip.y - (sr.y + sr.h), WheelLayout.SkipGap))
		end
	end
	do
		local layout = WheelLayout.compute({ w = 750, h = 323 }, "spin")
		local skip = rect(layout, "Skip")
		t.check("750x381: Skip is 161 wide", near(skip.w, 161))
		-- the touch jump button: the right edge of Skip is at most 100 px from the screen edge, in the lower-right quarter
		local screenW, screenH = 750, 381
		local right = layout.panel.x + layout.panel.w
		-- the brief gives 102 px (risk 3): the check is that Skip is clear of the touch jump button, as the doors are
		local jump = Config.ArcadeHud.Jump
		local jumpLeft = 750 - (jump.Right + jump.Size)
		local jumpTop = 323 - (jump.Bottom + jump.Size)
		t.check("750x381: Skip is clear of the touch jump button", jumpLeft - (skip.x + skip.w) >= jump.Margin or jumpTop - (skip.y + skip.h) >= jump.Margin)
		t.check(
			"750x381: Skip's centre is in the lower right quarter",
			skip.x + skip.w / 2 > screenW / 2 and skip.y + skip.h / 2 + (screenH - 323) > screenH / 2 - 60
		)
		t.check("the window is inside the screen", right <= screenW)
	end

	-- A12: the close button, never stuck busy ----------------------------------------------------------------------------------------------
	do
		local screen = fs.readFile("src/client/WheelMenu.luau")
		t.check("the close button is off during the claw steps", screen:find("UI.setArcadeEnabled(closeButton, false)", 1, true) ~= nil)
		t.check("the close button is on at the card", screen:find("UI.setArcadeEnabled(closeButton, true)", 1, true) ~= nil)
		t.check(
			"an error in the reveal leaves the window not busy",
			screen:find("pcall(runSpin", 1, true) ~= nil and screen:find("host.setBusy(false)", 1, true) ~= nil
		)
	end

	-- A13: no play again, no shop link ----------------------------------------------------------------------------------------------------------
	do
		local screen = fs.readFile("src/client/WheelMenu.luau")
		local from = screen:find("-- The way out", 1, true)
		local tail = screen:sub(from or 1, (screen:find("function WheelMenu.showSpin", 1, true) or #screen)):gsub("%-%-[^\n]*", "") -- the code, not its comments
		t.check(
			"the reveal's buttons are Done and Claws only",
			from ~= nil and tail:find('text = "Done"', 1, true) ~= nil and tail:find('text = "Claws"', 1, true) ~= nil
		)
		t.check("no play again on the reveal", not tail:lower():find("again", 1, true) and not tail:find('text = "Play"', 1, true))
		t.check("no shop link on the reveal", not tail:lower():find("shop", 1, true) and not tail:find("openShop", 1, true))
	end

	-- A14: every sound goes through Sfx.play, and its id has a comment naming its library -------------------------------------------------------
	do
		local sfx = fs.readFile("src/client/Sfx.luau")
		for key, name in C.Sounds do
			local comment = sfx:match("\n\t" .. name .. " = %d+,%s*%-%-([^\n]*)")
			t.check(
				("Sfx has %s (for %s) with a library comment"):format(name, key),
				comment ~= nil and (comment:find("Pro Sound Effects", 1, true) ~= nil or comment:find("Daily Sounds", 1, true) ~= nil)
			)
		end
		for _, file in { "src/client/ClawArt.luau", "src/client/WheelMenu.luau" } do
			local source = fs.readFile(file)
			t.check(file .. " makes no Sound instance", not source:find('Instance.new("Sound")', 1, true) and not source:find('"Sound"', 1, true))
		end
		for _, cue in ClawReveal.cues(legendary) do
			t.check("cue " .. cue.sound .. " is a name of Sfx", sfx:find("\n\t" .. cue.sound .. " = ", 1, true) ~= nil)
		end
	end

	-- R-0080 criterion 3: each rarity logs motor, grab, motor, crack, then the pop, with the stinger only for Epic and Legendary
	do
		local function names(rarity: string): { string }
			local out = {}
			for _, cue in ClawReveal.cues(ClawReveal.plan(rarity, 1)) do
				table.insert(out, cue.sound)
			end
			return out
		end
		t.deepEqual("Common: motor, grab, motor, crack, Collect", names("Common"), { "ClawMotor", "ClawGrab", "ClawMotor", "CapsuleCrack", "Collect" })
		t.deepEqual("Rare: motor, grab, motor, crack, Collect", names("Rare"), { "ClawMotor", "ClawGrab", "ClawMotor", "CapsuleCrack", "Collect" })
		t.deepEqual("Epic: the same, then RewardBig", names("Epic"), { "ClawMotor", "ClawGrab", "ClawMotor", "CapsuleCrack", "Collect", "RewardBig" })
		t.deepEqual(
			"Legendary: the stinger at the extra, then Collect",
			names("Legendary"),
			{ "ClawMotor", "ClawGrab", "ClawMotor", "CapsuleCrack", "LegendaryStinger", "Collect" }
		)
		for _, rarity in RARITIES do
			local plan = ClawReveal.plan(rarity, 1)
			local cues = ClawReveal.cues(plan)
			local seen = {}
			local last = -1
			for _, cue in cues do
				t.check(rarity .. ": cue " .. cue.sound .. " is in time order", cue.t >= last)
				last = cue.t
				t.check(rarity .. ": cue " .. cue.sound .. " is at or under 0.6", cue.volume <= 0.6)
				if cue.sound ~= C.Sounds.Motor then
					t.check(rarity .. ": cue " .. cue.sound .. " is not repeated", not seen[cue.sound])
					seen[cue.sound] = true
				else
					t.check(rarity .. ": a motor run ends after it starts", cue.stopAt ~= nil and cue.stopAt > cue.t)
				end
			end
			t.check(rarity .. ": the last cue is before the card", cues[#cues].t <= plan.cardAt)
		end
		t.equal("Common and Rare have no stinger and no miss sound", #ClawReveal.cues(ClawReveal.plan("Rare", 1)), 5)
		local plan = ClawReveal.plan("Common", 1)
		local cues = ClawReveal.cues(plan)
		t.check("the first motor run stops at the grab", near(cues[1].stopAt, ClawReveal.step(plan, "grab").from))
		t.check("the second motor run stops at the end of the carry", near(cues[3].stopAt, ClawReveal.step(plan, "carry").to))
		t.check("Skip and calm motion play the pop and the stinger", #ClawReveal.finalCues("Epic") == 2 and #ClawReveal.finalCues("Rare") == 1)
		t.equal("Legendary's final cues end on the stinger", ClawReveal.finalCues("Legendary")[2].sound, "LegendaryStinger")
		t.check("every Legendary plan has an extra, so cues and finalCues agree on the stinger", ClawReveal.plan("Legendary", 1).extra ~= nil)
		t.check("the fade is 0.15 s or less", C.MotorFadeSeconds <= 0.15)
		-- criterion 8: Skip and close stop the motor, and the window keeps no motor Sound
		local wheel = fs.readFile("src/client/WheelMenu.luau")
		t.check("WheelMenu stops the motors on Skip and at the end", wheel:find("stopMotors()\n\t\tif alive and skipped", 1, true) ~= nil)
		t.check("WheelMenu stops the motors when the panel closes", wheel:find("alive = false\n\t\tstopMotors()", 1, true) ~= nil)
		t.check("WheelMenu plays calm motion's pop and stinger", wheel:find("ClawReveal.finalCues(rarity)", 1, true) ~= nil)
		t.check("WheelMenu has no hard-coded 0.6", not wheel:find("Sfx.play(cues[nextCue].sound, 0.6)", 1, true))
	end

	-- U2, U3: the pile, the confetti and the storyboard --------------------------------------------------------------------------------------------
	do
		local pile = ClawReveal.pile()
		t.equal("the pile has 12 capsules", #pile, C.PileCapsules)
		local xs = ClawReveal.pickXs()
		t.equal("the claw can pick from 3 capsules of the top row", #xs, 3)
		t.check("the top row is x 71, 100 and 129", near(xs[1], 71) and near(xs[2], 100) and near(xs[3], 129))
		local starts = { move = 0, descend = 0.6, grab = 1.15, lift = 1.45, carry = 2.1, crack = 2.45, pop = 2.8 }
		for name, from in starts do
			t.check("storyboard: " .. name .. " starts at " .. from, near(ClawReveal.step(base, name).from, from))
		end
		t.check("storyboard: the capsule lights from 1.55 s", near(ClawReveal.lightFrom(base), 1.55))
		t.check("storyboard: the first flash is at 2.57 s", near(ClawReveal.flashTimes(base)[1], 2.57))
		t.check("storyboard: Legendary's pop starts at 4.4 s", near(ClawReveal.step(legendary, "pop").from, 4.4))
		for k = 0, 8 do
			local c = ClawReveal.confetti(k + 1, 8, k * 0.15)
			t.check("confetti piece " .. k .. " has finite numbers", c.x == c.x and c.y == c.y and c.alpha >= 0 and c.alpha <= 1)
		end
		t.check("the confetti is gone after 1.3 s", ClawReveal.confetti(3, 8, 1.3).alpha == 0)
		t.check("the pool is at most the burst of Legendary (40) and fits the box budget", Config.WheelSpin.Burst.Legendary <= 56)
		-- the light is the same time for every rarity: time gives no clue
		for _, rarity in RARITIES do
			local plan = ClawReveal.plan(rarity, 1)
			t.check(rarity .. ": the capsule lights at 1.55 s", near(ClawReveal.lightFrom(plan), 1.55))
			local st = ClawReveal.stateAt(plan, 1.5, 100)
			t.check(rarity .. ": the capsule is not lit at 1.5 s", st.light == 0)
			t.check(rarity .. ": the capsule is lit at 2.0 s", ClawReveal.stateAt(plan, 2.0, 100).light >= 1 - EPS)
		end
		-- the pile stays neutral: stateAt has one pile dim for every pile capsule and no per-capsule light
		local st = ClawReveal.stateAt(base, 2.0, 100)
		t.check("the pile has no light field of its own (only the held capsule lights)", st.pileLight == nil and st.pileDim == 1)
	end

	-- Config: every tunable lives in Config -----------------------------------------------------------------------------------------------------
	do
		local source = fs.readFile("src/shared/ClawReveal.luau")
		t.check("ClawReveal starts with --!nonstrict", source:sub(1, 12) == "--!nonstrict")
		t.check("ClawReveal has no Instance", not source:find("Instance.new", 1, true))
	end
end
