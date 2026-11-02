-- The mog script (MC4): what the client does for each server message. The messages are built the way
-- MogService builds them (from MogTimeline), the plans run through MogScript, and the results are checked:
-- every shot lands exactly where the one before ends (no gaps, no overlaps), the pick shot is cut short by
-- the suspense when a read closes early, the ending follows the reveal, nobody's loser is ever in close-up,
-- both avatars stay in frame on an upright phone, the callouts are only the presets, the comfort modes
-- switch on the right things, and a Skip plans the first read again.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local Vector3, Vector2, CFrame = roblox.Vector3, roblox.Vector2, roblox.CFrame

return function(t)
	local MogScript = t.load("src/shared/MogScript.luau")
	local MogShots = t.load("src/shared/MogShots.luau")
	local MogTimeline = t.load("src/shared/MogTimeline.luau")
	local MogPedestals = t.load("src/shared/MogPedestals.luau")
	local MogMoves = t.load("src/shared/MogMoves.luau")
	local Config = t.load("src/shared/Config.luau")

	local cs = Config.MogCutscene
	local EPS = 1e-6
	local function near(a: number?, b: number): boolean
		return a ~= nil and math.abs(a - b) < EPS
	end

	-- Comfort ----------------------------------------------------------------------------------------
	t.equal("the default mode is Full", MogScript.resolveMode(nil, false, "Full"), "Full")
	t.equal("Reduced Motion picks Calm", MogScript.resolveMode(nil, true, "Full"), "Calm")
	t.equal("a chosen mode beats the default", MogScript.resolveMode("Off", false, "Full"), "Off")
	t.equal("...and beats Reduced Motion", MogScript.resolveMode("Full", true, "Full"), "Full")
	t.equal("a made-up mode is ignored", MogScript.resolveMode("Wild", false, "Full"), "Full")
	t.equal("...and so is a made-up default", MogScript.resolveMode(nil, false, "Wild"), "Full")
	t.equal("the config default is a real mode", MogScript.resolveMode(nil, false, cs.DefaultMode), cs.DefaultMode)
	local full = MogScript.comfort("Full", false)
	t.check("Full moves, shakes and tweens", full.shots and full.moving and full.shake and full.tweens)
	local calm = MogScript.comfort("Calm", false)
	t.check("Calm cuts to stills: no moving shots, no shake, no tweens", calm.shots and not calm.moving and not calm.shake and not calm.tweens)
	local off = MogScript.comfort("Off", false)
	t.check("Off leaves the camera alone but still animates the stage", not off.shots and not off.moving and not off.shake and off.tweens)
	t.check("Reduced Motion stills the tweens even in Full", not MogScript.comfort("Full", true).tweens and MogScript.comfort("Full", true).moving)

	-- Sets and roles -------------------------------------------------------------------------------------
	t.equal("the pad plays the casual set", MogScript.setFor("pad", "full", false), "casual")
	t.equal("...the short one after the first mog", MogScript.setFor("pad", "short", false), "casualShort")
	t.equal("...and for a rematch", MogScript.setFor("pad", "full", true), "casualShort")
	t.equal("in place plays singles", MogScript.setFor("inPlace", "full", false), "singles")
	t.equal("the stage plays the stage set", MogScript.setFor("stage", "stage", false), "stage")
	t.equal("the winner gets the winner's role", MogScript.roleFor(1, 1), "winner")
	t.equal("the loser gets the good game shot", MogScript.roleFor(1, 2), "other")
	t.equal("a draw gives both the good game shot", MogScript.roleFor(2, nil), "other")
	t.equal("more wins takes the mog", MogScript.matchWinnerSeat({ 2, 1 }), 1)
	t.equal("...either seat", MogScript.matchWinnerSeat({ 0, 2 }), 2)
	t.equal("level is a draw", MogScript.matchWinnerSeat({ 1, 1 }), nil)

	-- Names and callouts -----------------------------------------------------------------------------------
	t.equal("a short name stays whole", MogScript.shortName("Pixel Pete", 14), "Pixel Pete")
	t.equal("a long name is cut", MogScript.shortName("AVeryLongDisplayName", 14), "AVeryLongDispl")
	t.equal("...without splitting a character", MogScript.shortName("ééééééééééééééééé", 14), "éééééééééééééé")
	t.equal("the config cap applies", #MogScript.shortName(string.rep("x", 40)), cs.NameMax)

	-- Every string a sign can show is a preset from MogMoves.Callouts, filled with a move name or a display name.
	local C = MogMoves.Callouts
	local sampleNames = { "Ava", "Pixel Pete", "Sam" }
	local allowed = {}
	for key, template in C do
		if string.find(template, "%%s") then
			for _, name in sampleNames do
				allowed[template:format(name)] = key
			end
			for _, move in MogMoves.Moves do
				allowed[template:format(move.name)] = key
			end
		else
			allowed[template] = key
		end
	end
	local function onlyPresets(label: string, text: string?)
		t.check(label .. ": '" .. tostring(text) .. "' is a preset", text ~= nil and allowed[text] ~= nil)
	end
	local names = { "Ava", "Pixel Pete" }
	for _, reason in { "cycle", "signature", "flourish", "wash", "forfeit" } do
		for _, ws in { 1, 2, false } do
			for _, a in MogMoves.Order do
				for _, b in MogMoves.Order do
					local msg = { reason = reason, winnerSeat = if ws then ws else nil, moves = { a, b }, wins = { 1, 0 } }
					local label = ("%s winner %s %s v %s"):format(reason, tostring(ws), a, b)
					for _, sign in MogScript.moveSigns(msg) do
						onlyPresets(label, sign.text)
					end
					local effect = MogScript.effectSign(msg)
					if effect then
						onlyPresets(label, effect.text)
					end
					local won = MogScript.wonSign(msg, names)
					if won then
						onlyPresets(label, won.text)
					end
				end
			end
		end
	end
	for _, ws in { 1, 2, false } do
		onlyPresets("match sign", MogScript.matchSign(if ws then ws else nil, names))
	end
	onlyPresets("hint", MogPedestals.hint("Aura"))
	t.equal("Aura Farm beats Disrespect", MogPedestals.hint("Aura"), "beats Disrespect")
	t.equal("Disrespect beats Goofy", MogPedestals.hint("Disrespect"), "beats Goofy")
	t.equal("Goofy beats Aura Farm", MogPedestals.hint("Goofy"), "beats Aura Farm")
	t.check(
		"the hint shows for the first mogs only",
		MogPedestals.hintsOn(0) and MogPedestals.hintsOn(Config.MogStage.HintMogs - 1) and not MogPedestals.hintsOn(Config.MogStage.HintMogs)
	)
	t.equal("a missed pick reads No move", MogScript.moveSigns({ moves = { "Aura", "" } })[2].text, "No move")
	t.equal("a move reads its name", MogScript.moveSigns({ moves = { "Goofy", "" } })[1].text, "Goofy!")
	t.equal("a clean cycle read says Super effective over the winner", MogScript.effectSign({ reason = "cycle", winnerSeat = 2 }).seat, 2)
	t.equal("a signature read says so when the clash beat plays", MogScript.effectSign({ reason = "signature", winnerSeat = 1 }).when, "clash")
	t.equal("a flourish read hangs the line over the pair", MogScript.effectSign({ reason = "flourish", winnerSeat = 1 }).seat, "pair")
	t.equal("a wash says dead even in the reaction", MogScript.effectSign({ reason = "wash" }).when, "reaction")
	t.equal("a forfeit read has no effect line", MogScript.effectSign({ reason = "forfeit", winnerSeat = 1 }), nil)
	t.equal("nobody wins a wash", MogScript.wonSign({ winnerSeat = nil }, names), nil)
	t.equal("the winner's name goes in the sign", MogScript.wonSign({ winnerSeat = 2 }, names).text, "Pixel Pete takes the read")
	t.equal("no negative line names a loser", MogScript.matchSign(1, names), "Ava wins the mog")

	-- Server messages, built the way MogService builds them -----------------------------------------------------------
	local marks = { Vector3.new(137.4, 0.7, -20), Vector3.new(142.6, 0.7, -20) }
	local startClock = 100
	local function startMessage(introKind: string, layout: string, rematch: boolean?)
		local intro = MogTimeline.intro(introKind, { layout = layout, warp = not rematch })
		local beats = {}
		for _, beat in intro.beats do
			table.insert(beats, { name = beat.name, at = startClock + beat.at, ends = startClock + beat.ends })
		end
		local introEnds = startClock + intro.seconds
		return {
			kind = "start",
			layout = layout,
			intro = introKind,
			rematch = rematch == true,
			introBeats = beats,
			startedAt = startClock,
			warpAt = if layout == "pad" and intro.warpSeconds > 0 then startClock + cs.WarpFadeSeconds else nil,
			skipFrom = if intro.skipFrom then startClock + intro.skipFrom else nil,
			introEndsAt = introEnds,
			firstReadAt = introEnds + cs.PickSetupSeconds,
		}
	end
	local function revealMessage(opensAt: number, reason: string, ws: number?, wins: { number }, over: boolean, bothPickedAfter: number?)
		local window = MogTimeline.window(opensAt)
		local resolveAt = if bothPickedAfter then MogTimeline.earlyClose(window, opensAt + bothPickedAfter) else window.resolveAt
		local plan = MogTimeline.afterResolve(resolveAt, reason, over)
		local ending = if over
			then MogTimeline.afterMatch(plan.reactionEndsAt, { winner = wins[1] ~= wins[2], drawn = wins[1] == wins[2], rematch = true })
			else nil
		return {
			kind = "reveal",
			reason = reason,
			winnerSeat = ws,
			moves = { "Aura", "Disrespect" },
			wins = wins,
			showAt = plan.showAt,
			keyAt = plan.keyAt,
			clashAt = plan.clashAt,
			reactionAt = plan.reactionAt,
			reactionEndsAt = plan.reactionEndsAt,
			nextAt = plan.nextOpensAt,
			matchOver = over,
			cannonAt = ending and ending.cannonAt,
			winnerAt = ending and ending.winnerAt,
			endsAt = ending and ending.endsAt,
			resolveAt = resolveAt,
		},
			ending
	end
	local state = { mySeat = 1, names = names }

	-- A beat's length from the shots it plays.
	local function lengthOf(set: string, action, portrait: boolean?): number
		return MogShots.beatSeconds(set, action.beat, { portrait = portrait, role = action.role })
	end
	-- Every shot starts when the one before it ends, unless a later shot is meant to cut the earlier one short.
	local function shots(actions)
		local out = {}
		for _, a in actions do
			if a.kind == "shot" then
				table.insert(out, a)
			end
		end
		return out
	end

	-- The opening ----------------------------------------------------------------------------------------------------
	local startMsg = startMessage("full", "pad")
	local opening = MogScript.startPlan(startMsg)
	t.equal("a first mog on the pad plays the casual set", opening.set, "casual")
	local openingShots = shots(opening.actions)
	local names1 = {}
	for _, s in openingShots do
		table.insert(names1, s.beat)
	end
	t.equal("the opening shots run warp, establish, two close-ups, pick setup, pick", table.concat(names1, ","), "warp,establish,introA,introB,pickSetup,pick")
	t.check("the warp shot waits for the fade to finish", near(openingShots[1].at, startMsg.warpAt))
	t.check("the establishing shot starts when the beat does", near(openingShots[2].at, startMsg.introBeats[2].at))
	for i = 2, #openingShots - 1 do
		t.check(
			("%s ends exactly where %s begins"):format(openingShots[i].beat, openingShots[i + 1].beat),
			near(openingShots[i].at + lengthOf("casual", openingShots[i]), openingShots[i + 1].at)
		)
	end
	t.check("the pick shot opens with the first read", near(openingShots[#openingShots].at, startMsg.firstReadAt))
	local kinds = {}
	for _, a in opening.actions do
		kinds[a.kind] = (kinds[a.kind] or 0) + 1
	end
	t.check("the warp fades out and back in and walks the avatar on", kinds.fadeOut == 1 and kinds.fadeIn == 1 and kinds.walkOn == 1)
	t.check("each close-up has its name plaque", kinds.plaque == 2)
	t.check("Skip opens when the warp is over and closes with the intro", kinds.skipOpen == 1 and kinds.skipClose == 1)
	for _, a in opening.actions do
		if a.kind == "skipOpen" then
			t.check("...from the end of the warp", near(a.at, startClock + cs.WarpSeconds) and near(a.untilAt, startMsg.introEndsAt))
		end
	end
	t.check(
		"the pedestals rise as the pick setup begins",
		(function()
			for _, a in opening.actions do
				if a.kind == "rise" then
					return near(a.at, startMsg.introEndsAt)
				end
			end
			return false
		end)()
	)
	local sorted = true
	for i = 2, #opening.actions do
		if opening.actions[i].at < opening.actions[i - 1].at then
			sorted = false
		end
	end
	t.check("the actions come out in time order", sorted)

	local short = MogScript.startPlan(startMessage("short", "pad"))
	t.equal("after the first mog the set is the short one", short.set, "casualShort")
	local shortNames = {}
	for _, s in shots(short.actions) do
		table.insert(shortNames, s.beat)
	end
	t.equal("...one two-shot instead of three beats", table.concat(shortNames, ","), "warp,introShort,pickSetup,pick")
	local rematchPlan = MogScript.startPlan(startMessage("short", "pad", true))
	local rematchKinds = {}
	for _, a in rematchPlan.actions do
		rematchKinds[a.kind] = true
	end
	t.check("a rematch does not warp or fade", not rematchKinds.fadeOut and not rematchKinds.fadeIn and not rematchKinds.walkOn)
	t.equal("a rematch plays the short set", rematchPlan.set, "casualShort")
	local inPlace = MogScript.startPlan(startMessage("full", "inPlace"))
	local inPlaceKinds = {}
	for _, a in inPlace.actions do
		inPlaceKinds[a.kind] = true
	end
	t.equal("a busy pad plays singles", inPlace.set, "singles")
	t.check("...and nobody is moved or faded", not inPlaceKinds.fadeOut and not inPlaceKinds.walkOn)

	-- Skip -----------------------------------------------------------------------------------------------------------------
	local skipMsg = { introEndsAt = startClock + 3, firstReadAt = startClock + 3 + cs.PickSetupSeconds }
	local skipPlan = MogScript.skipIntroPlan(skipMsg)
	local skipShots = shots(skipPlan)
	t.equal("a Skip plans the pick setup and the pick again", skipShots[1].beat .. "," .. skipShots[2].beat, "pickSetup,pick")
	t.check("...at the earlier times", near(skipShots[1].at, skipMsg.introEndsAt) and near(skipShots[2].at, skipMsg.firstReadAt))
	local groups = {}
	for _, a in opening.actions do
		if a.kind == "shot" and (a.beat == "pickSetup" or a.beat == "pick") then
			groups[a.group] = true
		end
	end
	t.check("...replacing the first read's group, which a Skip cancels", groups.pick1 == true)
	for _, a in skipPlan do
		t.check("a skip action belongs to the first read's group", a.group == "pick1")
	end

	-- A read that closes early -----------------------------------------------------------------------------------------------
	local opensAt = startMsg.firstReadAt
	local cycle = revealMessage(opensAt, "cycle", 1, { 1, 0 }, false, 2.0)
	local plan = MogScript.revealPlan(cycle, state)
	local readShots = shots(plan)
	local beatNames = {}
	for _, s in readShots do
		table.insert(beatNames, s.beat)
	end
	t.equal("a cycle read plays suspense, reveal, reaction, reset and the next pick", table.concat(beatNames, ","), "suspense,reveal,reaction,reset,pick")
	t.check("the suspense cuts in when the read closes, before the pick shot would have ended", readShots[1].at < opensAt + Config.Mog.PickSeconds)
	t.check("...exactly the suspense length before the reveal", near(readShots[2].at - readShots[1].at, cs.SuspenseSeconds))
	for i = 1, #readShots - 1 do
		t.check(
			("%s ends exactly where %s begins"):format(readShots[i].beat, readShots[i + 1].beat),
			near(readShots[i].at + lengthOf("casual", readShots[i]), readShots[i + 1].at)
		)
	end
	t.check("the next pick opens when the server says the next read does", near(readShots[#readShots].at, cycle.nextAt))
	t.check("the reaction is on the read's winner", readShots[3].winnerSeat == 1)
	local sawSink, sawEffect, sawWon, sawPip = false, false, false, false
	for _, a in plan do
		if a.kind == "sink" then
			sawSink = near(a.at, readShots[1].at)
		elseif a.kind == "sign" and a.text == C.Beats then
			sawEffect = near(a.at, cycle.keyAt) and a.seat == 1
		elseif a.kind == "sign" and a.text == "Ava takes the read" then
			sawWon = near(a.at, cycle.reactionAt)
		elseif a.kind == "pip" then
			sawPip = near(a.at, cycle.reactionAt) and a.seat == 1 and a.wins == 1
		end
	end
	t.check("the pedestals sink at the suspense", sawSink)
	t.check("Super effective! pops at the key pose over the winner", sawEffect)
	t.check("the winner's sign and pip come with the reaction", sawWon and sawPip)
	local riseAt = nil
	for _, a in plan do
		if a.kind == "rise" then
			riseAt = a.at
		end
	end
	t.check("the pedestals rise again before the next read opens", riseAt ~= nil and near(riseAt, cycle.nextAt - cs.PickSetupSeconds))

	-- A clash, a wash -----------------------------------------------------------------------------------------------------------
	local signature = revealMessage(opensAt, "signature", 2, { 0, 1 }, false, 1.0)
	local clashShots = shots(MogScript.revealPlan(signature, state))
	local clashNames = {}
	for _, s in clashShots do
		table.insert(clashNames, s.beat)
	end
	t.equal("a signature read adds the clash beat", table.concat(clashNames, ","), "suspense,reveal,clash,reaction,reset,pick")
	for i = 1, #clashShots - 1 do
		t.check(
			("clash plan: %s ends exactly where %s begins"):format(clashShots[i].beat, clashShots[i + 1].beat),
			near(clashShots[i].at + lengthOf("casual", clashShots[i]), clashShots[i + 1].at)
		)
	end
	local wash = revealMessage(opensAt, "wash", nil, { 0, 0 }, false)
	local washShots = shots(MogScript.revealPlan(wash, state))
	t.equal("a wash shows both of them in a two-shot", washShots[3].beat, "reactionWash")
	t.check("...with nobody the winner", washShots[3].winnerSeat == nil)
	local washKinds = {}
	for _, a in MogScript.revealPlan(wash, state) do
		washKinds[a.kind] = true
	end
	t.check("a wash has no winner sign and no pip", not washKinds.pip)

	-- The end of the mog -------------------------------------------------------------------------------------------------------------------
	local last, ending = revealMessage(opensAt, "cycle", 1, { 2, 0 }, true, 2.0)
	local lastPlan = MogScript.revealPlan(last, state)
	local lastShots = shots(lastPlan)
	local lastNames = {}
	for _, s in lastShots do
		table.insert(lastNames, s.beat)
	end
	t.equal("the deciding read ends with the cannon and the winner moment", table.concat(lastNames, ","), "suspense,reveal,reaction,cannon,winner")
	t.check("the cannon opens when the server says", near(lastShots[4].at, ending.cannonAt))
	t.check("the winner moment follows the cannon exactly", near(lastShots[4].at + lengthOf("casual", lastShots[4]), lastShots[5].at))
	t.check("the cannon follows the reaction exactly", near(lastShots[3].at + lengthOf("casual", lastShots[3]), lastShots[4].at))
	t.check("the winner moment fills the time to the end", near(lastShots[5].at + lengthOf("casual", lastShots[5]), ending.endsAt))
	t.equal("the winner gets the orbit", lastShots[5].role, "winner")
	local loserState = { mySeat = 2, names = names }
	t.equal("the loser gets the good game two-shot", shots(MogScript.revealPlan(last, loserState))[5].role, "other")
	local over = { canRematch = true, rematch = { open = true, untilAt = ending.rematchUntil }, endsAt = ending.endsAt, winnerSeat = 1 }
	local overPlan = MogScript.overPlan(over, { mySeat = 1, names = names, endingPlanned = true })
	local overShots = shots(overPlan)
	t.equal("the end pedestals follow the winner moment", #overShots == 1 and overShots[1].beat, "end")
	t.check("...exactly when it ends", near(overShots[1].at, ending.endsAt))
	local hasRise, hasSign = false, false
	for _, a in overPlan do
		if a.kind == "endRise" then
			hasRise = near(a.opensAt, ending.endsAt) and near(a.closesAt, ending.rematchUntil)
		elseif a.kind == "sign" then
			hasSign = a.text == C.Consolation
		end
	end
	t.check("the end pedestals stay up for the rematch window", hasRise)
	t.check("the sign asks 'Good game! Rematch?'", hasSign)
	t.equal(
		"no rematch offered: no end pedestals",
		#shots(MogScript.overPlan({ canRematch = false, endsAt = ending.endsAt, winnerSeat = 1 }, { mySeat = 1, names = names, endingPlanned = true })),
		0
	)
	local skippedWinner = MogScript.skipWinnerPlan({ endsAt = ending.winnerAt + 0.3, rematchUntil = ending.winnerAt + 0.3 + cs.RematchSeconds }, true)
	t.check("skipping the winner moment moves the end pedestals up", near(shots(skippedWinner)[1].at, ending.winnerAt + 0.3))

	local forfeit = MogScript.overPlan(
		{ forfeit = true, winnerSeat = 1, winnerAt = 200, endsAt = 202.5, canRematch = false },
		{ mySeat = 1, names = names, endingPlanned = false }
	)
	local forfeitShots = shots(forfeit)
	t.equal("a forfeit goes straight to the winner moment with no cannon", #forfeitShots == 1 and forfeitShots[1].beat, "winner")
	local hasSkip = false
	for _, a in forfeit do
		if a.kind == "skipOpen" then
			hasSkip = true
		end
	end
	t.check("...and offers no Skip", not hasSkip)

	local draw, drawEnding = revealMessage(opensAt, "wash", nil, { 1, 1 }, true)
	local drawShots = shots(MogScript.revealPlan(draw, state))
	local drawNames = {}
	for _, s in drawShots do
		table.insert(drawNames, s.beat)
	end
	t.equal("a draw has no cannon", table.concat(drawNames, ","), "suspense,reveal,reactionWash,winner")
	t.equal("...and both clients get the good game shot", drawShots[4].role, "other")
	t.check("...which fills the time to the end", near(drawShots[4].at + lengthOf("casual", drawShots[4]), drawEnding.endsAt))

	-- Nobody's loser is ever in close-up ---------------------------------------------------------------------------------------------------------
	for _, setId in { "casual", "casualShort" } do
		for _, shot in MogShots.Sets[setId] do
			local anchors = { shot.from.anchor, (shot.to or shot.from).anchor, shot.look.anchor }
			t.check(setId .. "/" .. shot.id .. " never frames the loser", not table.find(anchors, "loser"))
		end
	end
	local reaction = MogShots.get("casual", "reaction")
	t.check("the reaction is a medium shot of the winner", reaction.look.anchor == "winner" and reaction.from.anchor == "winner")

	-- Both avatars stay in frame on every phone ----------------------------------------------------------------------------------------------------
	local devices = {
		{ name = "phone landscape", viewport = Vector2.new(750, 381) },
		{ name = "phone portrait", viewport = Vector2.new(401, 778) },
		{ name = "tablet", viewport = Vector2.new(1375, 1032) },
	}
	local twoShots = { "warp", "establish", "suspense", "reveal", "clash", "reactionWash", "winner", "end", "introShort" } -- "winner" with the good game role
	for seat = 1, 2 do
		local ctx = MogShots.context(marks, { seat = seat })
		for _, device in devices do
			local portrait = device.viewport.Y > device.viewport.X
			for _, beat in twoShots do
				for _, shot in MogShots.shotsFor("casual", beat, { portrait = portrait, role = "other" }) do
					do
						for _, at in { 0, shot.seconds } do
							local pose = MogShots.pose(shot, at, ctx)
							local camera = { cframe = CFrame.lookAt(pose.position, pose.look), fov = pose.fov, viewport = device.viewport }
							for who = 1, 2 do
								local px = MogPedestals.project(camera, ctx.chest[who])
								local ok = px ~= nil
									and px.X >= device.viewport.X * 0.08
									and px.X <= device.viewport.X * 0.92
									and px.Y >= 0
									and px.Y <= device.viewport.Y
								t.check(("%s/%s seat %d %s t=%.2f: avatar %d is in frame"):format("casual", shot.id, seat, device.name, at, who), ok)
							end
						end
					end
				end
			end
		end
	end
	local shortShot = MogShots.get("casualShort", "introShort")
	t.check("the short intro is a two-shot too", shortShot ~= nil)

	-- The signs stay on screen ----------------------------------------------------------------------------------------------
	-- A block over each head is a lantern row (110 x 36 px) with up to two callouts above it (a sign is 40 px high
	-- and at most 172 px wide for the longest seat callout, "Super effective!"). It rests on the head's top. Every
	-- frame MogSigns nudges it inside x 8..width-8 and y 66..height (under the top bar); the pair sign is pinned
	-- at y 66. The reveal shots are framed so the blocks fit without being nudged on a wide screen.
	local cfgStage = Config.MogStage
	local signBeats = {
		{ beat = "pick", w = 110, h = 36, natural = false },
		{ beat = "suspense", w = 110, h = 36, natural = false },
		{ beat = "reveal", w = 172, h = 124, natural = true },
		{ beat = "revealPunch", w = 172, h = 124, natural = true },
		{ beat = "revealHold", w = 172, h = 124, natural = true },
		{ beat = "clash", w = 172, h = 124, natural = true },
		{ beat = "reactionWash", w = 172, h = 124, natural = false },
	}
	local function within(r, safe)
		return r ~= nil and r.x0 >= safe.x0 - 0.5 and r.x1 <= safe.x1 + 0.5 and r.y0 >= safe.y0 - 0.5 and r.y1 <= safe.y1 + 0.5
	end
	local signStats = {}
	for _, device in devices do
		signStats[device.name] = { naturalTop = math.huge, fittedTop = math.huge, edge = math.huge }
	end
	for seat = 1, 2 do
		local ctx = MogShots.context(marks, { seat = seat })
		local floorY = marks[1].Y
		for _, device in devices do
			local vp = device.viewport
			local portrait = vp.Y > vp.X
			local safe = MogPedestals.safeRect(vp)
			for _, entry in signBeats do
				for _, shot in MogShots.shotsFor("casual", entry.beat, { portrait = portrait }) do
					for _, at in { 0, shot.seconds } do
						local pose = MogShots.pose(shot, at, ctx)
						local camera = { cframe = CFrame.lookAt(pose.position, pose.look), fov = pose.fov, viewport = vp }
						local fitted = {}
						for who = 1, 2 do
							local point = Vector3.new(ctx.chest[who].X, floorY + cfgStage.HeadTop, ctx.chest[who].Z)
							local label = ("%s/%s seat %d %s t=%.2f block %d"):format(entry.beat, shot.id, seat, device.name, at, who)
							local natural = MogPedestals.signRect(camera, point, entry.w, entry.h)
							local _, after = MogPedestals.fitShift(camera, point, entry.w, entry.h, safe)
							fitted[who] = after
							t.check(label .. ": fits inside the safe area once nudged", within(after, safe))
							if natural and entry.natural and not portrait then
								t.check(label .. (" needs no nudge (top %.0f, needs %d)"):format(natural.y0, safe.y0), within(natural, safe))
								signStats[device.name].naturalTop = math.min(signStats[device.name].naturalTop, natural.y0)
							end
							if after then
								signStats[device.name].fittedTop = math.min(signStats[device.name].fittedTop, after.y0)
								signStats[device.name].edge = math.min(signStats[device.name].edge, after.x0, vp.X - after.x1)
							end
						end
						local a, b = fitted[1], fitted[2]
						if a and b then
							t.check(
								("%s/%s seat %d %s t=%.2f: the two blocks don't overlap"):format(entry.beat, shot.id, seat, device.name, at),
								a.x1 <= b.x0 or b.x1 <= a.x0 or a.y1 <= b.y0 or b.y1 <= a.y0
							)
						end
						-- The pair sign pinned under the top bar, and the blocks making room for it.
						local centre = (ctx.chest[1] + ctx.chest[2]) / 2
						local pairPoint = Vector3.new(centre.X, floorY + cfgStage.PairSignHeight, centre.Z)
						local _, pinned = MogPedestals.fitShift(camera, pairPoint, 340, 44, safe, safe.y0)
						t.check(
							("%s/%s seat %d %s t=%.2f: the pair sign is pinned under the top bar and inside the sides"):format(
								entry.beat,
								shot.id,
								seat,
								device.name,
								at
							),
							pinned ~= nil and math.abs(pinned.y0 - safe.y0) < 0.5 and pinned.x0 >= safe.x0 - 0.5 and pinned.x1 <= safe.x1 + 0.5
						)
					end
				end
			end
		end
	end
	for name, stats in signStats do
		t.check(
			("%s: the reveal blocks rest %.0f px at the highest from the top (safe top %d)"):format(name, stats.naturalTop, cfgStage.SafeTop),
			stats.naturalTop == math.huge or stats.naturalTop >= cfgStage.SafeTop - 0.5
		)
	end
	-- A pick leaves the client in one place only -----------------------------------------------------------------------------
	local function count(source: string, needle: string): number
		local n, from = 0, 1
		while true do
			local at = string.find(source, needle, from, true)
			if not at then
				return n
			end
			n += 1
			from = at + #needle
		end
	end
	local signsSource = fs.readFile("src/client/MogSigns.luau")
	t.check(
		"the signs fire no remote and tag nothing",
		count(signsSource, "FireServer") == 0
			and count(signsSource, "FireClient") == 0
			and count(signsSource, "SetAttribute(") == count(signsSource, 'SetAttribute("SignKind"')
	)
	local cutscene = fs.readFile("src/client/MogCutscene.luau")
	t.equal("a pick leaves the client in exactly one place", count(cutscene, 'Net.event("MogPick")'), 1)
	t.equal("...and a rematch vote in exactly one", count(cutscene, 'Net.event("MogRematchVote")'), 1)
	t.check("Leave tells the server", count(cutscene, 'Net.event("MogLeave"):FireServer()') >= 1)
	t.check(
		"a locked-in lantern changes shape and shows a star, not only colour",
		count(signsSource, "mark.Visible = locked") == 1 and count(signsSource, "CornerRadius = if locked") == 1
	)
	t.check(
		"the Sprint button is suspended for the cutscene and given back",
		count(cutscene, "Sprint.setSuspended(true)") == 1 and count(cutscene, "Sprint.setSuspended, false") == 1
	)
	t.check("the cutscene types no text: it has no TextBox", count(cutscene, "TextBox") == 0 and count(signsSource, "TextBox") == 0)

	-- A whole mog's length ---------------------------------------------------------------------------------------------------------------------------------
	-- Two reads, picks about 2.5 s in, a rematch window after: the model of the server's schedule.
	local model = MogTimeline.matchSeconds(
		{ { reason = "cycle", bothPickedAfter = 2.5 }, { reason = "cycle", bothPickedAfter = 2.5 } },
		{ intro = "full", layout = "pad", how = { winner = true } }
	)
	t.check(
		("a 2-read mog with the full intro takes %.1f s (target about 26 to 32 s with the rematch window excluded)"):format(model.seconds),
		model.seconds > 20 and model.seconds <= cs.CeilingSeconds
	)
	local shortModel = MogTimeline.matchSeconds(
		{ { reason = "cycle", bothPickedAfter = 2.5 }, { reason = "cycle", bothPickedAfter = 2.5 } },
		{ intro = "short", layout = "pad", how = { winner = true } }
	)
	t.check("...and shorter with the short intro", shortModel.seconds < model.seconds)
end
