--!nonstrict
-- Scenario: the SaveSettings remote (R-0083, Risk high; docs/cards/settings-panel.md A9 and A10) with the real DataService and
-- SettingsService on the virtual clock: a valid patch writes profile.settings only, invalid payloads are dropped, at most one write
-- per ServerGapSeconds with the latest patch from inside the gap saved, a flood is dropped, nothing is echoed, and the values come
-- back after a leave and a rejoin, in the first Profile push.

local scenario = require("../../tools/rbxtest/lune/scenario")
local Game = require("./lib/game")

return function(t)
	t.layer("L2")
	t.tag("settings", "data", "risk-high")

	local function boot(w)
		Game.start(w, { "Analytics", "DataService" })
		local Settings = w:require("src/server/SettingsService.luau")
		Settings.start()
		return Settings, Game.config(w)
	end

	-- Every field of the profile except settings, as a deep copy, to prove a save touches nothing else.
	local function others(profile)
		local out = {}
		for k, v in profile do
			if k ~= "settings" and k ~= "playSeconds" then
				out[k] = v
			end
		end
		return out
	end

	local function deepCopy(v)
		if type(v) ~= "table" then
			return v
		end
		local out = {}
		for k, x in v do
			out[k] = deepCopy(x)
		end
		return out
	end

	scenario(t, "a valid patch writes profile.settings and nothing else, with no echo", { isStudio = true }, function(w)
		local Settings = boot(w)
		local ann = Game.join(w, "Ann", { userId = 11 })
		local before = deepCopy(others(Game.profile(w, ann)))
		local pushes = #w:events(ann, "Profile")
		w:fire(ann, "SaveSettings", { sfx = 0.34, cameraMode = "Calm", calmMotion = true })
		w:advance(0.1)
		local s = Settings.get(ann)
		w:expectEqual("sfx is saved, rounded to a step", s.sfx, 0.3)
		w:expectEqual("the camera is saved", s.cameraMode, "Calm")
		w:expectEqual("calm motion is saved", s.calmMotion, true)
		w:expectEqual("music keeps its default", s.music, 1)
		w:expect("no other field changed", Game.profile(w, ann) ~= nil and select(
			1,
			pcall(function()
				local now = others(Game.profile(w, ann))
				for k, v in before do
					if type(v) ~= "table" and now[k] ~= v then
						error(k)
					end
				end
			end)
		))
		w:expectEqual("the tickets are untouched", Game.profile(w, ann).tickets, before.tickets)
		w:expectEqual("no Profile push echoes the save", #w:events(ann, "Profile"), pushes)
	end)

	scenario(t, "invalid payloads are dropped and change nothing", { isStudio = true }, function(w)
		local Settings = boot(w)
		local ann = Game.join(w, "Ann", { userId = 11 })
		local start = Settings.get(ann)
		local bad = {
			"loud",
			42,
			{},
			{ sfx = 0 / 0 },
			{ sfx = math.huge },
			{ sfx = "1" },
			{ cameraMode = "Spin" },
			{ calmMotion = "yes" },
			{ tickets = 99999 },
			{ sfx = 0.2, tickets = 99999 }, -- one bad key: nothing applies
			{ music = 1, sfx = 1, ambience = 1, calmMotion = true, cameraMode = "Off", haptics = true, extra = 1 },
			{ [1] = 0.5 },
		}
		for i, payload in bad do
			w:fire(ann, "SaveSettings", payload)
			w:advance(Game.config(w).Settings.ServerGapSeconds + 0.05) -- each one past the gap, so a valid one would write
			w:expect("bad payload " .. i .. " changed nothing", Settings.get(ann).sfx == start.sfx and Settings.get(ann).cameraMode == start.cameraMode)
		end
		w:fire(ann, "SaveSettings", nil)
		w:advance(0.6)
		w:expectEqual("the tickets are untouched", Game.profile(w, ann).tickets, Game.config(w).StartingTickets)
		w:expect("no settings key is unknown", Settings.get(ann).tickets == nil and Settings.get(ann).extra == nil)
	end)

	scenario(t, "at most one write per gap, and the latest patch from inside the gap is saved", { isStudio = true }, function(w)
		local Settings, Config = boot(w)
		local gap = Config.Settings.ServerGapSeconds
		local ann = Game.join(w, "Ann", { userId = 11 })
		w:fire(ann, "SaveSettings", { sfx = 0.9 })
		w:advance(0.01)
		w:expectEqual("the first patch writes at once", Settings.get(ann).sfx, 0.9)
		w:fire(ann, "SaveSettings", { sfx = 0.5 })
		w:advance(0.01)
		w:fire(ann, "SaveSettings", { sfx = 0.2, music = 0.4 })
		w:advance(0.01)
		w:fire(ann, "SaveSettings", { sfx = 0.1 })
		w:advance(0.01)
		w:expectEqual("inside the gap nothing more is written", Settings.get(ann).sfx, 0.9)
		w:advance(gap)
		local s = Settings.get(ann)
		w:expectEqual("after the gap the latest sfx is saved", s.sfx, 0.1)
		w:expectEqual("with the other key from inside the gap", s.music, 0.4)
		-- the next patch, still inside a new gap, waits for it too
		w:fire(ann, "SaveSettings", { ambience = 0 })
		w:advance(0.01)
		w:expectEqual("a patch right after a write waits", Settings.get(ann).ambience, 1)
		w:advance(gap)
		w:expectEqual("and is written when the gap ends", Settings.get(ann).ambience, 0)
	end)

	scenario(t, "a flood is dropped by the rate limit", { isStudio = true }, function(w)
		local Settings, Config = boot(w)
		local ann = Game.join(w, "Ann", { userId = 11 })
		local burst = Config.Settings.RateLimit.Burst
		for _ = 1, burst do
			w:fire(ann, "SaveSettings", { sfx = 0.5 })
		end
		for _ = 1, 50 do
			w:fire(ann, "SaveSettings", { sfx = 0.9 }) -- the same instant: no token is left for these
		end
		w:advance(1)
		w:expectEqual("the calls past the burst were dropped", Settings.get(ann).sfx, 0.5)
		w:advance(burst / Config.Settings.RateLimit.PerSecond)
		w:fire(ann, "SaveSettings", { sfx = 0.7 })
		w:advance(1)
		w:expectEqual("after the refill a patch is saved again", Settings.get(ann).sfx, 0.7)
	end)

	scenario(t, "settings stay after a leave and a rejoin, and arrive in the first Profile push", { isStudio = true }, function(w)
		boot(w)
		local ann = Game.join(w, "Ann", { userId = 11 })
		w:expectEqual("the first push carries the defaults", w:lastEvent(ann, "Profile").args[1].settings.cameraMode, "Auto")
		w:fire(ann, "SaveSettings", { music = 0.2, sfx = 0.4, ambience = 0, calmMotion = true, cameraMode = "Off", haptics = false })
		w:advance(0.1)
		w:fire(ann, "SaveSettings", { sfx = 0.6 }) -- inside the gap: still saved before the leave
		w:advance(0.05)
		Game.leave(w, "Ann", 3)
		local stored = w.datastore:peek(Game.data(w).activeStoreName(), "u_11")
		w:expectEqual("the store holds the latest sfx", stored.settings.sfx, 0.6)
		local again = Game.join(w, "Ann", { userId = 11 })
		local first = w:events(again, "Profile")[1]
		w:expect("a Profile push arrived", first ~= nil)
		local s = first and first.args[1].settings or {}
		w:expectEqual("music", s.music, 0.2)
		w:expectEqual("sfx", s.sfx, 0.6)
		w:expectEqual("ambience", s.ambience, 0)
		w:expectEqual("calm motion", s.calmMotion, true)
		w:expectEqual("camera", s.cameraMode, "Off")
		w:expectEqual("vibration", s.haptics, false)
	end)

	scenario(t, "an old save without settings loads the defaults", { isStudio = true }, function(w)
		local Settings = boot(w)
		w.datastore:seed("PlayerData_studio", "u_11", { schemaVersion = 2, tickets = 77 })
		local ann = Game.join(w, "Ann", { userId = 11 })
		local s = Settings.get(ann)
		w:expect("defaults", s.music == 1 and s.sfx == 1 and s.ambience == 1 and s.calmMotion == false and s.cameraMode == "Auto" and s.haptics == true)
		w:expectEqual("the tickets are kept", Game.profile(w, ann).tickets, 77)
	end)
end
