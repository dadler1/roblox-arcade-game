--!nonstrict
-- Sign words that a saved venue can still hold (R-0064, card aura-arcade-name). The venue is saved in the place file,
-- not in git, so a rename in code does not reach signs that are already built. Venue.ensure calls refresh() at each
-- boot. A label is rewritten only when its whole text is a retired one, so a second pass changes nothing.

local VenueText = {}

VenueText.Replacements = {
	["MOG ARCADE"] = "AURA ARCADE", -- the facade board
	["MOG ARENA"] = "AURA ARENA", -- the arena's big screen
	["NEXT MOG"] = "NEXT BATTLE",
	["Board Game Hangout"] = "Aura Arcade", -- the old layout's lobby sign and TVs
	["Board Game Hangout TV\nNow showing: Highlights!"] = "Aura Arcade TV\nNow showing: Highlights!",
	["Board Game Hangout TV\nTonight: Bagel Tennis finals"] = "Aura Arcade TV\nTonight: Bagel Tennis finals",
}

-- Rewrites every retired label under `root`. Returns how many labels changed.
function VenueText.refresh(root: any): number
	local changed = 0
	for _, d in root:GetDescendants() do
		if d:IsA("TextLabel") then
			local new = VenueText.Replacements[d.Text]
			if new then
				d.Text = new
				changed += 1
			end
		end
	end
	return changed
end

return VenueText
