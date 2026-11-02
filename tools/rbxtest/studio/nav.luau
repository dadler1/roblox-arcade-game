--!nonstrict
-- Reachability: asks PathfindingService whether a character can walk from a start point to each
-- of a list of targets, and reports the ones it cannot. It finds walled-off content and blocked aisles.
--
-- Loading: self-contained; the engine arrives through `env`, so a spec can pass a fake:
--   env.pathfinding   PathfindingService (CreatePath(agent) -> path with ComputeAsync, Status, GetWaypoints)
--   env.vector(x,y,z) builds a position (Vector3.new in Studio); positions only need X, Y, Z fields
--
-- A target is a point on a seat, a wheel or a door, which is usually inside a prop and not walkable.
-- What matters is that a player can get close enough to use it, so each target has a `radius`: the
-- path may end at the point itself or at any of `ringPoints` points on rings at radius/2 and radius
-- around it (same height), and the target counts as reachable if one of them can be walked to.

local Nav = {}

local function isSuccess(status: any): boolean
	return string.find(tostring(status), "Success", 1, true) ~= nil
end

local function length(waypoints: { any }): number
	local total = 0
	for i = 2, #waypoints do
		local a, b = waypoints[i - 1].Position, waypoints[i].Position
		total += math.sqrt((a.X - b.X) ^ 2 + (a.Y - b.Y) ^ 2 + (a.Z - b.Z) ^ 2)
	end
	return total
end

-- The points tried for one target, in order: the point, then rings.
function Nav.candidates(target: any, env: any, ringPoints: number): { any }
	local p = target.pos
	local out = { p }
	local radius = target.radius or 0
	if radius > 0 then
		for _, r in { radius * 0.5, radius } do
			for i = 0, ringPoints - 1 do
				local angle = (i / ringPoints) * math.pi * 2
				table.insert(out, env.vector(p.X + math.cos(angle) * r, p.Y, p.Z + math.sin(angle) * r))
			end
		end
	end
	return out
end

-- Tries one target. Returns { name, ok, attempts, via = "point" | "ring", length, status }.
function Nav.reachOne(start: any, target: any, agent: any, env: any, ringPoints: number): any
	local row = { name = target.name, ok = false, attempts = 0, status = "none" }
	for i, point in Nav.candidates(target, env, ringPoints) do
		local path = env.pathfinding:CreatePath(agent)
		row.attempts += 1
		local computed = pcall(function()
			path:ComputeAsync(start, point)
		end)
		if computed then
			row.status = tostring(path.Status)
			if isSuccess(path.Status) then
				row.ok = true
				row.via = if i == 1 then "point" else "ring"
				row.length = math.floor(length(path:GetWaypoints()) * 10 + 0.5) / 10
				return row
			end
		else
			row.status = "ComputeAsync raised"
		end
	end
	return row
end

-- Tries every target. `options`: { agent = {...}, ringPoints = 8 }.
function Nav.reach(start: any, targets: { any }, options: any, env: any): { any }
	local rows = {}
	for _, target in targets do
		table.insert(rows, Nav.reachOne(start, target, (options and options.agent) or {}, env, (options and options.ringPoints) or 8))
	end
	return rows
end

-- The audit row.
function Nav.audit(id: string, start: any, targets: { any }, options: any, env: any, clock: (() -> number)?)
	local now = clock or os.clock
	local began = now()
	local rows = Nav.reach(start, targets, options, env)
	local bad, shortest, longest, total, attempts = {}, math.huge, 0, 0, 0
	local reachable = 0
	for _, r in rows do
		attempts += r.attempts
		if r.ok then
			reachable += 1
			total += r.length
			shortest = math.min(shortest, r.length)
			longest = math.max(longest, r.length)
		else
			table.insert(bad, ("%s (%s)"):format(r.name, r.status))
		end
	end
	return {
		id = id,
		ok = #bad == 0 and #rows > 0,
		detail = if #bad == 0
			then ("all %d targets reachable"):format(#rows)
			else ("%d of %d unreachable: %s"):format(#bad, #rows, table.concat(bad, ", ", 1, math.min(#bad, 8))),
		numbers = {
			targets = #rows,
			reachable = reachable,
			unreachable = #bad,
			pathCalls = attempts,
			longestPath = if reachable > 0 then longest else 0,
			shortestPath = if reachable > 0 then shortest else 0,
			seconds = math.floor((now() - began) * 10 + 0.5) / 10,
		},
		unreachable = bad,
	}
end

return Nav
