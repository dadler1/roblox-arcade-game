-- The client collector of live telemetry P2 (src/client/TelemetryCollector.luau) holds the card's client rules, read from its source because it
-- runs only in the engine: an unsampled client sends and counts nothing, it fires at most one device report and one perf report a window,
-- and the cost is one Heartbeat handler and one memory read a window. (Card live-telemetry, acceptance "an unsampled client never fires".)

return function(t)
	local fs = require("@lune/fs")
	local source = fs.readFile("src/client/TelemetryCollector.luau")
	local code = {}
	for line in source:gmatch("[^\n]+") do
		if not line:match("^%s*%-%-") then
			table.insert(code, line)
		end
	end
	local text = table.concat(code, "\n")
	local function count(pattern: string): number
		local _, n = text:gsub(pattern, "")
		return n
	end

	-- The gates run before anything is connected or sent
	local gate = text:find("if started or not Config.Telemetry.Enabled or not Config.Telemetry.ClientReports then", 1, true)
	local level = text:find('player:GetAttribute("Telemetry")', 1, true)
	local firstFire = text:find(":FireServer(", 1, true)
	local firstHeartbeat = text:find("Heartbeat:Connect", 1, true)
	t.check("the flags gate the collector", gate ~= nil)
	t.check("the sample level is read after the flags", gate ~= nil and level ~= nil and gate < level)
	t.check("an unsampled level returns before any send", text:find("if level ~= 1 and level ~= 2 then\n\t\t\treturn\n\t\tend", 1, true) ~= nil)
	t.check("nothing is sent before the gates", firstFire ~= nil and level ~= nil and level < firstFire)
	t.check("nothing is connected before the gates", firstHeartbeat ~= nil and level ~= nil and level < firstHeartbeat)
	t.check("it starts once", text:find("started = true", 1, true) ~= nil and text:find("if started or", 1, true) ~= nil)

	-- Two sends only: the device report and the perf report
	t.equal("two FireServer calls (device report, perf report)", count(":FireServer%("), 2)
	t.check("the device report waits for a real screen size", text:find("TelemetryRules.viewportReady(screenSize())", 1, true) ~= nil)
	t.check("level 1 stops after the device report", text:find("if level < 2 then\n\t\t\treturn\n\t\tend", 1, true) ~= nil)

	-- The perf report: once a window, one Heartbeat handler, one memory read
	t.equal("one Heartbeat handler", count("Heartbeat:Connect"), 1)
	t.check("the perf loop waits SampleSeconds", text:find("task.wait(Config.Telemetry.SampleSeconds)", 1, true) ~= nil)
	t.equal("one memory read", count("GetTotalMemoryUsageMb"), 1)
	t.check(
		"the memory read is inside the window loop",
		(text:find("GetTotalMemoryUsageMb", 1, true) or 0) > (text:find("task.wait(Config.Telemetry.SampleSeconds)", 1, true) or math.huge)
	)

	-- No identity in a report
	t.check(
		"the collector reads no UserId and no name",
		text:find("UserId", 1, true) == nil and text:find("%.Name") == nil and text:find("DisplayName", 1, true) == nil
	)
	t.check("the client sends the one telemetry remote", count('Net.event%("TelemetryReport"%)') == 1)
end
