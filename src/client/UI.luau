--!nonstrict
-- Small helpers for building UI in code, plus the shared look.

local UI = {}

UI.Colors = {
	Panel = Color3.fromRGB(28, 26, 38),
	PanelLight = Color3.fromRGB(44, 40, 58),
	Text = Color3.fromRGB(245, 240, 230),
	Muted = Color3.fromRGB(170, 165, 185),
	Accent = Color3.fromRGB(255, 196, 64),
	Good = Color3.fromRGB(90, 200, 120),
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

function UI.formatNumber(n: number): string
	local s = tostring(math.floor(n))
	local formatted = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if formatted:sub(1, 1) == "," then
		formatted = formatted:sub(2)
	end
	return formatted
end

return UI
