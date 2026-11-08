--!nonstrict
-- Mancala board. Your pits are the bottom row and your store is on the
-- right; sowing runs left to right along the bottom, then back along the top.
-- Each pit draws its stones instead of a number.

local Shared = game.ReplicatedStorage.Shared
local GameCopy = require(Shared.GameCopy)
local GameLayout = require(Shared.GameLayout)

local GameArt = require(script.Parent.Parent.GameArt)
local GameFx = require(script.Parent.Parent.GameFx)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

-- Colours come from the palette (UI.Colors); the stones are image art (GameArt, sheet boards).
local COLORS = {
	Wood = UI.Colors.Wood:Lerp(UI.Colors.White, 0.35),
	Mine = UI.Colors.Good,
	Theirs = UI.Colors.Blue,
	PebbleNames = { "pebbleCoral", "pebbleSun", "pebbleCyan", "pebbleLime", "pebbleMagenta", "pebblePurple" },
	Last = UI.Colors.Accent,
	Draw = UI.Colors.White,
	Capture = UI.Colors.Primary,
}
local PEBBLE = "boards"

-- Places `count` stones in a loose grid that fills the pit, packing tighter
-- as the pile grows. `aspect` is the pit's height / width.
local function layoutStones(holder: GuiObject, pool: { ImageLabel }, count: number, aspect: number)
	local cols = math.max(1, math.ceil(math.sqrt(count / aspect)))
	local rows = math.max(1, math.ceil(count / cols))
	local cellW, cellH = 0.8 / cols, 0.8 / rows
	local size = math.min(cellW, cellH * aspect, 0.42)
	for n = 1, math.max(count, #pool) do
		local stone = pool[n]
		if n <= count then
			if not stone then
				stone = GameArt.sprite(holder, PEBBLE, COLORS.PebbleNames[(n * 7) % #COLORS.PebbleNames + 1], {
					Name = "Stone",
					AnchorPoint = Vector2.new(0.5, 0.5),
					ZIndex = 3,
				})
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
			Name = "Board",
			Position = UDim2.fromScale(0, 0),
			Size = UDim2.fromScale(1, 1),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Parent = area,
		}, { UI.corner(20) })
		board:SetAttribute("IntendedOverlap", GameLayout.Reasons.board)
		GameArt.sprite(board, "boards", "tileLight", { Name = "Grain", Size = UDim2.fromScale(1, 1), ImageColor3 = COLORS.Wood, ZIndex = 1 })
		-- Each side tinted in its owner's color; the side whose turn it is glows. The columns are GameLayout.mancalaColumns: a store at
		-- each end and six pits between, all at least 44 px wide on the narrowest board.
		local cols = GameLayout.mancalaColumns()
		local rows = cols.rows
		local tintX = cols.margin + cols.store + cols.storeGap / 2
		local tintW = 1 - 2 * tintX
		local theirTint = UI.make("Frame", {
			Size = UDim2.new(tintW, 0, 0.47, 0),
			Position = UDim2.fromScale(tintX, 0.02),
			BackgroundColor3 = COLORS.Theirs,
			BackgroundTransparency = 0.75,
			ZIndex = 1,
			Parent = board,
		}, { UI.corner(16) })
		local myTint = UI.make("Frame", {
			Size = UDim2.new(tintW, 0, 0.47, 0),
			Position = UDim2.fromScale(tintX, 0.51),
			BackgroundColor3 = COLORS.Mine,
			BackgroundTransparency = 0.75,
			ZIndex = 1,
			Parent = board,
		}, { UI.corner(16) })

		local cells: { [number]: TextButton } = {}
		local stonePools: { [number]: { ImageLabel } } = {}
		local aspects: { [number]: number } = {}

		local function cell(i: number, pos: UDim2, size: UDim2, aspect: number): TextButton
			local b = UI.make("TextButton", {
				Name = "Pit" .. i,
				Position = pos,
				Size = size,
				BackgroundTransparency = 1,
				Text = "",
				AutoButtonColor = false,
				ZIndex = 2,
				Parent = board,
			}, { UI.corner(999) })
			GameArt.nine(b, "pit", { Name = "Hole", Size = UDim2.fromScale(1, 1), scale = 0.8, ZIndex = 1 })
			local stroke = UI.stroke(UI.Colors.Accent, 3)
			stroke.Transparency = 1
			stroke.Parent = b
			cells[i] = b
			stonePools[i] = {}
			aspects[i] = aspect
			return b
		end

		-- Six pits between the two stores, wide enough to tap (44 px) on a phone in portrait. A stone layout's aspect is height / width.
		local boardAspect = 1.8 -- the board's width / height (the UIAspectRatioConstraint on `area`)
		local pitAspect = rows.their.h / (cols.pit * boardAspect)
		local storeAspect = rows.store.h / (cols.store * boardAspect)
		for n = 1, 6 do
			local x = cols.pitX[n]
			cell(theirPits[n], UDim2.fromScale(x, rows.their.y), UDim2.fromScale(cols.pit, rows.their.h), pitAspect)
			local mine = cell(myPits[n], UDim2.fromScale(x, rows.mine.y), UDim2.fromScale(cols.pit, rows.mine.h), pitAspect)
			local pit = myPits[n]
			mine.Activated:Connect(function()
				if mine.Active then
					ctx.send({ pit = pit })
				end
			end)
		end
		cell(theirStore, UDim2.fromScale(cols.leftStoreX, rows.store.y), UDim2.fromScale(cols.store, rows.store.h), storeAspect)
		cell(myStore, UDim2.fromScale(cols.rightStoreX, rows.store.y), UDim2.fromScale(cols.store, rows.store.h), storeAspect)
		for _, i in { 7, 14 } do
			(cells[i]:FindFirstChildOfClass("UICorner") :: UICorner).CornerRadius = UDim.new(0, 18)
		end -- Stores are tinted like their side
		(cells[myStore]:FindFirstChild("Hole") :: ImageLabel).ImageColor3 = UI.Colors.White:Lerp(COLORS.Mine, 0.35);
		(cells[theirStore]:FindFirstChild("Hole") :: ImageLabel).ImageColor3 = UI.Colors.White:Lerp(COLORS.Theirs, 0.35)

		-- Turn banner across the middle of the board
		local banner = UI.label({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.36, 0.085), -- fits the gap between the two rows of pits
			BackgroundTransparency = 0.1,
			BackgroundColor3 = UI.Colors.Ink,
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
			GameFx.tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			local b = cells[i]
			GameArt.burst(
				board,
				b.AbsolutePosition.X - board.AbsolutePosition.X + b.AbsoluteSize.X / 2,
				b.AbsolutePosition.Y - board.AbsolutePosition.Y + b.AbsoluteSize.Y / 2,
				{ "shardSun", "shardCoral", "spark" },
				8,
				16
			)
			task.delay(0.9, function()
				GameFx.tween(label, 0.3, { TextTransparency = 1, TextStrokeTransparency = 1 })
				task.delay(0.35, function()
					label:Destroy()
				end)
			end)
		end

		-- A stone that hops from one pit to another.
		local function hop(from: number, to: number, duration: number)
			local stone = GameArt.sprite(board, PEBBLE, COLORS.PebbleNames[math.random(1, #COLORS.PebbleNames)], {
				Name = "Hop",
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = centerOf(from),
				Size = UDim2.fromScale(0.04, 0.07),
				ZIndex = 7,
			})
			stone:SetAttribute("IntendedOverlap", "a stone in flight")
			GameFx.tween(stone, duration, { Position = centerOf(to) }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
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
				Position = UDim2.fromScale(cols.count.x, cols.count.y),
				Size = UDim2.fromScale(cols.count.w, cols.count.h),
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
				stroke.Color = if playable then UI.Colors.Accent else COLORS.Last
				stroke.Transparency = if playable or i == data.view.last then 0 else 1
			end
			if ended then
				local mine, theirs = pits[myStore], pits[theirStore]
				banner.Text = ("%d to %d"):format(mine, theirs)
				banner.TextColor3 = if mine > theirs then COLORS.Mine elseif mine < theirs then COLORS.Theirs else COLORS.Draw
				myTint.BackgroundTransparency = 0.8
				theirTint.BackgroundTransparency = 0.8
				shell:setTurn(nil, nil)
			else
				banner.Text = ""
				myTint.BackgroundTransparency = if myTurn then 0.45 else 0.8
				theirTint.BackgroundTransparency = if myTurn then 0.8 else 0.45
				shell:setTurn(data.turn, data.deadline)
			end
			banner.Visible = banner.Text ~= ""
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
			if not pit or stones == 0 or UI.reducedMotion() then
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
				burst(moverStore, GameCopy.mancala.goAgain, if myMove then COLORS.Mine else COLORS.Theirs)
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
					burst(captured, GameCopy.mancala.capture, COLORS.Capture)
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

		shell:setFooter(GameCopy.mancala.hint)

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
