--!nonstrict
-- The shared base of the solo cabinets whose result the server decides by replaying what the client reports (Snake, Snack Drop,
-- Basket Toss, Run and Escape, Fizz Float). It owns the life cycle that all five repeated: the `alive` flag, a finish that runs
-- once, leave and destroy, the start message with its end-of-round backstop, and the rule that a forfeit or a "done" ends the run.
-- A game extends it and fills in the parts that differ. The module lives outside Games/ because that folder holds only games.
--
-- A game written on this base:
--   local Game = SoloReplay.extend()
--   function Game.new(ctx) local self = SoloReplay.init(setmetatable({}, Game), ctx) ... return self end
--   Game.intro = C.IntroSeconds          -- seconds from start to the first moment of play (startAt = server time + intro)
--   function Game:plan() return { startAt = self.startAt }, C.RoundSeconds + 1.5 end  -- what to send, and the backstop in seconds
--   function Game:accept(payload) ... end  -- read what the client reported (it must not trust it)
--   function Game:result() return { score = ... } end  -- the replayed result that ctx.finish gets
-- A game may replace any method (Snake has its own start and input).

local SoloReplay = {}
SoloReplay.__index = SoloReplay

-- A new game class that inherits every method of the base.
function SoloReplay.extend(): any
	local class = setmetatable({}, { __index = SoloReplay })
	class.__index = class
	return class
end

-- Sets the fields every solo game has. `self` is the new object (already given its class by setmetatable).
function SoloReplay.init(self: any, ctx: any): any
	self.ctx = ctx
	self.alive = true
	self.startAt = 0
	return self
end

-- Fixes startAt, sends the start message to the player and sets the backstop that ends a run the client never closes.
function SoloReplay:start()
	self.startAt = workspace:GetServerTimeNow() + (self.intro or 0)
	local message, backstop = self:plan()
	self.ctx.send(nil, message)
	if backstop then
		task.delay(backstop, function()
			self:finish()
		end)
	end
end

function SoloReplay:input(_index: number, payload: any)
	if not self.alive or type(payload) ~= "table" then
		return
	end
	self:accept(payload)
	if payload.forfeit == true or payload.done == true then
		self:finish()
	end
end

-- Runs once. The run is closed first, so a late message or a second call changes nothing.
function SoloReplay:finish()
	if not self.alive then
		return
	end
	self.alive = false
	self.ctx.finish(self:result())
end

function SoloReplay:leave(_index: number)
	self:finish()
end

function SoloReplay:destroy()
	self.alive = false
end

return SoloReplay
