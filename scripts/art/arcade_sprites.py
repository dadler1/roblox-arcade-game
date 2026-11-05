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
