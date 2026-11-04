--!nonstrict
-- Builds the doorway wayfinding of Shared/DoorwayPlan into Workspace.Venue/Doorways: a lit neon frame (two posts, a lintel and a
-- threshold line on the floor) in the colour of the room a doorway opens into, and a neon sign plate above the doorway on each face
-- that names the room beyond (server/SignPlate: one SurfaceGui each). Where the wall stops at the door's top, a navy header hung in the
-- opening carries the plates. All of it is decor: no collision, nothing queried, no lights (the Neon material glows by itself, and the
-- venue's lights are at their caps). `dress` replaces an earlier Doorways folder, so the Studio script that applies it to the saved
-- venue can be run again.

local Palette = require(script.Parent:FindFirstChild("VenuePalette") or game.ReplicatedStorage.Shared.VenuePalette)
local SignPlate = require(script.Parent:FindFirstChild("SignPlate") or script.Parent.SignPlate)
local DoorwayPlan = require(script.Parent:FindFirstChild("DoorwayPlan") or game.ReplicatedStorage.Shared.DoorwayPlan)

local DoorwayDress = {}

local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
DoorwayDress.FolderName = "Doorways"
DoorwayDress.SignDistance = 140 -- studs: a plate's SurfaceGui is not drawn farther than this (the venue's SurfaceGui budget)

local function decor(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = material
	p.Color = color
	p.Size = size
	p.CFrame = cf
	p.Parent = parent
	return p
end

-- Builds the plan into `root` (the venue folder). `ctx` is { off, layout } as VenueV2 passes it. Returns the folder and
-- { frames, headers, signs, parts, guis }.
function DoorwayDress.dress(root: Instance, ctx: any, planOverride: any?): (Folder, any)
	local old = root:FindFirstChild(DoorwayDress.FolderName)
	if old then
		old:Destroy()
	end
	local plan = planOverride or DoorwayPlan.build(ctx.layout)
	local off = ctx.off or 0
	local folder = Instance.new("Folder")
	folder.Name = DoorwayDress.FolderName
	local parts, guis = 0, 0
	local T = DoorwayPlan.FrameTube

	for _, f in plan.frames do
		local color = Palette[f.accent]
		local yaw = math.rad(f.yaw)
		local at = CFrame.new(f.x + off, 0, f.z) * CFrame.Angles(0, yaw, 0) -- local Z runs along the wall, X across it
		local model = Instance.new("Model")
		model.Name = f.id
		model:SetAttribute("Gate", f.gate)
		model:SetAttribute("Zone", f.zone)
		local depth = f.thick + 0.3
		local height = f.top - f.floorY
		for side, u in { -(f.width / 2 - T / 2), f.width / 2 - T / 2 } do
			decor(model, "Post" .. side, Vector3.new(depth, height, T), at * CFrame.new(0, f.floorY + height / 2, u), color, NEON)
			parts += 1
		end
		decor(model, "Lintel", Vector3.new(depth, T, f.width), at * CFrame.new(0, f.top - T / 2, 0), color, NEON)
		decor(model, "Threshold", Vector3.new(DoorwayPlan.StripAcross, 0.08, f.width - T * 2), at * CFrame.new(0, f.floorY + 0.27, 0), color, NEON)
		parts += 2
		model.Parent = folder
	end

	for _, h in plan.headers do
		local cf = CFrame.new(h.x + off, h.y, h.z) * CFrame.Angles(0, math.rad(h.yaw), 0)
		local beam = decor(folder, h.id, Vector3.new(h.d, h.h, h.w), cf, Palette.Ink, SMOOTH)
		beam:SetAttribute("Gate", h.gate)
		parts += 1
	end

	for _, s in plan.signs do
		local pos = Vector3.new(s.x + off, s.y, s.z)
		local part = SignPlate.make({
			parent = folder,
			name = s.id,
			cf = CFrame.lookAt(pos, pos + Vector3.new(s.dx, 0, s.dz)),
			area = { s.w, s.h },
			text = s.text,
			accent = Palette[s.accent],
			zone = s.standsIn,
			inset = 0,
		})
		part:SetAttribute("Gate", s.gate)
		part:SetAttribute("Beyond", s.beyond)
		local gui = part:FindFirstChildOfClass("SurfaceGui")
		if gui then
			gui.MaxDistance = DoorwayDress.SignDistance
		end
		parts += 1
		guis += 1
	end

	folder.Parent = root
	return folder, { frames = #plan.frames, headers = #plan.headers, signs = #plan.signs, parts = parts, guis = guis }
end

return DoorwayDress
