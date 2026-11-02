--!nonstrict
-- Assets: finds every asset id a tree refers to (meshes, textures, sounds, animations, images) and
-- asks ContentProvider to load them, reporting the ones that fail. It also feeds the "does it load
-- when published" test of generated meshes.
--
-- Loading: self-contained; the engine arrives through `env.contentProvider` (PreloadAsync). Pure parts
-- (id extraction, property table, summaries) are tested under Lune. Run the preload in a datamodel
-- that has the assets (a client); a server may answer instantly without fetching anything.

local Assets = {}

-- The properties that hold content, by class.
Assets.PROPERTIES = {
	MeshPart = { "MeshId", "TextureID" },
	SpecialMesh = { "MeshId", "TextureId" },
	Decal = { "Texture" },
	Texture = { "Texture" },
	Sound = { "SoundId" },
	Animation = { "AnimationId" },
	ImageLabel = { "Image" },
	ImageButton = { "Image" },
	ParticleEmitter = { "Texture" },
	SurfaceAppearance = { "ColorMap", "NormalMap", "RoughnessMap", "MetalnessMap" },
	Sky = { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp" },
	Shirt = { "ShirtTemplate" },
	Pants = { "PantsTemplate" },
}

-- Numeric asset ids in a content string ("rbxassetid://123", "http://www.roblox.com/asset/?id=123").
function Assets.idsIn(value: any): { string }
	local out = {}
	if type(value) ~= "string" or value == "" then
		return out
	end
	for id in string.gmatch(value, "rbxassetid://(%d+)") do
		table.insert(out, id)
	end
	for id in string.gmatch(value, "[?&]id=(%d+)") do
		table.insert(out, id)
	end
	return out
end

-- Walks `root` and returns { ids = { [id] = { count, class, property, path } }, holders = { instance } }.
-- `holders` are the instances to hand to PreloadAsync (the ones that refer to at least one id).
function Assets.collect(root: any): any
	local ids, holders = {}, {}
	local function visit(inst: any)
		for className, props in Assets.PROPERTIES do
			if inst:IsA(className) then
				local used = false
				for _, prop in props do
					local ok, value = pcall(function()
						return inst[prop]
					end)
					if ok then
						for _, id in Assets.idsIn(value) do
							used = true
							local entry = ids[id]
							if not entry then
								ids[id] = { count = 1, class = className, property = prop, path = inst:GetFullName() }
							else
								entry.count += 1
							end
						end
					end
				end
				if used then
					table.insert(holders, inst)
				end
				break
			end
		end
	end
	visit(root)
	for _, d in root:GetDescendants() do
		visit(d)
	end
	return { ids = ids, holders = holders }
end

-- "Enum.AssetFetchStatus.Success" or "Success" -> true.
function Assets.isSuccess(status: any): boolean
	return string.find(tostring(status), "Success", 1, true) ~= nil
end

-- Loads the holders in batches; returns { failures = { { contentId, status } }, loaded, seconds }.
function Assets.preload(holders: { any }, env: any, batch: number?, clock: (() -> number)?): any
	local now = clock or os.clock
	local began = now()
	local failures, loaded = {}, 0
	local size = batch or 200
	local i = 1
	while i <= #holders do
		local chunk = table.move(holders, i, math.min(i + size - 1, #holders), 1, {})
		env.contentProvider:PreloadAsync(chunk, function(contentId, status)
			if Assets.isSuccess(status) then
				loaded += 1
			else
				table.insert(failures, { contentId = contentId, status = tostring(status) })
			end
		end)
		i += size
	end
	return { failures = failures, loaded = loaded, seconds = now() - began }
end

-- The audit row from a collection and a preload result (preload may be nil when only counting).
function Assets.audit(id: string, collected: any, loaded: any?)
	local distinct = 0
	for _ in collected.ids do
		distinct += 1
	end
	local failures = if loaded then loaded.failures else {}
	local first = {}
	for i, f in failures do
		if i > 5 then
			break
		end
		table.insert(first, f.contentId .. " " .. f.status)
	end
	return {
		id = id,
		ok = #failures == 0,
		detail = if #failures == 0
			then ("%d distinct assets in %d instances%s"):format(distinct, #collected.holders, if loaded then ", all loaded" else " (not loaded)")
			else ("%d failed: %s"):format(#failures, table.concat(first, " | ")),
		numbers = {
			distinct = distinct,
			holders = #collected.holders,
			loaded = if loaded then loaded.loaded else 0,
			failed = #failures,
			seconds = if loaded then math.floor(loaded.seconds * 10 + 0.5) / 10 else 0,
		},
		failures = failures,
	}
end

return Assets
