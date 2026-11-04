-- Card walker-clock: do the aisle walkers keep moving at every distance, and without a jump? Run during a playtest of the redesigned venue
-- (PreviewRedesign on, or after the rehearsal's cutover). Paste into execute_luau in the SERVER datamodel and again in the CLIENT datamodel;
-- each installs `_G.WalkerCheck` and returns "installed". Then:
--   Server: _G.WalkerCheck.run({ { x, z }, ... }, 10)   one window per place: the player is put there, 5 s settle, then 10 s sampled
--           (the call returns at once; wait until the windows have run, then) _G.WalkerCheck.report()
--   Client: _G.WalkerCheck.log(seconds)  records the drawn place of every walker every frame; _G.WalkerCheck.report() reads it.
-- Server report: per distance bucket (near under 40 studs, mid 50 to 80, far over 100 from the player at the window's start) how many walkers
-- were on a trip for the whole window, how many moved at least half of speed * time (the place on their plan, which for a near walker is its
-- body), how many bodies did, the walkers that did not, any jump of more than 1.5 x speed * the sample gap + 2 studs between two samples, and
-- the most walkers near and near plus mid at a sample (caps 8 and 16).
-- Client report: per walker the worst frame step beyond speed * dt, in studs, and the studs it moved, with its tier.

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local WalkClock = require(RS.Shared.WalkClock)

local Check = {}
_G.WalkerCheck = Check

local GAP = 0.5

local function walkers()
	local folder = workspace:FindFirstChild("Regulars")
	local out = {}
	if folder then
		for _, m in folder:GetChildren() do
			local root = m:FindFirstChild("HumanoidRootPart")
			local hum = m:FindFirstChildOfClass("Humanoid")
			if root and hum then
				table.insert(out, { model = m, root = root, hum = hum })
			end
		end
	end
	return out
end

local function flat(a: Vector3, b: Vector3): number
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

if RunService:IsServer() then
	Check.windows = {}

	-- Where the walker is: the place on its plan if it has one published, else its body.
	local function placeOf(w)
		local text = w.model:GetAttribute("WalkPlan")
		if type(text) == "string" and text ~= "" then
			local plan = WalkClock.decode(text)
			if plan then
				local x, y, z = WalkClock.at(plan, workspace:GetServerTimeNow())
				return Vector3.new(x, y, z), true
			end
		end
		return w.root.Position, not w.root.Anchored
	end

	function Check.run(places, seconds)
		task.spawn(function()
			local player = Players:GetPlayers()[1]
			for _, place in places do
				player.Character:PivotTo(CFrame.new(place[1], 6, place[2]))
				task.wait(5)
				local list = walkers()
				local win = { at = place, samples = {}, rows = {}, nearMax = 0, animMax = 0 }
				local origin = player.Character.HumanoidRootPart.Position
				for _, w in list do
					local pos = placeOf(w)
					win.rows[w.model.Name] = {
						dist0 = flat(pos, origin),
						speed = w.hum.WalkSpeed,
						walking = true,
						place = 0,
						body = 0,
						jumps = {},
						last = pos,
						lastBody = w.root.Position,
						tier0 = w.model:GetAttribute("WalkTier"),
					}
				end
				for _ = 1, math.floor(seconds / GAP) do
					task.wait(GAP)
					local near, anim = 0, 0
					for _, w in list do
						local row = win.rows[w.model.Name]
						local pos, walking = placeOf(w)
						if not walking then
							row.walking = false
						end
						local step = flat(pos, row.last)
						row.place += step
						if step > 1.5 * row.speed * GAP + 2 then
							table.insert(row.jumps, math.floor(step))
						end
						row.last = pos
						row.body += flat(w.root.Position, row.lastBody)
						row.lastBody = w.root.Position
						local tier = w.model:GetAttribute("WalkTier")
						if tier == "near" then
							near += 1
						end
						if tier == "near" or tier == "mid" then
							anim += 1
						end
					end
					win.nearMax = math.max(win.nearMax, near)
					win.animMax = math.max(win.animMax, anim)
				end
				win.seconds = seconds
				table.insert(Check.windows, win)
			end
			Check.done = true
		end)
		Check.done = false
		return "running " .. #places .. " windows"
	end

	function Check.report()
		local lines = {}
		local total = { near = { n = 0, ok = 0, body = 0 }, mid = { n = 0, ok = 0, body = 0 }, far = { n = 0, ok = 0, body = 0 } }
		local failed, jumpsAll = {}, {}
		local nearMax, animMax = 0, 0
		for wi, win in Check.windows do
			nearMax, animMax = math.max(nearMax, win.nearMax), math.max(animMax, win.animMax)
			for name, row in win.rows do
				for _, j in row.jumps do
					table.insert(jumpsAll, ("w%d %s %d"):format(wi, name, j))
				end
				local bucket = if row.dist0 < 40 then "near" elseif row.dist0 >= 50 and row.dist0 <= 80 then "mid" elseif row.dist0 > 100 then "far" else nil
				if bucket and row.walking then
					local need = 0.5 * row.speed * win.seconds
					local t = total[bucket]
					t.n += 1
					if row.place >= need then
						t.ok += 1
					else
						table.insert(failed, ("w%d %s %s d=%.0f place=%.0f need=%.0f"):format(wi, bucket, name, row.dist0, row.place, need))
					end
					if row.body >= need * 0.8 then
						t.body += 1
					end
				end
			end
		end
		for _, b in { "near", "mid", "far" } do
			local t = total[b]
			table.insert(lines, ("%s: %d walkers on a trip all window, %d moved, %d bodies moved"):format(b, t.n, t.ok, t.body))
		end
		table.insert(lines, ("most near at a sample %d (cap 8); most near+mid %d (cap 16)"):format(nearMax, animMax))
		table.insert(lines, "did not move: " .. (if #failed > 0 then table.concat(failed, "; ") else "none"))
		table.insert(lines, "jumps: " .. (if #jumpsAll > 0 then table.concat(jumpsAll, "; ") else "none"))
		return table.concat(lines, "\n")
	end
else
	Check.frames = {}

	function Check.log(seconds)
		Check.rows = {}
		local list = walkers()
		for _, w in list do
			Check.rows[w.model.Name] = { worst = 0, moved = 0, tier = {}, last = w.model:GetPivot().Position, w = w }
		end
		local started = os.clock()
		local last = os.clock()
		local conn
		conn = RunService.PreRender:Connect(function()
			local now = os.clock()
			local dt = now - last
			last = now
			for _, row in Check.rows do
				local pos = row.w.model:GetPivot().Position
				local tier = row.w.model:GetAttribute("WalkTier") or "?"
				row.tier[tier] = (row.tier[tier] or 0) + 1
				local step = flat(pos, row.last)
				row.moved += step
				-- excess over what its walk speed allows in this frame (a jump shows here)
				row.worst = math.max(row.worst, step - row.w.hum.WalkSpeed * dt)
				row.last = pos
			end
			if now - started >= seconds then
				conn:Disconnect()
				Check.finished = true
			end
		end)
		Check.finished = false
		Check.frames = 0
		return "logging " .. seconds .. " s"
	end

	function Check.report()
		local lines = {}
		for name, row in Check.rows or {} do
			local tiers = {}
			for tier, n in row.tier do
				table.insert(tiers, tier .. "=" .. n)
			end
			table.insert(lines, ("%s worst excess %.2f moved %.0f %s"):format(name, row.worst, row.moved, table.concat(tiers, ",")))
		end
		table.sort(lines)
		return "finished=" .. tostring(Check.finished) .. "\n" .. table.concat(lines, "\n")
	end
end

return "installed"
