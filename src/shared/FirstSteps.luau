--!nonstrict
-- Pure rules for the first-session hint: who still needs it, and which free
-- solo cabinet to point at. No Instances, so Lune can test it; the client's
-- FirstHint builds the candidates from the venue and draws the pointer.

local Config = require(game.ReplicatedStorage.Shared.Config)

local FirstSteps = {}

export type ProfileView = { seen: { [string]: number }?, inventory: { [string]: boolean }? }
export type Candidate = { name: string, gameType: string, x: number, y: number, z: number, free: boolean }

-- A new player has no finished match and no prize yet. Returning players
-- (either one) never see the hint.
function FirstSteps.shouldGuide(view: ProfileView?): boolean
	if not view then
		return false
	end
	if view.seen and view.seen.FirstMatchFinished ~= nil then
		return false
	end
	return view.inventory == nil or next(view.inventory) == nil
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

-- The one line of hint text.
function FirstSteps.line(target: Candidate?): string
	if not target then
		return "Find a glowing stool and tap Sit"
	end
	return ("Try %s! Follow the arrow."):format(Config.GameNames[target.gameType] or target.gameType)
end

return FirstSteps
