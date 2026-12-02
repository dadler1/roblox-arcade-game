--!nonstrict
-- Saves the settings panel (R-0083): the remote SaveSettings carries a patch, and this service writes it to profile.settings only.
-- The client is never trusted: every field is checked by SettingsRules.applyPatch (types, 0..1 clamp, VolumeStep rounding, the
-- camera whitelist, at most MaxPatchKeys keys, no unknown key), and one bad key drops the whole call.
--
--  * A RemoteGuard bucket (Config.Settings.RateLimit) drops a flood before any check.
--  * At most one write per Config.Settings.ServerGapSeconds. A valid patch inside the gap is merged into a pending patch (the later
--    value of a key wins), and the pending patch is written when the gap ends: the latest values are always the ones saved.
--  * A call after PlayerRemoving is ignored. A pending patch is written on PlayerRemoving and on BindToClose.
--  * No answer is sent (the client already shows its own values). DataService saves the profile as it always does.

local Players = game:GetService("Players")

local Config = require(game.ReplicatedStorage.Shared.Config)
local Net = require(game.ReplicatedStorage.Shared.Net)
local SettingsRules = require(game.ReplicatedStorage.Shared.SettingsRules)
local DataService = require(script.Parent.DataService)
local RemoteGuard = require(script.Parent.RemoteGuard)

local SettingsService = {}

local limiter = RemoteGuard.limiter(Config.Settings.RateLimit)
-- Per player: the time of the last write, and the pending patch (nil when none waits).
local state: { [Player]: { at: number, pending: { [string]: any }? } } = {}

-- Writes a checked patch to the player's profile. False when the profile is not loaded.
local function write(player: Player, patch: { [string]: any }): boolean
	local p = DataService.get(player)
	if not p then
		return false
	end
	local nextSettings = SettingsRules.applyPatch(p.settings, patch)
	if not nextSettings then
		return false -- cannot happen: the patch was checked on arrival and merging keeps it valid
	end
	p.settings = nextSettings
	return true
end

local function flush(player: Player)
	local s = state[player]
	if not s or not s.pending then
		return
	end
	local patch = s.pending
	s.pending = nil
	s.at = os.clock()
	write(player, patch)
end

local function onSave(player: Player, patch: any)
	if player.Parent == nil then
		return -- the player left: a late call must not make new state that nothing clears
	end
	if not limiter:allow(player, os.clock()) then
		return
	end
	local checked = SettingsRules.checkPatch(patch)
	if not checked or not DataService.get(player) then
		return
	end
	local now = os.clock()
	local s = state[player]
	if not s then
		s = { at = -math.huge, pending = nil }
		state[player] = s
	end
	if s.pending then
		for key, v in checked do
			s.pending[key] = v -- the later value wins; the timer already waits
		end
		return
	end
	local wait = s.at + Config.Settings.ServerGapSeconds - now
	if wait <= 0 then
		s.at = now
		write(player, checked)
		return
	end
	s.pending = checked
	task.delay(wait, function()
		if state[player] == s then
			flush(player)
		end
	end)
end

-- Test hook: the in-memory settings of a player (a copy), or nil.
function SettingsService.get(player: Player): { [string]: any }?
	local p = DataService.get(player)
	return p and table.clone(p.settings)
end

function SettingsService.start()
	Net.event("SaveSettings").OnServerEvent:Connect(onSave)
	Players.PlayerRemoving:Connect(function(player)
		flush(player) -- a patch still in the gap reaches the profile before the final save, when that save has not been taken yet
		state[player] = nil
		limiter:clear(player)
	end)
	-- A shutdown saves at once (DataService's BindToClose): every patch still in its gap goes to the profile first.
	game:BindToClose(function()
		for player in table.clone(state) do
			flush(player)
		end
	end)
end

return SettingsService
