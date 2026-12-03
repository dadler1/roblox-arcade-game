--!nonstrict
-- The icon set for the game UI kit (UI.icon). `id` is an uploaded white PNG
-- (asset id, once uploaded to the group); until then `glyph` is drawn as text,
-- so every screen already works. An entry with `drawn` is a DrawnIcons kind instead (tinted `color`, a UI.Colors key): the
-- ticket, star, trophy, play, tick and arrows are drawn in code and never an emoji or a text glyph (card ui-window-family).
--
-- To add art: export the icon from Lucide or Tabler (MIT) or Kenney UI (CC0)
-- as a white PNG, upload it to the group, and paste its rbxassetid here.

return {
	-- The Timing Clash overlay (R-0043 P6): drawn in code, no emoji.
	stopSign = { drawn = "stop", color = "Text" },
	padlock = { drawn = "lock", color = "Text" },
	exitDoor = { drawn = "leave", color = "Text" },
	exit = { drawn = "exit", color = "Text" }, -- the bumper cars' Exit button (R-0044)
	reportFlag = { drawn = "flag", color = "Text" },
	plateYou = { drawn = "diamond", color = "Cyan" },
	plateThem = { drawn = "disc", color = "Pink" },
	ticket = { drawn = "ticket", color = "Accent" }, -- drawn in code (DrawnIcons), tinted by UI.icon: no emoji, no text glyph
	gift = { drawn = "gift", color = "Pink", accent = "Accent" }, -- drawn in code (card d656dd): a wrapped box with a gold ribbon
	check = { drawn = "tick", color = "Good" },
	stamp = { drawn = "tick", color = "Good" }, -- the daily gift's ink mark
	heart = { drawn = "heart", color = "Primary" }, -- a quest goal icon (card a8a7b4)
	star = { drawn = "star", color = "Accent" },
	timer = { glyph = "⏱", id = nil },
	trophy = { drawn = "trophy", color = "Accent" },
	pause = { glyph = "⏸", id = nil },
	close = { glyph = "X", id = nil }, -- a letter: no Roblox font draws ✕ (blank in Fredoka, a box in Gotham)
	play = { drawn = "play", color = "Text" },
	arrow = { glyph = "⏩", id = nil },
	right = { drawn = "right", color = "Text" }, -- a chevron pointing right (the Mastery strip's scroll cue; card ca56e6)
	up = { drawn = "up", color = "Text" }, -- How to Play's Back to top (drawn: the glyph was an emoji; verifier V3)
	down = { drawn = "down", color = "Text" }, -- How to Play's More games (it had no entry and fell back to the help glyph)
	sound = { glyph = "🔊", id = nil },
	help = { glyph = "❓", id = nil },
	flag = { drawn = "flag", color = "Text" },
	flame = { drawn = "flame", color = "Orange", accent = "Accent" }, -- drawn in code (card d656dd)
	crown = { glyph = "♛", id = nil },
	mog = { glyph = "✨", id = nil },
	aura = { glyph = "💫", id = nil }, -- the pick pedestals (docs/mog-cutscene.md section 2): a halo,
	zap = { glyph = "⚡", id = nil }, -- a lightning zap,
	spring = { glyph = "🌀", id = nil }, -- and a spring squiggle
	claw = { drawn = "claw", color = "Text", accent = "Primary" }, -- the Prize Claws icon (R-0074)
	skip = { drawn = "skip", color = "Text" }, -- the claw reveal's Skip button
	spinner = { drawn = "spinner", color = "Text" }, -- the loading mark of a button (UI.setButtonState)
	customize = { glyph = "👤", id = nil }, -- the HUD dock
	emote = { drawn = "emote", color = "Accent", accent = "Ink" },
	-- Perk kinds (Config.Perks.Kinds[kind].icon). Art: Lucide / Tabler (MIT) white PNGs, once uploaded to the group.
	footprints = { drawn = "footprints", color = "Cyan" },
	pin = { drawn = "pin", color = "Primary", accent = "Ink" },
	swap = { drawn = "swap", color = "Text" },
	hanger = { drawn = "hanger", color = "Pink" },
	bolt = { drawn = "bolt", color = "Accent" },
	frame = { drawn = "frame", color = "Orange", accent = "Cyan" },
	shield = { drawn = "shield", color = "Cyan" },
	eyeOff = { drawn = "eyeOff", color = "Text" }, -- Hide aura (R-0067: the chip in the Customize header)
	note = { drawn = "note", color = "Pink" },
	-- The settings panel (R-0083): drawn in code, tinted by the caller.
	gear = { drawn = "gear", color = "Text" },
	gauge = { drawn = "gauge", color = "Text" }, -- Calm motion
	speaker = { drawn = "speaker", color = "Text" },
	wave = { drawn = "wave", color = "Text" },
	camera = { drawn = "camera", color = "Text", accent = "Ink" },
	cameraAuto = { drawn = "cameraAuto", color = "Text", accent = "Ink" },
	cameraFull = { drawn = "cameraFull", color = "Text", accent = "Ink" },
	cameraOff = { drawn = "cameraOff", color = "Text", accent = "Ink" },
	minus = { drawn = "minus", color = "Text" },
	add = { drawn = "plus", color = "Text" }, -- "plus" is the ticket shop's uploaded plus
	phone = { drawn = "phone", color = "Text" },
	invite = { drawn = "invite", color = "Text" }, -- the results card's Invite button (R-0082), tinted by the button
	wheel = { glyph = "🎡", id = nil },
	-- The prize wheel menu (docs/ui/wheel-engaging.md): a prize's kind when its picture is missing, the Odds
	-- button and the way back. Art: Lucide / Tabler (MIT) white PNGs, once uploaded to the group.
	paw = { drawn = "paw", color = "Text" }, -- a Pet (card 503, AC26: drawn in code)
	hat = { glyph = "🎩", id = nil }, -- a Hat
	wings = { glyph = "🦋", id = nil }, -- a Back item
	list = { glyph = "📋", id = nil }, -- Odds: the list of prizes and chances
	back = { drawn = "back", color = "Text" }, -- the arrow back (drawn: some arrow glyphs do not render)
	cross = { drawn = "cross", color = "Text" },
	left = { drawn = "left", color = "Text" }, -- a chevron pointing left (Back and Wheels buttons)
	-- The HUD doors (docs/ui/hud-doors.md): full-colour sticker PNGs from art/icons, uploaded to the group as
	-- Decals (2026-11-02). `id` is the Decal's underlying Image id (a Decal id itself does not load in an
	-- ImageLabel) and `white` is a white silhouette of each for the disabled and pressed tint. The glyphs are the
	-- fallback.
	lock = { drawn = "lock", color = "Text", accent = "Ink" }, -- a badge on a locked door, and the locked Goals card (card d656dd)
	door_spin = { drawn = "claw", color = "Text", accent = "Primary" }, -- the HUD door (id "spin"): a drawn claw gripping a coral capsule (R-0074)
	door_style = { glyph = "👕", id = "rbxassetid://104028042211673", white = "rbxassetid://110541604724060" },
	door_emotes = { glyph = "💃", id = "rbxassetid://77807563940253", white = "rbxassetid://107109266729738" },
	door_gift = { id = "rbxassetid://92412737016541", white = "rbxassetid://133500927046048" },
	door_goals = { glyph = "📋", id = "rbxassetid://78795723699252", white = "rbxassetid://87849704394431" },
	door_mog = { glyph = "👑", id = "rbxassetid://76246324258112", white = "rbxassetid://87982418470114" },
	door_help = { glyph = "❓", id = "rbxassetid://116726520299186", white = "rbxassetid://133702671030523" },
	plus = { glyph = "+", id = "rbxassetid://124661041878920", white = "rbxassetid://103329983044876" },
}
