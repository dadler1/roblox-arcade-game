--!strict
-- Mancala board. Your pits are the bottom row and your store is on the
-- right; sowing runs left to right along the bottom, then back along the top.
-- Each pit draws its stones instead of a number.

local UI = require(script.Parent.Parent.UI)

local WOOD = Color3.fromRGB(176, 120, 66)
local PIT = Color3.fromRGB(110, 70, 36)
local MINE = Color3.fromRGB(90, 200, 120)
local THEIRS = Color3.fromRGB(90, 150, 240)
local STONE_COLORS = {
	Color3.fromRGB(120, 200, 230),
	Color3.fromRGB(240, 240, 235),
	Color3.fromRGB(150, 220, 150),
	Color3.fromRGB(230, 150, 190),
	Color3.fromRGB(200, 170, 240),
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
					BackgroundColor3 = STONE_COLORS[(n * 7) % #STONE_COLORS + 1],
					Parent = holder,
				}, { UI.corner(999), UI.stroke(Color3.fromRGB(40, 30, 25), 1) })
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
		local theirName = ctx.names[3 - you] or "Opponent"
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

		UI.label({
			Size = UDim2.fromScale(1, 0.1),
			Text = ("← %s's pits (they sow this way)"):format(theirName),
			TextColor3 = THEIRS,
			MaxTextSize = 20,
			Parent = area,
		})
		UI.label({
			Position = UDim2.fromScale(0, 0.9),
			Size = UDim2.fromScale(1, 0.1),
			Text = "Your pits: tap one to sow its stones this way →",
			TextColor3 = MINE,
			MaxTextSize = 20,
			Parent = area,
		})
		-- Store labels sit in the label rows at each end of the board.
		UI.label({ Size = UDim2.fromScale(0.13, 0.1), Text = "Their store", TextColor3 = THEIRS, Font = UI.BodyFont, TextXAlignment = Enum.TextXAlignment.Left, MaxTextSize = 16, Parent = area })
		UI.label({ Position = UDim2.fromScale(0.87, 0.9), Size = UDim2.fromScale(0.13, 0.1), Text = "Your store", TextColor3 = MINE, Font = UI.BodyFont, TextXAlignment = Enum.TextXAlignment.Right, MaxTextSize = 16, Parent = area })

		local board = UI.make("Frame", {
			Position = UDim2.fromScale(0, 0.11),
			Size = UDim2.fromScale(1, 0.78),
			BackgroundColor3 = WOOD,
			Parent = area,
		}, { UI.corner(24), UI.stroke(Color3.fromRGB(90, 56, 30), 4) })
		-- Each side tinted in its owner's color
		UI.make("Frame", { Size = UDim2.new(0.82, 0, 0.47, 0), Position = UDim2.fromScale(0.09, 0.02), BackgroundColor3 = THEIRS, BackgroundTransparency = 0.75, Parent = board }, { UI.corner(16) })
		UI.make("Frame", { Size = UDim2.new(0.82, 0, 0.47, 0), Position = UDim2.fromScale(0.09, 0.51), BackgroundColor3 = MINE, BackgroundTransparency = 0.75, Parent = board }, { UI.corner(16) })

		local cells: { [number]: TextButton } = {}
		local stonePools: { [number]: { Frame } } = {}
		local aspects: { [number]: number } = {}

		local function cell(i: number, pos: UDim2, size: UDim2, aspect: number): TextButton
			local b = UI.make("TextButton", {
				Position = pos,
				Size = size,
				BackgroundColor3 = PIT,
				Text = "",
				AutoButtonColor = false,
				Parent = board,
			}, { UI.corner(999) })
			UI.stroke(Color3.fromRGB(70, 45, 20), 3).Parent = b
			cells[i] = b
			stonePools[i] = {}
			aspects[i] = aspect
			return b
		end

		local pitW = 0.8 / 6
		for n = 1, 6 do
			local x = 0.1 + (n - 1) * pitW + pitW * 0.08
			cell(theirPits[n], UDim2.fromScale(x, 0.07), UDim2.fromScale(pitW * 0.84, 0.38), 1.45)
			local mine = cell(myPits[n], UDim2.fromScale(x, 0.55), UDim2.fromScale(pitW * 0.84, 0.38), 1.45)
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
		(cells[myStore]:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = MINE;
		(cells[theirStore]:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = THEIRS

		return {
			onState = function(data: any)
				local pits = data.view.pits
				local myTurn = data.turn == you
				for i, b in cells do
					layoutStones(b :: any, stonePools[i], pits[i], aspects[i])
					local playable = myTurn and table.find(myPits, i) ~= nil and pits[i] > 0
					b.Active = playable
					local stroke = b:FindFirstChildOfClass("UIStroke") :: UIStroke
					stroke.Color = if playable
						then UI.Colors.Accent
						elseif i == myStore then MINE
						elseif i == theirStore then THEIRS
						elseif i == data.view.last then Color3.fromRGB(230, 200, 140)
						else Color3.fromRGB(70, 45, 20)
					stroke.Thickness = if playable then 4 else 3
				end
				shell:setTurn(data.turn, data.deadline)
				shell:setFooter("Most stones in your store wins. Ending in your store gives you another turn.")
			end,
			destroy = function() end,
		}
	end,
}
