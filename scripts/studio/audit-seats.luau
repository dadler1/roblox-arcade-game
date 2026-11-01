-- Lists every GameStation seat with Disabled, CanTouch, whether it has a
-- SitPrompt and whether StationService accepted the station. Run it with
-- execute_luau in the Server datamodel after the playtest has been running a
-- few seconds (StationService sets CanTouch = false when it registers a seat).
-- Rows starting with "!" need attention. It returns one string.
local CollectionService = game:GetService("CollectionService")
local seatsRequired = {
	Checkers = 2, Mancala = 2, FourInRow = 2, SpellVolley = 2, BrickBuddies = 2, MountainRacers = 2,
	Snake = 1, SnackDrop = 1, BasketToss = 1, RunEscape = 1,
}

local rows, flagged, seatCount = {}, 0, 0
local stations = CollectionService:GetTagged("GameStation")
table.sort(stations, function(a, b)
	return a.Name < b.Name
end)

for _, model in stations do
	local gameType = model:GetAttribute("GameType")
	local need = type(gameType) == "string" and seatsRequired[gameType] or nil
	if not need then
		flagged += 1
		table.insert(rows, "! " .. model.Name .. ": unknown GameType " .. tostring(gameType) .. " (not registered)")
	else
		for i = 1, need do
			local seat = model:FindFirstChild("Seat" .. i)
			seatCount += 1
			if not seat or not seat:IsA("Seat") then
				flagged += 1
				table.insert(rows, "! " .. model.Name .. ".Seat" .. i .. ": missing (station not registered)")
			else
				local prompt = seat:FindFirstChild("SitPrompt")
				local bad = seat.CanTouch or not prompt
				if bad then
					flagged += 1
				end
				table.insert(
					rows,
					(if bad then "! " else "  ")
						.. model.Name
						.. ".Seat"
						.. i
						.. " Disabled="
						.. tostring(seat.Disabled)
						.. " CanTouch="
						.. tostring(seat.CanTouch)
						.. " prompt="
						.. tostring(prompt ~= nil)
						.. (if prompt then " enabled=" .. tostring(prompt.Enabled) else "")
				)
			end
		end
	end
end

return #stations .. " stations, " .. seatCount .. " seats, " .. flagged .. " flagged\n" .. table.concat(rows, "\n")
