-- The game screens' image art (client/GameAssets, GameAssetData, docs/ui/games-asset-list.md): every sheet and image is uploaded,
-- every sprite rectangle sits inside its sheet, every slice sits inside its image, and no screen writes an asset id or names a
-- sprite that does not exist.

local fs = require("@lune/fs")

return function(t)
	local Data = t.load("src/client/GameAssetData.luau")

	for sheetName, sheet in Data.Sheets do
		-- A `drawn` sheet (src/client/DrawnSprites.luau, Fizz Float's rfizz) is pixel art drawn in code: it has no image to upload.
		t.check(
			sheetName .. " sheet has an uploaded id",
			sheet.drawn == true or (type(sheet.id) == "string" and string.match(sheet.id, "^rbxassetid://%d+$") ~= nil)
		)
		local inside = true
		for _, r in sheet.rects do
			if r[1] < 0 or r[2] < 0 or r[1] + r[3] > sheet.size[1] or r[2] + r[4] > sheet.size[2] then
				inside = false
			end
		end
		t.check(sheetName .. " sprites sit inside the sheet", inside)
	end
	for imageName, image in Data.Images do
		t.check(imageName .. " has an uploaded id", type(image.id) == "string" and string.match(image.id, "^rbxassetid://%d+$") ~= nil)
		if image.slice then
			local s = image.slice
			t.check(
				imageName .. " slice is inside the image",
				s[1] > 0 and s[2] > 0 and s[3] < image.size[1] and s[4] < image.size[2] and s[1] < s[3] and s[2] < s[4]
			)
		end
	end

	-- Screens ask by name and never hard-code an id; a sprite name used in a screen exists.
	local files = {}
	for _, name in fs.readDir("src/client/Games") do
		table.insert(files, "src/client/Games/" .. name)
	end
	for _, name in { "GameShell", "ArcadeShell", "ArcadeStage", "GameHud", "GameFx", "GameArt", "Results", "WaitingPanel" } do
		table.insert(files, "src/client/" .. name .. ".luau")
	end
	local hardCoded, unknown = {}, {}
	for _, path in files do
		local source = fs.readFile(path)
		if string.find(source, "rbxassetid://", 1, true) then
			table.insert(hardCoded, path)
		end
		for sheet, name in string.gmatch(source, 'GameArt%.sprite%([^"\n]-"(%w+)", "(%w+)"') do
			local entry = Data.Sheets[sheet]
			if not entry or not entry.rects[name] then
				table.insert(unknown, path .. ": " .. sheet .. "." .. name)
			end
		end
		for sheet, name in string.gmatch(source, 'GameArt%.setSprite%([^"\n]-"(%w+)", "(%w+)"') do
			local entry = Data.Sheets[sheet]
			if not entry or not entry.rects[name] then
				table.insert(unknown, path .. ": " .. sheet .. "." .. name)
			end
		end
	end
	t.deepEqual("no screen hard-codes an asset id", hardCoded, {})
	t.deepEqual("every sprite a screen names exists", unknown, {})
end
