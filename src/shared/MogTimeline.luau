--!nonstrict
-- When everything in a mog happens (docs/mog-cutscene.md sections 1 and 3).
-- Pure: it turns Config.MogCutscene lengths and events into scheduled times, with
-- no players, remotes or clock, so Lune can test it. MogService supplies the
-- times (it runs on os.clock and stamps outgoing messages with server time) and
-- the client plays each beat against the same server times.
--
-- Contents:
--  * intro(kind, options)        the opening beats and the window Skip works in
--  * window / earlyClose         the pick window, and closing it once both have picked
--  * afterResolve                reveal, clash, reaction and the next read, from the moment a read resolves
--  * afterMatch                  cannon, winner moment, end and the rematch window
--  * matchSeconds                a whole mog's length from a list of reads (the 50 s ceiling is checked with it)
--  * clashOpen / clashCloseAt / clashAfterResolve / clashMatchSeconds   the same for a Timing Clash round (Config.AuraClash)
--  * newSkipVote / newRematchVote  the two votes that need both players (a regular always votes yes)
--  * showMessage                 the public MogShow payload, which can never carry a pick before the reveal
--
-- Every function takes absolute times as plain numbers and returns absolute
-- times, so the same maths works on any clock.

local Config = require(game.ReplicatedStorage.Shared.Config)

local MogTimeline = {}

local function cs()
	return Config.MogCutscene
end

-- The intro -------------------------------------------------------------------------------

-- Does this layout move the contestants (a warp beat at the start and a way back at the end)?
function MogTimeline.warps(layout: string?): boolean
	return layout == "room" or layout == "pad"
end

-- Beats of the opening, relative to its start. `kind` is "full" (every beat),
-- "short" (one two-shot, after a player's first mog this session), "stage"
-- (the tournament walk-out and reverse opening) or "none". `options.layout` is
-- "room", "inPlace" or "stage" ("pad" is the old challenge-pad layout); only a room has a warp
-- (MogTimeline.warps). `options.warp = false` drops the warp (a rematch: nobody is moved again).
--
-- Returns { kind, beats = { { name, at, ends } }, seconds, warpSeconds,
-- skipFrom, skipUntil } where skipFrom and skipUntil bound the window in which a
-- Skip vote counts (nil for "none").
function MogTimeline.intro(kind: string, options: { layout: string?, warp: boolean? }?)
	local c = cs()
	local layout = options and options.layout or "room"
	local beats = {}
	local at = 0
	local function add(name: string, seconds: number)
		table.insert(beats, { name = name, at = at, ends = at + seconds })
		at += seconds
	end
	local warpSeconds = 0
	if kind == "stage" then
		add("warp", c.StageWalkSeconds) -- the walk-out
		warpSeconds = c.StageWalkSeconds
		add("establish", c.StageBackSeconds)
		add("introA", c.CloseUpSeconds)
		add("introB", c.CloseUpSeconds + c.StageVersusSeconds)
	elseif kind == "full" or kind == "short" then
		if MogTimeline.warps(layout) and not (options and options.warp == false) then
			add("warp", c.WarpSeconds)
			warpSeconds = c.WarpSeconds
		end
		if kind == "full" then
			add("establish", c.EstablishSeconds)
			add("introA", c.CloseUpSeconds)
			add("introB", c.CloseUpSeconds)
		else
			add("introShort", c.ShortIntroSeconds)
		end
	end
	local plan = { kind = kind, beats = beats, seconds = at, warpSeconds = warpSeconds }
	if at > 0 then
		plan.skipFrom = warpSeconds
		plan.skipUntil = at
	end
	return plan
end

-- Which kind of intro a mog gets. `layout` is "room" | "inPlace" | "stage"; `seenIntro`
-- is true when every real player in it has already watched the full intro this session.
-- A tournament match uses the stage opening only once its cutscene exists
-- (Config.MogCutscene.StageCutscene); until then it starts as it always did.
function MogTimeline.introKind(layout: string, seenIntro: boolean, rematch: boolean?): string
	if layout == "stage" then
		return if cs().StageCutscene then "stage" else "none"
	end
	if rematch or seenIntro then
		return "short"
	end
	return "full"
end

-- Reads -------------------------------------------------------------------------------------------

-- The pick window of a read that opens at `opensAt`: `closesAt` is where the ring
-- runs out, `resolveAt` is the latest it resolves (the network grace after that).
function MogTimeline.window(opensAt: number)
	local closes = opensAt + Config.Mog.PickSeconds
	return { opensAt = opensAt, closesAt = closes, resolveAt = closes + Config.Mog.PickGraceSeconds }
end

-- When a read closes once both players have picked at `bothPickedAt`: a moment
-- after, never later than the window, never before the second pick.
function MogTimeline.earlyClose(window: any, bothPickedAt: number): number
	local at = math.max(bothPickedAt, window.opensAt) + cs().EarlyCloseSeconds
	return math.min(window.closesAt, math.max(at, bothPickedAt))
end

-- Reasons that earn the clash beat (both players played the same move).
local function hasClash(reason: string): boolean
	return reason == "signature" or reason == "flourish"
end

-- Everything after a read resolves at `resolveAt`. `reason` is the read's
-- reason ("cycle" | "signature" | "flourish" | "forfeit" | "wash"). Returns:
--   suspenseAt (= resolveAt + RevealLeadSeconds: the server cannot send the plan before the read resolves, so
--   the first beat is planned a little after, which lets it start on time on every client), showAt (moves play),
--   keyAt (key pose, the punch-in),
--   clashAt (nil when there is no clash beat), reactionAt, reactionEndsAt, and
--   nextOpensAt (the next read opens, or nil if `matchOver`).
function MogTimeline.afterResolve(resolveAt: number, reason: string, matchOver: boolean?)
	local c = cs()
	local suspenseAt = resolveAt + c.RevealLeadSeconds
	local showAt = suspenseAt + c.SuspenseSeconds
	local revealEnds = showAt + c.RevealBeatSeconds
	local clashAt = nil
	local reactionAt = revealEnds
	if hasClash(reason) then
		clashAt = revealEnds
		reactionAt = revealEnds + c.ClashSeconds
	end
	local reactionEnds = reactionAt + c.ReactionSeconds
	return {
		suspenseAt = suspenseAt,
		showAt = showAt,
		keyAt = showAt + Config.Mog.KeyPoseSeconds,
		clashAt = clashAt,
		reactionAt = reactionAt,
		reactionEndsAt = reactionEnds,
		nextOpensAt = if matchOver then nil else reactionEnds + c.BackToPickSeconds,
	}
end

-- Timing Clash rounds (R-0043, behind Config.AuraClash.Enabled) --------------------------------------------------------

-- A round the server opens at `openedAt` (its own clock): the sweep starts GetReadySeconds later and the stop window runs
-- StopWindowSeconds from there. Every time is the server's; a client only draws them.
function MogTimeline.clashOpen(openedAt: number)
	local c = Config.AuraClash
	local sweepAt = openedAt + c.GetReadySeconds
	return { opensAt = openedAt, sweepAt = sweepAt, closesAt = sweepAt + c.StopWindowSeconds }
end

-- When a round closes: EarlyCloseSeconds after the second stop (never later than the window), or, when someone has not
-- stopped, the window close plus MaxCompensationSeconds, so a stop sent in time that arrives a little after the close
-- still counts (the server judges a stop at its receive time minus the latency compensation). `bothStoppedAt` is the
-- server time the second stop landed, nil while someone is still to stop.
function MogTimeline.clashCloseAt(sweepAt: number, bothStoppedAt: number?): number
	local c = Config.AuraClash
	local window = sweepAt + c.StopWindowSeconds
	if bothStoppedAt ~= nil then
		return math.min(window, math.max(bothStoppedAt + c.EarlyCloseSeconds, sweepAt))
	end
	return window + c.MaxCompensationSeconds
end

-- Everything after a round closes at `resolveAt`: the reveal (both markers, the closer glows, the round flourish) is planned
-- RevealLeadSeconds later so every client has the plan before the beat is due, runs RevealSeconds, and the next round
-- opens BackToReadySeconds after it. A match that is over has no next round: the end starts when the reveal ends.
function MogTimeline.clashAfterResolve(resolveAt: number, matchOver: boolean?)
	local showAt = resolveAt + cs().RevealLeadSeconds
	local revealEndsAt = showAt + Config.AuraClash.RevealSeconds
	return {
		showAt = showAt,
		revealEndsAt = revealEndsAt,
		nextOpensAt = if matchOver then nil else revealEndsAt + Config.AuraClash.BackToReadySeconds,
	}
end

-- A whole clash from the first beat to the end of the winner moment (the rematch window comes after). `rounds` is a list
-- of { bothStoppedAfter } in order: the seconds after the sweep start by which both had stopped (nil: someone never did,
-- so the window ran out). The last round ends the match. `options` is as for `matchSeconds`.
-- Returns { seconds, introSeconds, rounds = { { sweepAt, closesAt, showAt, revealEndsAt, nextOpensAt } }, ending }.
function MogTimeline.clashMatchSeconds(rounds: { any }, options: any?)
	local opt = options or {}
	local intro = MogTimeline.intro(opt.intro or "full", { layout = opt.layout, warp = opt.warp })
	local opens = intro.seconds + cs().PickSetupSeconds
	if intro.kind == "none" then
		opens = cs().FirstReadDelaySeconds
	end
	local plans = {}
	local lastEnd = opens
	for i, round in rounds do
		local open = MogTimeline.clashOpen(opens)
		local stoppedAt = if round.bothStoppedAfter ~= nil then open.sweepAt + round.bothStoppedAfter else nil
		local closesAt = MogTimeline.clashCloseAt(open.sweepAt, stoppedAt)
		local plan = MogTimeline.clashAfterResolve(closesAt, i == #rounds)
		table.insert(
			plans,
			{ sweepAt = open.sweepAt, closesAt = closesAt, showAt = plan.showAt, revealEndsAt = plan.revealEndsAt, nextOpensAt = plan.nextOpensAt }
		)
		lastEnd = plan.revealEndsAt
		opens = plan.nextOpensAt or opens
	end
	local ending = MogTimeline.afterMatch(lastEnd, opt.how or { winner = true })
	return { seconds = ending.endsAt, introSeconds = intro.seconds, rounds = plans, ending = ending }
end

-- After the match -----------------------------------------------------------------------------------

-- The end of a mog, starting at `startAt` (the end of the last reaction, or the
-- moment someone left). `how` = { winner = bool (a result with a loser), drawn,
-- forfeit, tournament, rematch = bool (a rematch may be offered) }.
-- Returns cannonAt (nil without a loser or after a forfeit), winnerAt, endsAt and
-- rematchUntil (nil when no rematch is offered).
function MogTimeline.afterMatch(startAt: number, how: any)
	local c = cs()
	if how.forfeit then
		return { winnerAt = startAt, endsAt = startAt + c.ForfeitEndSeconds }
	end
	local cannonAt = nil
	local winnerAt = startAt
	if how.winner and not how.drawn then
		cannonAt = startAt
		winnerAt = startAt + c.CannonSeconds
	end
	local winnerSeconds = if how.tournament then c.StageWinnerSeconds else c.WinnerSeconds
	local endsAt = winnerAt + winnerSeconds
	local rematchUntil = nil
	if how.rematch and not how.tournament then
		rematchUntil = endsAt + c.RematchSeconds
	end
	return { cannonAt = cannonAt, winnerAt = winnerAt, endsAt = endsAt, rematchUntil = rematchUntil }
end

-- A whole mog -------------------------------------------------------------------------------------------

-- The length of a mog from the first beat to the end of the winner moment (the
-- rematch window comes after). `reads` is a list of { reason, bothPickedAfter }
-- in order: `bothPickedAfter` is the seconds into the window by which both had
-- picked (nil: someone never did, so the window runs out). The last read ends the
-- mog. `options` = { intro = "full" | "short" | "stage" | "none", layout,
-- warp, how = <afterMatch's `how`> }.
-- Returns { seconds, introSeconds, reads = { <afterResolve> }, ending = <afterMatch> }.
function MogTimeline.matchSeconds(reads: { any }, options: any?)
	local opt = options or {}
	local intro = MogTimeline.intro(opt.intro or "full", { layout = opt.layout, warp = opt.warp })
	local opens = intro.seconds + cs().PickSetupSeconds
	if intro.kind == "none" then
		opens = cs().FirstReadDelaySeconds
	end
	local plans = {}
	local lastEnd = opens
	for i, read in reads do
		local window = MogTimeline.window(opens)
		local resolveAt
		if read.bothPickedAfter ~= nil then
			resolveAt = MogTimeline.earlyClose(window, opens + read.bothPickedAfter)
		else
			resolveAt = window.resolveAt
		end
		local plan = MogTimeline.afterResolve(resolveAt, read.reason, i == #reads)
		table.insert(plans, plan)
		lastEnd = plan.reactionEndsAt
		opens = plan.nextOpensAt or opens
	end
	local ending = MogTimeline.afterMatch(lastEnd, opt.how or { winner = true })
	return { seconds = ending.endsAt, introSeconds = intro.seconds, reads = plans, ending = ending }
end

-- Votes ---------------------------------------------------------------------------------------------------------

local SkipVote = {}
SkipVote.__index = SkipVote

-- A Skip vote for two ids. `auto` marks ids that count as pressed (a regular, the
-- practice bot). The window is opened per phase ("intro" or "winner"); a press
-- outside it is ignored, so a late or early press can't skip anything.
function MogTimeline.newSkipVote(ids: { number }, auto: { [number]: boolean }?)
	local vote = setmetatable({ ids = ids, auto = auto or {}, pressed = {}, phase = nil, fromAt = 0, untilAt = 0 }, SkipVote)
	return vote
end

function SkipVote:open(phase: string, fromAt: number, untilAt: number)
	self.phase, self.fromAt, self.untilAt = phase, fromAt, untilAt
	self.pressed = {}
end

function SkipVote:close()
	self.phase = nil
	self.pressed = {}
end

function SkipVote:isOpen(now: number): boolean
	return self.phase ~= nil and now >= self.fromAt and now < self.untilAt
end

function SkipVote:has(id: number): boolean
	return self.auto[id] == true or self.pressed[id] == true
end

-- Records a press. Returns accepted (the press counted) and complete (every id has now pressed).
function SkipVote:press(id: number, now: number): (boolean, boolean)
	if not table.find(self.ids, id) or not self:isOpen(now) then
		return false, false
	end
	self.pressed[id] = true
	local complete = true
	for _, other in self.ids do
		if not self:has(other) then
			complete = false
		end
	end
	return true, complete
end

local RematchVote = {}
RematchVote.__index = RematchVote

-- A rematch needs both players to say yes inside the window. `auto` ids always vote yes.
function MogTimeline.newRematchVote(ids: { number }, auto: { [number]: boolean }?)
	return setmetatable({ ids = ids, auto = auto or {}, votes = {}, untilAt = 0, isOpen = false, result = nil }, RematchVote)
end

function RematchVote:open(untilAt: number)
	self.untilAt = untilAt
	self.isOpen = true
	self.votes = {}
	self.result = nil
end

-- A vote. Returns "pending" (waiting for the other), "start" (both said yes),
-- "declined" (anyone said no) or "closed" (no window, or it ran out). A vote may
-- be changed until the other answers; a no ends it.
function RematchVote:cast(id: number, yes: boolean, now: number): string
	if self.result then
		return self.result
	end
	if not self.isOpen or now >= self.untilAt or not table.find(self.ids, id) then
		return "closed"
	end
	self.votes[id] = yes
	if not yes then
		self.result = "declined"
		self.isOpen = false
		return "declined"
	end
	for _, other in self.ids do
		if not (self.auto[other] or self.votes[other] == true) then
			return "pending"
		end
	end
	self.result = "start"
	self.isOpen = false
	return "start"
end

-- Call as time passes: "timeout" once the window has run out without a result.
function RematchVote:expire(now: number): string?
	if self.isOpen and now >= self.untilAt then
		self.isOpen = false
		self.result = "timeout"
		return "timeout"
	end
	return self.result
end

-- What a regular does before a vote: it always presses Skip and votes yes. Automatic
-- ids are the NPC ids (below zero); the caller builds the `auto` table.
function MogTimeline.autoIds(ids: { number }): { [number]: boolean }
	local out = {}
	for _, id in ids do
		if id < 0 then
			out[id] = true
		end
	end
	return out
end

-- The public MogShow payload -------------------------------------------------------------------------------------

-- The only fields a MogShow message may carry for each stage. Nothing here names a pick.
MogTimeline.ShowFields = {
	start = { "stage", "matchId", "layout", "marks", "names", "readsToWin", "now" },
	read = { "stage", "matchId", "layout", "marks", "names", "read", "wins", "ready", "opensAt", "closesAt", "now" },
	reveal = { "stage", "matchId", "layout", "marks", "names", "read", "wins", "moves", "reason", "effect", "winnerSeat", "showAt", "nextAt", "now" },
	over = { "stage", "matchId", "layout", "marks", "names", "winnerSeat", "drawn", "cannonAt", "winnerAt", "endsAt", "now" },
	closed = { "stage", "matchId", "now" },
	-- Timing Clash (Config.AuraClash.Enabled): a round opening carries the sweep schedule and the score, never a stop, a lock
	-- or a time; a round result (built only from `showAt` on, like a reveal) carries both stops, revealed together.
	round = { "stage", "matchId", "layout", "marks", "names", "round", "wins", "halfPeriod", "sweepAt", "closesAt", "now" },
	roundResult = {
		"stage",
		"matchId",
		"layout",
		"marks",
		"names",
		"round",
		"wins",
		"halfPeriod",
		"winnerSeat",
		"offs",
		"positions",
		"missed",
		"perfect",
		"showAt",
		"nextAt",
		"now",
	},
}

-- Builds the broadcast for spectators. `stage` is "start" | "read" | "reveal" | "over" |
-- "closed"; `facts` may carry anything the server knows (including picks); only the fields
-- listed in ShowFields come through, and the moves and the read's reason reach a
-- spectator only from `showAt` on: a "reveal" built earlier returns nil, so nothing sends it.
function MogTimeline.showMessage(stage: string, facts: any, now: number): { [string]: any }?
	local allowed = MogTimeline.ShowFields[stage]
	if not allowed then
		return nil
	end
	if (stage == "reveal" or stage == "roundResult") and (type(facts.showAt) ~= "number" or now < facts.showAt) then
		return nil
	end
	local out = {}
	for _, key in allowed do
		if key == "stage" then
			out.stage = stage
		elseif key == "now" then
			out.now = now
		else
			out[key] = facts[key]
		end
	end
	return out
end

-- True if a spectator at `distance` studs from the pair should get the broadcast.
function MogTimeline.inRange(distance: number): boolean
	return distance <= cs().SpectatorRange
end

return MogTimeline
