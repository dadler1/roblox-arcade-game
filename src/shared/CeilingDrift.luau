--!nonstrict
-- The maths of the Arcade's ceiling drift (docs/arcade-redesign.md, stage VR8), pure so Lune can test it: client/CeilingDrift
-- runs it on this client only. The Memphis neon shapes hang on cables; each one turns a few degrees either side of where the
-- builder left it (about its cable) and breathes between its colour and the next palette colour along. A shape is
--   { center = Vector3, parts = { { part, base = CFrame, color = Color3, target = Color3 } }, phase = 0..1, last = nil | "rest" | key }
-- A shape beyond `Range` of the camera, or any shape at graphics quality 3 or below, rests at its built pose and colour.

local SignMotion = require(script.Parent.SignMotion)

local CeilingDrift = {}

-- The shape a Memphis part belongs to: "Memphis_Arcade_03_Bar2" and "Memphis_Arcade_03_Cable" are both "Memphis_Arcade_03".
function CeilingDrift.shapeId(partName: string): string
	local id = string.gsub(partName, "_Bar%d+$", "")
	id = string.gsub(id, "_Cable$", "")
	return id
end

-- Is this part the cable (it hangs from the ceiling and does not turn)?
function CeilingDrift.isCable(partName: string): boolean
	return string.sub(partName, -6) == "_Cable"
end

-- A stable 0..1 from a shape's id, so neighbours do not move together.
function CeilingDrift.phase(id: string): number
	local h = 0
	for i = 1, #id do
		h = (h * 31 + string.byte(id, i)) % 9973
	end
	return h / 9973
end

-- Nothing animates at quality level 3 or below; the loop is never faster than 10 a second.
function CeilingDrift.animates(qualityLevel: number, cfg: any): boolean
	return SignMotion.animates(qualityLevel, cfg)
end

function CeilingDrift.interval(cfg: any): number
	return SignMotion.interval(cfg)
end

-- The turn about the cable at `now`, in radians: a slow sine of SwayDegrees either side.
function CeilingDrift.angle(now: number, phase: number, cfg: any): number
	return math.rad(cfg.SwayDegrees) * math.sin(2 * math.pi * (now / cfg.SwaySeconds + phase))
end

-- The colour breath at `now`: how much of the neighbouring colour to mix in (0 to ColorBlend), in ColorSteps steps,
-- and the step number (a write is needed only when it changes).
function CeilingDrift.blend(now: number, phase: number, cfg: any): (number, number)
	local wave = 0.5 + 0.5 * math.sin(2 * math.pi * (now / cfg.ColorSeconds + phase))
	local step = math.floor(wave * cfg.ColorSteps + 0.5)
	return step / cfg.ColorSteps * cfg.ColorBlend, step
end

-- The colour a shape of colour `c` drifts toward: `pairs` is a list of { from = Color3, to = Color3 } (the palette's
-- neighbours, Config.CeilingDrift.Drift resolved); the pair whose `from` is nearest to `c` gives the `to`.
function CeilingDrift.target(c: Color3, pairs: { any }): Color3
	local best, bestD = pairs[1], math.huge
	for _, p in pairs do
		local d = (p.from.R - c.R) ^ 2 + (p.from.G - c.G) ^ 2 + (p.from.B - c.B) ^ 2
		if d < bestD then
			best, bestD = p, d
		end
	end
	return best.to
end

-- The pose of a part at turn `angle` about the vertical axis through `center`.
function CeilingDrift.pose(base: CFrame, center: Vector3, angle: number): CFrame
	return CFrame.new(center.X, 0, center.Z) * CFrame.Angles(0, angle, 0) * CFrame.new(-center.X, 0, -center.Z) * base
end

-- One update at `now` for a camera at `cameraPosition`. A shape in range is written when its turn or colour step changed
-- (the angle is rounded to a thousandth of a radian); a shape out of range goes to rest once. Returns how many shapes were
-- written. The cable (`base` kept, no turn) is part of `parts` only if its entry has `still = true`.
function CeilingDrift.stepShapes(shapes: { any }, now: number, cameraPosition: Vector3, cfg: any, enabled: boolean): number
	local written = 0
	for _, shape in shapes do
		local near = enabled and (shape.center - cameraPosition).Magnitude <= cfg.Range
		if near then
			local angle = math.floor(CeilingDrift.angle(now, shape.phase, cfg) * 1000 + 0.5) / 1000
			local mix, step = CeilingDrift.blend(now, shape.phase, cfg)
			local key = angle .. ":" .. step
			if shape.last ~= key then
				shape.last = key
				written += 1
				for _, p in shape.parts do
					if not p.still then
						p.part.CFrame = CeilingDrift.pose(p.base, shape.center, angle)
						p.part.Color = p.color:Lerp(p.target, mix)
					end
				end
			end
		elseif shape.last ~= "rest" then
			shape.last = "rest"
			written += 1
			for _, p in shape.parts do
				if not p.still then
					p.part.CFrame = p.base
					p.part.Color = p.color
				end
			end
		end
	end
	return written
end

return CeilingDrift
