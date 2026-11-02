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
local MAX_OVERHANG = 0.5 -- a shell may be this much wider than its Body (VR2 acceptance)
local POD_FROM = 12 -- a racing Body this wide (the 4-seat rig) takes two rigs side by side
local POD_WIDTH = 8 -- one rig per this much Body width

function VenueKit.folder(): Instance?
	return ServerStorage:FindFirstChild("ArcadeKit")
end

function VenueKit.template(name: string): Model?
	local folder = VenueKit.folder()
	local found = folder and folder:FindFirstChild(name)
	return if found and found:IsA("Model") then found else nil
end

-- The looks a cabinet can take, so a bank of one game is not a row of clones. Every one has a real
-- marquee (the game's name goes there), a screen bezel and a closed back; a station takes one by its
-- number. The first entry of each pool is the default (`templateFor`).
local UPRIGHT_LOOKS = { "CabinetUpright", "CabinetUpright_pastel", "CabinetB", "Fighter" }
local WIDE_LOOKS = { "CabinetWide", "CabinetWide_pastel" }
local RACER_LOOKS = { "RacingRig", "RacingRig_pastel" }

local function pool(gameType: string, bodyWidth: number): { string }?
	if RACERS[gameType] then
		return RACER_LOOKS
	end
	if Config.GameNames[gameType] == nil then
		return nil
	end
	return if bodyWidth >= WIDE_FROM then WIDE_LOOKS else UPRIGHT_LOOKS
end

function VenueKit.templateFor(gameType: string, bodyWidth: number): string?
	local looks = pool(gameType, bodyWidth)
	return looks and looks[1]
end

-- The template for the `index`th station of a game: it walks the pool, and `shift` offsets the start so
-- neighbouring games do not line up on the same look.
function VenueKit.variantFor(gameType: string, bodyWidth: number, index: number, shift: number?): string?
	local looks = pool(gameType, bodyWidth)
	return looks and looks[(index + (shift or 0) - 1) % #looks + 1]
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
			local offset = d.CFrame.Position - centre
			local rotation = d.CFrame.Rotation
			d.Size = d.Size * factor
			d.CFrame = CFrame.new(centre + offset * factor) * rotation
		end
	end
end

-- Where the glass of each look sits, measured with raycasts down the middle of the template: the screen
-- is the recessed band between the control deck and the marquee, and `depth` is how far behind the
-- frontmost point of the shell the glass lies (as a fraction of the shell's depth). The generator's
-- own part names are not trusted for this: its "screen bezel" part is often a strip up at the marquee.
local SCREEN_HEIGHT = 0.62 -- centre of the glass as a fraction of the shell's height
local SCREEN_TALL = 0.22 -- and its height
local SCREEN_WIDE = 0.6 -- its width as a fraction of the shell's width
local SCREEN_DEPTH = {
	CabinetUpright = 0.46,
	CabinetUpright_pastel = 0.53,
	CabinetB = 0.52,
	Fighter = 0.46,
	CabinetWide = 0.46,
	CabinetWide_pastel = 0.45,
	RacingRig = 0.58,
	RacingRig_pastel = 0.66,
}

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
function VenueKit.place(
	templateName: string,
	parent: Instance,
	floorPoint: Vector3,
	facing: CFrame,
	height: number,
	maxWidth: number?,
	lookup: ((string) -> Model?)?
): Model?
	local find = lookup or VenueKit.template
	local template = find(templateName)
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
	-- Uniform scale to the Body's height, but never wider than the Body allows.
	local factor = height / size.Y
	if maxWidth then
		factor = math.min(factor, maxWidth / math.max(size.X, size.Z))
	end
	scaleAbout(shell, centre, factor)
	-- The mesh's front is -Z, a station's is +Z: turn it half way round, then move it onto the floor point.
	local turn = facing.Rotation * CFrame.Angles(0, math.pi, 0)
	for _, d in shell:GetDescendants() do
		if d:IsA("BasePart") then
			local rel = d.CFrame.Position - centre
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

-- The extents of a shell in `frame`'s space (the frame's +Z is the front), as lo and hi corners.
function VenueKit.extents(shell: Instance, frame: CFrame): (Vector3, Vector3)
	local lo = Vector3.new(math.huge, math.huge, math.huge)
	local hi = -lo
	for _, d in shell:GetDescendants() do
		if d:IsA("BasePart") then
			local half = d.Size / 2
			for _, sx in { -1, 1 } do
				for _, sy in { -1, 1 } do
					for _, sz in { -1, 1 } do
						local p = frame:PointToObjectSpace(d.CFrame:PointToWorldSpace(Vector3.new(half.X * sx, half.Y * sy, half.Z * sz)))
						lo = Vector3.new(math.min(lo.X, p.X), math.min(lo.Y, p.Y), math.min(lo.Z, p.Z))
						hi = Vector3.new(math.max(hi.X, p.X), math.max(hi.Y, p.Y), math.max(hi.Z, p.Z))
					end
				end
			end
		end
	end
	return lo, hi
end

local MARQUEE_MIN_HEIGHT = 0.11 -- of the shell's height
local ADVANCE = 0.55 -- the Arcade font's character width as a fraction of its line height (measured in Studio)

-- How a name is set on a marquee `w` x `h` studs: one line, or two lines when splitting at a space gives bigger
-- letters. Returns the text to show (with a newline for two lines) and the height of one line in studs.
function VenueKit.fitText(text: string, w: number, h: number): (string, number)
	local best = math.min(h, w / (math.max(#text, 1) * ADVANCE))
	local shown, longest = text, #text
	for i = 1, #text do
		if string.sub(text, i, i) == " " then
			local a, b = string.sub(text, 1, i - 1), string.sub(text, i + 1)
			local width = math.max(#a, #b, 1)
			local line = math.min(h / 2, w / (width * ADVANCE))
			-- bigger letters win; at equal size the more even split (the shorter longest line) does
			if line > best * 1.05 or (shown ~= text and math.abs(line - best) < 1e-9 and width < longest) then
				best, shown, longest = line, a .. "\n" .. b, width
			end
		end
	end
	return shown, best
end

-- Puts `text` on the marquee of `shell`: a thin dark panel laid on the surface the player sees, with the
-- name in the arcade font. `frame` is the shell's frame (+Z is the front) and lo / hi its extents there
-- (VenueKit.extents). The name goes on the part of the marquee band that is nearest the front: the
-- generator's own part names are not reliable ("screen bezel" is often a strip in front of "marquee"),
-- so look at where the parts are. The band is the top fifth of the shell, and a part must span most of
-- its width. Returns the panel, or nil if no ray found a surface.
function VenueKit.marquee(shell: Model, frame: CFrame, lo: Vector3, hi: Vector3, text: string, glow: Color3): Part?
	local inWorld, found = pcall(shell.IsDescendantOf, shell, workspace) -- (Lune tests have no world: the call fails)
	if not (inWorld and found) then
		-- A venue is built before it is parented into the world, and rays only hit the world: note what is
		-- needed and let VenueKit.finishMarquees (called once the venue is in the workspace) place the panel.
		shell:SetAttribute("MarqueeText", text)
		shell:SetAttribute("MarqueeGlow", glow)
		shell:SetAttribute("MarqueeFrame", frame)
		shell:SetAttribute("MarqueeLo", lo)
		shell:SetAttribute("MarqueeHi", hi)
		return nil
	end
	local size = hi - lo
	local sign, nearest = nil, -math.huge
	for _, d in shell:GetDescendants() do
		if d:IsA("BasePart") then
			local c = frame:PointToObjectSpace(d.CFrame.Position)
			local top = c.Y > lo.Y + size.Y * 0.8
			local wide = math.max(d.Size.X, d.Size.Z) > size.X * 0.7
			if top and wide and c.Z > nearest then
				sign, nearest = d, c.Z
			end
		end
	end
	sign = sign or partNamed(shell, "marquee")
	if not sign then
		return nil
	end
	-- The generated meshes are rounded and slanted, and the generator's part boxes do not follow them,
	-- so a SurfaceGui on a part face is often buried in the mesh. The name goes on a thin panel laid on
	-- the surface the player actually sees: found with a ray from the front at the marquee's height.
	local signAt = frame:PointToObjectSpace(sign.CFrame.Position)
	local origin = frame * Vector3.new(signAt.X, signAt.Y, hi.Z + 3)
	for _, d in shell:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanQuery = true
		end
	end
	local ok, hit = pcall(function() -- (no raycasting outside Studio: Lune tests get no panel)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { shell }
		return workspace:Raycast(origin, -frame.ZVector * (size.Z + 6), params)
	end)
	for _, d in shell:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanQuery = false
		end
	end
	if not ok or not hit then
		return nil
	end
	local front = frame.ZVector
	local normal = if hit.Normal:Dot(front) > 0.5 then hit.Normal else front
	local panel = Instance.new("Part")
	panel.Name = "MarqueePanel"
	panel.Anchored = true
	panel.CanCollide = false
	panel.CanQuery = false
	panel.CanTouch = false
	panel.Massless = true
	panel.Material = Enum.Material.SmoothPlastic
	panel.Color = Color3.fromRGB(14, 12, 24)
	-- (a generated "marquee" part can be a thin strip: the panel is never less than a ninth of the shell tall)
	panel.Size =
		Vector3.new(math.min(sign.Size.X, size.X * 0.92) * 0.92, math.max(math.min(sign.Size.Y, size.Y * 0.24) * 0.9, size.Y * MARQUEE_MIN_HEIGHT), 0.05)
	panel.CFrame = CFrame.lookAt(hit.Position + normal * 0.03, hit.Position + normal * 2)
	panel.Parent = shell
	local shown, line = VenueKit.fitText(text, panel.Size.X, panel.Size.Y)
	panel:SetAttribute("LineHeight", line) -- studs: what the marquee's letters are (their capitals are about 0.7 of it)
	screenText(panel, Enum.NormalId.Front, shown, glow, Color3.fromRGB(14, 12, 24))
	return panel
end

-- Places the marquee panels that were deferred while their venue was not yet in the workspace (see
-- VenueKit.marquee). Returns how many panels were placed.
function VenueKit.finishMarquees(root: Instance): number
	local placed = 0
	for _, d in root:GetDescendants() do
		if d:IsA("Model") and string.sub(d.Name, 1, 5) == "Shell" and d:GetAttribute("MarqueeText") ~= nil then
			local text, glow, frame, lo, hi =
				d:GetAttribute("MarqueeText"),
				d:GetAttribute("MarqueeGlow"),
				d:GetAttribute("MarqueeFrame"),
				d:GetAttribute("MarqueeLo"),
				d:GetAttribute("MarqueeHi")
			for _, name in { "MarqueeText", "MarqueeGlow", "MarqueeFrame", "MarqueeLo", "MarqueeHi" } do
				d:SetAttribute(name, nil)
			end
			if VenueKit.marquee(d, frame, lo, hi, text, glow) then
				placed += 1
			end
		end
	end
	return placed
end

-- Skins the two stations that have no Body (Basket Toss and Bagel Tennis): the mesh is a visual shell over
-- the builder's own parts, which keep their sizes, positions and collisions (they go invisible, or dark for
-- the shooting mat). Returns the shell, or nil if the template or the station's parts are missing.
-- Basket Toss: the HoopMachine stands where the hoop is, inside the station's footprint (7.5 behind the
-- origin). Bagel Tennis: the AirHockey table covers the table's top.
local HOOP = { template = "HoopMachine", height = 12, setBack = 3.3 } -- the live machine is 12.6 tall; its footprint reaches 7.5 behind the origin
local TABLE = { template = "AirHockey", height = 6 }
local HIDDEN_HOOP = { Backboard = true, Hoop = true, HoopPost = true, Marquee = true, HoopFloor = true }
local HIDDEN_TABLE = { TableBase = true, TableTop = true }

function VenueKit.skin(station: Model, gameType: string, glow: Color3, lookup: ((string) -> Model?)?): Model?
	local find = lookup or VenueKit.template
	local floorPoint, facing, spec
	if gameType == "BasketToss" then
		spec = HOOP
		local cage = station:FindFirstChild("HoopCage")
		if not cage or not cage:IsA("BasePart") then
			return nil
		end
		local origin = cage.CFrame * CFrame.new(0, -cage.Size.Y / 2, 0) -- the station's origin, on the floor
		facing = origin.Rotation
		floorPoint = (origin * CFrame.new(0, 0, -spec.setBack)).Position
	elseif gameType == "SpellVolley" then
		spec = TABLE
		local base = station:FindFirstChild("TableBase")
		if not base or not base:IsA("BasePart") then
			return nil
		end
		facing = base.CFrame.Rotation
		floorPoint = base.CFrame.Position - Vector3.new(0, base.Size.Y / 2, 0)
	else
		return nil
	end
	if not find(spec.template) then
		return nil
	end
	for _, child in station:GetChildren() do
		if child.Name == "Shell" then
			child:Destroy()
		end
	end
	local shell = VenueKit.place(spec.template, station, floorPoint, facing, spec.height, nil, find)
	if not shell then
		return nil
	end
	shell:SetAttribute("Look", spec.template)
	local hidden = if gameType == "BasketToss" then HIDDEN_HOOP else HIDDEN_TABLE
	for _, d in station:GetChildren() do
		if d:IsA("BasePart") and hidden[d.Name] then
			d.Transparency = 1 -- the part stays (same size, same place, same collision); only its look goes
		elseif d:IsA("BasePart") and d.Name == "HoopCage" then
			d.Color = Color3.fromRGB(22, 18, 40) -- the shooting mat
		end
	end
	if gameType == "BasketToss" then
		local frame = CFrame.new(floorPoint) * facing.Rotation -- +Z toward the shooter, like a Body's frame
		local lo, hi = VenueKit.extents(shell, frame)
		VenueKit.marquee(shell, frame, lo, hi, string.upper(Config.GameNames[gameType] or gameType), glow)
	end
	return shell
end

-- Dresses one station model (the one Venue.cabinet / Venue.racingRig built) with its shell. `glow` is the
-- game's identity colour for the marquee. Returns the shell, or nil if there is no template or no Body.
function VenueKit.dress(station: Model, gameType: string, glow: Color3, index: number?, shift: number?, lookup: ((string) -> Model?)?): Model?
	local find = lookup or VenueKit.template
	local body = station:FindFirstChild("Body")
	if not body or not body:IsA("BasePart") then
		return nil
	end
	local name = VenueKit.variantFor(gameType, body.Size.X, index or 1, shift)
	if not name or not find(name) then
		name = VenueKit.templateFor(gameType, body.Size.X)
	end
	if not name or not find(name) then
		return nil
	end
	local floorPoint = body.CFrame.Position - Vector3.new(0, body.Size.Y / 2, 0)
	-- A station built by Venue.cabinet may already wear the AO1 shell: ours replaces it, never doubles it.
	for _, child in station:GetChildren() do
		if string.sub(child.Name, 1, 5) == "Shell" then
			child:Destroy()
		end
	end
	-- A 16-wide racing station seats four: two rigs of two seats each stand side by side, so it is not one small
	-- rig in front of a row of four stools. Every other station wears one shell.
	local pods = if RACERS[gameType] and body.Size.X >= POD_FROM then math.floor(body.Size.X / POD_WIDTH) else 1
	local shell, first
	local made = {}
	for k = 1, pods do
		local along = (k - (pods + 1) / 2) * (body.Size.X / pods)
		local at = floorPoint + body.CFrame.RightVector * along
		local width = if pods > 1 then body.Size.X / pods - MAX_OVERHANG else body.Size.X + MAX_OVERHANG
		local pod = VenueKit.place(name, station, at, body.CFrame.Rotation, body.Size.Y, width, find)
		if not pod then
			for _, m in made do
				m:Destroy()
			end
			return nil
		end
		pod.Name = if k == 1 then "Shell" else "Shell" .. k
		pod:SetAttribute("Look", name)
		table.insert(made, pod)
		first = first or pod
		shell = shell or pod
	end
	-- The old look goes; Body stays (collidable, invisible), and so do the seats and the Screen part.
	body.Transparency = 1
	for _, d in station:GetChildren() do
		if d:IsA("BasePart") and (d.Name == "Marquee" or d.Name == "Panel" or d.Name == "Dash" or d.Name == "Glow") then
			d:Destroy()
		end
	end
	local lo, hi = VenueKit.extents(first, body.CFrame) -- the Screen part follows the first rig's glass
	local size = hi - lo
	local screen = station:FindFirstChild("Screen")
	if screen and screen:IsA("BasePart") then
		local depth = SCREEN_DEPTH[name] or 0.5
		screen.Size = Vector3.new(size.X * SCREEN_WIDE, size.Y * SCREEN_TALL, 0.1)
		screen.CFrame = body.CFrame * CFrame.new((lo.X + hi.X) / 2, lo.Y + size.Y * SCREEN_HEIGHT, hi.Z - size.Z * depth + 0.08)
	end
	for _, pod in made do
		local plo, phi = VenueKit.extents(pod, body.CFrame)
		VenueKit.marquee(pod, body.CFrame, plo, phi, string.upper(Config.GameNames[gameType] or gameType), glow)
	end
	return shell
end

return VenueKit
