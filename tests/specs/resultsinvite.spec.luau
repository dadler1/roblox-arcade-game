-- The results card's button row with "Play again together" and Invite (R-0082, docs/ui/play-with-friends.md "Numbers that must
-- hold" 1 to 7, pack criterion 12). Computed by the pure GameLayout.results on the three play sizes (phone landscape 750x381, phone
-- portrait 401x778, tablet 1375x1032, less the top bar), as Results.luau calls it: the window title row, fitted to its content.

local DEVICES = {
	{ name = "L 750x381", w = 750, h = 323, mode = "short" },
	{ name = "P 401x778", w = 401, h = 720, mode = "narrow" },
	{ name = "T 1375x1032", w = 1375, h = 974, mode = "wide" },
}

local STATES = {
	{ name = "two-human + invite", together = true, invite = true, buttons = { "Play", "Leave", "Invite" } },
	{ name = "two-human", together = true, invite = false, buttons = { "Play", "Leave" } },
	{ name = "solo + invite", replay = true, invite = true, buttons = { "Again", "Leave", "Invite" } },
	{ name = "solo", replay = true, invite = false, buttons = { "Again", "Leave" } },
	{ name = "done + invite", invite = true, buttons = { "Done", "Invite" } },
	{ name = "done", invite = false, buttons = { "Done" } },
}

return function(t)
	local GameLayout = t.load("src/shared/GameLayout.luau")
	local Config = t.load("src/shared/Config.luau")
	local K = GameLayout.C.Results
	local TAP = Config.UIKit.MinTap

	local function lay(dev, state, noteLines: number?)
		return GameLayout.results({ w = dev.w, h = dev.h }, {
			gain = 13,
			noteLines = noteLines or 1,
			header = true,
			fit = true,
			scale = 1,
			replay = state.replay == true,
			together = state.together == true,
			invite = state.invite == true,
		})
	end

	for _, dev in DEVICES do
		for _, state in STATES do
			local label = dev.name .. " " .. state.name .. ": "
			local result = lay(dev, state)
			local card, content = result.card, result.content
			t.equal(label .. "mode", result.mode, dev.mode)
			t.check(label .. "the card fits its content", result.fits)
			-- 1: every button 48 high (at least the 44 tap), the right roles, Invite last and smallest.
			local rects = {}
			for i, name in state.buttons do
				local r = result.by[name]
				t.check(label .. name .. " is laid out", r ~= nil)
				if not r then
					continue
				end
				rects[i] = r
				t.equal(label .. name .. " is 48 high", r.h, K.buttonH)
				t.check(label .. name .. " is at least the tap size", r.h >= TAP and r.w >= TAP)
				t.check(label .. name .. " is inside the content box", r.x >= content.x - 0.01 and r.x + r.w <= content.x + content.w + 0.01)
				t.check(label .. name .. " is inside the card", r.y >= card.y and r.y + r.h <= card.y + card.h + 0.01)
				if name == "Invite" then
					t.equal(label .. "Invite is secondary", r.role, "secondary")
					t.check(label .. "Invite is never wider than 120", r.w <= 120)
				end
			end
			if state.invite then
				t.check(label .. "Invite is not the first button", state.buttons[1] ~= "Invite")
				local invite, primary = result.by.Invite, rects[1]
				t.check(label .. "Invite is the narrowest", invite.w <= primary.w)
			else
				t.check(label .. "no Invite rect when it is hidden", result.by.Invite == nil)
			end
			-- Gaps: 16 between buttons in a row, 8 between rows; each row centred on the card (1 px).
			local rows = {}
			for _, r in rects do
				local key = tostring(r.y)
				rows[key] = rows[key] or {}
				table.insert(rows[key], r)
			end
			for _, row in rows do
				table.sort(row, function(a, b)
					return a.x < b.x
				end)
				for i = 2, #row do
					t.near(label .. "16 px between buttons", row[i].x - (row[i - 1].x + row[i - 1].w), K.buttonGap, 0.01)
				end
				local centre = (row[1].x + row[#row].x + row[#row].w) / 2
				t.near(label .. "the row is centred on the card", centre, card.x + card.w / 2, 1)
			end
			t.equal(
				label .. "rows",
				result.buttonRows,
				(function()
					local n = 0
					for _ in rows do
						n += 1
					end
					return n
				end)()
			)
		end

		-- 2 and 3: the landscape and tablet row is one row, and Invite adds no height there.
		local with, without = lay(dev, STATES[1]), lay(dev, STATES[2])
		if dev.mode ~= "narrow" then
			t.equal(dev.name .. ": two-human + invite is one row", with.buttonRows, 1)
			local row = with.by.Invite.x + with.by.Invite.w - with.by.Play.x
			t.equal(dev.name .. ": the row is 240 + 16 + 120 + 16 + 120 = 512", row, 512)
			t.check(dev.name .. ": the row fits the content", row <= with.content.w)
			t.equal(dev.name .. ": Invite adds no height", with.card.h, without.card.h)
			local solo = lay(dev, STATES[3])
			t.equal(dev.name .. ": the solo row with Invite is 492", solo.by.Invite.x + solo.by.Invite.w - solo.by.Again.x, 492)
			t.equal(dev.name .. ": the solo card keeps its height", solo.card.h, lay(dev, STATES[4]).card.h)
		end
		if dev.mode == "short" then
			t.check(dev.name .. ": the card is at most 307 high with a note line", with.card.h <= 307)
		end
		-- 4: portrait wraps Leave and Invite to a second row 8 below; the card stays on the screen with 8 px clear.
		if dev.mode == "narrow" then
			t.equal(dev.name .. ": two-human + invite takes two rows", with.buttonRows, 2)
			t.equal(dev.name .. ": Play is alone on row 1", with.by.Play.y < with.by.Leave.y, true)
			t.equal(dev.name .. ": Leave and Invite share row 2", with.by.Leave.y, with.by.Invite.y)
			t.equal(dev.name .. ": row 2 is 8 below row 1", with.by.Leave.y - (with.by.Play.y + with.by.Play.h), K.rowGap)
			t.check(dev.name .. ": the card is at most 396 high", with.card.h <= 396)
			t.check(dev.name .. ": 8 px clear above and below", with.card.y >= 8 and with.card.y + with.card.h <= dev.h - 8)
			local solo = lay(dev, STATES[3])
			t.equal(dev.name .. ": solo keeps Again and Leave on row 1", solo.by.Again.y, solo.by.Leave.y)
			t.check(dev.name .. ": solo puts Invite on row 2", solo.by.Invite.y > solo.by.Again.y)
			t.equal(dev.name .. ": Done and Invite share one row", lay(dev, STATES[5]).buttonRows, 1)
		end
	end

	-- 5 and 6: the partner chip inside the primary, and room for the words beside it.
	t.equal("the chip is 32", K.chip, 32)
	t.equal("the chip is centred in the 48 button (8 above and below)", (K.buttonH - K.chip) / 2, 8)
	t.check("the chip sits 8 from the right edge, inside the text padding", K.chipRight + K.chip <= K.chipTextPad)
	-- "Play again together" at 16 px in the heavy rounded face is about 160 px; the text box beside the chip must hold it.
	t.check("the words have at least 160 px beside the chip", K.playW - 10 - K.chipTextPad >= 160)
	t.check("the tick sticker is smaller than the chip", K.chipTick < K.chip)
end
