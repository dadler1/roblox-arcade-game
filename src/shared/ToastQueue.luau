--!nonstrict
-- The toast's rules as pure logic (card readable-text, R-0079, docs/ui/readable-text.md), so Lune tests them: how long a toast stays,
-- its size and box height, and the queue (one showing, up to Config.Toast.MaxWaiting waiting, first in first out). No Instances.
-- A toast that nobody asked for waits for the one showing; an urgent toast (a panel's own feedback) takes the spot at once.

local Config = require(script.Parent.Config)

local ToastQueue = {}
ToastQueue.__index = ToastQueue

-- Seconds a toast stays: the caller's time (default Config.Toast.BaseSeconds), longer for a long text.
function ToastQueue.seconds(text: string, base: number?): number
	local K = Config.Toast
	local extra = K.PerCharSeconds * math.max(0, #text - K.FreeChars)
	return math.max(base or K.BaseSeconds, K.BaseSeconds + extra)
end

-- Estimated lines of `text` at `size` in a box `width` wide (a wide estimate: Config.Toast.Em a character).
function ToastQueue.estimateLines(text: string, size: number, width: number): number
	return math.max(1, math.ceil(#text * Config.Toast.Em * size / math.max(1, width)))
end

-- The text size, line count and box height for `text` in a text area `textW` wide. The size is the top size when the text fits in
-- Config.Toast.MaxLines20 lines, else the smallest text size (never lower). `linesAt(size)` can replace the estimate with a measured count.
function ToastQueue.layout(text: string, textW: number, linesAt: ((number) -> number)?): (number, number, number)
	local K = Config.Toast
	local function count(size: number): number
		if linesAt then
			return linesAt(size)
		end
		return ToastQueue.estimateLines(text, size, textW)
	end
	local size = K.MaxTextSize
	local lines = count(size)
	if lines > K.MaxLines20 then
		size = Config.UIKit.MinText
		lines = math.min(K.MaxLines, count(size))
	end
	local need = 2 * K.PadY + lines * size
	local height = K.Heights[#K.Heights]
	for _, h in K.Heights do
		if h >= need then
			height = h
			break
		end
	end
	return size, lines, height
end

-- The toast's width: Config.Toast.MaxWidth, or its fraction of a narrow screen.
function ToastQueue.width(screenW: number): number
	return math.min(Config.Toast.MaxWidth, math.floor(screenW * Config.Toast.WidthFraction))
end

function ToastQueue.new()
	return setmetatable({ showing = nil, waiting = {} }, ToastQueue)
end

local function same(a: any, b: any): boolean
	return a ~= nil and b ~= nil and a.text == b.text
end

-- A new toast `item` ({ text, seconds, icon }). Returns "show" (show it now), "queued" or "dropped" (the same text is showing or waits).
function ToastQueue.push(self, item: any, urgent: boolean?): string
	if urgent then
		self.showing = item -- the queue stays
		return "show"
	end
	if self.showing == nil then
		self.showing = item
		return "show"
	end
	if same(self.showing, item) then
		return "dropped"
	end
	for _, w in self.waiting do
		if same(w, item) then
			return "dropped"
		end
	end
	table.insert(self.waiting, item)
	while #self.waiting > Config.Toast.MaxWaiting do
		table.remove(self.waiting, 1) -- the oldest waiting toast drops
	end
	return "queued"
end

-- The showing toast ended. Returns the next one to show, or nil.
function ToastQueue.finish(self): any
	self.showing = table.remove(self.waiting, 1)
	return self.showing
end

-- Forget the showing toast and the waiting ones (a scene takes the screen).
function ToastQueue.clear(self)
	self.showing = nil
	table.clear(self.waiting)
end

return ToastQueue
