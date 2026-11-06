-- Verifier helper (arcade-refresh): runs the REAL server module of a two-player arcade game for the real player and a
-- stand-in partner, because Studio gives one player. Fires the real MatchStart/MatchState/ArcadeFrame/MatchResult
-- remotes at the real client, so the client screens are the real ones; the station, seat and payout layer is skipped.
-- Installed as ServerStorage.Harness by verify-install.luau; use require(Harness:Clone()) once and keep it in _G.H.
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")
local Remotes = game.ReplicatedStorage.Remotes
local Config = require(game.ReplicatedStorage.Shared.Config)
local H = {}
local active
function H.stop()
	if active then
		for _, c in active.conns do
			c:Disconnect()
		end
		pcall(function()
			active.match:destroy()
		end)
		active = nil
	end
	local me = game.Players:GetPlayers()[1]
	if me then
		me:SetAttribute("InGame", false)
	end
end
function H.finish()
	if active then
		active.match:leave(2)
	end
end
function H.start(gameType, partner)
	H.stop()
	local me = game.Players:GetPlayers()[1]
	local fake = { Name = "PixelPete", DisplayName = "Pixel Pete", UserId = 1, Parent = game.Players }
	local matchId = HttpService:GenerateGUID(false)
	local seed = Random.new():NextInteger(1, 2147483646)
	local ctx = {
		players = { me, fake },
		matchId = matchId,
		seed = seed,
		send = function(index, data)
			if index == nil or index == 1 then
				Remotes.MatchState:FireClient(me, matchId, data)
			end
		end,
		frame = function(data)
			Remotes.ArcadeFrame:FireClient(me, matchId, data)
		end,
		publish = function() end,
		finish = function(result)
			H.result = result
			local title, detail = "Game over", ""
			if result.winner == 1 then
				title, detail = "You win!", "You beat Pixel Pete."
			elseif result.winner == 2 then
				title, detail = "You lose", "Pixel Pete wins."
			end
			if result.levelsCleared then
				detail = "Levels cleared: " .. tostring(result.levelsCleared)
			end
			Remotes.MatchResult:FireClient(me, { title = title, detail = detail, tickets = 0, game = Config.GameNames[gameType] })
			me:SetAttribute("InGame", false)
		end,
	}
	me:SetAttribute("InGame", true)
	Remotes.MatchStart:FireClient(
		me,
		{
			matchId = matchId,
			gameType = gameType,
			gameName = Config.GameNames[gameType],
			you = 1,
			names = { me.DisplayName, "Pixel Pete" },
			userIds = { me.UserId, 1 },
			seed = seed,
		}
	)
	local match = require(game.ServerScriptService.Server.Games[gameType]).new(ctx)
	active = { match = match, conns = {} }
	table.insert(
		active.conns,
		Remotes.ArcadeInput.OnServerEvent:Connect(function(p, mid, payload)
			if mid == matchId and type(payload) == "table" then
				match:arcadeInput(1, payload)
			end
		end)
	)
	table.insert(
		active.conns,
		Remotes.MatchInput.OnServerEvent:Connect(function(p, mid, payload)
			if mid == matchId and type(payload) == "table" then
				match:input(1, payload)
			end
		end)
	)
	match:start()
	if partner then
		local t0 = os.clock()
		table.insert(
			active.conns,
			RunService.Heartbeat:Connect(function()
				partner(match, os.clock() - t0)
			end)
		)
	end
	return matchId
end
return H
