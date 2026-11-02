--!nonstrict
-- The maths of the Arcade signs' bulb chaser (docs/arcade-redesign.md, stage VR4 follow-up), pure so Lune can test
-- it: client/ArcadeSigns runs it on this client only. A sign is a table
--   { center = Vector3, bulbs = { { part, index, on, off } }, last = nil | "rest" | step }
-- where `part` is anything with a Color (the BasePart in the game), `index` the bulb's place along the sign's border,
-- and `on` / `off` its lit and dim colours. Every `Period`th bulb is lit and the pattern steps along `ChaseHz` times a
-- second; a sign beyond `Range` of the camera, or any sign at graphics quality 3 or below, shows its bulbs steady.

local SignMotion = {}

-- Nothing animates at quality level 3 or below (0 is Automatic and counts as high).
function SignMotion.animates(qualityLevel: number, cfg: any): boolean
	return qualityLevel == 0 or qualityLevel >= cfg.MinQuality
end

-- Seconds between updates: never faster than 10 a second.
function SignMotion.interval(cfg: any): number
	return 1 / math.min(cfg.UpdateHz, 10)
end

-- The chaser's step at `now`: ChaseHz steps a second, kept between 4 and 10.
function SignMotion.step(now: number, cfg: any): number
	return math.floor(now * math.clamp(cfg.ChaseHz, 4, 10))
end

-- Is bulb `index` lit at `step`?
function SignMotion.lit(index: number, step: number, period: number): boolean
	return (index + step) % period == 0
end

-- The colour of a bulb that is not lit: its lit colour dimmed to `Dim` of itself.
function SignMotion.dimmed(on: Color3, cfg: any): Color3
	return on:Lerp(Color3.new(), 1 - cfg.Dim)
end

-- One update at `now` for a camera at `cameraPosition`. Writes a bulb's Color only when its sign's step changes (or the
-- sign goes to or from rest), so a still sign costs nothing. Returns how many signs were written.
function SignMotion.stepSigns(signs: { any }, now: number, cameraPosition: Vector3, cfg: any, enabled: boolean): number
	local written = 0
	local step = SignMotion.step(now, cfg)
	for _, sign in signs do
		local near = enabled and (sign.center - cameraPosition).Magnitude <= cfg.Range
		if near then
			if sign.last ~= step then
				sign.last = step
				written += 1
				for _, bulb in sign.bulbs do
					bulb.part.Color = if SignMotion.lit(bulb.index, step, cfg.Period) then bulb.on else bulb.off
				end
			end
		elseif sign.last ~= "rest" then
			sign.last = "rest"
			written += 1
			for _, bulb in sign.bulbs do
				bulb.part.Color = bulb.on
			end
		end
	end
	return written
end

return SignMotion
