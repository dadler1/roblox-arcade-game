"""Sprites for the arcade games, one sheet per family (docs/ui/games-asset-list.md): balls, snake, snacks, runner, racers.
Each SHEETS entry is a list of (name, function returning a PIL image). make_sheets packs them left to right in 1024 px wide rows.
"""
from stickerlib import *


def cut(a, b):
    return ImageChops.subtract(a, b)


# ---------------------------------------------------------------------------------------------------------------- balls
def bagel(sesame=False):
    s = Sprite(outline=4.5)
    ring = cut(s.circle(64, 64, 52), s.circle(64, 64, 17))
    s.part(ring, (226, 150, 78))
    top = cut(s.circle(64, 60, 44), s.circle(64, 62, 21))
    s.part(top, (246, 186, 110), outline=0, gloss=False)
    s.detail(s.circle(64, 64, 17), INK, 90)
    for x, y, r in ((30, 50, 5), (48, 24, -30), (84, 26, 30), (98, 52, 70), (96, 84, 100), (30, 80, -80), (64, 100, 90)):
        s.detail(s.ellipse(x - 5, y - 2.5, 10, 5), CREAM, 230)
    s.shine(34, 24, 28, 12, 150)
    return s.finish()


def paddle(color):
    s = Sprite(128, 48, outline=4)
    s.part(s.rrect(6, 8, 116, 30, 14), color)
    s.detail(s.rrect(18, 15, 92, 6, 3), WHITE, 150)
    s.part(s.rrect(52, 14, 24, 18, 6), darken(color, 0.4), outline=0, flat=True)
    return s.finish()


def ball(color=CREAM, lines=False):
    s = Sprite(outline=4.5)
    s.part(s.circle(64, 64, 48), color)
    if lines:
        d = darken(color, 0.62)
        s.detail(s.line([(16, 64), (112, 64)], 4), d)
        s.detail(s.line([(64, 16), (64, 112)], 4), d)
        s.detail(s.mask(lambda dr: dr.arc([u(-20), u(16), u(44), u(112)], 300, 60, fill=255, width=u(4))), d)
        s.detail(s.mask(lambda dr: dr.arc([u(84), u(16), u(148), u(112)], 120, 240, fill=255, width=u(4))), d)
        s.shine(36, 26, 24, 14, 150)
    return s.finish()


def brick(color, icon=None):
    s = Sprite(96, 52, outline=3.5)
    s.part(s.rrect(4, 4, 88, 40, 9), color)
    s.detail(s.rrect(10, 9, 76, 6, 3), WHITE, 120)
    if icon == "multi":
        for x in (28, 48, 68):
            s.part(s.circle(x, 25, 7), CREAM, outline=2, flat=False, gloss=False)
    elif icon == "wide":
        s.part(s.poly([(14, 25), (26, 15), (26, 35)]), CREAM, outline=2, gloss=False)
        s.part(s.poly([(82, 25), (70, 15), (70, 35)]), CREAM, outline=2, gloss=False)
        s.detail(s.line([(28, 25), (68, 25)], 6), CREAM)
    elif icon == "boom":
        s.part(s.star(48, 25, 18, 8, n=8, rot=-90), SUN, outline=2, gloss=False)
    return s.finish()


def hoop():
    s = Sprite(128, 96, outline=4)
    for i in range(7):
        x = 22 + i * 14
        s.detail(s.line([(x, 28), (36 + i * 9, 88)], 4), WHITE, 230)
    for y in (46, 64, 80):
        inset = 8 + (y - 28) * 0.28
        s.detail(s.line([(24 + inset, y), (104 - inset, y)], 4), WHITE, 200)
    s.part(s.rrect(8, 16, 112, 16, 8), CORAL, outline=4)
    return s.finish()


def backboard():
    s = Sprite(96, 128, outline=4.5)
    s.part(s.rrect(6, 6, 84, 116, 14), mix(VIOLET, WHITE, 0.15))
    s.part(s.rrect(22, 50, 52, 46, 8), CORAL, outline=3, gloss=False)
    s.detail(s.rrect(30, 58, 36, 30, 4), mix(VIOLET, WHITE, 0.15), 255)
    return s.finish()


# ---------------------------------------------------------------------------------------------------------------- snake
def snake_head():
    s = Sprite(outline=4.5)
    s.part(s.rrect(10, 14, 108, 100, 40), LIME)
    s.part(s.circle(84, 44, 15), WHITE, outline=2.5, gloss=False)
    s.part(s.circle(84, 84, 15), WHITE, outline=2.5, gloss=False)
    s.detail(s.circle(90, 44, 8), INK)
    s.detail(s.circle(90, 84, 8), INK)
    s.detail(s.circle(93, 41, 3), WHITE)
    s.detail(s.circle(93, 81, 3), WHITE)
    s.detail(s.ellipse(100, 58, 18, 12), CORAL, 255)
    return s.finish()


def snake_body(dark=False):
    s = Sprite(outline=4.5)
    c = (46, 214, 110) if dark else LIME
    s.part(s.rrect(8, 8, 112, 112, 38), c)
    s.part(s.rrect(30, 30, 68, 68, 22), lighten(c, 0.18), outline=0, flat=True)
    s.detail(s.rrect(26, 22, 42, 12, 6), WHITE, 120)
    return s.finish()


def snake_tail():
    s = Sprite(outline=4.5)
    s.part(s.poly([(10, 64), (112, 14), (112, 114)]), (46, 214, 110))
    return s.finish()


def fruit_apple(color=CORAL, leaf=True):
    s = Sprite(outline=4.5)
    s.part(s.circle(46, 74, 36), color)
    s.part(s.circle(82, 74, 36), color, outline=0)
    s.part(s.rrect(44, 44, 40, 60, 20), color, outline=0, gloss=False)
    s.detail(s.line([(64, 40), (70, 14)], 7), BROWN)
    if leaf:
        s.part(s.poly([(70, 24), (104, 10), (96, 40)]), LEAF, outline=3)
    s.shine(34, 58, 18, 22, 190)
    return s.finish()


def fruit_cherry():
    s = Sprite(outline=4.5)
    s.detail(s.line([(38, 86), (64, 22), (92, 86)], 5), (60, 120, 50))
    s.part(s.circle(38, 94, 24), CORAL_DEEP)
    s.part(s.circle(92, 94, 24), CORAL_DEEP)
    s.part(s.poly([(64, 20), (100, 8), (92, 38)]), LEAF, outline=3)
    s.shine(28, 82, 10, 14, 200)
    s.shine(82, 82, 10, 14, 200)
    return s.finish()


def fruit_grape():
    s = Sprite(outline=4.5)
    for i, (x, y) in enumerate(((40, 56), (66, 52), (92, 56), (50, 80), (80, 80), (64, 102))):
        s.part(s.circle(x, y, 20), PURPLE if i % 2 == 0 else mix(PURPLE, MAGENTA, 0.35), outline=3)
    s.part(s.poly([(64, 34), (96, 8), (100, 30)]), LEAF, outline=3)
    s.detail(s.line([(64, 36), (64, 20)], 6), BROWN)
    return s.finish()


def fruit_orange():
    s = Sprite(outline=4.5)
    s.part(s.circle(64, 70, 46), ORANGE)
    s.part(s.poly([(64, 26), (92, 10), (86, 34)]), LEAF, outline=3)
    s.shine(36, 44, 22, 14, 190)
    return s.finish()


def fruit_star():
    s = Sprite(outline=4.5)
    s.part(s.star(64, 66, 54, 26), SUN)
    s.part(s.star(64, 66, 34, 17), PEACH, outline=0, gloss=False)
    s.shine(38, 40, 18, 10, 190)
    return s.finish()


# --------------------------------------------------------------------------------------------------------------- snacks
def donut(golden=False):
    s = Sprite(outline=4.5)
    dough = (222, 150, 80) if not golden else GOLD_DEEP
    icing = PINK if not golden else GOLD
    s.part(cut(s.circle(64, 68, 52), s.circle(64, 68, 16)), dough)
    s.part(cut(s.circle(64, 62, 46), s.circle(64, 64, 20)), icing, outline=3)
    s.detail(s.circle(64, 68, 16), INK, 70)
    for x, y, ang, c in ((36, 44, 30, CYAN), (60, 28, 100, SUN), (90, 40, 60, LIME), (98, 66, 10, CREAM), (84, 92, 110, SUN), (36, 82, 70, CREAM), (60, 98, 20, CYAN)):
        s.detail(s.line([(x - 6, y), (x + 6, y + 2)], 5), c)
    s.shine(30, 30, 30, 12, 150)
    return s.finish()


def cookie():
    s = Sprite(outline=4.5)
    s.part(s.circle(64, 64, 50), (222, 170, 100))
    for x, y in ((46, 44), (84, 50), (60, 72), (92, 84), (38, 80), (70, 98)):
        s.part(s.ellipse(x - 8, y - 6, 16, 13), BROWN, outline=0, flat=True)
    s.shine(34, 26, 26, 12, 150)
    return s.finish()


def cupcake():
    s = Sprite(outline=4.5)
    s.part(s.poly([(24, 66), (104, 66), (92, 118), (36, 118)]), CORAL_DEEP)
    for x in (44, 64, 84):
        s.detail(s.line([(x - 4, 72), (x + (0 if x == 64 else (3 if x > 64 else -3)), 112)], 4), darken(CORAL_DEEP, 0.3), 160)
    s.part(s.ellipse(14, 44, 100, 40), PINK)
    s.part(s.ellipse(30, 22, 68, 36), PINK, outline=3.5)
    s.part(s.ellipse(46, 8, 36, 26), lighten(PINK, 0.2), outline=3.5)
    s.part(s.circle(64, 10, 9), RED, outline=3, gloss=True)
    return s.finish()


def pizza():
    s = Sprite(outline=4.5)
    s.part(s.poly([(64, 118), (10, 30), (118, 30)]), SUN)
    s.part(s.rrect(8, 14, 112, 24, 12), (222, 150, 80))
    for x, y, r in ((54, 52, 10), (80, 56, 9), (64, 80, 9)):
        s.part(s.circle(x, y, r), CORAL_DEEP, outline=2.5, gloss=False)
    return s.finish()


def icecream():
    s = Sprite(outline=4.5)
    s.part(s.poly([(34, 66), (94, 66), (64, 122)]), (226, 170, 96))
    s.detail(s.line([(48, 74), (72, 100)], 4), BROWN, 160)
    s.detail(s.line([(80, 74), (56, 100)], 4), BROWN, 160)
    s.part(s.circle(64, 46, 36), PINK)
    s.part(s.circle(44, 62, 22), PINK, outline=0)
    s.part(s.circle(84, 62, 22), PINK, outline=0)
    s.part(s.circle(64, 12, 9), RED, outline=3)
    s.shine(40, 26, 20, 12, 190)
    return s.finish()


def bowling():
    s = Sprite(outline=4.5)
    s.part(s.circle(64, 64, 52), mix(PURPLE, INK, 0.45))
    for x, y in ((50, 36), (74, 32), (64, 58)):
        s.part(s.circle(x, y, 7), INK, outline=0, flat=True)
    s.shine(32, 30, 24, 14, 150)
    return s.finish()


def mower():
    s = Sprite(outline=4.5)
    s.part(s.rrect(14, 48, 92, 46, 12), CORAL_DEEP)
    s.part(s.rrect(24, 54, 52, 14, 6), CORAL, outline=0, flat=True)
    s.detail(s.line([(96, 56), (118, 22)], 7), (190, 196, 214))
    s.detail(s.line([(108, 22), (124, 22)], 8), INK)
    s.part(s.circle(34, 100, 16), INK, outline=3, gloss=False)
    s.part(s.circle(88, 100, 16), INK, outline=3, gloss=False)
    s.detail(s.circle(34, 100, 6), (190, 196, 214))
    s.detail(s.circle(88, 100, 6), (190, 196, 214))
    s.part(s.poly([(18, 96), (30, 86), (42, 96), (54, 86), (66, 96), (78, 86), (90, 96)]), SUN, outline=0, flat=True)
    return s.finish()


# --------------------------------------------------------------------------------------------------------------- runner
def runner(pose):
    s = Sprite(96, 128, outline=4.5)
    skin = PEACH
    # legs
    if pose == "run1":
        legs = [((40, 84), (26, 118)), ((56, 84), (74, 112))]
    elif pose == "run2":
        legs = [((40, 84), (62, 116)), ((56, 84), (40, 108))]
    elif pose == "jump":
        legs = [((40, 84), (28, 104)), ((56, 84), (76, 98))]
    elif pose == "bonk":
        legs = [((40, 84), (32, 118)), ((56, 84), (68, 118))]
    else:
        legs = [((40, 84), (36, 118)), ((56, 84), (60, 118))]
    for a, b in legs:
        s.part(s.line([a, b], 14), VIOLET, outline=3.5, gloss=False)
        s.part(s.ellipse(b[0] - 11, b[1] - 6, 24, 14), CORAL, outline=3, gloss=False)
    s.part(s.rrect(26, 48, 44, 44, 16), CORAL)
    arms = {"run1": ((26, 58), (10, 74), (70, 58), (88, 50)), "run2": ((26, 58), (12, 50), (70, 58), (86, 76)), "jump": ((26, 58), (8, 36), (70, 58), (88, 36)), "bonk": ((26, 58), (8, 78), (70, 58), (90, 78))}.get(pose, ((26, 58), (14, 82), (70, 58), (84, 82)))
    s.part(s.line([arms[0], arms[1]], 11), skin, outline=3, gloss=False)
    s.part(s.line([arms[2], arms[3]], 11), skin, outline=3, gloss=False)
    s.part(s.circle(48, 30, 26), skin)
    s.part(s.rrect(20, 6, 56, 20, 10), SUN, outline=3.5)
    s.part(s.rrect(52, 16, 34, 10, 5), darken(SUN, 0.15), outline=2.5, gloss=False)
    ex = 56 if pose != "bonk" else 54
    if pose == "bonk":
        s.detail(s.line([(48, 26), (56, 34)], 4), INK)
        s.detail(s.line([(56, 26), (48, 34)], 4), INK)
    else:
        s.detail(s.circle(ex, 32, 4.5), INK)
        s.detail(s.circle(ex + 1.5, 30, 1.6), WHITE)
    return s.finish()


def token(tier):
    s = Sprite(outline=4.5)
    cols = {1: ((205, 140, 90), (160, 96, 56)), 2: ((214, 220, 236), (150, 158, 184)), 3: (GOLD, GOLD_DEEP)}[tier]
    s.part(s.circle(64, 64, 50), cols[0])
    s.part(s.circle(64, 64, 36), cols[1], outline=0, gloss=False, flat=True)
    s.part(s.star(64, 65, 25, 11), cols[0], outline=0, gloss=False, flat=True)
    return s.finish()


def crusher():
    s = Sprite(128, 96, outline=4.5)
    s.part(s.rrect(6, 6, 116, 62, 10), (120, 124, 148))
    for i in range(6):
        s.detail(s.poly([(10 + i * 20, 8), (26 + i * 20, 8), (10 + i * 20, 62), (-6 + i * 20, 62)]), SUN, 200)
    for i in range(6):
        s.part(s.poly([(12 + i * 19, 68), (30 + i * 19, 68), (21 + i * 19, 92)]), (220, 224, 240), outline=3, gloss=False)
    return s.finish()


def drone(color=SKY):
    s = Sprite(outline=4.5)
    s.part(s.ellipse(10, 54, 108, 14), (190, 196, 214), outline=3, gloss=False)
    s.part(s.circle(64, 76, 40), color)
    s.part(s.circle(64, 74, 20), WHITE, outline=3, gloss=False)
    s.detail(s.circle(68, 74, 11), INK)
    s.detail(s.circle(72, 70, 3.5), WHITE)
    s.part(s.rrect(54, 22, 20, 18, 5), (190, 196, 214), outline=3, gloss=False)
    return s.finish()


def door():
    s = Sprite(96, 128, outline=4.5)
    s.part(s.rrect(6, 18, 84, 104, 30), VIOLET)
    s.part(s.rrect(18, 32, 60, 90, 22), darken(MINT, 0.5), outline=0, flat=True)
    s.part(s.rrect(12, 4, 72, 24, 8), MINT, outline=3.5)
    s.detail(s.line([(28, 16), (68, 16)], 6), INK)
    s.part(s.circle(66, 80, 5), SUN, outline=2, gloss=False)
    return s.finish()


def checkpoint():
    s = Sprite(96, 128, outline=4.5)
    s.part(s.rrect(20, 8, 12, 112, 5), (190, 196, 214), gloss=False)
    s.part(s.poly([(32, 14), (88, 28), (78, 50), (88, 72), (32, 60)]), LIME)
    return s.finish()


def platform():
    s = Sprite(128, 40, outline=4)
    s.part(s.rrect(4, 6, 120, 28, 10), VIOLET)
    s.detail(s.rrect(10, 9, 108, 5, 2.5), lighten(VIOLET, 0.5), 220)
    return s.finish()


# --------------------------------------------------------------------------------------------------------------- racers
def car(color):
    s = Sprite(128, 96, outline=4.5)
    s.part(s.rrect(8, 52, 20, 36, 8), INK, gloss=False)
    s.part(s.rrect(100, 52, 20, 36, 8), INK, gloss=False)
    s.part(s.rrect(14, 28, 100, 52, 18), color)
    s.part(s.rrect(32, 12, 64, 38, 14), darken(color, 0.15))
    s.part(s.rrect(40, 18, 48, 22, 8), CYAN, outline=2.5, gloss=True)
    s.part(s.rrect(20, 62, 22, 12, 5), SUN, outline=2.5, gloss=False)
    s.part(s.rrect(86, 62, 22, 12, 5), SUN, outline=2.5, gloss=False)
    return s.finish()


def pine():
    s = Sprite(96, 128, outline=4.5)
    s.part(s.rrect(38, 92, 20, 30, 4), BROWN, gloss=False)
    for y, w in ((72, 44), (46, 36), (22, 26)):
        s.part(s.poly([(48, y - 22), (48 + w, y + 14), (48 - w, y + 14)]), (46, 160, 96))
    return s.finish()


def rock():
    s = Sprite(outline=4.5)
    s.part(s.poly([(10, 100), (28, 44), (60, 26), (96, 40), (118, 100)]), (140, 130, 170))
    s.part(s.poly([(44, 100), (56, 56), (84, 60), (100, 100)]), (170, 160, 200), outline=0, gloss=False)
    return s.finish()


def kerb(color):
    s = Sprite(64, 64, outline=4)
    s.part(s.rrect(10, 10, 44, 44, 12), color)
    s.detail(s.circle(32, 32, 9), WHITE, 230)
    return s.finish()


SHEETS = {
    "balls": [
        ("bagel", bagel),
        ("bagelSesame", lambda: bagel(True)),
        ("paddleCoral", lambda: paddle(CORAL)),
        ("paddleCyan", lambda: paddle(CYAN)),
        ("paddleSun", lambda: paddle(SUN)),
        ("ballCream", ball),
        ("ballOrange", lambda: ball(ORANGE, True)),
        ("brickCoral", lambda: brick(CORAL)),
        ("brickOrange", lambda: brick(ORANGE)),
        ("brickSun", lambda: brick(SUN)),
        ("brickLime", lambda: brick(LIME)),
        ("brickCyan", lambda: brick(CYAN)),
        ("brickPurple", lambda: brick(PURPLE)),
        ("brickPink", lambda: brick(PINK)),
        ("brickMulti", lambda: brick(MINT, "multi")),
        ("brickWide", lambda: brick(SKY, "wide")),
        ("brickBoom", lambda: brick(CORAL_DEEP, "boom")),
        ("hoop", hoop),
        ("backboard", backboard),
    ],
    "snake": [
        ("head", snake_head),
        ("bodyA", lambda: snake_body(False)),
        ("bodyB", lambda: snake_body(True)),
        ("tail", snake_tail),
        ("apple", fruit_apple),
        ("orange", fruit_orange),
        ("cherry", fruit_cherry),
        ("grape", fruit_grape),
        ("starFruit", fruit_star),
        ("goldApple", lambda: fruit_apple(GOLD, True)),
    ],
    "snacks": [
        ("donut", donut),
        ("cookie", cookie),
        ("cupcake", cupcake),
        ("pizza", pizza),
        ("icecream", icecream),
        ("donutGolden", lambda: donut(True)),
        ("bowling", bowling),
        ("mower", mower),
    ],
    "runner": [
        ("stand", lambda: runner("stand")),
        ("run1", lambda: runner("run1")),
        ("run2", lambda: runner("run2")),
        ("jump", lambda: runner("jump")),
        ("bonk", lambda: runner("bonk")),
        ("token1", lambda: token(1)),
        ("token2", lambda: token(2)),
        ("token3", lambda: token(3)),
        ("crusher", crusher),
        ("droneBlue", drone),
        ("droneRed", lambda: drone(CORAL)),
        ("door", door),
        ("checkpoint", checkpoint),
        ("platform", platform),
    ],
    "racers": [
        ("carCoral", lambda: car(CORAL)),
        ("carCyan", lambda: car(SKY)),
        ("carLime", lambda: car(LIME)),
        ("carPurple", lambda: car(PURPLE)),
        ("pine", pine),
        ("rock", rock),
        ("kerbMagenta", lambda: kerb(MAGENTA)),
        ("kerbSun", lambda: kerb(SUN)),
    ],
}


def pack(entries, width=1024, pad=2):
    """Shelf-packs sprites left to right. Returns (sheet image, {name: [x, y, w, h]})."""
    x = y = row_h = 0
    placed = []
    for name, fn in entries:
        im = fn()
        w, h = im.size
        if x + w > width:
            x, y, row_h = 0, y + row_h + pad, 0
        placed.append((name, im, x, y))
        x += w + pad
        row_h = max(row_h, h)
    total_h = y + row_h
    sh = Image.new("RGBA", (width, 1 << (max(total_h, 1) - 1).bit_length()), (0, 0, 0, 0))
    rects = {}
    for name, im, px, py in placed:
        sh.alpha_composite(im, (px, py))
        rects[name] = [px, py, im.size[0], im.size[1]]
    return sh, rects


# ================================================================================================================ ART2 (arcade refresh)
# The ~40 sprites of docs/cards/arcade-games-refresh.md section 3, one new sheet per family so the sheets already uploaded keep
# their ids: hud2 (shared plates and bulbs), snake2, snacks2, toss2, runner2, racers2, balls2. Same sticker style: Ink outline,
# gradient fills, palette tokens. Stage backdrops have no outline (style guide P1: 0 for backgrounds).
import math
import random


def _bg_image(w, h):
    return Image.new("RGBA", (w * 2, h * 2), (0, 0, 0, 255))


def _vgrad(im, stops):
    """Fills `im` with a vertical gradient through (position 0..1, colour) stops."""
    d = ImageDraw.Draw(im)
    w, h = im.size
    for y in range(h):
        t = y / max(1, h - 1)
        for i in range(len(stops) - 1):
            if stops[i][0] <= t <= stops[i + 1][0]:
                k = (t - stops[i][0]) / max(1e-6, stops[i + 1][0] - stops[i][0])
                d.line([(0, y), (w, y)], fill=mix(stops[i][1], stops[i + 1][1], k) + (255,))
                break


def _stars(im, rng, n, top, bottom, colors=(WHITE, CREAM, CYAN)):
    d = ImageDraw.Draw(im)
    w = im.size[0]
    for _ in range(n):
        x, y = rng.randrange(w), rng.randrange(top, bottom)
        r = rng.choice((1, 1, 2, 3))
        d.ellipse([x - r, y - r, x + r, y + r], fill=rng.choice(colors) + (255,))


# ---------------------------------------------------------------------------------------------------------------- hud2
def hud_plate(color, glyph):
    """A SCORE / TIME / LEVEL / COMBO plate: coloured pill, round badge with a pictogram, dark window for the number (code draws the
    label and the value). 160 x 56."""
    s = Sprite(160, 56, outline=4)
    s.part(s.rrect(4, 4, 152, 48, 22), color)
    s.part(s.rrect(52, 12, 98, 32, 14), darken(color, 0.72), outline=2.5, flat=True, gloss=False)
    s.part(s.circle(30, 28, 19), CREAM, outline=3)
    ink = darken(color, 0.35)
    if glyph == "star":
        s.part(s.star(30, 29, 13, 6), SUN, outline=2, gloss=False)
    elif glyph == "timer":
        s.detail(s.circle(30, 29, 12), ink)
        s.detail(s.circle(30, 29, 8.5), CREAM)
        s.detail(s.line([(30, 29), (30, 22)], 3), ink)
        s.detail(s.line([(30, 29), (35, 31)], 3), ink)
        s.detail(s.rrect(26, 13, 8, 4, 2), ink)
    elif glyph == "level":
        for dy in (0, 7):
            s.detail(s.line([(21, 31 - dy), (30, 23 - dy), (39, 31 - dy)], 4.5), ink)
    elif glyph == "flame":
        s.part(s.poly([(30, 12), (42, 28), (38, 42), (30, 44), (22, 42), (18, 28), (25, 32)]), ORANGE, outline=2, gloss=False)
        s.detail(s.poly([(30, 26), (36, 36), (30, 42), (24, 36)]), SUN)
    s.detail(s.rrect(58, 15, 86, 5, 2.5), WHITE, 70)
    return s.finish()


def ring_bulb(lit):
    """A turn-ring / marquee bulb, near white so a screen can tint it with ImageColor3. 96 x 96."""
    s = Sprite(96, 96, outline=4)
    if lit:
        halo = s.circle(48, 48, 34).filter(ImageFilter.GaussianBlur(u(5)))
        s.detail(halo, WHITE, 110)
    s.part(s.circle(48, 48, 24), WHITE if lit else mix(VIOLET, INK, 0.45), gloss=lit, flat=not lit)
    if lit:
        s.part(s.circle(48, 48, 15), CREAM, outline=0, flat=True, gloss=False)
        s.shine(34, 32, 16, 10, 230)
    else:
        s.detail(s.ellipse(34, 32, 14, 7), WHITE, 60)
    return s.finish()


# ---------------------------------------------------------------------------------------------------------------- snake2
def snake_head_dir(heading):
    s = Sprite(outline=4.5)
    s.part(s.rrect(10, 10, 108, 108, 42), LIME)
    eyes = {"R": ((84, 44), (84, 84)), "L": ((44, 44), (44, 84)), "U": ((44, 44), (84, 44)), "D": ((44, 84), (84, 84))}[heading]
    look = {"R": (6, 0), "L": (-6, 0), "U": (0, -6), "D": (0, 6)}[heading]
    for x, y in eyes:
        s.part(s.circle(x, y, 15), WHITE, outline=2.5, gloss=False)
        s.detail(s.circle(x + look[0], y + look[1], 8), INK)
        s.detail(s.circle(x + look[0] + 3, y + look[1] - 3, 3), WHITE)
    tongue = {"R": (100, 58, 18, 12), "L": (10, 58, 18, 12), "U": (58, 10, 12, 18), "D": (58, 100, 12, 18)}[heading]
    s.detail(s.ellipse(*tongue), CORAL)
    return s.finish()


def snake_corner():
    """An elbow body segment (bottom to right) so a turning snake has no square joint."""
    s = Sprite(outline=4.5)
    c = LIME
    body = s.line([(64, 92), (64, 64), (92, 64)], 60)
    s.part(body, c)
    s.part(s.line([(64, 88), (64, 64), (88, 64)], 36), lighten(c, 0.18), outline=0, flat=True)
    s.detail(ImageChops.multiply(s.rrect(38, 30, 34, 10, 5), body), WHITE, 120)
    return s.finish()


def snake_tail_curve():
    """A tail that bends: circles shrinking along a quarter arc, from the body end (bottom) to the tip (right)."""
    s = Sprite(outline=4.5)
    mask = Image.new("L", s.img.size, 0)
    d = ImageDraw.Draw(mask)
    n = 28
    for i in range(n + 1):
        t = i / n
        ang = math.radians(180 + 90 * t)
        cx, cy = 110 + 42 * math.cos(ang), 96 + 42 * math.sin(ang)
        r = 24 - 19 * t
        d.ellipse([u(cx - r), u(cy - r), u(cx + r), u(cy + r)], fill=255)
    s.part(mask, (46, 214, 110))
    return s.finish()


def gold_glow():
    """A soft golden halo that goes behind the golden fruit (no outline). Tinted by a screen if needed."""
    size = CELL * SS
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = im.load()
    c = size / 2
    for y in range(size):
        for x in range(size):
            r = math.hypot(x - c, y - c) / c
            if r < 1:
                a = (1 - r) ** 1.6
                px[x, y] = GOLD + (int(210 * a),)
    ring = Image.new("L", (size, size), 0)
    ImageDraw.Draw(ring).ellipse([u(30), u(30), u(98), u(98)], outline=255, width=u(3))
    ring = ring.filter(ImageFilter.GaussianBlur(u(1.5))).point(lambda v: v * 160 // 255)
    layer = Image.new("RGBA", (size, size), lighten(GOLD, 0.6) + (255,))
    layer.putalpha(ring)
    im.alpha_composite(layer)
    return im.resize((CELL, CELL), Image.LANCZOS)


# ---------------------------------------------------------------------------------------------------------------- snacks2
def basket():
    """The catcher's woven basket (open top, rim in front)."""
    s = Sprite(128, 112, outline=4.5)
    s.part(s.poly([(14, 44), (114, 44), (100, 102), (28, 102)]), (214, 150, 84))
    weave = darken((214, 150, 84), 0.42)
    for y in (58, 74, 90):
        s.detail(s.line([(20 + (y - 44) * 0.2, y), (108 - (y - 44) * 0.2, y)], 4), weave, 200)
    for x in (36, 56, 72, 92):
        s.detail(s.line([(x, 46), (x + (64 - x) * 0.14, 100)], 3.5), weave, 150)
    s.part(s.rrect(6, 30, 116, 24, 12), CORAL)
    s.detail(s.rrect(16, 35, 96, 6, 3), WHITE, 140)
    return s.finish()


def ring_of(color, ticks, stars=False):
    s = Sprite(outline=4)
    s.part(cut(s.circle(64, 64, 54), s.circle(64, 64, 36)), color)
    if ticks:
        for i in range(8):
            a = math.radians(i * 45 + 22.5)
            x0, y0 = 64 + math.cos(a) * 33, 64 + math.sin(a) * 33
            x1, y1 = 64 + math.cos(a) * 24, 64 + math.sin(a) * 24
            s.part(s.line([(x0, y0), (x1, y1)], 8), color, outline=3, gloss=False)
    if stars:
        for i in range(3):
            a = math.radians(-90 + i * 120)
            s.part(s.star(64 + math.cos(a) * 45, 64 + math.sin(a) * 45, 13, 6), SUN, outline=2.5, gloss=False)
    return s.finish()


def stage_snack_night():
    """256 x 128 night funfair: Ink to Plum sky, stars, a lit Ferris wheel and tent roofs in dark tokens."""
    rng = random.Random(7)
    im = _bg_image(256, 128)
    _vgrad(im, [(0, INK), (0.6, mix(WALL, PLUM, 0.5)), (1, PLUM)])
    _stars(im, rng, 36, 0, 150)
    d = ImageDraw.Draw(im)
    cx, cy, r = 170 * 2, 74 * 2, 46 * 2
    d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=TRIM + (255,), width=6)
    d.ellipse([cx - r + 14, cy - r + 14, cx + r - 14, cy + r - 14], outline=mix(TRIM, INK, 0.4) + (255,), width=3)
    for i in range(12):
        a = math.radians(i * 30)
        x, y = cx + math.cos(a) * r, cy + math.sin(a) * r
        d.line([(cx, cy), (x, y)], fill=mix(TRIM, INK, 0.3) + (255,), width=3)
        c = (SUN, CORAL, CYAN, LIME)[i % 4]
        d.ellipse([x - 7, y - 7, x + 7, y + 7], fill=c + (255,))
    d.line([(cx, cy), (cx - 40, 256)], fill=TRIM + (255,), width=6)
    d.line([(cx, cy), (cx + 40, 256)], fill=TRIM + (255,), width=6)
    for tx, tw, th, col in ((18, 90, 54, CARPET), (96, 64, 40, WALL), (230, 70, 48, CARPET)):
        d.polygon([(tx * 2 - tw, 256), (tx * 2 + tw, 256), (tx * 2 + tw - 24, 256 - th * 2), (tx * 2 - tw + 24, 256 - th * 2)], fill=col + (255,))
        d.polygon([(tx * 2 - tw - 8, 256 - th * 2 + 6), (tx * 2 + tw + 8, 256 - th * 2 + 6), (tx * 2, 256 - th * 2 - 34)], fill=mix(col, VIOLET, 0.35) + (255,))
    wire = [(x, 30 + int(14 * math.sin(x / 512 * math.pi * 4))) for x in range(0, 513, 8)]
    d.line(wire, fill=TRIM + (255,), width=2)
    for x in range(10, 512, 40):
        y = 30 + int(14 * math.sin(x / 512 * math.pi * 4)) + 5
        d.ellipse([x - 5, y - 5, x + 5, y + 5], fill=(SUN, MAGENTA, CYAN, LIME)[(x // 40) % 4] + (255,))
    return im.resize((256, 128), Image.LANCZOS)


# ---------------------------------------------------------------------------------------------------------------- toss2
def net_swish(stage):
    """A hoop with its net in three frames of a swish: 0 settled-in, 1 pulled down thin, 2 bounced out wide."""
    s = Sprite(128, 112, outline=4)
    bottom, pinch = {0: (70, 0.46), 1: (104, 0.3), 2: (84, 0.62)}[stage]
    top_l, top_r = 22, 106
    for i in range(7):
        t = i / 6
        x0 = top_l + (top_r - top_l) * t
        cx = 64
        x1 = cx + (x0 - cx) * pinch
        s.detail(s.line([(x0, 28), (x1, bottom)], 4), WHITE, 235)
    rows = (0.28, 0.55, 0.82)
    for k in rows:
        y = 28 + (bottom - 28) * k
        w = 42 * (1 - k * (1 - pinch) * 1.05)
        s.detail(s.line([(64 - w, y), (64 + w, y)], 4), WHITE, 210)
    s.part(s.rrect(8, 16, 112, 16, 8), CORAL, outline=4)
    return s.finish()


def crowd_strip():
    """384 x 64 crowd silhouette in dark tokens with a few waving arms and foam fingers (a lit rim on top)."""
    rng = random.Random(11)
    w, h = 384, 64
    im = Image.new("RGBA", (w * 2, h * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    x = 4
    while x < w - 10:
        r = rng.randint(9, 13)
        cy = rng.randint(26, 38)
        body = rng.choice((CARPET, WALL, mix(WALL, VIOLET, 0.25)))
        if rng.random() < 0.28:
            ax = x + rng.randint(-6, 6)
            d.line([(x * 2, (cy + 12) * 2), (ax * 2, (cy - 16) * 2)], fill=INK + (255,), width=11)
            d.line([(x * 2, (cy + 12) * 2), (ax * 2, (cy - 16) * 2)], fill=body + (255,), width=6)
            col = rng.choice((CORAL, CYAN, SUN, LIME))
            d.ellipse([ax * 2 - 8, (cy - 24) * 2, ax * 2 + 8, (cy - 12) * 2], fill=INK + (255,))
            d.ellipse([ax * 2 - 5, (cy - 22) * 2, ax * 2 + 5, (cy - 14) * 2], fill=col + (255,))
        d.rounded_rectangle([(x - r - 3) * 2, (cy + r - 2) * 2, (x + r + 3) * 2, (h + 4) * 2], radius=14, fill=INK + (255,))
        d.ellipse([(x - r - 2) * 2, (cy - r - 2) * 2, (x + r + 2) * 2, (cy + r + 2) * 2], fill=INK + (255,))
        d.rounded_rectangle([(x - r) * 2, (cy + r) * 2, (x + r) * 2, (h + 4) * 2], radius=12, fill=body + (255,))
        d.ellipse([(x - r + 1) * 2, (cy - r + 1) * 2, (x + r - 1) * 2, (cy + r - 1) * 2], fill=body + (255,))
        d.arc([(x - r + 1) * 2, (cy - r + 1) * 2, (x + r - 1) * 2, (cy + r - 1) * 2], 200, 330, fill=VIOLET + (255,), width=3)
        x += int(r * 1.6)
    return im.resize((w, h), Image.LANCZOS)


def flame_trail():
    """96 x 64 flame streaming to the left, behind a flying ball (Coral, Orange, Sun layers, three licking tongues)."""
    s = Sprite(96, 64, outline=4)
    s.part(s.circle(72, 32, 20), CORAL)
    s.part(s.poly([(72, 12), (6, 14), (50, 30)]), CORAL, outline=4, gloss=False)
    s.part(s.poly([(76, 24), (2, 32), (76, 40)]), CORAL, outline=4, gloss=False)
    s.part(s.poly([(72, 52), (6, 50), (50, 34)]), CORAL, outline=4, gloss=False)
    s.part(s.circle(74, 32, 14), ORANGE, outline=0, gloss=False)
    s.part(s.poly([(70, 20), (24, 20), (54, 31)]), ORANGE, outline=0, gloss=False)
    s.part(s.poly([(72, 28), (22, 32), (72, 36)]), ORANGE, outline=0, gloss=False)
    s.part(s.poly([(70, 44), (24, 44), (54, 33)]), ORANGE, outline=0, gloss=False)
    s.part(s.circle(76, 32, 8), SUN, outline=0, gloss=False, flat=True)
    s.part(s.poly([(74, 29), (40, 32), (74, 35)]), SUN, outline=0, gloss=False, flat=True)
    return s.finish()


# ---------------------------------------------------------------------------------------------------------------- runner2
def shutter_door(frac):
    """The exit door as a closing shutter: frac 0 open, 0.5 half, 1 shut (slats slide down, Coral warning stripe on the edge)."""
    s = Sprite(96, 128, outline=4.5)
    s.part(s.rrect(6, 20, 84, 102, 30), VIOLET)
    s.part(s.rrect(18, 34, 60, 88, 22), darken(MINT, 0.62), outline=0, flat=True)
    s.part(s.rrect(12, 8, 72, 24, 8), MINT if frac < 1 else CORAL, outline=3.5)
    s.detail(s.line([(28, 20), (68, 20)], 6), INK)
    if frac == 0:
        s.detail(s.circle(48, 82, 14), MINT, 90)
        s.detail(s.circle(48, 82, 7), WHITE, 150)
    if frac > 0:
        bottom = 34 + 88 * frac
        win = s.rrect(18, 34, 60, 88, 22)
        slab = ImageChops.multiply(win, s.rrect(18, 34, 60, bottom - 34, 6 if frac < 1 else 22))
        s.part(slab, (150, 156, 184), outline=0, gloss=False)
        sd = ImageChops.multiply(slab, Image.new("L", s.img.size, 255))
        y = 42
        while y < bottom - 2:
            s.detail(ImageChops.multiply(sd, s.rrect(18, y, 60, 3, 1)), INK, 120)
            y += 12
        s.detail(ImageChops.multiply(sd, s.rrect(18, bottom - 8, 60, 8, 3)), CORAL)
        for x in range(18, 80, 16):
            s.detail(ImageChops.multiply(sd, s.poly([(x, bottom - 8), (x + 8, bottom - 8), (x + 2, bottom), (x - 6, bottom)])), SUN)
    return s.finish()


def dust_puff():
    """A kicked-up dust cloud: cream puffs with a thin outline, 96 x 64."""
    s = Sprite(96, 64, outline=3.5)
    c = mix(CREAM, VIOLET, 0.25)
    for cx, cy, r in ((26, 40, 16), (46, 30, 20), (68, 38, 17), (48, 46, 16)):
        s.part(s.circle(cx, cy, r), c, outline=3, gloss=False)
    s.shine(34, 16, 18, 10, 150)
    return s.finish()


def stage_runner():
    """256 x 128 facility corridor: Ink to Plum back wall, ceiling pipes, Purple rim lights, hazard band, pillars (no outlines)."""
    im = _bg_image(256, 128)
    _vgrad(im, [(0, INK), (0.5, WALL), (1, mix(PLUM, INK, 0.3))])
    d = ImageDraw.Draw(im)
    d.rectangle([0, 0, 512, 34], fill=CARPET + (255,))
    for y in (10, 24):
        d.rectangle([0, y, 512, y + 8], fill=mix(TRIM, VIOLET, 0.3) + (255,))
        d.rectangle([0, y, 512, y + 2], fill=lighten(VIOLET, 0.25) + (255,))
    for x in range(0, 512, 128):
        d.rectangle([x + 8, 0, x + 18, 34], fill=TRIM + (255,))
    for x in range(30, 512, 128):
        d.rounded_rectangle([x, 70, x + 60, 150], radius=8, fill=mix(WALL, PLUM, 0.4) + (255,), outline=TRIM + (255,), width=3)
        d.rounded_rectangle([x + 10, 80, x + 50, 100], radius=6, fill=mix(PURPLE, INK, 0.5) + (255,))
        d.rectangle([x + 10, 80, x + 50, 84], fill=PURPLE + (255,))
    for x in range(0, 512, 128):
        d.rectangle([x + 94, 40, x + 104, 232], fill=mix(TRIM, INK, 0.3) + (255,))
        d.rectangle([x + 94, 40, x + 96, 232], fill=VIOLET + (255,))
    d.rectangle([0, 214, 512, 232], fill=mix(SUN, INK, 0.45) + (255,))
    for x in range(-20, 520, 36):
        d.polygon([(x, 214), (x + 18, 214), (x + 6, 232), (x - 12, 232)], fill=INK + (255,))
    d.rectangle([0, 232, 512, 256], fill=CARPET + (255,))
    d.rectangle([0, 232, 512, 236], fill=PURPLE + (255,))
    return im.resize((256, 128), Image.LANCZOS)


# ---------------------------------------------------------------------------------------------------------------- racers2
def sky_dusk():
    """256 x 128 dusk sky: Ink to Violet to Magenta and Coral at the horizon, stars, a low sun, two mountain ranges (no outlines)."""
    rng = random.Random(3)
    im = _bg_image(256, 128)
    _vgrad(im, [(0, INK), (0.35, mix(VIOLET, INK, 0.45)), (0.7, mix(MAGENTA, VIOLET, 0.55)), (0.9, mix(CORAL, MAGENTA, 0.3)), (1, PEACH)])
    _stars(im, rng, 40, 0, 120)
    d = ImageDraw.Draw(im)
    sx, sy = 170 * 2, 186
    for r, a in ((60, 60), (44, 110), (30, 255)):
        glow = Image.new("RGBA", im.size, (0, 0, 0, 0))
        ImageDraw.Draw(glow).ellipse([sx - r, sy - r, sx + r, sy + r], fill=(SUN if r == 30 else PEACH) + (a,))
        im.alpha_composite(glow)
    d = ImageDraw.Draw(im)
    for base, col, amp, ph in ((205, mix(VIOLET, INK, 0.55), 28, 0.0), (225, mix(WALL, INK, 0.2), 20, 1.7)):
        pts = [(0, 256)]
        for x in range(0, 513, 8):
            pts.append((x, base - amp * abs(math.sin(x / 70 + ph)) - amp * 0.4 * math.sin(x / 23 + ph)))
        pts.append((512, 256))
        d.polygon(pts, fill=col + (255,))
    return im.resize((256, 128), Image.LANCZOS)


def road_strip():
    """256 x 64 road cross-section tile (repeats sideways): dark asphalt, lit edge lines, a Sun dashed centre line, Magenta and
    white kerb blocks on the two edges."""
    im = Image.new("RGBA", (512, 128), (0, 0, 0, 255))
    d = ImageDraw.Draw(im)
    _vgrad(im, [(0, mix(WALL, TRIM, 0.35)), (1, CARPET)])
    d = ImageDraw.Draw(im)
    for i in range(8):
        x = i * 64
        d.rectangle([x, 0, x + 63, 18], fill=(MAGENTA if i % 2 == 0 else WHITE) + (255,))
        d.rectangle([x, 110, x + 63, 128], fill=(WHITE if i % 2 == 0 else MAGENTA) + (255,))
    d.rectangle([0, 18, 512, 22], fill=INK + (255,))
    d.rectangle([0, 106, 512, 110], fill=INK + (255,))
    for x in range(0, 512, 128):
        d.rounded_rectangle([x + 16, 58, x + 80, 70], radius=5, fill=INK + (255,))
        d.rounded_rectangle([x + 18, 60, x + 78, 68], radius=4, fill=SUN + (255,))
    d.rectangle([0, 26, 512, 29], fill=lighten(TRIM, 0.35) + (255,))
    d.rectangle([0, 99, 512, 102], fill=lighten(TRIM, 0.2) + (255,))
    return im.resize((256, 64), Image.LANCZOS)


def speed_lines():
    """192 x 96 tapered speed streaks (white, tint with ImageColor3), widest at the right, fading to the left."""
    w, h = 192, 96
    im = Image.new("RGBA", (w * 4, h * 4), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for y, ln, th in ((14, 150, 6), (30, 110, 8), (48, 180, 7), (64, 90, 6), (80, 140, 8)):
        x1 = w - 8
        x0 = x1 - ln
        d.polygon([(x0 * 4, y * 4), (x1 * 4, (y - th / 2) * 4), (x1 * 4, (y + th / 2) * 4)], fill=WHITE + (235,))
    fade = Image.new("L", im.size, 0)
    fd = ImageDraw.Draw(fade)
    for x in range(im.size[0]):
        fd.line([(x, 0), (x, im.size[1])], fill=int(255 * min(1, x / (w * 4 * 0.7)) ** 0.8))
    im.putalpha(ImageChops.multiply(im.getchannel("A"), fade))
    return im.resize((w, h), Image.LANCZOS)


def boost_chevrons():
    """Three stacked up-chevrons Cyan to Lime (boost pad), 96 x 96."""
    s = Sprite(96, 96, outline=4)
    for i, col in enumerate((CYAN, MINT, LIME)):
        y = 66 - i * 22
        s.part(s.line([(18, y + 6), (48, y - 12), (78, y + 6)], 15), col, outline=3.5, gloss=False)
    return s.finish()


def finish_banner():
    """256 x 96 finish gate: two posts and a chequered banner between them (no text; the screen adds the word)."""
    s = Sprite(256, 96, outline=4.5)
    s.part(s.rrect(12, 8, 14, 82, 5), (190, 196, 214), gloss=False)
    s.part(s.rrect(230, 8, 14, 82, 5), (190, 196, 214), gloss=False)
    s.part(s.rrect(24, 12, 208, 48, 10), WHITE, outline=4)
    cell = 12
    banner = s.rrect(24, 12, 208, 48, 10)
    for r in range(4):
        for c in range(16):
            if (r + c) % 2 == 0:
                s.detail(ImageChops.multiply(banner, s.rrect(32 + c * cell, 16 + r * cell, cell, cell, 0)), INK)
    s.detail(ImageChops.multiply(banner, s.rrect(30, 15, 196, 4, 2)), WHITE, 110)
    return s.finish()


# ---------------------------------------------------------------------------------------------------------------- balls2
def trail_dot(color):
    """A ball-trail dot for one combo tier, 64 x 64 (glossy, thin outline so a string of them stays light)."""
    s = Sprite(64, 64, outline=3)
    s.part(s.circle(32, 32, 20), color, outline=2.5)
    s.shine(20, 16, 14, 8, 200)
    return s.finish()


def smash_star():
    """The Bagel Tennis smash burst: a spiky Sun star over a Coral one, with a Cream core, 128 x 128."""
    s = Sprite(outline=4.5)
    s.part(s.star(64, 64, 60, 30, n=10, rot=-90), CORAL)
    s.part(s.star(64, 64, 46, 24, n=10, rot=-72), SUN, outline=3, gloss=False)
    s.part(s.circle(64, 64, 20), CREAM, outline=3, gloss=False)
    s.shine(52, 50, 14, 8, 220)
    return s.finish()


def level_card():
    """256 x 112 level-up card: Violet frame, dark Plum panel for 'LEVEL n' (code draws it), Orange corner stars, lamp row."""
    s = Sprite(256, 112, outline=4.5)
    s.part(s.rrect(4, 8, 248, 96, 28), VIOLET)
    s.part(s.rrect(16, 20, 224, 72, 20), mix(PLUM, INK, 0.45), outline=3, flat=True, gloss=False)
    s.detail(s.rrect(24, 24, 208, 6, 3), PURPLE, 200)
    for x in (30, 226):
        s.part(s.star(x, 56, 15, 7), SUN, outline=2.5, gloss=False)
    for i in range(9):
        s.part(s.circle(40 + i * 22, 100, 4.5), (SUN, CYAN, PINK)[i % 3], outline=0, flat=True)
    return s.finish()


SHEETS.update(
    {
        "hud2": [
            ("plateScore", lambda: hud_plate(CORAL, "star")),
            ("plateTime", lambda: hud_plate(CYAN, "timer")),
            ("plateLevel", lambda: hud_plate(PURPLE, "level")),
            ("plateCombo", lambda: hud_plate(MAGENTA, "flame")),
            ("bulbRingOn", lambda: ring_bulb(True)),
            ("bulbRingOff", lambda: ring_bulb(False)),
        ],
        "snake2": [
            ("headUp", lambda: snake_head_dir("U")),
            ("headDown", lambda: snake_head_dir("D")),
            ("headLeft", lambda: snake_head_dir("L")),
            ("headRight", lambda: snake_head_dir("R")),
            ("bodyCorner", snake_corner),
            ("tailCurve", snake_tail_curve),
            ("goldGlow", gold_glow),
        ],
        "snacks2": [
            ("basket", basket),
            ("stunRing", lambda: ring_of(SUN, False, True)),
            ("warnRing", lambda: ring_of(RED, True)),
            ("stageNight", stage_snack_night),
        ],
        "toss2": [
            ("swish1", lambda: net_swish(0)),
            ("swish2", lambda: net_swish(1)),
            ("swish3", lambda: net_swish(2)),
            ("crowd", crowd_strip),
            ("flameTrail", flame_trail),
        ],
        "runner2": [
            ("doorOpen", lambda: shutter_door(0)),
            ("doorHalf", lambda: shutter_door(0.5)),
            ("doorShut", lambda: shutter_door(1)),
            ("dustPuff", dust_puff),
            ("stageRun", stage_runner),
        ],
        "racers2": [
            ("skyDusk", sky_dusk),
            ("roadStrip", road_strip),
            ("speedLines", speed_lines),
            ("boostChevrons", boost_chevrons),
            ("finishBanner", finish_banner),
        ],
        "balls2": [
            ("trailDot1", lambda: trail_dot(CREAM)),
            ("trailDot2", lambda: trail_dot(SUN)),
            ("trailDot3", lambda: trail_dot(ORANGE)),
            ("trailDot4", lambda: trail_dot(CORAL)),
            ("trailDot5", lambda: trail_dot(MAGENTA)),
            ("smashStar", smash_star),
            ("levelCard", level_card),
        ],
    }
)
