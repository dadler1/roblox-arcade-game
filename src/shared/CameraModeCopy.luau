--!nonstrict
-- The Aura Battles menu's "Watch the fight" camera choice, in words a child understands (Daniel, 2026-11-08; card ui-window-family). The
-- camera button cycles Auto, Cinematic, Still shots and My camera. The modes behave as they always did (client/CameraDirector): Cinematic
-- is Full, Still shots is Calm, My camera is Off, and Auto follows Reduced Motion. Pure, so Lune tests it (tests/specs/windowlayout.spec.luau).

local CameraModeCopy = {}

CameraModeCopy.Section = "Watch the fight"
CameraModeCopy.Hint = "Cinematic swoops the camera. Still shots cut between pictures. My camera: you stay in control."

-- The cycle, in order: the director's chosen mode (nil is Auto) and the label on the button.
CameraModeCopy.Cycle = {
	{ mode = nil, label = "Auto" },
	{ mode = "Full", label = "Cinematic" },
	{ mode = "Calm", label = "Still shots" },
	{ mode = "Off", label = "My camera" },
}

-- The button's label for the director's chosen mode (nil is Auto).
function CameraModeCopy.label(chosen: string?): string
	for _, step in CameraModeCopy.Cycle do
		if step.mode == chosen then
			return step.label
		end
	end
	return CameraModeCopy.Cycle[1].label
end

-- The mode the next tap chooses: Auto, then Cinematic, Still shots, My camera, then back to Auto.
function CameraModeCopy.nextMode(chosen: string?): string?
	for index, step in CameraModeCopy.Cycle do
		if step.mode == chosen then
			return CameraModeCopy.Cycle[index % #CameraModeCopy.Cycle + 1].mode
		end
	end
	return nil
end

return CameraModeCopy
