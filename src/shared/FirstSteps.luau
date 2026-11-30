--!nonstrict
-- Pure rules for the first-session hint: which step a player is on (a free solo
-- cabinet, then a tutorial mog against an NPC regular), when to stop hinting,
-- and the one line of text. No Instances, so Lune can test it; the client's
-- FirstHint builds the candidates from the venue and draws the pointer.
--
-- Stages: "cabinet" until the first match is finished; "arena" after that,
-- offered in one session only and never to a player who has mogged; nil when
-- there is nothing to show. Nothing here forces or pays anything.

local Config = require(game.ReplicatedStorage.Shared.Config)
local Catalog = require(game.ReplicatedStorage.Shared.Catalog)

local FirstSteps = {}

-- Set (to the playtime) on the profile's onboarding.seen the first time the
-- arena stage is sent, so a later session doesn't offer it again.
FirstSteps.OFFERED_KEY = "ArenaOffered"

export type ProfileView = {
	seen: { [string]: number }?,
	inventory: { [string]: boolean }?,
	offeredThisSession: boolean?, -- the arena stage was already sent in this session
}
export type Candidate = { name: string, gameType: string, x: number, y: number, z: number, free: boolean }
export type RegularCandidate = { key: string, name: string, clashTell: string, x: number, y: number, z: number, free: boolean }

-- True when the inventory holds an item that is not the free starter pet (Catalog `starter = true`).
function FirstSteps.hasPrize(inventory: { [string]: boolean }?): boolean
	if inventory == nil then
		return false
	end
	for id in inventory do
		local item = Catalog.get(id)
		if not (item and item.starter == true) then
			return true
		end
	end
	return false
end

-- "cabinet", "arena" or nil. A returning player (a prize in the inventory, not the starter pet)
-- and anyone who has finished a mog never see the hint.
function FirstSteps.stage(view: ProfileView?): string?
	if not view then
		return nil
	end
	local seen = view.seen
	if seen and seen.FirstMogFinished ~= nil then
		return nil
	end
	if FirstSteps.hasPrize(view.inventory) then
		return nil
	end
	if seen and seen.FirstMatchFinished ~= nil then
		if seen[FirstSteps.OFFERED_KEY] == nil or view.offeredThisSession then
			return "arena"
		end
		return nil
	end
	return "cabinet"
end

function FirstSteps.shouldGuide(view: ProfileView?): boolean
	return FirstSteps.stage(view) ~= nil
end

-- The arena hint stops once it has been on screen this long.
function FirstSteps.arenaExpired(shownSeconds: number): boolean
	return shownSeconds >= Config.FirstSteps.ArenaHintSeconds
end

-- The pitch fills the hint line for the first seconds of the cabinet stage.
function FirstSteps.showPitch(stage: string?, shownSeconds: number): boolean
	return stage == "cabinet" and shownSeconds < Config.FirstSteps.PitchSeconds
end

local function isGuideGame(gameType: string): boolean
	return table.find(Config.FirstSteps.Games, gameType) ~= nil
end

-- The nearest free station of a guide game; ties go to the lower name.
-- `from` is { x, y, z }. Returns nil when none is free.
function FirstSteps.pickTarget(candidates: { Candidate }, from: { x: number, y: number, z: number }): Candidate?
	local best: Candidate? = nil
	local bestDistance = math.huge
	for _, c in candidates do
		if c.free and isGuideGame(c.gameType) then
			local dx, dy, dz = c.x - from.x, c.y - from.y, c.z - from.z
			local distance = dx * dx + dy * dy + dz * dz
			if distance < bestDistance or (distance == bestDistance and best and c.name < best.name) then
				best = c
				bestDistance = distance
			end
		end
	end
	return best
end

-- The nearest free regular from the tutorial list; ties go to the lower key. With none of those free, the nearest
-- free regular of any kind (a casual aura battle is played in a private ring, so there is no arena spot to point at);
-- with none free, nil.
function FirstSteps.pickRegular(candidates: { RegularCandidate }, from: { x: number, y: number, z: number }): RegularCandidate?
	local tutorial = FirstSteps.pickNearest(candidates, from, true)
	return tutorial or FirstSteps.pickNearest(candidates, from, false)
end

function FirstSteps.pickNearest(candidates: { RegularCandidate }, from: { x: number, y: number, z: number }, tutorialOnly: boolean): RegularCandidate?
	local best: RegularCandidate? = nil
	local bestDistance = math.huge
	for _, c in candidates do
		if c.free and (not tutorialOnly or table.find(Config.FirstSteps.TutorialRegulars, c.key)) then
			local dx, dy, dz = c.x - from.x, c.y - from.y, c.z - from.z
			local distance = dx * dx + dy * dy + dz * dz
			if distance < bestDistance or (distance == bestDistance and best and c.key < best.key) then
				best = c
				bestDistance = distance
			end
		end
	end
	return best
end

-- The one line of hint text for the cabinet stage.
function FirstSteps.line(target: Candidate?): string
	if not target then
		return "Find a glowing stool and tap Sit"
	end
	return ("Try %s! Follow the arrow."):format(Config.GameNames[target.gameType] or target.gameType)
end

-- The one line for the arena stage: the regular's `clashTell` in plain words ("Takes his time.").
function FirstSteps.arenaLine(regular: RegularCandidate?): string
	if not regular then
		return "Find someone to battle"
	end
	local tell = regular.clashTell
	return ("%s %s%s Tap for an aura battle!"):format(regular.name, tell:sub(1, 1):lower(), tell:sub(2))
end

-- The pitch line (the same sentence as the title, icon and tutorial).
function FirstSteps.pitchLine(): string
	return Config.Tournament.Pitch
end

return FirstSteps
