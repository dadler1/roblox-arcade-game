--!nonstrict
-- The idle stand-in (docs/cards/aura-private-arena.md): while a player is in a private aura ring, a copy of
-- their avatar idles where they stood, so nobody in the arcade sees the battle. The rules are here, pure,
-- so Lune can test them; src/server/AuraRooms makes the clone and keeps the book.
--
--  * One stand-in per player, at most `MaxActive` at once. A clone that cannot be made means no stand-in
--    (never a floating name: that would give the battle away).
--  * It is a still copy: anchored, no collision, no queries, no touch; no scripts, sounds, prompts, tools or
--    guis of its own. The aura tag is drawn by the client from the `AuraValue` attribute (a number frozen
--    at the pre-battle score: the real score changes at the end of a battle and would show the result).
--  * It is removed the moment the avatar lands back, at once when its owner leaves, and by the sweep when
--    nothing holds it (no battle, no pending return) any more.

local AuraStandIn = {}

-- The attribute AuraTags (client) reads for a model that is not a player (Daniel's aura card, the same
-- name an NPC regular uses).
AuraStandIn.AuraAttribute = "AuraValue"

-- What is taken off the clone. Anything not listed stays (body parts, clothing, accessories, the Humanoid,
-- the Animator, the face).
local STRIP = {
	Script = true,
	LocalScript = true,
	ModuleScript = true,
	Sound = true,
	ProximityPrompt = true,
	ClickDetector = true,
	BillboardGui = true,
	SurfaceGui = true,
	ScreenGui = true,
	Tool = true,
	ForceField = true,
	ParticleEmitter = true,
	Trail = true,
	Beam = true,
	Fire = true,
	Smoke = true,
	Sparkles = true,
	PointLight = true,
	SpotLight = true,
	SurfaceLight = true,
	Highlight = true,
	AlignPosition = true, -- a pet's follow constraints (the stand-in's pet copy is still)
	AlignOrientation = true,
}
AuraStandIn.StripClasses = STRIP

function AuraStandIn.shouldStrip(className: string): boolean
	return STRIP[className] == true
end

-- What every BasePart of the clone is set to: it touches nothing and cannot be queried. Only the root is anchored
-- (AnchorOnly): a limb that is anchored cannot play the idle animation (a stand-in would freeze in its last pose), and
-- the others hang from the root by their joints. A still copy with no animation (a pet) is anchored whole.
AuraStandIn.PartProps = { CanCollide = false, CanQuery = false, CanTouch = false }
AuraStandIn.AnchorOnly = "HumanoidRootPart"

-- facts = { enabled, inGame, entrant (signed up for a bracket), hasStandIn, bodyReady, active, max }.
-- Returns whether a stand-in may be made and, when not, why.
function AuraStandIn.eligible(facts: any): (boolean, string?)
	if not facts.enabled then
		return false, "off"
	elseif facts.inGame then
		return false, "ingame"
	elseif facts.entrant then
		return false, "entrant"
	elseif facts.hasStandIn then
		return false, "has"
	elseif not facts.bodyReady then
		return false, "body"
	elseif facts.active >= facts.max then
		return false, "cap"
	end
	return true, nil
end

-- The standing spot a player leaves from and returns to. A seated avatar steps out `step` studs in front
-- of the seat (flat; the server drops it to the floor); a standing one returns exactly where it was.
function AuraStandIn.standSpot(pivot: CFrame, seated: boolean, step: number): CFrame
	if not seated then
		return pivot
	end
	local look = Vector3.new(pivot.LookVector.X, 0, pivot.LookVector.Z)
	look = if look.Magnitude > 0.01 then look.Unit else Vector3.new(0, 0, -1)
	return CFrame.lookAt(pivot.Position + look * step, pivot.Position + look * (step + 1))
end

-- The score a stand-in shows: the pre-battle number, whole, or nil when the player has none yet.
function AuraStandIn.frozenAura(value: any): number?
	if type(value) ~= "number" or value ~= value then
		return nil
	end
	return math.floor(value)
end

-- One book of who has a stand-in. Pure bookkeeping: the entries are whatever the caller stores.
function AuraStandIn.newBook(max: number)
	local entries: { [number]: any } = {}
	local count = 0
	local book = {}
	function book:has(id: number): boolean
		return entries[id] ~= nil
	end
	function book:get(id: number): any?
		return entries[id]
	end
	function book:add(id: number, entry: any): boolean
		if entries[id] ~= nil or count >= max then
			return false
		end
		entries[id] = entry
		count += 1
		return true
	end
	function book:remove(id: number): any?
		local entry = entries[id]
		if entry ~= nil then
			entries[id] = nil
			count -= 1
		end
		return entry
	end
	function book:count(): number
		return count
	end
	function book:ids(): { number }
		local out = {}
		for id in entries do
			table.insert(out, id)
		end
		return out
	end
	return book
end

-- Should the sweep remove this stand-in? facts = { ownerPresent, inBattle (a ring battle holds the owner),
-- pendingReturn (a respawn will put the owner back), idleFor (seconds since no battle held the owner),
-- grace (an orphan's life), pendingMax (a pending return's life: Config.MogCutscene.ReturnPendingSeconds plus grace) }.
function AuraStandIn.shouldRemove(facts: any): (boolean, string?)
	if not facts.ownerPresent then
		return true, "gone"
	elseif facts.inBattle then
		return false, nil
	elseif facts.pendingReturn then
		return facts.idleFor > facts.pendingMax, "expired"
	end
	return facts.idleFor > facts.grace, "orphan"
end

return AuraStandIn
