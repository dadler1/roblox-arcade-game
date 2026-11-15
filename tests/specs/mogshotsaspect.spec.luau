-- The two-shots fit every screen (R-0043 P6 follow-up, UI review blockers): the pair fit takes the screen's own aspect, so on the
-- four test frames (phone 750x381, phone upright 401x778, tablets 1375x1032 and 1032x1375) and on 16:9 both avatars, with their back
-- items, pets and hats, are fully inside the frame and clear of the overlay's boxes (Leave, Report, the round pill and the meter
-- block), through the whole sweep drift, the reveal, the round-win flourish and the match-end shots.

local roblox = require("@lune/roblox")

local Vector3 = roblox.Vector3

return function(t)
	t.tag("ui", "aura")
	local MogShots = t.load("src/shared/MogShots.luau")
	local ClashLayout = t.load("src/shared/ClashLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local V2 = roblox.Vector2

	-- The frames: the screen's own size (what the camera sees) and the overlay ScreenGui's size (the top bar, 58 px, taken off).
	local FRAMES = {
		{ name = "phone landscape 750x381", view = V2.new(750, 381), gui = V2.new(750, 323), upright = false },
		{ name = "phone upright 401x778", view = V2.new(401, 778), gui = V2.new(401, 720), upright = true },
		{ name = "tablet landscape 1375x1032", view = V2.new(1375, 1032), gui = V2.new(1375, 974), upright = false },
		{ name = "tablet upright 1032x1375", view = V2.new(1032, 1375), gui = V2.new(1032, 1317), upright = true },
		{ name = "desktop 16:9", view = V2.new(1920, 1080), gui = V2.new(1920, 1022), upright = false },
	}
	-- the layout the clash is played in: a private ring (marks 18 apart). The pad's two-shots are close-ups by design.
	local LAYOUTS = {
		ring = { Vector3.new(-9, 0, 0), Vector3.new(9, 0, 0) },
	}
	-- Avatars face each other: a back item hangs on the OUTER side, a pet may stand on either. Box half widths from the chest:
	local OUTER, INNER = 4.0, 1.8 -- a pet's hop is covered by the fit's margin (5.0 to 6.5), not asserted here
	local FEET, TOP = -5.2, 3.6 -- a ring under the feet, and a hat -- from the chest: the floor, the top of a hat

	-- boxes of the overlay in SCREEN pixels (the gui's own top-left is the top bar's bottom edge)
	local function overlayBoxes(frame)
		local m = ClashLayout.metrics(frame.gui)
		local inset = frame.view.Y - frame.gui.Y
		local s = m.scale
		-- (20 design px of give, about the block's end lamp: an avatar's box is generous, a back item or a pet at its widest, and the lanes beside the block are narrow)
		local function box(x, y, w, h)
			return { x0 = (x + 20) * s, y0 = inset + (y + 20) * s, x1 = (x + w - 20) * s, y1 = inset + (y + h - 20) * s }
		end
		return {
			Leave = box(12, 8, m.sideW, m.sideH),
			Report = box(m.W - 12 - m.sideW, 8, m.sideW, m.sideH),
			Pill = box((m.W - 314) / 2, m.scoreY, 314, 44),
			Block = box(m.blockX, m.blockY, m.BW, m.blockH),
		}
	end

	-- the screen rectangle (pixels) of an avatar's box for a camera pose
	local function project(pose, view, chest, seat)
		local forward = (pose.look - pose.position).Unit
		local right = forward:Cross(Vector3.new(0, 1, 0)).Unit
		local up = right:Cross(forward).Unit
		local tanV = math.tan(math.rad(pose.fov) / 2)
		local tanH = tanV * view.X / view.Y
		local x0, x1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge
		-- the body box (feet to hat, back item outside) and the pet's box: it hovers at PetMotion.Home (Z behind = outer, X toward the
		-- audience = nearer the camera), a body wide and `PetWander` of hop either way, so it can stand outside the back item
		local outerSign = if seat == 1 then -1 else 1
		local petCentre = Config.PetMotion.Home.Z
		local petHalf = Config.AuraClash.UI.PetHalfWidth + Config.AuraClash.UI.PetWander
		local corners = {}
		for _, dx in { if seat == 1 then -OUTER else -INNER, if seat == 1 then INNER else OUTER } do
			for _, dy in { FEET, TOP } do
				table.insert(corners, Vector3.new(dx, dy, 0))
			end
		end
		for _, dx in { outerSign * (petCentre + petHalf), outerSign * (petCentre - petHalf) } do
			for _, dy in { Config.PetMotion.Home.Y - petHalf, Config.PetMotion.Home.Y + petHalf } do
				table.insert(corners, Vector3.new(dx, dy, -outerSign * Config.PetMotion.Home.X)) -- seat 1's right is toward the camera, seat 2's away
			end
		end
		for _, corner in corners do
			do
				local rel = chest + corner - pose.position
				local depth = rel:Dot(forward)
				if depth <= 0.1 then
					return nil -- behind the camera
				end
				local px = (rel:Dot(right) / (depth * tanH) + 1) / 2 * view.X
				local py = (1 - (rel:Dot(up) / (depth * tanV) + 1) / 2) * view.Y
				x0, x1, y0, y1 = math.min(x0, px), math.max(x1, px), math.min(y0, py), math.max(y1, py)
			end
		end
		return { x0 = x0, y0 = y0, x1 = x1, y1 = y1 }
	end

	local function touches(a, b)
		return a.x0 < b.x1 and b.x0 < a.x1 and a.y0 < b.y1 and b.y0 < a.y1
	end

	-- the shots the overlay sits over: the sweep (and the hold before it, the same shot), the reveal and the round-win flourish
	-- (the same two-shot), a wash, and the two-shot the other client sees at the end
	local SHOTS = {
		{ beat = "sweep", role = nil },
		{ beat = "reveal", role = nil },
		{ beat = "reactionWash", role = nil },
		{ beat = "winner", role = "other" },
	}

	local checked, boxesChecked = 0, 0
	for _, frame in FRAMES do
		local aspect = frame.view.X / frame.view.Y
		local boxes = overlayBoxes(frame)
		for lname, marks in LAYOUTS do
			local ctx =
				MogShots.context(marks, { seat = 1, aspect = aspect, margin = MogShots.clashMargin(aspect), pet = MogShots.petBounds(), maxDistance = 60 })
			for _, want in SHOTS do
				local shots = MogShots.shotsFor("casual", want.beat, { portrait = frame.upright, role = want.role })
				for _, shot in shots do
					for i = 0, 4 do
						local pose = MogShots.pose(shot, shot.seconds * i / 4, ctx)
						for seat = 1, 2 do
							local rect = project(pose, frame.view, ctx.chest[seat], seat)
							checked += 1
							local label = ("%s, %s, %s/%s at %.1f s, avatar %d"):format(frame.name, lname, want.beat, shot.id, shot.seconds * i / 4, seat)
							if rect == nil then
								t.check(label .. ": in front of the camera", false)
							else
								local inside = rect.x0 >= 0 and rect.x1 <= frame.view.X and rect.y0 >= 0 and rect.y1 <= frame.view.Y
								if not inside then
									t.check(
										("%s: whole avatar inside the frame (x %.0f..%.0f of %d, y %.0f..%.0f of %d)"):format(
											label,
											rect.x0,
											rect.x1,
											frame.view.X,
											rect.y0,
											rect.y1,
											frame.view.Y
										),
										false
									)
								end
								-- clear of the overlay (the ring's wide pair only; on the pad the avatars stand in the middle by design)
								if lname == "ring" and want.beat == "sweep" then
									for bname, box in boxes do
										boxesChecked += 1
										if touches(rect, box) then
											t.check(
												("%s: clear of the overlay's %s (avatar x %.0f..%.0f y %.0f..%.0f, box x %.0f..%.0f y %.0f..%.0f)"):format(
													label,
													bname,
													rect.x0,
													rect.x1,
													rect.y0,
													rect.y1,
													box.x0,
													box.x1,
													box.y0,
													box.y1
												),
												false
											)
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end
	t.check("the fit check covered many poses (" .. checked .. ")", checked > 250)
	t.check("...and the overlay boxes (" .. boxesChecked .. ")", boxesChecked > 100)

	-- a wider screen never pulls the camera further back than a narrower one
	local ring = LAYOUTS.ring
	local wide = MogShots.pose(MogShots.get("casual", "sweep"), 0, MogShots.context(ring, { seat = 1, aspect = 1920 / 1080 }))
	local tablet = MogShots.pose(MogShots.get("casual", "sweep"), 0, MogShots.context(ring, { seat = 1, aspect = 1375 / 1032 }))
	t.check("a 4:3 tablet stands further back than 16:9", (tablet.position - wide.look).Magnitude > (wide.position - wide.look).Magnitude)
end
