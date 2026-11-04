"""Single images for the game screens (docs/ui/games-asset-list.md): 9-slice frames, panels and backdrops.

Each entry: name -> (PIL image, slice rect (left, top, right, bottom) in px or None). Frames are drawn white or neutral where a screen
tints them with ImageColor3 (the neon line takes the game's identity colour). Needs Pillow.
"""
import random

from stickerlib import *

S = 4  # supersampling


def new(w, h):
    return Image.new("RGBA", (w * S, h * S), (0, 0, 0, 0))


def done(im, w, h):
    return im.resize((w, h), Image.LANCZOS)


def rr(d, box, r, **kw):
    d.rounded_rectangle([box[0] * S, box[1] * S, box[2] * S, box[3] * S], radius=r * S, **kw)


def bezel_plastic():
    """The cabinet's dark plastic surround with a lit lip on its inner edge (untinted). 96 px, slice 36; hole in the middle."""
    w = h = 96
    im = new(w, h)
    d = ImageDraw.Draw(im)
    rr(d, (0, 0, w - 1, h - 1), 24, fill=INK + (255,))
    rr(d, (3, 3, w - 4, h - 4), 21, fill=mix(CARPET, TRIM, 0.35) + (255,))
    # top bevel light
    rr(d, (3, 3, w - 4, h - 4), 21, outline=mix(TRIM, VIOLET, 0.5) + (255,), width=3 * S)
    # window: the field shows through
    hole = Image.new("L", im.size, 0)
    ImageDraw.Draw(hole).rounded_rectangle([14 * S, 14 * S, (w - 15) * S, (h - 15) * S], radius=12 * S, fill=255)
    # lip around the window: light then dark ring
    lip = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(lip)
    ld.rounded_rectangle([11 * S, 11 * S, (w - 12) * S, (h - 12) * S], radius=15 * S, fill=INK + (255,))
    ld.rounded_rectangle([12 * S, 12 * S, (w - 13) * S, (h - 13) * S], radius=14 * S, outline=lighten(VIOLET, 0.25) + (255,), width=2 * S)
    im.alpha_composite(lip)
    # cut the window, then lay a soft inner shadow along its edge so the field sits inside the cabinet
    im.putalpha(ImageChops.subtract(im.getchannel("A"), hole))
    inner = hole.filter(ImageFilter.GaussianBlur(5 * S))
    band = ImageChops.multiply(ImageChops.invert(inner), hole).point(lambda v: min(255, int(v * 1.5)))
    shadow = Image.new("RGBA", im.size, INK + (255,))
    shadow.putalpha(band)
    im.alpha_composite(shadow)
    return done(im, w, h)


def bezel_neon():
    """A thin white neon line with a soft glow, drawn around the window; takes the identity colour (ImageColor3). 96 px, slice 36."""
    w = h = 96
    im = new(w, h)
    glow = Image.new("L", im.size, 0)
    gd = ImageDraw.Draw(glow)
    gd.rounded_rectangle([12 * S, 12 * S, (w - 13) * S, (h - 13) * S], radius=14 * S, outline=255, width=5 * S)
    glow = glow.filter(ImageFilter.GaussianBlur(4 * S))
    line = Image.new("L", im.size, 0)
    ImageDraw.Draw(line).rounded_rectangle([13 * S, 13 * S, (w - 14) * S, (h - 14) * S], radius=13 * S, outline=255, width=2 * S + 2)
    a = ImageChops.lighter(glow.point(lambda v: int(v * 0.55)), line)
    solid = Image.new("RGBA", im.size, WHITE + (255,))
    solid.putalpha(a)
    return done(solid, w, h)


def rail_skin():
    """The cabinet side panel the cards and buttons sit on: dark plastic, a lit seam on the inside edge. 72 px, slice 24."""
    w = h = 72
    im = new(w, h)
    d = ImageDraw.Draw(im)
    rr(d, (0, 0, w - 1, h - 1), 16, fill=INK + (255,))
    rr(d, (2, 2, w - 3, h - 3), 14, fill=mix(CARPET, TRIM, 0.45) + (255,))
    # vertical sheen
    sheen = Image.new("RGBA", im.size, (0, 0, 0, 0))
    sd = ImageDraw.Draw(sheen)
    for y in range(h * S):
        t = y / (h * S)
        sd.line([(0, y), (w * S, y)], fill=WHITE + (int(26 * (1 - t)),))
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([2 * S, 2 * S, (w - 3) * S, (h - 3) * S], radius=14 * S, fill=255)
    sheen.putalpha(ImageChops.multiply(sheen.getchannel("A"), mask))
    im.alpha_composite(sheen)
    rr(d, (2, 2, w - 3, h - 3), 14, outline=mix(VIOLET, TRIM, 0.3) + (255,), width=2 * S)
    return done(im, w, h)


def wood_band():
    """The cafe table's wood surround with a lighter lip on its inner edge (untinted). 96 px, slice 36; hole in the middle."""
    w = h = 96
    im = new(w, h)
    d = ImageDraw.Draw(im)
    rr(d, (0, 0, w - 1, h - 1), 22, fill=INK + (255,))
    base = WOOD
    wood = Image.new("RGBA", im.size, (0, 0, 0, 0))
    wd = ImageDraw.Draw(wood)
    for y in range(h * S):
        t = y / (h * S)
        wd.line([(0, y), (w * S, y)], fill=mix(lighten(base, 0.1), darken(base, 0.25), t) + (255,))
    rng = random.Random(3)
    for _ in range(26):
        y = rng.randint(0, h * S)
        wd.line([(0, y), (w * S, y + rng.randint(-20, 20))], fill=darken(base, 0.4) + (60,), width=rng.choice([2, 3, 5]))
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([3 * S, 3 * S, (w - 4) * S, (h - 4) * S], radius=19 * S, fill=255)
    wood.putalpha(ImageChops.multiply(wood.getchannel("A"), mask))
    im.alpha_composite(wood)
    rr(d, (3, 3, w - 4, h - 4), 19, outline=lighten(WOOD, 0.35) + (255,), width=2 * S)
    lip = Image.new("RGBA", im.size, (0, 0, 0, 0))
    ld = ImageDraw.Draw(lip)
    ld.rounded_rectangle([11 * S, 11 * S, (w - 12) * S, (h - 12) * S], radius=12 * S, fill=INK + (255,))
    ld.rounded_rectangle([12 * S, 12 * S, (w - 13) * S, (h - 13) * S], radius=11 * S, outline=lighten(WOOD, 0.45) + (255,), width=3 * S)
    im.alpha_composite(lip)
    hole = Image.new("L", im.size, 0)
    ImageDraw.Draw(hole).rounded_rectangle([14 * S, 14 * S, (w - 15) * S, (h - 15) * S], radius=10 * S, fill=255)
    im.putalpha(ImageChops.subtract(im.getchannel("A"), hole))
    return done(im, w, h)


def plate():
    """A chunky HUD label plate (white, tinted by the screen) with a lit top and a darker lip. 64 x 40, slice 16."""
    w, h = 64, 40
    im = new(w, h)
    d = ImageDraw.Draw(im)
    rr(d, (0, 0, w - 1, h - 1), 14, fill=INK + (255,))
    base = Image.new("RGBA", im.size, (0, 0, 0, 0))
    bd = ImageDraw.Draw(base)
    for y in range(h * S):
        t = y / (h * S)
        bd.line([(0, y), (w * S, y)], fill=mix(WHITE, (170, 170, 190), t) + (255,))
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([3 * S, 3 * S, (w - 4) * S, (h - 4) * S], radius=11 * S, fill=255)
    base.putalpha(ImageChops.multiply(base.getchannel("A"), mask))
    im.alpha_composite(base)
    return done(im, w, h)


def pit():
    """A carved hole with a lit lower lip, for Mancala pits and stores (untinted). 64 px, slice 24."""
    w = h = 64
    im = new(w, h)
    d = ImageDraw.Draw(im)
    rr(d, (0, 2, w - 1, h - 1), 26, fill=lighten(WOOD, 0.4) + (255,))
    rr(d, (1, 1, w - 2, h - 3), 25, fill=darken(WOOD, 0.6) + (255,))
    inner = Image.new("RGBA", im.size, (0, 0, 0, 0))
    idr = ImageDraw.Draw(inner)
    for y in range(h * S):
        t = y / (h * S)
        idr.line([(0, y), (w * S, y)], fill=mix(darken(WOOD_DARK, 0.7), WOOD_DARK, t) + (255,))
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([4 * S, 4 * S, (w - 5) * S, (h - 6) * S], radius=22 * S, fill=255)
    inner.putalpha(ImageChops.multiply(inner.getchannel("A"), mask))
    im.alpha_composite(inner)
    return done(im, w, h)


def backdrop_night(w=256, h=128, seed=1):
    """Far layer of an arcade field: Ink to Plum gradient with a twinkle of stars and a faint city skyline (untinted). Stretches."""
    im = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 255))
    d = ImageDraw.Draw(im)
    for y in range(h * S):
        t = y / (h * S)
        d.line([(0, y), (w * S, y)], fill=mix(INK, PLUM, t ** 1.2) + (255,))
    rng = random.Random(seed)
    for _ in range(70):
        x, y = rng.randint(0, w * S), rng.randint(0, int(h * 0.7) * S)
        r = rng.choice([1, 1, 1.5, 2.5]) * S / 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=mix(CREAM, VIOLET, rng.random() * 0.5) + (rng.randint(90, 230),))
    # skyline
    x = 0
    while x < w:
        bw = rng.randint(12, 26)
        bh = rng.randint(14, 44)
        d.rectangle([x * S, (h - bh) * S, (x + bw) * S, h * S], fill=mix(CARPET, VIOLET, 0.18) + (255,))
        for wy in range(h - bh + 4, h - 4, 8):
            for wx in range(x + 3, x + bw - 3, 6):
                if rng.random() < 0.28:
                    d.rectangle([wx * S, wy * S, (wx + 2) * S, (wy + 3) * S], fill=mix(SUN, PEACH, rng.random()) + (200,))
        x += bw + rng.randint(0, 3)
    return done(im, w, h)


def floor_grid(w=128, h=64):
    """The near layer: a lit-edge floor with a perspective-free grid (tileable horizontally)."""
    im = Image.new("RGBA", (w * S, h * S), (0, 0, 0, 255))
    d = ImageDraw.Draw(im)
    for y in range(h * S):
        t = y / (h * S)
        d.line([(0, y), (w * S, y)], fill=mix(WALL, CARPET, t) + (255,))
    for gx in range(0, w, 16):
        d.line([(gx * S, 0), (gx * S, h * S)], fill=mix(VIOLET, WALL, 0.4) + (150,), width=S)
    for gy in range(8, h, 16):
        d.line([(0, gy * S), (w * S, gy * S)], fill=mix(VIOLET, WALL, 0.4) + (120,), width=S)
    d.rectangle([0, 0, w * S, 3 * S], fill=lighten(VIOLET, 0.3) + (255,))
    return done(im, w, h)


IMAGES = {
    "bezelPlastic": (bezel_plastic, (36, 36, 60, 60)),
    "bezelNeon": (bezel_neon, (36, 36, 60, 60)),
    "railSkin": (rail_skin, (24, 24, 48, 48)),
    "woodBand": (wood_band, (36, 36, 60, 60)),
    "plate": (plate, (16, 16, 48, 24)),
    "pit": (pit, (24, 24, 40, 40)),
    "backdropNight": (backdrop_night, None),
    "floorGrid": (floor_grid, None),
}


def build_all():
    out = {}
    for name, (fn, sl) in IMAGES.items():
        out[name] = (fn(), sl)
    return out
