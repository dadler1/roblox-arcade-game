--!nonstrict
-- Visual release gate (R-0058): holds the Studio render at one quality level, so two captures of one build match. With the quality on
-- Automatic, Studio changes the glow, the edges and the light level between playtests. Run with execute_luau, datamodel_type "Edit",
-- before the first playtest of a capture. MODE "restore" gives the setting back after the last one. These are Studio application
-- settings: nothing in the place changes.

-- CONFIG ----------------------------------------------------------------------------------------------------------------
local MODE = "fix" -- "fix" | "restore"
local FIXED = Enum.QualityLevel.Level21
local FIXED_DETAIL = Enum.MeshPartDetailLevel.Level04
-- The values to give back: the Studio defaults. Change them if "fix" answered other values.
local BEFORE = Enum.QualityLevel.Automatic
local BEFORE_EDIT = Enum.QualityLevel.Automatic
local BEFORE_DETAIL = Enum.MeshPartDetailLevel.DistanceBased
-- ----------------------------------------------------------------------------------------------------------------------

local rendering = settings().Rendering

local function now(): string
	return ("quality %s, edit quality %s, mesh detail %s"):format(
		rendering.QualityLevel.Name,
		rendering.EditQualityLevel.Name,
		rendering.MeshPartDetailLevel.Name
	)
end

local before = now()
local fix = MODE == "fix"
rendering.QualityLevel = if fix then FIXED else BEFORE
rendering.EditQualityLevel = if fix then FIXED else BEFORE_EDIT
rendering.MeshPartDetailLevel = if fix then FIXED_DETAIL else BEFORE_DETAIL
return ("gate render %s: was %s; now %s"):format(MODE, before, now())
