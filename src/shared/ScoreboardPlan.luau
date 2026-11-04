--!nonstrict
-- The arcade's score boards (docs/cards/scoreboards-all.md), as plain data so Lune can test them. Two kinds hang in
-- the world, both made on this client only, only near the camera, and not at all at graphics quality 3 or below:
--
--   * the high-score board over a score cabinet (client/Boards: You, Today, All-time). ScoreboardPlan.pick chooses which
--     cabinets have one right now: the nearest few within range, so a bank of 13 cabinets never makes 13 guis.
--   * the live match board over an air hockey table (client/TableBoards): the score, the two names and the state of
--     the match (waiting, get ready, rally, game over), on all four faces of a block hung above the table's centre so
--     both players and onlookers on every side read it. The server publishes the match as attributes on the station
--     model (StationService ctx.publish); tableView turns those attributes into the lines the faces show.
--
--   ScoreboardPlan.pick(items, cx, cy, cz, range, cap, live)   the keys that get a board: nearest first
--   ScoreboardPlan.enabled(level, minQuality)                  false at a low graphics quality (0 is Automatic: counts as high)
--   ScoreboardPlan.tableView(attrs, seated)                    the lines and colours of one table board face
--   ScoreboardPlan.tableLayout                                 the label boxes of a face, in 0..1 of the face
--   ScoreboardPlan.canvas(w, h)                                the canvas in pixels of a face `w` x `h` studs
--   ScoreboardPlan.fitSize(text, w, h)                         the text size in pixels that fits a box of `w` x `h` pixels

local ScoreboardPlan = {}

ScoreboardPlan.PixelsPerStud = 60
ScoreboardPlan.TableBoard = { w = 5.2, h = 3.9, d = 5.2, clearance = 5.8 } -- studs; clearance: gap between the table top and the block
ScoreboardPlan.TableAttributes = { "Phase", "Score1", "Score2", "Name1", "Name2", "Goal", "Winner", "Forfeit" }
ScoreboardPlan.NameChars = 9 -- longest name on a face; a longer one is cut with a dot

-- The keys of the items that get a board: the nearest `cap` items within `range` studs of the camera, nearest first. An
-- item is { key, x, y, z }. A key already in `live` keeps its board out to 1.15 x range, so one standing on the edge of
-- the range does not flicker.
function ScoreboardPlan.pick(items: { any }, cx: number, cy: number, cz: number, range: number, cap: number, live: { [any]: boolean }?): { any }
	local near = {}
	for _, item in items do
		local dx, dy, dz = item.x - cx, item.y - cy, item.z - cz
		local d = math.sqrt(dx * dx + dy * dy + dz * dz)
		local limit = if live and live[item.key] then range * 1.15 else range
		if d <= limit then
			table.insert(near, { key = item.key, d = d })
		end
	end
	table.sort(near, function(a, b)
		return a.d < b.d
	end)
	local keys = {}
	for i = 1, math.min(cap, #near) do
		keys[i] = near[i].key
	end
	return keys
end

-- Quality level 0 is Automatic (counts as high); the boards are off below `minQuality`.
function ScoreboardPlan.enabled(level: number, minQuality: number): boolean
	return level == 0 or level >= minQuality
end

function ScoreboardPlan.canvas(width: number, height: number): { x: number, y: number }
	return { x = math.floor(width * ScoreboardPlan.PixelsPerStud), y = math.floor(height * ScoreboardPlan.PixelsPerStud) }
end

-- The text size in pixels that fits `text` in a box `width` x `height` px, in the Arcade font (about 0.6 em per letter).
-- Set explicitly: a TextScaled label made on a part's gui kept its tiny first size until it was toggled in Studio.
function ScoreboardPlan.fitSize(text: string, width: number, height: number): number
	local byHeight = height * 0.88
	local byWidth = width / (math.max(#text, 1) * 0.6)
	return math.max(8, math.floor(math.min(byHeight, byWidth, 200)))
end

-- A name as it fits a face: capitals, cut with a dot when long.
function ScoreboardPlan.shortName(name: any, fallback: string): string
	if type(name) ~= "string" or name == "" then
		return fallback
	end
	local text = string.upper(name)
	if #text > ScoreboardPlan.NameChars then
		text = string.sub(text, 1, ScoreboardPlan.NameChars - 1) .. "."
	end
	return text
end

-- What one face shows. `attrs` are the attributes of the station model (Phase "serve" | "rally" | "over", Score1, Score2,
-- Name1, Name2, Goal, Winner, Forfeit); `seated` is how many of the two seats have someone in them. Colours are
-- VenuePalette tokens. tone: "idle" (nobody playing), "live" (a match is on) or "over".
function ScoreboardPlan.tableView(attrs: { [string]: any }, seated: number): any
	local phase = attrs.Phase
	local left = ScoreboardPlan.shortName(attrs.Name1, "PLAYER 1")
	local right = ScoreboardPlan.shortName(attrs.Name2, "PLAYER 2")
	local view = {
		title = "BAGEL TENNIS",
		titleColor = "Peach",
		left = { name = left, score = "-", color = "Cyan" },
		right = { name = right, score = "-", color = "Coral" },
		status = "SIT AT AN END TO PLAY",
		statusColor = "Mist",
		tone = "idle",
	}
	if phase == "serve" or phase == "rally" or phase == "over" then
		view.left.score = tostring(math.floor(tonumber(attrs.Score1) or 0))
		view.right.score = tostring(math.floor(tonumber(attrs.Score2) or 0))
		local goal = math.floor(tonumber(attrs.Goal) or 3)
		if phase == "over" then
			view.tone = "over"
			view.statusColor = "Sun"
			local winner = attrs.Winner
			local who = if winner == 1 then left elseif winner == 2 then right else nil
			view.status = if who then who .. (if attrs.Forfeit then " WINS BY FORFEIT" else " WINS!") else "GAME OVER"
			view.winner = if winner == 1 or winner == 2 then winner else nil
		else
			view.tone = "live"
			view.statusColor = if phase == "serve" then "Peach" else "Pearl"
			view.status = if phase == "serve" then "GET READY" else ("FIRST TO %d"):format(goal)
		end
	else
		view.left.name, view.right.name = "PLAYER 1", "PLAYER 2"
		if seated == 1 then
			view.status = "WAITING FOR A PLAYER"
			view.statusColor = "Peach"
		elseif seated >= 2 then
			view.status = "STARTING..."
			view.statusColor = "Peach"
		end
	end
	return view
end

-- The label boxes of a face in 0..1 of it (x, y, w, h) and the font size is left to TextScaled. The title and the
-- state line are thin strips; the two scores are the big numbers and the names sit under them.
ScoreboardPlan.tableLayout = {
	Title = { x = 0.04, y = 0.03, w = 0.92, h = 0.14 },
	Score1 = { x = 0.03, y = 0.2, w = 0.39, h = 0.42 },
	Divider = { x = 0.44, y = 0.24, w = 0.12, h = 0.34 },
	Score2 = { x = 0.58, y = 0.2, w = 0.39, h = 0.42 },
	Name1 = { x = 0.03, y = 0.63, w = 0.44, h = 0.14 },
	Name2 = { x = 0.53, y = 0.63, w = 0.44, h = 0.14 },
	Status = { x = 0.04, y = 0.82, w = 0.92, h = 0.14 },
}

return ScoreboardPlan
