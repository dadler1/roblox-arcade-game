--!nonstrict
-- Dresses the venue's stations with the generated mesh templates in
-- ServerStorage.ArcadeKit (docs/arcade-redesign.md, stages VR2 and VR4). A
-- template is a Model of MeshParts that Studio's generate_mesh made with named
-- parts ("body", "marquee", "screen bezel", ...) whose front faces -Z. The
-- station keeps its invisible, collidable Body and its Screen part (the regulars'
-- and the games' contract); the mesh is a scaled, anchored, non-colliding shell
-- standing on the floor, and the Screen part is moved onto the shell's screen.
-- If a template is missing the station is left as it is, so a venue built
-- without the kit still works.
--
-- Templates are measured, not assumed: the generator ignores the requested
-- proportions, so each shell is scaled uniformly to the Body's height.

local ServerStorage = game:GetService("ServerStorage")

local Config = require(game.ReplicatedStorage.Shared.Config)

local VenueKit = {}

-- Which template a station uses: by game type, and by how wide its Body is.
local RACERS = { MountainRacers = true }
local WIDE_FROM = 6.5 -- a Body this wide (two-seat cabinets) takes the wide shell

function VenueKit.folder(): Instance?
	return ServerStorage:FindFirstChild("ArcadeKit")
end

function VenueKit.template(name: string): Model?
	local folder = VenueKit.folder()
	local found = folder and folder:FindFirstChild(name)
	return if found and found:IsA("Model") then found else nil
end

function VenueKit.templateFor(gameType: string, bodyWidth: number): string?
	if RACERS[gameType] then
		return "RacingRig"
	end
	if Config.GameNames[gameType] == nil then
		return nil
	end
	return if bodyWidth >= WIDE_FROM then "CabinetWide" else "CabinetUpright"
end

-- The box that holds every part of a model, as { min, max } corners (the templates are axis aligned).
local function bounds(model: Instance): (Vector3, Vector3)
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = -lo
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local half = d.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local p = d.CFrame:PointToWorldSpace(Vector3.new(half.X * sx, half.Y * sy, half.Z * sz))
						lo = Vector3.new(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
						hi = Vector3.new(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
					end
				end
			end
		end
	end
	return lo, hi
end
VenueKit.bounds = bounds

-- Scales every part of a model about a point by `factor` (Size scales the mesh too).
local function scaleAbout(model: Instance, centre: Vector3, factor: number)
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			local offset = d.Position - centre
			local rotation = d.CFrame.Rotation
			d.Size = d.Size * factor
			d.CFrame = CFrame.new(centre + offset * factor) * rotation
		end
	end
end

local function partNamed(model: Instance, word: string): BasePart?
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and string.find(string.lower(d.Name), word, 1, true) then
			return d
		end
	end
	return nil
end

-- A copy of the template, uniformly scaled to `height`, anchored and inert, standing on the floor with its
-- bottom centre at `floorPoint` and its front facing the +Z of `facing` (a CFrame's rotation).
function VenueKit.place(templateName: string, parent: Instance, floorPoint: Vector3, facing: CFrame, height: number): Model?
	local template = VenueKit.template(templateName)
	if not template then
		return nil
	end
	local shell = template:Clone()
	shell.Name = "Shell"
	for _, d in shell:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Tool") then
			d:Destroy()
		end
	end
	local lo, hi = bounds(shell)
	local size = hi - lo
	if size.Y <= 0 then
		shell:Destroy()
		return nil
	end
	local centre = Vector3.new((lo.X + hi.X) / 2, lo.Y, (lo.Z + hi.Z) / 2)
	scaleAbout(shell, centre, height / size.Y)
	-- The mesh's front is -Z, a station's is +Z: turn it half way round, then move it onto the floor point.
	local turn = facing.Rotation * CFrame.Angles(0, math.pi, 0)
	for _, d in shell:GetDescendants() do
		if d:IsA("BasePart") then
			local rel = d.Position - centre
			d.CFrame = CFrame.new(floorPoint) * turn * CFrame.new(rel) * d.CFrame.Rotation
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
		end
	end
	shell.Parent = parent
	return shell
end

local function screenText(target: BasePart, face: Enum.NormalId, text: string, color: Color3, background: Color3)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "KitSign"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = math.min(40, 600 / math.max(target.Size.X, target.Size.Y))
	gui.LightInfluence = 0
	gui.Parent = target
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = background
	label.Text = text
	label.TextScaled = true
	label.Font = Enum.Font.Arcade
	label.TextColor3 = color
	label.Parent = gui
end

-- Dresses one station model (the one Venue.cabinet / Venue.racingRig built) with its shell. `glow` is the
-- game's identity colour for the marquee. Returns the shell, or nil if there is no template or no Body.
function VenueKit.dress(station: Model, gameType: string, glow: Color3): Model?
	local body = station:FindFirstChild("Body")
	if not body or not body:IsA("BasePart") then
		return nil
	end
	local name = VenueKit.templateFor(gameType, body.Size.X)
	if not name or not VenueKit.template(name) then
		return nil
	end
	local floorPoint = body.Position - Vector3.new(0, body.Size.Y / 2, 0)
	local shell = VenueKit.place(name, station, floorPoint, body.CFrame.Rotation, body.Size.Y)
	if not shell then
		return nil
	end
	-- The old look goes; Body stays (collidable, invisible), and so do the seats and the Screen part.
	body.Transparency = 1
	for _, d in station:GetChildren() do
		if d:IsA("BasePart") and (d.Name == "Marquee" or d.Name == "Panel" or d.Name == "Glow") then
			d:Destroy()
		end
	end
	local bezel = partNamed(shell, "screen bezel")
	local screen = station:FindFirstChild("Screen")
	if bezel and screen and screen:IsA("BasePart") then
		-- The screen sits on the front face of the bezel, inset to the opening.
		local front = bezel.CFrame:PointToWorldSpace(Vector3.new(0, 0, -bezel.Size.Z / 2 - 0.03))
		screen.Size = Vector3.new(bezel.Size.X * 0.7, bezel.Size.Y * 0.62, 0.1)
		screen.CFrame = CFrame.new(front) * body.CFrame.Rotation
	end
	local marquee = partNamed(shell, "marquee")
	if marquee then
		marquee.Material = Enum.Material.Neon
		screenText(marquee, Enum.NormalId.Front, string.upper(Config.GameNames[gameType] or gameType), glow, Color3.fromRGB(14, 12, 24))
	end
	return shell
end

return VenueKit
