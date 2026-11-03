-- The overlap audit (tools/rbxtest/studio/overlap.luau): its pure finder on made-up rects, the layout
-- helper, the report lines and the collector on fake GUI nodes. Every case a screen can get wrong has one
-- here: stacked siblings, a declared layer, parent and child, a clipped child, a scrolled-out row, an
-- off-screen element and text that overflows.

local Overlap = require("../../tools/rbxtest/studio/overlap")

local SCREEN = { w = 750, h = 323 }

local function rect(id, name, x, y, w, h, extra)
	local r = { id = id, name = name, x = x, y = y, w = w, h = h, z = 1, visible = true, bg = true, text = "" }
	for k, v in extra or {} do
		r[k] = v
	end
	return r
end

return function(t)
	t.tag("ui")

	t.test("stacked siblings are an overlap with its size", function()
		local f = Overlap.find({ rect(1, "A", 0, 0, 100, 100), rect(2, "B", 50, 50, 100, 100) }, { screen = SCREEN })
		t.equal("one overlap", #f.overlaps, 1)
		t.equal("its area is 50 x 50", f.overlaps[1].area, 2500)
		t.near("25% of A", f.overlaps[1].pctA, 25, 0.01)
		t.equal("the audit fails", f.ok, false)
	end)

	t.test("apart or touching is clean", function()
		local f = Overlap.find({ rect(1, "A", 0, 0, 100, 100), rect(2, "B", 100, 0, 100, 100), rect(3, "C", 0, 120, 100, 50) }, { screen = SCREEN })
		t.equal("no overlaps", #f.overlaps, 0)
		t.equal("ok", f.ok, true)
		t.equal("three painting elements", f.checked, 3)
	end)

	t.test("a declared layer is intended, not a failure", function()
		local card = rect(1, "Card", 0, 0, 200, 200)
		local badge = rect(2, "Badge", 150, 150, 80, 80, { intended = "badge on the card corner" })
		local label = rect(3, "BadgeText", 160, 160, 40, 20, { parent = 2, bg = false, text = "NEW", textW = 40, textH = 20 })
		local f = Overlap.find({ card, badge, label }, { screen = { w = 400, h = 400 } })
		t.equal("no unintended overlap", #f.overlaps, 0)
		t.check("both pairs are listed as intended", #f.intended == 2)
		t.equal("with the reason", f.intended[1].reason, "badge on the card corner")
		t.equal("ok", f.ok, true)
	end)

	t.test("a mark scoped inside covers its own art but not something laid over it", function()
		local wheel = rect(1, "WheelLayer", 0, 0, 200, 200, { bg = false, intended = "wheel art", scope = "inside" })
		local disc = rect(2, "Disc", 0, 0, 200, 200, { parent = 1 })
		local hub = rect(3, "Hub", 80, 80, 40, 40, { parent = 1 })
		local own = Overlap.find({ wheel, disc, hub }, { screen = { w = 400, h = 400 } })
		t.equal("the hub on the disc is the art's own", #own.overlaps, 0)
		t.equal("and is listed as intended", #own.intended, 1)
		local card = rect(4, "Card", 100, 100, 150, 100)
		local over = Overlap.find({ wheel, disc, hub, card }, { screen = { w = 400, h = 400 } })
		t.check("a card laid over the wheel is found", #over.overlaps >= 1)
		-- Unscoped, the same mark hides it: the older behaviour stays for layers such as badges.
		wheel.scope = nil
		local hidden = Overlap.find({ wheel, disc, hub, card }, { screen = { w = 400, h = 400 } })
		t.equal("an unscoped mark covers everything it touches", #hidden.overlaps, 0)
	end)

	t.test("an art object scoped inside may clip its own parts without a finding", function()
		local pie = rect(1, "Pie", 0, 0, 100, 100, { bg = false, intended = "odds pie", scope = "inside" })
		local half = rect(2, "Half", 50, 0, 50, 100, { parent = 1, bg = false, clips = true })
		local layer = rect(3, "Layer", 0, 0, 100, 100, { parent = 2 })
		local f = Overlap.find({ pie, half, layer }, { screen = { w = 400, h = 400 } })
		t.equal("nothing clipped", #f.clipped, 0)
		pie.intended, pie.scope = nil, nil
		local g = Overlap.find({ pie, half, layer }, { screen = { w = 400, h = 400 } })
		t.equal("unmarked, the same cut is reported", #g.clipped, 1)
	end)

	t.test("parent and child may overlap, a sibling of the parent may not", function()
		local parent = rect(1, "Panel", 0, 0, 300, 200)
		local child = rect(2, "Button", 10, 10, 100, 44, { parent = 1 })
		local grandchild = rect(3, "Icon", 12, 12, 20, 20, { parent = 2 })
		local f = Overlap.find({ parent, child, grandchild }, { screen = SCREEN })
		t.equal("nesting is fine", #f.overlaps, 0)
		local stranger = rect(4, "Toast", 5, 5, 120, 40)
		local g = Overlap.find({ parent, child, grandchild, stranger }, { screen = SCREEN })
		t.check("the stranger overlaps the panel and its button", #g.overlaps >= 2)
	end)

	t.test("text scrolled partly out of a list does not count outside the list", function()
		local list = rect(1, "List", 0, 0, 200, 100, { scroll = true, clips = true, bg = false })
		local row = rect(2, "Name", 0, 80, 200, 40, { parent = 1, bg = false, text = "x", textW = 100, textH = 30, alignX = 0 })
		local pinned = rect(3, "Pinned", 0, 100, 200, 44)
		t.equal("the visible part stops at the list", #Overlap.find({ list, row, pinned }, { screen = SCREEN }).overlaps, 0)
	end)

	t.test("a layout wrapper that paints nothing never counts", function()
		local wrapper = rect(1, "Row", 0, 0, 300, 60, { bg = false })
		local f = Overlap.find({ wrapper, rect(2, "Button", 10, 10, 100, 44) }, { screen = SCREEN })
		t.equal("no overlap", #f.overlaps, 0)
		t.equal("only the button paints", f.checked, 1)
	end)

	t.test("text counts as its text box, not its label", function()
		-- A wide label whose short text sits at the left, beside a button that sits in the label's empty right half.
		local label = rect(1, "Name", 0, 0, 300, 30, { bg = false, text = "Epic", textW = 50, textH = 20, alignX = 0 })
		local button = rect(2, "Spin", 200, 0, 100, 44)
		t.equal("no overlap", #Overlap.find({ label, button }, { screen = SCREEN }).overlaps, 0)
		-- The same text spilling out of a narrow label runs into the button.
		local narrow = rect(1, "Name", 0, 0, 100, 30, { bg = false, text = "A very long prize name", textW = 260, textH = 20, alignX = 0 })
		local f = Overlap.find({ narrow, button }, { screen = SCREEN })
		t.equal("the spill overlaps", #f.overlaps, 1)
		t.equal("and is reported as overflow", #f.overflow, 1)
	end)

	t.test("a child cut by a clipping ancestor is clipped", function()
		local frame = rect(1, "Clip", 0, 0, 100, 100, { clips = true })
		local half = rect(2, "Half", 50, 0, 100, 100, { parent = 1 })
		local gone = rect(3, "Gone", 200, 0, 50, 50, { parent = 1 })
		local fine = rect(4, "Fine", 10, 10, 20, 20, { parent = 1 })
		local f = Overlap.find({ frame, half, gone, fine }, { screen = SCREEN })
		t.equal("two clipped", #f.clipped, 2)
		local byName = {}
		for _, c in f.clipped do
			byName[c.name] = c.visiblePct
		end
		t.near("half of Half shows", byName.Half, 50, 0.01)
		t.equal("Gone shows nothing", byName.Gone, 0)
		t.equal("Fine is not reported", byName.Fine, nil)
		t.equal("fails", f.ok, false)
	end)

	t.test("rows scrolled out of a list are expected", function()
		local list = rect(1, "List", 0, 0, 200, 100, { scroll = true, clips = true, bg = false })
		local inside = rect(2, "Row1", 0, 0, 200, 40, { parent = 1 })
		local below = rect(3, "Row9", 0, 300, 200, 40, { parent = 1 })
		local f = Overlap.find({ list, inside, below }, { screen = SCREEN })
		t.equal("nothing clipped is reported", #f.clipped, 0)
		t.equal("nothing off-screen is reported", #f.offscreen, 0)
		t.equal("ok", f.ok, true)
		t.equal("only the visible row paints", f.checked, 1)
	end)

	t.test("an element outside the screen is off-screen", function()
		local f = Overlap.find({ rect(1, "Close", 700, 0, 100, 44) }, { screen = SCREEN })
		t.equal("one", #f.offscreen, 1)
		t.equal("by 50 x 44 px", f.offscreen[1].outsidePx, 2200)
		t.equal("fails", f.ok, false)
		t.equal("no screen means no check", #Overlap.find({ rect(1, "Close", 700, 0, 100, 44) }).offscreen, 0)
	end)

	t.test("text taller or wider than its label overflows", function()
		local tall = rect(1, "Note", 0, 0, 100, 20, { text = "x", textW = 90, textH = 60 })
		local wide = rect(2, "Title", 0, 100, 100, 30, { text = "x", textW = 140, textH = 20 })
		local fits = rect(3, "Fits", 0, 200, 100, 30, { text = "x", textW = 100, textH = 30 })
		local f = Overlap.find({ tall, wide, fits }, { screen = SCREEN })
		t.equal("two overflow", #f.overflow, 2)
	end)

	t.test("hidden and rotated elements are skipped", function()
		local f = Overlap.find({
			rect(1, "A", 0, 0, 100, 100),
			rect(2, "Hidden", 10, 10, 100, 100, { visible = false }),
			rect(3, "Spin", 10, 10, 100, 100, { rotated = true }),
		}, { screen = SCREEN })
		t.equal("no overlap", #f.overlaps, 0)
	end)

	t.test("layout resolves a UDim2 like the engine", function()
		local body = { x = 100, y = 50, w = 400, h = 300 }
		local r = Overlap.layout(body, { size = { 0.5, -10, 0, 40 }, pos = { 0.5, 0, 1, -8 }, anchor = { 0.5, 1 } })
		t.deepEqual("a bottom-centred bar", r, { x = 200 + 100 - 95, y = 50 + 300 - 8 - 40, w = 190, h = 40 })
		local wheel = Overlap.layout(body, { size = { 0.62, 0, 0.62, 0 }, aspect = 1, pos = { 0.5, 0, 0.02, 0 }, anchor = { 0.5, 0 } })
		t.near("the aspect constraint makes it square", wheel.w, wheel.h, 1e-9)
		t.near("and the smaller side decides", wheel.w, 0.62 * 300, 1e-9)
		t.deepEqual("padding", Overlap.inset(body, 12), { x = 112, y = 62, w = 376, h = 276 })
		local capped = Overlap.layout({ x = 0, y = 0, w = 1000, h = 1000 }, { size = { 0.92, 0, 0.88, 0 }, maxSize = { 560, 640 } })
		t.equal("a size constraint caps it", capped.w, 560)
	end)

	t.test("the report names what it found", function()
		local f = Overlap.find({
			rect(1, "Card", 0, 0, 100, 100),
			rect(2, "Button", 50, 50, 100, 100),
			rect(3, "Glow", 0, 0, 100, 100, { intended = "glow behind the card" }),
		}, { screen = SCREEN })
		local text = table.concat(Overlap.format("wheel/reveal", f), "\n")
		t.check("it says FAIL", text:find("wheel/reveal: FAIL", 1, true) ~= nil)
		t.check("it names a pair", text:find("'Card' x 'Button'", 1, true) ~= nil)
		t.check("it summarises the intended layer", text:find("intended x", 1, true) ~= nil)
	end)

	-- The collector on fake nodes -------------------------------------------------------------------------
	t.test("collect reads rects, visibility, attributes and text from a tree", function()
		local function v2(x, y)
			return { X = x, Y = y }
		end
		local function node(class, name, props, children)
			local n = { ClassName = class, Name = name, _children = children or {}, _attrs = props.attrs or {} }
			for k, v in props do
				n[k] = v
			end
			for _, c in n._children do
				c.Parent = n
			end
			function n:GetChildren()
				return self._children
			end
			function n:GetAttribute(a)
				return self._attrs[a]
			end
			function n:IsA(c)
				if c == class then
					return true
				end
				local gui = class == "Frame" or class == "TextLabel" or class == "TextButton" or class == "ScrollingFrame"
				return (c == "GuiObject" and gui) or (c == "GuiButton" and class == "TextButton")
			end
			return n
		end
		local function gui(class, name, x, y, w, h, extra, children)
			local props = {
				AbsolutePosition = v2(x, y),
				AbsoluteSize = v2(w, h),
				Visible = true,
				ZIndex = 1,
				Rotation = 0,
				ClipsDescendants = false,
				BackgroundTransparency = 0,
				BackgroundColor3 = { R = 0.5, G = 0.5, B = 0.5 },
			}
			for k, v in extra or {} do
				props[k] = v
			end
			return node(class, name, props, children)
		end
		local label = gui("TextLabel", "Title", 10, 10, 100, 20, {
			Text = "Hi",
			TextBounds = v2(30, 18),
			TextXAlignment = "Enum.TextXAlignment.Left",
			TextYAlignment = "Enum.TextYAlignment.Center",
			Font = "Enum.Font.FredokaOne",
			TextColor3 = { R = 1, G = 1, B = 1 },
			TextTransparency = 0,
			TextScaled = true,
			TextSize = 14,
		})
		local button = gui("TextButton", "Go", 10, 40, 100, 44, {
			attrs = { IntendedOverlap = "pressed glow" },
			Text = "Go",
			TextBounds = v2(20, 20),
			TextXAlignment = "Enum.TextXAlignment.Center",
			TextYAlignment = "Enum.TextYAlignment.Center",
			Font = "Enum.Font.FredokaOne",
			TextColor3 = { R = 0, G = 0, B = 0 },
			TextTransparency = 0,
			TextScaled = false,
			TextSize = 22,
		})
		local hidden = gui("Frame", "Hidden", 0, 0, 10, 10, { Visible = false })
		local panel = gui("Frame", "Panel", 0, 0, 200, 200, {}, { label, button, hidden })
		local root = node("Folder", "Root", {}, { panel })
		function root:IsA(c)
			return c == "Folder" or c == "Instance"
		end
		local rects, stats = Overlap.collect(root)
		t.equal("four elements", #rects, 4)
		t.equal("one hidden", stats.hidden, 1)
		local byName = {}
		for _, r in rects do
			byName[r.name] = r
		end
		t.equal("the child knows its parent", byName["Panel/Title"].parent, byName.Panel.id)
		t.equal("the attribute is read", byName["Panel/Go"].intended, "pressed glow")
		t.equal("a button is a button", byName["Panel/Go"].button, true)
		t.equal("alignment is read", byName["Panel/Title"].alignX, 0)
		t.equal("the font name", byName["Panel/Title"].font, "FredokaOne")
		t.deepEqual("colours are 0-255", byName["Panel/Title"].textColor, { 255, 255, 255 })
		t.equal("a scaled label's px is its text height", byName["Panel/Title"].fontPx, 18)
		t.equal("a hidden child is not visible", byName["Panel/Hidden"].visible, false)
		-- A ScreenGui that respects the inset is measured from below the top bar: its rects shift into screen space.
		local screenGui = node("ScreenGui", "Menus", { Enabled = true, IgnoreGuiInset = false }, { gui("Frame", "Box", 0, 0, 10, 10, {}) })
		function screenGui:IsA(c)
			return c == "ScreenGui" or c == "LayerCollector"
		end
		local shifted = Overlap.collect(screenGui, { inset = { X = 0, Y = 58 } })
		t.equal("the inset moves the rect down", shifted[1].y, 58)
		local plain = Overlap.collect(screenGui)
		t.equal("no inset given, no move", plain[1].y, 0)
	end)
end
