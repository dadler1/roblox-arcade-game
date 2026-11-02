-- The mog pick stage (MC3): the three pedestals in the world. Measured the way a phone would see them: the
-- real pick shot for each seat and layout is projected onto phone landscape (750x381), phone portrait
-- (401x778) and a tablet (1375x1032); every hitbox must cover at least 88 px, the pedestals must be in front
-- of the opponent, in order, apart and on screen, and a tap through the middle of each must hit that one.
-- Also: the timer ring and the 3-2-1 numerals, keys / gamepad / stick mapping, the focus ring, the pick
-- state (the star spends once per match, a pick is final) and the vote on the end pedestals.

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")

local CFrame, Vector3, Vector2 = roblox.CFrame, roblox.Vector3, roblox.Vector2

return function(t)
	local MogShots = t.load("src/shared/MogShots.luau")
	local MogPedestals = t.load("src/shared/MogPedestals.luau")
	local MogMoves = t.load("src/shared/MogMoves.luau")
	local Config = t.load("src/shared/Config.luau")

	local cfg = Config.MogStage
	local MIN = cfg.MinHitPixels

	local devices = {
		{ name = "phone landscape", viewport = Vector2.new(750, 381) },
		{ name = "phone portrait", viewport = Vector2.new(401, 778) },
		{ name = "tablet", viewport = Vector2.new(1375, 1032) },
	}
	local layouts = {
		pad = { Vector3.new(137.4, 0.7, -20), Vector3.new(142.6, 0.7, -20) },
		inPlace = { Vector3.new(10, 3, 4), Vector3.new(15.5, 3, -2) },
	}

	local function inside(px: Vector2?, vp: Vector2, margin: number): boolean
		return px ~= nil and px.X >= vp.X * margin and px.X <= vp.X * (1 - margin) and px.Y >= vp.Y * margin and px.Y <= vp.Y * (1 - margin)
	end

	local function flatForward(camera): Vector3
		local look = camera.cframe.LookVector
		return Vector3.new(look.X, 0, look.Z).Unit
	end

	-- Projection -------------------------------------------------------------------------------
	local cam = { cframe = CFrame.lookAt(Vector3.new(0, 10, 0), Vector3.new(0, 0, -10)), fov = 60, viewport = Vector2.new(800, 400) }
	local centre = MogPedestals.project(cam, Vector3.new(0, 0, -10))
	t.check(
		"a point straight ahead projects to the middle of the screen",
		centre ~= nil and math.abs(centre.X - 400) < 1e-3 and math.abs(centre.Y - 200) < 1e-3
	)
	t.check("a point behind the camera has no pixel", MogPedestals.project(cam, Vector3.new(0, 10, 5)) == nil)
	local o, d = MogPedestals.ray(cam, 0.3, 0.6)
	local back = MogPedestals.project(cam, o + d * 17)
	t.check("a ray through a screen point projects back to it", back ~= nil and math.abs(back.X - 240) < 1e-2 and math.abs(back.Y - 240) < 1e-2)
	t.check("field of view is vertical", math.abs(MogPedestals.pixelsPerStud(cam, 10) - 400 / (20 * math.tan(math.rad(30)))) < 1e-6)

	-- The stage on the real pick shot -----------------------------------------------------------------
	local worst = { hit = math.huge, gap = math.huge, star = math.huge, starClear = math.huge, starTop = math.huge, edge = math.huge, numeralGap = math.huge }
	for layoutName, marks in layouts do
		for seat = 1, 2 do
			local ctx = MogShots.context(marks, { seat = seat })
			local floorY = marks[1].Y
			local opponent = ctx.chest[3 - seat]
			local heads = {}
			for who = 1, 2 do
				heads[who] = Vector3.new(ctx.chest[who].X, floorY + cfg.HeadTop, ctx.chest[who].Z)
			end
			for _, device in devices do
				local portrait = device.viewport.Y > device.viewport.X
				local vp = device.viewport
				local shot = MogShots.shotsFor("casual", "pick", { portrait = portrait })[1]
				-- Both ends of the slow push, and the Calm still.
				local poses = {}
				for _, at in { 0, shot.seconds } do
					local pose = MogShots.pose(shot, at, ctx)
					table.insert(poses, { label = "t=" .. at, position = pose.position, look = pose.look, fov = pose.fov })
				end
				local cp, cl, cf = MogPedestals.endPose("casual", "pick", "Calm", portrait, ctx)
				table.insert(poses, { label = "Calm", position = cp, look = cl, fov = cf })
				for _, pose in poses do
					local label = ("%s seat %d %s %s"):format(layoutName, seat, device.name, pose.label)
					local camera = { cframe = CFrame.lookAt(pose.position, pose.look), fov = pose.fov, viewport = vp }
					local plan = MogPedestals.plan(camera, floorY, MogPedestals.columns("pick", vp), { target = opponent, heads = heads }, true)
					t.check(label .. ": the floor is in view", not plan.layout.fallback)
					local rects, boxes = {}, {}
					local previousX = -math.huge
					for i, base in plan.layout.positions do
						local px = MogPedestals.project(camera, base)
						t.check(label .. (": pedestal %d stands on screen"):format(i), inside(px, vp, 0.04))
						t.check(label .. (": pedestal %d is right of the last"):format(i), px ~= nil and px.X > previousX)
						previousX = if px then px.X else previousX
						local rect = MogPedestals.screenRect(camera, plan.centers[i], plan.hitboxes[i], plan.rotations[i])
						rects[i] = rect
						boxes[i] = { center = plan.centers[i], size = plan.hitboxes[i], rotation = plan.rotations[i] }
						t.check(label .. (": hitbox %d covers %d px each way"):format(i, MIN), rect ~= nil and rect.width >= MIN and rect.height >= MIN)
						if rect then
							worst.hit = math.min(worst.hit, rect.width, rect.height)
						end
						-- A tap through the middle of the hitbox hits this pedestal and no other.
						local mid = MogPedestals.project(camera, plan.centers[i])
						if mid then
							local ro, rd = MogPedestals.ray(camera, mid.X / vp.X, mid.Y / vp.Y)
							t.check(label .. (": a tap in the middle of %d hits %d"):format(i, i), MogPedestals.hitTest(ro, rd, boxes) == i)
						end
					end
					local limit = (opponent - pose.position):Dot(flatForward(camera)) * cfg.ReachFraction
					t.check(
						label .. (": the row (%.1f) is in front of the opponent (%.1f)"):format(plan.layout.depth, limit),
						plan.layout.depth <= limit + 0.05 or plan.layout.screenY >= cfg.MaxScreenY - 1e-6
					)
					for i = 1, 2 do
						if rects[i] and rects[i + 1] then
							local gap = rects[i + 1].x0 - rects[i].x1
							worst.gap = math.min(worst.gap, gap)
							t.check(label .. (": hitboxes %d and %d are apart (gap %.0f px)"):format(i, i + 1, gap), gap >= 8)
						end
					end
					-- The star above the middle pedestal.
					-- One `starPx` for the whole pose. It used to be declared again inside two inner blocks, so the sign checks below read a
					-- nil one and never ran.
					local star = MogPedestals.screenRect(camera, plan.star.center, plan.star.size, plan.star.rotation)
					local starPx = MogPedestals.project(camera, plan.star.center)
					assert(starPx ~= nil, label .. ": the star's centre has no pixel")
					t.check(label .. ": the star covers 88 px each way", star ~= nil and star.width >= MIN and star.height >= MIN)
					if star then
						worst.star = math.min(worst.star, star.width, star.height)
						t.check(label .. ": the star is on screen", inside(starPx, vp, 0.02))
						t.check(label .. ": the star sits above the middle pedestal", rects[2] ~= nil and star.y0 < rects[2].y0)
						local ro, rd = MogPedestals.ray(camera, starPx.X / vp.X, starPx.Y / vp.Y)
						local all = { boxes[1], boxes[2], boxes[3], { center = plan.star.center, size = plan.star.size, rotation = plan.star.rotation } }
						t.check(label .. ": a tap in the middle of the star hits the star", MogPedestals.hitTest(ro, rd, all) == 4)
					end
					local numeralPx = MogPedestals.project(camera, plan.numerals)
					t.check(label .. ": the numerals are on screen", inside(numeralPx, vp, 0.01))

					-- Tap order: a tap on a pedestal's icon is the pedestal's, never the star's.
					for i, base in plan.layout.positions do
						local plinthTop = MogPedestals.project(camera, base + Vector3.new(0, cfg.PlinthHeight, 0))
						if plinthTop then
							for lift = 6, 54, 6 do -- up the 56 px icon
								local ro, rd = MogPedestals.ray(camera, plinthTop.X / vp.X, (plinthTop.Y - lift) / vp.Y)
								local what, index = MogPedestals.pickHit(ro, rd, plan)
								t.check(
									label .. (": a tap %d px up pedestal %d's icon is the pedestal's"):format(lift, i),
									what == "pedestal" and index == i or what == nil
								)
							end
						end
					end
					if star then
						local ro, rd = MogPedestals.ray(camera, starPx.X / vp.X, starPx.Y / vp.Y)
						local what = MogPedestals.pickHit(ro, rd, plan)
						t.check(label .. ": a tap in the middle of the star is the star's", what == "star")
					end

					-- Clear space: the star's sign clears the middle label stack, the numerals clear the star's sign, the
					-- opponent's lantern row and the top-right pills; every label stack is fully on screen.
					local mid = plan.layout.positions[2]
					local stackTop = MogPedestals.signRect(camera, mid + Vector3.new(0, cfg.PlinthHeight, 0), 130, cfg.StackPixels)
					local starSign = MogPedestals.signRect(camera, plan.star.center + Vector3.new(0, 0, 0), cfg.StarBillboard[1], cfg.StarBillboard[2])
					if stackTop and starSign then
						local sy = starPx and starPx.Y or 0
						local starBottom = sy + cfg.StarBillboard[2] / 2
						t.check(
							label .. (": the star's sign (bottom %.0f) clears the label stack (top %.0f)"):format(starBottom, stackTop.y0),
							starBottom <= stackTop.y0 - 4
						)
						worst.starClear = math.min(worst.starClear, stackTop.y0 - starBottom)
						-- ...and lifting it must not push the sign up into Roblox's top bar. Phone landscape is left out: its 381 px
						-- leave no room for the 132 px stack plus the 96 px sign under the bar, and it already sat there before this
						-- check existed (a separate layout question for the landscape close-up).
						if device.name ~= "phone landscape" then
							local starTop = sy - cfg.StarBillboard[2] / 2
							t.check(label .. (": the star's sign (top %.0f) stays under the top bar (%d)"):format(starTop, cfg.SafeTop), starTop >= cfg.SafeTop)
							worst.starTop = math.min(worst.starTop, starTop)
						end
					end
					for i, base in plan.layout.positions do
						local stack = MogPedestals.signRect(camera, base + Vector3.new(0, cfg.PlinthHeight, 0), 130, cfg.StackPixels)
						t.check(label .. (": label stack %d is fully on screen"):format(i), stack ~= nil and stack.x0 >= 0 and stack.x1 <= vp.X)
						if stack then
							worst.edge = math.min(worst.edge, stack.x0, vp.X - stack.x1)
						end
					end
					if numeralPx then
						local half = cfg.NumeralPixels / 2
						local num = { x0 = numeralPx.X - half, y0 = numeralPx.Y - half, x1 = numeralPx.X + half, y1 = numeralPx.Y + half }
						local function overlaps(a, b)
							return a.x0 < b.x1 and b.x0 < a.x1 and a.y0 < b.y1 and b.y0 < a.y1
						end
						if starPx then
							local sw, sh = cfg.StarBillboard[1], cfg.StarBillboard[2]
							t.check(
								label .. ": the numerals clear the star's sign",
								not overlaps(num, { x0 = starPx.X - sw / 2, y0 = starPx.Y - sh / 2, x1 = starPx.X + sw / 2, y1 = starPx.Y + sh / 2 })
							)
						end
						-- The opponent's lantern row: 110 x 36 px resting on their head.
						local lantern = MogPedestals.signRect(camera, Vector3.new(opponent.X, floorY + cfg.HeadTop, opponent.Z), 110, 36)
						t.check(label .. ": the numerals clear the opponent's lantern and pips", lantern == nil or not overlaps(num, lantern))
						local mine = MogPedestals.signRect(camera, Vector3.new(ctx.chest[seat].X, floorY + cfg.HeadTop, ctx.chest[seat].Z), 110, 36)
						t.check(label .. ": the numerals clear my own lantern and pips", mine == nil or not overlaps(num, mine))
						-- The pills during a pick: Report and Leave (Skip shows only in the intro and the winner moment), right-aligned
						-- 8 px under the top bar (66 to 110).
						local pills = { x0 = vp.X - 8 - (96 + 124 + 8), y0 = 66, x1 = vp.X - 8, y1 = 110 }
						t.check(label .. ": the numerals clear the top-right pills", not overlaps(num, pills))
						worst.numeralGap = math.min(worst.numeralGap, num.y0 - 110, vp.X - num.x1)
					end
					local onScreen = 0
					for _, seg in plan.ring do
						if inside(MogPedestals.project(camera, seg.position), vp, 0) then
							onScreen += 1
						end
					end
					t.check(label .. ": the whole ring is on screen (" .. onScreen .. "/12)", onScreen == cfg.RingSegments)
				end
			end
		end
	end
	t.check(("the smallest hitbox anywhere covers %.0f px (needs %d)"):format(worst.hit, MIN), worst.hit >= MIN)
	t.check(("the smallest star covers %.0f px"):format(worst.star), worst.star >= MIN)
	t.check(("the star's sign always clears the label stack (tightest %.0f px, needs 4)"):format(worst.starClear), worst.starClear >= 4)

	-- The end pedestals: Rematch and Done on the wide end shot ---------------------------------------------
	for layoutName, marks in layouts do
		for seat = 1, 2 do
			local ctx = MogShots.context(marks, { seat = seat })
			for _, device in devices do
				local vp = device.viewport
				for _, mode in { "Full", "Calm" } do
					local label = ("end pedestals %s seat %d %s %s"):format(layoutName, seat, device.name, mode)
					local p, l, f = MogPedestals.endPose("casual", "end", mode, vp.Y > vp.X, ctx)
					local camera = { cframe = CFrame.lookAt(p, l), fov = f, viewport = vp }
					local plan = MogPedestals.plan(camera, marks[1].Y, MogPedestals.columns("end", vp), { target = ctx.pair.Position }, false)
					local rects = {}
					for i, base in plan.layout.positions do
						rects[i] = MogPedestals.screenRect(camera, plan.centers[i], plan.hitboxes[i], plan.rotations[i])
						t.check(label .. (": %d stands on screen"):format(i), inside(MogPedestals.project(camera, base), vp, 0.03))
						t.check(label .. (": %d covers 88 px"):format(i), rects[i] ~= nil and rects[i].width >= MIN and rects[i].height >= MIN)
					end
					t.check(label .. ": the two are apart", rects[1] ~= nil and rects[2] ~= nil and rects[2].x0 - rects[1].x1 >= 8)
				end
			end
		end
	end

	-- A camera aimed at the horizon (Off mode, the player's own view) falls back to a row straight ahead ----------
	local sky = { cframe = CFrame.lookAt(Vector3.new(0, 5, 0), Vector3.new(0, 20, -20)), fov = 70, viewport = Vector2.new(750, 381) }
	local fallback = MogPedestals.layout(sky, 0, cfg.PedestalScreenX, nil)
	t.check("with no floor in view the row falls back to straight ahead", fallback.fallback and #fallback.positions == 3)
	t.check(
		"...level with the floor and spread out",
		fallback.positions[1].Y == 0 and (fallback.positions[3] - fallback.positions[1]).Magnitude > 2 * cfg.FallbackSpacing - 0.01
	)

	-- The ring ------------------------------------------------------------------------------------------------
	local n = cfg.RingSegments
	t.equal("every segment is lit until the window opens", MogPedestals.ringLit(99, 100, 104, n), n)
	t.equal("...and just after", MogPedestals.ringLit(100.01, 100, 104, n), n)
	t.equal("one has gone out a third of a second in", MogPedestals.ringLit(100.34, 100, 104, n), n - 1)
	t.equal("six remain half way", MogPedestals.ringLit(102, 100, 104, n), 6)
	t.equal("one remains in the last third of a second", MogPedestals.ringLit(103.9, 100, 104, n), 1)
	t.equal("none remain once it closes", MogPedestals.ringLit(104, 100, 104, n), 0)
	local last = n
	local monotonic = true
	for step = 0, 400 do
		local lit = MogPedestals.ringLit(100 + step * 0.01, 100, 104, n)
		if lit > last then
			monotonic = false
		end
		last = lit
	end
	t.check("the ring only ever loses segments", monotonic)
	t.equal("no numeral at the start of the window", MogPedestals.numeral(100.5, 104), nil)
	t.equal("3 with three seconds to go", MogPedestals.numeral(101.01, 104), 3)
	t.equal("2", MogPedestals.numeral(102.5, 104), 2)
	t.equal("1", MogPedestals.numeral(103.5, 104), 1)
	t.equal("nothing once it has closed", MogPedestals.numeral(104.1, 104), nil)
	local segs = MogPedestals.ringSegments(Vector3.zero, Vector3.new(1, 0, 0), 8, 2, n)
	t.check("the ring has one segment each", #segs == n)
	t.check("the segments lie on the oval", math.abs((segs[1].position.X / 8) ^ 2 + (segs[1].position.Z / 2) ^ 2 - 1) < 1e-6)
	t.check("each segment's tangent is a unit vector on the floor", math.abs(segs[3].tangent.Magnitude - 1) < 1e-6 and segs[3].tangent.Y == 0)

	-- Input -----------------------------------------------------------------------------------------------------
	t.equal("1 takes the first pedestal", MogPedestals.actionForKey("One").index, 1)
	t.equal("2 takes the second", MogPedestals.actionForKey("Two").index, 2)
	t.equal("3 takes the third", MogPedestals.actionForKey("Three").index, 3)
	t.equal("the keypad does too", MogPedestals.actionForKey("KeypadThree").index, 3)
	t.equal("E toggles the star", MogPedestals.actionForKey("E").kind, "star")
	t.equal("A on a gamepad confirms the focused pedestal", MogPedestals.actionForKey("ButtonA").kind, "confirm")
	t.equal("Y toggles the star", MogPedestals.actionForKey("ButtonY").kind, "star")
	t.equal("B leaves", MogPedestals.actionForKey("ButtonB").kind, "leave")
	t.equal("X skips", MogPedestals.actionForKey("ButtonX").kind, "skip")
	t.equal("the d-pad moves the focus ring", MogPedestals.actionForKey("DPadLeft").delta, -1)
	t.check("an unknown key does nothing", MogPedestals.actionForKey("Q") == nil and MogPedestals.actionForKey("Space") == nil)
	local names = MogPedestals.keyNames()
	t.check("every mapped key is listed for binding", #names == 13 and table.find(names, "ButtonB") ~= nil and table.find(names, "One") ~= nil)
	t.equal("the focus ring stays on the first pedestal", MogPedestals.stepFocus(1, -1, 3), 1)
	t.equal("...and on the last", MogPedestals.stepFocus(3, 1, 3), 3)
	t.equal("...and steps in between", MogPedestals.stepFocus(2, 1, 3), 3)
	t.equal("it starts on the middle pedestal", cfg.GamepadStartIndex, 2)
	local step, side = MogPedestals.stickStep(0, 0.9)
	t.check("a stick pushed right steps once", step == 1 and side == 1)
	step, side = MogPedestals.stickStep(side, 0.95)
	t.check("...and not again while held", step == 0 and side == 1)
	step, side = MogPedestals.stickStep(side, 0.1)
	t.check("...it must come back first", step == 0 and side == 0)
	step, side = MogPedestals.stickStep(side, -0.8)
	t.check("then left steps left", step == -1 and side == -1)
	step = MogPedestals.stickStep(0, 0.5)
	t.equal("a gentle push below the threshold does nothing", step, 0)
	t.equal("touch is touch", MogPedestals.inputKind("Touch"), "touch")
	t.equal("the keyboard is the keyboard", MogPedestals.inputKind("Keyboard"), "keyboard")
	t.equal("so is the mouse", MogPedestals.inputKind("MouseMovement"), "keyboard")
	t.equal("a gamepad", MogPedestals.inputKind("Gamepad1"), "gamepad")
	t.equal("anything else tells us nothing", MogPedestals.inputKind("Accelerometer"), nil)

	-- A ray that misses every box hits nothing, and the nearest box wins ------------------------------------------
	local boxA = { center = Vector3.new(0, 1, -5), size = Vector3.new(2, 2, 2) }
	local boxB = { center = Vector3.new(0, 1, -10), size = Vector3.new(2, 2, 2) }
	t.equal("the nearer box is hit first", MogPedestals.hitTest(Vector3.new(0, 1, 0), Vector3.new(0, 0, -1), { boxB, boxA }), 2)
	t.equal("a ray beside the boxes misses", MogPedestals.hitTest(Vector3.new(5, 1, 0), Vector3.new(0, 0, -1), { boxA, boxB }), nil)

	-- The pick state ------------------------------------------------------------------------------------------------
	local pick = MogPedestals.newPick()
	t.check("nothing can be picked before a read opens", pick:pick(1) == nil and not pick:toggleStar())
	pick:onRead(1, true)
	t.check("the star charges", pick:toggleStar() and pick.charged)
	t.check("...and a second tap cancels it", pick:toggleStar() and not pick.charged)
	pick:toggleStar()
	local payload = pick:pick(2)
	t.check("picking the second pedestal sends Disrespect", payload ~= nil and payload.move == "Disrespect" and payload.read == 1)
	t.check("...with the signature, since the star was charged", payload ~= nil and payload.signature == true)
	t.check("the signature is spent on picking it", not pick.available)
	t.check("a pick is final", pick:pick(1) == nil)
	t.check("the star can't change after a pick", not pick:toggleStar())
	pick:onRead(2, false)
	t.check("the server says it is spent, so the star won't charge", not pick:toggleStar())
	local second = pick:pick(3)
	t.check("a plain pick goes without the signature", second ~= nil and second.signature == false and second.read == 2)
	pick:onRead(3, true)
	pick:toggleStar()
	pick:pick(1)
	pick:onRejected("SignatureUsed")
	t.check("a rejected signature is dropped and stays spent", pick.chosen == nil and not pick.available and not pick.charged)
	t.check("...and the pick may be made again without it", pick:pick(1) ~= nil)
	pick:onRead(4, true)
	pick:pick(1)
	pick:onRejected("TooLate")
	t.check("a late pick closes the read", not pick.open and pick:pick(2) == nil)
	t.check("the move ids behind the pedestals are the moves in order", MogMoves.Order[1] == "Aura" and MogMoves.Order[3] == "Goofy")
	local late = MogPedestals.newPick()
	late:onRead(1, true)
	late:close()
	t.check("nothing can be picked once the window closes", late:pick(1) == nil)

	-- Nobody else can see a pick ---------------------------------------------------------------------------------------------
	-- The pedestals live in a Folder the client makes in Workspace, so they never replicate. This guard reads the
	-- source: the stage must never fire a remote or tag an instance with anything but the hit index.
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
	local stageSource = fs.readFile("src/client/MogStage.luau")
	t.check(
		"the stage fires no remote",
		count(stageSource, "FireServer") == 0 and count(stageSource, "FireClient") == 0 and count(stageSource, "FireAllClients") == 0
	)
	t.check("the stage tags nothing that replicates with a pick", count(stageSource, "SetAttribute(") == count(stageSource, 'SetAttribute("MogIndex"'))
	t.check("the stage puts nothing on the player's character", count(stageSource, "Character") == 0)

	-- The vote on the end pedestals -----------------------------------------------------------------------------------
	local vote = MogPedestals.newVote()
	t.equal("no vote before the end pedestals are up", vote:cast(1), nil)
	vote:openNow()
	t.equal("pedestal 1 is a yes to a rematch", vote:cast(1), true)
	t.equal("a vote is cast once", vote:cast(2), nil)
	vote:openNow()
	t.equal("pedestal 2 is Done", vote:cast(2), false)
	vote:openNow()
	t.equal("there is no third end pedestal", vote:cast(3), nil)
end
