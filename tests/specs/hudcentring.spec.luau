-- The always-on HUD's centres, margins and shared axes (R-0049 phase 2, docs/reviews/hud-centring-audit-findings.md): the numbers a
-- screenshot shows as "off-centre" asserted from the pure layout modules at the three device sizes (hud safe areas 750x323, 401x720 and
-- 1375x974), touch and mouse, with every present set of doors. A margin nudged by 2 px, a bar that stops short of the "+", a hint line
-- that leaves the banner's axis or a toast that can draw under its own panel fails here. Studio-only parts (icon against word on each
-- door, AbsolutePosition centres) are the rows in scripts/studio/measure-ui.luau.
-- Findings 6 (a lone Spin! row) and 11 (the 10 px gap between the pill and the "+") are intended and asserted as such.

local fs = require("@lune/fs")

return function(t)
	local ArcadeKit = t.load("src/shared/ArcadeKit.luau")
	local Config = t.load("src/shared/Config.luau")
	local DoorLayout = t.load("src/shared/DoorLayout.luau")
	local PoolLayout = t.load("src/shared/PoolLayout.luau")
	local TournamentLayout = t.load("src/shared/TournamentLayout.luau")
	local V2 = t.Vector2

	local SIZES = {
		{ name = "750x323", size = V2.new(750, 323) },
		{ name = "401x720", size = V2.new(401, 720) },
		{ name = "1375x974", size = V2.new(1375, 974) },
		-- the unscaled Studio window (viewport 626x744, hud safe area 626x686): wide mode on a narrow screen; the bot found a notice squeezed
		-- to 116 px here (four one-word lines, ticket ui-wave-cheap-fixes)
		{ name = "626x744", size = V2.new(626, 686) },
	}
	local GAPS = { [4] = true, [8] = true, [12] = true, [16] = true, [24] = true }

	local function near(label: string, got: number, want: number, tol: number?)
		t.check(("%s (got %.2f, wanted %.2f)"):format(label, got, want), math.abs(got - want) <= (tol or 1))
	end

	local function set(...)
		local out = {}
		for _, id in { ... } do
			out[id] = true
		end
		return out
	end
	local all = {}
	for _, id in Config.Doors.Order do
		all[id] = true
	end
	-- every state the HUD's doors are in: all, Goals and Gift waiting, Goals only, Gift only, the top doors alone, one top door
	local PRESENT = {
		{ name = "all", present = all },
		{ name = "no goals or gift", present = set("style", "emotes", "mog", "help", "spin") },
		{ name = "goals only", present = set("style", "emotes", "mog", "help", "spin", "goals") },
		{ name = "gift only", present = set("style", "emotes", "mog", "help", "spin", "gift") },
		{ name = "spin only", present = set("spin") },
		{ name = "two top doors", present = set("style", "help", "spin", "goals", "gift") },
	}

	-- 1. The ticket pill: the coin and the number are one group centred in the capsule (finding 1) --------------------------------------
	t.test("the coin and the number are centred in the ticket pill", function()
		for _, stubName in { "hud", "hudTablet" } do
			local s = Config.UIKit.Stubs[stubName]
			local g = ArcadeKit.stubGeometry(s, "chip", false)
			for _, value in { 5, 27, 50, 1234, 100000, 123456 } do
				local text = if stubName == "hud" then ArcadeKit.formatShort(value, 10000) else ArcadeKit.formatShort(value, 1000000)
				local size = ArcadeKit.stubFontSize(text, g.box - 2, s.font, Config.UIKit.StubReadable)
				local w = ArcadeKit.textWidth(text, size)
				local group = ArcadeKit.stubGroup(s, g, w)
				local label = ("%s %q"):format(stubName, text)
				near(label .. ": the group's centre is the pill's centre", group.discX + group.groupW / 2, s.w / 2)
				t.check(label .. ": the coin keeps its pad", group.discX >= g.pad)
				t.check(label .. ": the number ends inside the pill", group.numberX + w <= s.w - g.pad)
				t.equal(
					label .. ": the gap between the coin and the number does not change",
					group.numberX - (group.discX + g.disc),
					g.numberX - g.pad - g.disc
				)
			end
		end
	end)

	-- 2. The earned-today bar is as wide as the pill-and-plus cluster (finding 5); the pill and "+" gap is intended (finding 11) --------
	t.test("the earned-today bar spans the pill and the plus", function()
		for _, dev in SIZES do
			local label = dev.name
			local r = DoorLayout.readout(dev.size)
			local bar = PoolLayout.bar(dev.size)
			near(label .. ": the bar starts at the pill's left edge", bar.pos.X, r.pos.X, 0.01)
			near(label .. ": the bar ends at the plus's right edge", bar.pos.X + bar.size.X, r.plusPos.X + r.plusSize.X, 0.01)
			near(label .. ": the bar is a pill's height", bar.size.Y, r.stubSize.Y, 0.01)
			near(label .. ": the plus is level with the pill", r.plusPos.Y + r.plusSize.Y / 2, r.pos.Y + r.stubSize.Y / 2, 0.01)
			t.check(label .. ": the bar sits a scale step under the pill", GAPS[bar.pos.Y - (r.pos.Y + r.stubSize.Y)] == true)
			-- the fill's track is the inside of the bar, the same inset on all four sides (R-0060; the icon and words are one
			-- centred group, which a list layout places)
			near(label .. ": the track is centred in the bar", bar.track.y + bar.track.h / 2, bar.size.Y / 2, 0.01)
			near(label .. ": the track's right inset is its left inset", bar.size.X - (bar.track.x + bar.track.w), bar.track.x, 0.01)
			near(label .. ": the track's side inset is its top inset", bar.track.x, bar.track.y, 0.01)
			t.equal(label .. ": one gap in the cluster", Config.Doors.PlusGap, bar.pos.Y - (r.pos.Y + r.stubSize.Y))
			-- finding 11, intended: the pill and the plus sit PlusGap apart so the swelling counter never covers it
			t.equal(
				label .. ": the pill and plus gap is the documented one (intended, finding 11)",
				r.plusPos.X - (r.pos.X + r.stubSize.X),
				Config.Doors.PlusGap
			)
		end
	end)

	-- 3. Margins: left equals right within each row, with the thumb-zone inset the only stated difference (finding 6 is intended) ------
	t.test("left and right margins are equal on each row", function()
		t.equal("the readout and the top doors share one margin", Config.Doors.TicketPosition.X, Config.Doors.Margin)
		for _, dev in SIZES do
			for _, touch in { true, false } do
				for _, p in PRESENT do
					local label = ("%s touch=%s %s"):format(dev.name, tostring(touch), p.name)
					local r = DoorLayout.slots(dev.size, p.present, touch)
					local topRight, bottomLeft, bottomRight = 0, math.huge, 0
					for id, slot in r.slots do
						local right = slot.pos.X + slot.size.X
						if table.find(Config.Doors.Top, id) then
							topRight = math.max(topRight, right)
						else
							bottomLeft = math.min(bottomLeft, slot.pos.X)
							bottomRight = math.max(bottomRight, right)
						end
					end
					if topRight > 0 then
						near(label .. ": top row, the right margin is the readout's left margin", dev.size.X - topRight, Config.Doors.TicketPosition.X, 0.01)
					end
					if p.present.goals or p.present.gift then
						if p.present.spin then
							if touch and dev.size.X >= Config.Hud.NarrowWidth then
								-- R-0060: on a wide touch screen each side keeps a grid line instead of equal margins
								local d = DoorLayout.spec(dev.size)
								local fits = (dev.size.X - d.bw - d.pw - d.gap) // 2
								near(
									label .. ": Goals and Gift start on the cluster's right edge, or further left on a narrow window",
									bottomLeft,
									math.min(DoorLayout.readout(dev.size).right, fits),
									0.01
								)
								local spin = r.slots.spin
								local centre = spin.pos.X + spin.size.X / 2
								local function column(k)
									return dev.size.X - Config.Doors.Margin - (k - 1) * (d.w + d.gap) - d.w / 2
								end
								t.check(label .. ": Spin! is centred under Battle or Help", centre == column(3) or centre == column(4))
							else
								-- a mouse or a phone held upright: equal margins
								near(label .. ": bottom row, left margin equals right margin", bottomLeft, dev.size.X - bottomRight, 0.01)
							end
						end
					elseif p.present.spin then
						-- finding 6, intended: Spin! alone has no counterweight; its own margin is the inset, the left stays free
						t.check(label .. ": a lone Spin! keeps its own inset and leaves the left free (intended)", dev.size.X - bottomRight <= bottomLeft)
					end
					local bottoms = {}
					for id, slot in r.slots do
						if not table.find(Config.Doors.Top, id) then
							local edge = slot.pos.Y + slot.size.Y
							if table.find(Config.Doors.BottomRight, id) or id == "gift" or (id == "goals" and not p.present.gift) then
								bottoms[edge] = true
							end
						end
					end
					local distinct = 0
					for _ in bottoms do
						distinct += 1
					end
					t.check(label .. ": the bottom row's words share one baseline", distinct <= 1)
				end
			end
		end
	end)

	-- 4. The banner and the hint line share one axis and one width at every size (finding 4); the banner is centred on a phone held upright (3) --
	local function bannerFor(size, kind, hasButton, note)
		local view = { w = size.X, h = size.Y }
		local belowDoors = math.max(DoorLayout.below(size, all), 70)
		local rects = TournamentLayout.compute(view, belowDoors, kind, hasButton, note)
		return rects, belowDoors
	end
	t.test("the banner, the hint line and the toasts share one axis and width", function()
		for _, dev in SIZES do
			for _, kind in { "card", "pill" } do
				local label = ("%s %s"):format(dev.name, kind)
				local rects, belowDoors = bannerFor(dev.size, kind, true, kind == "card")
				local b = rects.banner
				local shared = TournamentLayout.shared(dev.size.X, { x = b.x, w = b.w }, Config.FirstSteps.PitchMaxWidth)
				near(label .. ": the hint line's centre is the banner's centre", shared.cx, b.x + b.w / 2, 0.01)
				near(label .. ": the hint line's width is the banner's width", shared.w, b.w, 0.01)
				if not rects.docked then
					near(label .. ": a banner under the doors is centred on the screen", b.x + b.w / 2, dev.size.X / 2, 0.01)
					near(label .. ": equal margins left and right", b.x, dev.size.X - (b.x + b.w), 0.01)
				end
				t.check(label .. ": the banner stays on screen", b.x >= 0 and b.x + b.w <= dev.size.X)
				t.check(label .. ": the hint line starts under the banner", TournamentLayout.reserve(rects, belowDoors) >= 0)
			end
			local none = TournamentLayout.shared(dev.size.X, nil, Config.FirstSteps.MaxWidth)
			near(dev.name .. ": with no banner the line is centred on the screen", none.cx, dev.size.X / 2, 0.01)
		end
	end)

	-- 5. The hint line and the toasts clear the bottom-left column (finding 2) -----------------------------------------------------------
	t.test("the hint line and the toasts clear the bottom-left column", function()
		local function clear(label, size, present, x, w, top, h)
			-- clear of the ticket pill, the "+" and the earned-today bar (they end at the readout's right edge and the bar's bottom)
			local readout = DoorLayout.readout(size)
			t.check(
				label .. ": clear of the pill, the + and the bar",
				x >= readout.right + Config.Doors.NoticeGap or top >= readout.poolBottom + Config.Doors.NoticeGap
			)
			local column = DoorLayout.leftColumn(size, present, true)
			if not column then
				return
			end
			local sideways = x + w + Config.Doors.NoticeGap <= column.x0 or x >= column.x1 + Config.Doors.NoticeGap
			local above = top + h + Config.Doors.NoticeGap <= column.top
			t.check(label .. ": clear of Goals and Gift", sideways or above)
		end
		for _, dev in SIZES do
			for _, p in PRESENT do
				for _, banner in { false, true } do
					local belowDoors = math.max(DoorLayout.below(dev.size, p.present), 70)
					local rects = if banner then bannerFor(dev.size, "card", true, true) else nil
					local top = belowDoors + (if rects then TournamentLayout.reserve(rects, belowDoors) else 0)
					local label = ("%s %s banner=%s"):format(dev.name, p.name, tostring(banner))
					-- a toast of every height the kit draws (notice 40 and 56, cards 52 to 150), at both max widths
					for _, spec in { { 520, 40 }, { 520, 56 }, { 440, 52 }, { 440, 60 }, { 440, 72 }, { 440, 96 }, { 440, 150 } } do
						local span = DoorLayout.noticeSpan(dev.size, p.present, true, top, spec[2], math.min(spec[1], dev.size.X * 0.8))
						clear(label .. (" toast %dx%d"):format(spec[1], spec[2]), dev.size, p.present, span.cx - span.w / 2, span.w, top, spec[2])
						t.check(label .. ": the toast stays on screen", span.cx - span.w / 2 >= 0 and span.cx + span.w / 2 <= dev.size.X)
					end
					-- the hint line: on the banner's axis (or the screen's), cut to the room above the column, hidden when under the minimum
					local shared =
						TournamentLayout.shared(dev.size.X, if rects then { x = rects.banner.x, w = rects.banner.w } else nil, Config.FirstSteps.MaxWidth)
					if not rects then
						local axis = DoorLayout.noticeAxis(dev.size, top, shared.cx, Config.FirstSteps.PitchMaxWidth)
						shared.cx, shared.w = axis.cx, axis.w
					end
					local room = DoorLayout.roomAbove(dev.size, p.present, true, shared.cx - shared.w / 2, shared.w, top)
					local h = math.min(52, room)
					if h >= Config.Doors.NoticeMinHeight then
						clear(label .. " hint", dev.size, p.present, shared.cx - shared.w / 2, shared.w, top, h)
					end
				end
			end
		end
		-- the audited case, 750x323 with all doors and the first-session hint: it was 9 px over the Goals badge before
		local top = math.max(DoorLayout.below(V2.new(750, 323), all), 70)
		local room = DoorLayout.roomAbove(V2.new(750, 323), all, true, 195, 360, top)
		t.check("750x323: the hint line is cut to fit above Goals, not drawn over it", room < 52 and room >= Config.Doors.NoticeMinHeight)
	end)

	-- 5b. No notice is squeezed (ticket ui-wave-cheap-fixes, bot finding F1) ------------------------------------------------------------
	-- At 626x744 the readout left a centred toast 116 px: four one-word lines beside its X. A toast or hint with no banner is never
	-- narrower than Config.Doors.NoticeMinWidth (or its own width, if smaller) at any size or set of doors.
	t.test("no toast or hint line is squeezed to a sliver", function()
		local min = Config.Doors.NoticeMinWidth
		for _, dev in SIZES do
			for _, p in PRESENT do
				local top = math.max(DoorLayout.below(dev.size, p.present), 70)
				for _, spec in { { 520, 40 }, { 440, 52 }, { 440, 96 }, { 440, 150 } } do
					local want = math.min(spec[1], dev.size.X * 0.8)
					local span = DoorLayout.noticeSpan(dev.size, p.present, true, top, spec[2], want)
					local label = ("%s %s toast %dx%d"):format(dev.name, p.name, spec[1], spec[2])
					t.check(("%s: at least %d px wide (got %.0f)"):format(label, math.min(want, min), span.w), span.w >= math.min(want, min) - 0.01)
					t.check(
						label .. ": clear of the readout and on screen",
						span.cx - span.w / 2 >= DoorLayout.readoutLimit(dev.size, top) - 0.01 and span.cx + span.w / 2 <= dev.size.X
					)
				end
				local axis = DoorLayout.noticeAxis(dev.size, top, dev.size.X / 2, Config.FirstSteps.PitchMaxWidth)
				t.check(
					("%s %s hint: at least %d px wide (got %.0f)"):format(dev.name, p.name, min, axis.w),
					axis.w >= math.min(Config.FirstSteps.PitchMaxWidth, min) - 0.01
				)
			end
		end
		-- the squeeze seen in the engine, pinned: 626x686, every door, the notice moves right of the readout
		local size = V2.new(626, 686)
		local top = math.max(DoorLayout.below(size, all), 70)
		local span = DoorLayout.noticeSpan(size, all, true, top, 56, 440)
		t.check("626x744: the notice is 240 px or wider, not 116", span.w >= 240)
		t.check("626x744: the notice sits right of the pill and the +", span.cx - span.w / 2 >= DoorLayout.readout(size).right + Config.Doors.NoticeGap)
	end)

	-- 6. The banner's text keeps the time and the count on one line (finding 9) ---------------------------------------------------------
	t.test("the docked banner keeps the time and the count together", function()
		local split = TournamentLayout.pillLine(false, "1:37", 0, 4, true)
		t.equal("split: the word on the first line, the time and count on the second", split, "Tournament\n1:37 \u{B7} 0/4")
		local lines = string.split(split, "\n")
		t.equal("split: two lines", #lines, 2)
		t.check("split: the second line has no break inside it", not lines[2]:find("[\n\r]"))
		t.equal("joined, split", TournamentLayout.pillLine(true, "0:09", 3, 4, true), "In!\n0:09 \u{B7} 3/4")
		t.equal("unsplit stays one line", TournamentLayout.pillLine(false, "1:37", 0, 4, false), "Tournament 1:37 \u{B7} 0/4")
	end)

	-- 7. A toast card never shows as an empty shell (R-0050): the text must draw over the panel ----------------------------------------------
	-- The Toasts gui drew by absolute ZIndex (Global): the quest cards' panel (ZIndex 5) hid their own labels (ZIndex 1), so the card was an
	-- empty dark rectangle for as long as it was up. A Sibling gui draws children over their parent whatever their ZIndex.
	t.test("the toast gui draws children over their panel", function()
		for _, file in { "src/client/Main.client.luau", "src/client/Quests.luau" } do
			local source = fs.readFile(file)
			local from = source:find('Name = "Toasts"', 1, true)
			t.check(file .. " creates the Toasts gui", from ~= nil)
			if from then
				local stop = source:find("\n\t*[%w]+[ ,)]", from + 1) -- the statement ends within a few lines
				local statement = source:sub(from, from + 200)
				t.check(file .. ": the Toasts gui is Sibling ordered", statement:find("ZIndexBehavior = Enum.ZIndexBehavior.Sibling", 1, true) ~= nil)
			end
		end
	end)

	-- 7b. No card covers an open window (ticket ui-wave-cheap-fixes, the verifier's observation): a "Gift ready" card drew over the Goals header ----
	-- The card queue waits while Modal says a window is open, a card already up is hidden, and its hold clock stops. The spots are in the
	-- source because the queue is Instances (the engine rows are the captures in docs/reviews/ui-wave-cheap-fixes-build.md).
	t.test("quest and gift cards wait for an open window", function()
		local quests = fs.readFile("src/client/Quests.luau")
		t.check("Quests reads Modal", quests:find("require(script.Parent.Modal)", 1, true) ~= nil)
		t.check("the queue waits while a window is open", quests:find("while busy() or windowOpen() do", 1, true) ~= nil)
		t.check(
			"a card's hold clock stops while a window is open",
			quests:find("holdCard(seconds)", 1, true) ~= nil and quests:find("if not windowOpen() then", 1, true) ~= nil
		)
		t.check("a card already up is hidden when a window opens", quests:find("frame.Visible = not open", 1, true) ~= nil)
	end)

	-- 8. One toast at a time, at one spot: the newest hides the older whichever kit drew it (finding 8) ------------------------------------
	t.test("a new toast takes the spot from the toast on it", function()
		local quests = fs.readFile("src/client/Quests.luau")
		for _, name in { '"Toast"', '"QuestToast"', '"AuraToast"' } do
			t.check("a card clears " .. name, quests:find("TOAST_NAMES = {[^}]*" .. name) ~= nil)
		end
		t.check("Quests offers dropToast", quests:find("function Quests.dropToast()", 1, true) ~= nil)
		local main = fs.readFile("src/client/Main.client.luau")
		local toast = main:sub(main:find("local function toast(text", 1, true), main:find("local function toastWhenFree", 1, true))
		t.check("a notice drops a quest or gift card", toast:find("Quests.dropToast()", 1, true) ~= nil)
		t.check("a notice drops an aura ribbon", toast:find('FindFirstChild("AuraToast")', 1, true) ~= nil)
		local ribbon = main:sub(main:find("AuraChip.start(hud", 1, true), main:find("Perks.start", 1, true))
		t.check("an aura ribbon drops a quest or gift card", ribbon:find("Quests.dropToast()", 1, true) ~= nil)
		t.check("an aura ribbon drops a notice", ribbon:find('FindFirstChild("Toast")', 1, true) ~= nil)
	end)

	-- 9. Every code-built ScreenGui is Sibling ordered or on the reviewed list (card 71a58a) -------------------------------------------------------
	-- The default ZIndexBehavior, Global, draws a child whose ZIndex is lower than its parent's UNDER the parent (the quest cards were an empty
	-- dark shell). A gui that sets no ZIndexBehavior must be on this list with the reason it is safe, or a known issue with its follow-up. A new
	-- ScreenGui fails here until somebody reads it. Switching a listed gui to Sibling needs a Studio capture (docs/reviews/A1-ui-build.md).
	t.test("every ScreenGui is Sibling ordered or reviewed", function()
		local REVIEWED = {
			["Menus.luau#Menus"] = "Global by design: every window is UI.window and WheelMenu raises an object's parts with it (raise), its burst layer is z 21; read",
			["AuraTags.luau#AuraTags"] = "the plates' content is raised above its plate (Content 2 over plate 1): child never below parent; read",
			["BumperDrive.luau#name"] = "no ZIndex is set anywhere in BumperDrive: every object draws in tree order; read",
			["ClashMeter.luau#MogHud"] = "no ZIndex is set anywhere in ClashMeter: tree order; read",
			["FirstHint.luau#FirstHint"] = "no ZIndex is set anywhere in FirstHint: tree order; read",
			["FriendPins.luau#FriendPins"] = "no ZIndex is set anywhere in FriendPins: tree order; read",
			["MogCutscene.luau#MogFade"] = "no ZIndex is set anywhere in MogCutscene: one fade frame; read",
			["Main.client.luau#Hud"] = "Global by design: Door raises each part above the part it sits on (badge 5, tick and word 6, pill 8); the door parts were read, the other HUD files set no ZIndex",
			["Main.client.luau#Progress"] = "Progress sets no ZIndex: tree order; read",
			["Main.client.luau#Seat"] = "no ZIndex is set in the seat panel code (Main.client sets none): tree order; read",
			["Main.client.luau#Game"] = "Global by design: GameHud, ArcadeShell and TableShell number their layers (z + n) from the back; grepped and spot read, a Studio capture proves it",
			["Mog.luau#Mog"] = "KNOWN: the report card (MogReport, z 5) raises its words and buttons by hand, but a chunky button's gloss and rim children stay at z 1 under it; Backlog: switch to Sibling with a capture",
			["Quests.luau#Quests"] = "Global by design: the window is UI.window; the z 3 labels sit on the board face (a SurfaceGui) and the toast cards live in the Sibling Toasts gui; read",
			["Tournament.luau#Tournament"] = "Global by design: the pixel plate parts are z 1 and the chip line z 2 above them; read",
			["UIArcade.luau#TicketFly"] = "the flying tickets are plain frames with no children above or below; read",
			["UIKitGallery.luau#UIKitGallery"] = "dev only gallery; one z 3 ring over its pill; read",
		}
		local used = {}
		local found = 0
		local function walk(dir: string)
			for _, name in fs.readDir(dir) do
				local path = dir .. "/" .. name
				if fs.isDir(path) then
					walk(path)
				elseif string.sub(name, -5) == ".luau" then
					local text = fs.readFile(path)
					for block in string.gmatch(text, '"ScreenGui",%s*{(.-)}') do
						found += 1
						local guiName = block:match('Name = "([%w]+)"') or (if block:find("Name = name", 1, true) then "name" else "?")
						local key = name .. "#" .. guiName
						if block:find("ZIndexBehavior = Enum.ZIndexBehavior.Sibling", 1, true) then
							continue
						end
						used[key] = true
						t.check(
							path .. ": the ScreenGui " .. guiName .. " is Sibling ordered or on the reviewed list (add it with a reason)",
							REVIEWED[key] ~= nil
						)
					end
				end
			end
		end
		walk("src/client")
		t.check("the scan found the code-built ScreenGuis (" .. found .. ")", found >= 18)
		for key, reason in REVIEWED do
			t.check("the reviewed entry " .. key .. " still matches a ScreenGui", used[key] == true)
			t.check("the reviewed entry " .. key .. " gives a reason", #reason >= 20)
		end
	end)
end
