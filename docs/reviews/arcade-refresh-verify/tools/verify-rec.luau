-- Verifier helper (arcade-refresh): a Client-side recorder. require(clone)() starts a thread that keeps the last HUD digits
-- (rec.hud) and the last Results card texts (rec.res) in _G.rec, so a round can be compared after it ends.
return function()
	local read = require(game.ReplicatedStorage.UIAudit.Digits:Clone())
	_G.rec = { hud = "", res = "", gen = (_G.rec and _G.rec.gen or 0) + 1 }
	local gen = _G.rec.gen
	task.spawn(function()
		local pg = game.Players.LocalPlayer.PlayerGui
		local t0 = os.clock()
		while os.clock() - t0 < 200 and _G.rec.gen == gen do
			local ok, h = pcall(read)
			if ok and h ~= "nogame" and h ~= "" then
				_G.rec.hud = h
			end
			local s = pg:FindFirstChild("Seat")
			if s then
				local o = {}
				for _, d in s:GetDescendants() do
					if d:IsA("TextLabel") and d.Visible and d.Text ~= "" and d:GetFullName():find("Results") then
						o[#o + 1] = d.Name .. "=" .. d.Text
					end
				end
				if #o > 0 then
					_G.rec.res = table.concat(o, "; ")
				end
			end
			task.wait(0.2)
		end
	end)
end
