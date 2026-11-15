--!nonstrict
-- The script of a Timing Clash match as the client plays it (R-0043 P6), pure so Lune can test it. Like MogScript it takes a
-- server message (every time in it is server time) and returns the actions to run, each stamped with the server time it
-- belongs at. MogCutscene runs them; the overlay (ClashMeter) is driven by the messages themselves.
--
-- What a clash drops from the old read script: the pedestals, the lanterns, the pips over heads, the call-out bubbles, the
-- spinning suspense and the end pedestals. The meter replaces them. What it keeps: the intro (warp, close-ups, plaques, Skip),
-- the camera beats and the poses, the cannon and the winner moment. What it adds: the sweep drift (a still in Calm, nothing
-- in Off) and the presentation of worn cosmetics on the three fixed beats (ClashShowcase), never during the sweep.

local Config = require(game.ReplicatedStorage.Shared.Config)
local ClashShowcase = require(game.ReplicatedStorage.Shared.ClashShowcase)
local MogScript = require(game.ReplicatedStorage.Shared.MogScript)
local MogShots = require(game.ReplicatedStorage.Shared.MogShots)

local ClashScript = {}

-- Actions of the read script that a clash never plays (the pedestals' world).
local DROPPED = {
	status = true,
	statusHide = true,
	thinking = true,
	lanternsOff = true,
	spin = true,
	rise = true,
	sink = true,
	endRise = true,
	moveSigns = true,
	clearMoveSigns = true,
	clearSigns = true,
	sign = true,
	pip = true,
}

-- The winner's close-up orbit would sit behind the verdict ribbon and the aura strip and leave the other avatar out of frame: in a clash
-- everyone sees the two-shot at the end (the "other" role), with both avatars at the screen edges.
local function twoShotEnding(action: any): any
	if action.kind == "shot" and action.beat == "winner" then
		local copy = table.clone(action)
		copy.role = "other"
		return copy
	end
	return action
end

local function keep(action: any): boolean
	if DROPPED[action.kind] then
		return false
	end
	-- Skip belongs to the intro only: the result has Rematch and Done in its place.
	if (action.kind == "skipOpen" or action.kind == "skipClose") and (action.group == "ending" or action.group == "end") then
		return false
	end
	return true
end

local function add(out: { any }, action: { [string]: any })
	table.insert(out, action)
end

-- The shot the camera holds while the overlay waits and gets ready: the sweep's own first moments (the two-shot with both avatars at
-- the screen edges, clear of Leave, Report and the meter), so the drift that starts at the sweep begins from the pose already held.
-- The shot plays again from the sweep start; the director blends the 0.4 studs of drift it has made by then.
ClashScript.HoldBeat = MogShots.SweepBeat

-- Cosmetic presentation ---------------------------------------------------------------------------------------------------------

-- The effect entries worn gear plays on a beat. `worn[seat]` = { Hat = {id, rarity}?, Back = ..., Pet = ..., emotes = { Aura = {...}, ... }? }
-- (nil seats and slots play nothing). Returns a list of { seat, slot, entry } with the entry from ClashShowcase.effectFor. The
-- sweep (and any unlisted beat) is always empty.
function ClashScript.showcaseEntries(beat: string, worn: { [number]: any }?): { { seat: number, slot: string, entry: any } }
	local out = {}
	if worn == nil or ClashShowcase.Beats[beat] == nil then
		return out
	end
	for seat = 1, 2 do
		local look = worn[seat]
		if look then
			for _, kind in ClashShowcase.Kinds do
				local piece = look[kind]
				if piece and type(piece.rarity) == "string" then
					local entry = ClashShowcase.effectFor(kind, piece.rarity, beat, piece.id)
					if entry then
						table.insert(out, { seat = seat, slot = kind, entry = entry, piece = piece })
					end
				end
			end
		end
	end
	return out
end

-- A copy of `worn` where only `seat` (the winner of the round, or of the match) also plays its `piece` (an emote: { id, rarity }).
-- Nobody else's flourish plays, and a nil seat or piece changes nothing.
function ClashScript.withEmote(worn: { [number]: any }?, seat: number?, piece: any): { [number]: any }
	local out = {}
	for s = 1, 2 do
		out[s] = if worn and worn[s] then table.clone(worn[s]) else {}
	end
	if seat ~= nil and out[seat] ~= nil and piece ~= nil then
		out[seat].Emote = piece
	end
	return out
end

-- The `showcase` actions of a beat that starts at server time `at`: one per entry, at the entry's own start, none after the beat.
function ClashScript.showcasePlan(beat: string, at: number, worn: { [number]: any }?, group: string?): { any }
	local out = {}
	for _, item in ClashScript.showcaseEntries(beat, worn) do
		add(out, {
			at = at + item.entry.at,
			kind = "showcase",
			beat = beat,
			seat = item.seat,
			slot = item.slot,
			entry = item.entry,
			piece = item.piece,
			group = group,
		})
	end
	return out
end

-- Plans ---------------------------------------------------------------------------------------------------------------------------

-- The opening: the warp, the walk onto the marks, the intro shots, the plaques and the Skip window (the read script's, minus the
-- pedestals), then the waiting state of the overlay and the held two-shot until the first round opens. `msg` is `start`.
-- `lateSeat` is a seat whose gear is not known when the plan is made (the opponent's: it is read off their avatar when their close-up
-- plays): its entrances are `showcaseLate` actions that the client resolves on the day.
function ClashScript.startPlan(msg: any, worn: { [number]: any }?, lateSeat: number?): { set: string, actions: { any } }
	local plan = MogScript.startPlan(msg)
	local out = {}
	for _, a in plan.actions do
		-- the read script's first-read plan (pickSetup, pick) is replaced by the held two-shot below
		local firstRead = a.group == "pick1" and a.kind == "shot"
		if keep(a) and not firstRead and not (a.kind == "pose" and a.name == "ReadyIdle" and a.group == "pick1") then
			add(out, a)
		end
	end
	add(out, { at = msg.introEndsAt, kind = "clashPhase", phase = "waiting", group = "pick1" })
	add(out, { at = msg.introEndsAt, kind = "shot", beat = ClashScript.HoldBeat, group = "pick1" })
	add(out, { at = msg.introEndsAt, kind = "pose", name = "ReadyIdle", seat = "both", group = "pick1" })
	-- each close-up is that player's entrance (the short opening shows both at once): their worn gear plays on it
	for _, beat in msg.introBeats or {} do
		local seat = if beat.name == "introA" then 1 elseif beat.name == "introB" then 2 else nil
		if beat.name == "introA" or beat.name == "introB" or beat.name == "introShort" then
			for _, a in ClashScript.showcasePlan("entrance", beat.at, worn, "intro") do
				if seat == nil or a.seat == seat then
					add(out, a)
				end
			end
			if lateSeat ~= nil and (seat == nil or seat == lateSeat) then
				add(out, { at = beat.at, kind = "showcaseLate", beat = "entrance", seat = lateSeat, group = "intro" })
			end
		end
	end
	return { set = plan.set, actions = MogScript.sorted(out) }
end

-- A Skip in the intro (both players pressed it): the plan from the end of the intro, as the read script's but for a clash.
function ClashScript.skipIntroPlan(msg: any): { any }
	local out = {}
	add(out, { at = msg.introEndsAt, kind = "skipClose", group = "pick1" })
	add(out, { at = msg.introEndsAt, kind = "clearPlaques", group = "pick1" })
	add(out, { at = msg.introEndsAt, kind = "clashPhase", phase = "waiting", group = "pick1" })
	add(out, { at = msg.introEndsAt, kind = "shot", beat = ClashScript.HoldBeat, group = "pick1" })
	add(out, { at = msg.introEndsAt, kind = "pose", name = "ReadyIdle", seat = "both", group = "pick1" })
	return MogScript.sorted(out)
end

-- A `round` message: the held two-shot while the lamps light, then the sweep drift from the sweep start. Calm plays the still
-- (the director takes `calm = "auto"` from the shot) and Off plays nothing (MogCutscene skips camera actions in Off).
function ClashScript.roundPlan(msg: any): { any }
	local out = {}
	add(out, { at = msg.opensAt, kind = "shot", beat = ClashScript.HoldBeat, group = "round" })
	add(out, { at = msg.sweepAt, kind = "shot", beat = MogShots.SweepBeat, group = "round" })
	return MogScript.sorted(out)
end

-- A `roundResult` message: the reveal shot from `showAt` (the round-win flourish beat), the poses and, when the match is
-- decided, the cannon and the winner moment. `st` = { mySeat, names, worn }.
function ClashScript.resultPlan(msg: any, st: any): { any }
	local out = {}
	local ws = msg.winnerSeat
	add(out, { at = msg.showAt, kind = "shot", beat = "reveal", group = "read" })
	if ws then
		add(out, { at = msg.showAt, kind = "pose", name = "ReadWin", seat = ws, group = "read" })
		add(out, { at = msg.showAt, kind = "pose", name = "ReadShrug", seat = 3 - ws, group = "read" })
	else
		add(out, { at = msg.showAt, kind = "pose", name = "ReadShrug", seat = "both", group = "read" })
	end
	-- a Perfect stop (either player's) gets its world sign, and the winner's outfit sets the crowd's reaction (a wash has no winner)
	for seat = 1, 2 do
		if msg.perfect and msg.perfect[seat] == true then
			add(out, { at = msg.showAt, kind = "perfect", seat = seat, group = "read" })
		end
	end
	if ws then
		add(out, { at = msg.showAt, kind = "crowd", seat = ws, group = "read" })
	end
	for _, a in ClashScript.showcasePlan("roundResult", msg.showAt, ClashScript.withEmote(st.worn, ws, st.emotes and st.emotes.round), "read") do
		add(out, a)
	end
	if msg.matchOver then
		local winnerSeat = MogScript.matchWinnerSeat(msg.wins)
		for _, a in
			MogScript.endingPlan({ cannonAt = msg.cannonAt, winnerAt = msg.winnerAt, endsAt = msg.endsAt, winnerSeat = winnerSeat }, st.mySeat, st.names)
		do
			if keep(a) then
				add(out, twoShotEnding(a))
			end
		end
		for _, a in ClashScript.showcasePlan("finisher", msg.winnerAt, ClashScript.withEmote(st.worn, winnerSeat, st.emotes and st.emotes.finisher), "ending") do
			add(out, a)
		end
	end
	return MogScript.sorted(out)
end

-- The `over` message: when the result did not already plan the ending (the other player left), the cannon and the winner moment.
-- A clash never has the end pedestals: Rematch and Done are on the overlay.
function ClashScript.overPlan(msg: any, st: any): { any }
	local out = {}
	if not st.endingPlanned then
		for _, a in
			MogScript.endingPlan(
				{ cannonAt = msg.cannonAt, winnerAt = msg.winnerAt, endsAt = msg.endsAt, winnerSeat = msg.winnerSeat, forfeit = msg.forfeit },
				st.mySeat,
				st.names
			)
		do
			if keep(a) then
				add(out, twoShotEnding(a))
			end
		end
	end
	return MogScript.sorted(out)
end

-- Both pressed Skip in the winner moment: nothing to plan (the result has no Skip), kept so a stray message is harmless.
function ClashScript.skipWinnerPlan(): { any }
	return {}
end

-- What the camera does in each mode for a camera action (Off keeps the player's own camera; Calm and Full go through the director).
function ClashScript.playsShot(mode: string): boolean
	return mode ~= "Off"
end

-- The most a round's actions may be stamped after the round's close (a spec checks no showcase action lies in a sweep).
function ClashScript.sweepWindow(msg: any): (number, number)
	return msg.sweepAt, msg.sweepAt + Config.AuraClash.StopWindowSeconds
end

return ClashScript
