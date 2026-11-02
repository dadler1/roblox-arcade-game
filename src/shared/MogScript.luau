--!nonstrict
-- The script of a mog as the client plays it (docs/mog-cutscene.md sections 1 and 3),
-- kept pure so Lune can test it. Each function takes a MogState message from the
-- server (every time in it is server time) and returns the actions to run, each
-- stamped with the server time it belongs at:
--
--   { at, kind = "shot", beat, winnerSeat?, role? }   a camera beat (CameraDirector)
--   { at, kind = <anything else>, ... }               a world event (MogCutscene runs it)
--
-- An action with a `group` can be cancelled together (a Skip drops the intro's
-- actions and plans the next ones again).
--
-- It also holds the other small rules the cutscene needs: the preset callouts (only
-- MogMoves.Callouts, move names and display names), which camera mode and which motion
-- applies, and which shot set a layout plays. (The pedestals, the pick state and the
-- vote on the end pedestals are in MogPedestals.)

local Config = require(game.ReplicatedStorage.Shared.Config)
local MogMoves = require(game.ReplicatedStorage.Shared.MogMoves)

local MogScript = {}

local function cs()
	return Config.MogCutscene
end

-- Comfort -----------------------------------------------------------------------------------

local function validMode(mode: any): boolean
	return mode == "Full" or mode == "Calm" or mode == "Off"
end

-- The camera mode in force: the player's choice, else Calm when Reduced Motion is on, else the default.
function MogScript.resolveMode(chosen: string?, reducedMotion: boolean, default: string?): string
	if validMode(chosen) then
		return chosen :: string
	end
	if reducedMotion then
		return "Calm"
	end
	return if validMode(default) then default :: string else "Full"
end

-- What a mode switches on. `shots`: the director frames the cutscene (Off keeps the player's camera);
-- `moving`: camera moves, punch-ins and orbits (Full only); `shake`: Full only; `tweens`: pedestals rise,
-- signs pop and fades dissolve (off in Calm and whenever Reduced Motion is on).
function MogScript.comfort(mode: string, reducedMotion: boolean): { shots: boolean, moving: boolean, shake: boolean, tweens: boolean }
	return {
		shots = mode ~= "Off",
		moving = mode == "Full",
		shake = mode == "Full",
		tweens = mode ~= "Calm" and not reducedMotion,
	}
end

-- Which shot set a layout plays. A rematch has no warp, so it is always the short opening.
function MogScript.setFor(layout: string, intro: string?, rematch: boolean?): string
	if layout == "inPlace" then
		return "singles"
	elseif layout == "stage" then
		return "stage"
	end
	return if intro == "short" or rematch then "casualShort" else "casual"
end

-- "winner" for the client that gets the winner's orbit, else "other" (the loser, or either one in a draw).
function MogScript.roleFor(mySeat: number, winnerSeat: number?): string
	return if winnerSeat ~= nil and winnerSeat == mySeat then "winner" else "other"
end

-- Who took the mog, from the score at the end: the higher count, nil when level (a draw).
function MogScript.matchWinnerSeat(wins: { number }): number?
	if wins[1] > wins[2] then
		return 1
	elseif wins[2] > wins[1] then
		return 2
	end
	return nil
end

-- Names and callouts -----------------------------------------------------------------------------

-- A display name cut to `max` characters for a sign.
function MogScript.shortName(name: string, max: number?): string
	local limit = max or cs().NameMax
	local length = utf8.len(name)
	if length == nil then
		return string.sub(name, 1, limit)
	end
	if length <= limit then
		return name
	end
	return string.sub(name, 1, (utf8.offset(name, limit + 1) or (#name + 1)) - 1)
end

local C = MogMoves.Callouts

-- The move sign over each head at the reveal: the move's name, or "No move" for a pick that never came.
function MogScript.moveSigns(msg: any): { { seat: number, text: string } }
	local out = {}
	for seat = 1, 2 do
		local move = msg.moves and msg.moves[seat]
		local text = if MogMoves.isMove(move) then C.Reveal:format(MogMoves.Moves[move].name) else C.NoMove
		out[seat] = { seat = seat, text = text }
	end
	return out
end

-- The one line that says why the read went the way it did, with where and when it shows:
-- "key" (the punch-in), "clash" (the clash beat) or "reaction". Nil for a forfeit.
function MogScript.effectSign(msg: any): { text: string, seat: any, when: string }?
	local reason = msg.reason
	if reason == "cycle" and msg.winnerSeat then
		return { text = C.Beats, seat = msg.winnerSeat, when = "key" }
	elseif reason == "signature" and msg.winnerSeat then
		return { text = C.Signature, seat = msg.winnerSeat, when = "clash" }
	elseif reason == "flourish" then
		return { text = C.Clash, seat = "pair", when = "clash" }
	elseif reason == "wash" then
		return { text = C.Wash, seat = "pair", when = "reaction" }
	end
	return nil
end

-- "<name> takes the read", over the read's winner; nil for a wash.
function MogScript.wonSign(msg: any, names: { string }): { seat: number, text: string }?
	if msg.winnerSeat == nil then
		return nil
	end
	return { seat = msg.winnerSeat, text = C.ReadWon:format(MogScript.shortName(names[msg.winnerSeat])) }
end

-- The line over the pad when the mog is decided.
function MogScript.matchSign(winnerSeat: number?, names: { string }): string
	if winnerSeat == nil then
		return C.MatchDrawn
	end
	return C.MatchWon:format(MogScript.shortName(names[winnerSeat]))
end

-- Plans ----------------------------------------------------------------------------------------------------------

local function add(out: { any }, action: { [string]: any })
	table.insert(out, action)
end

-- Orders actions by time, keeping the order they were written in for equal times.
function MogScript.sorted(actions: { any }): { any }
	local indexed = {}
	for i, a in actions do
		indexed[i] = { a = a, i = i }
	end
	table.sort(indexed, function(x, y)
		if x.a.at ~= y.a.at then
			return x.a.at < y.a.at
		end
		return x.i < y.i
	end)
	local out = {}
	for i, e in indexed do
		out[i] = e.a
	end
	return out
end

-- From the end of the intro: the over-the-shoulder shot, the lanterns and pips, the pedestals rising and the
-- first pick shot. Written separately so a Skip can plan it again for an earlier time.
function MogScript.firstReadPlan(introEndsAt: number, firstReadAt: number): { any }
	local out = {}
	add(out, { at = introEndsAt, kind = "shot", beat = "pickSetup", group = "pick1" })
	add(out, { at = introEndsAt, kind = "status", group = "pick1" })
	add(out, { at = introEndsAt, kind = "pose", name = "ReadyIdle", seat = "both", group = "pick1" })
	add(out, { at = introEndsAt, kind = "rise", group = "pick1" })
	add(out, { at = firstReadAt, kind = "shot", beat = "pick", group = "pick1" })
	add(out, { at = firstReadAt, kind = "thinking", group = "pick1" })
	return out
end

-- The opening: the fade and the walk onto the marks, the intro shots and name plaques, the Skip window,
-- then the first read. `msg` is the `start` message.
function MogScript.startPlan(msg: any): { set: string, actions: { any } }
	local c = cs()
	local out = {}
	local warp = msg.warpAt ~= nil
	if warp then
		add(out, { at = msg.startedAt, kind = "fadeOut", seconds = c.WarpFadeSeconds, group = "intro" })
		add(out, { at = msg.warpAt, kind = "fadeIn", seconds = c.WarpFadeSeconds, group = "intro" })
		add(out, { at = msg.warpAt + c.WalkOnDelaySeconds, kind = "walkOn", group = "intro" })
	end
	local idled = false
	for _, beat in msg.introBeats or {} do
		local at = if beat.name == "warp" and warp then msg.warpAt else beat.at
		add(out, { at = at, kind = "shot", beat = beat.name, group = "intro" })
		local seconds = beat.ends - beat.at
		if beat.name == "introA" then
			add(out, { at = at, kind = "plaque", seat = 1, seconds = seconds, group = "intro" })
			add(out, { at = at, kind = "pose", name = "IntroPose", seat = 1, group = "intro" })
		elseif beat.name == "introB" then
			add(out, { at = at, kind = "plaque", seat = 2, seconds = seconds, group = "intro" })
			add(out, { at = at, kind = "pose", name = "IntroPose", seat = 2, group = "intro" })
		elseif beat.name == "introShort" then
			add(out, { at = at, kind = "plaque", seat = 1, seconds = seconds, group = "intro" })
			add(out, { at = at, kind = "plaque", seat = 2, seconds = seconds, group = "intro" })
			add(out, { at = at, kind = "pose", name = "IntroWave", seat = "both", group = "intro" })
		end
		if beat.name ~= "warp" and not idled then
			idled = true
			add(out, { at = at, kind = "pose", name = "ReadyIdle", seat = "both", group = "intro" })
		end
	end
	if msg.skipFrom then
		add(out, { at = msg.skipFrom, kind = "skipOpen", untilAt = msg.introEndsAt, group = "intro" })
		add(out, { at = msg.introEndsAt, kind = "skipClose", group = "intro" })
	end
	for _, a in MogScript.firstReadPlan(msg.introEndsAt, msg.firstReadAt) do
		add(out, a)
	end
	return { set = MogScript.setFor(msg.layout, msg.intro, msg.rematch), actions = MogScript.sorted(out) }
end

-- Both pressed Skip in the intro: the plans for the intro and the first read are replaced.
function MogScript.skipIntroPlan(msg: any): { any }
	local out = {}
	add(out, { at = msg.introEndsAt, kind = "skipClose", group = "pick1" })
	add(out, { at = msg.introEndsAt, kind = "clearPlaques", group = "pick1" })
	for _, a in MogScript.firstReadPlan(msg.introEndsAt, msg.firstReadAt) do
		add(out, a)
	end
	return MogScript.sorted(out)
end

-- The cannon, the winner moment and the Skip window. `info` = { cannonAt?, winnerAt, endsAt, winnerSeat?, drawn }.
function MogScript.endingPlan(info: any, mySeat: number, names: { string }): { any }
	local out = {}
	if info.cannonAt and info.winnerSeat then
		add(out, { at = info.cannonAt, kind = "shot", beat = "cannon", winnerSeat = info.winnerSeat, group = "ending" })
		add(out, { at = info.cannonAt, kind = "statusHide", group = "ending" })
		add(out, { at = info.cannonAt, kind = "clearSigns", group = "ending" })
	end
	local role = MogScript.roleFor(mySeat, info.winnerSeat)
	add(out, { at = info.winnerAt, kind = "shot", beat = "winner", winnerSeat = info.winnerSeat, role = role, group = "ending" })
	add(out, { at = info.winnerAt, kind = "statusHide", group = "ending" })
	add(out, { at = info.winnerAt, kind = "sign", seat = "pair", text = MogScript.matchSign(info.winnerSeat, names), tone = "good", group = "ending" })
	if info.winnerSeat then
		add(out, { at = info.winnerAt, kind = "pose", name = "Victory", seat = info.winnerSeat, group = "ending" })
		add(out, { at = info.winnerAt, kind = "pose", name = "Consolation", seat = 3 - info.winnerSeat, group = "ending" })
	else
		add(out, { at = info.winnerAt, kind = "pose", name = "Consolation", seat = "both", group = "ending" })
	end
	if not info.forfeit and info.endsAt > info.winnerAt then
		add(out, { at = info.winnerAt, kind = "skipOpen", untilAt = info.endsAt, group = "ending" })
		add(out, { at = info.endsAt, kind = "skipClose", group = "ending" })
	end
	return out
end

-- The end pedestals: from the end of the winner moment until the rematch window runs out.
function MogScript.rematchPlan(endsAt: number, untilAt: number): { any }
	local out = {}
	add(out, { at = endsAt, kind = "shot", beat = "end", group = "end" })
	add(out, { at = endsAt, kind = "clearSigns", group = "end" })
	add(out, { at = endsAt, kind = "sign", seat = "pair", text = C.Consolation, tone = "good", persistent = true, group = "end" })
	add(out, { at = endsAt, kind = "endRise", opensAt = endsAt, closesAt = untilAt, group = "end" })
	return out
end

-- Everything one read resolving sets going: suspense, reveal, the signs, the clash, the reaction, and then either
-- the next read or the end of the mog. `msg` is the `reveal` message; `st` = { mySeat, names }.
function MogScript.revealPlan(msg: any, st: any): { any }
	local c = cs()
	local out = {}
	local ws = msg.winnerSeat
	local suspenseAt = msg.showAt - c.SuspenseSeconds
	add(out, { at = suspenseAt, kind = "shot", beat = "suspense", group = "read" })
	add(out, { at = suspenseAt, kind = "sink", group = "read" })
	add(out, { at = suspenseAt, kind = "spin", seconds = c.SuspenseSeconds, group = "read" })
	add(out, { at = msg.showAt, kind = "shot", beat = "reveal", group = "read" })
	add(out, { at = msg.showAt, kind = "moveSigns", signs = MogScript.moveSigns(msg), group = "read" })
	add(out, { at = msg.showAt, kind = "lanternsOff", group = "read" })
	local effect = MogScript.effectSign(msg)
	if effect then
		local at = if effect.when == "key" then msg.keyAt elseif effect.when == "clash" then msg.clashAt or msg.keyAt else msg.reactionAt
		add(
			out,
			{ at = at, kind = "sign", seat = effect.seat, text = effect.text, tone = if effect.when == "reaction" then "info" else "star", group = "read" }
		)
	end
	if msg.clashAt then
		add(out, { at = msg.clashAt, kind = "shot", beat = "clash", group = "read" })
		add(out, { at = msg.clashAt, kind = "pose", name = "ClashBounce", seat = "both", group = "read" })
	end
	add(out, { at = msg.reactionAt, kind = "shot", beat = if ws then "reaction" else "reactionWash", winnerSeat = ws, group = "read" })
	add(out, { at = msg.reactionAt, kind = "clearMoveSigns", group = "read" })
	local won = MogScript.wonSign(msg, st.names)
	if won then
		add(out, { at = msg.reactionAt, kind = "sign", seat = won.seat, text = won.text, tone = "good", group = "read" })
		add(out, { at = msg.reactionAt, kind = "pip", seat = ws, wins = msg.wins[ws], group = "read" })
		add(out, { at = msg.reactionAt, kind = "pose", name = "ReadWin", seat = ws, group = "read" })
		add(out, { at = msg.reactionAt, kind = "pose", name = "ReadShrug", seat = 3 - ws, group = "read" })
	else
		add(out, { at = msg.reactionAt, kind = "pose", name = "ReadShrug", seat = "both", group = "read" })
	end
	if msg.matchOver then
		add(out, { at = msg.reactionEndsAt, kind = "clearSigns", group = "read" })
		local winnerSeat = MogScript.matchWinnerSeat(msg.wins)
		for _, a in
			MogScript.endingPlan({ cannonAt = msg.cannonAt, winnerAt = msg.winnerAt, endsAt = msg.endsAt, winnerSeat = winnerSeat }, st.mySeat, st.names)
		do
			add(out, a)
		end
	elseif msg.nextAt then
		add(out, { at = msg.reactionEndsAt, kind = "shot", beat = "reset", group = "read" })
		add(out, { at = msg.reactionEndsAt, kind = "clearSigns", group = "read" })
		add(out, { at = msg.nextAt - c.PickSetupSeconds, kind = "rise", group = "read" })
		add(out, { at = msg.nextAt, kind = "shot", beat = "pick", group = "read" })
		add(out, { at = msg.nextAt, kind = "thinking", group = "read" })
	end
	return MogScript.sorted(out)
end

-- The `over` message: the cannon and winner moment if the reveal didn't already plan them (a forfeit), and the
-- end pedestals when a rematch is offered. `st.endingPlanned` says the reveal planned the ending.
function MogScript.overPlan(msg: any, st: any): { any }
	local out = {}
	if not st.endingPlanned then
		for _, a in
			MogScript.endingPlan(
				{ cannonAt = msg.cannonAt, winnerAt = msg.winnerAt, endsAt = msg.endsAt, winnerSeat = msg.winnerSeat, forfeit = msg.forfeit },
				st.mySeat,
				st.names
			)
		do
			add(out, a)
		end
		add(out, { at = msg.winnerAt, kind = "sink", group = "ending" })
	end
	if msg.canRematch and msg.rematch and msg.rematch.open then
		for _, a in MogScript.rematchPlan(msg.endsAt, msg.rematch.untilAt) do
			add(out, a)
		end
	end
	return MogScript.sorted(out)
end

-- Both pressed Skip in the winner moment: the end comes sooner.
function MogScript.skipWinnerPlan(msg: any, canRematch: boolean): { any }
	local out = {}
	add(out, { at = msg.endsAt, kind = "skipClose", group = "end" })
	if canRematch and msg.rematchUntil then
		for _, a in MogScript.rematchPlan(msg.endsAt, msg.rematchUntil) do
			add(out, a)
		end
	end
	return MogScript.sorted(out)
end

return MogScript
