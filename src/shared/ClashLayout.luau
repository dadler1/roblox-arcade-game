--!nonstrict
-- The Timing Clash overlay as numbers and rules, pure so Lune can test it (R-0043 P6, docs/ui/aura-timing-clash-overlay.md and
-- the approved mockup docs/ui/aura-timing-clash-overlay.html). ClashMeter draws exactly what this returns.
--
-- The battle is a world scene (the real avatars, the camera panning): the overlay is a slim translucent meter block at the
-- bottom, Leave and Report at the top corners and a round pill at the top centre. Every size here is in DESIGN pixels; a tablet
-- draws the whole overlay inside a UIScale of `scale` (1.25), so a tablet pixel is that much bigger and the design layout is
-- the one that gets measured. `size` is the overlay ScreenGui's AbsoluteSize (the Roblox top bar already taken off).
--
-- Rules kept here (each has a spec):
--  * Stop and the other buttons are at least Config.UIKit.MinTap, text at least Config.UIKit.MinText, on every device.
--  * One decision per state: `faceFor` is the whole answer to "what does the big button say".
--  * The lock lamp rule (Daniel, 2026-11-12): the opponent's lamp lights only after your own lock or the close, so the instant
--    it lights never tells you where they stopped (`lampsFor`).
--  * The set bonus is disclosed before a battle and in the result (`setBonusLine`), never as a loss colour.

local Shared = game.ReplicatedStorage.Shared
local AuraRules = require(Shared.AuraRules)
local AuraTitles = require(Shared.AuraTitles)
local Catalog = require(Shared.Catalog)
local ClashRules = require(Shared.ClashRules)
local Config = require(Shared.Config)
local CosmeticSets = require(Shared.CosmeticSets)

local ClashLayout = {}

local function ui()
	return Config.AuraClash.UI
end

local function round1(n: number): number
	return math.floor(n * 10 + 0.5) / 10
end

-- Copy: every string on the overlay (no emoji, nothing the player types). Numbers in the lines come from Config.
ClashLayout.Copy = {
	Stop = "Stop",
	Locked = "Locked",
	Round = "Round %d",
	Leave = "Leave",
	Report = "Report",
	Skip = "Skip",
	Waiting = "Waiting...",
	Missed = "Missed",
	Off = "off", -- the plates read "9 off": points off the middle, so the lower number wins
	Final = "Final", -- the round pill once the match is over
	Perfect = "Perfect",
	Win = "You win!",
	Keep = "Good match",
	Draw = "Draw",
	Rematch = "Rematch",
	Done = "Done",
	Kept = "Kept",
	ToGo = "%s to go",
	SetBonusLine = "Worn set bonus +%d%% aura, never taken.", -- the disclosure (policy PA-3 footnote), shown before a battle and in the result
	SetBonusHow = "Wear one Hat, Back item and Pet of the same set.", -- how a set completes (Daniel D3 = A)
	SetProgress = "%d/3",
}

-- Scale ----------------------------------------------------------------------------------------------------------------------

-- Tablets and big windows draw the overlay at 1.25; a phone at 1.
function ClashLayout.scale(size: Vector2): number
	local u = ui()
	return if math.min(size.X, size.Y) >= u.TabletMinSide then u.TabletScale else 1
end

-- Geometry ---------------------------------------------------------------------------------------------------------------------

export type Metrics = {
	scale: number,
	W: number,
	H: number,
	compact: boolean, -- a short screen (a phone held sideways): the slimmer block
	stack: boolean, -- a narrow screen (a phone held upright): the round pill drops to its own row
	BW: number, -- block width
	stop: number, -- Stop / plate / button height
	track: number,
	bulb: number,
	lamp: number,
	grp: number, -- clock + track + lamps group height
	blockH: number,
	blockX: number,
	blockY: number,
	stopY: number, -- inside the block
	trackX: number, -- inside the block
	trackW: number,
	trackY: number,
	innerW: number, -- the track's inside width
	half: number, -- px a needle's centre travels from the middle to either end
	ppp: number, -- px per meter point (1 point = 1 / 100 of half)
	scoreY: number,
	sideW: number,
	sideH: number,
	ribbonH: number,
	ribbonY: number,
	margin: number,
}

-- The whole layout for an overlay size (in screen pixels) in design pixels.
function ClashLayout.metrics(size: Vector2): Metrics
	local u = ui()
	local scale = ClashLayout.scale(size)
	local W, H = size.X / scale, size.Y / scale
	local stack = W < u.StackWidth
	local compact = H < Config.UIKit.CompactHeight and not stack
	local set = if compact then u.Compact else u.Roomy
	local BW = math.min(u.BlockWidth, W - 2 * u.SideMargin)
	local track, bulb, lamp, stop = set.track, set.bulb, set.lamp, set.stop
	-- the clock sits above the track; the lamps are centred on the track and may stand taller than it
	local grp = math.max(bulb + u.ClockGap + track, bulb + u.ClockGap + track / 2 + lamp / 2)
	local blockH = grp + u.StopGap + stop
	local trackX = lamp + u.LampGap
	local trackW = BW - 2 * trackX
	local innerW = trackW - 4 -- the 2 px ring on each side
	local half = (innerW - u.TrackPad - u.NeedleWidth) / 2
	return {
		scale = scale,
		W = W,
		H = H,
		compact = compact,
		stack = stack,
		BW = BW,
		stop = stop,
		track = track,
		bulb = bulb,
		lamp = lamp,
		grp = grp,
		blockH = blockH,
		blockX = (W - BW) / 2,
		blockY = H - u.Margin - blockH,
		stopY = grp + u.StopGap,
		trackX = trackX,
		trackW = trackW,
		trackY = bulb + u.ClockGap,
		innerW = innerW,
		half = half,
		ppp = half / 100,
		scoreY = if stack then u.StackedScoreRow else u.TopRow,
		sideW = u.SideButton.X,
		sideH = u.SideButton.Y,
		ribbonH = u.RibbonH,
		ribbonY = H - u.Margin - blockH - u.RibbonGap - u.RibbonH,
		margin = u.Margin,
	}
end

-- Where the needle's left edge goes inside the track's inner box for a meter position x (-1 to 1).
function ClashLayout.needleLeft(m: Metrics, x: number): number
	return m.innerW / 2 + x * m.half - ui().NeedleWidth / 2
end

-- The needle's centre inside the track's inner box.
function ClashLayout.needleCentre(m: Metrics, x: number): number
	return m.innerW / 2 + x * m.half
end

-- A meter-point offset from the centre (a stop's "off") as pixels.
function ClashLayout.points(m: Metrics, pts: number): number
	return pts * m.ppp
end

-- The gold band and its core as { left, width } inside the track's inner box.
function ClashLayout.band(m: Metrics): { left: number, width: number }
	local pts = Config.AuraClash.CentreBand
	return { left = ClashLayout.needleCentre(m, 0) - pts * m.ppp, width = 2 * pts * m.ppp }
end

function ClashLayout.core(m: Metrics): { left: number, width: number }
	local pts = Config.AuraClash.PerfectWindow
	return { left = ClashLayout.needleCentre(m, 0) - pts * m.ppp, width = 2 * pts * m.ppp }
end

-- The share of the whole view height (the Roblox top bar included: `viewHeight` is the screen's own, 381 on the phone) the block with
-- its margin takes, 0 to 1.
function ClashLayout.blockShare(m: Metrics, viewHeight: number): number
	return (m.blockH + m.margin) / viewHeight
end

-- The clock: 20 bulbs, lit = ceil(20 x remaining / window), the last 5 hot (Coral).
function ClashLayout.bulbsLit(remaining: number, window: number?): number
	local u = ui()
	local w = window or Config.AuraClash.StopWindowSeconds
	if type(remaining) ~= "number" or remaining ~= remaining or w <= 0 then
		return 0
	end
	return math.clamp(math.ceil(u.Bulbs * remaining / w - 1e-9), 0, u.Bulbs)
end

function ClashLayout.bulbHot(lit: number): boolean
	return lit > 0 and lit <= ui().HotBulbs
end

-- Seconds of the sweep left at server time `now`, from the sweep start and the window.
function ClashLayout.remaining(now: number, sweepAt: number): number
	return math.clamp(sweepAt + Config.AuraClash.StopWindowSeconds - now, 0, Config.AuraClash.StopWindowSeconds)
end

-- The needle's meter position at server time `now` (rests at the left end before the sweep).
function ClashLayout.positionAt(now: number, sweepAt: number, halfPeriod: number): number
	return ClashRules.position(now - sweepAt, halfPeriod)
end

-- The three start lamps of the ready state: how many are lit `elapsed` seconds into GetReadySeconds.
function ClashLayout.readyLamps(elapsed: number): number
	local u = ui()
	local total = Config.AuraClash.GetReadySeconds
	if elapsed <= 0 then
		return 0
	end
	return math.clamp(math.floor(elapsed / total * u.ReadyLamps) + 1, 0, u.ReadyLamps)
end

-- States ----------------------------------------------------------------------------------------------------------------------

-- The battle phases the overlay shows. `intro` and `gone` show no block.
ClashLayout.Phases = { "intro", "waiting", "ready", "sweep", "locked", "closed", "round", "match" }

-- What the big button is in each phase. One decision per state: wait, go, locked, the two result plates, or Rematch / Done.
function ClashLayout.faceFor(phase: string): string
	if phase == "sweep" then
		return "go"
	elseif phase == "locked" then
		return "locked"
	elseif phase == "round" then
		return "plates"
	elseif phase == "match" then
		return "choice"
	elseif phase == "waiting" or phase == "ready" or phase == "closed" then
		return "wait"
	end
	return "none"
end

-- Whether the big button takes a tap: only the live Stop, before you have locked.
function ClashLayout.stopLive(phase: string): boolean
	return phase == "sweep"
end

-- The lock lamps. Yours lights when you lock. The opponent's lights only after your own lock or when the round has closed, and
-- only if they did stop (the server sends `opponentStopped` under the same rule, so this is a second lock on the same door).
function ClashLayout.lampsFor(youLocked: boolean, opponentStopped: boolean, closed: boolean): { you: boolean, opp: boolean }
	return { you = youLocked, opp = opponentStopped and (youLocked or closed) }
end

-- Results ---------------------------------------------------------------------------------------------------------------------

-- The two number plates in Stop's place. `result` is the server's roundResult; `seat` is this player's seat (1 or 2).
-- Each plate: { text, win, you, off, missed }. A missed stop reads "Missed" (violet, never red) and has no pin.
function ClashLayout.plates(result: any, seat: number): { you: any, opp: any }
	local function plate(s: number, isYou: boolean)
		local missed = result.missed and result.missed[s] == true
		local off = result.offs and result.offs[s]
		return {
			you = isYou,
			missed = missed,
			off = off,
			text = if missed then ClashLayout.Copy.Missed else tostring(off),
			win = result.winnerSeat == s,
			x = if missed then nil else (result.positions and result.positions[s] or nil),
			perfect = result.perfect and result.perfect[s] == true,
		}
	end
	return { you = plate(seat, true), opp = plate(3 - seat, false) }
end

-- Whether the Perfect ribbon shows for a round: the server's flag for either stop, or this player's raw stop under the (perk-widened) limit.
function ClashLayout.perfectRibbon(result: any, seat: number, widen: number?): boolean
	for s = 1, 2 do
		if result.perfect and result.perfect[s] == true then
			return true
		end
	end
	local x = result.positions and result.positions[seat]
	if type(x) == "number" and ClashRules.perfectShown(x, widen) then
		return true
	end
	return false
end

-- The rarities of the Hat, Back and Pet a player wears: only an OWNED item in its right slot counts (a Back item equipped in the
-- Hat slot, or one not owned, is nil). Display only; the server reads the profile for itself.
function ClashLayout.wornRarities(equipped: { [string]: string }?, inventory: { [string]: boolean }?): (string?, string?, string?)
	local function rarity(slot: string): string?
		local id = equipped and equipped[slot]
		if type(id) ~= "string" or not (inventory and inventory[id] == true) then
			return nil
		end
		return AuraRules.itemRarity(Catalog.get(id), slot)
	end
	return rarity("Hat"), rarity("Back"), rarity("Pet")
end

-- The perfect-window widening for what a player wears (display only: AuraRules.perfectWiden, 0 while the perk is not live).
function ClashLayout.wornWiden(equipped: { [string]: string }?, inventory: { [string]: boolean }?): number
	local hat, back, pet = ClashLayout.wornRarities(equipped, inventory)
	return AuraRules.perfectWiden(hat, back, pet)
end

-- The ids of the Hat, Back and Pet a player wears, owned and in the right slot (nil where not).
function ClashLayout.ownedWorn(equipped: { [string]: string }?, inventory: { [string]: boolean }?): { Hat: string?, Back: string?, Pet: string? }
	local out = {}
	for _, slot in { "Hat", "Back", "Pet" } do
		local id = equipped and equipped[slot]
		if type(id) == "string" and inventory and inventory[id] == true then
			local item = Catalog.get(id)
			if item and item.kind == slot then
				out[slot] = id
			end
		end
	end
	return out
end

-- How many of a set's three pieces are worn, owned and in the right slot: the "2/3" of the set list.
function ClashLayout.setProgress(setId: string, equipped: { [string]: string }?, inventory: { [string]: boolean }?): number
	local worn = ClashLayout.ownedWorn(equipped, inventory)
	return CosmeticSets.progress(setId, worn.Hat, worn.Back, worn.Pet)
end

-- The id of the complete set a player wears (one Hat, Back and Pet of the same set), or nil.
function ClashLayout.wornSetId(equipped: { [string]: string }?, inventory: { [string]: boolean }?): string?
	local worn = ClashLayout.ownedWorn(equipped, inventory)
	local set = CosmeticSets.completeFor(worn.Hat, worn.Back, worn.Pet)
	return if set then set.id else nil
end

-- The verdict ribbon of a finished match: "You win!" (gold), "Good match" (violet, with a shield: never a loss colour) or a draw.
function ClashLayout.verdict(winnerSeat: number?, seat: number, drawn: boolean?): { text: string, tone: string }
	if winnerSeat == seat then
		return { text = ClashLayout.Copy.Win, tone = "win" }
	elseif winnerSeat == nil or drawn then
		return { text = ClashLayout.Copy.Draw, tone = "keep" }
	end
	return { text = ClashLayout.Copy.Keep, tone = "keep" }
end

-- Aura numbers: whole numbers plain, a fraction to one decimal ("+1.2"), so a small set bonus reads exactly.
function ClashLayout.formatAura(value: number): string
	if type(value) ~= "number" or value ~= value then
		return "0"
	end
	local r = round1(value)
	if r == math.floor(r) then
		return tostring(math.floor(r))
	end
	return string.format("%.1f", r)
end

-- The set bonus as a share of a battle's base, for the copy ("25").
function ClashLayout.setBonusPercent(): number
	return math.floor(Config.AuraClash.SetBonus * 100 + 0.5)
end

-- The disclosure line (policy PA-3 footnote): says what the bonus is and that it is never taken.
function ClashLayout.setBonusLine(): string
	return ClashLayout.Copy.SetBonusLine:format(ClashLayout.setBonusPercent())
end

-- The rematch notice (policy PA-2.4): what the Rematch button says about aura, from the server's `rematchTake` answer. "Rematch
-- (no take today)" when neither direction can move aura, "Rematch: the winner may take aura" when one could; nil (nothing shown)
-- without an answer, with the take switched off, or for anything that is not a boolean.
function ClashLayout.rematchNotice(takes: any): string?
	local hint = AuraRules.rematchHint(takes)
	if hint == nil then
		return nil
	end
	return if takes == true then "Rematch: " .. string.lower(string.sub(hint, 1, 1)) .. string.sub(hint, 2) else "Rematch " .. hint
end

-- The result's aura strip for the finished match. `aura` is the server's `aura` message for this player (or nil if it has not
-- arrived). Returns { primary, kept, setBonus, toGo, goal } where `primary` is the big number's text and `kept` says whether
-- it reads "Kept N" (a finished loss, never a loss) instead of a gain.
function ClashLayout.auraStrip(aura: any, winner: boolean): { primary: string, kept: boolean, setBonus: string?, toGo: string?, goal: number }
	local best = if aura and type(aura.best) == "number" then aura.best else 0
	local nextRung = AuraTitles.nextRung(best)
	local gained = if aura and type(aura.gained) == "number" then aura.gained else 0
	local shown = if aura and type(aura.shown) == "number" then aura.shown else nil
	local strip = {
		primary = "",
		kept = false,
		setBonus = if aura and type(aura.setBonus) == "number" and aura.setBonus > 0 then "+" .. ClashLayout.formatAura(aura.setBonus) else nil,
		toGo = if nextRung then ClashLayout.Copy.ToGo:format(ClashLayout.formatAura(math.max(0, nextRung.at - best))) else nil,
		goal = AuraTitles.progress(best),
	}
	if not winner and shown ~= nil then
		strip.kept = true -- a finished loss says what you kept, never a loss (policy PA-1.5)
		strip.primary = ClashLayout.formatAura(shown)
	else
		strip.primary = "+" .. ClashLayout.formatAura(gained)
	end
	return strip
end

return ClashLayout
