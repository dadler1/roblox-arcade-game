-- The cosmetic asset contract (CosmeticAssets.problems), checked on small
-- stand-ins for Roblox instances: the right class and root part, welded
-- parts, at most one emitter, no lights, no scripts.

local IS_A = {
	Part = { Part = true, BasePart = true },
	MeshPart = { MeshPart = true, BasePart = true },
	Model = { Model = true },
	Accessory = { Accessory = true },
	Attachment = { Attachment = true },
	WeldConstraint = { WeldConstraint = true },
	Weld = { Weld = true, JointInstance = true },
	ParticleEmitter = { ParticleEmitter = true },
	PointLight = { PointLight = true, Light = true },
	Script = { Script = true, LuaSourceContainer = true },
}

local function inst(className: string, props: any?, children: { any }?)
	local o = props or {}
	o.ClassName = className
	o.Name = o.Name or className
	local kids = children or {}
	function o:IsA(c)
		return IS_A[className][c] == true
	end
	function o:FindFirstChild(name)
		for _, k in kids do
			if k.Name == name then
				return k
			end
		end
		return nil
	end
	function o:GetDescendants()
		local out = {}
		local function walk(list)
			for _, k in list do
				table.insert(out, k)
				walk(k._kids)
			end
		end
		walk(kids)
		return out
	end
	o._kids = kids
	return o
end

local function part(name: string, children: { any }?)
	return inst("Part", { Name = name, CanCollide = false, CanQuery = false, CanTouch = false, Massless = true }, children)
end

return function(t)
	local CosmeticAssets = t.load("src/server/CosmeticAssets.luau")
	local pet = { id = "Pup", kind = "Pet", model = "Pup" }
	local hat = { id = "Cap", kind = "Hat", model = "Cap" }

	local function petModel(extra: { any }?, weldEars: boolean?)
		local body = part("Body")
		local ear = part("Ear")
		local kids = { body, ear }
		if weldEars ~= false then
			table.insert(kids, inst("WeldConstraint", { Part0 = body, Part1 = ear }))
		end
		for _, e in (extra or {}) :: { any } do
			table.insert(kids, e)
		end
		return inst("Model", { PrimaryPart = body }, kids)
	end

	local problems, unusable = CosmeticAssets.problems(pet, petModel())
	t.equal("a good pet has no problems", #problems, 0)
	t.check("a good pet is usable", not unusable)

	_, unusable = CosmeticAssets.problems(pet, nil)
	t.check("a missing asset is unusable", unusable)
	_, unusable = CosmeticAssets.problems(pet, inst("Accessory"))
	t.check("a pet that isn't a Model is unusable", unusable)
	_, unusable = CosmeticAssets.problems(pet, inst("Model", {}, { part("Body") }))
	t.check("a pet without a PrimaryPart is unusable", unusable)
	_, unusable = CosmeticAssets.problems(pet, petModel(nil, false))
	t.check("an unwelded part makes the pet unusable", unusable)
	_, unusable = CosmeticAssets.problems(pet, petModel({ inst("Script") }))
	t.check("a script makes the asset unusable", unusable)

	local epicPet = { id = "Pup", kind = "Pet", model = "Pup", rarity = "Epic" }
	problems, unusable = CosmeticAssets.problems(epicPet, petModel({ inst("ParticleEmitter"), inst("ParticleEmitter"), inst("PointLight") }))
	t.equal("two emitters and a light are reported", #problems, 2)
	t.check("emitters and lights don't block the asset", not unusable)

	-- One emitter is fine on Epic, an emitter on a Common item is reported, and
	-- one over its rarity's rate cap is reported.
	problems = CosmeticAssets.problems(epicPet, petModel({ inst("ParticleEmitter", { Rate = 4 }) }))
	t.equal("one emitter under the cap is fine", #problems, 0)
	problems = CosmeticAssets.problems({ id = "Pup", kind = "Pet", model = "Pup", rarity = "Common" }, petModel({ inst("ParticleEmitter") }))
	t.equal("an effect on a Common item is reported", #problems, 1)
	problems = CosmeticAssets.problems(epicPet, petModel({ inst("ParticleEmitter", { Rate = 50 }) }))
	t.equal("an emitter over its rate cap is reported", #problems, 1)

	local loose = part("Body")
	loose.CanCollide = true
	problems, unusable = CosmeticAssets.problems(pet, inst("Model", { PrimaryPart = loose }, { loose }))
	t.equal("collisions are reported", #problems, 1)
	t.check("collisions are fixed on clone, not blocking", not unusable)

	local function cap(attachmentName: string)
		local handle = part("Handle", { inst("Attachment", { Name = attachmentName }) })
		local brim = part("Brim")
		return inst("Accessory", {}, { handle, brim, inst("Weld", { Part0 = handle, Part1 = brim }) })
	end
	problems, unusable = CosmeticAssets.problems(hat, cap("HatAttachment"))
	t.equal("a good hat has no problems", #problems, 0)
	_, unusable = CosmeticAssets.problems(hat, cap("BodyBackAttachment"))
	t.check("a hat with the wrong attachment is unusable", unusable)
	_, unusable = CosmeticAssets.problems(hat, inst("Accessory", {}, { part("Brim") }))
	t.check("an accessory without a Handle is unusable", unusable)
end
