-- Verifier helper (arcade-refresh): reads the pixel-digit HUD stats of the open arcade screen as text.
-- Installed as a ModuleScript by verify-install.luau; require(clone)() in the Client datamodel returns one string.
return function()
	local pg = game.Players.LocalPlayer.PlayerGui
	local GA = require(game.Players.LocalPlayer.PlayerScripts.Client.GameAssets)
	local map = {}
	for k = 0, 9 do
		local sp = GA.sprite("rhud", "d" .. k)
		if sp then
			map[tostring(sp.offset.X) .. "," .. tostring(sp.offset.Y)] = tostring(k)
		end
	end
	local g = pg:FindFirstChild("Game")
	if not g then
		return "nogame"
	end
	local out = {}
	for _, d in g:GetDescendants() do
		if d.Name == "Digits" and d:IsA("Frame") then
			local vis = true
			local p = d
			while p and p ~= g do
				if p:IsA("GuiObject") and not p.Visible then
					vis = false
				end
				p = p.Parent
			end
			local slots = {}
			for _, s in d:GetChildren() do
				if s:IsA("ImageLabel") and s.Visible then
					slots[#slots + 1] = s
				end
			end
			table.sort(slots, function(a, b)
				return a.Position.X.Offset < b.Position.X.Offset
			end)
			local str = ""
			for _, s in slots do
				str = str .. (map[tostring(s.ImageRectOffset.X) .. "," .. tostring(s.ImageRectOffset.Y)] or "?")
			end
			out[#out + 1] = d.Parent.Name .. "=" .. str .. (vis and "" or "(hidden)")
		end
	end
	return table.concat(out, "; ")
end
