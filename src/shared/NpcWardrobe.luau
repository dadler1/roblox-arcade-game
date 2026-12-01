--!nonstrict
-- What the walking NPCs may wear (card npc-real-looks, R-0072, docs/cards/npc-real-looks.md). Pure data, no instances, so Lune can
-- test it. NpcLooks deals one hair, face, shirt and pair of pants to every walker from these tables; RegularService puts them on the
-- rig through HumanoidDescription.
--
--  * Every id is an item made by the Roblox account (creator id 1), price 0. The check that proved it (GetProductInfo per id) and its
--    output are in reports/2026-11-30-npc-real-looks/assets.md; scripts/studio/npc-wardrobe-check.luau runs it again.
--  * Faces are classic faces made by Roblox. Roblox no longer lists classic faces for sale (IsForSale is false for every one), but they
--    stay free and Roblox keeps serving them to every avatar. The shirts, hair and eight of the nine pants are free and on sale; Pink Jeans is free and off sale. Roblox lists no more classic pants
--    (layered clothing is a different slot), so the pants table has 9 items, not the 10 the card asked for.
--  * presentation: "masculine", "feminine" or "neutral" (neutral suits both). An item is chosen only for a walker whose presentation it
--    suits, so the cast keeps its mix (never below 35 percent each way).
--  * A bad id (an item that fails to load) is marked once; the rig then goes without that item and keeps its painted base for that part.
--    markBad returns true only the first time, so the caller warns once per id per server.

local NpcWardrobe = {}

export type Item = { id: number, name: string, presentation: string }

-- (Brown Hair 62234425 was tried and dropped: its mesh texture 81504106 is gone and logs a content error in the console.)
NpcWardrobe.Hair = {
	{ id = 7193405096, name = "Curly Fade - Black", presentation = "masculine" },
	{ id = 9243976603, name = "Short Fringe - Brown", presentation = "masculine" },
	{ id = 9244014391, name = "Curly Fade - Red", presentation = "masculine" },
	{ id = 7193450455, name = "Curly Afro - Black", presentation = "neutral" },
	{ id = 7193445686, name = "Wavy Middle Part - Blonde", presentation = "feminine" },
	{ id = 376527350, name = "Black Ponytail", presentation = "feminine" },
	{ id = 376524487, name = "Blonde Spiked Hair", presentation = "masculine" },
	{ id = 63690008, name = "Pal Hair", presentation = "masculine" },
	{ id = 1103003368, name = "Orange Beanie with Black Hair", presentation = "masculine" },
	{ id = 376526888, name = "Straight Blonde Hair", presentation = "feminine" },
	{ id = 376548738, name = "Brown Charmer Hair", presentation = "feminine" },
	{ id = 2956239660, name = "Belle Of Belfast Long Red Hair", presentation = "feminine" },
	{ id = 7193454569, name = "Braided Hair - Black", presentation = "feminine" },
	{ id = 7193455510, name = "Braided Hair - Red", presentation = "feminine" },
	{ id = 9244150641, name = "Braided Hair - Cool Brown", presentation = "feminine" },
	{ id = 9244148336, name = "Braided Hair - Blonde", presentation = "feminine" },
	{ id = 451221329, name = "True Blue Hair", presentation = "neutral" },
}

NpcWardrobe.Faces = {
	{ id = 144075659, name = "Smile", presentation = "neutral" },
	{ id = 7074764, name = "Chill", presentation = "neutral" },
	{ id = 7074786, name = "Check It", presentation = "neutral" },
	{ id = 8560971, name = "Stare", presentation = "neutral" },
	{ id = 31117267, name = "Skeptic", presentation = "neutral" },
	{ id = 20418658, name = "Err...", presentation = "neutral" },
	{ id = 8329679, name = "Stitchface", presentation = "neutral" },
	{ id = 8329686, name = "Sinister", presentation = "neutral" },
}

NpcWardrobe.Shirts = {
	{ id = 398635081, name = "Blue Plaid Shirt", presentation = "masculine" },
	{ id = 144076358, name = "Blue and Black Motorcycle Shirt", presentation = "masculine" },
	{ id = 398633584, name = "Denim Jacket with White Hoodie", presentation = "neutral" },
	{ id = 382538059, name = "Green Jersey", presentation = "neutral" },
	{ id = 144076436, name = "Grey Striped Shirt with Denim Jacket", presentation = "neutral" },
	{ id = 382538295, name = "Guitar Tee with Black Jacket", presentation = "neutral" },
	{ id = 382537085, name = "I <3 Pizza Shirt", presentation = "neutral" },
	{ id = 4047884939, name = "My Favorite Pizza Shirt", presentation = "neutral" },
	{ id = 398634295, name = "Pastel Starburst Top with Gray Jacket", presentation = "feminine" },
	{ id = 607785314, name = "ROBLOX Jacket", presentation = "neutral" },
	{ id = 3670737444, name = "Roblox Shirt - Simple Pattern", presentation = "neutral" },
	{ id = 382537702, name = "Teal Shirt", presentation = "neutral" },
}

NpcWardrobe.Pants = {
	{ id = 398634487, name = "Beautiful You Jeans", presentation = "feminine" },
	{ id = 382537569, name = "Black Jeans", presentation = "neutral" },
	{ id = 382538503, name = "Black Jeans with Sneakers", presentation = "neutral" },
	{ id = 398633812, name = "Black Jeans with White Shoes", presentation = "neutral" },
	{ id = 144076760, name = "Dark Green Jeans", presentation = "neutral" },
	{ id = 382537806, name = "Jean Shorts", presentation = "neutral" },
	{ id = 382537950, name = "Jean Shorts with White Shoes", presentation = "neutral" },
	{ id = 398635338, name = "Ripped Skater Pants", presentation = "neutral" },
	-- Free but off sale (Roblox lists only 8 classic pants for sale; the card asks for 10, so the ninth is the free Pink Jeans).
	{ id = 144076512, name = "Pink Jeans", presentation = "feminine" },
}

NpcWardrobe.Slots = { "hair", "face", "shirt", "pants" }

-- The items of a pool that suit a presentation (its own and the neutral ones), in table order, without ids marked bad.
function NpcWardrobe.usable(pool: { Item }, presentation: string): { Item }
	local out = {}
	for _, item in pool do
		if (item.presentation == presentation or item.presentation == "neutral") and not NpcWardrobe.isBad(item.id) then
			table.insert(out, item)
		end
	end
	return out
end

-- Bad ids ------------------------------------------------------------------------------------------------------------

local bad: { [number]: boolean } = {}
local textures: { [number]: string } = {} -- face id -> image texture, filled by resolveFace

-- Marks an id as failed. Returns true the first time (warn once), false after that.
function NpcWardrobe.markBad(id: number): boolean
	if bad[id] then
		return false
	end
	bad[id] = true
	return true
end

function NpcWardrobe.isBad(id: number): boolean
	return bad[id] == true
end

function NpcWardrobe.clearBad()
	table.clear(bad)
	table.clear(textures)
end

-- Faces ----------------------------------------------------------------------------------------------------------------------------
-- A classic face id names a Face asset, not an image: a Decal's Texture set to that id never loads (AssetFetchStatus.Failure, measured in
-- Studio 2026-11-30). InsertService:LoadAsset(faceId) returns a model holding the Decal whose Texture is the real image, so the face is
-- resolved once per id and the texture is cached. `insert` is InsertService (a fake in the spec). Returns the texture, or nil and whether
-- this is the first failure of the id (the caller warns once, then keeps the painted look for that part).
function NpcWardrobe.resolveFace(id: number, insert: any): (string?, boolean)
	if textures[id] then
		return textures[id], false
	end
	if bad[id] then
		return nil, false
	end
	local ok, model = pcall(function()
		return insert:LoadAsset(id)
	end)
	local texture = nil
	if ok and model then
		for _, d in model:GetDescendants() do
			if d:IsA("Decal") and d.Texture ~= "" then
				texture = d.Texture
				break
			end
		end
		model:Destroy()
	end
	if texture then
		textures[id] = texture
		return texture, false
	end
	return nil, NpcWardrobe.markBad(id)
end

-- Every id of every pool with its slot, for the Studio check: { { slot, id, name, presentation } }.
function NpcWardrobe.all(): { any }
	local out = {}
	for slot, pool in { hair = NpcWardrobe.Hair, face = NpcWardrobe.Faces, shirt = NpcWardrobe.Shirts, pants = NpcWardrobe.Pants } do
		for _, item in pool do
			table.insert(out, { slot = slot, id = item.id, name = item.name, presentation = item.presentation })
		end
	end
	table.sort(out, function(a, b)
		return a.slot == b.slot and a.id < b.id or a.slot < b.slot
	end)
	return out
end

return NpcWardrobe
