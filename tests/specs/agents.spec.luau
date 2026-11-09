-- The agent files in .claude/agents: every agent reads the shared trends brief
-- (docs/trends.md), the market researcher is set up to write it, and the brief
-- carries a review date. A past review date only warns, so time passing never
-- blocks a commit.

local datetime = require("@lune/datetime")
local fs = require("@lune/fs")

local AGENT_DIR = ".claude/agents"
local RESEARCHER = "market-researcher.md"
local TRENDS = "docs/trends.md"
local LESSONS = "docs/quality-lessons.md"

return function(t)
	t.check("the quality lessons file exists", fs.isFile(LESSONS))
	do
		local lessons = fs.readFile(LESSONS)
		t.check("the quality lessons file says how to add a lesson", lessons:find("How to add one", 1, true) ~= nil)
		local rows = 0
		for line in string.gmatch(lessons, "[^\r\n]+") do
			if line:match("^| 20%d%d%-%d%d%-%d%d |") then
				rows += 1
			end
		end
		t.check("the quality lessons file has dated lessons (" .. rows .. ")", rows >= 8)
	end

	for _, name in fs.readDir(AGENT_DIR) do
		-- mockjudge.md is the lean judge of judge v2 (docs/product/judge-v2.md): it reads only the two images it is handed, on purpose, so it
		-- carries no project context and is exempt from the shared-brief rules.
		if name:match("%.md$") and name ~= "mockjudge.md" then
			local source = fs.readFile(AGENT_DIR .. "/" .. name)
			if name ~= RESEARCHER then
				t.check(name .. " reads docs/trends.md", source:find(TRENDS, 1, true) ~= nil)
				t.check(name .. " checks the review date", source:find("Review again by", 1, true) ~= nil)
			end
			-- Daniel's feedback lives in one file every agent must read (see the file's own rules).
			t.check(name .. " reads docs/quality-lessons.md", source:find(LESSONS, 1, true) ~= nil)
		end
	end

	do
		t.check("the market researcher exists", fs.isFile(AGENT_DIR .. "/" .. RESEARCHER))
		local source = fs.readFile(AGENT_DIR .. "/" .. RESEARCHER)
		local frontmatter = source:match("^%-%-%-\r?\n(.-)\r?\n%-%-%-") or ""
		for _, key in { "name", "description", "tools", "model", "effort" } do
			t.check("market researcher has " .. key, frontmatter:find("\n?" .. key .. ":") ~= nil)
		end
		local tools = frontmatter:match("tools:([^\r\n]*)") or ""
		t.check("market researcher can search the web", tools:find("WebSearch", 1, true) ~= nil)
		t.check("market researcher cannot edit code", tools:find("Edit", 1, true) == nil and tools:find("Bash", 1, true) == nil)
		t.check("market researcher writes docs/trends.md", source:find(TRENDS, 1, true) ~= nil)
	end

	-- The UI designer owns the UI brief: it exists, can write the mockups, and the
	-- agents around it point at it.
	do
		t.check("the ui designer exists", fs.isFile(AGENT_DIR .. "/ui-designer.md"))
		local designer = fs.readFile(AGENT_DIR .. "/ui-designer.md")
		t.check("the ui designer writes docs/ui", designer:find("docs/ui/", 1, true) ~= nil)
		local designerTools = designer:match("tools:([^\r\n]*)") or ""
		t.check("the ui designer cannot edit code", designerTools:find("Edit", 1, true) == nil and designerTools:find("Bash", 1, true) == nil)
		t.check("the ui designer doesn't use Studio", designerTools:find("Roblox_Studio", 1, true) == nil)
		t.check("game-designer hands the UI brief over", fs.readFile(AGENT_DIR .. "/game-designer.md"):find("ui-designer", 1, true) ~= nil)
		t.check("ui-reviewer checks the build against the brief", fs.readFile(AGENT_DIR .. "/ui-reviewer.md"):find("ui-designer", 1, true) ~= nil)
	end

	-- Only the card pipeline may start other agents, and never the ones that use
	-- Studio (one Studio user at a time).
	do
		t.check("the card pipeline exists", fs.isFile(AGENT_DIR .. "/card-pipeline.md"))
		for _, name in fs.readDir(AGENT_DIR) do
			if name:match("%.md$") then
				local source = fs.readFile(AGENT_DIR .. "/" .. name)
				local frontmatter = source:match("^%-%-%-\r?\n(.-)\r?\n%-%-%-") or ""
				local tools = frontmatter:match("tools:([^\r\n]*)") or ""
				local spawns = tools:match("%f[%w]Agent%f[%W]") ~= nil
				t.equal(name .. " spawns agents only if it is the card pipeline", spawns, name == "card-pipeline.md")
			end
		end
		local pipeline = fs.readFile(AGENT_DIR .. "/card-pipeline.md")
		for _, agent in { "game-designer", "ui-designer", "economy-analyst" } do
			t.check("the card pipeline runs " .. agent, pipeline:find(agent, 1, true) ~= nil)
		end
		t.check("the card pipeline writes docs/cards", pipeline:find("docs/cards/", 1, true) ~= nil)
		local pipelineTools = pipeline:match("tools:([^\r\n]*)") or ""
		t.check(
			"the card pipeline has no Studio, Bash or Edit",
			not (pipelineTools:find("Roblox_Studio", 1, true) or pipelineTools:find("Bash", 1, true) or pipelineTools:find("Edit", 1, true))
		)
		t.check("the card pipeline never delegates to the Studio agents", pipeline:find("Never delegate to `playtester`", 1, true) ~= nil)
	end

	-- The UI agents hold the line on text load and immersion (Daniel, 2026-11-01: the UI was too
	-- text-heavy and flat): the designer scores both and budgets words, the reviewer counts words and
	-- looks at screenshots, the style guide states the limits.
	do
		local designer = fs.readFile(AGENT_DIR .. "/ui-designer.md")
		for _, needle in { "Immersion", "Text load", "Text budget", "must score 4 or more", "Anti-patterns" } do
			t.check("the ui designer requires " .. needle, designer:find(needle, 1, true) ~= nil)
		end
		local uiReviewer = fs.readFile(AGENT_DIR .. "/ui-reviewer.md")
		for _, needle in { "Text census", "Immersion", "screenshot" } do
			t.check("the ui reviewer checks " .. needle, uiReviewer:find(needle, 1, true) ~= nil)
		end
		local style = fs.readFile(".claude/skills/hangout-ui-style/SKILL.md")
		t.check("the style guide has a text budget", style:find("Text budget and immersion", 1, true) ~= nil)
		t.check("game-designer leaves the copy to the ui designer", fs.readFile(AGENT_DIR .. "/game-designer.md"):find("never copy", 1, true) ~= nil)
	end

	-- Daniel, 2026-11-02: UI elements overlapped on the click-through screens. The designer plans a layout
	-- map with declared layers, the reviewer audits every state on three devices and fails any overlap, and
	-- the usability and consistency rubric lives once in the style guide and is named by both agents.
	do
		local designer = fs.readFile(AGENT_DIR .. "/ui-designer.md")
		local uiReviewer = fs.readFile(AGENT_DIR .. "/ui-reviewer.md")
		local style = fs.readFile(".claude/skills/hangout-ui-style/SKILL.md")
		for _, needle in { "**Layout map**", "intended overlaps", "no-overlap check", "IntendedOverlap", "UIListLayout", "long text" } do
			t.check("the ui designer's brief has " .. needle, designer:find(needle, 1, true) ~= nil)
		end
		for _, needle in
			{ "overlap audit", "overlap-audit.luau", "all three devices", "Blocker, not a Minor", "regression pass", "Screens not opened", "UI.luau" }
		do
			t.check("the ui reviewer requires " .. needle, uiReviewer:find(needle, 1, true) ~= nil)
		end
		for _, needle in { "## No overlap", "IntendedOverlap", "layout by construction", "Tests required", "safe area", "Long text" } do
			t.check("the style guide's no-overlap section has " .. needle, style:lower():find(needle:lower(), 1, true) ~= nil)
		end
		local RUBRIC = "Usability and consistency rubric"
		t.check("the style guide holds the rubric", style:find("## " .. RUBRIC, 1, true) ~= nil)
		t.check("the ui designer answers the rubric", designer:find(RUBRIC, 1, true) ~= nil)
		t.check("the ui reviewer scores the rubric", uiReviewer:find(RUBRIC, 1, true) ~= nil)
		for _, line in { "U1", "U12", "S1", "S3", "S8" } do
			t.check("the rubric has line " .. line, style:find("| " .. line .. " |", 1, true) ~= nil)
		end
		t.check("the ui designer names a reference screen", designer:find("reference screen", 1, true) ~= nil)
		t.check("the ui reviewer compares with reference screens", uiReviewer:find("reference screens", 1, true) ~= nil)
		local lessons = fs.readFile(LESSONS)
		t.check("the lessons file has the overlap lesson", lessons:find("overlapping each other", 1, true) ~= nil)
		t.check("the testing doc has the layout spec rule", fs.readFile("docs/testing.md"):find("Each screen has a layout spec", 1, true) ~= nil)
		t.check("the testing doc has the L4 device matrix", fs.readFile("docs/testing.md"):find("overlap-audit.luau", 1, true) ~= nil)
	end

	-- The review loop: the code reviewer reads the card pack, rates by shared
	-- severities, writes its report and can re-review; the card pack carries the
	-- lane, risk and status; the other reviewers report to docs/reviews.
	do
		local reviewer = fs.readFile(AGENT_DIR .. "/code-reviewer.md")
		local reviewerTools = reviewer:match("tools:([^\r\n]*)") or ""
		t.check("the code reviewer can write its report", reviewerTools:find("Write", 1, true) ~= nil)
		t.check("the code reviewer cannot edit code", reviewerTools:find("Edit", 1, true) == nil)
		for _, needle in { "Re-review", "Blocker", "Major", "Minor", "docs/cards/", "docs/reviews/", "Risk" } do
			t.check("the code reviewer mentions " .. needle, reviewer:find(needle, 1, true) ~= nil)
		end
		local pipeline = fs.readFile(AGENT_DIR .. "/card-pipeline.md")
		for _, needle in { "Lane:", "Risk:", "## Status", "## Acceptance criteria" } do
			t.check("the card pack has " .. needle, pipeline:find(needle, 1, true) ~= nil)
		end
		for _, name in { "ui-reviewer.md", "playtester.md", "economy-analyst.md" } do
			t.check(name .. " reports to docs/reviews", fs.readFile(AGENT_DIR .. "/" .. name):find("docs/reviews/", 1, true) ~= nil)
		end
	end

	-- The test plan (docs/testing.md, tools/rbxtest/templates/test-plan.md) runs through the card:
	-- the designer fills the criteria, the pipeline adds the layers its Lane and Risk need, the
	-- playtester and UI reviewer record results against its rows, the code reviewer checks it.
	do
		t.check("docs/testing.md exists", fs.isFile("docs/testing.md"))
		t.check("the test-plan template exists", fs.isFile("tools/rbxtest/templates/test-plan.md"))
		t.check("the report template exists", fs.isFile("tools/rbxtest/templates/report.md"))
		local template = fs.readFile("tools/rbxtest/templates/test-plan.md")
		for _, column in { "Acceptance criterion", "Layer", "Test id or command", "Evidence path", "Status" } do
			t.check("the test-plan template has the column " .. column, template:find(column, 1, true) ~= nil)
		end
		local expected = {
			["game-designer.md"] = { "Test plan", "test-plan.md" },
			["card-pipeline.md"] = { "## Test plan", "test-plan.md", "Lane and Risk", "L1", "L2", "L3", "L4" },
			["playtester.md"] = { "## Test plan", "L3", "L4" },
			["code-reviewer.md"] = { "## Test plan", "docs/testing.md" },
			["ui-reviewer.md"] = { "## Test plan", "L4", "Device matrix" },
		}
		for name, needles in expected do
			local source = fs.readFile(AGENT_DIR .. "/" .. name)
			for _, needle in needles do
				t.check(name .. " mentions " .. needle, source:find(needle, 1, true) ~= nil)
			end
		end
		local testing = fs.readFile("docs/testing.md")
		for _, layer in { "L0", "L1", "L2", "L3", "L4", "L5", "L6" } do
			t.check("docs/testing.md covers " .. layer, testing:find("| " .. layer .. " ", 1, true) ~= nil)
		end
		t.check("CLAUDE.md points at docs/testing.md", fs.readFile("CLAUDE.md"):find("docs/testing.md", 1, true) ~= nil)
	end

	do
		t.check("the trends brief exists", fs.isFile(TRENDS))
		local source = fs.readFile(TRENDS)
		local reviewBy = source:match("Review again by:%s*(%d%d%d%d%-%d%d%-%d%d)")
		t.check("the trends brief has a review date", reviewBy ~= nil)
		t.check("the trends brief has a last-run date", source:match("Last run:%s*%d%d%d%d%-%d%d%-%d%d") ~= nil)
		for _, heading in { "## Guidance per agent", "## Rejected trends", "## Sources" } do
			t.check("the trends brief has " .. heading, source:find(heading, 1, true) ~= nil)
		end
		if reviewBy then
			local ok, due = pcall(datetime.fromIsoDate, reviewBy .. "T00:00:00Z")
			t.check("the review date is a real date", ok)
			if ok and datetime.now().unixTimestamp > due.unixTimestamp then
				print("    WARN docs/trends.md is past its review date (" .. reviewBy .. "): run market-researcher")
			end
		end
	end
end
