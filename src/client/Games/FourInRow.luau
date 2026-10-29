--!strict
-- Four in a Row. Tap a column to drop a disc. Red and blue discs in a warm
-- wood and gold frame.

local UI = require(script.Parent.Parent.UI)

local COLS, ROWS = 7, 6
local FRAME = Color3.fromRGB(190, 132, 58)
local EMPTY = Color3.fromRGB(70, 46, 26)
local DISC = { UI.Colors.Red, UI.Colors.Blue }

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local board = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = FRAME,
			Parent = shell.body,
		}, { UI.corner(14), UI.stroke(Color3.fromRGB(240, 200, 110), 4) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = COLS / ROWS, Parent = board })

		local discs: { [number]: Frame } = {}
		for r = 1, ROWS do
			for c = 1, COLS do
				local d = UI.make("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale((c - 0.5) / COLS, 1 - (r - 0.5) / ROWS),
					Size = UDim2.fromScale(0.8 / COLS, 0.8 / ROWS),
					BackgroundColor3 = EMPTY,
					Parent = board,
				}, { UI.corner(999), UI.stroke(Color3.fromRGB(120, 80, 30), 2) })
				discs[(r - 1) * COLS + c] = d
			end
		end
		local columns: { TextButton } = {}
		for c = 1, COLS do
			local col = UI.make("TextButton", {
				Text = "",
				BackgroundTransparency = 1,
				BackgroundColor3 = Color3.new(1, 1, 1),
				Size = UDim2.fromScale(1 / COLS, 1),
				Position = UDim2.fromScale((c - 1) / COLS, 0),
				ZIndex = 5,
				Parent = board,
			})
			col.MouseEnter:Connect(function()
				col.BackgroundTransparency = 0.88
			end)
			col.MouseLeave:Connect(function()
				col.BackgroundTransparency = 1
			end)
			col.Activated:Connect(function()
				ctx.send({ col = c })
			end)
			columns[c] = col
		end

		return {
			onState = function(data: any)
				local view = data.view
				local line: { [number]: boolean } = {}
				for _, i in view.line or {} do
					line[i] = true
				end
				for i, d in discs do
					local v = view.cells[i]
					d.BackgroundColor3 = if v == 0 then EMPTY else DISC[v]
					local stroke = d:FindFirstChildOfClass("UIStroke") :: UIStroke
					stroke.Color = if line[i] then Color3.new(1, 1, 1) elseif i == view.last then UI.Colors.Accent else Color3.fromRGB(120, 80, 30)
					stroke.Thickness = if line[i] or i == view.last then 4 else 2
				end
				shell:setTurn(data.turn, data.deadline)
				shell:setFooter(("You are %s. Connect four in any direction."):format(if you == 1 then "red" else "blue"))
			end,
			destroy = function() end,
		}
	end,
}
