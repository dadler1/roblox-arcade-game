-- The toast's pure rules (card readable-text, R-0079): time by length, text size and box height, width, and the queue
-- (first in first out, 2 waiting, the oldest drops, a duplicate is not queued, an urgent toast replaces the shown one).

return function(t)
	t.tag("ui")
	local ToastQueue = t.load("src/shared/ToastQueue.luau")
	local Config = t.load("src/shared/Config.luau")

	local function item(text)
		return { text = text }
	end

	t.test("AC2c: time is max(3, 3 + 0.05 x characters above 40)", function()
		t.equal("short", ToastQueue.seconds("Daily gift ready"), 3)
		t.equal("40 chars", ToastQueue.seconds(string.rep("a", 40)), 3)
		t.near("80 chars", ToastQueue.seconds(string.rep("a", 80)), 5, 0.001)
		t.near("120 chars", ToastQueue.seconds(string.rep("a", 120)), 7, 0.001)
		t.equal("a longer caller time wins", ToastQueue.seconds("Hi", 6), 6)
	end)

	t.test("AC2c: toasts show in order, two wait, the oldest drops", function()
		local q = ToastQueue.new()
		t.equal("first shows", q:push(item("a")), "show")
		t.equal("second waits", q:push(item("b")), "queued")
		t.equal("third waits", q:push(item("c")), "queued")
		t.equal("fourth drops b", q:push(item("d")), "queued")
		t.equal("waiting count", #q.waiting, Config.Toast.MaxWaiting)
		t.equal("next is c", q:finish().text, "c")
		t.equal("then d", q:finish().text, "d")
		t.equal("then nothing", q:finish(), nil)
	end)

	t.test("AC2c: the same text is not queued twice", function()
		local q = ToastQueue.new()
		q:push(item("a"))
		q:push(item("b"))
		t.equal("same as showing", q:push(item("a")), "dropped")
		t.equal("same as waiting", q:push(item("b")), "dropped")
		t.equal("one waiting", #q.waiting, 1)
	end)

	t.test("AC2c: an urgent toast replaces the shown one and keeps the queue", function()
		local q = ToastQueue.new()
		q:push(item("a"))
		q:push(item("b"))
		t.equal("urgent shows", q:push(item("Not enough tickets"), true), "show")
		t.equal("it is the showing one", q.showing.text, "Not enough tickets")
		t.equal("b still waits", q:finish().text, "b")
	end)

	t.test("AC2a: text is 16 px or more and the box is 40, 56, 72 or 80", function()
		local ok = { [40] = true, [56] = true, [72] = true, [80] = true }
		for _, textW in { 260, 460 } do
			for _, text in { "Daily gift ready", string.rep("word ", 24), string.rep("w", 120) } do
				local size, lines, height = ToastQueue.layout(text, textW)
				t.check("size at least the floor", size >= Config.UIKit.MinText)
				t.check("height is a listed one", ok[height] == true)
				t.check("holds its lines", height >= 2 * Config.Toast.PadY + lines * size or height == 80)
			end
		end
		local _, _, h = ToastQueue.layout("Daily gift ready", 460)
		t.equal("a short toast is 40 tall", h, 40)
		local size, lines, h3 = ToastQueue.layout(string.rep("w", 120), 460)
		t.equal("a 120 character toast on a wide screen keeps 20 px", size, 20)
		t.equal("lines", lines, 3)
		t.equal("80 tall", h3, 80)
		local size2, lines2, h2 = ToastQueue.layout(string.rep("w", 120), 260)
		t.equal("on a narrow box it drops to 16 px", size2, 16)
		t.equal("4 lines", lines2, 4)
		t.equal("80 tall", h2, 80)
	end)

	t.test("AC2a: width is 520 or 0.8 of the screen", function()
		t.equal("750", ToastQueue.width(750), 520)
		t.equal("401", ToastQueue.width(401), 320)
		t.equal("1375", ToastQueue.width(1375), 520)
	end)
end
