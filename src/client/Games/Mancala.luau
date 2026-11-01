--!nonstrict
-- Mancala board. Your pits are the bottom row and your store is on the
-- right; sowing runs left to right along the bottom, then back along the top.
-- Each pit draws its stones instead of a number.

local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local COLORS = {
	Wood = Color3.fromRGB(176, 120, 66),
	Pit = Color3.fromRGB(110, 70, 36),
	Mine = Color3.fromRGB(90, 200, 120),
	Theirs = Color3.fromRGB(90, 150, 240),
	Stones = {
		Color3.fromRGB(120, 200, 230),
		Color3.fromRGB(240, 240, 235),
		Color3.fromRGB(150, 220, 150),
		Color3.fromRGB(230, 150, 190),
		Color3.fromRGB(200, 170, 240),
	},
	StoneOutline = Color3.fromRGB(40, 30, 25),
	BoardRim = Color3.fromRGB(90, 56, 30),
	PitRim = Color3.fromRGB(70, 45, 20),
	Banner = Color3.fromRGB(40, 28, 18),
	Last = Color3.fromRGB(230, 200, 140),
	Draw = Color3.fromRGB(255, 255, 255),
	Capture = Color3.fromRGB(255, 120, 120),
}

-- Places `count` stones in a loose grid that fills the pit, packing tighter
-- as the pile grows. `aspect` is the pit's height / width.
local function layoutStones(holder: Frame, pool: { Frame }, count: number, aspect: number)
	local cols = math.max(1, math.ceil(math.sqrt(count / aspect)))
	local rows = math.max(1, math.ceil(count / cols))
	local cellW, cellH = 0.8 / cols, 0.8 / rows
	local size = math.min(cellW, cellH * aspect, 0.42)
	for n = 1, math.max(count, #pool) do
		local stone = pool[n]
		if n <= count then
			if not stone then
				stone = UI.make("Frame", {
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundColor3 = COLORS.Stones[(n * 7) % #COLORS.Stones + 1],
					Parent = holder,
				}, { UI.corner(999), UI.stroke(COLORS.StoneOutline, 1) })
				UI.make("UIAspectRatioConstraint", { AspectRatio = 1, Parent = stone })
				pool[n] = stone
			end
			local c = (n - 1) % cols
			local r = (n - 1) // cols
			-- A little fixed jitter so piles don't look like a spreadsheet.
			local jx = ((n * 37) % 11 - 5) / 100 * cellW
			local jy = ((n * 53) % 11 - 5) / 100 * cellH
			stone.Size = UDim2.fromScale(size, size / aspect)
			stone.Position = UDim2.fromScale(0.1 + (c + 0.5) * cellW + jx, 0.1 + (r + 0.5) * cellH + jy)
			stone.Visible = true
		elseif stone then
			stone.Visible = false
		end
	end
end

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local myPits = if you == 1 then { 1, 2, 3, 4, 5, 6 } else { 8, 9, 10, 11, 12, 13 }
		local theirPits = if you == 1 then { 13, 12, 11, 10, 9, 8 } else { 6, 5, 4, 3, 2, 1 }
		local myStore, theirStore = if you == 1 then 7 else 14, if you == 1 then 14 else 7

		local area = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			Parent = shell.body,
		})
		UI.make("UIAspectRatioConstraint", { AspectRatio = 1.8, Parent = area })

		-- No captions around the board: the plates' glow shows whose turn it is, and
		-- the colours tell the sides apart.
		local board = UI.make("Frame", {
			Position = UDim2.fromScale(0, 0),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = COLORS.Wood,
			Parent = area,
		}, { UI.corner(24), UI.stroke(COLORS.BoardRim, 4) })
		-- Each side tinted in its owner's color; the side whose turn it is glows.
		local theirTint = UI.make("Frame", {
			Size = UDim2.new(0.82, 0, 0.47, 0),
			Position = UDim2.fromScale(0.09, 0.02),
			BackgroundColor3 = COLORS.Theirs,
			BackgroundTransparency = 0.75,
			Parent = board,
		}, { UI.corner(16) })
		local myTint = UI.make("Frame", {
			Size = UDim2.new(0.82, 0, 0.47, 0),
			Position = UDim2.fromScale(0.09, 0.51),
			BackgroundColor3 = COLORS.Mine,
			BackgroundTransparency = 0.75,
			Parent = board,
		}, { UI.corner(16) })

		local cells: { [number]: TextButton } = {}
		local stonePools: { [number]: { Frame } } = {}
		local aspects: { [number]: number } = {}

		local function cell(i: number, pos: UDim2, size: UDim2, aspect: number): TextButton
			local b = UI.make("TextButton", {
				Position = pos,
				Size = size,
				BackgroundColor3 = COLORS.Pit,
				Text = "",
				AutoButtonColor = false,
				Parent = board,
			}, { UI.corner(999) })
			UI.stroke(COLORS.PitRim, 3).Parent = b
			cells[i] = b
			stonePools[i] = {}
			aspects[i] = aspect
			return b
		end

		-- Six pits between the two stores, wide enough to tap (44 px) on a phone in portrait.
		local pitW = 0.82 / 6
		for n = 1, 6 do
			local x = 0.09 + (n - 1) * pitW + pitW * 0.04
			cell(theirPits[n], UDim2.fromScale(x, 0.07), UDim2.fromScale(pitW * 0.92, 0.38), 1.45)
			local mine = cell(myPits[n], UDim2.fromScale(x, 0.55), UDim2.fromScale(pitW * 0.92, 0.38), 1.45)
			local pit = myPits[n]
			mine.Activated:Connect(function()
				if mine.Active then
					ctx.send({ pit = pit })
				end
			end)
		end
		cell(theirStore, UDim2.fromScale(0.015, 0.08), UDim2.fromScale(0.07, 0.84), 5)
		cell(myStore, UDim2.fromScale(0.915, 0.08), UDim2.fromScale(0.07, 0.84), 5)
		for _, i in { 7, 14 } do
			(cells[i]:FindFirstChildOfClass("UICorner") :: UICorner).CornerRadius = UDim.new(0, 18)
		end
		-- Stores are tinted like their side
		(cells[myStore]:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = COLORS.Mine;
		(cells[theirStore]:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = COLORS.Theirs

		-- Turn banner across the middle of the board
		local banner = UI.label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.36, 0.085), -- fits the gap between the two rows of pits
			BackgroundTransparency = 0.1,
			BackgroundColor3 = COLORS.Banner,
			Text = "",
			ZIndex = 6,
			MinTextSize = 16,
			MaxTextSize = 26,
			Parent = board,
		})
		UI.corner(999).Parent = banner

		local function centerOf(i: number): UDim2
			local b = cells[i]
			return UDim2.fromScale(b.Position.X.Scale + b.Size.X.Scale / 2, b.Position.Y.Scale + b.Size.Y.Scale / 2)
		end

		-- A short label that pops up over a pit or store and fades away.
		local function burst(i: number, text: string, color: Color3)
			local label = UI.label({
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = centerOf(i),
				Size = UDim2.fromScale(0.3, 0.16),
				Text = text,
				TextColor3 = color,
				TextStrokeTransparency = 0,
				ZIndex = 8,
				MinTextSize = 16,
				MaxTextSize = 34,
				Parent = board,
			})
			local scale = UI.make("UIScale", { Scale = 0.4, Parent = label })
			TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
			task.delay(0.9, function()
				TweenService:Create(label, TweenInfo.new(0.3), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
				task.delay(0.35, function()
					label:Destroy()
				end)
			end)
		end

		-- A stone that hops from one pit to another.
		local function hop(from: number, to: number, duration: number)
			local stone = UI.make("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = centerOf(from),
				Size = UDim2.fromScale(0.035, 0.06),
				BackgroundColor3 = COLORS.Stones[math.random(1, #COLORS.Stones)],
				ZIndex = 7,
				Parent = board,
			}, { UI.corner(999), UI.stroke(COLORS.StoneOutline, 1) })
			TweenService:Create(stone, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Position = centerOf(to) }):Play()
			task.delay(duration, function()
				stone:Destroy()
			end)
		end

		local shown: { number }? = nil -- pit counts currently drawn
		local queue: { any } = {}
		local animating = false

		local storeCounts: { [number]: TextLabel } = {}
		for _, i in { myStore, theirStore } do
			local count = UI.label({
				AnchorPoint = Vector2.new(0.5, 0),
				Position = UDim2.fromScale(0.5, 0.02),
				Size = UDim2.fromScale(1.4, 0.12),
				Text = "0",
				TextColor3 = if i == myStore then COLORS.Mine else COLORS.Theirs,
				ZIndex = 9,
				MinTextSize = 16,
				MaxTextSize = 28,
				Parent = cells[i],
			})
			count.TextStrokeTransparency = 0
			storeCounts[i] = count
		end

		local function draw(pits: { number })
			for i, b in cells do
				layoutStones(b :: any, stonePools[i], pits[i], aspects[i])
			end
			for i, label in storeCounts do
				label.Text = tostring(pits[i])
			end
		end

		local function lockInput()
			for _, b in cells do
				b.Active = false
			end
		end

		local function applyFinal(data: any)
			local pits = data.view.pits
			local ended = data.view.ended == true
			local myTurn = data.turn == you and not ended
			draw(pits)
			for i, b in cells do
				local playable = myTurn and table.find(myPits, i) ~= nil and pits[i] > 0
				b.Active = playable
				local stroke = b:FindFirstChildOfClass("UIStroke") :: UIStroke
				stroke.Color = if playable
					then UI.Colors.Accent
					elseif i == myStore then COLORS.Mine
					elseif i == theirStore then COLORS.Theirs
					elseif i == data.view.last then COLORS.Last
					else COLORS.PitRim
				stroke.Thickness = if playable then 4 else 3
			end
			if ended then
				local mine, theirs = pits[myStore], pits[theirStore]
				banner.Text = ("Game over · %d – %d"):format(mine, theirs)
				banner.TextColor3 = if mine > theirs then COLORS.Mine elseif mine < theirs then COLORS.Theirs else COLORS.Draw
				myTint.BackgroundTransparency = 0.8
				theirTint.BackgroundTransparency = 0.8
				shell:setTurn(nil, nil)
				shell:setStatus("Game over")
			else
				banner.Text = ""
				myTint.BackgroundTransparency = if myTurn then 0.45 else 0.8
				theirTint.BackgroundTransparency = if myTurn then 0.8 else 0.45
				shell:setTurn(data.turn, data.deadline)
			end
			shown = table.clone(pits)
		end

		-- Replays the move that turned `before` into the new state: stones
		-- leave the chosen pit and drop one by one, then a capture goes to the
		-- mover's store and, at the end of the game, each side's leftover
		-- stones go to their owner's store.
		local function animateMove(before: { number }, data: any)
			local pit = data.view.last
			local mover = if pit and pit <= 6 then 1 else 2
			local stones = if pit then before[pit] else 0
			if not pit or stones == 0 then
				return
			end
			lockInput()
			local myMove = mover == you
			local moverStore = if mover == 1 then 7 else 14
			local skip = if mover == 1 then 14 else 7
			local display = table.clone(before)
			display[pit] = 0
			draw(display)
			local step = math.min(0.12, 1.6 / stones)
			local pos = pit
			local from = pit
			for _ = 1, stones do
				repeat
					pos = pos % 14 + 1
				until pos ~= skip
				hop(from, pos, step)
				task.wait(step)
				display[pos] += 1
				layoutStones(cells[pos] :: any, stonePools[pos], display[pos], aspects[pos])
				Sfx.play("BrickPop", 0.25, 1.3 + math.random() * 0.3)
				from = pos
			end
			local final = data.view.pits
			-- Anything still different was a capture or the final sweep.
			local differs = false
			for i = 1, 14 do
				if display[i] ~= final[i] then
					differs = true
					break
				end
			end
			if pos == moverStore and data.turn == mover and not data.view.ended then
				burst(moverStore, "Go again!", if myMove then COLORS.Mine else COLORS.Theirs)
				Sfx.play("LevelUp", 0.5)
			end
			if differs then
				task.wait(0.25)
				local captured = data.view.captured
				local taken = {}
				if captured then
					taken[captured] = true
					taken[14 - captured] = true
				end
				for i = 1, 14 do
					if display[i] > final[i] and i ~= 7 and i ~= 14 then
						local store = if taken[i] then moverStore elseif i <= 6 then 7 else 14
						hop(i, store, 0.3)
					end
				end
				if captured then
					burst(captured, "Capture!", COLORS.Capture)
					Sfx.play("Collect", 0.6)
				end
				task.wait(0.32)
			end
		end

		local function run()
			animating = true
			while #queue > 0 do
				local data = table.remove(queue, 1)
				if shown and data.view.last then
					local changed = false
					for i = 1, 14 do
						if (shown :: { number })[i] ~= data.view.pits[i] then
							changed = true
							break
						end
					end
					if changed then
						animateMove(shown :: { number }, data)
					end
				end
				applyFinal(data)
			end
			animating = false
		end

		shell:setFooter("Most stones in your store wins. Ending in your store gives you another turn.")

		return {
			onState = function(data: any)
				table.insert(queue, data)
				if not animating then
					task.spawn(run)
				end
			end,
			destroy = function()
				table.clear(queue)
			end,
		}
	end,
}
