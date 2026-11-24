-- The Aura Tournament chip while an arcade game is open (shared/TournamentChipRules, client/Tournament, client/ArcadeShell; pack
-- arcade-polish-overlays, R-0033 and R-0024). The rules are pure and tested here; the restore chain (a game closing destroys the
-- shell, the shell's slot, and the banner comes back) is checked structurally in the sources, since Lune has no GUI; Studio checked
-- the live chain (docs/reviews/arcade-polish-overlays/audit-results.md). Also guards the IntendedOverlap marks: stat-vs-stat and
-- chip-vs-stat are never marked (arcadelayout.spec keeps those apart), and the chip has no round shape or outline.

local fs = require("@lune/fs")

return function(t)
	t.tag("ui", "tournament")
	local Rules = t.load("src/shared/TournamentChipRules.luau")

	-- Mode: the chip while a game's slot is live and has room; nothing when it has no room; the banner when the game is gone.
	t.equal("a game is open with room: the chip", Rules.mode(true, true, "signup", false, nil), "chip")
	t.equal("a game is open, already in: the chip", Rules.mode(true, true, "signup", true, nil), "chip")
	t.equal("a game is open during the bracket with a status line: the chip", Rules.mode(true, true, "running", true, "Round 2"), "chip")
	t.equal("a game is open, no room: nothing", Rules.mode(true, false, "signup", false, nil), "hidden")
	t.equal("a game is open, bracket on, nothing to say: nothing", Rules.mode(true, true, "running", false, nil), "hidden")
	t.equal("the game closed (slot gone) in sign-up: the banner is back", Rules.mode(false, true, "signup", false, nil), "banner")
	t.equal("the game closed in the bracket: the banner path is back", Rules.mode(false, false, "running", true, "Round 2"), "banner")
	t.equal("the game closed with a dead slot that was hidden: the banner path is back", Rules.mode(false, false, "results", true, "Champion"), "banner")
	-- A whole life: sign-up opens, a game opens, the game closes, another opens, it closes.
	local live = { true, false, true, false }
	local seen = {}
	for _, isLive in live do
		table.insert(seen, Rules.mode(isLive, true, "signup", false, nil))
	end
	t.equal("open, close, open, close gives chip, banner, chip, banner", table.concat(seen, ","), "chip,banner,chip,banner")

	-- The line is short.
	t.equal("sign-up line", Rules.line("signup", false, "24:50", nil), "Aura 24:50")
	t.equal("joined line", Rules.line("signup", true, "24:50", nil), "In! 24:50")
	t.equal("status line", Rules.line("running", true, "0:10", "Round 2"), "Round 2")
	t.equal("default line", Rules.line("running", true, "0:10", nil), "Aura Tournament")
	t.check("the sign-up line fits the narrowest slot (90 px at 16 px text is about 11 characters)", #Rules.line("signup", true, "24:50", nil) <= 11)

	-- The restore chain, in the sources.
	local function between(source: string, from: string, to: string?): string
		local a = string.find(source, from, 1, true)
		assert(a, "anchor missing: " .. from)
		local b = if to then string.find(source, to, a + #from, true) else #source
		return string.sub(source, a, b or #source)
	end
	local shell = fs.readFile("src/client/ArcadeShell.luau")
	local tournament = fs.readFile("src/client/Tournament.luau")
	local main = fs.readFile("src/client/Main.client.luau")
	local slotBlock = between(shell, 'Name = "TournamentChipSlot"', "})")
	t.check("the slot is a child of the shell's panel (it goes with the panel)", string.find(slotBlock, "Parent = panel", 1, true) ~= nil)
	t.check(
		"destroying the shell destroys the panel",
		string.find(between(shell, "function ArcadeShell:destroy()", "\nend"), "self.panel:Destroy()", 1, true) ~= nil
	)
	local adopt = between(tournament, "local function adopt(slot: Instance)", "gameGui.DescendantAdded")
	t.check("the banner watches the slot's Destroying", string.find(adopt, "slot.Destroying:Once", 1, true) ~= nil)
	t.check("the slot going clears it and re-renders", string.find(adopt, "chipSlot = nil", 1, true) ~= nil and string.find(adopt, "render()", 1, true) ~= nil)
	t.check("a new slot re-renders", string.find(between(adopt, "chipSlot = slot"), "render()", 1, true) ~= nil)
	-- every way out of a game goes through closeGame (destroys the shell): a new match, the result, a character reset
	t.check(
		"a new match closes the old game",
		string.find(between(main, 'Net.event("MatchStart").OnClientEvent', "GameShell.new"), "closeGame()", 1, true) ~= nil
	)
	t.check(
		"the result closes the game",
		string.find(between(main, 'Net.event("MatchResult").OnClientEvent', "resultsToken += 1"), "closeGame()", 1, true) ~= nil
	)
	t.check(
		"a character reset closes the game",
		string.find(between(main, "player.CharacterAdded:Connect", "watchSeat(character)"), "closeGame()", 1, true) ~= nil
	)
	t.check("closeGame destroys the shell", string.find(between(main, "local function closeGame()", "\nend"), "current.shell:destroy()", 1, true) ~= nil)

	-- The chip is a pixel plate: no round shape and no outline; one mark, on the chip only.
	local chipCode = between(tournament, "local function pixelPlate(parent: Frame)", "\nend")
	t.check(
		"the chip's plate draws no UICorner and no UIStroke",
		string.find(chipCode, "UICorner", 1, true) == nil and string.find(chipCode, "UIStroke", 1, true) == nil
	)
	local chipBlock = between(tournament, 'if mode == "chip" and slot then', "stepAside()")
	t.check(
		"the chip block uses no UI.corner and no UI.stroke",
		string.find(chipBlock, "UI.corner", 1, true) == nil and string.find(chipBlock, "UI.stroke", 1, true) == nil
	)
	local _, tournamentMarks = string.gsub(tournament, 'SetAttribute%("IntendedOverlap"', "")
	t.equal("Tournament marks only the chip", tournamentMarks, 1)

	-- The board games' shell (TableShell) reserves the same slot, by name, as a child of its panel (the layout's chip rect: tablelayout.spec).
	local boardShell = fs.readFile("src/client/TableShell.luau")
	local boardSlot = between(boardShell, 'Name = "TournamentChipSlot"', "Parent = panel,")
	t.check(
		"the board shell's slot is a child of its panel and sized by the layout",
		string.find(boardSlot, "Size = UDim2.fromOffset(if chip then chip.w else 0, if chip then chip.h else 0),", 1, true) ~= nil
			and string.find(boardSlot, "Visible = chip ~= nil,", 1, true) ~= nil
	)
	t.check(
		"the board slot is as wide as the narrowest chip",
		t.load("src/shared/GameLayout.luau").C.Chip.w >= t.load("src/shared/Config.luau").ArcadeHud.ChipMinW
	)

	-- The shell's marks: ten sites, named. None sits on a stat, the Leave key or a pad keycap face, so stat-vs-stat, stat-vs-pad,
	-- Leave-vs-stat and chip-vs-stat stay audited; the one stat mark (Racers' progress) is scoped to its own subtree.
	local _, shellMarks = string.gsub(shell, 'SetAttribute%("IntendedOverlap"', "")
	t.equal("ArcadeShell has ten IntendedOverlap marks (stage, frame, stripe, backdrop, strip, field x2, progress, pad icon, intro)", shellMarks, 10)
	t.check("no mark on a stat frame except the scoped progress one", select(2, string.gsub(shell, "stat%.frame:SetAttribute", "")) == 0)
	t.check("the progress mark is scoped inside", string.find(shell, 'progress.frame:SetAttribute("IntendedScope", "inside")', 1, true) ~= nil)
	t.check(
		"no mark on the Leave face or a pad face",
		string.find(shell, 'cap.face:SetAttribute("IntendedOverlap"', 1, true) == nil
			and string.find(shell, '.face:SetAttribute("IntendedOverlap"', 1, true) == nil
	)

	-- Card ed225d: the banner steps aside while the results card is open (it drew over the card, and 2 px over its Close at 401x778).
	t.equal("nothing up: the banner shows", Rules.steppedAside(false, false), false)
	t.equal("a challenge card up: the banner steps aside", Rules.steppedAside(true, false), true)
	t.equal("the results card up: the banner steps aside", Rules.steppedAside(false, true), true)
	t.equal("both up: the banner steps aside", Rules.steppedAside(true, true), true)
	-- The clash overlay (MogHud) has its own Leave and the round pill at the top centre: the banner steps aside there too.
	t.equal("the clash overlay up: the banner steps aside", Rules.steppedAside(false, false, true), true)
	t.equal("the clash overlay gone: the banner shows", Rules.steppedAside(false, false, false), false)
	do
		local results = fs.readFile("src/client/Results.luau"):gsub("\r\n", "\n")
		local source = fs.readFile("src/client/Tournament.luau"):gsub("\r\n", "\n")
		t.check(
			"Tournament reads the rule with the results card's state",
			source:find("TournamentChipRules.steppedAside(", 1, true) ~= nil and source:find("Results.isOpen()", 1, true) ~= nil
		)
		t.check("Tournament reads the clash overlay's presence", source:find('FindFirstChild("MogHud")', 1, true) ~= nil)
		t.check(
			"Tournament follows the clash overlay's opening and closing at once",
			source:find("playerGui.ChildAdded:Connect", 1, true) ~= nil and source:find("playerGui.ChildRemoved:Connect", 1, true) ~= nil
		)
		t.check("Tournament follows the card's opening and closing at once", source:find("Results.changed:Connect(stepAside)", 1, true) ~= nil)
		t.check("Results counts its open cards", results:find("openCards += 1", 1, true) ~= nil and results:find("openCards -= 1", 1, true) ~= nil)
		t.check("Results tells when a card opens and closes", select(2, results:gsub("changedEvent:Fire%(", "")) == 2)
		t.check("Results.isOpen says whether a card is up", results:find("function Results.isOpen(): boolean\n\treturn openCards > 0\nend", 1, true) ~= nil)
		-- the count goes down when the panel is destroyed, however the card is removed
		t.check("the count goes down when the panel is destroyed", results:find("panel.Destroying:Once(function()\n\t\topenCards -= 1", 1, true) ~= nil)
	end
end
