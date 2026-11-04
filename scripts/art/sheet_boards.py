"""Sheet 'boards': Checkers, Four in a Row and Mancala art (docs/ui/games-asset-list.md). 8 x 3 cells of 128 px."""
from stickerlib import *

RED_MAN = (222, 62, 74)
DARK_MAN = (74, 64, 110)
BLUE_DISC = SKY


def man(color, king):
    s = Sprite(outline=4)
    s.part(s.ellipse(12, 30, 104, 88), darken(color, 0.45), gloss=False)  # the thick edge below the top face
    s.part(s.ellipse(12, 14, 104, 88), color)
    s.part(s.ellipse(30, 28, 68, 58), lighten(color, 0.12), outline=0, flat=True)
    s.detail(s.ellipse(30, 28, 68, 58).filter(ImageFilter.GaussianBlur(u(0.4))), darken(color, 0.22), 90)
    s.part(s.ellipse(40, 36, 48, 40), color, outline=2.5, gloss=True)
    if king:
        s.part(s.poly([(36, 74), (32, 38), (50, 52), (64, 30), (78, 52), (96, 38), (92, 74)]), GOLD, outline=3)
        s.part(s.rrect(36, 70, 56, 10, 4), GOLD_DEEP, outline=2.5, gloss=False)
    return s.finish()


def disc(color, hole=False, ghost=False):
    s = Sprite(outline=4)
    if hole:
        s.part(s.circle(64, 64, 46), darken(WALL, 0.2), outline=4, gloss=False, flat=True)
        s.detail(s.circle(64, 74, 42).filter(ImageFilter.GaussianBlur(u(3))), INK, 130)
        s.part(s.circle(64, 64, 46), darken(WALL, 0.2), outline=0, gloss=False, flat=True)
        return s.finish()
    s.part(s.circle(64, 66, 52), darken(color, 0.4), gloss=False)
    s.part(s.circle(64, 62, 52), color)
    s.part(s.circle(64, 62, 34), darken(color, 0.12), outline=2.5, gloss=False)
    s.part(s.circle(64, 60, 26), lighten(color, 0.14), outline=0, gloss=False, flat=True)
    s.shine(36, 30, 26, 14, 190)
    return s.finish()


def stone(color):
    s = Sprite(outline=4)
    s.part(s.ellipse(24, 28, 80, 76), color)
    s.shine(40, 40, 20, 12, 220)
    return s.finish()


def pebble_small(color):
    s = Sprite(outline=5)
    s.part(s.ellipse(30, 34, 68, 62), color)
    s.shine(42, 42, 16, 10, 220)
    return s.finish()


def tile(light):
    img = Image.new("RGBA", (CELL * SS, CELL * SS), (0, 0, 0, 0))
    base = WOOD_LIGHT if light else (122, 78, 52)
    d = ImageDraw.Draw(img)
    for y in range(CELL * SS):
        t = y / (CELL * SS)
        d.line([(0, y), (CELL * SS, y)], fill=mix(lighten(base, 0.07), darken(base, 0.12), t) + (255,))
    import random

    rng = random.Random(5 if light else 9)
    for _ in range(14):
        y = rng.randint(0, CELL * SS)
        d.line([(0, y), (CELL * SS, y + rng.randint(-14, 14))], fill=mix(base, INK, 0.12) + (70,), width=u(rng.choice([0.8, 1.2, 2])))
    d.rectangle([0, 0, CELL * SS - 1, CELL * SS - 1], outline=mix(base, INK, 0.3) + (255,), width=u(2))
    return img.resize((CELL, CELL), Image.LANCZOS)


def hint_ring():
    im = Image.new("RGBA", (CELL * SS, CELL * SS), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([u(16), u(16), u(112), u(112)], fill=WHITE + (60,), outline=WHITE + (255,), width=u(8))
    return im.resize((CELL, CELL), Image.LANCZOS)


ENTRIES = [
    ("manRed", lambda: man(RED_MAN, False)),
    ("manDark", lambda: man(DARK_MAN, False)),
    ("kingRed", lambda: man(RED_MAN, True)),
    ("kingDark", lambda: man(DARK_MAN, True)),
    ("tileLight", lambda: tile(True)),
    ("tileDark", lambda: tile(False)),
    ("hintRing", hint_ring),
    ("holeEmpty", lambda: disc(None, hole=True)),
    ("discRed", lambda: disc(RED_MAN)),
    ("discBlue", lambda: disc(BLUE_DISC)),
    ("stoneCoral", lambda: stone(CORAL)),
    ("stoneSun", lambda: stone(SUN)),
    ("stoneCyan", lambda: stone(CYAN)),
    ("stoneLime", lambda: stone(LIME)),
    ("stoneMagenta", lambda: stone(MAGENTA)),
    ("stonePurple", lambda: stone(PURPLE)),
    ("pebbleCoral", lambda: pebble_small(CORAL)),
    ("pebbleSun", lambda: pebble_small(SUN)),
    ("pebbleCyan", lambda: pebble_small(CYAN)),
    ("pebbleLime", lambda: pebble_small(LIME)),
    ("pebbleMagenta", lambda: pebble_small(MAGENTA)),
    ("pebblePurple", lambda: pebble_small(PURPLE)),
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
