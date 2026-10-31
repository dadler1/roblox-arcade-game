--!nonstrict
-- Small helpers for building UI in code, plus the shared look.

local ContentProvider = game:GetService("ContentProvider")

local UI = {}

UI.Colors = {
	Panel = Color3.fromRGB(28, 26, 38),
	PanelLight = Color3.fromRGB(44, 40, 58),
	Text = Color3.fromRGB(245, 240, 230),
	Muted = Color3.fromRGB(170, 165, 185),
	Accent = Color3.fromRGB(255, 196, 64),
	Good = Color3.fromRGB(90, 200, 120),
	OnGood = Color3.fromRGB(10, 40, 20), -- text on a Good background
	Bad = Color3.fromRGB(230, 80, 80),
	Red = Color3.fromRGB(225, 55, 55),
	Blue = Color3.fromRGB(50, 120, 235),
}

UI.Font = Enum.Font.FredokaOne
UI.BodyFont = Enum.Font.GothamMedium

function UI.make(className: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(className)
	if props then
		for k, v in props do
			if k ~= "Parent" then
				(inst :: any)[k] = v
			end
		end
	end
	if children then
		for _, child in children do
			child.Parent = inst
		end
	end
	if props and props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

function UI.corner(radius: number?): UICorner
	return UI.make("UICorner", { CornerRadius = UDim.new(0, radius or 12) })
end

function UI.stroke(color: Color3?, thickness: number?): UIStroke
	return UI.make("UIStroke", { Color = color or Color3.fromRGB(80, 74, 100), Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

function UI.padding(px: number): UIPadding
	local u = UDim.new(0, px)
	return UI.make("UIPadding", { PaddingTop = u, PaddingBottom = u, PaddingLeft = u, PaddingRight = u })
end

function UI.label(props: { [string]: any }): TextLabel
	local base = {
		BackgroundTransparency = 1,
		Font = UI.Font,
		TextColor3 = UI.Colors.Text,
		TextScaled = true,
	}
	for k, v in props do
		if k ~= "MaxTextSize" then
			base[k] = v
		end
	end
	local label = UI.make("TextLabel", base)
	UI.make("UITextSizeConstraint", { MaxTextSize = props.MaxTextSize or 40, Parent = label })
	return label
end

function UI.button(props: { [string]: any }, onClick: (() -> ())?): TextButton
	local base = {
		BackgroundColor3 = UI.Colors.Accent,
		Font = UI.Font,
		TextColor3 = Color3.fromRGB(40, 30, 10),
		TextScaled = true,
		AutoButtonColor = true,
	}
	for k, v in props do
		if k ~= "MaxTextSize" then
			base[k] = v
		end
	end
	local button = UI.make("TextButton", base, { UI.corner(10) })
	UI.make("UITextSizeConstraint", { MaxTextSize = props.MaxTextSize or 26, Parent = button })
	UI.make(
		"UIPadding",
		{ PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4), Parent = button }
	)
	if onClick then
		button.Activated:Connect(onClick)
	end
	return button
end

-- A centered modal panel that stays usable on phones: it fills most of a
-- small screen and caps its size on large ones.
function UI.panel(parent: Instance, name: string, maxSize: Vector2, aspect: number?): Frame
	local frame = UI.make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.92, 0.88),
		BackgroundColor3 = UI.Colors.Panel,
		Parent = parent,
	}, { UI.corner(16), UI.stroke(), UI.padding(12) })
	UI.make("UISizeConstraint", { MaxSize = maxSize, Parent = frame })
	if aspect then
		UI.make("UIAspectRatioConstraint", { AspectRatio = aspect, Parent = frame })
	end
	return frame
end

-- An item's icon on a soft rarity glow, or a rarity-coloured placeholder
-- with the kind name while the icon is missing or loading.
function UI.itemArt(item: any, rarityColor: Color3, size: number): Frame
	local art = UI.make("Frame", {
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = rarityColor,
		BackgroundTransparency = 0.7,
	}, { UI.corner(12) })
	local placeholder = UI.label({
		Size = UDim2.fromScale(1, 1),
		Text = item.kind,
		TextColor3 = UI.Colors.Text,
		Font = UI.BodyFont,
		MaxTextSize = 16,
		Parent = art,
	})
	if item.icon then
		local image = UI.make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = item.icon, Visible = false, Parent = art })
		-- The placeholder stays until the icon has loaded, and for good if it fails.
		task.spawn(function()
			ContentProvider:PreloadAsync({ image }, function(_, status)
				if image.Parent then
					local loaded = status == Enum.AssetFetchStatus.Success
					image.Visible = loaded
					placeholder.Visible = not loaded
				end
			end)
		end)
	end
	return art
end

-- A prize tile (UI.TILE_HEIGHT tall): a rarity stroke, the item's art
-- (UI.itemArt), the name on up to 2 lines, and an optional state pill
-- ("Equipped ✓", "Owned ✓" or "Use in Emotes").
UI.TILE_HEIGHT = 136

function UI.itemTile(item: any, rarityColor: Color3, pill: string?, pillGood: boolean?): Frame
	local tile = UI.make("Frame", { BackgroundColor3 = UI.Colors.PanelLight }, { UI.corner(8), UI.stroke(rarityColor, 2) })
	local art = UI.itemArt(item, rarityColor, 72)
	art.AnchorPoint = Vector2.new(0.5, 0)
	art.Position = UDim2.new(0.5, 0, 0, 4)
	art.Parent = tile
	UI.label({
		Position = UDim2.new(0, 4, 0, 78),
		Size = UDim2.new(1, -8, 0, 34),
		Text = item.name,
		TextWrapped = true,
		Font = UI.BodyFont,
		MaxTextSize = 16,
		Parent = tile,
	})
	if pill then
		local p = UI.label({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -4),
			Size = UDim2.new(1, -8, 0, 20),
			BackgroundTransparency = 0,
			BackgroundColor3 = if pillGood then UI.Colors.Good else UI.Colors.Panel,
			TextColor3 = if pillGood then UI.Colors.OnGood else UI.Colors.Text,
			Text = pill,
			Font = UI.BodyFont,
			MaxTextSize = 16,
			Parent = tile,
		})
		UI.corner(8).Parent = p
	end
	return tile
end

function UI.formatNumber(n: number): string
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if formatted:sub(1, 1) == "," then
		formatted = formatted:sub(2)
	end
	return formatted
end

return UI
