-- The venue backup restore (scripts/studio/venue-backup.luau) runs only in Studio, so this reads its source. It guards the
-- CollisionFidelity fix of 2026-11-24: the first version declared the `collision` list and read it in the second pass, but never
-- filled it, so the restore still gave Default collision on 50 meshes.

return function(t)
	local fs = require("@lune/fs")
	local source = fs.readFile("scripts/studio/venue-backup.luau")

	local function at(text: string, from: number?): number?
		return (source:find(text, from or 1, true))
	end

	local declared = at("local collision:")
	local loop = at("for _, p in r.props do", declared)
	local filled = at("table.insert(collision,", loop)
	local parented = at("inst.Parent = if r.parent == 0 then root else made[r.parent]", loop)
	local applied = at("for _, c in collision do", parented)
	local rootParented = at("root.Parent = workspace", loop)

	t.check("the collision list is declared", declared ~= nil)
	t.check("the list is filled in the property loop of pass 1", loop ~= nil and filled ~= nil)
	t.check("it is filled only for a MeshPart's CollisionFidelity", at('if r.class == "MeshPart" and p[1] == "CollisionFidelity" then', loop) ~= nil)
	t.check(
		"the value is not assigned in pass 1 (the loop continues)",
		filled ~= nil and at("continue", filled) ~= nil and (at("continue", filled) :: number) - filled < 120
	)
	t.check("the list is applied after the parent is set", filled ~= nil and parented ~= nil and applied ~= nil and filled < parented and parented < applied)
	t.check("the list is applied after the venue is in the workspace", rootParented ~= nil and applied ~= nil and rootParented < applied)
	t.check("each applied value is read back", applied ~= nil and at("part.CollisionFidelity == c.value", applied) ~= nil)
	t.check("the restore message counts the set values", at("CollisionFidelity set: %d of %d (records: %d)") ~= nil)
	t.check("a list shorter than the records counts as a failure", at("if #collision ~= collisionExpected then") ~= nil and at("collisionExpected += 1") ~= nil)

	-- Exactly one place fills the list, and a list that stays empty cannot pass for success
	local _, inserts = source:gsub("table%.insert%(collision,", "")
	t.equal("one fill site", inserts, 1)

	-- The export keeps CollisionFidelity for every MeshPart, also the value a fresh part has (Box). Without it, 50 Box parts restored as Default.
	local fnStart = at("local function keepProp")
	local fnEnd = fnStart and at("\nend\n", fnStart)
	t.check("the export has a keepProp rule", fnStart ~= nil and fnEnd ~= nil)
	if fnStart and fnEnd then
		local luau = require("@lune/luau")
		local chunk = luau.load(source:sub(fnStart, fnEnd + 4) .. "\nreturn keepProp", { environment = {} })
		local keepProp = chunk()
		t.check("a Box MeshPart (equal to a fresh part) keeps its CollisionFidelity", keepProp("MeshPart", "CollisionFidelity", true) == true)
		t.check("a Default MeshPart keeps its CollisionFidelity", keepProp("MeshPart", "CollisionFidelity", false) == true)
		t.check("another class still drops a value equal to the default", keepProp("Part", "Anchored", true) == false)
		t.check("a MeshPart still drops another default value", keepProp("MeshPart", "Transparency", true) == false)
		t.check("a changed value is kept", keepProp("Part", "Anchored", false) == true)
		t.check("Size and CFrame are always kept", keepProp("Part", "Size", true) == true and keepProp("Part", "CFrame", true) == true)
	end
	t.check("the visit loop asks keepProp", at("if keepProp(class, name, matchesDefault) then") ~= nil)
	t.check("the old default skip is gone", at("keep = not (okd") == nil)
end
