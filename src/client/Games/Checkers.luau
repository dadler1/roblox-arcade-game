--!nonstrict
-- Checkers board. Each player sees their own pieces at the bottom.
-- Tap one of your pieces, then a highlighted square. Mid-jump-chain an
-- End turn button lets you stop jumping.

local Shared = game.ReplicatedStorage.Shared
local Rules = require(Shared.Rules.Checkers)
local TweenService = game:GetService("TweenService")

local Icons = require(script.Parent.Parent.Icons)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local COLORS = {
	Light = Color3.fromRGB(236, 222, 196),
	Dark = Color3.fromRGB(122, 78, 52),
	Piece = { Color3.fromRGB(205, 50, 50), Color3.fromRGB(40, 38, 46) },
	BoardBack = Color3.fromRGB(70, 44, 30),
	BoardRim = Color3.fromRGB(196, 136, 72),
	Target = Color3.fromRGB(90, 190, 110),
	Selected = Color3.fromRGB(220, 180, 60),
	Last = Color3.fromRGB(255, 220, 120),
	Outline = Color3.fromRGB(20, 20, 20),
	Shade = Color3.fromRGB(150, 150, 150),
	Ring = Color3.fromRGB(0, 0, 0),
	Highlight = Color3.fromRGB(255, 255, 255),
	Capture = Color3.fromRGB(255, 120, 90),
}

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local board = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = COLORS.BoardBack,
			Parent = shell.body,
		}, { UI.corner(8), UI.stroke(COLORS.BoardRim, 8) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = 1, Parent = board })

		local endTurn = UI.button({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -10),
			Size = UDim2.fromScale(0.34, 0.09),
			Text = "End turn",
			ZIndex = 5,
			Visible = false,
			Parent = board,
		}, function()
			ctx.send({ endTurn = true })
		end)

		local squares: { [number]: TextButton } = {}
		local pieces: { [number]: Frame } = {}
		local view: any = nil
		local turn = 1
		local selected: number? = nil

		local function screenPos(i: number): (number, number)
			local r, c = Rules.rc(i)
			if you == 2 then
				r, c = 9 - r, 9 - c
			end
			return r, c
		end

		local function currentState(): any
			return { board = view.board, turn = turn, lock = view.lock, quiet = 0, turnHadEvent = false, drawMoves = 40 }
		end

		local function refresh()
			if not view then
				return
			end
			local targets: { [number]: boolean } = {}
			local movable: { [number]: boolean } = {}
			if turn == you then
				for _, m in Rules.legal(currentState()) do
					movable[m.from] = true
					if m.from == selected then
						targets[m.to] = true
					end
				end
			end
			for i = 1, 64 do
				local sq = squares[i]
				local r, c = Rules.rc(i)
				local dark = (r + c) % 2 == 1
				local base = if dark then COLORS.Dark else COLORS.Light
				if targets[i] then
					base = COLORS.Target
				elseif i == selected then
					base = COLORS.Selected
				elseif view.last and (view.last.from == i or view.last.to == i) then
					base = base:Lerp(COLORS.Last, 0.35)
				end
				sq.BackgroundColor3 = base
				local v = view.board[i]
				local piece = pieces[i]
				piece.Visible = v ~= 0
				if v ~= 0 then
					piece.BackgroundColor3 = COLORS.Piece[Rules.owner(v)]
					local crown = piece:FindFirstChild("Crown") :: TextLabel
					crown.Visible = v >= 3
					local stroke = piece:FindFirstChildOfClass("UIStroke") :: UIStroke
					stroke.Color = if movable[i] then UI.Colors.Accent else COLORS.Outline
					stroke.Thickness = if movable[i] then 4 else 2
				end
			end
		end

		for i = 1, 64 do
			local r, c = screenPos(i)
			local sq = UI.make("TextButton", {
				Text = "",
				AutoButtonColor = false,
				BorderSizePixel = 0,
				Size = UDim2.fromScale(1 / 8, 1 / 8),
				Position = UDim2.fromScale((c - 1) / 8, (r - 1) / 8),
				Parent = board,
			})
			local piece = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.78, 0.78),
				Visible = false,
				Parent = sq,
			}, { UI.corner(999), UI.stroke(COLORS.Outline, 2) })
			-- Shading and an inner ring make the piece read as a real checker
			UI.make("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(COLORS.Highlight, COLORS.Shade),
				Parent = piece,
			})
			UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromScale(0.62, 0.62),
				BackgroundTransparency = 1,
				Parent = piece,
			}, { UI.corner(999), UI.stroke(COLORS.Ring, 2) }).Name =
				"Ring"
			UI.label({ Name = "Crown", Size = UDim2.fromScale(1, 1), Text = Icons.crown.glyph, TextColor3 = UI.Colors.Accent, Visible = false, Parent = piece })
			squares[i] = sq
			pieces[i] = piece
			sq.Activated:Connect(function()
				if not view or turn ~= you then
					return
				end
				local legal = Rules.legal(currentState())
				if selected then
					for _, m in legal do
						if m.from == selected and m.to == i then
							ctx.send({ from = selected, to = i })
							selected = nil
							return
						end
					end
				end
				selected = nil
				if view.lock then
					selected = view.lock
				else
					for _, m in legal do
						if m.from == i then
							selected = i
							break
						end
					end
				end
				refresh()
			end)
		end

		-- Slides the piece that just moved from its old square, and pops the
		-- captured piece's square.
		local lastShown: string? = nil
		local seenState = false -- the first state (joining) is drawn without animation
		local function animateLast()
			local last = view and view.last
			if not last then
				return
			end
			local key = last.from .. ">" .. last.to
			if key == lastShown then
				return
			end
			lastShown = key
			if not seenState then
				return
			end
			local target = pieces[last.to]
			local function centre(i: number): UDim2
				local sq = squares[i]
				return sq.Position + UDim2.fromScale(1 / 16, 1 / 16)
			end
			local ghost = target:Clone()
			ghost.Parent = board
			ghost.ZIndex = 4
			ghost.Size = UDim2.fromScale(0.78 / 8, 0.78 / 8)
			ghost.Position = centre(last.from)
			target.Visible = false
			local slide = TweenService:Create(ghost, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = centre(last.to) })
			slide:Play()
			slide.Completed:Once(function()
				ghost:Destroy()
				target.Visible = view.board[last.to] ~= 0
			end)
			Sfx.play("BrickPop", 0.4, 0.9)
			if last.cap then
				local ring = UI.make("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = centre(last.cap),
					Size = UDim2.fromScale(0.6 / 8, 0.6 / 8),
					BackgroundTransparency = 1,
					ZIndex = 5,
					Parent = board,
				}, { UI.corner(999), UI.stroke(COLORS.Capture, 4) })
				TweenService:Create(ring, TweenInfo.new(0.4), { Size = UDim2.fromScale(1.4 / 8, 1.4 / 8) }):Play()
				TweenService:Create(ring:FindFirstChildOfClass("UIStroke") :: UIStroke, TweenInfo.new(0.4), { Transparency = 1 }):Play()
				task.delay(0.45, function()
					ring:Destroy()
				end)
				Sfx.play("Collect", 0.5)
			end
		end

		-- Pieces each side has taken, from what's left on the board (12 each).
		local function capturedText(): string
			local left = { 0, 0 }
			for _, v in view.board do
				local o = Rules.owner(v)
				if o > 0 then
					left[o] += 1
				end
			end
			return ("Taken: you %d · them %d"):format(12 - left[3 - you], 12 - left[you])
		end

		return {
			onState = function(data: any)
				view = data.view
				turn = data.turn
				selected = if turn == you and view.lock then view.lock else nil
				endTurn.Visible = turn == you and view.lock ~= nil
				shell:setTurn(turn, data.deadline)
				shell:setFooter(
					if endTurn.Visible
						then "Keep jumping, or press End turn."
						else ("You are %s · %s"):format(if you == 1 then "red" else "black", capturedText())
				)
				refresh()
				animateLast()
				seenState = true
			end,
			destroy = function() end,
		}
	end,
}
