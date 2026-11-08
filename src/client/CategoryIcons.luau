--!nonstrict
-- The five category icons of the Style (Customize) window's rail, drawn in code like DrawnIcons (card style-menu-tabs): a paw, a top
-- hat, a backpack, two footprints and a smiley, as solid shapes on a 20 unit grid in the button's text colour, with the small
-- details (hat band, pocket, eyes) in `detail`, the button's own fill. Each is one Frame (`size` px square); no text, no emoji,
-- nothing that moves. Named by the Catalog kind, so the rail asks for `CategoryIcons.draw(parent, item.kind, ...)`.
-- (its own tiny constructor, like DrawnIcons: it must not require UI)

local function make(className: string, props: { [string]: any }, children: { Instance }?): any
	local instance = Instance.new(className)
	local parent = props.Parent
	for key, value in props do
		if key ~= "Parent" then
			instance[key] = value
		end
	end
	if children then
		for _, child in children do
			child.Parent = instance
		end
	end
	instance.Parent = parent
	return instance
end

local CategoryIcons = {}

-- The kinds `draw` knows (a spec lists them and compares them with CustomizeFilter.Kinds).
CategoryIcons.Kinds = { "Pet", "Hat", "Back", "Animation", "Emote" }

function CategoryIcons.draw(parent: Instance, kind: string, size: number, color: Color3, detail: Color3): Frame
	local icon = make("Frame", { Name = "Icon_" .. kind, Size = UDim2.fromOffset(size, size), BackgroundTransparency = 1, Active = false, Parent = parent })
	local u = size / 20
	-- a rounded block: centre, size and corner radius in grid units; radius w/2 or more makes a pill or a disc
	local function block(name: string, cx: number, cy: number, w: number, h: number, radius: number, rotation: number?, tint: Color3?)
		local part = make("Frame", {
			Name = name,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(cx * u, cy * u),
			Size = UDim2.fromOffset(w * u, h * u),
			Rotation = rotation or 0,
			BackgroundColor3 = tint or color,
			BorderSizePixel = 0,
			Active = false,
			Parent = icon,
		}, { make("UICorner", { CornerRadius = UDim.new(0, math.max(1, radius * u)) }) })
		-- the parts of one drawn shape overlap on purpose (a hat's band on its crown, a pocket on the pack)
		part:SetAttribute("IntendedOverlap", "icon art: the parts of one drawn shape")
	end
	if kind == "Pet" then
		-- a paw: a wide pad and four toes
		block("Pad", 10, 13.2, 10.4, 8, 4)
		block("ToeL", 3.8, 8.4, 4.4, 5.2, 2.2, -14)
		block("ToeML", 7.7, 4.8, 4.6, 5.6, 2.3, -6)
		block("ToeMR", 12.3, 4.8, 4.6, 5.6, 2.3, 6)
		block("ToeR", 16.2, 8.4, 4.4, 5.2, 2.2, 14)
	elseif kind == "Hat" then
		-- a top hat: crown, wide brim, and a band in the detail colour
		block("Crown", 10, 8.4, 10, 11, 2)
		block("Brim", 10, 14.6, 18, 3.6, 1.8)
		block("Band", 10, 11.9, 10, 2.2, 0, 0, detail)
	elseif kind == "Back" then
		-- a backpack: a carry loop, the body and a pocket
		block("Loop", 10, 3.2, 6.4, 4.6, 2.3)
		block("LoopHole", 10, 3.6, 3, 2.6, 1.3, 0, detail)
		block("Body", 10, 11.2, 14, 15.2, 5)
		block("Pocket", 10, 14.6, 8.6, 5, 2, 0, detail)
		block("Flap", 10, 8.6, 14, 1.8, 0, 0, detail)
	elseif kind == "Animation" then
		-- two shoe prints, one a step ahead of the other: a sole and a toe cap each
		block("SoleL", 6.2, 13.2, 6, 8.4, 3, -10)
		block("ToeL", 5.4, 7.6, 6.8, 4.2, 2.1, -10)
		block("SoleR", 13.8, 9.6, 6, 8.4, 3, 10)
		block("ToeR", 14.6, 4, 6.8, 4.2, 2.1, 10)
	elseif kind == "Emote" then
		-- a smiley: a face, two eyes and a smile (a flat bar and two turned ends)
		block("Face", 10, 10, 18, 18, 9)
		block("EyeL", 6.9, 8, 2.8, 3.6, 1.4, 0, detail)
		block("EyeR", 13.1, 8, 2.8, 3.6, 1.4, 0, detail)
		block("Smile", 10, 14, 6, 2, 1, 0, detail)
		block("CornerL", 6.7, 12.8, 3, 2, 1, 50, detail)
		block("CornerR", 13.3, 12.8, 3, 2, 1, -50, detail)
	end
	return icon
end

return CategoryIcons
