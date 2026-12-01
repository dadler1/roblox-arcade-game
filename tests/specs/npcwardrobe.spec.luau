-- NpcWardrobe (card npc-real-looks, R-0072): the item tables are big enough, unique, tagged with a presentation, and a failed id is
-- left out of the deal (the cast is still dealt, with one warning per id).

return function(t)
	t.tag("regulars", "looks")
	local Wardrobe = t.load("src/shared/NpcWardrobe.luau")
	local NpcLooks = t.load("src/shared/NpcLooks.luau")
	local Regulars = t.load("src/shared/Regulars.luau")

	local pools = { hair = Wardrobe.Hair, face = Wardrobe.Faces, shirt = Wardrobe.Shirts, pants = Wardrobe.Pants }
	local minimum = { hair = 12, face = 5, shirt = 12, pants = 9 } -- pants: Roblox lists only 9 free classic pants (the card asked for 10)
	for slot, pool in pools do
		t.check(("at least %d %s items"):format(minimum[slot], slot), #pool >= minimum[slot])
		local seen = {}
		for _, item in pool do
			t.check(slot .. " " .. item.name .. " has a positive id", type(item.id) == "number" and item.id > 0)
			t.check(slot .. " " .. item.name .. " is not listed twice", not seen[item.id])
			seen[item.id] = true
			t.check(
				slot .. " " .. item.name .. " has a presentation",
				item.presentation == "masculine" or item.presentation == "feminine" or item.presentation == "neutral"
			)
		end
		for _, presentation in { "masculine", "feminine" } do
			t.check(("%s has at least 5 %s items"):format(slot, presentation), #Wardrobe.usable(pool, presentation) >= 5)
		end
	end

	t.test("a failed id is left out and warned about once", function()
		Wardrobe.clearBad()
		local first = Wardrobe.Hair[1].id
		t.check("the first failure is reported", Wardrobe.markBad(first) == true)
		t.check("the second is not", Wardrobe.markBad(first) == false)
		t.check("the id is no longer usable", Wardrobe.isBad(first))
		for _, item in Wardrobe.usable(Wardrobe.Hair, Wardrobe.Hair[1].presentation) do
			t.check("a bad id is not dealt", item.id ~= first)
		end
		local looks = NpcLooks.assign(Regulars.roster(), NpcLooks.Defaults.Seed)
		local worn = 0
		for _, look in looks do
			if look.hair == first then
				worn += 1
			end
		end
		t.equal("nobody is dealt the failed hair", worn, 0)
		Wardrobe.clearBad()
	end)

	t.test("the cast is the same on every start", function()
		Wardrobe.clearBad()
		local a = NpcLooks.assign(Regulars.roster(), NpcLooks.Defaults.Seed)
		local b = NpcLooks.assign(Regulars.roster(), NpcLooks.Defaults.Seed)
		for key, look in a do
			for _, slot in Wardrobe.Slots do
				t.equal(key .. " " .. slot, b[key][slot], look[slot])
			end
		end
	end)

	t.test("a face id is resolved to its image once and a failure is reported once", function()
		Wardrobe.clearBad()
		local calls = 0
		local function fakeDecal(texture)
			return {
				IsA = function(_, class)
					return class == "Decal"
				end,
				Texture = texture,
			}
		end
		local good = {
			LoadAsset = function(_, id)
				calls += 1
				return {
					GetDescendants = function()
						return { fakeDecal("rbxassetid://" .. (id + 1)) }
					end,
					Destroy = function() end,
				}
			end,
		}
		local texture, first = Wardrobe.resolveFace(100, good)
		t.equal("the face's image comes back", texture, "rbxassetid://101")
		t.equal("a success is not a failure", first, false)
		Wardrobe.resolveFace(100, good)
		t.equal("the second ask is served from the cache", calls, 1)
		local broken = {
			LoadAsset = function()
				error("not allowed")
			end,
		}
		local none, firstFail = Wardrobe.resolveFace(200, broken)
		t.equal("a failed load gives no image", none, nil)
		t.equal("the first failure is reported", firstFail, true)
		local _, again = Wardrobe.resolveFace(200, broken)
		t.equal("the second is not", again, false)
		t.check("the failed face is marked bad so nobody is dealt it", Wardrobe.isBad(200))
		Wardrobe.clearBad()
	end)
end
