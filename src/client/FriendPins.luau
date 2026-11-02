--!nonstrict
-- The friendFinder perk (card cosmetic-perks): while it is on, each friend in the server who is out of view
-- gets a small pin at the edge of the screen, pointing their way, with their first letter. Friends only; it is
-- drawn only for the wearer; the server decides when the perk is on (PerkOn, set by PerkService).

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Perks = require(script.Parent.Perks)
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local cfg = Config.Perks.FriendPins

local FriendPins = {}

local friendOf: { [number]: boolean? } = {} -- cached IsFriendsWith answers (the call yields)
local pins: { [number]: Frame } = {}
local gui: ScreenGui? = nil

local function isFriend(other: Player): boolean
	local known = friendOf[other.UserId]
	if known == nil then
		friendOf[other.UserId] = false -- until the answer comes
		task.spawn(function()
			local ok, result = pcall(player.IsFriendsWith, player, other.UserId)
			-- A failed lookup is forgotten so it is asked again later, not cached as "not a friend".
			friendOf[other.UserId] = if ok then result == true else nil
		end)
		return false
	end
	return known
end

local function clearAll()
	for id, pin in pins do
		pin:Destroy()
		pins[id] = nil
	end
end

local function makePin(other: Player, parent: Instance): Frame
	local pin = UI.make("Frame", {
		Name = "Pin_" .. other.UserId,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(cfg.Size, cfg.Size),
		BackgroundColor3 = UI.Colors.Ink,
		Parent = parent,
	}, { UI.make("UICorner", { CornerRadius = UDim.new(1, 0) }), UI.stroke(UI.Colors.Text, 2) })
	UI.label({ Size = UDim2.fromScale(1, 1), Text = other.DisplayName:sub(1, 1):upper(), Font = UI.Font, MaxTextSize = 18, Parent = pin })
	return pin
end

local function update()
	local camera = workspace.CurrentCamera
	if not camera or not Perks.on("friendFinder") then
		clearAll()
		return
	end
	if not gui then
		gui = UI.make(
			"ScreenGui",
			{ Name = "FriendPins", ResetOnSpawn = false, DisplayOrder = 4, IgnoreGuiInset = true, Parent = player:WaitForChild("PlayerGui") }
		)
	end
	local layer = gui :: ScreenGui
	local view = camera.ViewportSize
	local center = view / 2
	local margin = cfg.EdgeMargin
	-- Keep pins clear of Roblox's top bar and, on a touch screen, of the thumbstick and jump zones along the bottom.
	local top = GuiService:GetGuiInset().Y + margin
	local bottom = margin + (if UserInputService.TouchEnabled then cfg.TouchBottom else 0)
	local halfW, halfH = center.X - margin, (view.Y - top - bottom) / 2
	local midY = top + halfH
	local used = 0
	local seen: { [number]: boolean } = {}
	for _, other in Players:GetPlayers() do
		if other ~= player and isFriend(other) and used < cfg.Max then
			local root = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
			if root then
				local screen, onScreen = camera:WorldToViewportPoint(root.Position)
				if not onScreen then
					-- Behind the camera the point is mirrored; flip it so the pin points the right way.
					local x, y = screen.X - center.X, screen.Y - center.Y
					if screen.Z < 0 then
						x, y = -x, -y
					end
					if x == 0 and y == 0 then
						y = 1
					end
					local scale = math.min(halfW / math.max(math.abs(x), 1e-3), halfH / math.max(math.abs(y), 1e-3))
					local pin = pins[other.UserId] or makePin(other, layer)
					pins[other.UserId] = pin
					pin.Position = UDim2.fromOffset(center.X + x * scale, midY + y * scale)
					seen[other.UserId] = true
					used += 1
				end
			end
		end
	end
	for id, pin in pins do
		if not seen[id] then
			pin:Destroy()
			pins[id] = nil
		end
	end
end

function FriendPins.start()
	RunService.RenderStepped:Connect(update)
	Players.PlayerRemoving:Connect(function(other)
		friendOf[other.UserId] = nil
	end)
end

return FriendPins
