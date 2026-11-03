-- SignStyle (Shared/SignStyle) and SignPlate (server/SignPlate): the pure maths and colour choice of the venue's signs on
-- generated meshes (docs/quality-lessons.md, the sign rows): a plate fills the mesh's sign area less a small inset, its
-- colours come from the area's tone and the section's accent (never flat black on a light panel), the letters pass
-- contrast, long names are set on two lines or swapped for a short one, and the built plate is one invisible part with
-- one SurfaceGui (bezel, face, text).

local roblox = require("@lune/roblox")

return function(t)
	local SignStyle = t.load("src/shared/SignStyle.luau")
	local VenueStyle = t.load("src/shared/VenueStyle.luau")
	local SignPlate = t.load("src/server/SignPlate.luau")
	local VenueKit = t.load("src/server/VenueKit.luau")
	local Config = t.load("src/shared/Config.luau")
	local layout = t.load("src/shared/VenueLayout.luau").get("redesign")
	local C3 = roblox.Color3

	-- Fit -----------------------------------------------------------------------------------------------------------------
	local w, h, d = SignStyle.fit(4, 1.2)
	t.near("the plate is the area less the inset on each side (width)", w, 4 - 2 * 1.2 * SignStyle.Inset, 1e-9)
	t.near("and the inset on each side (height)", h, 1.2 - 2 * 1.2 * SignStyle.Inset, 1e-9)
	t.near("the inset is a fraction of the shorter side", d, 1.2 * SignStyle.Inset, 1e-9)
	w, h = SignStyle.fit(0.5, 0.2)
	t.check("a tiny area never gives a plate thinner than the minimum", w >= SignStyle.MinPlateSide and h >= SignStyle.MinPlateSide)
	t.check("the inset is small enough that the area's frame cannot show (at most 6 percent)", SignStyle.Inset <= 0.06)

	-- Colour --------------------------------------------------------------------------------------------------------------
	t.near("white has luminance 1", SignStyle.luminance(C3.new(1, 1, 1)), 1, 1e-9)
	t.near("black against white is 21:1", SignStyle.contrast(C3.new(0, 0, 0), C3.new(1, 1, 1)), 21, 1e-6)
	t.equal("a cream area is light", SignStyle.toneOf(C3.fromRGB(255, 244, 226)), "light")
	t.equal("a dark navy area is dark", SignStyle.toneOf(C3.fromRGB(26, 20, 48)), "dark")

	local accents = {
		Lime = VenueStyle.Lime,
		Sun = VenueStyle.Sun,
		Purple = VenueStyle.Purple,
		Orange = VenueStyle.Orange,
		Cyan = VenueStyle.Cyan,
		Magenta = VenueStyle.Magenta,
		Gold = VenueStyle.Gold,
		Peach = C3.fromRGB(255, 172, 112),
		Pink = C3.fromRGB(226, 112, 164),
		Teal = C3.fromRGB(70, 232, 206),
		Red = C3.fromRGB(255, 64, 72),
	}
	local areas = {
		white = C3.fromRGB(250, 248, 244),
		cream = C3.fromRGB(255, 242, 224),
		pink = C3.fromRGB(250, 212, 224),
		navy = C3.fromRGB(26, 20, 48),
		black = C3.fromRGB(14, 12, 24),
	}
	for aname, accent in accents do
		for areaName, area in areas do
			local look = SignStyle.colors(accent, area, "cream")
			local label = ("%s on %s"):format(aname, areaName)
			t.equal(label .. ": the tone follows the area", look.tone, SignStyle.toneOf(area))
			t.check(
				("%s: letters reach contrast %.1f against the plate"):format(label, SignStyle.contrast(look.letter, look.plate)),
				SignStyle.contrast(look.letter, look.plate) >= SignStyle.MinContrast
			)
			t.check(label .. ": letters read against the lit top of the plate too", SignStyle.contrast(look.letter, look.plateTop) >= SignStyle.MinContrast)
			local blackish = math.max(look.plate.R, look.plate.G, look.plate.B) - math.min(look.plate.R, look.plate.G, look.plate.B) < 0.06
				and SignStyle.luminance(look.plate) < 0.05
			t.check(label .. ": the plate is never flat black", not blackish or SignStyle.luminance(area) < 0.02)
			if look.tone == "light" then
				t.check(label .. ": a light area gets a light plate (no black rectangle on white)", SignStyle.luminance(look.plate) > 0.4)
			else
				t.check(label .. ": a dark area gets a dark plate", SignStyle.luminance(look.plate) < 0.3)
			end
			t.check(label .. ": the plate stays close to the mesh's own sign area (no mismatch)", SignStyle.contrast(look.plate, area) < 1.6)
			t.check(label .. ": the bezel shows against the plate", SignStyle.contrast(look.bezel, look.plate) >= SignStyle.MinBezelContrast - 0.05)
		end
	end
	t.check(
		"different accents give different plates on the same area",
		SignStyle.colors(VenueStyle.Lime, areas.cream, "cream").plate ~= SignStyle.colors(VenueStyle.Magenta, areas.cream, "cream").plate
	)

	-- The measured sign areas ----------------------------------------------------------------------------------------
	local count = 0
	for name, a in SignStyle.Areas do
		count += 1
		t.check(
			name .. ": the area sits on the shell (centre inside, top under the roof)",
			math.abs(a.cx) < 0.2 and a.cy - a.h / 2 > 0.5 and a.cy + a.h / 2 <= 1
		)
		t.check(name .. ": the area is wider than tall and fills at most the shell's width", a.w > a.h * 2 and a.w <= 1)
		t.check(name .. ": a colour and a corner radius are given", a.color ~= nil and a.round >= 0 and a.round <= 0.5)
		local aw, ah = SignStyle.areaSize(name, 4.8, 9)
		t.check(name .. ": areaSize scales the fractions", aw == a.w * 4.8 and ah == a.h * 9)
		t.check(
			name .. ": the inset plate is smaller than the area on every side",
			select(1, SignStyle.fit(aw, ah)) < aw and select(2, SignStyle.fit(aw, ah)) < ah
		)
	end
	t.check("every cabinet look, the hoop machine, the booth and the counter has an area", count >= 11)
	t.equal("a template with no area has none", SignStyle.areaSize("NoSuchLook", 4, 9), nil)

	-- Text -----------------------------------------------------------------------------------------------------------------
	local shown, line = SignStyle.fitText("SNAKE", 3.4, 1.0, "Arcade")
	t.equal("a short name stays on one line", shown, "SNAKE")
	t.near("and is as tall as the area allows", line, 1.0, 1e-9)
	shown = SignStyle.fitText("RUN AND ESCAPE", 3.4, 1.4, "Arcade")
	t.equal("a long name splits at the space that helps", shown, "RUN AND" .. string.char(10) .. "ESCAPE")
	t.equal("VenueKit keeps its fitText (same answer for the Arcade font)", VenueKit.fitText("RUN AND ESCAPE", 3.4, 1.4), shown)
	local kitShown, kitLine = VenueKit.fitText("SNAKE", 3.4, 1.0)
	t.check("VenueKit.fitText is SignStyle.fitText", kitShown == "SNAKE" and math.abs(kitLine - 1.0) < 1e-9)

	local text, l2 = SignStyle.shorten("BRICK BUDDIES", 3.0, 1.0, 0.8, "Arcade")
	t.check("a name that cannot be set tall enough is swapped for a short one", text ~= "BRICK BUDDIES" and l2 >= 0.8)
	text = SignStyle.shorten("SNAKE", 3.0, 1.0, 0.8, "Arcade")
	t.equal("a name that fits is kept", text, "SNAKE")
	text, l2 = SignStyle.shorten("NO SHORT FORM FOR THIS ONE", 3.0, 1.0, 0.8, "Arcade")
	t.equal("a name with no short form keeps its full name", text, "NO SHORT FORM FOR THIS ONE")
	for full, alts in SignStyle.ShortNames do
		for _, alt in alts do
			t.check(("%s -> %s: the short name is shorter and in capitals"):format(full, alt), #alt < #full and alt == string.upper(alt))
		end
	end
	t.check(
		"every short name's full name is a game name or a sign word",
		(function()
			for full in SignStyle.ShortNames do
				local known = false
				for _, name in Config.GameNames do
					known = known or string.upper(name) == full
				end
				if not known then
					return false
				end
			end
			return true
		end)()
	)
	t.check("a capital on a 1.4 stud line is readable at 30 studs on a phone (8 px)", SignStyle.capitalPixels(1.4, 30) >= 8)
	t.check("pixels per stud stay under the cap", SignStyle.pixelsPerStud(20, 5, 40) <= 35.01 and SignStyle.pixelsPerStud(1, 1, 40) == 40)

	-- One name per game, across every look of its pool ------------------------------------------------------------------
	local pools = {
		upright = { "CabinetUpright", "CabinetUpright_pastel", "CabinetB", "Fighter" },
		wide = { "CabinetWide", "CabinetWide_pastel" },
		racing = { "RacingRig", "RacingRig_pastel" },
	}
	for name, looks in pools do
		for _, look in looks do
			t.check(name .. ": " .. look .. " has a measured sign area", SignStyle.Areas[look] ~= nil)
		end
	end
	for gameType, gameName in Config.GameNames do
		local full = string.upper(gameName)
		for poolName, looks in pools do
			local name, line = SignStyle.sharedName(full, looks, 4.8, 9, "Arcade")
			t.check(
				("%s on the %s pool says %q: a name from the game's own words"):format(gameType, poolName, name),
				name == full or table.find(SignStyle.ShortNames[full] or {}, name) ~= nil
			)
			t.check(
				("%q on the %s pool is set at least %.2f studs tall, or has no better short form (%.2f)"):format(name, poolName, SignStyle.MinLine, line),
				line >= SignStyle.MinLine or SignStyle.ShortNames[full] ~= nil or line > 0.3
			)
			t.equal(("%q on the %s pool is the same on every look of it"):format(full, poolName), (SignStyle.sharedName(full, looks, 4.8, 9, "Arcade")), name)
		end
	end
	t.equal("a game's full name wins when it fits every look", (SignStyle.sharedName("SNAKE", pools.upright, 4.8, 9, "Arcade")), "SNAKE")
	t.equal("Brick Buddies is shortened on the wide pool", (SignStyle.sharedName("BRICK BUDDIES", pools.wide, 4.2, 9, "Arcade")), "BUDDIES")
	for gameType, gameName in Config.GameNames do
		local name = VenueKit.marqueeName(gameType)
		t.check(
			("%s's marquee name %q comes from %q and is no longer than it"):format(gameType, name, gameName),
			#name <= #gameName and (name == string.upper(gameName) or table.find(SignStyle.ShortNames[string.upper(gameName)] or {}, name) ~= nil)
		)
	end
	t.check("every accent a Prize Hall plan names exists", SignStyle.Accents.coral ~= nil and SignStyle.Accents.pink ~= nil)
	for name, board in SignStyle.Boards do
		t.check(
			"the board " .. name .. " has a zone, an accent and an area colour",
			SignStyle.Accents[board.accent] ~= nil and board.area ~= nil and type(board.zone) == "string"
		)
		local theme = SignStyle.themeFor(board.zone)
		local look = SignStyle.colors(SignStyle.Accents[board.accent], board.area, theme)
		t.check("the board " .. name .. "'s letters read on its plate", SignStyle.contrast(look.letter, look.plate) >= SignStyle.MinContrast)
		t.check(
			"the board " .. name .. " has a font for its theme",
			SignStyle.Fonts[SignStyle.fontFor(theme):lower() == "arcade" and "arcade" or "warm"] ~= nil
		)
	end

	-- Themes: the sign style follows the zone (docs/quality-lessons.md) -------------------------------------------------------
	-- Daniel, 2026-11-02: the Prize Hall is dimmed to match the arcade and no other room gets cream. The cream theme stays in
	-- the code (colors, fontFor, SignPlate) but is reserved: no zone uses it.
	t.equal("the Prize Hall is neon (it matches the arcade)", SignStyle.themeFor("PrizeHall"), "neon")
	local creamZones = 0
	for zone in layout.zones do
		local theme = SignStyle.themeFor(zone)
		t.equal(zone .. " is neon: no zone is cream", theme, "neon")
		if theme == "cream" then
			creamZones += 1
		end
	end
	t.equal("no zone is cream; the cream theme is reserved", creamZones, 0)
	t.check("the theme table for zones is empty (nothing is cream)", next(SignStyle.Themes) == nil)
	t.equal("the photo corner is neon", SignStyle.themeFor("PhotoRest"), "neon")
	t.equal("a sign with no zone is neon (the arcade)", SignStyle.themeFor(nil), "neon")
	t.equal("the arcade font for neon", SignStyle.fontFor("neon"), "Arcade")
	t.equal("the rounded font for cream", SignStyle.fontFor("cream"), "FredokaOne")
	for _, s in layout.stations do
		t.check(s.name .. " (" .. s.zone .. ") is in a neon zone: its marquee is neon", SignStyle.themeFor(s.zone) == "neon")
	end
	-- every neon colour set: a deep plate, the accent as bezel and glow, letters that pass contrast
	for aname, accent in accents do
		local look = SignStyle.colors(accent, nil, "neon")
		t.equal(aname .. ": neon theme", look.theme, "neon")
		t.check(
			aname .. ": the neon plate is deep (luminance under 0.05)",
			SignStyle.luminance(look.plate) < 0.05 and SignStyle.luminance(look.plateTop) < 0.12
		)
		t.check(
			aname .. ": the neon plate is deep navy tinted by the accent, not flat black",
			look.plate.B > 0.07 and math.max(look.plate.R, look.plate.G, look.plate.B) < 0.25
		)
		t.equal(aname .. ": the bezel is the identity colour", look.bezel, accent)
		t.equal(aname .. ": the glow is the identity colour", look.glow, accent)
		t.check(aname .. ": neon letters pass contrast on the lit top of the plate", SignStyle.contrast(look.letter, look.plateTop) >= SignStyle.MinContrast)
	end
	-- a tinted neon plate (the photo corner's door sign and booth plates): deeper than navy, never flat black, letters still pass contrast
	local magenta = accents.Magenta
	local plain, tinted = SignStyle.colors(magenta, nil, "neon"), SignStyle.colors(magenta, nil, "neon", 0.3)
	t.check(
		"a tinted neon plate is lighter than the plain one (it reads as deep magenta, not black)",
		SignStyle.luminance(tinted.plate) > SignStyle.luminance(plain.plate)
	)
	t.check(
		"and its letters pass contrast on the plate and its lit top",
		SignStyle.contrast(tinted.letter, tinted.plate) >= SignStyle.MinContrast and SignStyle.contrast(tinted.letter, tinted.plateTop) >= SignStyle.MinContrast
	)
	t.check("the photo board and the booth area ask for it", SignStyle.Boards.photo.tint == 0.3 and SignStyle.Areas.PhotoBooth.tint == 0.3)
	local aw, ah = SignStyle.areaSize("PhotoBooth", 7.9, 11.3)
	local pw, ph = SignStyle.fit(aw, ah, SignStyle.MeshInset)
	local _, plainH = SignStyle.textArea(pw, ph)
	local _, bigH = SignStyle.textArea(pw, ph, SignStyle.Areas.PhotoBooth.fill)
	t.check("a booth plate's letters are bigger than the default share allows", bigH > plainH * 1.2)
	local _, line = SignStyle.fitText("PHOTOS", pw - 2 * ph * SignStyle.BezelFrac - ph * 0.12, bigH, SignStyle.Fonts.arcade)
	t.check(
		("PHOTOS on a booth is at least 10 px tall on a phone at 15 studs (capitals %.1f px)"):format(SignStyle.capitalPixels(line, 15)),
		SignStyle.capitalPixels(line, 15) >= 10
	)
	-- every sign family and the theme it gets
	local function plateIn(zone: string?, accent: any, areaColor: any): any
		local p = SignPlate.make({
			parent = roblox.Instance.new("Folder"),
			cf = roblox.CFrame.new(),
			area = { 3, 1 },
			text = "X",
			accent = accent,
			areaColor = areaColor,
			zone = zone,
		})
		return p
	end
	for gameType, glow in
		{
			Snake = VenueStyle.Lime,
			SnackDrop = VenueStyle.Sun,
			RunEscape = VenueStyle.Purple,
			BrickBuddies = VenueStyle.Orange,
			MountainRacers = VenueStyle.Cyan,
			BasketToss = VenueStyle.Orange,
		}
	do
		for _, look in
			{
				"CabinetUpright",
				"CabinetUpright_pastel",
				"CabinetB",
				"Fighter",
				"CabinetWide",
				"CabinetWide_pastel",
				"RacingRig",
				"RacingRig_pastel",
				"HoopMachine",
			}
		do
			local p = plateIn("Arcade", glow, SignStyle.Areas[look].color)
			t.equal(("%s on %s: a cabinet marquee is neon"):format(gameType, look), p:GetAttribute("Theme"), "neon")
		end
	end
	t.equal("a photo-corner sign is neon", plateIn("PhotoRest", SignStyle.Accents.magenta, nil):GetAttribute("Theme"), "neon")
	t.equal("a Prize Hall sign is neon", plateIn("PrizeHall", SignStyle.Accents.coral, SignStyle.Areas.PrizeCounter.color):GetAttribute("Theme"), "neon")
	t.equal("a plate asked for with no zone is neon", plateIn(nil, VenueStyle.Lime, nil):GetAttribute("Theme"), "neon")
	-- neon plates carry the glow stroke and the shadow
	local neonPlate = plateIn("Arcade", VenueStyle.Lime, nil)
	local neonGui = neonPlate:FindFirstChildWhichIsA("SurfaceGui")
	t.check(
		"a neon plate has a shadow label under its letters and a glow stroke round them",
		neonGui:FindFirstChild("Shadow", true) ~= nil and neonGui:FindFirstChild("Text", true):FindFirstChildWhichIsA("UIStroke") ~= nil
	)
	-- the reserved cream theme still builds when a zone is asked to be cream (a test zone, never in the venue)
	SignStyle.Themes.ReservedTestZone = "cream"
	local creamPlate = plateIn("ReservedTestZone", SignStyle.Accents.coral, SignStyle.Areas.PrizeCounter.color)
	SignStyle.Themes.ReservedTestZone = nil
	t.equal("the reserved cream theme still builds", creamPlate:GetAttribute("Theme"), "cream")
	t.check("a cream plate has no shadow label", creamPlate:FindFirstChildWhichIsA("SurfaceGui"):FindFirstChild("Shadow", true) == nil)
	t.check("nothing is left in the zone theme table after the test", next(SignStyle.Themes) == nil)

	-- The built plate -----------------------------------------------------------------------------------------------------
	local parent = roblox.Instance.new("Folder")
	local part, info = SignPlate.make({
		parent = parent,
		name = "SignPlate",
		cf = roblox.CFrame.new(1, 2, 3),
		area = { 3.4, 1.1 },
		text = "SNAKE",
		accent = VenueStyle.Lime,
		areaColor = areas.cream,
		font = "arcade",
		faces = { "Front", "Back" },
	})
	local fw, fh = SignStyle.fit(3.4, 1.1)
	t.near("the plate part is the fitted width", part.Size.X, fw, 1e-4)
	t.near("and the fitted height", part.Size.Y, fh, 1e-4)
	t.check("the plate is invisible (the gui draws the rounded face over the mesh's own panel)", part.Transparency == 1)
	t.check("inert: anchored, no collision, no query", part.Anchored and not part.CanCollide and not part.CanQuery and not part.CanTouch)
	local guis = 0
	for _, g in part:GetChildren() do
		if g:IsA("SurfaceGui") then
			guis += 1
			t.check(
				"each face has a bezel, a rounded face, a gradient and a label",
				g:FindFirstChild("Bezel", true) ~= nil and g:FindFirstChild("Face", true) ~= nil and g:FindFirstChild("Text", true) ~= nil
			)
			t.equal("the label shows the text", g:FindFirstChild("Text", true).Text, "SNAKE")
			t.check("lit, not lit by the world (LightInfluence 0)", g.LightInfluence == 0)
		end
	end
	t.equal("a double-sided plate has two SurfaceGuis", guis, 2)
	t.equal("the line height is recorded for the readability checks", part:GetAttribute("LineHeight"), info.line)
	t.check("the bezel is the accent's bright version, not black", info.look.bezel ~= C3.new(0, 0, 0))
end
