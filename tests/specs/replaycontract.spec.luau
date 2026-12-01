-- The replay contract of the five client-run games (card arcade-kit, slice K1; requirement R-0024 criterion 5; decision D8).
-- Snake, Snack Drop, Basket Toss, Run and Escape and Mountain Racers run on the player's device with the shared Sim module; the
-- client reports what the player did and the server replays it from a seed to decide the score, and so the ticket payout. A
-- presentation change (sprites, juice, HUD) must not move any of that, so this spec records it as it is TODAY:
--   * markers: the lines of each client file that make the contract (the Sim requires, every message sent to the server, how a
--     payload is built, the send rate), trimmed so indentation and line numbers do not matter;
--   * checksums (SHA-256 of the text with line endings normalised) of the server game module and of every Sim module the game
--     replays, plus of the Config tables the sim reads and the game's Config.Payouts row.
-- It records code; it changes no behaviour. A failure means the contract moved: that is either a mistake in a presentation
-- slice (G4, G5: undo it) or an intended rule change, which is its own X-card at Risk high (economy-analyst first, Opus
-- code review, roblox-dev:roblox-reviewer); only that card updates the numbers below. The score-equality check (the Results
-- score equals the game's own score for one round of each) is a Studio run and is not part of this spec.

local fs = require("@lune/fs")
local serde = require("@lune/serde")

type Entry = {
	client: string,
	server: string,
	base: string?, -- a shared server base the game extends (src/server/SoloReplay.luau): its checksum is pinned for the game too
	sims: { string },
	configKeys: { string }, -- Config.<key> tables the sim and the server module read
	markers: { string },
	hashes: { [string]: string }, -- path or "Config.<key>" or "Config.Payouts.<game>" -> sha256
}

-- Refreshed for R-0048 P2 (progression without a wall): the per-game dailyCap / practiceDailyCap keys left each Config.Payouts row for
-- Config.Payouts.ArcadePool (the shared daily pool); the score and payout rates are unchanged.
-- Refreshed for AR1 (game registry and SoloReplay): the five solo server modules now extend src/server/SoloReplay.luau (the same
-- replay, the same payout input); the base's checksum is pinned for each of them too.
-- Card a5a6c5 (Snack Drop): the server's per-sample slack now shrinks with the gap between samples (a burst of tiny steps was a
-- teleport); honest 0.1 s samples keep the full slack. The client markers did not change: the flush rides in Main's forfeit message.
-- Card 6af5dc6c (Snack Drop): the server module now reads at most 100 entries of one samples message (MAX_BATCH); honest play sends about 3 per 0.25 s, so the score is the same. The client markers did not change.
-- Card 336 (security audit M2): the Snake server module drops a turn whose step is not a whole number (2.5, NaN, infinity); the client markers did not change.
-- To refresh after an approved X-card: run `lune run tests/run replaycontract`; each failing check prints the new value.
local CONTRACT: { [string]: Entry } = {
	Snake = {
		client = "src/client/Games/Snake.luau",
		server = "src/server/Games/Snake.luau",
		base = "src/server/SoloReplay.luau",
		sims = { "Snake" },
		configKeys = { "Snake" },
		markers = {
			"local Sim = require(Shared.Sim.Snake)",
			"local PROGRESS_INTERVAL = 0.3",
			"local function report(payload: any)",
			"ctx.send(payload)",
			"lastStepAte = Sim.step(s, turn)",
			"report({ turn = { step = s.step, dir = s.dir } })",
			"lastStepAte = Sim.step(s, dir)",
			"report({ turn = { step = s.step, dir = s.dir } })",
			"report({ done = s.step })",
			"report({ progress = s.step - 1 })",
			"local newSim = Sim.new(data.seed)",
		},
		hashes = {
			["Config.Payouts.Snake"] = "49c2963dbc02f4644784783cfddc555ba588dcd2c692774869b821caf6db1f21",
			["Config.Snake"] = "eded29135057222fda87d58b422da8b79866afd5d31b8e0347d52d230681f822",
			["src/server/Games/Snake.luau"] = "30b5360ac6cb5f757748b0536cfdc17c2f78669b97798ee863632efeefc70129",
			["src/server/SoloReplay.luau"] = "3335a7bd0647c0f5d84ae6bc36fe801715126ddac68264ace8d0be9531fcd1cb",
			["src/shared/Sim/Snake.luau"] = "7cadbccd7dc33b74a29d8862a27eca1ca7c7e55caba97ad3ebb91af80207ffeb",
		},
	},
	SnackDrop = {
		client = "src/client/Games/SnackDrop.luau",
		server = "src/server/Games/SnackDrop.luau",
		base = "src/server/SoloReplay.luau",
		sims = { "SnackDrop" },
		configKeys = { "SnackDrop" },
		markers = {
			"local Sim = require(Shared.Sim.SnackDrop)",
			"local SEND_EVERY = 0.25",
			"ctx.send({ forfeit = true })",
			"pos = Sim.clampToFloor(pos + dir * C.PlayerSpeed * dt)",
			"table.insert(pending, { t, pos.X, pos.Y })",
			"ctx.send({ samples = pending })",
			"ctx.send({ samples = pending })",
			"ctx.send({ done = true })",
			"local sched = Sim.schedule(data.seed)",
		},
		hashes = {
			["Config.Payouts.SnackDrop"] = "f9d97abfc27d10719c612211164106d8ff8ff918036e4e119a641ebdeb1c85a0",
			["Config.SnackDrop"] = "e439ae9ec439fe61bddf80822255211dc7ef15856e357780c45c2a6f4dc449cd",
			["src/server/Games/SnackDrop.luau"] = "ae24cb087da89643b7a63b6114e678dc00e8312a29ced0f11a127bbe67e2c859",
			["src/server/SoloReplay.luau"] = "3335a7bd0647c0f5d84ae6bc36fe801715126ddac68264ace8d0be9531fcd1cb",
			["src/shared/Sim/SnackDrop.luau"] = "a476ae12c69874d9af4af2893cddcd67b843803521c4740e39ce23e729bda364",
		},
	},
	BasketToss = {
		client = "src/client/Games/BasketToss.luau",
		server = "src/server/Games/BasketToss.luau",
		base = "src/server/SoloReplay.luau",
		sims = { "BasketToss" },
		configKeys = { "BasketToss" },
		markers = {
			"local Sim = require(Shared.Sim.BasketToss)",
			"local shot = Sim.shoot(g, t, aim, power)",
			"ctx.send({ shot = { t, shot.angle, shot.power } })",
			"ctx.send({ done = true })",
			"round = Sim.newGame(data.seed)",
		},
		hashes = {
			["Config.BasketToss"] = "e5df7e93098b4f89b90b036bcdc3eb893d77c58d47648c03a56a305f4a28a2cd",
			["Config.Payouts.BasketToss"] = "948ca1287d555cd9fae7fddc791efbcb6b0c32dac47056e3df168578a721bf31",
			["src/server/Games/BasketToss.luau"] = "abdc7806be27a19c676764c869deaf5afecf533aba201dd5b34497022c5b038b",
			["src/server/SoloReplay.luau"] = "3335a7bd0647c0f5d84ae6bc36fe801715126ddac68264ace8d0be9531fcd1cb",
			["src/shared/Sim/BasketToss.luau"] = "96dcf91b8ed2b903d133a032a4616a2b9bd73cdf785c805ff0bd33699e16ade1",
		},
	},
	RunEscape = {
		client = "src/client/Games/RunEscape.luau",
		server = "src/server/Games/RunEscape.luau",
		base = "src/server/SoloReplay.luau",
		sims = { "RunEscape", "RunEscapeGen", "RunEscapeLevel", "SeedMix" },
		configKeys = { "RunEscape" },
		markers = {
			"local Gen = require(Shared.Sim.RunEscapeGen)",
			"local Sim = require(Shared.Sim.RunEscape)",
			"local SEND_EVERY = 0.25",
			"local level = Gen.generate(ctx.seed or 1)",
			"local payload: any = { inputs = pending }",
			"payload.done = true",
			"ctx.send(payload)",
			"local target = math.min(math.floor(t * C.TickRate), Sim.RoundTicks)",
			"table.insert(pending, { s.tick + 1, bits })",
			"for _, e in Sim.step(s, bits) do",
			"state = Sim.new(level)",
		},
		hashes = {
			["Config.Payouts.RunEscape"] = "34579239d6a8f518fdd88a535a2ec844c4e4e38466ab4865f3c8f6dbfd79ff3d",
			["Config.RunEscape"] = "a862caaff45661345dd3a8b46b1a4b87e259185688ea143d6e3565739a043d92",
			["src/server/Games/RunEscape.luau"] = "c9fbfa1212f269dd16e96503c7b46b58b7e8d434d04f8be32f75849a6f28a0f3",
			["src/server/SoloReplay.luau"] = "3335a7bd0647c0f5d84ae6bc36fe801715126ddac68264ace8d0be9531fcd1cb",
			["src/shared/Sim/RunEscape.luau"] = "586608004d01d4122f572890e2ae26f2ef9f0cf855443259b0a9f598f263b19d",
			["src/shared/Sim/RunEscapeGen.luau"] = "1a59d1c6c3ffc5fb1ac0a4a82870c5fd3b19f8a11625df1ae1e6d723c4cf1b04",
			["src/shared/Sim/RunEscapeLevel.luau"] = "7aca7d7787e6eb219b5885628ad4ac7379946615c069308c660d774f59be169c",
			["src/shared/Sim/SeedMix.luau"] = "f26a49e07a9365ec8ea2455e5d95c81b8b5434ab4f7c7eba4646564ba5e71bae",
		},
	},
	MountainRacers = {
		client = "src/client/Games/MountainRacers.luau",
		server = "src/server/Games/MountainRacers.luau",
		sims = { "Racer", "RacerTrack", "RacerTrackGen", "SeedMix" },
		configKeys = { "MountainRacers" },
		markers = {
			"local Gen = require(Shared.Sim.RacerTrackGen)",
			"local Sim = require(Shared.Sim.Racer)",
			"local SEND_EVERY = 0.1",
			"local track = Gen.generate(ctx.seed or 1)",
			"local target = math.min(math.floor(t * C.TickRate), Sim.LimitTicks)",
			"table.insert(pending, { c.tick + 1, b })",
			"for _, e in Sim.step(c, b) do",
			"ctx.send({ inputs = pending, upTo = c.tick })",
			"car = Sim.new(track)",
		},
		hashes = {
			["Config.MountainRacers"] = "d7dc223372109424306bdaf240f4a70e2a3d96fd0669ec95d62244d572de1662",
			["Config.Payouts.MountainRacers"] = "6025011dd691110903da6332511bfb79422435a6ea9fe7c9d4b4f0549485230c",
			["src/server/Games/MountainRacers.luau"] = "d2602e8f22ca209dbb37ff6328afeda62e66b5534de6a196cb915a8ad68f4b41",
			["src/shared/Sim/Racer.luau"] = "49310f7fd66383f57979d54bd91f754513a09bdb85901feed2aff89e7d1738f2",
			["src/shared/Sim/RacerTrack.luau"] = "69975c5704cdf1e3d2440183752e8bcbbdf6ac876999b91702790917f4f10f3d",
			["src/shared/Sim/RacerTrackGen.luau"] = "1a58a243bdbde2dc306a6364c8f872a67ee32da3153b6b90677c83bd8dad324d",
			["src/shared/Sim/SeedMix.luau"] = "f26a49e07a9365ec8ea2455e5d95c81b8b5434ab4f7c7eba4646564ba5e71bae",
		},
	},
	FizzFloat = {
		client = "src/client/Games/FizzFloat.luau",
		server = "src/server/Games/FizzFloat.luau",
		base = "src/server/SoloReplay.luau",
		sims = { "FizzFloat", "SeedMix" },
		configKeys = { "FizzFloat" },
		markers = {
			"local Sim = require(Shared.Sim.FizzFloat)",
			"local SEND_EVERY = 0.25 -- seconds between reports of the held buttons",
			"ctx.send({ forfeit = true })",
			"local payload: any = { inputs = pending }",
			"payload.done = true",
			"ctx.send(payload)",
			"local target = math.min(math.floor(t * C.TickRate), Sim.MaxTicks)",
			"table.insert(pending, { s.tick + 1, bits })",
			"for _, e in Sim.step(s, bits) do",
			"state = Sim.new(seed)",
		},
		hashes = {
			["Config.FizzFloat"] = "2451bb0c4b2d8f7b758bffd3eaba6ffb7aae544fa60f50e65aaad7d2fbe17d46",
			["Config.Payouts.FizzFloat"] = "d25887aadd94e8d55f8388ddeeb168496efc6f2ccede28a8c45868b873737c9c",
			["src/server/Games/FizzFloat.luau"] = "9991758f4296da889cc090d29a8933dc40a5310773f07ad066d882b1eaaae9c6",
			["src/server/SoloReplay.luau"] = "3335a7bd0647c0f5d84ae6bc36fe801715126ddac68264ace8d0be9531fcd1cb",
			["src/shared/Sim/FizzFloat.luau"] = "ba9776f9e16aadf006d8a192eb8effbf86e24531e297e15687e4013cae17d037",
			["src/shared/Sim/SeedMix.luau"] = "f26a49e07a9365ec8ea2455e5d95c81b8b5434ab4f7c7eba4646564ba5e71bae",
		},
	},
	MoleMallet = {
		client = "src/client/Games/MoleMallet.luau",
		server = "src/server/Games/MoleMallet.luau",
		base = "src/server/SoloReplay.luau",
		sims = { "MoleMallet" },
		configKeys = { "MoleMallet" },
		markers = {
			"local Sim = require(Shared.Sim.MoleMallet)",
			"local SEND_EVERY = 0.25 -- seconds between reports of the taps",
			"local schedule = Sim.schedule(seed)",
			"table.insert(pending, { t, h })",
			"local payload: any = { taps = pending }",
			"payload.done = true",
			"ctx.send(payload)",
			"state = Sim.new(seed)",
		},
		hashes = {
			["Config.MoleMallet"] = "1297b5be5bfc73f6f299ef7cf30315e5aa773e3495ec403f6823fab0cbd7c828",
			["Config.Payouts.MoleMallet"] = "e810b35c091afa8e8b6de93116ca98d4e20353e9bc6b8471033dd43bc8a64679",
			["src/server/Games/MoleMallet.luau"] = "72c66ada0220e16673a25d3c34b373b27e78f35096b8a25b7439a13c6a2a17a2",
			["src/server/SoloReplay.luau"] = "3335a7bd0647c0f5d84ae6bc36fe801715126ddac68264ace8d0be9531fcd1cb",
			["src/shared/Sim/MoleMallet.luau"] = "97bd13ae604f6eb3262b33f86cb9cde8ac3966f69b1968da84e73e0afa3648ec",
		},
	},
}

local GAMES = { "Snake", "SnackDrop", "BasketToss", "RunEscape", "MountainRacers", "FizzFloat", "MoleMallet" }

local function normalise(text: string): string
	return (string.gsub(text, "\r", ""))
end

local function checksum(text: string): string
	return serde.hash("sha256", normalise(text))
end

-- The marker lines of a client file: trimmed, in file order. A line is a marker when it requires a Sim or generator module, sends
-- anything to the server, builds or fills a payload, or sets how often the client sends.
local MARKER_PATTERNS = {
	"^local %w+ = require%(Shared%.Sim%.",
	"ctx%.send",
	"^report%(",
	"^local function report",
	"^local payload",
	"^payload%.",
	"^table%.insert%(pending",
	"^local SEND_EVERY",
	"^local PROGRESS_INTERVAL",
	-- The calls that advance or start the client's sim, so file order also pins the order of a send against a step (a
	-- reported input must be tagged with the tick BEFORE the step runs). Render reads (Sim.hoopX, Sim.moverAt) are not markers.
	"Sim%.step%(",
	"Sim%.new%(",
	"Sim%.newGame%(",
	"Sim%.schedule%(",
	"Sim%.shoot%(",
	"Sim%.clampToFloor%(",
	"Gen%.generate%(",
	"math%.floor%(t %* C%.TickRate%)", -- how many ticks the client runs
}

local function markers(source: string): { string }
	local out = {}
	for line in string.gmatch(normalise(source) .. "\n", "(.-)\n") do
		local trimmed = string.match(line, "^%s*(.-)%s*$")
		if trimmed ~= "" and not string.match(trimmed, "^%-%-") then
			for _, pattern in MARKER_PATTERNS do
				if string.match(trimmed, pattern) then
					table.insert(out, trimmed)
					break
				end
			end
		end
	end
	return out
end

-- A value written the same way whatever the order its keys were added in.
local function canonical(value: any): string
	local kind = type(value)
	if kind == "number" then
		return string.format("%.10g", value)
	elseif kind == "string" then
		return string.format("%q", value)
	elseif kind == "table" then
		local keys = {}
		for k in value do
			table.insert(keys, k)
		end
		table.sort(keys, function(a, b)
			return tostring(a) < tostring(b)
		end)
		local parts = {}
		for _, k in keys do
			table.insert(parts, canonical(k) .. "=" .. canonical(value[k]))
		end
		return "{" .. table.concat(parts, ";") .. "}"
	end
	return tostring(value)
end

return function(t)
	local Config = t.load("src/shared/Config.luau")

	-- The numbers are recorded in the next block by the builder; an empty record means "not recorded yet" and fails.
	local function actual(game: string): (any, { string }, { [string]: string })
		local entry = CONTRACT[game]
		local hashes = {}
		hashes[entry.server] = checksum(fs.readFile(entry.server))
		if entry.base then
			hashes[entry.base] = checksum(fs.readFile(entry.base))
		end
		for _, sim in entry.sims do
			local path = "src/shared/Sim/" .. sim .. ".luau"
			hashes[path] = checksum(fs.readFile(path))
		end
		for _, key in entry.configKeys do
			hashes["Config." .. key] = checksum(canonical(Config[key]))
		end
		hashes["Config.Payouts." .. game] = checksum(canonical(Config.Payouts[game]))
		return entry, markers(fs.readFile(entry.client)), hashes
	end

	for _, game in GAMES do
		t.test(game .. " keeps its replay contract", function()
			local entry, found, hashes = actual(game)
			t.check(game .. ": the contract has markers recorded", #entry.markers > 0)
			t.deepEqual(game .. ": the client's contract lines (Sim requires, sends, payloads) are unchanged", found, entry.markers)
			local paths = {}
			for path in hashes do
				table.insert(paths, path)
			end
			table.sort(paths)
			for _, path in paths do
				t.check(
					("%s: %s is unchanged (now %s); an intended change is an X-card at Risk high"):format(game, path, hashes[path]),
					hashes[path] == entry.hashes[path]
				)
			end
			local recorded = 0
			for _ in entry.hashes do
				recorded += 1
			end
			t.equal(game .. ": every recorded checksum is still checked", recorded, #paths)
		end)
	end

	t.test("all five games send through the same two calls and replay with a shared Sim", function()
		for _, game in GAMES do
			local source = fs.readFile(CONTRACT[game].client)
			t.check(game .. " requires a Shared.Sim module", string.find(source, "require(Shared.Sim.", 1, true) ~= nil)
			t.check(game .. " sends with ctx.send", string.find(source, "ctx.send", 1, true) ~= nil)
			t.check(game .. " never sends a score it computed itself", string.find(source, "ctx.send({ score", 1, true) == nil)
		end
	end)

	-- Tests of the tools: the checksum and the marker finder must see a real change and ignore a harmless one.
	t.test("the checksum ignores line endings and sees any other change", function()
		t.equal("CRLF and LF hash alike", checksum("a\r\nb\r\n"), checksum("a\nb\n"))
		t.check("one changed byte hashes differently", checksum("a\nb\n") ~= checksum("a\nc\n"))
	end)

	t.test("the marker finder follows the contract, not the layout", function()
		local base = "local Sim = require(Shared.Sim.Snake)\nfunction f()\n\tctx.send({ shot = { t, a, p } })\nend\n"
		local moved =
			"-- a note\nlocal Sim = require(Shared.Sim.Snake)\nlocal x = 1\nfunction f()\n\t\t\tctx.send({ shot = { t, a, p } })\n\t\t\tSfx.play('Point')\nend\n"
		t.deepEqual("moved lines, an added sound and new indentation change nothing", markers(moved), markers(base))
		t.deepEqual("both markers are found", markers(base), { "local Sim = require(Shared.Sim.Snake)", "ctx.send({ shot = { t, a, p } })" })
		local edited = "local Sim = require(Shared.Sim.Snake)\nfunction f()\n\tctx.send({ shot = { t, a, p, extra } })\nend\n"
		t.check("an edited payload is seen", markers(edited)[2] ~= markers(base)[2])
		local extra = base .. "ctx.sendArcade({ x = 1 })\n"
		t.equal("a new send is seen", #markers(extra), 3)
		t.check("a commented-out send is not a marker", #markers("-- ctx.send({ x = 1 })\n") == 0)
	end)

	t.test("moving a send past a sim step changes the markers", function()
		-- The shape of Run and Escape's loop: the input is tagged with the tick it will run on, then the sim steps.
		local before = table.concat({
			"for _ = 1, 3 do",
			"\ttable.insert(pending, { s.tick + 1, bits })",
			"\tfor _, e in Sim.step(s, bits) do",
			"\t\tSfx.play('Point')",
			"\tend",
			"end",
		}, "\n")
		local after = table.concat({
			"for _ = 1, 3 do",
			"\tfor _, e in Sim.step(s, bits) do",
			"\t\tSfx.play('Point')",
			"\tend",
			"\ttable.insert(pending, { s.tick + 1, bits })",
			"end",
		}, "\n")
		t.deepEqual(
			"the step is a marker, and the sound is not",
			markers(before),
			{ "table.insert(pending, { s.tick + 1, bits })", "for _, e in Sim.step(s, bits) do" }
		)
		t.check("the reordered loop reads differently", table.concat(markers(before), "|") ~= table.concat(markers(after), "|"))
		t.deepEqual("a sound added between them changes nothing", markers(before .. "\n-- x"), markers(before))
	end)

	t.test("every game records the calls that advance its sim, in order", function()
		-- Run and Escape and Mountain Racers tag an input with the tick it will run on, so the insert must come before the step.
		for _, game in { "RunEscape", "MountainRacers" } do
			local insertAt, stepAt
			for i, line in CONTRACT[game].markers do
				if string.find(line, "table.insert(pending", 1, true) and not insertAt then
					insertAt = i
				elseif string.find(line, "Sim.step(", 1, true) and not stepAt then
					stepAt = i
				end
			end
			t.check(game .. ": the markers hold the insert and the step", insertAt ~= nil and stepAt ~= nil)
			t.check(game .. ": the input is recorded before the sim steps", insertAt ~= nil and stepAt ~= nil and insertAt < stepAt)
		end
		for _, game in GAMES do
			local advances = false
			for _, line in CONTRACT[game].markers do
				if string.find(line, "Sim.", 1, true) and not string.find(line, "require", 1, true) then
					advances = true
				end
			end
			t.check(game .. ": a sim-advancing call is recorded", advances)
		end
	end)

	t.test("the canonical form does not depend on key order", function()
		t.equal("same table, other order", canonical({ b = 2, a = { y = 1, x = 2 } }), canonical({ a = { x = 2, y = 1 }, b = 2 }))
		t.check("a different value differs", canonical({ a = 1 }) ~= canonical({ a = 2 }))
	end)
end
