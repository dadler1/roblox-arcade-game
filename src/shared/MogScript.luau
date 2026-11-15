--!nonstrict
-- The shared parts of an aura battle's script as the client plays it (docs/mog-cutscene.md sections 1 and 3),
-- kept pure so Lune can test it. ClashScript builds the round plans on top of these; each function takes a MogState
-- message from the server (every time in it is server time) and returns the actions to run, each
-- stamped with the server time it belongs at:
--
--   { at, kind = "shot", beat, winnerSeat?, role? }   a camera beat (CameraDirector)
--   { at, kind = <anything else>, ... }               a world event (MogCutscene runs it)
--
-- An action with a `group` can be cancelled together (a Skip drops the intro's
-- actions and plans the next ones again).
--
-- It also holds the other small rules the cutscene needs: the preset callouts (only
-- MogMoves.Callouts and display names), which camera mode and which motion applies, and
-- which shot set a layout plays.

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

-- The line over the pad when the battle is decided.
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

-- The opening: the fade and the walk onto the marks, the intro shots and name plaques and the Skip window.
-- `msg` is the `start` message.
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
	return { set = MogScript.setFor(msg.layout, msg.intro, msg.rematch), actions = MogScript.sorted(out) }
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

return MogScript
