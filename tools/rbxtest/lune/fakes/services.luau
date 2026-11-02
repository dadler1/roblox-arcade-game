--!nonstrict
-- Small fakes for the services a server script touches but a test rarely cares about.
--
--   Services.http(scheduler, seed)         HttpService: GenerateGUID, JSONEncode, JSONDecode
--   Services.policy(options)               PolicyService: GetPolicyInfoForPlayerAsync from a table
--   Services.recorder(name)                any method call is logged in recorder.calls (AnalyticsService ...)
--   Services.workspace(instances, scheduler)   a Workspace instance with GetServerTimeNow, Raycast hook
--
-- Known differences from the engine:
--  * GenerateGUID returns a deterministic, unique-per-call id shaped like a GUID, not a random one.
--  * JSONEncode / JSONDecode use Lune's serde: key order is not the engine's, and a table that
--    mixes array and dictionary keys is handled differently.
--  * PolicyService answers `policy.byUserId[userId]` or `policy.default`; the engine's table has
--    many more fields.
--  * A recorder accepts any method with any arguments and returns nil; the real service may
--    validate arguments, throttle or yield.
--  * Workspace has no physics: Raycast, Blockcast and GetPartBoundsInBox answer from
--    `instances.queries` (a GridWorld, see gridworld.luau) or find nothing, and the world is
--    whatever the test builds under it.

local serde = require("@lune/serde")

local Services = {}

function Services.http(scheduler, seed: number?)
	local counter = 0
	local base = (seed or 1) * 2654435761 % 4294967296
	local http = {}
	function http:GenerateGUID(wrap: boolean?)
		counter += 1
		local mixed = (base + counter * 40503) % 4294967296
		local body = ("%08x-%04x-4%03x-8%03x-%012x"):format(mixed, counter % 65536, counter % 4096, (mixed // 7) % 4096, counter * 4099 % 281474976710656)
		return if wrap == false then body else "{" .. body .. "}"
	end
	function http:JSONEncode(value)
		return serde.encode("json", value)
	end
	function http:JSONDecode(text)
		return serde.decode("json", text)
	end
	return http
end

function Services.policy(options)
	local policy = {
		default = options and options.default or { ArePaidRandomItemsRestricted = false },
		byUserId = {},
		failFor = {}, -- userId -> true raises
		calls = 0,
	}
	function policy:GetPolicyInfoForPlayerAsync(player)
		self.calls += 1
		if self.failFor[player.UserId] then
			error("HTTP 500 (injected PolicyService failure)", 0)
		end
		return self.byUserId[player.UserId] or self.default
	end
	return policy
end

function Services.recorder(name: string)
	local recorder = { Name = name, calls = {} }
	return setmetatable(recorder, {
		__index = function(self, method)
			return function(_, ...)
				table.insert(self.calls, { method = method, args = table.pack(...) })
				return nil
			end
		end,
	})
end

function Services.workspace(instances, scheduler)
	instances.define("Workspace", {
		defaults = { StreamingEnabled = false, Gravity = 196.2 },
		methods = {
			GetServerTimeNow = function()
				return scheduler:unixNow()
			end,
			-- Spatial queries answer from `instances.queries` (see gridworld.luau); with none
			-- attached the world is empty: no hits, no parts.
			Raycast = function(self, origin, direction, params)
				local q = instances.queries
				return q and q:raycast(origin, direction, params) or nil
			end,
			Blockcast = function(self, cf, size, direction, params)
				local q = instances.queries
				return q and q:blockcast(cf, size, direction, params) or nil
			end,
			GetPartBoundsInBox = function(self, cf, size, params)
				local q = instances.queries
				return if q then q:partsInBox(cf, size, params) else {}
			end,
		},
	})
	local workspace = instances.new("Workspace")
	workspace.Name = "Workspace"
	return workspace
end

return Services
