"""The retro arcade sprite sets (ticket arcade-retro-art, slice ART3; requirements R-0033 and R-0024).

Pixel art on the AP grid (1 AP = 3 px) in the 16-colour palette of docs/ui/arcade-retro-style.md, drawn with retrolib.py. Eleven sheets:
rhud (shared icons, pad icons, digits, bulbs, burst, keycaps), rsnake, rsnacks, rtoss, rrunner, rracers, rbricks, rbagel (one per game:
hero, items, hazards, effects and the dim stage tiles), rframes (station parts that are not stretched: coin door, goal slots, rails),
and the 9-slice images (station frames, strips, tabs, cards, ribbon). `SHEETS` and `IMAGES` are read by make_sheets.py.

Object sprites are 8 x 8 AP (24 px) unless the name says otherwise; the stage tiles are already dimmed 30 to 45 percent toward Void so
screens place them without tinting.
"""
import math
import random

from retrolib import Grid, dim, hi, lo, mix, notch, parse, rot90, slab, swap

M = lambda name, rows: (name, parse(rows, name))  # noqa: E731


def recolour(rows, table):
    return swap(rows, table)


# =========================================================================================================================== rhud
# Stat icons, 7 x 7 AP. One baseline: icons and digits sit at y = 3 AP in a 13 AP strip.
ICONS = {
    "iStar": ["...Y...", "...Y...", "YWYYYYY", ".YYYYY.", "..YYY..", ".YY.YY.", ".Y...Y."],
    "iClock": [".WWWWW.", "WWWKWWW", "WWWKWWW", "WWWKKWW", "WWWWWWW", "WWWWWWW", ".WWWWW."],
    "iFlame": ["...O...", "..OO...", "..OYO.O", ".OOYOOO", ".OYYYOO", ".OYYYO.", "..OOO.."],
    "iCrown": ["Y..Y..Y", "YY.Y.YY", "YYYYYYY", "YYYYYYY", "YRYYYRY", "YYYYYYY", "......."],
    "iBolt": ["...WW..", "..WW...", ".WW....", "WWWWWW.", "...WW..", "..WW...", ".W....."],
    "iCar": [".RRRRR.", "RRCCCRR", "RRRRRRR", "RRRRRRR", "KRRRRRK", "KK...KK", "......."],
    "iTrophy": ["YYYYYYY", "Y.WYY.Y", ".YYYYY.", "..YYY..", "...Y...", "..YYY..", ".YYYYY."],
    "iHeart": [".RR.RR.", "RRRRRRR", "RRRRRRR", ".RRRRR.", "..RRR..", "...R...", "......."],
    "iPadCyan": ["..WWW..", "..WCC..", "..WCC..", "..WCC..", "..WCC..", "..WCC..", "..CCC.."],
    "iPadRed": ["..WWW..", "..WRR..", "..WRR..", "..WRR..", "..WRR..", "..WRR..", "..RRR.."],
    "iFlag": ["TWWKK..", "TWWKK..", "TKKWW..", "TKKWW..", "T......", "T......", "T......"],
    "iTick": [".......", "......G", ".....GG", "G...GG.", "GG.GG..", ".GGG...", "..G...."],
    "iX": ["R.....R", ".R...R.", "..R.R..", "...R...", "..R.R..", ".R...R.", "R.....R"],
}

# Pad icons are drawn 8 x 8 and doubled (the approved mockup's "spr2"), so they are 16 AP = 48 px on the 105 x 60 px keycap.
PAD8 = {
    "padBolt": ["...YY...", "..YY....", ".YY.....", "YYYYYY..", "...YY...", "..YY....", ".YY.....", "YY......"],
    "padJump": ["........", "........", "...WW...", "..WWWW..", ".WW..WW.", "WW....WW", "........", "........"],
    "padLeft": ["...WW...", "..WW....", ".WW.....", "WW......", ".WW.....", "..WW....", "...WW...", "........"],
    "padMove": ["...WW...", "..WWWW..", "........", "WW....WW", "WW....WW", "........", "..WWWW..", "...WW..."],
}
PAD8["padRight"] = [r[::-1] for r in PAD8["padLeft"]]

# Extra icons: the intro hand and arrow, and the Leave X glyph (5 x 5).
EXTRA = {
    "hand": ["...SS...", "...SS...", "...SS.S.", ".S.SSSSS", ".SSSSSSS", "..SSSSSS", "..SSSSS.", "...SSS.."],
    "arrowR": ["....W...", "....WW..", "WWWWWWW.", "WWWWWWWW", "WWWWWWW.", "....WW..", "....W...", "........"],
    "x5": ["W...W", ".W.W.", "..W..", ".W.W.", "W...W"],
    "plus": [".....", "..W..", "..W..", "WWWWW", "..W..", "..W..", "....."],
}


def burst(size=21, points=8):
    """A square-cornered starburst for callouts (Close!, Smash!): 8 stepped points, Void outline, Paper face (tintable), shaded lower right."""
    g = Grid(size, size)
    c = (size - 1) / 2
    r_in, r_out = c * 0.62, c
    inside = Grid(size, size)
    for j in range(size):
        for i in range(size):
            dx, dy = i - c, j - c
            ang = math.atan2(dy, dx)
            lim = r_in + (r_out - r_in) * (0.5 + 0.5 * math.cos(points * ang)) ** 2
            if math.hypot(dx, dy) <= lim + 0.2:
                inside.put(i, j, "W")
    for j in range(size):
        for i in range(size):
            if not inside.get(i, j):
                continue
            edge = any(not inside.get(i + a, j + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            if edge:
                g.put(i, j, "K")
            else:
                g.put(i, j, mix("W", "K", 0.22) if (i - c) + (j - c) > c * 0.7 else "W")
    return g


def sparkle(arm=3):
    """A plus-shaped hit spark: Sun centre, Paper arms, 7 x 7 AP."""
    n = arm * 2 + 1
    g = Grid(n, n)
    for k in range(n):
        g.put(arm, k, "W")
        g.put(k, arm, "W")
    for a, b in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        g.put(arm + a, arm + b, "Y")
    g.put(arm, arm, "Y")
    return g


def digit_strip():
    """Digits 0 to 9 and + x : -, 5 x 7 AP glyphs with a hard 1 AP Void shadow, so 6 x 8 AP each. Paper, tintable (the shadow stays Void)."""
    out = []
    for ch in "0123456789+x:-!":
        g = Grid(6, 8)
        g.text(0, 0, ch, "W", "K")
        out.append(("d" + {"+": "Plus", "x": "Times", ":": "Colon", "-": "Dash", "!": "Bang"}.get(ch, ch), g))
    return out


def keycap(W, H, role, state, glyph=None):
    """The one control family: square body with a 1 AP corner notch, lit face, bright role rim, 3 AP skirt, hard shadow.
    State 'up', 'hover' (a Paper glint, 3 AP wide) or 'down' (face drops 2 AP, shadow gone). Port of the mockup's btnGrid()."""
    base = {"primary": "O", "cyan": "C", "quiet": mix("g", "N", 0.1), "close": "R"}[role]
    fc = mix(base, "N", 0.35 if state == "hover" else 0.5)

    def face(x, y, w, h):
        if y >= h - 3:
            return mix(base, "K", 0.62)
        if y == h - 4:
            return mix(base, "K", 0.38)
        if y <= 3:
            return mix(fc, "W", 0.16)
        return fc

    if state == "down":
        s = slab(W, H - 2, notch(1), lambda x, y, w, h: fc, hi_c=base, lo_c=lo(base), shadow=False)
        g = Grid(W, H)
        g.blit(s, 0, 2)
    else:
        g = slab(W, H, notch(1), face, hi_c=base, lo_c=lo(base))
    dy = 2 if state == "down" else 0
    if state == "hover":
        for x in (3, 4, 5):
            g.put(x, 1, "W")
    elif W > 12:
        g.put(3, 3 if state == "down" else 1, "W")
        g.put(4, 3 if state == "down" else 1, "W")
    if glyph:
        gw, gh = len(glyph[0]), len(glyph)
        g.spr((W - 1 - gw) // 2, (H - 3 - gh) // 2 + dy, glyph, mono="W")
    return g


def build_rhud():
    e = []
    for name, rows in ICONS.items():
        e.append(M(name, rows))
    for name, rows in EXTRA.items():
        e.append(M(name, rows))
    for name, rows in PAD8.items():
        e.append((name, parse(rows, name).scaled(2)))
    e.append(("burst", burst()))
    e.append(("sparkle", sparkle()))
    e += digit_strip()
    e.append(M("bulbOn", ["WYY", "YYY", "YOO"]))
    e.append(M("bulbOff", ["ggg", "gNN", "NNN"]))
    e.append(M("bulbOffDim", ["NNN", "NUU", "UUU"]))
    for state in ("up", "hover", "down"):
        e.append(("pad" + state.capitalize(), keycap(35, 20, "cyan", state)))
        e.append(("leave" + state.capitalize(), keycap(11, 11, "close", state, ["W...W", ".W.W.", "..W..", ".W.W.", "W...W"])))
    return e


# ========================================================================================================================== rsnake
def build_rsnake():
    head = ["..DDDD..", ".DGGGGD.", "DGGGGWKD", "DGGGGGGR", "DGGGGGGR", "DGGGGWKD", ".DGGGGD.", "..DDDD.."]
    body_a = [".DDDDDD.", "DGGGGGGD", "DGGDDGGD", "DGDGGDGD", "DGDGGDGD", "DGGDDGGD", "DGGGGGGD", ".DDDDDD."]
    body_b = [".DDDDDD.", "DGGGGGGD", "DGGYYGGD", "DGYGGYGD", "DGYGGYGD", "DGGYYGGD", "DGGGGGGD", ".DDDDDD."]
    tail = ["........", ".DDD....", "DGGGDD..", "DGGGGGDD", "DGGGGGDD", "DGGGDD..", ".DDD....", "........"]
    e = []
    # headings: the map above faces right; quarter turns give down, left, up
    rows = head
    for nm in ("headR", "headD", "headL", "headU"):
        e.append(M(nm, rows))
        rows = rot90(rows)
    rows = tail
    for nm in ("tailR", "tailD", "tailL", "tailU"):
        e.append(M(nm, rows))
        rows = rot90(rows)
    e.append(M("bodyA", body_a))
    e.append(M("bodyB", body_b))
    fruit = {
        "apple": ["...D....", "....D...", "..RRRRR.", ".RRWRRRR", ".RRRRRRR", ".RRRRRRR", "..RRRRR.", "...R.R.."],
        "orange": ["...DD...", "..DD....", ".OOOOOO.", "OOWOOOOO", "OOOOOOOO", "OOOOOOOO", ".OOOOOO.", "..OOOO.."],
        "cherry": ["....DD..", "...D..D.", "..D...D.", ".RR..RR.", "RWRR.WRR", "RRRR.RRR", ".RR..RR.", "........"],
        "grape": ["...D....", "..VVV...", ".VWVVV..", "..VVVV..", "..VVVV..", "...VV...", "........", "........"],
        "starFruit": ["...Y....", "...Y....", "YYYYYYY.", ".YYYYY..", "..YYY...", ".YY.YY..", ".Y...Y..", "........"],
        "goldApple": ["...D....", "....D...", "..YYYYY.", ".YYWYYYY", ".YYYYYYO", ".YYYYYYO", "..YOOOO.", "...Y.Y.."],
    }
    for nm, rows in fruit.items():
        e.append(M(nm, rows))
    # golden glow: a Sun frame of 12 AP that pulses behind the golden apple
    glow = Grid(12, 12)
    for k in range(12):
        for p in ((k, 0), (k, 11), (0, k), (11, k)):
            glow.put(*p, "Y" if k % 3 else "O")
    e.append(("goldGlow", glow))
    # the stone block wall (4 AP blocks, lit top-left, shaded bottom-right)
    block = Grid(4, 4)
    block.rect(0, 0, 4, 4, "g")
    block.rect(0, 0, 4, 1, mix("g", "W", 0.45))
    block.rect(0, 0, 1, 4, mix("g", "W", 0.45))
    block.rect(0, 3, 4, 1, mix("g", "K", 0.55))
    block.rect(3, 0, 1, 4, mix("g", "K", 0.55))
    e.append(("wallBlock", block))
    e.append(("wallBlockMoss", block.mapped(lambda c: mix(c, "D", 0.35))))
    # stage: grass checker tiles that continue the board's cell lattice (dim) and scenery
    ga, gb = mix("D", "K", 0.62), mix("D", "K", 0.74)
    for nm, c in (("grassA", ga), ("grassB", gb)):
        t = Grid(8, 8)
        t.rect(0, 0, 8, 8, c)
        t.put(4, 4, mix("G", "K", 0.7))
        e.append((nm, t))
    scen = {
        "bush": ["..DDDD..", ".DDGDDD.", "DDDDDGDD", "DGDDDDDD", "DDDDGDDD", ".DDDDDD.", "........", "........"],
        "tree": ["..GGGG..", ".GGDGGG.", "GGGGGDGG", "GDGGGGGG", ".GGDGGG.", "...TT...", "...TT...", "...TT..."],
        "mush": ["..RRRR..", ".RWRRWR.", "RRRRRRRR", "..SSSS..", "..SSSS..", "........", "........", "........"],
        "flower": [".P.", "PYP", ".P.", ".D.", ".D."],
        "rock": ["..gggg..", ".gWgggg.", "gggggggK", "KKKKKKKK"],
    }
    for nm, rows in scen.items():
        e.append((nm, dim(parse(rows, nm), 0.4)))
    return e


# ========================================================================================================================= rsnacks
def build_rsnacks():
    items = {
        "donut": ["..OOOO..", ".OPPPPO.", "OPPWPPPO", "OPP..PPO", "OPP..PPO", "OPPPPPPO", ".OPPPPO.", "..OOOO.."],
        "cookie": ["..TTTT..", ".TTSTTT.", "TSTTKTTT", "TTTTTTST", "TKTTSTTT", "TTSTTKTT", ".TTTTTT.", "..TTTT.."],
        "cupcake": ["...PP...", "..PPPP..", ".PPWPPP.", "PPPPPPPP", ".RRRRRR.", ".RWRWRW.", "..RRRR..", "........"],
        "pizza": ["OOOOOOOO", "OYRYYRYO", ".OYYYYO.", ".OYRYYO.", "..OYYO..", "..OYRO..", "...OO...", "...O...."],
        "icecream": ["..PPPP..", ".PWPPPP.", "PPPPPPPP", ".STSTST.", "..STST..", "..TSTS..", "...ST...", "....T..."],
        "donutGolden": ["..OOOO..", ".OYYYYO.", "OYYWYYYO", "OYY..YYO", "OYY..YYO", "OYYYYYYO", ".OYYYYO.", "..OOOO.."],
        "bowling": ["..BBBB..", ".BWWBBB.", "BWBBBKBB", "BBBBBBKB", "BBBBKBBB", "BBBBBBBB", ".BBBBBB.", "..BBBB.."],
        "stunSpark": ["...Y....", ".Y.YY..Y", "..YYYY..", "YYYYYYYY", "..YYYY..", ".Y.YY.Y.", "...Y....", "........"],
        "warn": ["...RR...", "...RR...", "..RRRR..", "..RWWR..", ".RRWWRR.", ".RRRRRR.", "RRRWWRRR", "RRRRRRRR"],
        # 16 x 8: the lawn mower hazard and the woven catching basket
        "mower": [
            ".K..............",
            ".KK.............",
            "..KK..RRRRRR....",
            "...KKRRRRRRRRR..",
            "...RRRRRWRRRRRR.",
            "...RRRRRRRRRRYY.",
            "..KKKK.RRR.KKKK.",
            "..KKKK.....KKKK.",
        ],
        "basket": [
            "T..............T",
            "TT............TT",
            "TT............TT",
            "SSSSSSSSSSSSSSSS",
            "TWTWTWTWTWTWTWTT",
            "TTWTWTWTWTWTWTWT",
            ".TTTTTTTTTTTTTT.",
            "..TTTTTTTTTTTT..",
        ],
    }
    e = [M(nm, rows) for nm, rows in items.items()]
    # basket when stunned: Violet cast on the weave
    e.append(("basketStun", parse(items["basket"], "basket").mapped(lambda c: mix(c, "V", 0.55))))
    # stage: candy-stripe wall on the dim side, checker floor on the field's floor line
    wall = Grid(8, 8)
    for y in range(8):
        for x in range(8):
            wall.put(x, y, mix("P", "K", 0.62) if ((x + y) // 2) % 2 else mix("W", "K", 0.7))
    e.append(("wallStripe", wall))
    for nm, c in (("floorA", mix("U", "W", 0.15)), ("floorB", mix("U", "K", 0.35))):
        t = Grid(6, 6)
        t.rect(0, 0, 6, 6, c)
        e.append((nm, t))
    return e


# ========================================================================================================================== rtoss
def build_rtoss():
    net = [
        ".WgWgWgWgWgWgWg.",
        "..gWgWgWgWgWgW..",
        "..WgWgWgWgWgWg..",
        "...gWgWgWgWgW...",
        "...WgWgWgWgWg...",
        "....gWgWgWgW....",
        ".....WgWgWg.....",
    ]
    idle = ["RRRRRRRRRRRRRRRR"] + net
    ball = parse(["..OOOO..", ".OOYKOO.", "OOOYKOOO", "KKKKKKKK", "OOOYKOOO", "OOOYKOOO", ".OOYKOO.", "..OOOO.."], "ball")
    e = [("hoop", parse(idle, "hoop"))]
    # swish frames: the ball drops through, the net stretches then springs back narrower
    s1 = Grid(16, 11)
    s1.blit(parse(idle, "hoop"), 0, 0)
    s1.blit(ball, 4, 1)
    s1.rect(0, 0, 16, 1, "R")
    e.append(("hoopSwish1", s1))
    s2 = Grid(16, 11)
    s2.rect(0, 0, 16, 1, "R")
    for j, r in enumerate(net[:4] + ["....gWgWgWgW....", ".....WgWgWg.....", "......gWgW......", ".......Wg......."]):
        s2.spr(0, 1 + j, [r])
    s2.blit(ball, 4, 3)
    e.append(("hoopSwish2", s2))
    s3 = Grid(16, 11)
    s3.rect(0, 0, 16, 1, "R")
    for j, r in enumerate(["..gWgWgWgWgWgW..", "...WgWgWgWgWg...", "....gWgWgWgW....", ".....WgWgWg....."]):
        s3.spr(0, 1 + j, [r])
    e.append(("hoopSwish3", s3))
    # backboard 18 x 14: Paper board, Void edge, Red target square, Steel brace
    bb = slab(18, 14, notch(1), lambda x, y, w, h: "W", hi_c="W", lo_c=mix("W", "K", 0.35))
    bb.rect(6, 5, 6, 5, "R")
    bb.rect(7, 6, 4, 3, "W")
    e.append(("backboard", bb))
    e.append(("ball", ball))
    e.append(M("ballSmall", [".OOO.", "OOKOO", "OKKKO", "OOKOO", ".OOO."]))
    e.append(M("flameTrail", ["....O...", "..O.OO.O", ".OOYOOOO", "OYYYOYYY", ".OOYOOOO", "..O.OO.O", "....O..."]))
    # stage: cage net over the sky and the wood floor, both dim
    n = Grid(8, 8)
    n.rect(0, 0, 8, 8, "N")
    for k in range(8):
        n.put(k, k, mix("C", "N", 0.55))
        n.put((8 - k) % 8, k, mix("C", "N", 0.55))
    e.append(("netTile", n))
    for nm, c in (("woodA", mix("T", "K", 0.45)), ("woodB", mix("T", "K", 0.62))):
        t = Grid(8, 4)
        t.rect(0, 0, 8, 4, c)
        t.rect(0, 3, 8, 1, mix("T", "K", 0.78))
        t.put(5, 1, mix("T", "K", 0.7))
        e.append((nm, t))
    crowd = Grid(24, 6)
    rnd = random.Random(4)
    for k in range(8):
        h = 3 + rnd.randint(0, 2)
        crowd.rect(k * 3, 6 - h, 3, h, mix("U", "K", 0.5))
        crowd.rect(k * 3 + 1, 6 - h - 1, 1, 1, mix("S", "K", 0.62))
    e.append(("crowd", crowd))
    return e


# ======================================================================================================================== rrunner
def build_rrunner():
    stand = ["..SSSS..", "..SKSS..", "..SSSS..", ".VVVVVV.", "SVVVVVVS", "..VVVV..", "..V..V..", ".VV..VV."]
    run1 = ["..SSSS..", "..SKSS..", "..SSSS..", ".VVVVVV.", "SVVVVV.S", "..VVVV..", ".VV..V..", "VV....VV"]
    run2 = ["..SSSS..", "..SKSS..", "..SSSS..", ".VVVVVV.", ".SVVVVS.", "..VVVV..", "..VV.V..", "..V...VV"]
    jump = ["..SSSS..", "S.SKSS.S", "SVSSSSVS", ".VVVVVV.", "..VVVV..", ".VV..VV.", ".V....V.", "........"]
    bonk = ["Y.SSSS.Y", ".SKSKSS.", "..SSSS..", ".VVVVVV.", "SVVVVVVS", "..VVVV..", "..V..V..", ".VV..VV."]
    e = [M("stand", stand), M("run1", run1), M("run2", run2), M("jump", jump), M("bonk", bonk)]
    e.append(M("token1", ["..YYYY..", ".YWWYYY.", "YWYYYYOY", "YWYYYYOY", "YWYYYYOY", "YYYYYYOY", ".YYYOOY.", "..YYYY.."]))
    e.append(M("token2", ["...YY...", "..YWYO..", "..YWYO..", "..YWYO..", "..YWYO..", "..YWYO..", "..YYOO..", "...YY..."]))
    e.append(M("token3", ["...YO...", "...YO...", "...YO...", "...YO...", "...YO...", "...YO...", "...YO...", "...YO..."]))
    e.append(M("crusher", ["gggggggg", "gWggggKg", "gggggggg", "RRYYRRYY", "RYYRRYYR", ".YR..YR.", ".Y....Y.", "........"]))
    drone = ["WWW..WWW", "..CCCC..", ".CCCCCC.", "CCRCCRCC", "CCCCCCCC", ".CCCCCC.", "C.C..C.C", "........"]
    e.append(M("droneBlue", drone))
    e.append(M("droneRed", swap(drone, {"C": "R", "R": "Y"})))
    e.append(M("doorOpen", ["TTTTTTTT", "TGGGGGGT", "TGGGGGGT", "TGGGGGGT", "TGGGGGGT", "TGGGGGGT", "TGGGGGGT", "TTTTTTTT"]))
    e.append(M("doorHalf", ["TTTTTTTT", "TKKGGKKT", "TKKGGKKT", "TKKGGKKT", "TKKGGKKT", "TKKGGKKT", "TKKGGKKT", "TTTTTTTT"]))
    e.append(M("doorShut", ["TTTTTTTT", "TKKKKKKT", "TKKKKKKT", "TKKRRKKT", "TKKRRKKT", "TKKKKKKT", "TKKKKKKT", "TTTTTTTT"]))
    e.append(M("checkpoint", ["TWKWKW..", "TKWKWK..", "TWKWKW..", "TKWKWK..", "T.......", "T.......", "T.......", "T......."]))
    e.append(M("platform", ["SSSSSSSS", "TTTTTTTT", "KKKKKKKK"]))
    e.append(M("dustPuff", ["........", "..g.....", ".gWg.g..", "gWWWgWg.", ".gWWWg..", "..gg.g..", "........", "........"]))
    # stage: moon surface bands, craters, a striped planet, a ridge and stars (dim)
    for nm, c in (("moonA", mix("g", "K", 0.35)), ("moonB", mix("g", "K", 0.62))):
        t = Grid(8, 3)
        t.rect(0, 0, 8, 3, c)
        t.rect(0, 0, 8, 1, mix(c, "W", 0.12))
        e.append((nm, t))
    e.append((("crater"), dim(parse(["..KKKKKK..", ".KggggggK.", "KggKKKKggK", ".KKKKKKKK."], "crater"), 0.35)))
    planet = Grid(16, 16)
    for j in range(16):
        for i in range(16):
            dx, dy = abs(i - 7.5), abs(j - 7.5)
            if dx + dy <= 10 and max(dx, dy) <= 7.5:
                planet.put(i, j, mix("V", "K", 0.3) if (j // 3) % 2 else mix("P", "K", 0.5))
    e.append(("planet", planet))
    ridge = Grid(56, 15)
    for x in range(56):
        m = 6 + abs(x % 28 - 14) // 2 + (3 if x % 56 < 28 else 0)
        ridge.rect(x, 15 - m, 1, m, mix("U", "K", 0.2))
    e.append(("ridge", ridge))
    sky = Grid(64, 24)
    rnd = random.Random(11)
    for k in range(18):
        sky.put(rnd.randrange(64), rnd.randrange(24), "C" if k % 3 == 0 else "W")
    e.append(("stars", dim(sky, 0.25)))
    return e


# ======================================================================================================================== rracers
def build_rracers():
    car = ["..RRRR..", ".RRWWRR.", "RRRRRRRR", "RRRRRRRR", "KRYYYYRK", "KKRRRRKK", "KKK..KKK", "........"]
    e = []
    for nm, c in (("carRed", "R"), ("carCyan", "C"), ("carLime", "G"), ("carViolet", "V")):
        e.append(M(nm, swap(car, {"R": c})))
    # crash flash, boost chevrons and the exhaust puff
    e.append(M("crash", ["Y..YY..Y", ".Y.OO.Y.", "..YOOY..", "YOOWWOOY", "YOOWWOOY", "..YOOY..", ".Y.OO.Y.", "Y..YY..Y"]))
    e.append(M("boost", ["...YY...", "..YYYY..", ".YY..YY.", "........", "...YY...", "..YYYY..", ".YY..YY.", "........"]))
    e.append(M("exhaust", ["........", "........", "..g..g..", ".gWggWg.", "..g..g..", "........", "........", "........"]))
    e.append(M("pine", ["...G...", "..GGG..", ".GGDGG.", "..GGG..", ".GGGDGG", "...T...", "...T..."]))
    e.append(M("post", ["WW", "WR", "WW", "WR", "WW", "WR", "WW", "WR"]))
    e.append(M("rock", ["..gggg..", ".gWgggg.", "gggggggK", "KKKKKKKK"]))
    e.append(M("kerbA", ["RRRRWWWW", "RRRRWWWW"]))
    e.append(M("kerbB", ["WWWWRRRR", "WWWWRRRR"]))
    e.append(M("roadDash", ["WW", "WW", "WW", "WW"]))
    e.append(M("finishBanner", ["KWKWKWKWKWKWKWKWKWKWKWKW", "WKWKWKWKWKWKWKWKWKWKWKWK", "KWKWKWKWKWKWKWKWKWKWKWKW", "WKWKWKWKWKWKWKWKWKWKWKWK"]))
    # stage: roadside grass bands and a hill silhouette tile (dim)
    for nm, c in (("grassBandA", mix("D", "K", 0.5)), ("grassBandB", mix("D", "K", 0.65))):
        t = Grid(8, 4)
        t.rect(0, 0, 8, 4, c)
        e.append((nm, t))
    hills = Grid(34, 9)
    for x in range(34):
        m = 3 + abs(x % 34 - 17) // 3
        hills.rect(x, 9 - m, 1, m, mix("U", "K", 0.3))
    e.append(("hills", hills))
    for nm, rows in (("pineDim", ["...G...", "..GGG..", ".GGDGG.", "..GGG..", ".GGGDGG", "...T...", "...T..."]),):
        e.append((nm, dim(parse(rows, nm), 0.4)))
    return e


# ======================================================================================================================= rbricks
def build_rbricks():
    e = []
    names = {"R": "brickRed", "O": "brickOrange", "Y": "brickYellow", "G": "brickGreen", "C": "brickCyan", "P": "brickPink", "V": "brickViolet"}
    for L, nm in names.items():
        e.append(M(nm, ["W" + L * 7, L * 7 + "K", L * 7 + "K", "KKKKKKKK"]))
    e.append(M("brickSteel", ["W" + "g" * 7, "gYggggYK", "g" * 7 + "K", "KKKKKKKK"]))
    e.append(M("brickSteelHit", ["W" + "g" * 7, "gYgKgggK", "gggKKgg" + "K", "KKKKKKKK"]))
    e.append(M("brickBoom", ["WRRRRRRR", "RROORRRK", "RRROORRK", "KKKKKKKK"]))
    e.append(M("brickWide", ["W" + "B" * 15, "B" * 15 + "K", "B" * 15 + "K", "K" * 16]))
    e.append(M("ball", ["WWW", "WWY", "WYY"]))
    e.append(M("paddleCyan", [".WWWWWWWWWWWWWW.", "CCCCCCCCCCCCCCCC", ".BBBBBBBBBBBBBB."]))
    e.append(M("paddleRed", [".WWWWWWWWWWWWWW.", "RRRRRRRRRRRRRRRR", ".KKKKKKKKKKKKKK."]))
    for k, c in enumerate("WYORP", 1):
        e.append(M("trail%d" % k, [c * 3] * 3))
    e.append(("smashStar", burst(15)))
    e.append(M("shard", ["WW", "WY"]))
    # stage: the field's own brick rows continue across the whole screen, dim, same grid
    for L, nm in names.items():
        g = parse(["W" + L * 7, L * 7 + "K", L * 7 + "K", "KKKKKKKK"], nm)
        e.append((nm.replace("brick", "wall"), dim(g, 0.68)))
    return e


# ======================================================================================================================== rbagel
def build_rbagel():
    bagel = ["..SSSS..", ".SSTTSS.", "SSTKKTSS", "STKKKKTS", "STKKKKTS", "SSTKKTSS", ".SSTTSS.", "..SSSS.."]
    sesame = ["..SSSS..", ".SWTTWS.", "SSTKKTSS", "STKKKKTS", "STKKKKTS", "SSTKKTWS", ".SWTTSS.", "..SSSS.."]
    e = [M("bagel", bagel), M("bagelSesame", sesame)]
    e.append(M("paddleCyanH", ["WWWWWWWWWWWWWWWW", "CCCCCCCCCCCCCCCC", "BBBBBBBBBBBBBBBB"]))
    e.append(M("paddleRedH", ["WWWWWWWWWWWWWWWW", "RRRRRRRRRRRRRRRR", "KKKKKKKKKKKKKKKK"]))
    e.append(M("paddleCyanV", ["WCB"] * 16))
    e.append(M("paddleRedV", ["WRK"] * 16))
    e.append(("smashStar", burst(15)))
    e.append(("hitSpark", sparkle(2)))
    # stage: the table top itself (air holes, dashed centre line, goal slots, crease arcs, corner marks)
    t = Grid(8, 8)
    t.rect(0, 0, 8, 8, mix("B", "N", 0.62))
    for y, xs in ((1, (0, 4)), (5, (2, 6))):
        for x in xs:
            t.put(x, y, mix("C", "N", 0.55))
    e.append(("tableTile", t))
    e.append(M("centerDash", ["WW", "WW"]))
    e.append(M("cornerMark", ["RR", "RR"]))
    goal = Grid(3, 16)
    goal.rect(0, 0, 3, 16, "K")
    goal.rect(0, 0, 3, 1, "R")
    goal.rect(0, 15, 3, 1, "R")
    e.append(("goalSlotL", goal))
    e.append(("goalSlotR", goal.flipped()))
    arc = Grid(12, 25)
    for j in range(25):
        for i in range(12):
            d = math.hypot(i + 0.5, j - 12)
            if abs(d - 12) < 0.75 and (i + j) % 4 < 3:
                arc.put(i, j, "R")
    e.append(("creaseL", arc))
    e.append(("creaseR", arc.flipped()))
    return e


# ======================================================================================================================= rframes
def build_rframes():
    """Station parts that cannot be stretched: the coin door, the gauge tile, rivets and a cabinet crest holder."""
    e = []
    door = Grid(14, 10)
    door.rect(0, 0, 14, 10, "K")
    door.rect(1, 1, 12, 8, mix("U", "K", 0.3))
    door.rect(3, 3, 8, 1, "Y")
    door.rect(6, 5, 2, 3, "R")
    e.append(("coinDoor", door))
    e.append(M("gaugeTile", ["YYRRKK"]))
    e.append(("gaugeTileDim", dim(parse(["YYRRKK"], "gaugeTile"), 0.3)))
    e.append(M("rivet", ["gW", "Kg"]))
    return e


# ============================================================================================================== 9-slice images
def frame_grid(kind, s, t, b, stripe=False):
    """A station frame as a 9-slice image (2s+1) x (t+b+1) AP with a clear centre. Every band is uniform along its edge, so stretching
    the centre row or column is invisible. kind: cabinet, hoop, rig, table. stripe=True draws only the identity-colour stripe, in grey
    0.6, to be tinted with ImageColor3 (0.6 x colour is the darkened identity colour of the mockup)."""
    W, H = 2 * s + 1, t + b + 1
    g = Grid(W, H)
    x0, x1, y0, y1 = s, W - s - 1, t, H - b - 1
    dark = mix("U", "K", 0.55)
    lip = mix("U", "W", 0.3)
    steel_lit = mix("g", "W", 0.5)
    for y in range(H):
        for x in range(W):
            dx = x0 - x if x < x0 else (x - x1 if x > x1 else 0)
            dy = y0 - y if y < y0 else (y - y1 if y > y1 else 0)
            d = max(dx, dy)
            if d == 0:
                continue
            on_side = dx >= dy
            edge_n = s if on_side else (t if y < y0 else b)  # thickness of the band this cell is in
            c = None
            if kind in ("cabinet", "rig"):
                if on_side:
                    if d >= s - 1:
                        c = lip
                    elif d >= s - 3:
                        c = "STRIPE"
                    elif d == 3:
                        c = "U"
                    else:
                        c = dark if d >= 2 else "K"
                else:
                    c = lip if d == edge_n else ("U" if (kind == "rig" and y > y1 and d == edge_n - 1) else ("K" if d == 1 else dark))
            elif kind == "hoop":
                if on_side:
                    c = {s: "K", s - 1: steel_lit, s - 2: "g", s - 3: "g", s - 4: mix("g", "K", 0.45)}.get(d, dark if d >= 2 else "K")
                else:
                    c = steel_lit if d == edge_n else ("K" if d == 1 else "g")
            else:  # table
                c = mix("T", "W", 0.35) if d == edge_n else ("T" if d == edge_n - 1 else mix("T", "K", 0.35))
            if stripe:
                g.put(x, y, "#999999" if c == "STRIPE" else None)
            else:
                g.put(x, y, dark if c == "STRIPE" else c)
    for p in ((0, 0), (W - 1, 0), (0, H - 1), (W - 1, H - 1)):
        g.put(*p, None)
    return g


def strip_grid(edge, side=None):
    """A 13 AP tall strip. edge 'top' (lip on the bottom row, facing the field) or 'bottom' (lip on the top row). side 'l' or 'r' cuts
    the staircase corner at the end that points toward the field's corner."""
    W = 9 if side else 3
    g = Grid(W, 13)
    face, lipc, shc = mix("U", "K", 0.55), mix("U", "W", 0.3), mix("U", "K", 0.25)
    top = edge == "top"
    g.rect(0, 0, W, 13, face)
    g.rect(0, 12 if top else 0, W, 1, lipc)
    g.rect(0, 11 if top else 1, W, 1, shc)
    if side:
        for j in range(3):
            for i in range(3 - j):
                x = W - 1 - i if side == "l" else i
                y = 12 - j if top else j
                g.put(x, y, lipc if i + j == 2 else None)
    return g


def card_grid(W=15, H=15):
    """The notched intro card: dark body, lit lip, 2 AP corner notch (9-slice, slice 5 AP)."""
    return slab(
        W,
        H,
        notch(2),
        lambda x, y, w, h: mix("U", "K", 0.55),
        hi_c=mix("U", "W", 0.3),
        lo_c=mix("U", "K", 0.75),
    )


def ribbon_grid():
    """The notched ribbon for Flash words: swallowtail ends, near-Paper face to be tinted with ImageColor3 (9-slice, slice 5 AP)."""
    W, H = 15, 9

    def inside(x, y, w, h):
        dx = min(x, w - 1 - x)
        return not (dx < 3 and abs(y - h // 2) <= 2 - dx)

    return slab(W, H, inside, lambda x, y, w, h: "#E6E6E6", hi_c="#FFFFFF", lo_c="#999999")


def ring_frame():
    """Turn ring: a square frame (17 AP) with a 3 AP border; the 12 bulbs are placed by code and the seconds go inside."""
    W = 17
    g = Grid(W, W)
    s = slab(W, W, notch(1), lambda x, y, w, h: mix("U", "K", 0.55), hi_c=mix("U", "W", 0.3), lo_c="K")
    g.blit(s, 0, 0)
    for j in range(3, W - 4):
        for i in range(3, W - 4):
            g.put(i, j, None)
    return g


def build_images():
    """name -> (Grid, slice [x0, y0, x1, y1] in px or None)."""
    img = {}
    A = 3

    def put(name, g, sl_ap=None):
        sl = None
        if sl_ap:
            l, t, r, b = sl_ap  # border widths in AP: left, top, right, bottom
            sl = [l * A, t * A, (g.w - r) * A, (g.h - b) * A]
        img[name] = (g, sl)

    for kind, s, t, b, nm in (
        ("cabinet", 7, 2, 2, "frameCabinet"),
        ("cabinet", 7, 2, 8, "frameCabinetTall"),
        ("hoop", 7, 2, 2, "frameHoop"),
        ("rig", 7, 2, 4, "frameRig"),
        ("table", 3, 3, 3, "frameTable"),
    ):
        put(nm, frame_grid(kind, s, t, b), (s, t, s, b))
        if kind in ("cabinet", "rig"):
            put(nm + "Stripe", frame_grid(kind, s, t, b, stripe=True), (s, t, s, b))
    put("barTop", strip_grid("top"), (1, 6, 1, 6))
    put("barBottom", strip_grid("bottom"), (1, 6, 1, 6))
    for e in ("top", "bottom"):
        for sd in ("l", "r"):
            put("tab%s%s" % (e.capitalize(), sd.upper()), strip_grid(e, sd), (4, 6, 4, 6))
    put("introCard", card_grid(), (5, 5, 5, 5))
    put("ribbon", ribbon_grid(), (5, 4, 5, 4))
    put("ringFrame", ring_frame(), (4, 4, 4, 4))
    for role, nm in (("primary", "Primary"), ("quiet", "Quiet"), ("close", "Close")):
        for state in ("up", "hover", "down"):
            put("key%s%s" % (nm, state.capitalize()), keycap(15, 15, role, state), (5, 7, 5, 6))
    return img


SHEETS = {
    "rhud": build_rhud,
    "rsnake": build_rsnake,
    "rsnacks": build_rsnacks,
    "rtoss": build_rtoss,
    "rrunner": build_rrunner,
    "rracers": build_rracers,
    "rbricks": build_rbricks,
    "rbagel": build_rbagel,
    "rframes": build_rframes,
}
