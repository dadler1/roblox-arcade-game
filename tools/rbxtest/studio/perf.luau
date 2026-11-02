--!nonstrict
-- Perf sample: at each named camera position, collects frame times for a few seconds and reads the
-- instance, memory and primitive counts. Run it in a client datamodel of a playtest. A Studio
-- playtest is not a phone, so the limits are generous: the point is to catch a view that falls off
-- a cliff, and to record numbers a later run can be compared with.
--
-- Loading: self-contained; the engine arrives through `env`:
--   env.camera        workspace.CurrentCamera (CFrame, CameraType are set)
--   env.heartbeat     RunService.Heartbeat (Connect, Wait)
--   env.stats         Stats service (InstanceCount, PrimitivesCount, GetTotalMemoryUsageMb)
--   env.wait(sec)     task.wait
--   env.cframe(from, lookAt)   builds a CFrame (CFrame.lookAt in Studio)
--   env.scriptable    the value for CameraType Scriptable
-- A spec passes fakes; `Perf.summarize` and `Perf.audit` are pure.

local Perf = {}

local function percentile(sorted: { number }, p: number): number
	if #sorted == 0 then
		return 0
	end
	local index = math.min(#sorted, math.max(1, math.ceil(#sorted * p)))
	return sorted[index]
end

-- Frame times in seconds -> { frames, avgMs, p95Ms, maxMs }.
function Perf.summarize(frameTimes: { number }): any
	local sorted = table.clone(frameTimes)
	table.sort(sorted)
	local total = 0
	for _, dt in sorted do
		total += dt
	end
	local count = #sorted
	local function ms(x: number): number
		return math.floor(x * 10000 + 0.5) / 10
	end
	return {
		frames = count,
		avgMs = if count > 0 then ms(total / count) else 0,
		p95Ms = ms(percentile(sorted, 0.95)),
		maxMs = ms(sorted[count] or 0),
	}
end

-- Samples one view. Returns Perf.summarize's table plus instances, memoryMb and primitives.
function Perf.sampleView(spot: any, seconds: number, settle: number, env: any): any
	env.camera.CameraType = env.scriptable
	env.camera.CFrame = env.cframe(spot.from, spot.to)
	env.wait(settle)
	local times = {}
	local connection = env.heartbeat:Connect(function(dt)
		table.insert(times, dt)
	end)
	env.wait(seconds)
	connection:Disconnect()
	local row = Perf.summarize(times)
	row.name = spot.name
	row.instances = env.stats.InstanceCount
	row.primitives = env.stats.PrimitivesCount
	row.memoryMb = math.floor(env.stats:GetTotalMemoryUsageMb() * 10 + 0.5) / 10
	return row
end

function Perf.sample(spots: { any }, options: any, env: any): { any }
	local rows = {}
	for _, spot in spots do
		table.insert(rows, Perf.sampleView(spot, options.seconds or 3, options.settle or 0.5, env))
	end
	return rows
end

-- The audit row. `limits`: { maxP95Ms, maxInstances, maxMemoryMb } (any may be nil).
function Perf.audit(id: string, rows: { any }, limits: any)
	local bad = {}
	local worstP95, worstAvg, instances, memory, minFrames = 0, 0, 0, 0, math.huge
	for _, r in rows do
		worstP95 = math.max(worstP95, r.p95Ms)
		worstAvg = math.max(worstAvg, r.avgMs)
		instances = math.max(instances, r.instances or 0)
		memory = math.max(memory, r.memoryMb or 0)
		minFrames = math.min(minFrames, r.frames)
		if r.frames == 0 then
			table.insert(bad, r.name .. ": no frames sampled (is the window hidden?)")
		end
		if limits.maxP95Ms and r.p95Ms > limits.maxP95Ms then
			table.insert(bad, ("%s: p95 %.1f ms > %d"):format(r.name, r.p95Ms, limits.maxP95Ms))
		end
	end
	if limits.maxInstances and instances > limits.maxInstances then
		table.insert(bad, ("%d instances > %d"):format(instances, limits.maxInstances))
	end
	if limits.maxMemoryMb and memory > limits.maxMemoryMb then
		table.insert(bad, ("%.0f MB > %d"):format(memory, limits.maxMemoryMb))
	end
	return {
		id = id,
		ok = #bad == 0 and #rows > 0,
		detail = if #bad == 0 then ("%d views sampled, worst p95 %.1f ms"):format(#rows, worstP95) else table.concat(bad, "; "),
		numbers = {
			views = #rows,
			worstP95Ms = worstP95,
			worstAvgMs = worstAvg,
			maxInstances = instances,
			maxMemoryMb = memory,
			fewestFrames = if minFrames == math.huge then 0 else minFrames,
		},
		views = rows,
	}
end

return Perf
