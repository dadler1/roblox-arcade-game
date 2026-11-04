--!nonstrict
-- Draws the mid and far aisle walkers smoothly (card walker-clock). The server places those walkers from their plan only a few times a
-- second (mid: every tick, far: once a second) and publishes the plan as the model's `WalkPlan` attribute; this reads the same plan
-- with the shared clock (Shared.WalkClock) every frame and sets the model's place, so they glide exactly where the server's plan puts
-- them and a walker that streams in is placed mid-walk in its first frame. Near walkers (physics on the server) carry no plan and are
-- left alone. Nothing here hides or stops a walker.
--
-- One shared loop over the 24 models in Workspace.Regulars: a decode when a plan changes, a few multiplications and one PivotTo a
-- walker a frame, no raycasts.

local RunService = game:GetService("RunService")

local Shared = game.ReplicatedStorage.Shared
local AisleWalkPlan = require(Shared.AisleWalkPlan)
local WalkClock = require(Shared.WalkClock)

local CrowdGlide = {}

local Tuning = AisleWalkPlan.Tuning

local started = false
-- Per model: the decoded plan (by its text) and the gap between where the model was drawn and where the plan puts it, which fades.
local cache: { [Instance]: { text: string, plan: any, offset: Vector3, gliding: boolean, drawnFor: string } } = setmetatable({}, { __mode = "k" }) :: any

-- Places every mid or far walker in `folder` where its plan puts it at server time `now` (`dt`: seconds since the last call). A
-- walker that is newly drawn from a plan, or whose plan changed, starts from where it was drawn and eases onto the plan, so a tier
-- change or a plan that arrives a moment late shows no jump. A model seen for the first time (it streamed in) is placed on its plan
-- at once: nobody saw it anywhere else. Returns how many it placed.
function CrowdGlide.step(folder: Instance, now: number, dt: number): number
	local placed = 0
	local fade = math.exp(-dt * Tuning.GlideRate)
	for _, model in folder:GetChildren() do
		if model:IsA("Model") then
			local tier = model:GetAttribute("WalkTier")
			local text = model:GetAttribute("WalkPlan")
			local entry = cache[model]
			local isNew = entry == nil
			if isNew then
				entry = { text = "", plan = nil, offset = Vector3.zero, gliding = false, drawnFor = "" }
				cache[model] = entry
			end
			if (tier == "mid" or tier == "far") and type(text) == "string" and text ~= "" then
				if entry.text ~= text then
					entry.text, entry.plan = text, WalkClock.decode(text)
				end
				local plan = entry.plan
				if plan then
					local x, y, z, dx, dz = WalkClock.at(plan, now)
					local target = Vector3.new(x, y, z)
					if not entry.gliding or entry.drawnFor ~= text then
						local gap = model:GetPivot().Position - target
						entry.offset = if isNew or gap.Magnitude > Tuning.GlideMax then Vector3.zero else gap
						entry.gliding = true
						entry.drawnFor = text
					end
					entry.offset *= fade
					local at = target + entry.offset
					model:PivotTo(CFrame.lookAt(at, at + Vector3.new(dx, 0, dz)))
					placed += 1
				end
			else
				entry.gliding = false
			end
		end
	end
	return placed
end

-- The shared clock as this client draws it: GetServerTimeNow steps now and then when the client re-syncs (measured at half a second),
-- which would show as every walker hopping at once, so the offset from the local clock is followed at a tenth of a second per second.
local clockOffset: number? = nil
function CrowdGlide.serverNow(dt: number): number
	local raw = workspace:GetServerTimeNow() - os.clock()
	local offset = clockOffset
	if offset == nil or math.abs(raw - offset) > 2 then
		offset = raw
	else
		offset += math.clamp(raw - offset, -0.1 * dt, 0.1 * dt)
	end
	clockOffset = offset
	return os.clock() + offset
end

function CrowdGlide.start()
	if started then
		return
	end
	started = true
	RunService.RenderStepped:Connect(function(dt)
		local folder = workspace:FindFirstChild("Regulars")
		if folder then
			CrowdGlide.step(folder, CrowdGlide.serverNow(dt), dt)
		end
	end)
end

return CrowdGlide
