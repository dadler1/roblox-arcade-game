--!nonstrict
-- Four in a Row. Tap a column to drop a disc. Red and blue discs in a warm
-- wood and gold frame.

local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local COLS, ROWS = 7, 6
local COLORS = {
	Frame = Color3.fromRGB(190, 132, 58),
	FrameRim = Color3.fromRGB(240, 200, 110),
	FrameShade = Color3.fromRGB(200, 190, 180),
	Empty = Color3.fromRGB(104, 70, 40),
	Hole = Color3.fromRGB(150, 104, 46),
	Shade = Color3.fromRGB(175, 175, 175),
	White = Color3.fromRGB(255, 255, 255),
}
local DISC = { UI.Colors.Red, UI.Colors.Blue }

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local board = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = COLORS.Frame,
			Parent = shell.body,
		}, { UI.corner(14), UI.stroke(COLORS.FrameRim, 4) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = COLS / ROWS, Parent = board })
		UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(COLORS.White, COLORS.FrameShade), Parent = board })

		local discs: { [number]: Frame } = {}
		for r = 1, ROWS do
			for c = 1, COLS do
				local d = UI.make("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale((c - 0.5) / COLS, 1 - (r - 0.5) / ROWS),
					Size = UDim2.fromScale(0.8 / COLS, 0.8 / ROWS),
					BackgroundColor3 = COLORS.Empty,
					Parent = board,
				}, { UI.corner(999), UI.stroke(COLORS.Hole, 2) })
				UI.make("UIGradient", { Rotation = 90, Color = ColorSequence.new(COLORS.White, COLORS.Shade), Parent = d })
				discs[(r - 1) * COLS + c] = d
			end
		end
		-- On your turn, hovering a column shows a see-through disc where yours would land.
		local myTurn = false
		local latestCells: { number }? = nil
		local ghost = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromScale(0.8 / COLS, 0.8 / ROWS),
			BackgroundColor3 = DISC[you] or DISC[1],
			BackgroundTransparency = 0.5,
			Visible = false,
			ZIndex = 4,
			Parent = board,
		}, { UI.corner(999), UI.stroke(COLORS.White, 2) })
		local function showGhost(c: number?)
			ghost.Visible = false
			local cells = latestCells
			if not c or not myTurn or not cells then
				return
			end
			for r = 1, ROWS do
				local i = (r - 1) * COLS + c
				if cells[i] == 0 then
					ghost.Position = discs[i].Position
					ghost.Visible = true
					return
				end
			end
		end

		local columns: { TextButton } = {}
		for c = 1, COLS do
			local col = UI.make("TextButton", {
				Text = "",
				BackgroundTransparency = 1,
				BackgroundColor3 = COLORS.White,
				Size = UDim2.fromScale(1 / COLS, 1),
				Position = UDim2.fromScale((c - 1) / COLS, 0),
				ZIndex = 5,
				Parent = board,
			})
			col.MouseEnter:Connect(function()
				col.BackgroundTransparency = 0.88
				showGhost(c)
			end)
			col.MouseLeave:Connect(function()
				col.BackgroundTransparency = 1
				showGhost(nil)
			end)
			col.Activated:Connect(function()
				ctx.send({ col = c })
			end)
			columns[c] = col
		end

		local previous: { number }? = nil
		local latest: any = nil
		local landing: { [number]: boolean } = {} -- slots with a disc still falling

		-- The winning four pulse gold for a few seconds.
		local pulsing = false
		local function pulseLine(cells: { number })
			if pulsing then
				return
			end
			pulsing = true
			local colours = { UI.Colors.Accent, DISC[1], DISC[2], COLORS.White }
			for k = 1, 20 do
				local bit = UI.make("Frame", {
					Position = UDim2.fromScale((k - 0.5) / 20, -0.05),
					Size = UDim2.fromOffset(8, 12),
					BackgroundColor3 = colours[k % #colours + 1],
					ZIndex = 8,
					Parent = board,
				})
				TweenService:Create(bit, TweenInfo.new(1.1 + (k % 4) * 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					Position = UDim2.fromScale((k - 0.5) / 20, 1.05),
					Rotation = 220,
				}):Play()
				task.delay(1.8, function()
					bit:Destroy()
				end)
			end
			task.spawn(function()
				for k = 1, 16 do
					for _, i in cells do
						local stroke = discs[i]:FindFirstChildOfClass("UIStroke") :: UIStroke
						stroke.Color = if k % 2 == 0 then UI.Colors.Accent else COLORS.White
						stroke.Thickness = if k % 2 == 0 then 6 else 4
					end
					task.wait(0.18)
				end
			end)
		end

		local function paint(view: any)
			local line: { [number]: boolean } = {}
			if not next(landing) then
				for _, i in view.line or {} do
					line[i] = true
				end
			end
			for i, d in discs do
				local v = view.cells[i]
				d.BackgroundColor3 = if v == 0 or landing[i] then COLORS.Empty else DISC[v]
				local stroke = d:FindFirstChildOfClass("UIStroke") :: UIStroke
				local settled = i == view.last and not landing[i]
				stroke.Color = if line[i] then COLORS.White elseif settled then UI.Colors.Accent else COLORS.Hole
				stroke.Thickness = if line[i] or settled then 4 else 2
			end
			if next(line) then
				Sfx.play("LevelUp", 0.6)
				pulseLine(view.line)
			end
		end

		-- Drops a disc from above the column into slot i, then repaints.
		local function drop(i: number, player: number)
			local slot = discs[i]
			local row = (i - 1) // COLS + 1
			local fallRows = ROWS - row + 1 -- rows between the top edge and the slot
			local duration = math.min(0.5, 0.16 + 0.05 * fallRows)
			landing[i] = true
			local falling = UI.make("Frame", {
				AnchorPoint = slot.AnchorPoint,
				Size = slot.Size,
				Position = UDim2.fromScale(slot.Position.X.Scale, -0.5 / ROWS),
				BackgroundColor3 = DISC[player],
				ZIndex = 3,
				Parent = board,
			}, { UI.corner(999), UI.stroke(COLORS.Hole, 2) })
			local fall = TweenService:Create(falling, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = slot.Position })
			fall:Play()
			fall.Completed:Wait()
			-- A small settle bounce
			local up = slot.Position - UDim2.fromScale(0, 0.12 / ROWS)
			local bounce = TweenService:Create(falling, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = up })
			bounce:Play()
			bounce.Completed:Wait()
			local settle = TweenService:Create(falling, TweenInfo.new(0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = slot.Position })
			settle:Play()
			settle.Completed:Wait()
			landing[i] = nil
			falling:Destroy()
			Sfx.play("BrickPop", 0.5, 0.75)
			paint(latest)
		end

		return {
			onState = function(data: any)
				local view = data.view
				latest = view
				latestCells = view.cells
				myTurn = data.turn == you
				ghost.Visible = false
				if previous then
					for i, v in view.cells do
						if v ~= 0 and previous[i] == 0 then
							task.spawn(drop, i, v)
						end
					end
				end
				previous = table.clone(view.cells)
				paint(view)
				shell:setTurn(data.turn, data.deadline)
				shell:setFooter(("You are %s. Connect four in any direction."):format(if you == 1 then "red" else "blue"))
			end,
			destroy = function() end,
		}
	end,
}
