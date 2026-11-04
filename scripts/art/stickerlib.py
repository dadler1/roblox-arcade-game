"""Sticker-style sprite drawing for the game screens (docs/ui/games-asset-list.md).

Every game sprite is built from parts (a mask, a colour). Each part gets a vertical gradient, a lit top edge, a shaded bottom edge,
an optional gloss ellipse and a dark inner outline; the whole sprite gets one chunky Ink outline. All sprites are drawn at 4x and
reduced, so edges are smooth. Colours come from the venue palette tokens (docs/venue-palette.md). Needs Pillow.
"""
from PIL import Image, ImageChops, ImageDraw, ImageFilter

SS = 4  # supersampling
CELL = 128

# Palette tokens (docs/venue-palette.md)
INK = (11, 9, 20)
CARPET = (18, 14, 34)
WALL = (26, 20, 48)
TRIM = (44, 36, 70)
PLUM = (54, 34, 66)
VIOLET = (80, 62, 130)
MAGENTA = (255, 60, 200)
CORAL = (255, 112, 92)
CORAL_DEEP = (200, 72, 76)
PEACH = (255, 172, 112)
PINK = (255, 120, 190)
LIME = (80, 255, 140)
SUN = (255, 210, 60)
PURPLE = (160, 100, 255)
ORANGE = (255, 140, 50)
CYAN = (60, 230, 255)
GOLD = (255, 196, 64)
GOLD_DEEP = (217, 154, 30)
WHITE = (255, 255, 255)
CREAM = (255, 240, 214)
SKY = (77, 184, 255)
MINT = (120, 240, 190)
LEAF = (60, 190, 100)
WOOD = (176, 120, 66)
WOOD_DARK = (110, 70, 36)
WOOD_LIGHT = (236, 214, 170)
BROWN = (120, 72, 40)
RED = (230, 60, 70)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def lighten(c, t):
    return mix(c, WHITE, t)


def darken(c, t):
    return mix(c, INK, t)


def u(v):
    """Cell units (0..128) to supersampled pixels."""
    return int(round(v * SS))


class Sprite:
    def __init__(self, w=CELL, h=CELL, outline=4.5, pad=0):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
        self.outline = outline
        self.alpha_all = Image.new("L", (w * SS, h * SS), 0)

    # -- masks ---------------------------------------------------------------------------------------------------
    def mask(self, fn):
        m = Image.new("L", self.img.size, 0)
        fn(ImageDraw.Draw(m))
        return m

    def ellipse(self, x, y, w, h):
        return self.mask(lambda d: d.ellipse([u(x), u(y), u(x + w), u(y + h)], fill=255))

    def circle(self, cx, cy, r):
        return self.ellipse(cx - r, cy - r, r * 2, r * 2)

    def rrect(self, x, y, w, h, r):
        return self.mask(lambda d: d.rounded_rectangle([u(x), u(y), u(x + w), u(y + h)], radius=u(r), fill=255))

    def poly(self, pts):
        return self.mask(lambda d: d.polygon([(u(px), u(py)) for px, py in pts], fill=255))

    def line(self, pts, width, round_caps=True):
        def fn(d):
            p = [(u(x), u(y)) for x, y in pts]
            d.line(p, fill=255, width=u(width), joint="curve")
            if round_caps:
                r = u(width) / 2
                for x, y in (p[0], p[-1]):
                    d.ellipse([x - r, y - r, x + r, y + r], fill=255)

        return self.mask(fn)

    def star(self, cx, cy, r_out, r_in, n=5, rot=-90):
        import math

        pts = []
        for i in range(n * 2):
            a = math.radians(rot + i * 180 / n)
            r = r_out if i % 2 == 0 else r_in
            pts.append((cx + math.cos(a) * r, cy + math.sin(a) * r))
        return self.poly(pts)

    # -- parts ---------------------------------------------------------------------------------------------------
    def part(self, mask, color, outline=None, gloss=True, shade=0.28, light=0.32, band=5.0, flat=False, ink_outline=True):
        """Adds one coloured part. `flat` skips the gradient and bands (for small details)."""
        ow = self.outline * 0.55 if outline is None else outline
        bbox = mask.getbbox()
        if not bbox:
            return mask
        if ow > 0 and ink_outline:
            grown = self._grow(mask, ow)
            self.img.alpha_composite(self._solid(grown, INK))
        base = self._solid(mask, color)
        if not flat:
            top, bot = lighten(color, light * 0.55), darken(color, shade * 0.9)
            x0, y0, x1, y1 = bbox
            grad = Image.new("RGBA", self.img.size, (0, 0, 0, 0))
            gd = ImageDraw.Draw(grad)
            h = max(1, y1 - y0)
            for y in range(y0, y1 + 1):
                t = (y - y0) / h
                gd.line([(x0, y), (x1, y)], fill=mix(top, bot, t) + (255,))
            base = Image.composite(grad, Image.new("RGBA", self.img.size, (0, 0, 0, 0)), mask)
            # lit top edge and shaded bottom edge
            up = ImageChops.offset(mask, 0, -u(band))
            down = ImageChops.offset(mask, 0, u(band))
            bottom_band = ImageChops.subtract(mask, up)
            top_band = ImageChops.subtract(mask, down)
            base.alpha_composite(self._solid(bottom_band.filter(ImageFilter.GaussianBlur(u(1.2))), darken(color, shade), 120, mask))
            base.alpha_composite(self._solid(top_band.filter(ImageFilter.GaussianBlur(u(1.2))), lighten(color, light), 150, mask))
        self.img.alpha_composite(base)
        if gloss and not flat:
            x0, y0, x1, y1 = bbox
            gw, gh = (x1 - x0), (y1 - y0)
            g = Image.new("L", self.img.size, 0)
            ImageDraw.Draw(g).ellipse([x0 + gw * 0.14, y0 + gh * 0.08, x0 + gw * 0.62, y0 + gh * 0.34], fill=255)
            g = ImageChops.multiply(g, mask).filter(ImageFilter.GaussianBlur(u(0.8)))
            self.img.alpha_composite(self._solid(g, WHITE, 120, mask))
        self.alpha_all = ImageChops.lighter(self.alpha_all, self._grow(mask, ow) if ow > 0 and ink_outline else mask)
        return mask

    def detail(self, mask, color, alpha=255):
        """A flat shape (eye, seam, shine) drawn over the parts, clipped to the sprite so far."""
        self.img.alpha_composite(self._solid(mask, color, alpha))

    def shine(self, x, y, w, h, alpha=170):
        m = ImageChops.multiply(self.ellipse(x, y, w, h).filter(ImageFilter.GaussianBlur(u(0.6))), self.img.getchannel("A"))
        self.detail(m, WHITE, alpha)

    # -- helpers -------------------------------------------------------------------------------------------------
    def _grow(self, mask, width):
        r = u(width)
        if r <= 0:
            return mask
        # round dilation: blur then threshold
        blurred = mask.filter(ImageFilter.GaussianBlur(r * 0.62))
        return blurred.point(lambda v: 255 if v > 14 else 0)

    def _solid(self, mask, color, alpha=255, clip=None):
        layer = Image.new("RGBA", self.img.size, color + (alpha,))
        a = mask if alpha == 255 else mask.point(lambda v: v * alpha // 255)
        if clip is not None:
            a = ImageChops.multiply(a, clip)
        layer.putalpha(a)
        return layer

    # -- output --------------------------------------------------------------------------------------------------
    def finish(self, outer=None, shadow=True):
        ow = self.outline if outer is None else outer
        out = Image.new("RGBA", self.img.size, (0, 0, 0, 0))
        alpha = self.img.getchannel("A")
        if ow > 0:
            grown = self._grow(alpha, ow * 0.5)
            out.alpha_composite(self._solid(grown, INK))
        out.alpha_composite(self.img)
        return out.resize((self.w, self.h), Image.LANCZOS)


def sheet(cols, rows, cell=CELL):
    return Image.new("RGBA", (cols * cell, rows * cell), (0, 0, 0, 0))


def paste(sh, sprite_img, col, row, cell=CELL):
    sh.alpha_composite(sprite_img, (col * cell, row * cell))


def preview(sh, path, scale=1, bg=(40, 34, 64)):
    back = Image.new("RGBA", sh.size, bg + (255,))
    d = ImageDraw.Draw(back)
    step = 32
    for y in range(0, sh.size[1], step):
        for x in range(0, sh.size[0], step):
            if (x // step + y // step) % 2:
                d.rectangle([x, y, x + step - 1, y + step - 1], fill=tuple(c + 10 for c in bg))
    back.alpha_composite(sh)
    if scale != 1:
        back = back.resize((int(back.size[0] * scale), int(back.size[1] * scale)), Image.LANCZOS)
    back.convert("RGB").save(path)
