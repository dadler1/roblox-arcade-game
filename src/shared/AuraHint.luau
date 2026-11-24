--!nonstrict
-- The "Adds aura" badge rule (card aura-battles P4, AC27, decision D23): only Pet, Hat and Back cards in Customize say a worn item adds
-- aura (Config.Aura.HintSlots). Never an Animation or an Emote, never the wheel, the shop, the odds list or any other buying surface
-- (docs/review-policy-aura.md: no aura advertising where a player pays or spins). The client draws it (client/AuraHintBadge); this module
-- only decides which item gets it, so Lune can test the mount list.

local Config = require(script.Parent.Config)

local AuraHint = {}

AuraHint.Label = "Adds aura"

-- True for an item of a kind in Config.Aura.HintSlots. Total: nil, a table with no kind and any other kind give false.
function AuraHint.shows(item: any): boolean
	if type(item) ~= "table" or type(item.kind) ~= "string" then
		return false
	end
	return table.find(Config.Aura.HintSlots, item.kind) ~= nil
end

return AuraHint
