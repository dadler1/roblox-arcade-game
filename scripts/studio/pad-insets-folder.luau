-- Creates the empty Workspace.Venue.Arcade.PadInsets folder in the saved venue (execute_luau, datamodel_type "Edit"). Idempotent: a second run
-- changes nothing. VenueV2.buildSlots makes this folder on every fresh build (VenueBlockout.PAD_INSETS), but the saved place was patched by
-- scripts/studio/arcade-floor.luau, which deletes the Lit_* insets and never made the folder, so the rehearsal's `padinsets_parts` budget row
-- reported "root Arcade/PadInsets missing". The folder stays empty by design (the reserved slots are invisible markers since the floor pass;
-- the row's baseline is 0). Back up first and save the place afterwards (scripts/studio/README.md).

local venue = workspace:FindFirstChild("Venue")
local arcade = venue and venue:FindFirstChild("Arcade")
if not arcade then
	return "no Workspace.Venue.Arcade"
end
local folder = arcade:FindFirstChild("PadInsets")
if folder then
	return ("Arcade.PadInsets already there (%s, %d children): nothing changed"):format(folder.ClassName, #folder:GetChildren())
end
folder = Instance.new("Folder")
folder.Name = "PadInsets"
folder.Parent = arcade
return "created the empty Folder Workspace.Venue.Arcade.PadInsets"
