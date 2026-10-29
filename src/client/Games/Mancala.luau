--!strict
-- Mancala board. Your pits are the bottom row and your store is on the
-- right; sowing runs left to right along the bottom, then back along the top.

local UI = require(script.Parent.Parent.UI)

local WOOD = Color3.fromRGB(176, 120, 66)
local PIT = Color3.fromRGB(110, 70, 36)

return {
	mount = function(shell: any, ctx: any)
		local you = ctx.you
		local myPits = if you == 1 then { 1, 2, 3, 4, 5, 6 } else { 8, 9, 10, 11, 12, 13 }
		local theirPits = if you == 1 then { 13, 12, 11, 10, 9, 8 } else { 6, 5, 4, 3, 2, 1 }
		local myStore, theirStore = if you == 1 then 7 else 14, if you == 1 then 14 else 7

		local board = UI.make("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = WOOD,
			Parent = shell.body,
		}, { UI.corner(24), UI.stroke(Color3.fromRGB(90, 56, 30), 4) })
		UI.make("UIAspectRatioConstraint", { AspectRatio = 2.2, Parent = board })

		local cells: { [number]: TextButton } = {}
		local function cell(i: number, pos: UDim2, size: UDim2): TextButton
			local b = UI.make("TextButton", {
				Position = pos,
				Size = size,
				BackgroundColor3 = PIT,
				Text = "4",
				Font = UI.Font,
				TextScaled = true,
				TextColor3 = Color3.fromRGB(255, 240, 210),
				AutoButtonColor = false,
				Parent = board,
			}, { UI.corner(999), UI.padding(10) })
			cells[i] = b
			return b
		end

		local pitW = 0.8 / 6
		for n = 1, 6 do
			local x = 0.1 + (n - 1) * pitW + pitW * 0.08
			cell(theirPits[n], UDim2.fromScale(x, 0.08), UDim2.fromScale(pitW * 0.84, 0.38))
			local mine = cell(myPits[n], UDim2.fromScale(x, 0.54), UDim2.fromScale(pitW * 0.84, 0.38))
			local pit = myPits[n]
			mine.Activated:Connect(function()
				ctx.send({ pit = pit })
			end)
		end
		cell(theirStore, UDim2.fromScale(0.015, 0.1), UDim2.fromScale(0.07, 0.8))
		cell(myStore, UDim2.fromScale(0.915, 0.1), UDim2.fromScale(0.07, 0.8))
		for _, i in { 7, 14 } do
			cells[i]:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 18)
		end

		return {
			onState = function(data: any)
				local pits = data.view.pits
				local myTurn = data.turn == you
				for i, b in cells do
					b.Text = tostring(pits[i])
					local base = PIT
					if i == data.view.last then
						base = Color3.fromRGB(150, 100, 50)
					end
					if myTurn and table.find(myPits, i) and pits[i] > 0 then
						base = Color3.fromRGB(70, 140, 80)
					end
					b.BackgroundColor3 = base
				end
				shell:setTurn(data.turn, data.deadline)
				shell:setFooter(("Store: you %d, them %d. Land in your store for another turn."):format(pits[myStore], pits[theirStore]))
			end,
			destroy = function() end,
		}
	end,
}
