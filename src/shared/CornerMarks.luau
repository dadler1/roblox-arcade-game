--!nonstrict
-- The corner mark on each HUD door (R-0052; docs/cards/hud-corner-marks.md): which door shows a red "!" or a green tick, and when.
-- Pure rules, no Roblox services, so Lune can test them; the doors only draw what these return (client/Door setBadge).
-- The marks themselves are session-local: nothing here is saved. The one saved input is the Pet Book goals' claimed flags, which the
-- caller turns into a count (CornerMarks.pets); this module never reads a profile, remote or payout path.

local CornerMarks = {}

-- Spin! never has a mark: it flashes and its ring chases once the player can afford a spin, and that is all. The rule is stated here
-- so a later edit cannot add a tick back.
function CornerMarks.spin(): nil
	return nil
end

-- Gift: "!" only while today's gift is ready to claim. Claimed, not offered or not savable: no mark, never a tick.
function CornerMarks.gift(view: any): string?
	if type(view) == "table" and view.ready == true and view.canSave ~= false then
		return "bang"
	end
	return nil
end

-- Style: "!" while the player owns a cosmetic they have not seen this session.
function CornerMarks.style(unseenCount: number): string?
	if type(unseenCount) == "number" and unseenCount > 0 then
		return "bang"
	end
	return nil
end

-- Pets (the Pet Book door): "!" while a pet the book has not shown yet is owned (the Style rule above) or a Pet Book goal can be
-- claimed (R-0084, PetMilestones.claimable). Opening the book clears only the first cause; the second stays until the last ready
-- goal is claimed. Nothing to claim and nothing unseen: no mark.
function CornerMarks.pets(unseenCount: number, claimableCount: number): string?
	if (type(unseenCount) == "number" and unseenCount > 0) or (type(claimableCount) == "number" and claimableCount > 0) then
		return "bang"
	end
	return nil
end

-- Goals: nothing until the board unlocks. Then a tick when a goal finished since Goals was last opened (its prize is already paid,
-- the player has not seen it), else a "!" until the panel has been opened once this play session. The tick outranks the "!".
-- state = { unlocked, viewedThisSession, prizeWaiting }
function CornerMarks.goals(state: any): string?
	if type(state) ~= "table" or state.unlocked ~= true then
		return nil
	end
	if state.prizeWaiting == true then
		return "tick"
	end
	if state.viewedThisSession ~= true then
		return "bang"
	end
	return nil
end

-- The ids in `inventory` ({ [id] = true }) that are not in `seen` ({ [id] = true }), sorted so the result is stable.
function CornerMarks.unseen(inventory: any, seen: any): { string }
	local out = {}
	for id, owned in inventory or {} do
		if owned == true and not (seen and seen[id]) then
			table.insert(out, id)
		end
	end
	table.sort(out)
	return out
end

-- Adds every owned id to `seen` (the Style menu was opened; or the profile arrived on join and all that is owned counts as seen).
function CornerMarks.markAllSeen(inventory: any, seen: any)
	for id, owned in inventory or {} do
		if owned == true then
			seen[id] = true
		end
	end
end

return CornerMarks
