--!nonstrict
-- Four in a Row (card games-ui-overhaul, GS2). Tap a column to drop a disc. A blue plastic board with image-art holes and red and
-- blue discs (GameArt, sheet boards). A press (finger or mouse) on a column shows a see-through disc where yours would land; the
-- winning four get a steady glow with one chase along the line.

local Shared = game.ReplicatedStorage.Shared
local GameCopy = require(Shared.GameCopy)
local GameLayout = require(Shared.GameLayout)

local GameArt = require(script.Parent.Parent.GameArt)
local GameFx = require(script.Parent.Parent.GameFx)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local COLS, ROWS = 7, 6
local DISC = { "discRed", "discBlue" }
local BOARD_TINT = UI.Colors.Blue

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local board = UI.make("Frame", {
			Name = "Board",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Parent = shell.body,
		})
		board:SetAttribute("IntendedOverlap", GameLayout.Reasons.board)
		UI.make("UIAspectRatioConstraint", { AspectRatio = COLS / ROWS, Parent = board })
		GameArt.nine(board, "plate", { Name = "BoardPlastic", Size = UDim2.fromScale(1, 1), tint = BOARD_TINT, scale = 1.3, ZIndex = 1 })

		-- slot centres in board fractions
		local function centre(r: number, c: number): UDim2
			return UDim2.fromScale((c - 0.5) / COLS, 1 - (r - 0.5) / ROWS)
		end
		local slotSize = UDim2.fromScale(0.94 / COLS, 0.94 / ROWS)

		local holes: { [number]: ImageLabel } = {}
		local discs: { [number]: ImageLabel } = {}
		local glows: { [number]: ImageLabel } = {}
		for r = 1, ROWS do
			for c = 1, COLS do
				local i = (r - 1) * COLS + c
				holes[i] = GameArt.sprite(board, "boards", "holeEmpty", {
					Name = "Hole" .. i,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = centre(r, c),
					Size = slotSize,
					ZIndex = 1,
				})
				discs[i] = GameArt.sprite(board, "boards", "discRed", {
					Name = "Disc" .. i,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = centre(r, c),
					Size = slotSize,
					Visible = false,
					ZIndex = 2,
				})
				local glow = GameArt.sprite(board, "common", "ringGlow", {
					Name = "Glow" .. i,
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = centre(r, c),
					Size = UDim2.fromScale(1.08 / COLS, 1.08 / ROWS),
					ImageColor3 = UI.Colors.Accent,
					Visible = false,
					ZIndex = 4,
				})
				glow:SetAttribute("IntendedOverlap", "win line glow over the discs")
				glows[i] = glow
			end
		end

		-- On your turn, pressing a column shows a see-through disc where yours would land.
		local myTurn = false
		local latestCells: { number }? = nil
		local ghost = GameArt.sprite(board, "boards", DISC[you] or DISC[1], {
			Name = "Ghost",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = slotSize,
			ImageTransparency = 0.5,
			Visible = false,
			ZIndex = 3,
		})
		ghost:SetAttribute("IntendedOverlap", "ghost disc preview")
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

		for c = 1, COLS do
			local col = UI.make("TextButton", {
				Name = "Column" .. c,
				Text = "",
				BackgroundTransparency = 1,
				Size = UDim2.fromScale(1 / COLS, 1),
				Position = UDim2.fromScale((c - 1) / COLS, 0),
				ZIndex = 5,
				Parent = board,
			})
			col.MouseEnter:Connect(function()
				showGhost(c)
			end)
			col.MouseLeave:Connect(function()
				showGhost(nil)
			end)
			col.InputBegan:Connect(function(input: InputObject)
				if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
					showGhost(c)
				end
			end)
			col.InputEnded:Connect(function()
				showGhost(nil)
			end)
			col.Activated:Connect(function()
				ctx.send({ col = c })
			end)
		end

		local previous: { number }? = nil
		local latest: any = nil
		local landing: { [number]: boolean } = {} -- slots with a disc still falling
		local celebrated = false

		-- The winning four: a steady glow on each, plus one chase along the line, and a burst of confetti sprites.
		local function winLine(cells: { number })
			if celebrated then
				return
			end
			celebrated = true
			Sfx.play("LevelUp", 0.6)
			for k, i in cells do
				glows[i].Visible = true
				if not UI.reducedMotion() then
					task.delay((k - 1) * 0.12, function()
						if glows[i]:IsDescendantOf(game) then
							glows[i].Size = UDim2.fromScale(0.9 / COLS, 0.9 / ROWS)
							GameFx.tween(glows[i], 0.25, { Size = UDim2.fromScale(1.08 / COLS, 1.08 / ROWS) }, Enum.EasingStyle.Back)
						end
					end)
				end
			end
			if not UI.reducedMotion() then
				local names = { "confettiPink", "confettiLime", "confettiCyan" }
				for k = 1, 18 do
					local bit = GameArt.sprite(board, "common", names[k % #names + 1], {
						Position = UDim2.fromScale((k - 0.5) / 18, -0.08),
						Size = UDim2.fromOffset(14, 14),
						Rotation = (k * 37) % 360,
						ZIndex = 8,
					})
					bit:SetAttribute("IntendedOverlap", "confetti over the play area")
					GameFx.tween(
						bit,
						1.1 + (k % 4) * 0.15,
						{ Position = UDim2.fromScale((k - 0.5) / 18, 1.05), Rotation = bit.Rotation + 220 },
						Enum.EasingStyle.Quad,
						Enum.EasingDirection.In
					)
					task.delay(1.6, function()
						bit:Destroy()
					end)
				end
			end
		end

		local function paint(view: any)
			for i, d in discs do
				local v = view.cells[i]
				d.Visible = v ~= 0 and not landing[i]
				if v ~= 0 then
					GameArt.setSprite(d, "boards", DISC[v])
				end
			end
			if view.line and not next(landing) then
				winLine(view.line)
			end
		end

		-- Drops a disc from above the column into slot i, then repaints.
		local function drop(i: number, player: number)
			local slot = discs[i]
			local row = (i - 1) // COLS + 1
			local fallRows = ROWS - row + 1 -- rows between the top edge and the slot
			local duration = math.min(0.5, 0.16 + 0.05 * fallRows)
			landing[i] = true
			slot.Visible = false
			local falling = GameArt.sprite(board, "boards", DISC[player], {
				Name = "Falling",
				AnchorPoint = slot.AnchorPoint,
				Size = slot.Size,
				Position = UDim2.fromScale(slot.Position.X.Scale, -0.5 / ROWS),
				ZIndex = 3,
			})
			falling:SetAttribute("IntendedOverlap", "the falling disc")
			local fall = GameFx.tween(falling, duration, { Position = slot.Position }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			if fall then
				fall.Completed:Wait()
				-- A small settle bounce
				local bounce = GameFx.tween(falling, 0.07, { Position = slot.Position - UDim2.fromScale(0, 0.12 / ROWS) })
				if bounce then
					bounce.Completed:Wait()
				end
				local settle = GameFx.tween(falling, 0.07, { Position = slot.Position }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				if settle then
					settle.Completed:Wait()
				end
			end
			landing[i] = nil
			falling:Destroy()
			Sfx.play("BrickPop", 0.5, 0.75)
			GameArt.burst(
				board,
				slot.AbsolutePosition.X - board.AbsolutePosition.X + slot.AbsoluteSize.X / 2,
				slot.AbsolutePosition.Y - board.AbsolutePosition.Y + slot.AbsoluteSize.Y * 0.8,
				{ "puff" },
				3,
				12
			)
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
				shell:setFooter(GameCopy.fourInRow.hint)
			end,
			destroy = function() end,
		}
	end,
}
