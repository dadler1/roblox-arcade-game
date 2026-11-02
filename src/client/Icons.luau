--!nonstrict
-- The icon set for the game UI kit (UI.icon). `id` is an uploaded white PNG
-- (asset id, once uploaded to the group); until then `glyph` is drawn as text,
-- so every screen already works.
--
-- To add art: export the icon from Lucide or Tabler (MIT) or Kenney UI (CC0)
-- as a white PNG, upload it to the group, and paste its rbxassetid here.

return {
	ticket = { glyph = "🎟", id = nil },
	gift = { glyph = "🎁", id = nil },
	check = { glyph = "✓", id = nil },
	stamp = { glyph = "✓", id = nil }, -- the daily gift's ink mark (art: Lucide "stamp", MIT, when uploaded)
	heart = { glyph = "❤", id = nil },
	star = { glyph = "⭐", id = nil },
	timer = { glyph = "⏱", id = nil },
	trophy = { glyph = "🏆", id = nil },
	pause = { glyph = "⏸", id = nil },
	close = { glyph = "X", id = nil }, -- a letter: no Roblox font draws ✕ (blank in Fredoka, a box in Gotham)
	play = { glyph = "▶", id = nil },
	arrow = { glyph = "⏩", id = nil },
	up = { glyph = "⏫", id = nil },
	sound = { glyph = "🔊", id = nil },
	help = { glyph = "❓", id = nil },
	flag = { glyph = "🏁", id = nil },
	flame = { glyph = "🔥", id = nil },
	crown = { glyph = "♛", id = nil },
	mog = { glyph = "✨", id = nil },
	aura = { glyph = "💫", id = nil }, -- the pick pedestals (docs/mog-cutscene.md section 2): a halo,
	zap = { glyph = "⚡", id = nil }, -- a lightning zap,
	spring = { glyph = "🌀", id = nil }, -- and a spring squiggle
	spinner = { glyph = "⏳", id = nil },
	customize = { glyph = "👤", id = nil }, -- the HUD dock
	emote = { glyph = "💃", id = nil },
	-- Perk kinds (Config.Perks.Kinds[kind].icon). Art: Lucide / Tabler (MIT) white PNGs, once uploaded to the group.
	footprints = { glyph = "👣", id = nil },
	pin = { glyph = "📍", id = nil },
	swap = { glyph = "🔁", id = nil },
	hanger = { glyph = "👕", id = nil },
	bolt = { glyph = "⚡", id = nil },
	frame = { glyph = "🖼", id = nil },
	shield = { glyph = "🛡", id = nil },
	note = { glyph = "🎵", id = nil },
	wheel = { glyph = "🎡", id = nil },
	-- The HUD doors (docs/ui/hud-doors.md): full-colour sticker PNGs from art/icons, and a white
	-- silhouette of each (`white`) for the disabled and pressed tint. The glyphs are placeholders.
	lock = { glyph = "🔒", id = nil, white = nil }, -- a badge on a locked door (art: a white lock, ICON1)
	door_spin = { glyph = "🎡", id = nil, white = nil },
	door_style = { glyph = "👕", id = nil, white = nil },
	door_emotes = { glyph = "💃", id = nil, white = nil },
	door_gift = { glyph = "🎁", id = nil, white = nil },
	door_goals = { glyph = "📋", id = nil, white = nil },
	door_mog = { glyph = "👑", id = nil, white = nil },
	door_help = { glyph = "❓", id = nil, white = nil },
	plus = { glyph = "+", id = nil, white = nil },
}
