--!nonstrict
-- Puts the seats on a stamped couch or pouf (card show-lounge-couches). SeatPlan says where each seat is; this makes an invisible Seat part
-- there (it never sits you on touch) with a "Sit" prompt that seats the player who triggers it. A seat an NPC guest occupies hides its prompt
-- until the guest gets up (the guest does that when the prompt is triggered: server/LoungeCrowd).
-- The venue is saved in the place file, so the seats are built once (in Studio or by the dresser) and wired at run time: SeatDress.start() finds
-- every seat tagged "CouchSeat" and connects its prompt.

local CollectionService = game:GetService("CollectionService")

local Shared = game.ReplicatedStorage.Shared
local SeatPlan = require(Shared.SeatPlan)

local SeatDress = {}

local THICKNESS = 0.4
local TAG = "CouchSeat"
SeatDress.Tag = TAG

-- Adds the seats of the stamp `m` (a WestWingPlan mesh with `seats`) to `shell`, `off` studs along x for the staged copy. Returns the seats.
function SeatDress.add(shell: Model, m: any, off: number): { Seat }
	local out = {}
	local label = if m.template == SeatPlan.Tuning.Pouf.template then "Pouf" else "Couch"
	for _, s in m.seats do
		local seat = Instance.new("Seat")
		seat.Name = ("Seat%d"):format(s.index)
		seat.Size = Vector3.new(s.width, THICKNESS, s.depth)
		-- A seat's front is its -Z face, so a sitter looks along the stamp's front (+z at yaw 0) when it is turned half round.
		seat.CFrame = CFrame.new(s.x + off, s.y - THICKNESS / 2, s.z) * CFrame.Angles(0, math.rad(s.yaw + 180), 0)
		seat.Anchored = true
		seat.Transparency = 1
		seat.CanCollide = false
		seat.CanTouch = false -- sitting on touch would sit everyone who walks past
		seat.CanQuery = false
		seat.CastShadow = false
		seat:SetAttribute("CouchSeat", true)
		seat:SetAttribute("Zone", m.zone)
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SitPrompt"
		prompt.ActionText = "Sit"
		prompt.ObjectText = label
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = SeatPlan.Tuning.PromptDistance
		prompt.RequiresLineOfSight = false
		prompt.Parent = seat
		seat.Parent = shell
		pcall(function()
			CollectionService:AddTag(seat, TAG)
		end)
		table.insert(out, seat)
	end
	return out
end

-- Connects one tagged seat: the prompt seats whoever triggers it, and hides while the seat is taken.
local function wire(seat: Instance)
	if not seat:IsA("Seat") or seat:GetAttribute("Wired") then
		return
	end
	local prompt = seat:FindFirstChild("SitPrompt")
	if not prompt or not prompt:IsA("ProximityPrompt") then
		return
	end
	seat:SetAttribute("Wired", true)
	local function refresh()
		prompt.Enabled = seat.Occupant == nil and not seat:GetAttribute("Guest")
	end
	seat:GetPropertyChangedSignal("Occupant"):Connect(refresh)
	seat:GetAttributeChangedSignal("Guest"):Connect(refresh)
	prompt.Triggered:Connect(function(player)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 and seat.Occupant == nil and not seat:GetAttribute("Guest") then
			seat:Sit(humanoid)
		end
	end)
	refresh()
end

-- Wires the seats that exist and the ones that arrive later (the cutover, streaming).
function SeatDress.start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(wire)
	for _, seat in CollectionService:GetTagged(TAG) do
		wire(seat)
	end
end

return SeatDress
