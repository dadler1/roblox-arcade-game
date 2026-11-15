--!nonstrict
-- What an aura battle shows around the Timing Clash as data: the free default animations, the preset
-- callouts and the emote slots. (The three rock-paper-scissors moves, who beat whom and the pick
-- check were retired in R-0043 P8.) The slot names are what saved data uses (profile.mogSlots), so keep
-- them stable and change only the labels the client shows.
--
-- Callouts are presets: no free text anywhere in a battle, and nothing here names the
-- loser negatively.

local MogMoves = {}

-- Every player has this signature emote for free, so a tie is never decided
-- by owning a paid or random item. Also a stock placeholder for now.
MogMoves.DefaultSignatureAnimation = "rbxassetid://507776043"

-- Played after a battle: a friendly wave for the one who lost, a cheer for the
-- winner. Stock placeholders too. Nothing mocking, by policy.
MogMoves.ConsolationAnimation = "rbxassetid://507770239"
MogMoves.VictoryAnimation = "rbxassetid://507770677"

-- The slot names a player can fill with an emote, saved in the profile as { [slot] = itemId }. They are the round-win
-- flourishes ("Aura" = round 1, "Disrespect" = round 2, "Goofy" = round 3) and the finisher ("Signature"); the keys are the old
-- move names so no saved key is renamed.
MogMoves.Slots = { "Aura", "Disrespect", "Goofy", "Signature" }

-- The only strings a battle may show besides player names. `%s` is a player's display name.
MogMoves.Callouts = {
	MatchWon = "%s wins the aura battle",
	MatchDrawn = "It's a draw",
	Consolation = "Good game! Rematch?",
	RematchWaiting = "Waiting for %s", -- you voted for a rematch; `%s` is their display name
	RematchYes = "Rematch!", -- the other player voted for one
}

-- The animations the scripted battle plays on a player's own character (docs/mog-cutscene.md section 4).
-- Empty until the drafts are published (card MC5): the client plays one only when its id is filled in.
MogMoves.StageAnimations = {
	ReadyIdle = "",
	IntroPose = "",
	IntroWave = "",
	ReadWin = "",
	ReadShrug = "",
	Victory = "",
	Consolation = "",
} :: { [string]: string }

-- Can `item` go in `slot`? Any slot takes any emote (not an idle or walk loop) that has an animation: the family an emote was
-- made for no longer decides where it may go. Saved equips stay valid.
function MogMoves.fitsSlot(slot: any, item: any?): boolean
	if item == nil or item.kind ~= "Emote" or type(item.animationId) ~= "string" or item.animationId == "" then
		return false
	end
	return table.find(MogMoves.Slots, slot) ~= nil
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
