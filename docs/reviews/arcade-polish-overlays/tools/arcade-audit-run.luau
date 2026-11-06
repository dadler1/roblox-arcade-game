-- Client helper (installed as ReplicatedStorage.UIAudit.Run by the Server install). Mounts an arcade game on the real `Game` gui
-- with a made-up start, audits the banner open and closed, and tears it down.
local RS = game.ReplicatedStorage
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local player = game.Players.LocalPlayer
local pg = player.PlayerGui
local Overlap = require(RS.UIAudit.overlap:Clone())
local UICheck = require(RS.UIAudit.uicheck:Clone())
local tokens = HttpService:JSONDecode(RS.UIAudit.tokens.Value)
local Client = player.PlayerScripts:WaitForChild("Client")
local Config = require(RS.Shared.Config)

local M = {}
local current = nil

function M.close()
	if current then
		pcall(function()
			current.ctrl.destroy()
		end)
		pcall(function()
			current.shell:destroy()
		end)
		current = nil
	end
end

function M.mount(gameType)
	M.close()
	local GameShell = require(Client.GameShell)
	local mod = require(Client.Games[gameType])
	local start = {
		gameType = gameType,
		gameName = Config.GameNames[gameType],
		matchId = "audit",
		you = 1,
		names = { "Ana", "Bo" },
		seed = 7,
	}
	local shell = GameShell.new(pg.Game, start, function() end)
	local ctrl = mod.mount(shell, {
		you = 1,
		names = start.names,
		seed = 7,
		send = function() end,
		sendArcade = function() end,
	})
	current = { shell = shell, ctrl = ctrl }
end

-- the real flow hides the venue HUD while a game is up (setHudVisible(false)): do the same, so the audit sees only the game and the banner
function M.quiet()
	for _, g in pg:GetChildren() do
		if g:IsA("ScreenGui") and g.Name ~= "Game" and g.Name ~= "Tournament" then
			g.Enabled = false
		end
	end
end

local function rectOf(inst)
	if not inst then
		return nil
	end
	local p, s = inst.AbsolutePosition, inst.AbsoluteSize
	return { x = p.X, y = p.Y, w = s.X, h = s.Y }
end

local function hit(a, b)
	return a and b and a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
end

-- One audit. what = "all" (every enabled gui) or "game" (the Game gui only).
function M.audit(label, what)
	local vp = workspace.CurrentCamera.ViewportSize
	local root = if what == "game" then pg.Game else pg
	local _, findings, rects = Overlap.audit(root, label, { w = vp.X, h = vp.Y }, GuiService:GetGuiInset())
	local out = {
		("== %s [%s] %dx%d: overlaps=%d clipped=%d offscreen=%d overflow=%d intended=%d checked=%d"):format(
			label, what, vp.X, vp.Y, #findings.overlaps, #findings.clipped, #findings.offscreen, #findings.overflow, #findings.intended, findings.checked
		),
	}
	for i, o in findings.overlaps do
		if i <= 6 then
			table.insert(out, ("  OVERLAP '%s' x '%s' %d px2 (%.0f%%/%.0f%%)"):format(o.a, o.b, o.area, o.pctA, o.pctB))
		end
	end
	for i, c in findings.clipped do
		if i <= 3 then
			table.insert(out, ("  CLIPPED '%s' %.0f%%"):format(c.name, c.visiblePct))
		end
	end
	for i, c in findings.offscreen do
		if i <= 3 then
			table.insert(out, ("  OFFSCREEN '%s' %d"):format(c.name, c.outsidePx))
		end
	end
	for _, l in UICheck.format(label, UICheck.check(rects, tokens)) do
		if l:find("MAJOR") then
			table.insert(out, l)
		end
	end
	-- the Leave hit on the glass and the tournament chip against the game's own rectangles
	local game_ = pg.Game
	local leave = game_:FindFirstChild("LeaveHit", true)
	if leave then
		table.insert(out, ("  LeaveHit %dx%d"):format(leave.AbsoluteSize.X, leave.AbsoluteSize.Y))
	end
	local tg = pg:FindFirstChild("Tournament")
	local chip = tg and tg.Enabled and tg:FindFirstChild("TournamentChip")
	local banner = tg and tg.Enabled and tg:FindFirstChild("TournamentBanner")
	local shown = chip or banner
	if shown then
		local cr = rectOf(shown)
		local bad = {}
		local scenery = { GamePanel = true, Stage = true, Backdrop = true, ArcadeStage = true, StationFrame = true, StationStripe = true, TournamentChipSlot = true }
		local strips = { TopBar = true, TopTabL = true, TopTabR = true, BottomBar = true, BottomTabL = true, BottomTabR = true }
		for _, inst in game_:GetDescendants() do
			if inst:IsA("GuiObject") and inst.Visible and not scenery[inst.Name] and not strips[inst:GetAttribute("LayoutRegion") or ""] and not inst:FindFirstAncestor("ArcadeStage") then
				local paints = inst.BackgroundTransparency < 0.95 or ((inst:IsA("ImageLabel") or inst:IsA("ImageButton")) and inst.Image ~= "" and inst.ImageTransparency < 0.95) or ((inst:IsA("TextLabel")) and inst.Text ~= "")
				if paints and hit(cr, rectOf(inst)) then
					table.insert(bad, (inst:GetFullName():gsub("^Players%.[^.]+%.PlayerGui%.Game%.Stage%.GamePanel%.", "")))
				end
			end
		end
		table.insert(out, ("  %s at %d,%d %dx%d over: %s"):format(shown.Name, cr.x, cr.y, cr.w, cr.h, if #bad == 0 then "nothing" else table.concat(bad, ", ")))
	else
		table.insert(out, "  no banner or chip on screen")
	end
	return table.concat(out, "\n")
end

-- audit with the banner open, then closed (the Tournament gui off), then open again
function M.both(label)
	local tg = pg:FindFirstChild("Tournament")
	local a = M.audit(label .. " banner-open", "all")
	tg.Enabled = false
	local b = M.audit(label .. " banner-closed", "all")
	tg.Enabled = true
	return a .. "\n" .. b
end

return M
