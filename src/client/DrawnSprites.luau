--!nonstrict
-- Pixel sprites drawn in code, not uploaded (R-0027, Fizz Float; the card's mockup in docs/ui is the drawing
-- brief). A sprite is a list of strings, one letter per art pixel (AP): `.` is empty, `~` is a tier colour the caller picks, every
-- other letter is a swatch of PALETTE. `draw` turns one into a Frame holding one rect per run of one colour (neighbouring rows of the
-- same run are merged), so it stays crisp at any whole-number scale and costs a few dozen instances.
--
-- The sheet `rfizz` of art/games/manifest.json (flag `drawn`, no image id) lists the same sprites and sizes, so the asset audits know
-- them; `tests/specs/fizzfloat.spec` keeps the two in step. When the game's retro sheet is cut from these maps and uploaded, the
-- sheet gets an id and `GameArt.drawn` can give way to `GameHud.sprite`.

local ArcadePalette = require(game.ReplicatedStorage.Shared.ArcadePalette)

local DrawnSprites = {}

local HEX = ArcadePalette.Hex
local fromHex = ArcadePalette.fromHex

-- The 25 swatches of the mockup: the kit's colours plus one-step shades (a sprite uses at most three hues).
DrawnSprites.Palette = {
	K = fromHex(HEX.Void),
	N = fromHex(HEX.Night),
	U = fromHex(HEX.Plum),
	D = fromHex("#3A3380"),
	L = fromHex("#5B52C8"),
	g = fromHex(HEX.Steel),
	W = fromHex(HEX.Paper),
	C = fromHex(HEX.Cyan),
	c = fromHex("#136F79"),
	G = fromHex(HEX.Lime),
	Y = fromHex(HEX.Sun),
	O = fromHex(HEX.Orange),
	R = fromHex(HEX.Red),
	r = fromHex("#C8202F"),
	P = fromHex(HEX.Pink),
	p = fromHex("#B02E85"),
	V = fromHex(HEX.Violet),
	T = fromHex(HEX.Brown),
	B = fromHex("#C98A4A"),
	b = fromHex("#5A3414"),
	F = fromHex(HEX.Peach),
}

local function rep(c: string, n: number): string
	return string.rep(c, math.max(0, n))
end

-- A disc of `n` x `n` pixels as a bitmap, by integer distance from the centre (never a curve).
local function disc(n: number): { { boolean } }
	local r = n / 2
	local m = {}
	for y = 1, n do
		m[y] = {}
		for x = 1, n do
			local dx, dy = x - 0.5 - r, y - 0.5 - r
			m[y][x] = dx * dx + dy * dy <= r * r
		end
	end
	return m
end

-- Rings from the edge inwards: level 0 is the outline, level k the k-th ring in; the deepest cells take the last character.
local function levels(m: { { boolean } }, n: number, chars: string): { string }
	local lev = {}
	for y = 1, n do
		lev[y] = {}
		for x = 1, n do
			lev[y][x] = if m[y][x] then -1 else -2
		end
	end
	local function at(x: number, y: number): number
		if x < 1 or y < 1 or x > n or y > n then
			return -2
		end
		return lev[y][x]
	end
	for y = 1, n do
		for x = 1, n do
			if lev[y][x] == -1 and (at(x - 1, y) == -2 or at(x + 1, y) == -2 or at(x, y - 1) == -2 or at(x, y + 1) == -2) then
				lev[y][x] = 0
			end
		end
	end
	for k = 1, #chars - 1 do
		local set = {}
		for y = 1, n do
			for x = 1, n do
				if lev[y][x] == -1 and (at(x - 1, y) == k - 1 or at(x + 1, y) == k - 1 or at(x, y - 1) == k - 1 or at(x, y + 1) == k - 1) then
					table.insert(set, { x, y })
				end
			end
		end
		for _, q in set do
			lev[q[2]][q[1]] = k
		end
	end
	local rows = {}
	for y = 1, n do
		local row = {}
		for x = 1, n do
			local l = lev[y][x]
			row[x] = if l == -2 then "." elseif l == -1 then string.sub(chars, #chars, #chars) else string.sub(chars, l + 1, l + 1)
		end
		rows[y] = table.concat(row)
	end
	return rows
end

-- The bubble: outline, a cyan ring, a deep cyan body and (from 10 px) a paper highlight at the upper left.
local function bubbleRows(n: number): { string }
	local rows = levels(disc(n), n, "KCc")
	local r = n / 2
	local out = {}
	for y = 1, n do
		local row = {}
		for x = 1, n do
			local ch = string.sub(rows[y], x, x)
			local dx, dy = x - 0.5 - r, y - 0.5 - r
			row[x] = if ch == "C" and dx < -r * 0.2 and dy < -r * 0.2 and n >= 10 then "W" else ch
		end
		out[y] = table.concat(row)
	end
	return out
end

-- The soda can: rim, shine, pink body with a paper label.
local function canRows(w: number, h: number): { string }
	local inner = w - 2
	local rows = { "." .. rep("K", inner) .. ".", "K" .. rep("W", inner - 1) .. "gK" }
	local nb = h - 3
	local lab = nb // 2
	for i = 0, nb - 1 do
		if i == lab then
			table.insert(rows, "K" .. rep("W", inner - 1) .. "gK")
		elseif i == nb - 1 then
			table.insert(rows, "K" .. rep("P", inner - 1) .. "pK")
		else
			table.insert(rows, "KPW" .. rep("P", inner - 3) .. "pK")
		end
	end
	table.insert(rows, "." .. rep("K", inner) .. ".")
	return rows
end

-- The same sprite shifted sideways one pixel per `k` rows from the top, so a lean is its own pixel map (no rotation, no stretch).
function DrawnSprites.lean(rows: { string }, k: number, dir: number): { string }
	local h = #rows
	local out = {}
	for i = 1, h do
		local s = math.floor(k * (h - i) / (h - 1) + 0.5)
		if dir < 0 then
			s = k - s
		end
		out[i] = rep(".", s) .. rows[i] .. rep(".", k - s)
	end
	return out
end

-- A sprite with letters swapped for others in one pass (a gold mole is the mole with a gold body and a pink hat).
local function recolour(rows: { string }, map: { [string]: string }): { string }
	local out = {}
	for i, row in rows do
		out[i] = (string.gsub(row, ".", function(ch)
			return map[ch]
		end))
	end
	return out
end

-- Mole Mallet (R-0073): a mole in a hard hat, a sleepy cat, the hole and the lip of dirt in front of it, the dizzy stars (two steps of a
-- spin), the cat's Z, a star and a ticket. The mole and the cat rise behind the lip and are clipped at the lip's top.
local MOLE = {
	"....KKKKKK....",
	"...KYYYYYYK...",
	"..KYYWWYYYYK..",
	".KOOOOOOOOOOK.",
	".KKKKKKKKKKKK.",
	"KBBBBBBBBBBBBK",
	"KBBKKBBBBKKBBK",
	"KBBBBBPPBBBBBK",
	"KBBBBBBBBBBBBK",
	"KBBBBWWWWBBBBK",
	".KBBBBBBBBBBK.",
	"..KKKKKKKKKK..",
}

-- name -> rows. Sizes are in AP; the manifest rects of the sheet `rfizz` repeat them.
DrawnSprites.Sheets = {
	rfizz = {
		can = canRows(7, 10),
		bubble18 = bubbleRows(18),
		bubble12 = bubbleRows(12),
		bubble10 = bubbleRows(10),
		head = { "..KKKKKK..", ".KTTTTTTK.", "KTTTTTTTTK", "KTYYYYYYTK", "KYYYYYYYYK", "KYYKYYKYYK", "KYYKYYKYYK", "KYKYYYYKYK", ".KYKKKKYK.", "..KKKKKK.." },
		mascot = { "..KKKK..", ".KWWWWK.", "KWKWWKWK", "KWWWWWWK", "KWKWWKWK", "KWWKKWWK", ".KWWWWK.", "..KKKK.." },
		plate = { "..KKKKKKKK..", ".KWWWWWWWWK.", "KW~~~~~~~~WK", ".KKKKKKKKKK." },
		plateSq = { ".KWWWWWWWWK.", "KW~~~~~~~~WK", ".KKKKKKKKKK." },
		plateEmpty = { ".DDDDDDDDDD.", ".DUUUUUUUUD.", "..DDDDDDDD.." },
		burger = { "..KKKK..", ".KOOOOK.", "KOOOOOOK", "KGGrrGGK", ".KKKKKK." },
		fries = { ".K.K.K.", "KYKYKYK", "KYYYYYK", ".KrrrK.", ".KrrrK.", "..KKK.." },
		cup = { "..KKK..", ".KPPPK.", "KPPWPPK", "KKKKKKK", ".KBBBK.", "..KKK.." },
		jelly = { "...KKKKKK...", ".KKVVVVVVKK.", "KVVWWVVVVVVK", "KVVVVVVVVVLK", "KKKKKKKKKKKK" },
		jellySq = { ".KKKKKKKKKKKK.", "KVWWVVVVVVVVLK", "KKKKKKKKKKKKKK" },
		tick = { "......KK.", ".....KGGK", "KK..KGGK.", "KGKKGGK..", ".KGGGK...", "..KGK....", "...K....." },
		cloud = { "..KKK.KK..", ".KWWWKWWK.", "KWWWWWWWWK", "KggggggggK", ".KKKKKKKK." },
		dot = { "WW.", "WWK", ".KK" },
		shard = { ".K.", "K~K", ".K." },
		star = { "...K...", "..KYK..", "KKKYKKK", "KYYYYYK", ".KYYYK.", ".KYKYK.", "..K.K.." },
		ticket = { "KKKKKKKKK", "KYYYYYYYK", "KYYYYYYYK", ".KYYYYYK.", "KYYYYYYYK", "KYYYYYYYK", "KKKKKKKKK" },
	},
	rtray = {
		donut = {
			"..KKKK..",
			".KPPPPK.",
			"KPPKKPPK",
			"KPKNNKPK",
			"KPKNNKPK",
			"KPPKKPPK",
			".KFFFFK.",
			"..KKKK..",
		},
		cookie = {
			"..KKKK..",
			".KBBBBK.",
			"KBBbBBBK",
			"KBBBBbBK",
			"KBbBBBBK",
			"KBBBbBBK",
			".KBBBBK.",
			"..KKKK..",
		},
		gummy = {
			"...KK...",
			"..KGGK..",
			"KKKGGKKK",
			"KGGGGGGK",
			".KGGGGK.",
			".KGGGGK.",
			".KGKKGK.",
			"..K..K..",
		},
		hole = {
			"..KKKK..",
			".KKKKKK.",
			"KKKKKKKK",
			"KKKKKKKK",
			"KKKKKKKK",
			"KKKKKKKK",
			".KKKKKK.",
			"..KKKK..",
		},
		crumb = {
			".B.b.",
			"bBbBb",
			".bBb.",
			"bB.Bb",
			".b..B",
		},
		sparkle = {
			"...W...",
			"...W...",
			"..WYW..",
			"WWYYYWW",
			"..WYW..",
			"...W...",
			"...W...",
		},
		miniTray = {
			"KKKKKKKKKKKK",
			"KggggggggggK",
			"KgNNNNNNNNgK",
			"KgNNNNNNNNgK",
			"KgNNNNNNNNgK",
			"KgNNNNNNNNgK",
			"KgNNNNNNNNgK",
			"KggggggggggK",
			"KKKKKKKKKKKK",
		},
		notch = { "WWWWWW", "WWWWWW" },
	},
	rsplash = {
		flaskBlue = {
			"...KKKK...",
			"...KAAK...",
			"...KAAK...",
			"...KKKK...",
			"...KWWK...",
			"..KWWWWK..",
			".KWWWWWWK.",
			".KAAAAAAK.",
			".KWWAAWWK.",
			".KWAAAAWK.",
			".KWWAAWWK.",
			".KWWWWWWK.",
			".KWWccWWK.",
			".KWccccWK.",
			".KccccccK.",
			".KccccccK.",
			"..KKKKKK..",
		},
		flaskOrange = {
			"...KKKK...",
			"...KAAK...",
			"...KAAK...",
			"...KKKK...",
			"...KWWK...",
			"..KWWWWK..",
			".KWWWWWWK.",
			".KAAAAAAK.",
			".KWAWWAWK.",
			".KWWAAWWK.",
			".KWAWWAWK.",
			".KWWWWWWK.",
			".KWWccWWK.",
			".KWccccWK.",
			".KccccccK.",
			".KccccccK.",
			"..KKKKKK..",
		},
		flaskGold = {
			"...KKKK...",
			"...KQqK...",
			"...KQqK...",
			"...KKKK...",
			"...KWWK...",
			"..KWWWWK..",
			".KWWWWWWK.",
			".KQQQqqqK.",
			".KQQQqqqK.",
			".KQQQqqqK.",
			".KQQQqqqK.",
			".KWWWWWWK.",
			".KWWccWWK.",
			".KWccccWK.",
			".KccccccK.",
			".KccccccK.",
			"..KKKKKK..",
		},
		squirter = { "...KK...", "..KAAK..", "..KAAK..", ".KAAAAK.", "KAAWAAAK", "KAAAAAAK", "KAAAAAAK", "KKKKKKKK" },
		splash = { "..C...C..", ".C..C..C.", "C.CCCCC.C", ".CCWWWCC.", "CCCCCCCCC" },
		drop = { "..C..", ".CCC.", "CCWC.", "CCCC.", ".CC.." },
		plug = { "KKKK", "KAAK", "KAAK", "KKKK" },
		star = { "...K...", "..KYK..", "KKKYKKK", "KYYYYYK", ".KYYYK.", ".KYKYK.", "..K.K.." },
		ticket = { "KKKKKKKKK", "KYYYYYYYK", "KYYYYYYYK", ".KYYYYYK.", "KYYYYYYYK", "KYYYYYYYK", "KKKKKKKKK" },
		ripple = { "..CCCCCCC..", ".C.......C.", "..CCCCCCC.." },
	},
	rtower = {
		head = { "..KKK..", ".KAAAK.", "KAWAWAK", "KAAAAAK", ".KAAAK.", "..KKK..", ".KAAAK." },
		arrow = { "..KKK..", "..KYK..", "KKKYKKK", "KYYYYYK", ".KYYYK.", "..KYK..", "...K..." },
		star = { "...K...", "..KYK..", "KKKYKKK", "KYYYYYK", ".KYYYK.", ".KYKYK.", "..K.K.." },
		ticket = { "KKKKKKKKK", "KYYYYYYYK", "KYYYYYYYK", ".KYYYYYK.", "KYYYYYYYK", "KYYYYYYYK", "KKKKKKKKK" },
		towerIcon = { "..KKK..", "..KTK..", ".KKTKK.", ".KTTTK.", ".KTbTK.", "KKTTTKK", "KTTbTTK", "KTTTTTK", "KKKKKKK" },
		pointer = { "..K..", ".KAK.", "KKKKK" },
		dust = { "W.W.W", ".W.W.", "W...W" },
		dots = { "W.W.W" },
	},
	rmole = {
		mole = MOLE,
		goldMole = recolour(MOLE, { K = "K", Y = "P", W = "W", O = "p", B = "Y", P = "R" }),
		cat = {
			".KK........KK.",
			".KgK......KgK.",
			"KKggKKKKKKggKK",
			"KggggggggggggK",
			"KgggKKgggKKggK",
			"KgggggPPgggggK",
			"KWWggggggggWWK",
			"KggggggggggggK",
			".KggggggggggK.",
			"..KKKKKKKKKK..",
		},
		holeBack = {
			"...KKKKKKKKKKKKKKKK...",
			"..KKKKKKKKKKKKKKKKKK..",
			".KKKKKKKKKKKKKKKKKKKK.",
			".KKKKKKKKKKKKKKKKKKKK.",
			"..KKKKKKKKKKKKKKKKKK..",
			"...KKKKKKKKKKKKKKKK...",
		},
		moundFront = {
			".KBBBBBBBBBBBBBBBBBBK.",
			"KBBbbbbbbbbbbbbbbbbBBK",
			".KbbbbbbbbbbbbbbbbbbK.",
			"..KKKKKKKKKKKKKKKKKK..",
		},
		dizzyA = { ".Y...Y...Y.", "YYY.YYY.YYY", ".Y...Y...Y." },
		dizzyB = { "..Y...Y...Y", ".YYY.YYY.YY", "..Y...Y...Y" },
		zzz = { "WWWW...", "..W....", ".W.....", "WWWW..." },
		star = { "...K...", "..KYK..", "KKKYKKK", "KYYYYYK", ".KYYYK.", ".KYKYK.", "..K.K.." },
		ticket = { "KKKKKKKKK", "KYYYYYYYK", "KYYYYYYYK", ".KYYYYYK.", "KYYYYYYYK", "KYYYYYYYK", "KKKKKKKKK" },
	},
}

-- { w, h } of a sprite in AP, or nil.
function DrawnSprites.size(sheet: string, name: string): (number?, number?)
	local rows = DrawnSprites.Sheets[sheet] and DrawnSprites.Sheets[sheet][name]
	if not rows then
		return nil, nil
	end
	return #rows[1], #rows
end

-- Draws a sprite as a Frame of crisp rects. props: ap (px per art pixel, default 3), remap ({ [letter]: letter | Color3 }, e.g. the
-- tier colour for `~`, or a dimmed look), and any property of the Frame (Position, AnchorPoint, ZIndex, Name, Parent).
function DrawnSprites.draw(parent: Instance?, sheet: string, name: string, props: { [string]: any }?): Frame
	local rows = DrawnSprites.Sheets[sheet] and DrawnSprites.Sheets[sheet][name]
	assert(rows, "no drawn sprite " .. sheet .. "." .. name)
	local p = props or {}
	local ap = p.ap or 3
	local remap = p.remap
	local zIndex = p.ZIndex or 1 -- the Game gui layers by global ZIndex, so every rect carries it, not only the root
	local w, h = #rows[1], #rows
	local root = Instance.new("Frame")
	root.Name = p.Name or name
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Active = false
	root.Size = UDim2.fromOffset(w * ap, h * ap)
	local function colourOf(ch: string): Color3?
		local v = if remap then remap[ch] else nil
		if typeof(v) == "Color3" then
			return v
		elseif type(v) == "string" then
			return DrawnSprites.Palette[v]
		end
		return DrawnSprites.Palette[ch]
	end
	-- runs, merged downwards: key "x:len:letter" -> the open run
	local open = {}
	local function flush(key: string, run: any)
		local c = colourOf(run.ch)
		if not c then
			return
		end
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.BackgroundColor3 = c
		f.ZIndex = zIndex
		f.Position = UDim2.fromOffset(run.x * ap, run.y0 * ap)
		f.Size = UDim2.fromOffset(run.len * ap, (run.y1 - run.y0 + 1) * ap)
		f.Parent = root
		open[key] = nil
	end
	for y = 0, h - 1 do
		local row = rows[y + 1]
		local seen = {}
		local x = 0
		while x < w do
			local ch = string.sub(row, x + 1, x + 1)
			if ch == "." then
				x += 1
			else
				local x2 = x
				while x2 < w and string.sub(row, x2 + 1, x2 + 1) == ch do
					x2 += 1
				end
				local key = x .. ":" .. (x2 - x) .. ":" .. ch
				seen[key] = true
				local run = open[key]
				if run and run.y1 == y - 1 then
					run.y1 = y
				else
					if run then
						flush(key, run)
					end
					open[key] = { x = x, len = x2 - x, ch = ch, y0 = y, y1 = y }
				end
				x = x2
			end
		end
		for key, run in open do
			if not seen[key] then
				flush(key, run)
			end
		end
	end
	for key, run in open do
		flush(key, run)
	end
	for key, value in p do
		if key ~= "ap" and key ~= "remap" and key ~= "Name" then
			root[key] = value
		end
	end
	root.Parent = parent
	return root
end

return DrawnSprites
