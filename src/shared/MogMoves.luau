--!nonstrict
-- The mog moves as data: names, who beats whom, preset callouts and the free
-- default animations. Rename a move or change a callout here and nothing else
-- needs to change (MogRules only knows the move ids). Daniel may rename
-- "Goofy"; policy may require "Disrespect" to become "Sass" (see
-- docs/review-policy-mog.md). The ids ("Aura", "Disrespect", "Goofy") are what
-- Catalog.moveFamily and saved data use, so keep them stable and change only
-- the `name`.
--
-- Callouts are presets: no free text anywhere in a mog, and nothing here names
-- the loser negatively.

export type Move = {
	id: string,
	name: string, -- shown on the move buttons and in the reveal
	beats: string, -- id of the move this one beats
	defaultAnimation: string, -- free for everyone; used when no emote is equipped
}

local MogMoves = {}

-- Stable order for UI buttons. Each move beats the next one in this list's
-- cycle: Flex > Disrespect > Goofy > Flex (the Flex move's id is still "Aura": it is a saved key).
MogMoves.Order = { "Aura", "Disrespect", "Goofy" }

-- Placeholders: Roblox's stock R15 animations until the three original move
-- animations exist (A4f). They are the same fixed length for every player.
MogMoves.Moves = {
	Aura = { id = "Aura", name = "Flex", beats = "Disrespect", defaultAnimation = "rbxassetid://507770239" },
	Disrespect = { id = "Disrespect", name = "Disrespect", beats = "Goofy", defaultAnimation = "rbxassetid://507770677" },
	Goofy = { id = "Goofy", name = "Goofy", beats = "Aura", defaultAnimation = "rbxassetid://507771019" },
} :: { [string]: Move }

-- Every player has this signature emote for free, so a tie is never decided
-- by owning a paid or random item. Also a stock placeholder for now.
MogMoves.DefaultSignatureAnimation = "rbxassetid://507776043"

-- Played after a mog: a friendly wave for the one who lost, a cheer for the
-- winner. Stock placeholders too. Nothing mocking, by policy.
MogMoves.ConsolationAnimation = "rbxassetid://507770239"
MogMoves.VictoryAnimation = "rbxassetid://507770677"

-- The slot names a player can fill with an emote: one per move, plus the
-- signature. Saved in the profile as { [slot] = itemId }.
MogMoves.Slots = { "Aura", "Disrespect", "Goofy", "Signature" }

-- The only strings a mog may show besides move names and player names.
-- `%s` is a move name or a player's display name.
MogMoves.Callouts = {
	Reveal = "%s!",
	Beats = "Super effective!",
	Clash = "Clash! The flourish decides.",
	Signature = "Signature move!",
	ReadWon = "%s takes the read",
	Wash = "Dead even. No point.",
	MatchWon = "%s wins the aura battle",
	MatchDrawn = "It's a draw",
	Consolation = "Good game! Rematch?",
	NoMove = "No move", -- a pick that never came
	Hint = "beats %s", -- under a pedestal in a player's first mogs; `%s` is a move name
	RematchWaiting = "Waiting for %s", -- you voted for a rematch; `%s` is their display name
	RematchYes = "Rematch!", -- the other player voted for one
}

-- The animations the scripted mog plays on a player's own character (docs/mog-cutscene.md section 4).
-- Empty until the drafts are published (card MC5): the client plays one only when its id is filled in.
MogMoves.StageAnimations = {
	ReadyIdle = "",
	IntroPose = "",
	IntroWave = "",
	LockedIn = "", -- the same nod for every move, so it never shows which one was picked
	ClashBounce = "",
	ReadWin = "",
	ReadShrug = "",
	Victory = "",
	Consolation = "",
} :: { [string]: string }

function MogMoves.isMove(id: any): boolean
	return type(id) == "string" and MogMoves.Moves[id] ~= nil
end

-- Does move `a` beat move `b`?
function MogMoves.beats(a: string, b: string): boolean
	local move = MogMoves.Moves[a]
	return move ~= nil and move.beats == b
end

-- The animation for one move slot. `item` is the Catalog entry the player
-- equipped in that slot, or nil. An emote only counts in its own family's
-- slot and only if it has an animation; anything else falls back to the free
-- default, so nobody is locked out and a wrong-slot equip does nothing.
function MogMoves.animationFor(family: string, item: any?): string?
	local move = MogMoves.Moves[family]
	if not move then
		return nil
	end
	if item and item.moveFamily == family and type(item.animationId) == "string" and item.animationId ~= "" then
		return item.animationId
	end
	return move.defaultAnimation
end

-- Can `item` go in `slot`? Only emotes (not idle or walk loops) with an
-- animation; a move slot takes its own family, the signature slot any family.
function MogMoves.fitsSlot(slot: any, item: any?): boolean
	if item == nil or item.kind ~= "Emote" or type(item.animationId) ~= "string" or item.animationId == "" then
		return false
	end
	if slot == "Signature" then
		return true
	end
	return MogMoves.isMove(slot) and item.moveFamily == slot
end

-- The animation for the signature slot: any family is fine, and it falls
-- back to the free default signature.
function MogMoves.signatureAnimation(item: any?): string
	if item and (item.kind == "Emote" or item.kind == "Animation") and type(item.animationId) == "string" and item.animationId ~= "" then
		return item.animationId
	end
	return MogMoves.DefaultSignatureAnimation
end

return MogMoves
