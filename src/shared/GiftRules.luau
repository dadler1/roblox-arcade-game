--!nonstrict
-- The daily gift's rules (card B1b, docs/cards/daily-gift.md). Pure, so Lune can
-- test it and fuzz the ceilings; GiftService wires it to matches, tickets and
-- the client.
--
-- A player's gift state (profile.gift):
--   step        the step of the last claim, 0 to Config.DailyGift.Steps (0: none yet)
--   claimedDay  the UTC day of the last claim
--   playedDay   the UTC day of the last counted finished match
--
-- Rules in short: one counted finished match in a UTC day makes that day's gift
-- ready (a mog does not count); one claim a day moves the card to the next stamp and
-- pays that stamp (Config.DailyGift.Rewards); after the last stamp the card starts
-- again. A missed day changes nothing: there is no streak, no reset and nothing
-- that expires. A ready gift that is not claimed by midnight is simply not ready
-- any more; the card stays where it was.

local Config = require(game.ReplicatedStorage.Shared.Config)
local QuestRules = require(game.ReplicatedStorage.Shared.QuestRules)

local GiftRules = {}

-- Days ---------------------------------------------------------------------------

-- The UTC day number of a Unix time (the same day as the quest board).
function GiftRules.dayOf(now: number): number
	return QuestRules.dayOf(now)
end

-- What stamp `step` pays.
function GiftRules.rewardFor(step: number): number
	return Config.DailyGift.Rewards[math.clamp(step, 1, Config.DailyGift.Steps)]
end

-- The step the next claim lands on.
local function nextStep(step: number): number
	return step % Config.DailyGift.Steps + 1
end

-- State -----------------------------------------------------------------------------

function GiftRules.new()
	return { step = 0, claimedDay = 0, playedDay = 0 }
end

local function whole(value: any, fallback: number): number
	if type(value) ~= "number" or value ~= value or value < 0 or value == math.huge then
		return fallback
	end
	return math.floor(value)
end

-- A clean copy of saved state: wrong types and junk numbers become 0, a step
-- past the calendar is the last step. Every field is always set.
function GiftRules.sanitize(saved: any)
	local g = GiftRules.new()
	if type(saved) ~= "table" then
		return g
	end
	g.step = math.min(whole(saved.step, 0), Config.DailyGift.Steps)
	g.claimedDay = whole(saved.claimedDay, 0)
	g.playedDay = whole(saved.playedDay, 0)
	return g
end

-- Brings the state to `day`. A day far in the future (a bad clock, a dev day shift)
-- is pulled back so a claim can't freeze for good: a claim day becomes today, a played
-- day becomes "no match" (a bad save must not make a gift ready). One day ahead is left
-- alone: two servers can disagree by a hop around UTC midnight, and pulling it
-- back there would let a player hop servers and claim twice.
function GiftRules.refresh(g: any, day: number)
	if g.claimedDay > day + 1 then
		g.claimedDay = day
	end
	if g.playedDay > day + 1 then
		g.playedDay = 0
	end
end

-- Progress -------------------------------------------------------------------------------

-- Whether an event makes the day's gift ready: only a finished match, with a counted
-- outcome and the minimum length (the quest board's test, QuestRules.counts, so the
-- two never disagree). A mog does not count.
--   { kind = "match", game, outcome, seconds? }
function GiftRules.counts(ev: any): boolean
	return type(ev) == "table" and ev.kind == "match" and QuestRules.counts(ev)
end

-- Records a counted event. Returns true when it made today's gift ready for the
-- first time (the claim button can light up).
function GiftRules.record(g: any, ev: any, day: number): boolean
	GiftRules.refresh(g, day)
	if not GiftRules.counts(ev) then
		return false
	end
	if g.playedDay == day then
		return false
	end
	g.playedDay = day
	return g.claimedDay < day
end

-- Whether today's gift can be claimed now.
function GiftRules.ready(g: any, day: number): boolean
	return g.playedDay == day and g.claimedDay < day
end

-- Claims today's gift. Returns the tickets to pay and the step reached, or nil
-- and why it was refused: "played" (no counted match today) or "claimed" (already
-- claimed today). A refusal changes nothing.
function GiftRules.claim(g: any, day: number): (number?, number?, string?)
	GiftRules.refresh(g, day)
	if g.claimedDay >= day then
		return nil, nil, "claimed"
	end
	if g.playedDay ~= day then
		return nil, nil, "played"
	end
	local step = nextStep(g.step)
	g.step = step
	g.claimedDay = day
	return GiftRules.rewardFor(step), step, nil
end

-- What the client shows --------------------------------------------------------------------

-- The gift as the panel draws it: `step` is the last claimed step, `next` the step
-- a claim would land on, `claimedToday` and `ready` the state of today, `seen` whether
-- the player has ever finished a counted match (the entry stays hidden until then;
-- GiftService also counts an unlocked quest board). There is no count of missed days.
function GiftRules.view(g: any, day: number)
	local G = Config.DailyGift
	local claimedToday = g.claimedDay == day
	local rewards = {}
	for step = 1, G.Steps do
		rewards[step] = GiftRules.rewardFor(step)
	end
	-- Stamps filled: the claimed steps; after a finished calendar the strip is empty again
	-- from the next day, so a new cycle starts without anything to dwell on.
	local filled = if g.step >= G.Steps and not claimedToday then 0 else g.step
	return {
		steps = G.Steps,
		rewards = rewards,
		filled = filled,
		seen = g.step > 0 or g.playedDay > 0,
		step = g.step,
		next = nextStep(g.step),
		claimedToday = claimedToday,
		ready = GiftRules.ready(g, day),
	}
end

return GiftRules
