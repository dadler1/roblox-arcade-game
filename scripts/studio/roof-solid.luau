-- Makes the roof solid in the saved venue (execute_luau, datamodel_type "Edit"). The Ceiling_* slabs of Workspace.Venue.Shell were
-- built at Transparency 0.85, so the real sky and sun showed through every roof; VenueV2.buildCeilings now reads
-- Config.Venue.CeilingTransparency (0). The saved venue keeps what it was built with, so this applies the same value to it.
-- Run 2026-11-03: 176 slabs set to 0. The invisible markers (Transparency 1, one per polygon zone) stay invisible.
-- Then save and publish the place.
-- SUPERSEDED the same day by scripts/studio/roof-apply.luau (a whole new roof, Shared/RoofPlan; docs/reviews/full-roof-audit.md).

local shell = workspace:FindFirstChild("Venue") and workspace.Venue:FindFirstChild("Shell")
if not shell then
	return "no Workspace.Venue.Shell"
end
local value = require(game:GetService("ReplicatedStorage").Shared.Config).Venue.CeilingTransparency
local n = 0
for _, d in shell:GetChildren() do
	if d:IsA("BasePart") and d.Name:match("^Ceiling_") and d.Transparency < 1 then
		d.Transparency = value
		n += 1
	end
end
return ("%d ceiling slabs set to Transparency %s"):format(n, tostring(value))
