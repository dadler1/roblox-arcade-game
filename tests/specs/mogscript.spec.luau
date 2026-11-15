-- The shared parts of the aura battle script (MC4; the round plans are in clashscript.spec): what the client does for the
-- opening and the ending. The start message is built the way MogService builds it (from MogTimeline), the plans run through
-- MogScript, and the results are checked: every shot lands exactly where the one before ends (no gaps, no overlaps), the
-- ending follows the last round, nobody's loser is ever in close-up, both avatars stay in frame on an upright phone, the
-- callouts are only the presets, and the comfort modes switch on the right things.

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

	-- Every string a sign can show is a preset from MogMoves.Callouts, filled with a display name.
	local C = MogMoves.Callouts
	local sampleNames = { "Ava", "Pixel Pete", "Sam" }
	local allowed = {}
	for key, template in C do
		if string.find(template, "%%s") then
			for _, name in sampleNames do
				allowed[template:format(name)] = key
			end
		else
			allowed[template] = key
		end
	end
	local function onlyPresets(label: string, text: string?)
		t.check(label .. ": '" .. tostring(text) .. "' is a preset", text ~= nil and allowed[text] ~= nil)
	end
	local names = { "Ava", "Pixel Pete" }
	for _, ws in { 1, 2, false } do
		onlyPresets("match sign", MogScript.matchSign(if ws then ws else nil, names))
	end
	t.equal("no negative line names a loser", MogScript.matchSign(1, names), "Ava wins the aura battle")
	t.equal("a draw has its own line", MogScript.matchSign(nil, names), C.MatchDrawn)
	t.check("the round-reading helpers of the old game are gone", MogScript.moveSigns == nil and MogScript.effectSign == nil and MogScript.wonSign == nil)
	t.check("...and so are its read and reveal plans", MogScript.firstReadPlan == nil and MogScript.revealPlan == nil and MogScript.rematchPlan == nil)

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
	t.equal("the opening shots run warp, establish and the two close-ups", table.concat(names1, ","), "warp,establish,introA,introB")
	t.check("the warp shot waits for the fade to finish", near(openingShots[1].at, startMsg.warpAt))
	t.check("the establishing shot starts when the beat does", near(openingShots[2].at, startMsg.introBeats[2].at))
	for i = 2, #openingShots - 1 do
		t.check(
			("%s ends exactly where %s begins"):format(openingShots[i].beat, openingShots[i + 1].beat),
			near(openingShots[i].at + lengthOf("casual", openingShots[i]), openingShots[i + 1].at)
		)
	end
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
		"the opening plans no pedestals, status board, thinking lanterns or first-read shots (a clash has its own plan)",
		kinds.rise == nil and kinds.status == nil and kinds.thinking == nil and kinds.pose == 3 -- two intro poses and the one ReadyIdle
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
	t.equal("...one two-shot instead of three beats", table.concat(shortNames, ","), "warp,introShort")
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

	-- The ending -------------------------------------------------------------------------------------------------------------------
	local function endingMessage(winnerSeat: number?, drawn: boolean)
		local ending = MogTimeline.afterMatch(startClock + 40, { winner = winnerSeat ~= nil, drawn = drawn, rematch = true })
		return { cannonAt = ending.cannonAt, winnerAt = ending.winnerAt, endsAt = ending.endsAt, winnerSeat = winnerSeat }, ending
	end
	local won, ending = endingMessage(1, false)
	local winPlan = MogScript.endingPlan(won, 1, names)
	local winShots = shots(winPlan)
	local winNames = {}
	for _, sh in winShots do
		table.insert(winNames, sh.beat)
	end
	t.equal("a decided battle ends with the cannon and the winner moment", table.concat(winNames, ","), "cannon,winner")
	t.check("the cannon opens when the server says", near(winShots[1].at, ending.cannonAt))
	t.check("the winner moment follows the cannon exactly", near(winShots[1].at + lengthOf("casual", winShots[1]), winShots[2].at))
	t.check("the winner moment fills the time to the end", near(winShots[2].at + lengthOf("casual", winShots[2]), ending.endsAt))
	t.equal("the winner gets the orbit", winShots[2].role, "winner")
	t.equal("the loser gets the good game two-shot", shots(MogScript.endingPlan(won, 2, names))[2].role, "other")
	t.check(
		"the winner's sign is the preset",
		(function()
			for _, a in winPlan do
				if a.kind == "sign" then
					return a.text == "Ava wins the aura battle"
				end
			end
			return false
		end)()
	)
	local hasSkipOpen = false
	for _, a in winPlan do
		if a.kind == "skipOpen" then
			hasSkipOpen = near(a.at, ending.winnerAt) and near(a.untilAt, ending.endsAt)
		end
	end
	t.check("Skip opens for the winner moment", hasSkipOpen)

	local forfeitPlan = MogScript.endingPlan({ forfeit = true, winnerSeat = 1, winnerAt = 200, endsAt = 202.5 }, 1, names)
	local forfeitShots = shots(forfeitPlan)
	t.equal("a forfeit goes straight to the winner moment with no cannon", #forfeitShots == 1 and forfeitShots[1].beat, "winner")
	local hasSkip = false
	for _, a in forfeitPlan do
		if a.kind == "skipOpen" then
			hasSkip = true
		end
	end
	t.check("...and offers no Skip", not hasSkip)

	local drawMsg, drawEnding = endingMessage(nil, true)
	local drawShots = shots(MogScript.endingPlan(drawMsg, 1, names))
	t.equal("a draw has no cannon, only the winner moment", #drawShots == 1 and drawShots[1].beat, "winner")
	t.equal("...and both clients get the good game shot", drawShots[1].role, "other")
	t.check("...which fills the time to the end", near(drawShots[1].at + lengthOf("casual", drawShots[1]), drawEnding.endsAt))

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
	local meterSource = fs.readFile("src/client/ClashMeter.luau")
	t.equal("a stop leaves the client in exactly one place", count(meterSource, 'Net.event("MogPick")'), 1)
	t.equal("...and nothing else in the cutscene fires one", count(cutscene, 'Net.event("MogPick")'), 0)
	t.equal("a rematch vote leaves the overlay as a yes and a no", count(meterSource, 'Net.event("MogRematchVote")'), 2)
	t.equal("...and the cutscene votes for nobody", count(cutscene, 'Net.event("MogRematchVote")'), 0)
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
end
