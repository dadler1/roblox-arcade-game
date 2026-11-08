--!nonstrict
-- The stage the game screens are drawn on (card games-ui-overhaul): GameLayout is drawn for three sizes
-- (Config.GameShell.Design: phone sideways, phone upright, tablet), so a screen of any other size gets the nearest design's
-- layout on a stage of that size, scaled to fit and centred, and rescaled when the screen turns or resizes. On a phone an Ink
-- backdrop fills what the stage leaves. Used by the game shell, the results card and the waiting panel. An arcade screen passes its
-- own `design` (ArcadeLayout.designFor): the design is then as tall as the screen is, so the stage fills it.

local Config = require(game.ReplicatedStorage.Shared.Config)
local GameLayout = require(game.ReplicatedStorage.Shared.GameLayout)
local UI = require(script.Parent.UI)

local GameStage = {}

-- `parent` is a ScreenGui (its AbsoluteSize is the safe area). opts.backdrop: an Ink frame behind the stage on a phone (default
-- false). Returns { stage, safe (the design size the layout is computed for), mode, destroy }.
function GameStage.make(parent: GuiBase2d, opts: { backdrop: boolean?, design: { w: number, h: number }? }?)
	local mode = GameLayout.mode({ w = parent.AbsoluteSize.X, h = parent.AbsoluteSize.Y })
	local design = if opts and opts.design then Vector2.new(opts.design.w, opts.design.h) else Config.GameShell.Design[mode]
	local backdrop = nil
	if opts and opts.backdrop and mode ~= "wide" then
		backdrop = UI.make(
			"Frame",
			{ Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = UI.Colors.Ink, BorderSizePixel = 0, Active = true, Parent = parent }
		)
		backdrop:SetAttribute("IntendedOverlap", GameLayout.Reasons.backdrop)
	end
	local stage = UI.make("Frame", {
		Name = "Stage",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(design.X, design.Y),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Parent = parent,
	})
	local fit = UI.make("UIScale", { Parent = stage })
	local function refit()
		local size = parent.AbsoluteSize
		fit.Scale = math.clamp(math.min(size.X / design.X, size.Y / design.Y), Config.GameShell.MinScale, Config.GameShell.MaxScale)
	end
	refit()
	local conn = parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(refit)
	return {
		stage = stage,
		safe = { w = design.X, h = design.Y },
		mode = mode,
		destroy = function()
			conn:Disconnect()
			stage:Destroy()
			if backdrop then
				backdrop:Destroy()
			end
		end,
	}
end

return GameStage
