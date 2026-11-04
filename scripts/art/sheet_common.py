"""Sheet 'common': icons and effect bits every game screen shares (docs/ui/games-asset-list.md). 8 x 4 cells of 128 px."""
import math

from stickerlib import *

NAMES = []  # (name) in cell order, row-major; written to the manifest


def star_icon():
    s = Sprite()
    s.part(s.star(64, 66, 50, 24), SUN)
    s.shine(40, 30, 22, 14)
    return s.finish()


def timer_icon():
    s = Sprite()
    s.part(s.rrect(54, 8, 20, 14, 5), LIGHT_STEEL, gloss=False)
    s.part(s.circle(64, 70, 46), CREAM)
    s.part(s.circle(64, 70, 36), WHITE, outline=2.5, gloss=False, flat=True)
    s.detail(s.line([(64, 70), (64, 44)], 7), INK)
    s.detail(s.line([(64, 70), (82, 80)], 7), CORAL)
    s.detail(s.circle(64, 70, 6), INK)
    return s.finish()


def flame_icon():
    s = Sprite()
    s.part(s.poly([(64, 6), (88, 40), (104, 72), (96, 104), (64, 122), (32, 104), (24, 72), (40, 44), (50, 56), (58, 30)]), ORANGE)
    s.part(s.poly([(64, 52), (82, 80), (76, 106), (64, 114), (52, 106), (46, 80)]), SUN, outline=2.5)
    s.part(s.poly([(64, 82), (72, 98), (64, 108), (56, 98)]), CREAM, outline=0, flat=True)
    return s.finish()


def bolt_icon():
    s = Sprite()
    s.part(s.poly([(78, 6), (30, 72), (58, 72), (46, 122), (100, 50), (70, 50)]), SUN)
    return s.finish()


def hand_icon():
    """Swipe hand: a pointing finger with a motion arc."""
    s = Sprite()
    s.part(s.line([(18, 104), (48, 110), (90, 100)], 10), CYAN, outline=0, flat=True, ink_outline=False)
    s.part(s.rrect(44, 14, 24, 64, 12), PEACH)  # index finger
    s.part(s.rrect(52, 58, 56, 52, 20), PEACH)  # palm
    s.part(s.rrect(70, 56, 20, 30, 10), PEACH, outline=2.5)
    s.part(s.rrect(88, 62, 18, 30, 9), PEACH, outline=2.5)
    return s.finish()


def crown_icon():
    s = Sprite()
    s.part(s.poly([(14, 98), (10, 36), (40, 62), (64, 22), (88, 62), (118, 36), (114, 98)]), GOLD)
    s.part(s.rrect(14, 94, 100, 18, 7), GOLD_DEEP)
    for x, c in ((10, CORAL), (64, CYAN), (118, CORAL)):
        s.part(s.circle(x if x != 10 else 12, 34 if x != 64 else 20, 8), c, outline=2.5, gloss=True)
    s.part(s.circle(64, 103, 5), CORAL, outline=0, flat=True)
    return s.finish()


def check_icon():
    s = Sprite()
    s.part(s.line([(20, 68), (50, 98), (108, 30)], 22), LIME)
    return s.finish()


def cross_icon():
    s = Sprite()
    s.part(s.line([(26, 26), (102, 102)], 22), CORAL)
    s.part(s.line([(102, 26), (26, 102)], 22), CORAL, outline=0)
    return s.finish()


def chevron(direction):
    s = Sprite()
    pts = {"left": [(86, 14), (36, 64), (86, 114)], "right": [(42, 14), (92, 64), (42, 114)], "up": [(14, 86), (64, 36), (114, 86)], "down": [(14, 42), (64, 92), (114, 42)]}[direction]
    s.part(s.line(pts, 24), WHITE, gloss=False)
    return s.finish()


def flag_icon():
    s = Sprite()
    s.part(s.rrect(24, 10, 12, 110, 5), LIGHT_STEEL, gloss=False)
    s.part(s.poly([(36, 14), (108, 28), (96, 54), (108, 80), (36, 68)]), CORAL)
    return s.finish()


def bulb(lit):
    s = Sprite(outline=3.5)
    s.part(s.circle(64, 64, 34), SUN if lit else darken(VIOLET, 0.2), gloss=lit, flat=not lit)
    if lit:
        s.shine(48, 44, 20, 12, 230)
    return s.finish()


def spark():
    s = Sprite(outline=0)
    s.part(s.poly([(64, 4), (74, 54), (124, 64), (74, 74), (64, 124), (54, 74), (4, 64), (54, 54)]), WHITE, outline=0, flat=True, ink_outline=False)
    return s.finish(outer=0)


def shard(color):
    s = Sprite(outline=3)
    s.part(s.poly([(64, 10), (104, 96), (64, 118), (24, 96)]), color)
    return s.finish()


def puff():
    s = Sprite(outline=0)
    for cx, cy, r in ((40, 70, 28), (70, 60, 34), (92, 76, 24), (60, 88, 26)):
        s.part(s.circle(cx, cy, r), WHITE, outline=0, flat=True, ink_outline=False)
    return s.finish(outer=0)


def coin():
    s = Sprite()
    s.part(s.circle(64, 64, 48), GOLD)
    s.part(s.circle(64, 64, 34), GOLD_DEEP, outline=0, gloss=False, flat=True)
    s.part(s.star(64, 65, 24, 11), GOLD, outline=0, gloss=False, flat=True)
    return s.finish()


def heart():
    s = Sprite()
    s.part(s.circle(44, 46, 28), CORAL)
    s.part(s.circle(84, 46, 28), CORAL, outline=0)
    s.part(s.poly([(18, 56), (110, 56), (64, 116)]), CORAL, outline=0)
    return s.finish()


def pip(filled, color):
    s = Sprite(outline=3.5)
    if filled:
        s.part(s.circle(64, 64, 34), color)
    else:
        s.part(s.circle(64, 64, 34), darken(VIOLET, 0.5), flat=True, outline=3)
    return s.finish()


def windarrow():
    s = Sprite()
    s.part(s.poly([(10, 44), (70, 44), (70, 18), (118, 64), (70, 110), (70, 84), (10, 84)]), CYAN)
    return s.finish()


def three_mark():
    s = Sprite()
    s.part(s.circle(64, 64, 50), ORANGE)
    s.part(s.circle(64, 64, 38), PEACH, outline=0, gloss=False)
    s.detail(s.line([(46, 44), (80, 44), (60, 62), (82, 66), (82, 88), (60, 96), (44, 86)], 12), INK)
    return s.finish()


def ring():
    s = Sprite(outline=3)
    s.part(s.circle(64, 64, 50), WHITE, flat=True)
    s.detail(s.circle(64, 64, 36), (0, 0, 0, 0))
    return s


def ring_icon():
    """A hollow glow ring (selected piece, stun)."""
    im = Image.new("RGBA", (CELL * SS, CELL * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([u(10), u(10), u(118), u(118)], outline=WHITE + (255,), width=u(12))
    return im.resize((CELL, CELL), Image.LANCZOS)


def dot_icon():
    """A soft round dot (legal-move marker)."""
    im = Image.new("RGBA", (CELL * SS, CELL * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([u(34), u(34), u(94), u(94)], fill=WHITE + (255,))
    im = im.filter(ImageFilter.GaussianBlur(u(2)))
    return im.resize((CELL, CELL), Image.LANCZOS)


def confetti(color):
    s = Sprite(outline=2.5)
    s.part(s.rrect(30, 36, 68, 36, 6), color, gloss=False)
    return s.finish()


LIGHT_STEEL = (190, 196, 214)

ENTRIES = [
    ("star", star_icon),
    ("timer", timer_icon),
    ("flame", flame_icon),
    ("bolt", bolt_icon),
    ("swipe", hand_icon),
    ("crown", crown_icon),
    ("check", check_icon),
    ("cross", cross_icon),
    ("chevLeft", lambda: chevron("left")),
    ("chevRight", lambda: chevron("right")),
    ("chevUp", lambda: chevron("up")),
    ("chevDown", lambda: chevron("down")),
    ("flag", flag_icon),
    ("bulbOn", lambda: bulb(True)),
    ("bulbOff", lambda: bulb(False)),
    ("spark", spark),
    ("shardWhite", lambda: shard(WHITE)),
    ("shardCoral", lambda: shard(CORAL)),
    ("shardSun", lambda: shard(SUN)),
    ("shardCyan", lambda: shard(CYAN)),
    ("puff", puff),
    ("coin", coin),
    ("heart", heart),
    ("pipOn", lambda: pip(True, SUN)),
    ("pipOff", lambda: pip(False, SUN)),
    ("windArrow", windarrow),
    ("threeMark", three_mark),
    ("ringGlow", ring_icon),
    ("dot", dot_icon),
    ("confettiPink", lambda: confetti(PINK)),
    ("confettiLime", lambda: confetti(LIME)),
    ("confettiCyan", lambda: confetti(CYAN)),
]


def build():
    cols = 8
    rows = (len(ENTRIES) + cols - 1) // cols
    sh = sheet(cols, rows)
    names = []
    for i, (name, fn) in enumerate(ENTRIES):
        paste(sh, fn(), i % cols, i // cols)
        names.append(name)
    return sh, names, cols
