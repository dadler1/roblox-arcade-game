--!nonstrict
-- Draws the prize tiles' shimmer (card wheel-prize-shimmer, R-0051; the maths is shared/PrizeShimmer). One driver for the whole
-- menu: ONE RunService.Heartbeat connection at Config.PrizeShimmer.TickHz, no thread or tween per tile. A disc is added with its
-- rarity; the driver gives its UIStroke a UIGradient (a bright band that travels round the ring) and, for Epic and Legendary, drawn
-- four-point stars at fixed points on the ring edge. Nothing else moves: no tile fill, frame or layout changes.
--   Driver.add(disc, rarity, index?, count?) -> handle | nil   (nil past MaxAnimated: that tile stays at its static look)
--   Driver.remove(handle)    Driver.dropWithin(root)    Driver.resumeIfIdle()    Driver.pause(bool)    Driver.destroy()    Driver.stats()
-- Connected only while a handle exists, reduced motion is off and the driver is not paused (the wheel turning). Reduced motion is
-- read on every add and once a second (one timer for the driver): on it every tile shows the static tier ring and Heartbeat is not
-- connected. A disc that leaves the tree is dropped (its AncestryChanged). Instances are made once, when a tile first animates.

local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local PrizeShimmer = require(game:GetService("ReplicatedStorage").Shared.PrizeShimmer)
local UI = require(script.Parent.UI)

local Driver = {}

local handles = {}
local count = 0
local connection: RBXScriptConnection? = nil
local paused = false
local reduced = false
local polling = false
local accumulator = 0
local EPS = 1 / 255

local function cfg()
	return Config.PrizeShimmer
end

-- The ring's colour sequence: the tile's own colour breathing towards cream, with a band of the glint colour across the middle.
-- The stroke's Color3 is the bright base (`StrokeBright`) and the gradient multiplies it down to the wanted colour, so it can
-- only dim: every wanted channel is at or under the base one because the breath and glint stay under StrokeBright.
local function ratio(wanted: Color3, base: Color3): Color3
	return Color3.new(
		math.min(1, wanted.R / math.max(base.R, 0.01)),
		math.min(1, wanted.G / math.max(base.G, 0.01)),
		math.min(1, wanted.B / math.max(base.B, 0.01))
	)
end

local function applyLook(handle, look)
	local tier = cfg().Tiers[handle.rarity] or cfg().Tiers.Common
	local animated = handle.animated
	if not animated then
		-- the static look: the tier colour, no gradient, no stars
		if handle.parts then
			handle.parts.gradient.Enabled = false
			for _, star in handle.parts.stars do
				star.tall.BackgroundTransparency = 1
				star.wide.BackgroundTransparency = 1
			end
		end
		handle.stroke.Color = handle.tierColor
		handle.lastRing, handle.lastGlint, handle.lastSweep = nil, nil, nil
		handle.lastStars = {}
		return
	end
	local parts = handle.parts
	local ring = look.ring
	local glint = look.glint or 0
	local changed = handle.lastRing == nil or math.abs(ring - handle.lastRing) > EPS or math.abs(glint - (handle.lastGlint or 0)) > EPS
	if changed then
		handle.lastRing, handle.lastGlint = ring, glint
		local base = handle.base
		local ringColor = handle.tierColor:Lerp(cfg().Cream, ring)
		if look.sweepAngle ~= nil then
			local width = tier.width
			local band = handle.tierColor:Lerp(tier.glintColor, math.max(ring, glint))
			local lit = ratio(band, base)
			local rest = ratio(ringColor, base)
			parts.gradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, rest),
				ColorSequenceKeypoint.new(math.max(0.001, 0.5 - width), rest),
				ColorSequenceKeypoint.new(0.5, lit),
				ColorSequenceKeypoint.new(math.min(0.999, 0.5 + width), rest),
				ColorSequenceKeypoint.new(1, rest),
			})
		else
			local rest = ratio(ringColor, base)
			parts.gradient.Color = ColorSequence.new(rest)
		end
	end
	if look.sweepAngle ~= nil and (handle.lastSweep == nil or math.abs(look.sweepAngle - handle.lastSweep) > 0.5) then
		handle.lastSweep = look.sweepAngle
		parts.gradient.Rotation = look.sweepAngle
	end
	for i, star in parts.stars do
		local alpha = look.stars[i] or 0
		if handle.lastStars[i] == nil or math.abs(alpha - handle.lastStars[i]) > EPS then
			handle.lastStars[i] = alpha
			star.tall.BackgroundTransparency = 1 - alpha
			star.wide.BackgroundTransparency = 1 - alpha
		end
	end
end

-- Makes the gradient and the stars once, the first time a tile animates.
local function ensureParts(handle)
	if handle.parts then
		return
	end
	local tier = cfg().Tiers[handle.rarity] or cfg().Tiers.Common
	local gradient = Instance.new("UIGradient")
	gradient.Name = "Shimmer"
	gradient.Enabled = false
	gradient.Parent = handle.stroke
	local stars = {}
	local disc = handle.disc
	local size = disc.Size.X.Offset
	local px = math.clamp(math.floor(size * cfg().StarSize.Share + 0.5), cfg().StarSize.Min, cfg().StarSize.Max)
	px = math.floor(px * PrizeShimmer.params(handle.rarity).starScale + 0.5) -- the tier's own scale (Common's star is bigger, card 310)
	local bar = math.max(2, math.floor(px / 6 + 0.5))
	local tint = tier.glintColor:Lerp(UI.Colors.White, 0.4)
	for i = 1, #tier.stars do
		local angle = math.rad(cfg().StarAngles[(i - 1) % #cfg().StarAngles + 1])
		local radius = 0.5 * cfg().StarRadius
		local tall = Instance.new("Frame")
		tall.Name = "ShimmerStar" .. i
		tall.AnchorPoint = Vector2.new(0.5, 0.5)
		tall.Position = UDim2.fromScale(0.5 + math.sin(angle) * radius, 0.5 - math.cos(angle) * radius)
		tall.Size = UDim2.fromOffset(bar, px)
		tall.BackgroundColor3 = tint
		tall.BackgroundTransparency = 1
		tall.BorderSizePixel = 0
		tall.Active = false
		tall.ZIndex = disc.ZIndex + 1
		tall:SetAttribute("IntendedOverlap", "prize shimmer: the star glints over the disc art by design (the Cross child is covered too)")
		tall.Parent = disc
		local wide = Instance.new("Frame")
		wide.Name = "Cross"
		wide.AnchorPoint = Vector2.new(0.5, 0.5)
		wide.Position = UDim2.fromScale(0.5, 0.5)
		wide.Size = UDim2.fromOffset(px, bar)
		wide.BackgroundColor3 = tint
		wide.BackgroundTransparency = 1
		wide.BorderSizePixel = 0
		wide.Active = false
		wide.ZIndex = disc.ZIndex + 1
		wide.Parent = tall
		stars[i] = { tall = tall, wide = wide }
	end
	handle.parts = { gradient = gradient, stars = stars }
end

local function enterAnimated(handle)
	ensureParts(handle)
	handle.animated = true
	handle.stroke.Color = handle.base
	handle.parts.gradient.Enabled = true
	handle.lastRing, handle.lastGlint, handle.lastSweep = nil, nil, nil
	handle.lastStars = {}
end

local function leaveAnimated(handle)
	handle.animated = false
	applyLook(handle, PrizeShimmer.resolve(handle.rarity, true))
end

local function tick(now: number)
	for _, handle in handles do
		applyLook(handle, PrizeShimmer.resolve(handle.rarity, false, now, handle.phase))
	end
end

local function wantConnected(): boolean
	return count > 0 and not paused and not reduced
end

-- The state on the module's own instance, for the Studio checks (a second require in execute_luau is a separate copy).
local function publish()
	script:SetAttribute("Handles", count)
	script:SetAttribute("Connected", connection ~= nil)
	script:SetAttribute("Paused", paused)
	script:SetAttribute("Reduced", reduced)
end

-- Brings the connection and every tile's mode in line with count, pause and reduced motion.
local function refresh()
	local animate = not paused and not reduced
	for _, handle in handles do
		if animate and not handle.animated then
			enterAnimated(handle)
			applyLook(handle, PrizeShimmer.resolve(handle.rarity, false, os.clock(), handle.phase)) -- no beat at the static colour
		elseif not animate and handle.animated then
			leaveAnimated(handle)
		end
	end
	if wantConnected() then
		if not connection then
			accumulator = 0
			connection = RunService.Heartbeat:Connect(function(dt)
				accumulator += dt
				local step = 1 / cfg().TickHz
				if accumulator < step then
					return
				end
				accumulator = accumulator % step
				tick(os.clock())
			end)
		end
	elseif connection then
		connection:Disconnect()
		connection = nil
	end
	publish()
end

-- One timer for the whole driver, only while a tile exists: reduced motion can turn on or off while the menu is open.
local function startPolling()
	if polling then
		return
	end
	polling = true
	task.spawn(function()
		while count > 0 do
			task.wait(cfg().PollSeconds)
			if count == 0 then
				break
			end
			local now = UI.reducedMotion()
			if now ~= reduced then
				reduced = now
				refresh()
			end
		end
		polling = false
	end)
end

function Driver.remove(handle)
	if not handle or handle.removed then
		return
	end
	handle.removed = true
	if handle.ancestry then
		handle.ancestry:Disconnect()
		handle.ancestry = nil
	end
	handles[handle] = nil
	count -= 1
	if handle.disc.Parent and handle.animated then
		leaveAnimated(handle) -- a tile still on screen goes back to its static ring
	end
	if count == 0 then
		refresh()
	else
		publish()
	end
end

function Driver.add(disc: Frame, rarity: string, index: number?, tiles: number?)
	if count >= cfg().MaxAnimated then
		-- the panel that is closing may still hold its tiles (its signals run deferred): drop the ones that already left the tree
		for handle in table.clone(handles) do
			if handle.armed and not handle.disc:IsDescendantOf(game) then
				Driver.remove(handle)
			end
		end
		if count >= cfg().MaxAnimated then
			return nil
		end
	end
	local stroke = disc:FindFirstChildOfClass("UIStroke")
	if not stroke then
		return nil
	end
	reduced = UI.reducedMotion()
	local tierColor = Config.RarityColors[rarity] or Config.RarityColors.Common
	local nth = index
	if not nth then
		nth = 1
		for h in handles do
			if h.rarity == rarity then
				nth += 1
			end
		end
	end
	local handle = {
		disc = disc,
		stroke = stroke,
		rarity = rarity,
		tierColor = tierColor,
		base = tierColor:Lerp(cfg().Cream, cfg().StrokeBright),
		phase = PrizeShimmer.phaseOf(nth, tiles or cfg().MaxAnimated),
		animated = false,
		lastStars = {},
	}
	handles[handle] = handle
	count += 1
	handle.armed = disc:IsDescendantOf(game)
	handle.ancestry = disc.AncestryChanged:Connect(function()
		if disc:IsDescendantOf(game) then
			handle.armed = true
		elseif handle.armed or not disc.Parent then
			Driver.remove(handle)
		end
	end)
	refresh()
	startPolling()
	return handle
end

function Driver.pause(value: boolean)
	if paused == value then
		return
	end
	paused = value
	refresh()
end

-- Drops the tiles inside `root` (a panel going away). Signals can run deferred, so the old panel's Destroying may fire after the
-- next panel has added its tiles: only this root's tiles go, and the pause is not touched.
function Driver.dropWithin(root: Instance)
	for handle in table.clone(handles) do
		if handle.disc:IsDescendantOf(root) then
			Driver.remove(handle)
		end
	end
end

-- A spin panel that closes with no next panel (Done) leaves the pause on; this lifts it when no tile is left, so it cannot outlive the
-- panel. A next panel that already added tiles (and un-paused at its open) or a next spin (paused, with tiles) is left alone.
function Driver.resumeIfIdle()
	if count == 0 then
		Driver.pause(false)
	end
end

-- Drops every tile and the connection, and un-pauses: the next panel starts clean.
function Driver.destroy()
	for handle in table.clone(handles) do
		Driver.remove(handle)
	end
	paused = false
	refresh()
end

-- For the Studio checks (card pack U3): live tiles, whether Heartbeat is connected, whether the driver is paused or reduced.
function Driver.stats()
	return { handles = count, connected = connection ~= nil, paused = paused, reduced = reduced }
end

return Driver
