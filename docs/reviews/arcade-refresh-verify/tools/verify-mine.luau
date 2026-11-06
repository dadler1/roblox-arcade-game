-- Verifier helper (arcade-refresh): the full overlap-audit result plus a foreground filter. Installed as a ModuleScript
-- by verify-install.luau; require(clone)(label) in the Client datamodel returns one string.
return function(label)
	local A = game.ReplicatedStorage.UIAudit
	local pg = game.Players.LocalPlayer.PlayerGui
	local Overlap = require(A.overlap:Clone())
	local UICheck = require(A.uicheck:Clone())
	local HttpService = game:GetService("HttpService")
	local tokens = HttpService:JSONDecode(A.tokens.Value)
	local vp = workspace.CurrentCamera.ViewportSize
	local root = pg:FindFirstChild("Game") or pg
	local lines, _, rects = Overlap.audit(root, label, { w = vp.X, h = vp.Y }, game:GetService("GuiService"):GetGuiInset())
	local out = { ("== %s on %dx%d (root %s) =="):format(label, vp.X, vp.Y, root.Name), lines[1] or "" }
	local findings = Overlap.find(rects, { screen = { w = vp.X, h = vp.Y } })
	local vpArea = vp.X * vp.Y
	local fg = {}
	for _, o in findings.overlaps do
		local aName, bName = o.a, o.b
		local ra, rb
		for _, r in rects do
			if r.name == aName then
				ra = r
			end
			if r.name == bName then
				rb = r
			end
		end
		local bigA = ra and (ra.w * ra.h) > 0.35 * vpArea
		local bigB = rb and (rb.w * rb.h) > 0.35 * vpArea
		local contained = math.max(o.pctA or 0, o.pctB or 0) >= 95
		if not bigA and not bigB and not contained then
			table.insert(fg, ("  FG-OVERLAP '%s' x '%s' %d px2 (%.0f%% / %.0f%%)"):format(aName, bName, o.area, o.pctA or 0, o.pctB or 0))
		end
	end
	table.insert(out, ("raw overlaps=%d  foreground partial overlaps (neither full-bleed, neither contained>=95%%)=%d"):format(#findings.overlaps, #fg))
	for i = 1, math.min(#fg, 4) do
		table.insert(out, fg[i])
	end
	table.insert(out, "  clipped=" .. #findings.clipped .. " offscreen=" .. #findings.offscreen .. " overflow=" .. #findings.overflow)
	for i, l in findings.offscreen do
		if i <= 3 then
			table.insert(out, "  OFFSCREEN " .. HttpService:JSONEncode(l):sub(1, 120))
		end
	end
	for i, l in findings.overflow do
		if i <= 3 then
			table.insert(out, "  OVERFLOW " .. HttpService:JSONEncode(l):sub(1, 120))
		end
	end
	for _, l in UICheck.format(label, UICheck.check(rects, tokens)) do
		table.insert(out, l)
	end
	return table.concat(out, "\n")
end
