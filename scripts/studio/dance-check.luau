-- Numbers for the Show Lounge's dancers (card dance-floor-life). Run with execute_luau in the SERVER datamodel of a playtest with
-- PreviewRedesign on, about 15 seconds after joining. Returns one string: the DanceService facts, then every dancer that overlaps a solid
-- part of the venue (the dancers should overlap nothing).
local dev = game.ServerStorage:FindFirstChild("DevCommands")
local out = { dev and dev:Invoke("dance") or "no DevCommands" }
local folder = workspace:FindFirstChild("Dancers")
if not folder then
	return "no Workspace.Dancers"
end
local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.FilterDescendantsInstances = { folder }
local overlaps = 0
for _, model in folder:GetChildren() do
	local p = model.HumanoidRootPart.Position
	for _, part in workspace:GetPartBoundsInBox(CFrame.new(p.X, p.Y + 0.5, p.Z), Vector3.new(3.4, 5, 3.4), params) do
		if part.Name ~= "Floor" and part.Transparency < 1 and part ~= workspace.Terrain then
			overlaps += 1
			table.insert(out, model.Name .. " overlaps " .. part:GetFullName())
		end
	end
end
table.insert(out, "overlaps " .. overlaps)
return table.concat(out, "\n")
