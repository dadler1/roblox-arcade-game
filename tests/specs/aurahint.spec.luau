--!nonstrict
-- The "Adds aura" badge (card aura-battles P4, AC27, decision D23; policy docs/review-policy-aura.md): only Pet, Hat and Back items
-- in Customize get it. The mount list is a source scan: the badge is drawn from one function, and that function is called from
-- Menus.openCustomize and from nowhere else, so no wheel, shop, odds list, reveal or other buying surface can show it.

local fs = require("@lune/fs")

local function luauFiles(dir: string, out: { string })
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then
			luauFiles(path, out)
		elseif string.match(name, "%.luau$") then
			table.insert(out, path)
		end
	end
end

local function read(path: string): string
	return (string.gsub(fs.readFile(path), "\r\n", "\n"))
end

return function(t)
	t.tag("ui", "policy")
	local Config = t.load("src/shared/Config.luau")
	local Catalog = t.load("src/shared/Catalog.luau")
	local AuraHint = t.load("src/shared/AuraHint.luau")

	t.test("the hint slots are exactly Pet, Hat and Back", function()
		local slots = table.clone(Config.Aura.HintSlots)
		table.sort(slots)
		t.deepEqual("HintSlots", slots, { "Back", "Hat", "Pet" })
	end)

	t.test("an item shows the badge only when its kind is a hint slot", function()
		for _, kind in { "Pet", "Hat", "Back" } do
			t.check(kind .. " shows it", AuraHint.shows({ kind = kind }))
		end
		for _, kind in { "Animation", "Emote", "Wheel", "Shop", "pet", "" } do
			t.check(("%q does not"):format(kind), not AuraHint.shows({ kind = kind }))
		end
		t.check("nil does not", not AuraHint.shows(nil))
		t.check("a number does not", not AuraHint.shows(5))
		t.check("a table without a kind does not", not AuraHint.shows({}))
		-- Every real item: it shows exactly for the three kinds.
		local counts = { shown = 0, hidden = 0 }
		for _, item in Catalog.Items do
			local expect = item.kind == "Pet" or item.kind == "Hat" or item.kind == "Back"
			t.check(("%s (%s) %s"):format(item.id, item.kind, if expect then "shows" else "does not show"), AuraHint.shows(item) == expect)
			counts[if expect then "shown" else "hidden"] += 1
		end
		t.check("the catalogue has items of both groups (the loop is not empty)", counts.shown > 0 and counts.hidden > 0)
		-- the rule follows the config: a changed list changes the answer
		local saved = Config.Aura.HintSlots
		Config.Aura.HintSlots = { "Hat" }
		t.check("with only Hat listed a Pet does not show", not AuraHint.shows({ kind = "Pet" }) and AuraHint.shows({ kind = "Hat" }))
		Config.Aura.HintSlots = saved
	end)

	t.test("R-0067 AC14: a worn item adds aura, an owned pet that is not worn adds a little", function()
		t.equal("the owned words", AuraHint.LabelOwned, "Adds a little")
		t.equal("a worn pet", AuraHint.labelFor({ kind = "Pet" }, true), "Adds aura")
		t.equal("an owned pet not worn", AuraHint.labelFor({ kind = "Pet" }, false), "Adds a little")
		t.equal("a hat not worn keeps its words", AuraHint.labelFor({ kind = "Hat" }, false), "Adds aura")
		t.equal("a worn back", AuraHint.labelFor({ kind = "Back" }, true), "Adds aura")
		t.equal("an emote gets nothing", AuraHint.labelFor({ kind = "Emote" }, true), nil)
		t.equal("nil gets nothing", AuraHint.labelFor(nil, false), nil)
		local badge = read("src/client/AuraHintBadge.luau")
		t.check("the badge reads its words from labelFor", badge:find("AuraHint.labelFor(item, worn)", 1, true) ~= nil)
		t.check("the badge never types the owned words", badge:find('"Adds a little"', 1, true) == nil)
	end)

	t.test("the badge is mounted from Customize only", function()
		local files = {}
		luauFiles("src", files)
		local users = {}
		for _, path in files do
			local text = read(path)
			if path ~= "src/shared/AuraHint.luau" and (text:find("AuraHintBadge", 1, true) or text:find("AuraHint.Label", 1, true)) then
				users[path] = true
			end
			-- the words are a string value in AuraHint, never typed into a Text property elsewhere
			if path ~= "src/shared/AuraHint.luau" then
				t.check(path .. " does not set the badge text itself", text:find('Text = "Adds aura"', 1, true) == nil)
			end
		end
		local allowed = { ["src/client/AuraHintBadge.luau"] = true, ["src/client/Menus.luau"] = true }
		for path in users do
			t.check(path .. " may use the badge", allowed[path] == true)
		end
		t.check("Menus uses it", users["src/client/Menus.luau"] == true)
		local menus = read("src/client/Menus.luau")
		local first = menus:find("AuraHintBadge.markTile", 1, true)
		local customize = menus:find("function Menus.openCustomize", 1, true)
		local emotes = menus:find("function Menus.openShop", 1, true) -- the next window after Customize (the Emotes menu is gone, R-0070)
		t.check(
			"the call is inside Menus.openCustomize (before the Shop code)",
			first ~= nil and customize ~= nil and emotes ~= nil and first > customize and first < emotes
		)
		local count = 0
		for _ in menus:gmatch("AuraHintBadge%.markTile") do
			count += 1
		end
		t.equal("Menus calls it once", count, 1)
		for _, banned in { "src/client/WheelMenu.luau", "src/client/PrizeReveal.luau", "src/client/ShopMenu.luau" } do
			if fs.isFile(banned) then
				t.check(banned .. " (a buying surface) has no aura badge", not read(banned):find("AuraHint", 1, true))
			end
		end
	end)
end
