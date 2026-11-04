--!nonstrict
-- Puts the DJ and the dancers on the Show Lounge's floor (card dance-floor-life). The server only builds the rigs and parks them: each
-- is anchored at its spot with its dance, speed and phase as attributes, and client/DanceFloor moves the joints (DanceMotion), so the
-- floor costs the server nothing per frame. They are scenery: no prompt, no name tag, no collision.

local Shared = game.ReplicatedStorage.Shared
local Config = require(Shared.Config)
local DancePlan = require(Shared.DancePlan)
local NpcLooks = require(Shared.NpcLooks)
local VenueLayout = require(Shared.VenueLayout)
local NpcRig = require(script.Parent.NpcRig)

local DanceService = {}

local Tuning = DancePlan.Tuning
local FLOOR_TOP = 0.22 -- the dance pads' top surface
local folder: Folder? = nil
local rigs: { any } = {}
local info: any = { waiting = false, built = 0 }
local generation = 0

local function place(entry: any, look: any, y: number)
	local rig = NpcRig.build(look, if entry.id == "DJ" then "DJ" else entry.id, Tuning.CollisionGroup)
	if not rig then
		return nil
	end
	local model = rig.model
	model:SetAttribute("Dancer", true)
	model:SetAttribute("Style", entry.style)
	model:SetAttribute("Speed", entry.speed)
	model:SetAttribute("Phase", entry.phase)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
		end
	end
	model:PivotTo(CFrame.new(entry.x, y + rig.rootHeight, entry.z) * CFrame.Angles(0, math.rad(entry.yaw), 0))
	rig.root.Anchored = true
	model.Parent = folder
	return { entry = entry, model = model, root = rig.root, look = look }
end

local function build(mine: number)
	local old = workspace:FindFirstChild("Dancers")
	if old then
		old:Destroy()
	end
	table.clear(rigs)
	local dancers = Instance.new("Folder")
	dancers.Name = "Dancers"
	dancers.Parent = workspace
	folder = dancers
	local looks = NpcLooks.assign(DancePlan.roster(), Tuning.Seed)
	local dj = DancePlan.dj()
	local entries = { { entry = dj, y = dj.y } }
	for _, d in DancePlan.dancers() do
		table.insert(entries, { entry = d, y = FLOOR_TOP })
	end
	for _, item in entries do
		if generation ~= mine then
			return
		end
		local built = place(item.entry, looks[item.entry.id], item.y)
		if built and generation ~= mine then
			built.model:Destroy() -- a restart came while the rig was being made
			return
		end
		if built then
			table.insert(rigs, built)
		end
	end
	info.built = #rigs
end

-- Facts for the rehearsal and the dev command.
function DanceService.stats(): any
	local parts, anchored, wrongGroup, prompts, tags = 0, 0, 0, 0, 0
	local onFloor, djOnDeck = 0, false
	local dancers = 0
	for _, r in rigs do
		for _, d in r.model:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				if d.CollisionGroup ~= Tuning.CollisionGroup then
					wrongGroup += 1
				end
			elseif d:IsA("ProximityPrompt") then
				prompts += 1
			elseif d:IsA("BillboardGui") then
				tags += 1
			end
		end
		if r.root.Anchored then
			anchored += 1
		end
		if r.entry.id == "DJ" then
			djOnDeck = r.root.Position.Y > r.entry.y + 2 -- the root hangs about three studs above the deck
		else
			dancers += 1
			local y = r.root.Position.Y
			if y > FLOOR_TOP and y < FLOOR_TOP + 6 then
				onFloor += 1
			end
		end
	end
	return {
		waiting = info.waiting,
		rigs = #rigs,
		dancers = dancers,
		dj = djOnDeck,
		onFloor = onFloor,
		parts = parts,
		anchored = anchored,
		wrongGroup = wrongGroup, -- parts outside the collision group that lets players walk through
		prompts = prompts,
		tags = tags,
		partBudget = Tuning.PartBudget,
	}
end

function DanceService.devRestart(): string
	generation += 1
	info.waiting = false
	DanceService.start()
	return "dancers restarted"
end

function DanceService.start()
	if Config.Venue.Layout ~= "redesign" then
		return
	end
	local mine = generation
	local function ready(): boolean
		local venue = workspace:FindFirstChild("Venue")
		if not venue then
			return false
		end
		return VenueLayout.versionStatus(venue:GetAttribute("LayoutVersion"), VenueLayout.get(Config.Venue.Layout).version) == "ok"
			and venue:FindFirstChild("ShowLounge", true) ~= nil
	end
	if ready() then
		task.spawn(build, mine)
		return
	end
	-- A Studio preview of the redesign starts with the old saved venue and cuts the new one over a few seconds later.
	info.waiting = true
	task.spawn(function()
		while generation == mine do
			task.wait(1.5)
			if generation ~= mine then
				return
			end
			if ready() then
				info.waiting = false
				build(mine)
				return
			end
		end
	end)
end

return DanceService
