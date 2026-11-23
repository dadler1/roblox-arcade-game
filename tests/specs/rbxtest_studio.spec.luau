-- Tests of the L3 kit's pure parts (tools/rbxtest/studio): result shaping, the contract diff, budgets,
-- the console allowlist, reachability, asset ids, frame-time summaries and the phase runner, all on
-- fake trees and fake services. The same faults the Studio run injects in a playtest are injected
-- here at the logic level (the mutation checks at the end), so a broken audit shows up offline.

local Audit = require("../../tools/rbxtest/studio/audit")
local Contract = require("../../tools/rbxtest/studio/contract")
local Budgets = require("../../tools/rbxtest/studio/budgets")
local Console = require("../../tools/rbxtest/studio/console")
local Nav = require("../../tools/rbxtest/studio/nav")
local Assets = require("../../tools/rbxtest/studio/assets")
local Perf = require("../../tools/rbxtest/studio/perf")
local Core = require("../../tools/rbxtest/studio/rehearsal_core")

-- A small fake tree with the Instance members the kit uses.
local PARENT_CLASS = {
	Part = "BasePart",
	MeshPart = "BasePart",
	Seat = "BasePart",
	PointLight = "Light",
	SpotLight = "Light",
	BasePart = "Instance",
	Light = "Instance",
	Model = "Instance",
	Folder = "Instance",
	SurfaceGui = "Instance",
	BillboardGui = "Instance",
	Sound = "Instance",
}

local Node = {}
Node.__index = Node

local function node(className: string, name: string, props: any?)
	local self = setmetatable({ ClassName = className, Name = name, Parent = nil, _children = {}, _attrs = {}, _tags = {} }, Node)
	for k, v in props or {} do
		self[k] = v
	end
	return self
end

function Node:add(child)
	child.Parent = self
	table.insert(self._children, child)
	return child
end
function Node:remove(child)
	table.remove(self._children, table.find(self._children, child))
	child.Parent = nil
end
function Node:IsA(className: string): boolean
	local cursor = self.ClassName
	while cursor do
		if cursor == className then
			return true
		end
		cursor = PARENT_CLASS[cursor]
	end
	return false
end
function Node:GetChildren()
	return table.clone(self._children)
end
function Node:GetDescendants()
	local out = {}
	local function walk(n)
		for _, c in n._children do
			table.insert(out, c)
			walk(c)
		end
	end
	walk(self)
	return out
end
function Node:FindFirstChild(name: string)
	for _, c in self._children do
		if c.Name == name then
			return c
		end
	end
	return nil
end
function Node:IsDescendantOf(other)
	local cursor = self.Parent
	while cursor do
		if cursor == other then
			return true
		end
		cursor = cursor.Parent
	end
	return false
end
function Node:GetAttribute(name: string)
	return self._attrs[name]
end
function Node:GetFullName()
	return if self.Parent then self.Parent:GetFullName() .. "." .. self.Name else self.Name
end

-- A tiny world: workspace > Venue > { Lobby > Spawn, Zone > { A, B > Stage }, stations }.
local function world(options: any?)
	local opts = options or {}
	local ws = node("Folder", "Workspace")
	local venue = ws:add(node("Folder", "Venue"))
	venue._attrs.LayoutVersion = opts.version or 2
	venue:add(node("Folder", "Lobby")):add(node("Part", "Spawn"))
	local zone = venue:add(node("Folder", "Zone"))
	zone:add(node("Part", "A"))
	local b = zone:add(node("Model", "B"))
	b:add(node("Part", "Stage"))
	local tagged = { Station = {}, Wheel = {} }
	local function station(name: string, gameType: string)
		local s = venue:add(node("Model", name))
		s._attrs.GameType = gameType
		table.insert(tagged.Station, s)
		return s
	end
	station("Snake_1", "Snake")
	station("Snake_2", "Snake")
	station("Checkers_1", "Checkers")
	table.insert(tagged.Wheel, venue:add(node("Model", "Wheel")))
	local env = {
		container = ws,
		getTagged = function(tag)
			return table.clone(tagged[tag] or {})
		end,
	}
	return ws, venue, tagged, env
end

local CONTRACT = {
	format = "rbxtest-contract-1",
	versionAttribute = "LayoutVersion",
	layouts = {
		["2"] = {
			root = "Venue",
			attributes = { LayoutVersion = 2 },
			paths = { "Lobby/Spawn", "Zone/A", "Zone/B/Stage" },
			tags = {
				Station = { count = 3, groupBy = "GameType", groups = { Snake = 2, Checkers = 1 } },
				Wheel = { count = 1 },
			},
		},
	},
}

return function(t)
	t.tag("meta", "rbxtest", "L3")

	-- Audit framework ---------------------------------------------------------------------------------
	t.test("audit: sanitize makes any value JSON-safe", function()
		local clean = Audit.sanitize({ a = 0 / 0, b = math.huge, c = -math.huge, d = { 1, 2, 3 }, e = print, f = string.rep("x", 700) })
		t.equal("NaN becomes a string", clean.a, "NaN")
		t.equal("infinity becomes a string", clean.b, "inf")
		t.equal("negative infinity", clean.c, "-inf")
		t.deepEqual("arrays stay arrays", clean.d, { 1, 2, 3 })
		t.check("functions become text", type(clean.e) == "string")
		t.check("long strings are cut", #clean.f < 700)
		local mixed = Audit.sanitize({ [1] = "a", name = "b" })
		t.equal("mixed tables get string keys", mixed["1"], "a")
		t.equal("a very deep table is cut", Audit.sanitize({ { { { { { { { 1 } } } } } } } })[1][1][1][1][1][1], "<deep>")
	end)

	t.test("audit: a suite runs its audits in order, shapes every return form and survives errors", function()
		local clock = 0
		local suite = Audit.new({
			clock = function()
				clock += 0.5
				return clock
			end,
		})
		suite:register("table", function()
			return Audit.result("table", true, "fine", { n = 3 })
		end)
		suite:register("multi", function()
			return false, "bad news", { n = 1 }
		end)
		suite:register("boom", function()
			error("kaput")
		end)
		t.deepEqual("registration order", suite:ids(), { "table", "multi", "boom" })
		local results = suite:run()
		t.equal("three rows", #results, 3)
		t.check("a table result passes through", results[1].ok and results[1].numbers.n == 3)
		t.check("ok, detail, numbers are read", not results[2].ok and results[2].detail == "bad news" and results[2].numbers.n == 1)
		t.check("an error is a failure with its text", not results[3].ok and results[3].detail:find("kaput", 1, true) ~= nil)
		t.check("each row has its seconds", results[1].seconds == 0.5)
		t.throws("an audit id is registered once", function()
			suite:register("table", function() end)
		end)
		local summary = Audit.summarize(results)
		t.deepEqual("summary counts", { summary.total, summary.passed, summary.failed, summary.ok }, { 3, 1, 2, false })
		t.deepEqual("summary names the failures", summary.failedIds, { "multi", "boom" })
		t.check("an empty run is not ok", not Audit.summarize({}).ok)
		local report = Audit.report({ phase = "x" }, results, 100, 103.2)
		t.deepEqual(
			"report carries meta, timing and summary",
			{ report.phase, report.seconds, report.summary.total, report.format },
			{ "x", 3.2, 3, "rbxtest-phase-1" }
		)
		t.check("lines name each row", Audit.lines(results):find("FAIL boom", 1, true) ~= nil)
	end)

	-- Contract ---------------------------------------------------------------------------------------------
	t.test("contract: a matching world has no findings", function()
		local _, _, _, env = world()
		local findings, numbers = Contract.diff(CONTRACT, env)
		t.deepEqual("no findings", findings, {})
		t.deepEqual("counted", { numbers.pathsRequired, numbers.pathsMissing, numbers.tagsChecked }, { 3, 0, 2 })
		t.check("the audit row passes", Contract.audit("contract", CONTRACT, env).ok)
	end)

	t.test("contract: findPath follows names", function()
		local _, venue = world()
		t.check("a deep path", Contract.findPath(venue, "Zone/B/Stage") ~= nil)
		t.check("a missing step", Contract.findPath(venue, "Zone/C/Stage") == nil)
	end)

	t.test("contract: a loose part under the zones is found, and the row fails on it (card 7a7693)", function()
		local zones = node("Folder", "Zones")
		local court = zones:add(node("Model", "BO_SportsCourt"))
		court:add(node("Part", "Floor", { Anchored = true }))
		court:add(node("Part", "Wedge1", { Anchored = true }))
		zones:add(node("Folder", "BO_Lobby")):add(node("Part", "Floor", { Anchored = true }))
		local clean = Contract.anchoredAudit("zones_anchored", zones, "Zones")
		t.check("all anchored passes", clean.ok and clean.numbers.loose == 0)
		t.deepEqual("none listed", Contract.unanchored(zones), {})
		-- the Sports Court saved unanchored: the marker and a wedge
		court:FindFirstChild("Floor").Anchored = false
		court:add(node("Part", "Totem", { Anchored = false }))
		zones:FindFirstChild("BO_Lobby"):add(node("Model", "Deep")):add(node("Part", "Bit", { Anchored = false }))
		t.deepEqual(
			"the loose parts are named from the root",
			Contract.unanchored(zones),
			{ "BO_Lobby/Deep/Bit", "BO_SportsCourt/Floor", "BO_SportsCourt/Totem" }
		)
		local bad = Contract.anchoredAudit("zones_anchored", zones, "Zones")
		t.check("the row fails", not bad.ok and bad.numbers.loose == 3)
		t.check(
			"and names the first parts",
			bad.detail:find("BO_SportsCourt/Floor", 1, true) ~= nil and bad.detail:find("3 unanchored under Zones", 1, true) ~= nil
		)
		t.check("a missing Zones folder fails too", not Contract.anchoredAudit("zones_anchored", nil, "Zones").ok)
		-- a part with no Anchored value at all is not anchored either (the saved record omits the default)
		local bare = node("Folder", "Zones")
		bare:add(node("Part", "Floor"))
		t.equal("a part without Anchored counts as loose", #Contract.unanchored(bare), 1)
		-- a long list is cut to six names and a count
		local many = node("Folder", "Zones")
		for i = 1, 9 do
			many:add(node("Part", "P" .. i, { Anchored = false }))
		end
		t.check("nine loose parts: six shown and the rest counted", Contract.anchoredAudit("z", many, "Zones").detail:find("and 3 more", 1, true) ~= nil)
	end)

	t.test("contract: faults are named", function()
		-- A station that lost its tag.
		local _, _, tagged, env = world()
		table.remove(tagged.Station, 1)
		local findings = Contract.diff(CONTRACT, env)
		t.check("count mismatch", findings[1].kind == "tag" and findings[1].expected == 3 and findings[1].actual == 2)
		t.check("and the group", findings[2].kind == "group" and findings[2].subject == "Station/Snake")
		-- A required name that is gone.
		local _, venue, _, env2 = world()
		local zone = venue:FindFirstChild("Zone")
		zone:remove(zone:FindFirstChild("B"))
		local f2, n2 = Contract.diff(CONTRACT, env2)
		t.check("a missing path", f2[1].kind == "path" and f2[1].subject == "Zone/B/Stage" and n2.pathsMissing == 1)
		-- A wrong version attribute.
		local _, venue3, _, env3 = world()
		venue3._attrs.LayoutVersion = 1
		local f3 = Contract.diff(CONTRACT, env3)
		t.check("an unlisted version is reported", f3[1].kind == "version")
		-- A tagged instance outside the root does not count.
		local ws4, _, tagged4, env4 = world()
		local stray = ws4:add(node("Model", "Stray"))
		stray._attrs.GameType = "Snake"
		table.insert(tagged4.Station, stray)
		t.deepEqual("outside the root is ignored", Contract.diff(CONTRACT, env4), {})
		-- An unknown group.
		local _, venue5, tagged5, env5 = world()
		local extra = venue5:add(node("Model", "Odd_1"))
		extra._attrs.GameType = "Odd"
		table.insert(tagged5.Station, extra)
		local f5 = Contract.diff(CONTRACT, env5)
		t.check("an extra station and an unknown group", f5[1].kind == "tag" and f5[2].subject == "Station/Odd")
		-- No root at all.
		local ws6 = node("Folder", "Workspace")
		local f6 = Contract.diff(CONTRACT, {
			container = ws6,
			getTagged = function()
				return {}
			end,
		})
		t.check("a missing root", f6[1].kind == "root")
		t.check("describe lists findings", Contract.describe(f6):find("root Venue", 1, true) ~= nil)
	end)

	-- Budgets ----------------------------------------------------------------------------------------------------
	t.test("budgets: props and stations in an excluded folder are counted by that folder's own row (card 8ca707)", function()
		-- Arcade/WestAnnex holds the annex's props (the benches and the bin) next to its stations. The Arcade row leaves the whole folder out and
		-- the annex row counts all of it, so nothing is lost (the review of W2 feared the annex row counted props only).
		local ws = node("Folder", "Workspace")
		local arcade = ws:add(node("Folder", "Venue")):add(node("Folder", "Arcade"))
		for i = 1, 4 do
			arcade:add(node("Part", "Cab" .. i))
		end
		local annex = arcade:add(node("Folder", "WestAnnex"))
		for i = 1, 3 do
			annex:add(node("Part", "Prop" .. i))
		end
		local station = annex:add(node("Model", "BasketToss_4"))
		station:add(node("Part", "Body"))
		station:add(node("Part", "Seat1"))
		local spec = {
			tolerance = 0,
			budgets = {
				{ id = "arcade_parts", path = "Venue/Arcade", exclude = { "Venue/Arcade/WestAnnex" }, metric = "parts", max = 4 },
				{ id = "westannex_parts", path = "Venue/Arcade/WestAnnex", metric = "parts", max = 5 },
			},
		}
		local rows = Budgets.evaluate(ws, spec)
		t.check("the Arcade row counts its own 4 parts and none of the annex", rows[1].ok and rows[1].value == 4)
		t.check("the annex row counts its 3 props and the station's 2 parts", rows[2].ok and rows[2].value == 5)
		annex:add(node("Part", "ExtraProp"))
		rows = Budgets.evaluate(ws, spec)
		t.check("a sixth annex part fails the annex row", not rows[2].ok and rows[2].value == 6)
		t.check("...and does not touch the Arcade row", rows[1].ok and rows[1].value == 4)
		-- the exclusion must be exact: without it the Arcade row would count the annex too
		spec.budgets[1].exclude = nil
		t.check("without the exclusion the Arcade row over-counts and fails", not Budgets.evaluate(ws, spec)[1].ok)
	end)

	t.test("budgets: counts, exclusions and limits", function()
		local ws, venue = world()
		local zone = venue:FindFirstChild("Zone")
		zone:add(node("PointLight", "L1"))
		zone:add(node("SurfaceGui", "G1"))
		zone:add(node("MeshPart", "M1"))
		zone:add(node("Part", "P1", { Shape = "Enum.PartType.Ball" }))
		local counts = Budgets.measure(ws, "Venue/Zone", { "Venue/Zone/B" }, 500)
		t.deepEqual("counts without the excluded model", { counts.parts, counts.lights, counts.guis }, { 3, 1, 1 })
		t.equal("triangles: block 12 + mesh 500 + ball 224", counts.triangles, 12 + 500 + 224)
		t.check("a missing root has no counts", Budgets.measure(ws, "Venue/Nope", nil, 500) == nil)
		local whole = Budgets.measure(ws, "Venue", nil, 500)
		t.equal("the whole venue", whole.parts, 5)
		local spec = {
			tolerance = 0,
			budgets = {
				{ id = "zone_parts", path = "Venue/Zone", metric = "parts", max = 4 },
				{ id = "zone_lights", path = "Venue/Zone", metric = "lights", max = 0 },
				{ id = "gone", path = "Venue/Nope", metric = "parts", max = 5 },
			},
		}
		local rows = Budgets.evaluate(ws, spec)
		t.check("within the limit", rows[1].ok and rows[1].value == 4)
		t.check("over the limit", not rows[2].ok and rows[2].detail:find("OVER BUDGET", 1, true) ~= nil)
		t.check("a missing root fails", not rows[3].ok and rows[3].value == -1)
		spec.tolerance = 1
		t.check("a tolerance of 100% lets one light through", Budgets.evaluate(ws, spec)[2].ok == false, "0 * 2 is still 0")
		local audit = Budgets.audit("budgets", ws, { tolerance = 0, budgets = { { id = "p", path = "Venue", metric = "parts", max = 6, baseline = 4 } } })
		t.check("growth past the baseline fails", not audit.ok and audit.detail:find("GREW", 1, true) ~= nil)
		t.equal("numbers by id", audit.numbers.p, 5)
		local ok = Budgets.audit("budgets", ws, { tolerance = 0.25, budgets = { { id = "p", path = "Venue", metric = "parts", max = 6, baseline = 4 } } })
		t.check("a tolerance covers a small growth", ok.ok)
		local split = Budgets.audit(
			"budgets",
			ws,
			{ tolerance = 0, baselineTolerance = 0.5, budgets = { { id = "p", path = "Venue", metric = "parts", max = 6, baseline = 4 } } }
		)
		t.check("the baseline has its own tolerance, the limit has none", split.ok)
		local over = Budgets.audit(
			"budgets",
			ws,
			{ tolerance = 0, baselineTolerance = 0.5, budgets = { { id = "p", path = "Venue", metric = "parts", max = 4, baseline = 4 } } }
		)
		t.check("...and the limit still holds", not over.ok)
	end)

	t.test("budgets: measured Tris attributes and streamed-in views", function()
		local ws = node("Folder", "Workspace")
		local venue = ws:add(node("Folder", "Venue"))
		venue._attrs.OffsetX = 0
		local function mesh(name, x, tris)
			local m = venue:add(node("MeshPart", name, { Position = { X = x, Y = 0, Z = 0 } }))
			m._attrs.Tris = tris
			return m
		end
		mesh("Near", 10, 900)
		mesh("Far", 500, 3000)
		venue:add(node("MeshPart", "Unmeasured", { Position = { X = 20, Y = 0, Z = 0 } }))
		local whole = Budgets.measure(ws, "Venue", nil, 500)
		t.equal("a Tris attribute replaces the per-mesh estimate", whole.triangles, 900 + 3000 + 500)
		local view = Budgets.measure(ws, "Venue", nil, 500, { around = { 0, 0, 0 }, radius = 96 })
		t.equal("a view counts only what is within its radius", view.triangles, 900 + 500)
		t.equal("and its parts", view.parts, 2)
		t.equal("meshTriangles counts only MeshParts", view.meshTriangles, 900 + 500)
		local rows = Budgets.evaluate(ws, {
			tolerance = 0,
			meshTriangles = 500,
			budgets = {
				{ id = "near_view", path = "", metric = "triangles", around = { 0, 0, 0 }, radius = 96, max = 1400 },
				{ id = "near_view_tight", path = "", metric = "triangles", around = { 0, 0, 0 }, radius = 96, max = 1399 },
			},
		})
		t.deepEqual("a view row passes at its limit and fails one under it", { rows[1].ok, rows[2].ok }, { true, false })
	end)

	-- Console -------------------------------------------------------------------------------------------------------
	t.test("console: kinds, phases, allowlist and extraction", function()
		t.equal("error kind", Console.kindOf("Enum.MessageType.MessageError"), "Error")
		t.equal("warning kind", Console.kindOf("MessageWarning"), "Warning")
		t.equal("info kind", Console.kindOf("Enum.MessageType.MessageInfo"), "Info")
		t.equal("output kind", Console.kindOf("Enum.MessageType.MessageOutput"), "Output")
		local entries = {
			{ message = "boot warning: layout mismatch", kind = "Warning" },
			{ message = "[rbxtest] marker cutover", kind = "Output" },
			{ message = "boot warning: layout mismatch", kind = "Warning" },
			{ message = "ContentId: rbxassetid://123 failed", kind = "Error" },
			{ message = "Script error somewhere", kind = "Error" },
			{ message = "plain output", kind = "Output" },
		}
		Console.markPhases(entries, "[rbxtest] marker cutover", { "boot", "run" })
		t.deepEqual("phases", { entries[1].phase, entries[2].phase, entries[3].phase }, { "boot", "run", "run" })
		local allow = {
			{ pattern = "layout mismatch", plain = true, kinds = { "Warning" }, phases = { "boot" }, reason = "the old venue is still the world" },
			{ pattern = "rbxassetid://123", plain = true, reason = "a plugin asset that is not ours" },
			{ pattern = "never seen", plain = true, reason = "a rule nothing matches" },
		}
		local c = Console.classify(entries, allow)
		t.deepEqual("counts", { c.errors, c.warnings }, { 2, 2 })
		t.deepEqual("allowed by rule", { c.allowed[1], c.allowed[2] }, { 1, 1 })
		t.equal("a phase-limited rule does not cover the later line", #c.unlisted, 2)
		t.equal("the unlisted are the later warning and the script error", c.unlisted[1].message, "boot warning: layout mismatch")
		t.deepEqual("an unused rule is named", c.unused, { 3 })
		local row = Console.audit("console", entries, allow)
		t.check("the audit fails on unlisted lines", not row.ok and row.numbers.unlisted == 2)
		t.check("the detail shows them", row.detail:find("Script error somewhere", 1, true) ~= nil)
		local clean = Console.audit("console", { entries[1], entries[4] }, allow)
		t.check("only listed lines pass", clean.ok and clean.numbers.allowed == 2)
		t.check("a rule without a reason is invalid", #Console.validate({ { pattern = "x", plain = true } }) == 1)
		t.check("an invalid allowlist fails the audit", not Console.audit("console", {}, { { pattern = "x" } }).ok)
		local beats = Console.extract({
			{ message = "[MogCutscene] warp at 12.500 (planned 12.498, +2 ms)" },
			{ message = "other" },
			{ message = "[MogCutscene] end at 40.100 (planned 40.100, -1 ms)" },
		}, "%[MogCutscene%] (%S+) at ([%d%.]+) %(planned ([%d%.]+), ([%+%-]?%d+) ms%)")
		t.equal("two beats", #beats, 2)
		t.deepEqual("captures", { beats[1][1], tonumber(beats[1][4]), beats[2][1], tonumber(beats[2][4]) }, { "warp", 2, "end", -1 })
	end)

	t.test("console: snapshot and attach read the log service", function()
		local handler
		local fake = {
			GetLogHistory = function()
				return { { message = "old", messageType = "Enum.MessageType.MessageWarning", timestamp = 5 } }
			end,
			MessageOut = {
				Connect = function(_, fn)
					handler = fn
					return { Disconnect = function() end }
				end,
			},
		}
		local snap = Console.snapshot(fake)
		t.deepEqual("history", { snap[1].message, snap[1].kind, snap[1].time }, { "old", "Warning", 5 })
		local sink = {}
		Console.attach(fake, sink)
		handler("new", "Enum.MessageType.MessageError")
		t.deepEqual("a live line", { sink[1].message, sink[1].kind }, { "new", "Error" })
	end)

	-- Reachability -----------------------------------------------------------------------------------------------------
	t.test("nav: reachable, ring-reachable and walled-off targets", function()
		-- A fake pathfinder over x: points with x < 0 are walled off, x between 20 and 30 are inside a prop.
		local env = {
			vector = function(x, y, z)
				return { X = x, Y = y, Z = z }
			end,
			pathfinding = {
				CreatePath = function()
					local path = { Status = "Enum.PathStatus.NoPath", _to = nil }
					function path:ComputeAsync(from, to)
						self._to = to
						local blocked = to.X < 0 or (to.X > 20 and to.X < 30)
						self.Status = if blocked then "Enum.PathStatus.NoPath" else "Enum.PathStatus.Success"
						self._from = from
					end
					function path:GetWaypoints()
						return { { Position = self._from }, { Position = self._to } }
					end
					return path
				end,
			},
		}
		local start = { X = 0, Y = 0, Z = 0 }
		local targets = {
			{ name = "open", pos = { X = 10, Y = 0, Z = 0 }, radius = 4 },
			{ name = "inside_prop", pos = { X = 25, Y = 0, Z = 0 }, radius = 8 },
			{ name = "walled", pos = { X = -50, Y = 0, Z = 0 }, radius = 8 },
		}
		local rows = Nav.reach(start, targets, { agent = {}, ringPoints = 8 }, env)
		t.check("an open target is reached at the point", rows[1].ok and rows[1].via == "point" and rows[1].attempts == 1)
		t.check("a target inside a prop is reached by a ring point", rows[2].ok and rows[2].via == "ring")
		t.check("a walled-off target fails after every ring point", not rows[3].ok and rows[3].attempts == 17)
		local row = Nav.audit("reachability", start, targets, { agent = {} }, env)
		t.check("the audit fails and names the target", not row.ok and row.detail:find("walled", 1, true) ~= nil and row.numbers.unreachable == 1)
		local good = Nav.audit("reachability", start, { targets[1], targets[2] }, { agent = {} }, env)
		t.check("all reachable passes", good.ok and good.numbers.reachable == 2)
		t.check("a path that raises is a failed target", not Nav.reachOne(start, targets[1], {}, {
			vector = env.vector,
			pathfinding = {
				CreatePath = function()
					return {
						ComputeAsync = function()
							error("no navmesh")
						end,
					}
				end,
			},
		}, 8).ok)
	end)

	-- Assets ---------------------------------------------------------------------------------------------------------------
	t.test("assets: ids, collection and preload results", function()
		t.deepEqual("an assetid", Assets.idsIn("rbxassetid://12345"), { "12345" })
		t.deepEqual("a url", Assets.idsIn("http://www.roblox.com/asset/?id=777"), { "777" })
		t.deepEqual("nothing", Assets.idsIn(""), {})
		t.deepEqual("a non-string", Assets.idsIn(5), {})
		local root = node("Folder", "R")
		root:add(node("MeshPart", "M", { MeshId = "rbxassetid://1", TextureID = "rbxassetid://2" }))
		root:add(node("MeshPart", "M2", { MeshId = "rbxassetid://1", TextureID = "" }))
		root:add(node("Sound", "S", { SoundId = "rbxassetid://3" }))
		root:add(node("Part", "Plain"))
		local c = Assets.collect(root)
		local distinct = 0
		for _ in c.ids do
			distinct += 1
		end
		t.deepEqual("three distinct ids in three holders", { distinct, #c.holders, c.ids["1"].count }, { 3, 3, 2 })
		local loaded = Assets.preload(c.holders, {
			contentProvider = {
				PreloadAsync = function(_, list, cb)
					for i, inst in list do
						cb("rbxassetid://" .. i, if inst.Name == "S" then "Enum.AssetFetchStatus.Failure" else "Enum.AssetFetchStatus.Success")
					end
				end,
			},
		}, 2)
		t.deepEqual("loaded and failed", { loaded.loaded, #loaded.failures }, { 2, 1 })
		local row = Assets.audit("assets", c, loaded)
		t.check("a failed asset fails the audit", not row.ok and row.numbers.failed == 1)
		t.check("counting only passes", Assets.audit("assets", c, nil).ok)
	end)

	-- Perf ------------------------------------------------------------------------------------------------------------------------
	t.test("perf: summaries, views and limits", function()
		local s = Perf.summarize({ 0.016, 0.017, 0.016, 0.050, 0.016 })
		t.deepEqual("frames and max", { s.frames, s.maxMs }, { 5, 50 })
		t.near("average", s.avgMs, 23, 0.5)
		t.equal("no frames", Perf.summarize({}).frames, 0)
		local frames = { 0.016, 0.016, 0.040 }
		local connection = { Disconnect = function() end }
		local camera: any = {}
		local env = {
			camera = camera,
			scriptable = "Scriptable",
			cframe = function(from, to)
				return { from = from, to = to }
			end,
			heartbeat = {
				Connect = function(_, fn)
					for _, dt in frames do
						fn(dt)
					end
					return connection
				end,
			},
			stats = {
				InstanceCount = 5000,
				PrimitivesCount = 4000,
				GetTotalMemoryUsageMb = function()
					return 812.34
				end,
			},
			wait = function() end,
		}
		local rows = Perf.sample({ { name = "spawn", from = 1, to = 2 } }, { seconds = 1, settle = 0 }, env)
		t.deepEqual("a sampled view", { rows[1].name, rows[1].frames, rows[1].instances, rows[1].memoryMb }, { "spawn", 3, 5000, 812.3 })
		t.equal("the camera was taken over", camera.CameraType, "Scriptable")
		t.check("within generous limits", Perf.audit("perf", rows, { maxP95Ms = 50 }).ok)
		t.check("a slow view fails", not Perf.audit("perf", rows, { maxP95Ms = 20 }).ok)
		t.check("too many instances fails", not Perf.audit("perf", rows, { maxInstances = 100 }).ok)
		rows[1].frames = 0
		t.check("a view with no frames fails", not Perf.audit("perf", rows, {}).ok)
	end)

	-- Phase runner ----------------------------------------------------------------------------------------------------------------
	t.test("core: a phase runs in its datamodel, collects rows and posts one part", function()
		local posted = {}
		local clockNow = 0
		local function rtFor(datamodel: string, phases: any)
			return {
				datamodel = function()
					return datamodel
				end,
				time = function()
					return 1730000000
				end,
				clock = function()
					clockNow += 1
					return clockNow
				end,
				wait = function() end,
				state = {},
				json = {},
				get = function()
					return ""
				end,
				adapterJson = function()
					return {}
				end,
				module = function(name)
					assert(name == "audit")
					return Audit
				end,
				adapter = function()
					return { phases = phases }
				end,
				post = function(run, part, doc)
					table.insert(posted, { run = run, part = part, doc = doc })
					return true, "saved"
				end,
			}
		end
		local phases = {
			good = {
				datamodel = "Server",
				run = function(ctx)
					ctx.check("a", true, "fine", { n = 1 })
					ctx.add(Audit.result("b", false, "broken"))
					ctx.note("hello")
					t.check(
						"waitFor returns at once when true",
						ctx.waitFor(function()
							return true
						end, 5)
					)
					t.check("waitFor gives up", not ctx.waitFor(function()
						return false
					end, 1, 0.5))
				end,
			},
			crash = {
				datamodel = "Server",
				run = function()
					error("phase blew up")
				end,
			},
			nopost = {
				datamodel = "Edit",
				report = false,
				run = function(ctx)
					ctx.check("x", true, "")
				end,
			},
		}
		local text = Core.run(rtFor("Server", phases), "good", "new")
		t.check("the text starts with the run id and counts", text:find("^run=2024%-10%-27%-%d+ phase=good datamodel=Server 1/2 ok") ~= nil)
		t.check("failures are listed", text:find("FAIL b: broken", 1, true) ~= nil and text:find("note: hello", 1, true) ~= nil)
		t.equal("one part was posted", #posted, 1)
		t.deepEqual("named by run and phase", { posted[1].part, posted[1].doc.phase, posted[1].doc.summary.total }, { "good", "good", 2 })
		local crashed = Core.run(rtFor("Server", phases), "crash", "R1")
		t.check(
			"a crash becomes a failed row",
			crashed:find("FAIL crash/error: phase raised:", 1, true) ~= nil and crashed:find("phase blew up", 1, true) ~= nil and #posted == 2
		)
		t.check(
			"a phase in the wrong datamodel is refused",
			Core.run(rtFor("Client", phases), "good", "R1"):find("runs in the Server datamodel, not Client", 1, true) ~= nil
		)
		t.equal("a refused phase posts nothing", #posted, 2)
		t.check("an unknown phase lists the names", Core.run(rtFor("Server", phases), "nope", "R1"):find("phases: crash, good, nopost", 1, true) ~= nil)
		Core.run(rtFor("Edit", phases), "nopost", "R1")
		t.equal("a phase with report = false posts nothing", #posted, 2)
		t.equal("run ids are sortable dates", Core.runId(0), "1970-01-01-000000")
	end)

	t.test("core: a long failure line is split, never cut off", function()
		-- A short text stays one line; line breaks inside it become spaces.
		t.deepEqual("a short line is one line", Core.splitLine("FAIL a: short", 40), { "FAIL a: short" })
		t.deepEqual("line breaks become spaces", Core.splitLine("one\ntwo\r\nthree", 40), { "one two three" })
		t.deepEqual("a line of exactly the width is one line", Core.splitLine(string.rep("x", 40), 40), { string.rep("x", 40) })
		-- A long detail: 40 words of 7 characters. Every word must come back, in order, and no line is over the width.
		local words = {}
		for i = 1, 40 do
			table.insert(words, ("word%03d"):format(i))
		end
		local text = "FAIL id: " .. table.concat(words, " ")
		local lines = Core.splitLine(text, 100)
		t.check("a 340 character line becomes several", #lines >= 4)
		local widest = 0
		for _, line in lines do
			widest = math.max(widest, #line)
		end
		t.check("no line is wider than the width", widest <= 100)
		t.check("continuation lines start with the marker", lines[2]:sub(1, 7) == "     | " and lines[1]:sub(1, 7) ~= "     | ")
		local joined = {}
		for i, line in lines do
			table.insert(joined, if i == 1 then line else line:sub(8))
		end
		t.equal("joining the lines gives back the whole text", table.concat(joined, " "), text)
		-- No space to break on: the line is cut at the width, still with every character kept.
		local solid = string.rep("y", 250)
		local pieces = Core.splitLine(solid, 100)
		local count = 0
		for i, line in pieces do
			count += #(if i == 1 then line else line:sub(8))
		end
		t.check("an unbroken run is kept whole", count == 250 and #pieces == 3)
		-- The default width is above the old 200 character cut and a 700 character detail loses nothing.
		local long = string.rep("abcdef ", 100)
		local all = 0
		for i, line in Core.splitLine(long) do
			all += #(if i == 1 then line else line:sub(8))
		end
		t.check("a 700 character detail keeps its text", all >= 695)
	end)

	t.test("core: a playtest answer carries its part when the receiver cannot be reached", function()
		local function rtFor(datamodel: string, postOk: boolean)
			return {
				datamodel = function()
					return datamodel
				end,
				time = function()
					return 1730000000
				end,
				clock = function()
					return 0
				end,
				wait = function() end,
				state = {},
				json = {
					encode = function(value)
						return '{"phase":"' .. tostring(value.phase) .. '","n":' .. tostring(#value.results) .. "}"
					end,
				},
				get = function()
					return ""
				end,
				adapterJson = function()
					return {}
				end,
				module = function()
					return Audit
				end,
				adapter = function()
					return {
						phases = {
							p = {
								datamodel = datamodel,
								run = function(ctx)
									ctx.check("a", true, "fine")
									ctx.check("b", false, string.rep("long detail ", 60))
								end,
							},
						},
					}
				end,
				post = function()
					return postOk, if postOk then "saved" else "Assistant HTTP permissions are not configured"
				end,
			}
		end
		local failed = Core.run(rtFor("Server", false), "p", "R9")
		t.check("a Server phase whose post failed ends with its PART line", failed:find("\nPART R9 p {", 1, true) ~= nil)
		t.check("the header says the report was not saved", failed:find("REPORT NOT SAVED", 1, true) ~= nil)
		t.check("the whole failure text is in the answer", select(2, failed:gsub("detail", "")) == 60)
		local saved = Core.run(rtFor("Server", true), "p", "R9")
		t.check("a Server phase that posted adds no PART line", saved:find("PART R9", 1, true) == nil)
		local client = Core.run(rtFor("Client", true), "p", "R9")
		t.check("a Client phase always carries its part (the relay's post can fail unseen)", client:find("\nPART R9 p {", 1, true) ~= nil)
		local edit = Core.run(rtFor("Edit", false), "p", "R9")
		t.check("an Edit phase adds none (it reaches the receiver itself)", edit:find("PART R9", 1, true) == nil)
		t.equal("the line builder", Core.partLine("R1", "world", "{}"), "PART R1 world {}")
	end)

	-- Mutation sanity at the logic level: each injected fault must fail its audit -----------------------------------------------------
	t.test("mutations: every injected fault is caught by its audit", function()
		-- A station loses its tag: the contract fails.
		local _, _, tagged, env = world()
		t.check("clean world passes the contract", Contract.audit("c", CONTRACT, env).ok)
		table.remove(tagged.Station)
		t.check("untagged station -> contract fails", not Contract.audit("c", CONTRACT, env).ok)
		-- A budget is exceeded.
		local ws, venue = world()
		local spec = { budgets = { { id = "p", path = "Venue", metric = "parts", max = 4 } } }
		t.check("within budget passes", Budgets.audit("b", ws, spec).ok)
		for i = 1, 3 do
			venue:add(node("Part", "Extra" .. i))
		end
		t.check("three extra parts -> budget fails", not Budgets.audit("b", ws, spec).ok)
		-- A seat is walled off.
		local blockedEnv = {
			vector = function(x, y, z)
				return { X = x, Y = y, Z = z }
			end,
			pathfinding = {
				CreatePath = function()
					return {
						ComputeAsync = function() end,
						Status = "Enum.PathStatus.NoPath",
						GetWaypoints = function()
							return {}
						end,
					}
				end,
			},
		}
		t.check(
			"a wall -> reachability fails",
			not Nav.audit("n", { X = 0, Y = 0, Z = 0 }, { { name = "Seat", pos = { X = 1, Y = 0, Z = 1 }, radius = 4 } }, {}, blockedEnv).ok
		)
		-- An unlisted console error.
		local allow = { { pattern = "known noise", plain = true, reason = "documented noise" } }
		t.check("known noise passes", Console.audit("c", { { message = "known noise", kind = "Error" } }, allow).ok)
		t.check(
			"a new error fails",
			not Console.audit("c", { { message = "known noise", kind = "Error" }, { message = "attempt to index nil", kind = "Error" } }, allow).ok
		)
	end)
end
