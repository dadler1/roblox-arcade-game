-- The bumper cars' ride HUD (card bumper-cars R-0044, docs/ui/bumper-cars.md "Numbers that must hold" 1 to 7): the Exit button, the
-- first-ride hint and the set-down toast at the four project devices and the three inputs. Pure numbers from shared/BumperHudLayout.

return function(t)
	t.tag("bumper", "ui")
	local Layout = t.load("src/shared/BumperHudLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local DoorLayout = t.load("src/shared/DoorLayout.luau")
	local V2 = t.Vector2
	local C = Config.BumperCars

	-- The gui sizes the ride HUD sees: the screen less the 58 px Roblox top bar.
	local DEVICES = {
		{ name = "phone landscape", size = V2.new(750, 323) },
		{ name = "phone portrait", size = V2.new(401, 720) },
		{ name = "tablet", size = V2.new(1375, 974) },
		{ name = "desktop", size = V2.new(1280, 662) },
	}

	local present = {}
	for _, id in Config.Doors.Top do
		present[id] = true
	end
	local everyDoor = {}
	for _, id in Config.Doors.Order do
		everyDoor[id] = true
	end

	-- A slot box is centred within 1 px unless it would cover the bottom-left door column; then it sits 8 px right of that column.
	local function centredOrClear(size, x, w)
		if math.abs(x + w / 2 - size.X / 2) <= 1 then
			return true
		end
		local column = DoorLayout.leftColumn(size, everyDoor, true)
		return column ~= nil and math.abs(x - (column.x1 + C.SlotGap)) <= 1 and x + w <= size.X - C.Margin
	end

	t.test("the input kind comes from the engine's input type name", function()
		t.equal("Touch is touch", Layout.inputKind("Touch"), "touch")
		t.equal("Gamepad1 is gamepad", Layout.inputKind("Gamepad1"), "gamepad")
		t.equal("Keyboard is keyboard", Layout.inputKind("Keyboard"), "keyboard")
		t.equal("the mouse reads as keyboard", Layout.inputKind("MouseButton1"), "keyboard")
		t.equal("nil reads as keyboard", Layout.inputKind(nil), "keyboard")
	end)

	t.test("Exit is at least 44 px in both axes, 112 wide, on every device and input", function()
		for _, d in DEVICES do
			for _, kind in Layout.Kinds do
				local e = Layout.exit(d.size, kind)
				local label = d.name .. " " .. kind
				t.check(label .. ": height at least MinTap", e.size.Y >= Config.UIKit.MinTap)
				t.check(label .. ": width at least MinTap", e.size.X >= Config.UIKit.MinTap)
				t.equal(label .. ": width is 112 x scale", e.size.X, C.ExitWidth * e.scale)
				t.equal(label .. ": left edge is the margin", e.pos.X, C.Margin)
			end
		end
		t.equal("phone Exit is exactly 44 high", Layout.exit(DEVICES[1].size, "touch").size.Y, 44)
		t.equal("tablet touch Exit is 140x55", Layout.exit(DEVICES[3].size, "touch").size, V2.new(140, 55))
		t.equal("desktop keyboard Exit is the phone size", Layout.exit(DEVICES[4].size, "keyboard").size, V2.new(112, 44))
		t.equal("touch shows the icon", Layout.exit(DEVICES[1].size, "touch").glyph, "icon")
		t.equal("keyboard shows the X cap", Layout.exit(DEVICES[1].size, "keyboard").glyph, "key")
		t.equal("gamepad shows the B disc", Layout.exit(DEVICES[1].size, "gamepad").glyph, "disc")
	end)

	t.test("Exit sits 8 px under the ticket readout (or under the doors on a phone held upright)", function()
		for _, d in DEVICES do
			local e = Layout.exit(d.size, "touch")
			if d.name == "phone portrait" then
				t.equal(d.name .. ": under the doors", e.pos.Y, DoorLayout.below(d.size, present))
			else
				t.equal(d.name .. ": 8 under the readout", e.pos.Y, DoorLayout.readout(d.size).bottom + C.SlotGap)
			end
		end
	end)

	t.test("Exit is 47 px or more clear of the engine thumbstick and the jump button on touch, and covers nothing else", function()
		for _, d in DEVICES do
			local kind = "touch"
			local rects = Layout.rects(d.size, kind, "hint")
			local controls = Layout.engineControls(d.size, kind)
			t.check(d.name .. ": Exit clear of the thumbstick by 47", Layout.gap(rects.exit, controls.thumbstick) >= 47)
			t.check(d.name .. ": Exit clear of the jump button", Layout.gap(rects.exit, controls.jump) >= 47)
			t.check(d.name .. ": the hint clear of the thumbstick", Layout.gap(rects.hint, controls.thumbstick) >= 8)
			t.check(d.name .. ": the hint clear of the jump button", Layout.gap(rects.hint, controls.jump) >= 8)
		end
	end)

	t.test("no element overlaps another or the doors, in every state, on every device and input", function()
		for _, d in DEVICES do
			for _, kind in Layout.Kinds do
				-- the doors as the real HUD places them: Gift and Goals bottom left, Spin! bottom right (on touch or not)
				local doors = DoorLayout.slots(d.size, everyDoor, kind == "touch")
				for _, state in { "driving", "hint", "toast" } do
					local rects = Layout.rects(d.size, kind, state)
					local label = d.name .. " " .. kind .. " " .. state
					local names = {}
					for name in rects do
						table.insert(names, name)
					end
					table.sort(names)
					for i, a in names do
						for j = i + 1, #names do
							t.check(label .. ": " .. a .. " and " .. names[j] .. " do not overlap", Layout.gap(rects[a], rects[names[j]]) >= 0)
						end
						local r = rects[a]
						t.check(label .. ": " .. a .. " stays on screen", r.x0 >= 0 and r.y0 >= 0 and r.x1 <= d.size.X and r.y1 <= d.size.Y)
						for id, slot in doors.slots do
							local box = Layout.rect(slot.pos.X, slot.pos.Y, slot.size.X, slot.size.Y)
							t.check(label .. ": " .. a .. " clear of door " .. id, Layout.gap(r, box) >= C.SlotGap)
						end
						-- the readout cluster (ticket stub and the shop plus) stays visible: nothing covers it
						local ro = DoorLayout.readout(d.size)
						local cluster = Layout.rect(ro.pos.X, ro.pos.Y, ro.right - ro.pos.X, ro.stubSize.Y)
						t.check(label .. ": " .. a .. " clear of the ticket readout", Layout.gap(r, cluster) >= C.SlotGap)
					end
				end
			end
		end
	end)

	t.test("the hint is centred within 1 px, 80 high at scale 1, clear of every door and of the Exit button, on every device and input", function()
		for _, d in DEVICES do
			local doors = DoorLayout.slots(d.size, everyDoor, true)
			for _, kind in Layout.Kinds do
				local h = Layout.hint(d.size, kind)
				local label = d.name .. " " .. kind
				t.check(
					label .. ": centred within 1 px (centre " .. (h.pos.X + h.size.X / 2) .. " of " .. d.size.X / 2 .. ")",
					math.abs(h.pos.X + h.size.X / 2 - d.size.X / 2) <= 1
				)
				t.equal(label .. ": height", h.size.Y, C.HintHeight * h.scale)
				t.check("the banner rule: 80 or less at scale 1", C.HintHeight <= 80 and C.HintHeight >= 60)
				for id, slot in doors.slots do
					local box = Layout.rect(slot.pos.X, slot.pos.Y, slot.size.X, slot.size.Y)
					local r = Layout.rect(h.pos.X, h.pos.Y, h.size.X, h.size.Y)
					t.check(label .. ": hint clear of door " .. id .. " by 8", Layout.gap(r, box) >= C.SlotGap)
				end
				-- every piece fits the card: the pieces, the gaps and the pads add up to the width, and none is taller than the card less its 4 px outlines
				local spec = Layout.hintParts(d.size, kind)
				local inner = 0
				for _, part in spec.parts do
					inner += part[2]
					t.check(label .. ": " .. part[1] .. " fits the card's height", part[3] <= C.HintHeight - 8)
				end
				t.equal(
					label .. ": width is the pieces plus gaps plus pads",
					h.size.X,
					(inner + spec.look.gap * (#spec.parts - 1) + 2 * spec.look.pad) * h.scale
				)
				if kind == "keyboard" and h.compact then
					t.equal(label .. ": the compact keyboard card shows WASD only", #spec.parts, 2)
				end
			end
		end
		-- phone landscape: the three cards centred on 750, left edge at least 8 px right of the Goals and Gift column (x 200 to 272)
		for kind, want in { touch = 128, keyboard = 174, gamepad = 188 } do
			local h = Layout.hint(DEVICES[1].size, kind)
			t.equal("phone landscape " .. kind .. " card width", h.size.X, want)
			t.check("phone landscape " .. kind .. " card clears Goals by 8", h.pos.X >= 272 + 8)
		end
	end)

	t.test("the hint and toast top is 8 px under the doors row (the same slot), the toast 48 high and centred", function()
		for _, d in DEVICES do
			if d.name ~= "phone portrait" then
				local below = DoorLayout.below(d.size, present)
				for _, kind in Layout.Kinds do
					t.equal(d.name .. " " .. kind .. ": hint top", Layout.hint(d.size, kind).pos.Y, below)
					t.equal(d.name .. " " .. kind .. ": toast top", Layout.toast(d.size, kind).pos.Y, below)
				end
			end
			local tt = Layout.toast(d.size, "touch")
			t.equal(d.name .. ": toast height", tt.size.Y, C.ToastHeight * tt.scale)
			t.check(d.name .. ": toast centred, or moved just clear of the bottom-left doors", centredOrClear(d.size, tt.pos.X, tt.size.X))
		end
		local pp = DEVICES[2].size
		t.equal("portrait: the hint is 16 under Exit", Layout.hint(pp, "touch").pos.Y, Layout.exit(pp, "touch").pos.Y + 44 + C.HintGap)
		t.equal("portrait: the toast takes the slot under the doors", Layout.toast(pp, "touch").pos.Y, DoorLayout.below(pp, present))
	end)

	t.test("copy and timings: the brief's strings, 4 s hint, 3 s toast, no word over six", function()
		t.equal("hint seconds", C.HintSeconds, 4)
		t.equal("toast seconds", C.ToastSeconds, 3)
		t.equal("idle toast", C.Toasts.idle, "Parked up. Hop back in!")
		t.equal("strikes toast", C.Toasts.strikes, "Car back in its bay.")
		for kind, text in C.Toasts do
			local words = 0
			for _ in string.gmatch(text, "%S+") do
				words += 1
			end
			t.check(kind .. " toast has at most 6 words", words <= 6)
		end
		t.equal("the exit key is X, never Space", C.ExitKey, "X")
	end)

	t.test("all the layout's gaps are 4, 8, 12, 16 or 24", function()
		for _, key in { "Margin", "SlotGap", "HintGap", "StickMargin" } do
			t.check(key .. " is on the spacing scale", table.find({ 4, 8, 12, 16, 24 }, C[key]) ~= nil)
		end
	end)
end
