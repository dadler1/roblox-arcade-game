--!nonstrict
-- Player reports Daniel can read after the fact (gate G21). Each report is added to a DataStore of its own (never the
-- player save), one key per UTC day ("2026-12-01"). One write runs at a time; a failed write keeps its rows and tries
-- again. How to read it: docs/launch-checklist.md, G21.

local DataStoreService = game:GetService("DataStoreService")
local Config = require(game.ReplicatedStorage.Shared.Config)
local DataService = require(script.Parent.DataService)

local settings = Config.Mog.ReportLog
local ReportLog = {}
local queue = {}
local writing = false

local function write()
	while queue[1] do
		local day = os.date("!%Y-%m-%d", queue[1].at)
		local count = #queue
		local ok, err = pcall(function()
			DataStoreService:GetDataStore(DataService.storeName(settings.Store)):UpdateAsync(day, function(old)
				local rows = old or {}
				for i = 1, count do
					table.insert(rows, queue[i])
				end
				while #rows > settings.MaxPerDay do
					table.remove(rows, 1)
				end
				return rows
			end)
		end)
		if ok then
			table.move(queue, count + 1, #queue + count, 1) -- drop the rows just written, keep any that arrived meanwhile
		else
			warn("[ReportLog] could not save reports:", err)
		end
		task.wait(if ok then settings.WriteGapSeconds else settings.RetrySeconds)
	end
	writing = false
end

function ReportLog.add(row: { [string]: any })
	table.insert(queue, row)
	if #queue > settings.MaxPerDay then
		table.remove(queue, 1)
	end
	if not writing then
		writing = true
		task.spawn(write)
	end
end

game:BindToClose(function()
	local deadline = os.clock() + settings.ShutdownSeconds
	while queue[1] and os.clock() < deadline do
		task.wait(0.1)
	end
end)

return ReportLog
