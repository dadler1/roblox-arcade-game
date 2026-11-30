-- Studio playtests read a separate data store; live servers never do.

return function(t)
	local StoreRules = t.load("src/server/StoreRules.luau")
	local ProfileSchema = t.load("src/server/ProfileSchema.luau")

	t.equal("live server uses the live store", StoreRules.storeName("PlayerData_v1", "_studio", false, false), "PlayerData_v1")
	t.equal("live server ignores the live flag", StoreRules.storeName("PlayerData_v1", "_studio", false, true), "PlayerData_v1")
	t.equal("Studio uses the test store", StoreRules.storeName("PlayerData_v1", "_studio", true, false), "PlayerData_studio")
	t.equal("Studio can opt in to the live store", StoreRules.storeName("PlayerData_v1", "_studio", true, true), "PlayerData_v1")

	t.equal("another store gets the same suffix", StoreRules.storeName("Scores_v2", "_studio", true, false), "Scores_studio")

	t.equal("a version-less base gets the suffix", StoreRules.storeName("Scores", "_studio", true, false), "Scores_studio")

	local profile = ProfileSchema.new()
	local inventory = profile.inventory
	profile.tickets = 90
	profile.inventory.ArcadeDragon = true
	profile.onboarding.logged = 4
	profile.unknown = 1
	ProfileSchema.resetInPlace(profile)
	t.equal("reset keeps no tickets", profile.tickets, 0)
	-- a reset is a new player: only the starter pet is owned and worn (R-0067)
	t.check("reset empties the inventory but for the starter pet", profile.inventory.ArcadeDragon == nil and profile.inventory.DicePup == true)
	t.equal("reset wears the starter pet", profile.equipped.Pet, "DicePup")
	t.check("reset gives the inventory a new table", profile.inventory ~= inventory)
	t.equal("reset puts onboarding at step 0", profile.onboarding.logged, 0)
	t.equal("reset drops unknown keys", profile.unknown, nil)
end
