--!nonstrict
-- Pure rules for the cabinet high-score boards: what counts as a personal
-- best, the server's best-of-today list, the write throttle and the number
-- format. No data stores and no players, so Lune can test it. BoardService
-- (server) and Boards (client) use it.

local BestScores = {}

export type Entry = { userId: number, name: string, score: number }
export type Today = { day: number, games: { [string]: { Entry } } }

local SECONDS_PER_DAY = 24 * 60 * 60

-- A score is a personal best when it is positive and beats the saved one (or
-- there is none yet).
function BestScores.isPersonalBest(previous: any, score: number): boolean
	return score > 0 and (type(previous) ~= "number" or score > previous)
end

-- The UTC day number; the server's "today" board resets when it changes.
function BestScores.dayOf(now: number): number
	return math.floor(now / SECONDS_PER_DAY)
end

function BestScores.newToday(now: number): Today
	return { day = BestScores.dayOf(now), games = {} }
end

local function byScore(a: Entry, b: Entry): boolean
	if a.score ~= b.score then
		return a.score > b.score
	end
	return a.userId < b.userId
end

-- Clears the board when the UTC day has changed since it was last touched.
-- Returns true when it did. Call it before reading the board, not only when
-- a score arrives, so a quiet server doesn't keep showing yesterday.
function BestScores.rollover(state: Today, now: number): boolean
	local day = BestScores.dayOf(now)
	if day == state.day then
		return false
	end
	state.day = day
	state.games = {}
	return true
end

-- A clean copy of a saved `bests` table: string keys with finite positive
-- numbers only. A corrupt value (an array, a string) becomes {}.
function BestScores.sanitize(bests: any): { [string]: number }
	local clean = {}
	if type(bests) ~= "table" then
		return clean
	end
	for key, value in bests do
		if type(key) == "string" and type(value) == "number" and value == value and value > 0 and value < math.huge then
			clean[key] = value
		end
	end
	return clean
end

-- Records `score` as `userId`'s best of the day for `game`, keeping the best
-- `limit` entries. Rolls the board over first when the UTC day has changed.
-- Returns true when the player is on the board with that score afterwards.
function BestScores.addToday(state: Today, now: number, game: string, userId: number, name: string, score: number, limit: number): boolean
	BestScores.rollover(state, now)
	if score <= 0 then
		return false
	end
	local list = state.games[game]
	if not list then
		list = {}
		state.games[game] = list
	end
	local mine: Entry? = nil
	for _, entry in list do
		if entry.userId == userId then
			mine = entry
		end
	end
	if mine then
		if score <= mine.score then
			return false
		end
		mine.score, mine.name = score, name
	else
		local entry: Entry = { userId = userId, name = name, score = score }
		mine = entry
		table.insert(list, entry)
	end
	table.sort(list, byScore)
	while #list > limit do
		table.remove(list)
	end
	return table.find(list, mine) ~= nil
end

-- The first `n` entries as plain { name, score } rows, for sending to clients.
function BestScores.top(list: { Entry }?, n: number): { { name: string, score: number } }
	local rows = {}
	for i = 1, math.min(n, if list then #list else 0) do
		local entry = (list :: { Entry })[i]
		rows[i] = { name = entry.name, score = entry.score }
	end
	return rows
end

-- One write per key (a game) every `gap` seconds.
function BestScores.newThrottle(gap: number): { gap: number, last: { [string]: number } }
	return { gap = gap, last = {} }
end

function BestScores.ready(throttle: any, key: string, now: number): boolean
	local last = throttle.last[key]
	return last == nil or now - last >= throttle.gap
end

function BestScores.mark(throttle: any, key: string, now: number)
	throttle.last[key] = now
end

-- 1240 -> "1,240".
function BestScores.format(n: number): string
	local text = tostring(math.floor(n))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (formatted:gsub("^,", ""))
end

-- The results-panel line for a new personal best; nil when there is none.
-- No wording for a missed best, on purpose.
function BestScores.bestLine(best: { score: number, previous: number? }?): string?
	if not best then
		return nil
	end
	if best.previous and best.previous > 0 then
		return ("New best! %s (was %s)"):format(BestScores.format(best.score), BestScores.format(best.previous))
	end
	return ("New best! %s"):format(BestScores.format(best.score))
end

return BestScores
