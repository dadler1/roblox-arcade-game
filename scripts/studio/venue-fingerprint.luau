-- Read-only fingerprint of Workspace.Venue, to prove a backup restore matches.
-- Run with execute_luau, datamodel_type "Edit", before saving a backup and again
-- after restoring one; the two strings must be equal. Changes nothing.
-- Returns "<descendants> parts=<n> stations=<n> hash=<h>".
local venue = workspace:FindFirstChild("Venue")
if not venue then
	return "no Workspace.Venue"
end

local CollectionService = game:GetService("CollectionService")
local parts, h = 0, 0
local names = {}
for _, d in venue:GetDescendants() do
	if d:IsA("BasePart") then
		parts += 1
	end
	table.insert(names, d:GetFullName() .. ":" .. d.ClassName)
end
table.sort(names)
for _, line in names do
	for i = 1, #line do
		h = (h * 31 + string.byte(line, i)) % 2147483629
	end
end

local stations = 0
for _, s in CollectionService:GetTagged("GameStation") do
	if s:IsDescendantOf(venue) then
		stations += 1
	end
end

return ("%d parts=%d stations=%d hash=%d"):format(#names, parts, stations, h)
