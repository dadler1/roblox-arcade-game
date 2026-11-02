-- The overlap and style audit of the UI a player sees, for the device matrix in hangout-ui-style.
-- Run with execute_luau, datamodel_type "Client", during a playtest with the screen open in the state you
-- want to audit (set the device simulator BEFORE starting play). Prints, for one screen state: the overlap
-- findings (tools/rbxtest/studio/overlap.luau) and the style findings (uicheck.luau against
-- tests/adapters/ui-tokens.json): unintended overlaps, clipped and off-screen elements, text overflow, tap
-- targets, small text, contrast, default-look buttons, unlabelled buttons, fonts and palette.
--
-- One-time install per playtest, Server datamodel (the receiver must run:
-- python tools/rbxtest/python/report-receiver.py). It copies the kit modules and the token list into
-- ReplicatedStorage.UIAudit of the playtest copy only; nothing is added to the Edit place:
--
--   local H = game:GetService("HttpService")
--   local f = Instance.new("Folder"); f.Name = "UIAudit"; f.Parent = game.ReplicatedStorage
--   for _, n in { "overlap", "uicheck" } do
--       local m = Instance.new("ModuleScript"); m.Name = n
--       m.Source = H:GetAsync("http://127.0.0.1:34891/kit/" .. n .. ".luau", true); m.Parent = f
--   end
--   local v = Instance.new("StringValue"); v.Name = "tokens"
--   v.Value = H:GetAsync("http://127.0.0.1:34891/adapter/ui-tokens.json", true); v.Parent = f
--
-- Then edit LABEL (and ONLY) below and run this file in the Client datamodel for every screen state on
-- phone landscape (750x381), phone portrait (401x778) and the tablet (1375x1032). Returns one string.
-- measure-ui.luau (sizes, gaps, pills) still works on its own.
local LABEL = "screen/state"
local ONLY = nil -- a ScreenGui name such as "Menus" to audit that one gui; nil audits every enabled gui
local STYLE = true -- false to print the overlap findings only

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local pg = Players.LocalPlayer.PlayerGui
local folder = game.ReplicatedStorage:FindFirstChild("UIAudit")
if not folder then
	return "UIAudit is not installed: see the header of overlap-audit.luau"
end
local Overlap = require(folder.overlap:Clone())
local UICheck = require(folder.uicheck:Clone())
local tokens = HttpService:JSONDecode(folder.tokens.Value)
-- JSONDecode returns plain arrays; the palette entries are { r, g, b } already.

local vp = workspace.CurrentCamera.ViewportSize
local root = if ONLY then pg:FindFirstChild(ONLY) else pg
if not root then
	return ("no ScreenGui named %s"):format(tostring(ONLY))
end
local lines = { ("== %s on %dx%d =="):format(LABEL, vp.X, vp.Y) }
local overlapLines, _, rects = Overlap.audit(root, LABEL, { w = vp.X, h = vp.Y }, game:GetService("GuiService"):GetGuiInset())
for _, l in overlapLines do
	table.insert(lines, l)
end
if STYLE then
	for _, l in UICheck.format(LABEL, UICheck.check(rects, tokens)) do
		table.insert(lines, l)
	end
end
return table.concat(lines, "\n")
