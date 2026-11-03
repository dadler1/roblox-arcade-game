-- Stages two cosmetics on a magenta wall for an icon screenshot (the recipe in cosmetic-icons.py, step 1).
-- Run with execute_luau in the Edit datamodel, then call `screen_capture` with
--   camera_position = [0, 5068.4, -187.94], look_at_position = [0, 5000, 0]
-- and feed the saved JPEG to cosmetic-icons.py. Afterwards run `cleanup()` (deletes Workspace.IconStage and puts the
-- camera FOV back). Written for the 2026-11-02 re-capture of the ten wave-1 icons.
--
-- Notes learned doing it:
--  * Pass two ids per shot: the first stands on the screen's left, the second on the right.
--  * Models are in ServerStorage.Assets.Cosmetics; an Accessory is wrapped in a Model so ScaleTo works.
--  * Models face -Z, so the camera sits at -Z; the 32 degree turn and the 20 degree tilt match wave 2.
--  * ContentProvider:PreloadAsync reports Failure for meshes that do render, so judge by the screenshot, not the
--    status. A mesh that really fails to load leaves its model invisible (ClawCrab and GumballSnail on 2026-11-02:
--    their Neon "Glow" part showed alone as a cyan disc).
--  * Neon "Glow" parts stay in the shot (a crown gem, a jetpack flame) as they did for wave 2.

local ContentProvider = game:GetService("ContentProvider")

local CENTER = Vector3.new(0, 5000, 0)
local TILT = math.rad(20)
local CELL = 35.8 -- studs: half the picture width at 200 studs with FOV 12 on a 1282x753 capture
local WIDTH = 30 -- an item's world-aligned width: 0.84 of its cell

local function extent(model: Model): (Vector3, Vector3)
	local mn, mx = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local h = p.Size / 2
			for sx = -1, 1, 2 do
				for sy = -1, 1, 2 do
					for sz = -1, 1, 2 do
						local w = p.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
						mn = Vector3.new(math.min(mn.X, w.X), math.min(mn.Y, w.Y), math.min(mn.Z, w.Z))
						mx = Vector3.new(math.max(mx.X, w.X), math.max(mx.Y, w.Y), math.max(mx.Z, w.Z))
					end
				end
			end
		end
	end
	return mn, mx
end

local function stage(ids: { string })
	local cosmetics = game.ServerStorage.Assets.Cosmetics
	local old = workspace:FindFirstChild("IconStage")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "IconStage"
	folder.Parent = workspace
	local camPos = CENTER + Vector3.new(0, 200 * math.sin(TILT), -200 * math.cos(TILT))
	local wall = Instance.new("Part")
	wall.Name = "Wall"
	wall.Anchored = true
	wall.Size = Vector3.new(500, 500, 1)
	wall.Material = Enum.Material.Neon
	wall.Color = Color3.fromRGB(255, 0, 255)
	wall.CFrame = CFrame.lookAt(CENTER + (CENTER - camPos).Unit * 25, camPos)
	wall.CastShadow = false
	wall.Parent = folder
	for i, id in ids do
		local src = cosmetics[id]
		local wrap = Instance.new("Model")
		wrap.Name = id
		for _, c in src:GetChildren() do
			if not src:IsA("Accessory") or c:IsA("BasePart") or c:IsA("Folder") or c:IsA("Model") then
				c:Clone().Parent = wrap
			end
		end
		for _, d in wrap:GetDescendants() do
			if d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Attachment") or d:IsA("Weld") or d:IsA("WeldConstraint") then
				d:Destroy()
			end
		end
		local first
		for _, d in wrap:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.CanCollide = false
				first = first or d
			end
		end
		wrap.PrimaryPart = wrap:FindFirstChild("Handle") or first
		wrap.Parent = folder
		wrap:PivotTo(CFrame.new(CENTER) * CFrame.Angles(0, math.rad(32), 0))
		local mn, mx = extent(wrap)
		wrap:ScaleTo(WIDTH / (mx.X - mn.X))
		mn, mx = extent(wrap)
		local screenX = (if i == 1 then 1 else -1) * CELL / 2 -- the camera looks along +Z: screen-left is +X
		wrap:PivotTo(wrap:GetPivot() + Vector3.new(screenX - (mn.X + mx.X) / 2, CENTER.Y - (mn.Y + mx.Y) / 2, CENTER.Z - (mn.Z + mx.Z) / 2))
	end
	local meshes = {}
	for _, d in folder:GetDescendants() do
		if d:IsA("MeshPart") then
			table.insert(meshes, d)
		end
	end
	ContentProvider:PreloadAsync(meshes)
	task.wait(1.5)
	workspace.CurrentCamera.FieldOfView = 12
	return "staged " .. table.concat(ids, ", ")
end

local function cleanup()
	local s = workspace:FindFirstChild("IconStage")
	if s then
		s:Destroy()
	end
	workspace.CurrentCamera.FieldOfView = 70
end

return { stage = stage, cleanup = cleanup }
