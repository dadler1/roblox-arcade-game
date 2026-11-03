-- Switches the Studio PREVIEW of the redesigned venue on or off (docs/studio-gotchas.md). Paste into the Studio command bar (Edit
-- mode, not while playing) or run it with execute_luau (Edit datamodel). Set MODE to "on" or "off".
--
-- "on" sets ReplicatedStorage.PreviewRedesign = true. In a Studio playtest the game then reads the layout as "redesign" (shared/Config),
-- server/DevCommands runs the VR9 cutover in the playtest copy when you join, and you spawn in the new lobby. Nothing is saved:
-- stop the playtest and the place is as it was. A published game is never in Studio, so the attribute does nothing there, and the
-- place can be saved or published with it on. "off" removes it (do that before the studio-rehearsal, which does its own cutover).
local MODE = "on"

local rs = game:GetService("ReplicatedStorage")
if MODE == "on" then
	rs:SetAttribute("PreviewRedesign", true)
	return "preview ON: press Play and you spawn in the redesigned venue (Workspace.VenueV2 is cut over in the playtest copy only)"
end
rs:SetAttribute("PreviewRedesign", nil)
return "preview OFF"
