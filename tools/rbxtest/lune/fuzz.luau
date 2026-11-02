--!nonstrict
-- Remote fuzzing: malformed arguments for any remote, and a runner that fires them at a world and
-- reports what broke.
--
--   Fuzz.junk(w)                     named malformed values: nil, wrong types, NaN, huge, negative,
--                                    empty and long strings, deep and wide tables, instances ...
--   Fuzz.unsendable()                values the network refuses (a function, a cyclic table)
--   Fuzz.argLists(w, rng, valid, o)  argument lists built around one valid call
--   Fuzz.fuzzRemotes(w, remotes, o)  fire every list at every remote, for every player, in every
--                                    phase; returns a report
--   Fuzz.burst(w, player, remote, args, count, o)   spam one call and count how many took effect
--
-- fuzzRemotes options (all optional):
--   players    list of player names or instances to fire as (default: everyone in the game)
--   valid      { [remoteName] = { args... } or function(w, player) -> { args... } } a valid call per
--              remote, used to build near-miss lists (a function gets the current world and player)
--   phases     { { name, prepare = function(w) end, players = {...}, step = seconds }, ... } world
--              states to repeat the run in ("wrong-state calls": before the profile loaded, while
--              seated, in a match ...). A phase may name its own players and step.
--   snapshot   function(w) -> table, taken before and after every call
--   invariant  function(before, after, call) -> message or nil; a message is a violation.
--              Default: any change at all to the snapshot is a violation
--   step       virtual seconds advanced after each call (default 0.25; keeps rate limits from
--              swallowing the whole run)
--   maxCalls   most argument lists per remote and player (default 400; extras are sampled)
--   skip       { [remoteName] = true } remotes not to fire
--   afterCall  function(w, call) run after every call (extra checks that record into report.extra)
--
-- Report: { calls, rejected (could not be sent), noHandler, errors = { {remote, label, message,
-- player, phase} }, violations = { {remote, label, message, ...} }, perPlayer = { [name] = {
-- [remote] = { calls, responses } } }, remotes = { names fired } }

local FakeNet = require("./fakes/net")
local Asserts = require("./asserts")

local Fuzz = {}

local function deepTable(depth: number)
	local root = {}
	local cursor = root
	for _ = 1, depth do
		local child = {}
		cursor.next = child
		cursor = child
	end
	return root
end

-- Named malformed values. Instances come from the world so the fake server sees real references.
function Fuzz.junk(w)
	local list = {}
	local function add(name: string, value)
		table.insert(list, { name = name, value = value })
	end
	add("nil", nil)
	add("true", true)
	add("false", false)
	add("zero", 0)
	add("negative one", -1)
	add("fraction", 0.5)
	add("big", 1e15)
	add("huge", 1e308)
	add("negative huge", -1e308)
	add("infinity", math.huge)
	add("negative infinity", -math.huge)
	add("NaN", 0 / 0)
	add("2^53", 2 ^ 53)
	add("int32 min", -2147483648)
	add("tiny", 1e-300)
	add("empty string", "")
	add("space", " ")
	add("short string", "a")
	add("number string", "1")
	add("negative string", "-1")
	add("nan string", "nan")
	add("format string", "%s%d")
	add("newline string", "line1\nline2")
	add("null byte", "a\0b")
	add("unicode", "n\u{303}\u{1F600}")
	add("long string", string.rep("x", 300))
	add("very long string", string.rep("y", 20000))
	add("empty table", {})
	add("array", { 1, 2, 3 })
	add("dictionary", { a = 1, b = "two" })
	add("nested table", { { {} } })
	add("deep table", deepTable(120))
	add(
		"wide array",
		(function()
			local a = {}
			for i = 1, 1000 do
				a[i] = i
			end
			return a
		end)()
	)
	add("NaN in table", { 0 / 0 })
	add("mixed table", { 1, 2, a = 3 })
	add("sparse table", { [1] = 1, [1000000] = 2 })
	add("negative key table", { [-1] = 1 })
	add("table with false", { false })
	local roblox = require("@lune/roblox")
	add("Vector3", roblox.Vector3.new(1, 2, 3))
	add("huge Vector3", roblox.Vector3.new(1e30, -1e30, 1e30))
	add("CFrame", roblox.CFrame.new(1, 2, 3))
	add("Enum item", roblox.Enum.Material.Plastic)
	if w then
		add("part", w.instances.new("Part"))
		add("folder", w.instances.new("Folder"))
		local first = w.players:all()[1]
		if first then
			add("player", first)
			if first.Character then
				add("character", first.Character)
			end
		end
	end
	return list
end

function Fuzz.unsendable()
	local cyclic = {}
	cyclic.self = cyclic
	return {
		{ name = "function", value = function() end },
		{ name = "cyclic table", value = cyclic },
	}
end

local function shuffled(list, rng)
	local out = table.clone(list)
	for i = #out, 2, -1 do
		local j = rng:NextInteger(1, i)
		out[i], out[j] = out[j], out[i]
	end
	return out
end

-- Argument lists around one valid call. Each entry: { label, args = packed }.
function Fuzz.argLists(w, rng, valid, options)
	local opts = options or {}
	local junk = Fuzz.junk(w)
	local lists = {}
	local function add(label: string, ...)
		table.insert(lists, { label = label, args = table.pack(...) })
	end
	add("no arguments")
	for _, j in junk do
		add("single " .. j.name, j.value)
	end
	if valid then
		local n = valid.n or #valid
		-- one position replaced by each junk value
		for position = 1, math.max(n, 1) do
			for _, j in junk do
				local args = table.pack(table.unpack(valid, 1, n))
				args.n = math.max(n, position)
				args[position] = j.value
				table.insert(lists, { label = ("arg %d = %s"):format(position, j.name), args = args })
			end
		end
		-- fields of a table argument replaced / removed
		for position = 1, n do
			local original = valid[position]
			if type(original) == "table" then
				for key, _ in original do
					for _, j in junk do
						local copy = table.clone(original)
						copy[key] = j.value
						local args = table.pack(table.unpack(valid, 1, n))
						args[position] = copy
						table.insert(lists, { label = ("arg %d.%s = %s"):format(position, tostring(key), j.name), args = args })
					end
				end
			end
		end
		-- fewer arguments
		for keep = 0, n - 1 do
			local args = table.pack(table.unpack(valid, 1, keep))
			args.n = keep
			table.insert(lists, { label = ("only the first %d args"):format(keep), args = args })
		end
		-- extra arguments
		for extra = 1, 3 do
			local args = table.pack(table.unpack(valid, 1, n))
			for k = 1, extra do
				args[n + k] = "extra"
			end
			args.n = n + extra
			table.insert(lists, { label = ("%d extra args"):format(extra), args = args })
		end
	else
		-- No template: pairs of junk values.
		local pairsTaken = 0
		for _, a in shuffled(junk, rng) do
			for _, b in shuffled(junk, rng) do
				pairsTaken += 1
				if pairsTaken > 40 then
					break
				end
				add(("pair %s, %s"):format(a.name, b.name), a.value, b.value)
			end
			if pairsTaken > 40 then
				break
			end
		end
		add("three numbers", 1, 2, 3)
		add("four strings", "a", "b", "c", "d")
	end
	local cap = opts.maxCalls or 400
	if #lists > cap then
		local keep = { lists[1] }
		for i, entry in shuffled(lists, rng) do
			if #keep >= cap then
				break
			end
			if entry ~= lists[1] then
				table.insert(keep, entry)
			end
		end
		lists = keep
	end
	return lists
end

local function remoteKind(w, name: string)
	local remote = w.net:remote(name)
	return if remote.ClassName == "RemoteFunction" then "function" else "event", remote
end

-- Fires lists at one remote as one player. Appends findings to the report.
local function fireLists(w, report, player, name: string, lists, opts, phaseName)
	local kind = remoteKind(w, name)
	local perPlayer = report.perPlayer[player.Name]
	if not perPlayer then
		perPlayer = {}
		report.perPlayer[player.Name] = perPlayer
	end
	local stat = perPlayer[name]
	if not stat then
		stat = { calls = 0, responses = 0 }
		perPlayer[name] = stat
	end
	for _, entry in lists do
		if player.Parent == nil then
			return -- the player was kicked by an earlier call; the rest cannot be sent
		end
		local before = if opts.snapshot then Asserts.snapshot(opts.snapshot(w)) else nil
		local errorsBefore = #w.scheduler.errors
		local sentBefore = #w.net.sent
		local ok, why
		if kind == "function" then
			local results = table.pack(w.net:clientInvoke(player, name, table.unpack(entry.args, 1, entry.args.n)))
			ok, why = results[1], results[2]
			if not ok then
				if type(why) == "string" and string.find(why, "OnServerInvoke is not set", 1, true) then
					report.noHandler[name] = true
					ok, why = true, nil
				elseif type(why) == "string" and string.find(why, "cannot send", 1, true) then
					report.rejected += 1
					ok, why = true, nil
				else
					table.insert(report.errors, { remote = name, label = entry.label, message = tostring(why), player = player.Name, phase = phaseName })
					ok, why = true, nil
				end
			end
		else
			ok, why = w.net:clientFire(player, name, table.unpack(entry.args, 1, entry.args.n))
			if not ok then
				report.rejected += 1
			end
		end
		w.scheduler:advance(opts.step or 0.25)
		report.calls += 1
		stat.calls += 1
		stat.responses += #w.net.sent - sentBefore
		-- Errors raised in server threads.
		local errors = w.scheduler.errors
		if #errors > errorsBefore then
			for i = errorsBefore + 1, #errors do
				table.insert(report.errors, {
					remote = name,
					label = entry.label,
					message = errors[i].message,
					traceback = errors[i].traceback,
					player = player.Name,
					phase = phaseName,
				})
			end
			for i = #errors, errorsBefore + 1, -1 do
				table.remove(errors, i)
			end
		end
		if opts.snapshot then
			local after = Asserts.snapshot(opts.snapshot(w))
			local message
			if opts.invariant then
				message = opts.invariant(before, after, { remote = name, label = entry.label, args = entry.args, player = player })
			else
				message = Asserts.diff(before, after)
			end
			if message then
				table.insert(report.violations, { remote = name, label = entry.label, message = message, player = player.Name, phase = phaseName })
			end
		end
		if opts.afterCall then
			opts.afterCall(w, { remote = name, label = entry.label, player = player, report = report })
		end
	end
end

-- remotes: list of names (strings).
function Fuzz.fuzzRemotes(w, remotes, options)
	local opts = options or {}
	local report = {
		calls = 0,
		rejected = 0,
		noHandler = {},
		errors = {},
		violations = {},
		perPlayer = {},
		remotes = {},
		phases = {},
		extra = {},
	}
	local phases = opts.phases or { { name = "default" } }
	for _, phase in phases do
		if phase.prepare then
			phase.prepare(w)
		end
		table.insert(report.phases, phase.name)
		local who = {}
		for _, p in phase.players or opts.players or w.players:all() do
			table.insert(who, w:player(p))
		end
		local phaseOpts = opts
		if phase.step then
			phaseOpts = table.clone(opts)
			phaseOpts.step = phase.step
		end
		for _, name in remotes do
			if not (opts.skip and opts.skip[name]) then
				if not table.find(report.remotes, name) then
					table.insert(report.remotes, name)
				end
				local template = opts.valid and opts.valid[name]
				for _, player in who do
					local valid = template
					if type(valid) == "function" then
						valid = valid(w, player)
					end
					if valid and not valid.n then
						valid = table.pack(table.unpack(valid))
					end
					local lists = Fuzz.argLists(w, w.rng, valid, opts)
					fireLists(w, report, player, name, lists, phaseOpts, phase.name)
				end
			end
		end
	end
	return report
end

-- Spams one call `count` times with no time passing (or `spacing` seconds between) and returns how
-- many took effect, as counted by `measure()` (a number that grows when the call has an effect;
-- default: server events sent).
function Fuzz.burst(w, playerOrName, remote: string, args, count: number, options)
	local opts = options or {}
	local player = w:player(playerOrName)
	local measure = opts.measure or function()
		return #w.net.sent
	end
	local before = measure()
	local packed = args and table.pack(table.unpack(args)) or table.pack()
	if args and args.n then
		packed = args
	end
	local kind = remoteKind(w, remote)
	for _ = 1, count do
		if kind == "function" then
			w.net:clientInvoke(player, remote, table.unpack(packed, 1, packed.n))
		else
			w.net:clientFire(player, remote, table.unpack(packed, 1, packed.n))
		end
		if opts.spacing and opts.spacing > 0 then
			w.scheduler:advance(opts.spacing)
		end
	end
	w.scheduler:advance(0)
	return measure() - before
end

Fuzz.copyArgs = FakeNet.copyArgs

return Fuzz
