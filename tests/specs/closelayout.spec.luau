-- The shared Close (X) button's geometry (shared/CloseLayout, UI.closeButton): a 44 px tap target in the top-right corner of every
-- panel, with a header that keeps clear of it, on the three project sizes and for the panel widths the game really uses. Also the
-- rule itself: the surfaces that can be dismissed build their X with UI.closeButton, not a local button.

local fs = require("@lune/fs")

return function(t)
	local CloseLayout = t.load("src/shared/CloseLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local kit = Config.UIKit

	t.equal("the X is a full tap target", CloseLayout.size(), kit.MinTap)
	t.check("the X is at least 44 px", CloseLayout.size() >= 44)
	t.check("the gap beside the X is at least 8 px", CloseLayout.Gap >= 8)

	-- Panel widths: a phone portrait panel (92% of 401), a landscape one (92% of 750), the caps (560, 480) and a banner.
	for _, w in { 369, 480, 560, 690, 307, 380, 420 } do
		local r = CloseLayout.rect(w)
		t.equal(("width %d: the X is square"):format(w), r.w, r.h)
		t.check(("width %d: the X is inside the panel"):format(w), r.x >= 0 and r.x + r.w <= w and r.y >= 0)
		t.equal(("width %d: the X sits %d px from the right edge"):format(w, CloseLayout.Inset), w - (r.x + r.w), CloseLayout.Inset)
		t.equal(("width %d: the X sits %d px from the top"):format(w, CloseLayout.Inset), r.y, CloseLayout.Inset)
		-- a header that starts at 12 stops at least a gap before the X
		local header = CloseLayout.headerWidth(w, 12)
		t.check(("width %d: the header stops %d px before the X"):format(w, CloseLayout.Gap), 12 + header + CloseLayout.Gap <= r.x)
		t.check(("width %d: the header keeps a readable width"):format(w), header >= 100)
		-- a button beside the X on its left
		local besideRight = w + CloseLayout.besideOffset() -- where its right edge lands
		t.check(("width %d: a button beside the X is a gap away"):format(w), r.x - besideRight >= CloseLayout.Gap)
	end

	-- With no inset (a close inside content that is already 12 px from the panel edge) the numbers shrink by the inset only.
	t.equal("a flush X reserves the tap size and the gap", CloseLayout.reserve(0), kit.MinTap + CloseLayout.Gap)
	t.equal("the default reserve adds the inset", CloseLayout.reserve(), CloseLayout.Inset + kit.MinTap + CloseLayout.Gap)
	t.equal("a flush X sits in the corner", CloseLayout.rect(300, 0).x, 300 - kit.MinTap)

	-- The rule: no surface builds its own X from a text glyph, and each dismissible surface uses the helper.
	local function source(path)
		return fs.readFile(path)
	end
	-- Quests, Gift, Aura Battles and Menus open through UI.window, which builds the X with UI.closeButton (windowlayout.spec).
	for _, path in { "src/client/Mog.luau", "src/client/FirstHint.luau", "src/client/Tournament.luau", "src/client/Results.luau", "src/client/UI.luau" } do
		local text = source(path)
		t.check(path .. " uses UI.closeButton", string.find(text, "UI.closeButton", 1, true) ~= nil)
		t.check(path .. " has no text-glyph X (✕ or ×)", string.find(text, "✕", 1, true) == nil and string.find(text, "×", 1, true) == nil)
	end
	t.check("the X is drawn (crossed bars), not a typed letter", string.find(source("src/client/UI.luau"), 'Name = "Arm" .. i', 1, true) ~= nil)
	t.check("UI.luau defines closeButton", string.find(source("src/client/UI.luau"), "function UI.closeButton", 1, true) ~= nil)
end
