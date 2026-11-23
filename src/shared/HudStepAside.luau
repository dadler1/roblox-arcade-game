--!nonstrict
-- What the always-on HUD shows while a panel or the seat panel is up (ui-fix-hud-stepaside, review UI-01 to UI-04). Pure rules, so
-- Lune can test them: client/Main.client.luau feeds the state in and applies the answer to every element in HudStepAside.Elements.
-- Every HUD element that lies where a panel goes is in that list, on every device (a tablet's panel covers the corner too), so a new
-- HUD element is added to the list and the spec fails until Main applies it.
--
-- Elements: "counter" the ticket readout, "plus" the shop plus beside it, "doors" the whole Doors group (Style, Emotes, Battle,
-- Help, Gift, Goals, Spin!), "chip" the Aura chip under the readout, "pool" the earned-today bar between them (R-0048 P4).

local HudStepAside = {}

HudStepAside.Elements = { "counter", "plus", "doors", "chip", "pool" }

-- A window whose short side is under this is a phone: the engine's touch controls sit where a panel goes and step aside too.
HudStepAside.PhoneShortSide = 600

-- state = {
--   hudShown: false while a game is on,
--   resultsOpen: a results card is up (the doors wait; the counter stays for the tickets to land in),
--   panelOpen: a menu or panel is open (Modal.isOpen),
--   seatPanelUp: the seat or waiting panel is up,
--   shopOffered: the shop plus exists for this player,
--   riding: the player drives a bumper car (R-0044): the Exit button takes the column under the counter, so the chip and the bar wait }.
-- Returns { counter, plus, doors, chip, pool } = whether each shows.
function HudStepAside.visibility(state: { [string]: any }): { [string]: boolean }
	local quiet = state.hudShown and not state.resultsOpen -- nothing but the world is on screen
	local free = not state.panelOpen
	return {
		counter = free and (state.hudShown or state.resultsOpen),
		plus = free and quiet and state.shopOffered == true,
		doors = free and quiet and not state.seatPanelUp,
		chip = free and quiet and not state.riding,
		pool = free and quiet and not state.riding, -- under a results card the counter stays for the tickets to land; the bar waits with the doors
	}
end

-- Whether the ticket readout must be built again (card 38d8ab). The readout is built for a screen class (DoorLayout.readout: "hud" on a
-- phone, "hudTablet" on a tablet). `built` is the class it was built at (nil before the first build), `wanted` the class of the screen
-- now. It is built again when the class changed, never while a results card is up (the tickets are flying to the counter, and closing the
-- card asks again with the same arguments, now with `resultsOpen` false).
function HudStepAside.shouldRebuildReadout(built: string?, wanted: string, resultsOpen: boolean): boolean
	return built ~= wanted and not resultsOpen
end

-- A window whose short side is under PhoneShortSide.
function HudStepAside.isPhone(viewport: Vector2): boolean
	return math.min(viewport.X, viewport.Y) < HudStepAside.PhoneShortSide
end

-- The engine's touch controls step aside under a panel on a phone only.
function HudStepAside.touchControlsHidden(panelOpen: boolean, viewport: Vector2): boolean
	return panelOpen and HudStepAside.isPhone(viewport)
end

return HudStepAside
