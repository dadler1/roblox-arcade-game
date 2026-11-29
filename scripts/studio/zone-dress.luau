-- Run in the Edit datamodel (MODE "apply" or "check"): applies the zone dress of R-0063 (server/ZonePropDress, from
-- Shared/ZonePropPlan) to the saved Workspace.Venue. Safe to run again: the dress replaces what it made before.
-- It requires fresh clones of both modules, so an earlier require in this Studio session is not reused.
-- Export the venue backup afterwards; save the place (publishing stays Daniel's).
local MODE = ... or "check"

local venue = workspace:FindFirstChild("Venue")
if not venue then
	return "no Workspace.Venue"
end

local lines = {}
if MODE == "apply" then
	local temp = Instance.new("Folder")
	temp.Name = "ZoneDressTemp"
	temp.Parent = game:GetService("ServerStorage")
	local ok, err = pcall(function()
		local plan = game.ReplicatedStorage.Shared.ZonePropPlan:Clone()
		plan.Parent = temp
		local dress = game:GetService("ServerScriptService").Server.ZonePropDress:Clone()
		dress.Parent = temp
		local result = require(dress).dress(venue, { off = venue:GetAttribute("OffsetX") or 0 })
		table.insert(
			lines,
			("applied: tables %d, cafe %s, food walls %d, party cabinets %d, video stools %d"):format(
				result.tables,
				tostring(result.cafe),
				result.foodWalls,
				result.partyCabinets,
				result.videoStools
			)
		)
	end)
	temp:Destroy()
	if not ok then
		return "failed: " .. tostring(err)
	end
end

local parts, lights, emitters = 0, 0, 0
local boards = {}
for _, d in venue:GetDescendants() do
	if d:IsA("BasePart") then
		parts += 1
	elseif d:IsA("Light") then
		lights += 1
	elseif d:IsA("ParticleEmitter") then
		emitters += 1
	end
	if d:IsA("Model") and d:FindFirstChild("TableTop") and d:GetAttribute("GameType") then
		local display, tent = d:FindFirstChild("BoardDisplay"), d:FindFirstChild("TableTent")
		table.insert(boards, ("%s board %d tent %d"):format(d.Name, display and #display:GetChildren() or 0, tent and #tent:GetChildren() or 0))
	end
end
table.sort(boards)
table.insert(lines, ("venue: %d parts, %d lights, %d emitters, %d board tables"):format(parts, lights, emitters, #boards))
table.insert(lines, table.concat(boards, "; "))
for _, folder in venue:GetDescendants() do
	if folder.Name == "ZonePropDress" then
		local n = 0
		for _, d in folder:GetDescendants() do
			if d:IsA("BasePart") then
				n += 1
			end
		end
		table.insert(lines, folder:GetFullName() .. " parts " .. n)
	end
end
return table.concat(lines, "\n")
