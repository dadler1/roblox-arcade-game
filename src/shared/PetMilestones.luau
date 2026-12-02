--!nonstrict
-- Pet Book milestones (card pet-book-milestones, R-0084): fixed one-time ticket goals by distinct pets owned (10, 25, 50 and 100 in
-- Config.PetBook.Milestones), claimed with a button in the Pet Book. Pure rules, no Roblox services, so Lune tests them: the goal list,
-- the next goal and the progress to it, which goals can be claimed, each goal's stub state, the header meter, the claim in its fixed
-- order and the clean-up of the saved flags. The server (PetMilestoneService) and the client (Menus, the Pets door) call the same
-- functions, so the book and the claim never disagree. The count is PetBook.counts(...).owned: listed pets only (retired items and
-- non-pets never count), the starter included.

local Config = require(script.Parent.Config)
local PetBook = require(script.Parent.PetBook)

local PetMilestones = {}

PetMilestones.MaxId = 16 -- a goal id (and a saved key) is a string of at most this many characters
PetMilestones.MaxSaved = 16 -- at most this many claimed flags are kept in a save

local function goals(cfg: any?): { any }
	return (cfg or Config.PetBook).Milestones
end

-- The goals, in order (lowest pet count first).
function PetMilestones.list(cfg: any?): { any }
	return goals(cfg)
end

-- The goal with this id, or nil.
function PetMilestones.find(id: any, cfg: any?): any?
	if type(id) ~= "string" then
		return nil
	end
	for _, goal in goals(cfg) do
		if goal.id == id then
			return goal
		end
	end
	return nil
end

-- The owned count the goals use: the Pet Book header's N.
function PetMilestones.owned(items: { any }, inventory: any): number
	if type(inventory) ~= "table" then
		return 0
	end
	return PetBook.counts(items, inventory).owned
end

local function isClaimed(claimed: any, id: string): boolean
	return type(claimed) == "table" and claimed[id] == true
end

-- The lowest goal that is not claimed yet, or nil when every goal is claimed.
function PetMilestones.next(_owned: number, claimed: any, cfg: any?): any?
	for _, goal in goals(cfg) do
		if not isClaimed(claimed, goal.id) then
			return goal
		end
	end
	return nil
end

-- { have, need, tickets, id } for the next goal (a new player: have 1, need 10), or nil after the last claim.
function PetMilestones.progress(owned: number, claimed: any, cfg: any?): any?
	local goal = PetMilestones.next(owned, claimed, cfg)
	if not goal then
		return nil
	end
	return { have = owned, need = goal.pets, tickets = goal.tickets, id = goal.id }
end

-- The goals that can be claimed now: not claimed and at most the owned count. In goal order.
function PetMilestones.claimable(owned: number, claimed: any, cfg: any?): { any }
	local out = {}
	for _, goal in goals(cfg) do
		if not isClaimed(claimed, goal.id) and type(owned) == "number" and owned >= goal.pets then
			table.insert(out, goal)
		end
	end
	return out
end

-- True while at least one goal can be claimed (the Pets door's "!").
function PetMilestones.anyReady(owned: number, claimed: any, cfg: any?): boolean
	return #PetMilestones.claimable(owned, claimed, cfg) > 0
end

-- Each goal with its stub state: "done" (claimed), "ready" (can be claimed), "next" (the first goal that is neither) or "later".
-- Always one entry a goal, so the rack never changes its size.
function PetMilestones.state(owned: number, claimed: any, cfg: any?): { any }
	local out = {}
	local nextGiven = false
	for _, goal in goals(cfg) do
		local status
		if isClaimed(claimed, goal.id) then
			status = "done"
		elseif type(owned) == "number" and owned >= goal.pets then
			status = "ready"
		elseif not nextGiven then
			status = "next"
			nextGiven = true
		else
			status = "later"
		end
		table.insert(out, { id = goal.id, pets = goal.pets, tickets = goal.tickets, status = status })
	end
	return out
end

-- The header pill's meter: `fill` 0..1 and whether the ticket cell shows. Full while a goal is ready; owned / next target while a goal
-- is still to reach; owned / total only after the last claim (never owned / total while a goal remains). The ticket cell shows while
-- any goal is unclaimed.
function PetMilestones.meter(owned: number, claimed: any, total: number, cfg: any?): { fill: number, ticket: boolean }
	if PetMilestones.anyReady(owned, claimed, cfg) then
		return { fill = 1, ticket = true }
	end
	local goal = PetMilestones.next(owned, claimed, cfg)
	if goal then
		return { fill = math.clamp(owned / goal.pets, 0, 1), ticket = true }
	end
	return { fill = if total > 0 then math.clamp(owned / total, 0, 1) else 0, ticket = false }
end

-- The claim, in its fixed order and without a yield, so a second claim of the same goal (a double tap, a second remote call in the
-- same frame) sees the flag and is refused. `claimed` is the profile's petBookClaimed table (changed in place); `owned` is the count
-- the server read from its own inventory; `canSave` says the visit is kept; `pay(tickets)` makes the one DataService.addTickets call
-- and returns whether it applied; `credited()` says whether the balance already changed (a throw after the credit keeps the claim).
-- Returns the tickets paid, or nil and why: "id", "saving", "claimed", "short" or "error". A refusal changes nothing.
function PetMilestones.claim(
	claimed: any,
	owned: number,
	id: any,
	canSave: boolean,
	pay: (number) -> boolean,
	credited: (() -> boolean)?,
	cfg: any?
): (number?, string?)
	if type(id) ~= "string" or #id > PetMilestones.MaxId then
		return nil, "id"
	end
	local goal = PetMilestones.find(id, cfg)
	if not goal then
		return nil, "id"
	end
	if not canSave or type(claimed) ~= "table" then
		return nil, "saving"
	end
	if claimed[id] == true then
		return nil, "claimed"
	end
	if type(owned) ~= "number" or owned < goal.pets then
		return nil, "short"
	end
	claimed[id] = true
	local ok, applied = pcall(pay, goal.tickets)
	if ok and applied == true then
		return goal.tickets, nil
	end
	if not ok then
		warn("[PetMilestones] payment failed:", applied)
		if credited and credited() then
			return goal.tickets, nil
		end
	end
	claimed[id] = nil
	return nil, "error"
end

-- A saved petBookClaimed table made safe: string keys of at most MaxId characters whose value is true, at most MaxSaved of them.
-- The ids of the configured goals are kept first, so a real claimed flag is never cut; then unknown ids fill the rest in sorted
-- order (a goal that is removed and added again stays claimed). Always a new table.
function PetMilestones.sanitize(value: any, cfg: any?): { [string]: boolean }
	local out = {}
	if type(value) ~= "table" then
		return out
	end
	local keys = {}
	for key, flag in value do
		if type(key) == "string" and #key > 0 and #key <= PetMilestones.MaxId and flag == true then
			table.insert(keys, key)
		end
	end
	local known = {}
	for i, goal in goals(cfg) do
		known[goal.id] = i
	end
	table.sort(keys, function(a, b)
		local ka, kb = known[a], known[b]
		if (ka ~= nil) ~= (kb ~= nil) then
			return ka ~= nil
		end
		if ka and kb then
			return ka < kb
		end
		return a < b
	end)
	for i = 1, math.min(#keys, PetMilestones.MaxSaved) do
		out[keys[i]] = true
	end
	return out
end

return PetMilestones
