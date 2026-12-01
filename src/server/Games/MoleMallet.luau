--!nonstrict
-- Mole Mallet (single player, R-0073). The client plays the round on its own screen with Shared.Sim.MoleMallet and reports each tap
-- as { t, hole }. At the end the server replays the accepted taps against the schedule of the match seed (which it issued) and pays for
-- the score it computes itself. A score, a combo or a boop sent by a client is never read: only a round time and a hole number.

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Sim = require(Shared.Sim.MoleMallet)
local SoloReplay = require(script.Parent.Parent.SoloReplay)

local C = Config.MoleMallet

local MoleMallet = SoloReplay.extend()

function MoleMallet.new(ctx: any)
	local self = SoloReplay.init(setmetatable({}, MoleMallet), ctx)
	self.seed = ctx.seed or 1 -- the server's own number for this match; the client builds the same schedule from it
	self.taps = {} :: { { number } } -- accepted { t, hole }, in time order
	return self
end

function MoleMallet:roundTime(): number
	return workspace:GetServerTimeNow() - self.startAt
end

MoleMallet.intro = C.IntroSeconds

function MoleMallet:plan()
	return { startAt = self.startAt }, C.IntroSeconds + C.RoundSeconds + 1.5
end

-- Accepts a batch of { t, hole } taps. Out-of-order, too-close, future, fractional-hole or malformed ones are dropped, and so is
-- everything past MaxTaps. A batch is read no further than MaxBatch entries, good or bad.
function MoleMallet:addTaps(list: any)
	if type(list) ~= "table" then
		return
	end
	local now = self:roundTime()
	local looked = 0
	for _, e in list do
		looked += 1
		if looked > C.MaxBatch or #self.taps >= C.MaxTaps then
			return
		end
		if type(e) == "table" and type(e[1]) == "number" and type(e[2]) == "number" then
			local t, hole = e[1], e[2]
			local last = self.taps[#self.taps]
			if
				t == t
				and t >= 0
				and t <= C.RoundSeconds
				and t <= now + C.TimeSlack
				and hole % 1 == 0
				and hole >= 1
				and hole <= C.Holes
				and (not last or t >= last[1] + C.MinTapGap)
			then
				table.insert(self.taps, { t, hole })
			end
		end
	end
end

function MoleMallet:accept(payload: any)
	if payload.taps then
		self:addTaps(payload.taps)
	end
end

function MoleMallet:result()
	local upTo = math.clamp(self:roundTime() + C.GraceSeconds, 0, C.RoundSeconds)
	local result = Sim.replay(self.taps, upTo, self.seed)
	result.idle = #self.taps == 0 -- nothing accepted: the round pays 0 and is not a finished match
	return result
end

return MoleMallet
