"""Pixel-art drawing kit for the retro arcade sprites (ticket arcade-retro-art, R-0033; style docs/ui/arcade-retro-style.md and
docs/ui/arcade-hud-juice.md, target look docs/ui/arcade-hud-juice.html).

The unit is the AP ("art pixel"): 1 AP = 3 px in the game. Every sprite is drawn on an AP grid and saved with every AP baked to a
3 x 3 px block (nearest neighbour, no smoothing), so each sprite is a multiple of 3 px and sits on the game's 3 px grid. Colours are the
16 palette tokens of the style guide (D1) plus mixes toward Void or Paper for shading and dim stage tiles. Needs Pillow.

Outline rule (as the approved mockup draws it): slabs (keycaps, tabs, frames, cards) get a 1 AP Void outline, a lit top and left
edge, a shaded bottom and right edge and a hard 1 AP Void shadow down-right; object sprites carry their own Void pixels inside the 8 x 8
box (eyes, holes, seams) and are shaded by palette steps, with no extra outline.
"""
from PIL import Image

AP = 3  # px per art pixel

PAL = {
    "K": "#07060F",  # Void
    "N": "#15123A",  # Night
    "U": "#2B2468",  # Plum
    "B": "#2B3BFF",  # Blue
    "C": "#2EE6F5",  # Cyan
    "G": "#4CF06A",  # Lime
    "Y": "#FFE23A",  # Sun
    "O": "#FF8A1F",  # Orange
    "R": "#FF2E3E",  # Red
    "P": "#FF5FC8",  # Pink
    "V": "#9B5CFF",  # Violet
    "S": "#FFC49A",  # Peach
    "W": "#FFF4DC",  # Paper
    "g": "#8A86A8",  # Steel
    "T": "#A8541C",  # Brown
    "D": "#1E9A3C",  # Forest
}
TOKENS = set(PAL)


def _rgb(h):
    return tuple(int(h[i : i + 2], 16) for i in (1, 3, 5))


def _hex(c):
    return "#%02X%02X%02X" % tuple(max(0, min(255, round(v))) for v in c)


def mix(a, b, t):
    """Colour a moved t of the way toward colour b. a and b are '#rrggbb' strings or palette letters."""
    a = PAL.get(a, a)
    b = PAL.get(b, b)
    x, y = _rgb(a), _rgb(b)
    return _hex([p + (q - p) * t for p, q in zip(x, y)])


def col(c):
    return PAL.get(c, c)


def hi(c):
    return mix(c, "W", 0.4)


def lo(c):
    return mix(c, "K", 0.45)


# The mockup's 5 x 7 pixel font (digits and capitals), copied so labels in contact sheets and the digit strip match it.
_FT = (
    "0 .###./#...#/#..##/#.#.#/##..#/#...#/.###.|1 ..#../.##../..#../..#../..#../..#../.###.|2 .###./#...#/....#/...#./..#../.#.../#####"
    "|3 .###./#...#/....#/..##./....#/#...#/.###.|4 ...#./..##./.#.#./#..#./#####/...#./...#.|5 #####/#..../####./....#/....#/#...#/.###."
    "|6 ..##./.#.../#..../####./#...#/#...#/.###.|7 #####/....#/...#./..#../.#.../.#.../.#...|8 .###./#...#/#...#/.###./#...#/#...#/.###."
    "|9 .###./#...#/#...#/.####/....#/...#./.##..|A .###./#...#/#...#/#####/#...#/#...#/#...#|B ####./#...#/#...#/####./#...#/#...#/####."
    "|C .###./#...#/#..../#..../#..../#...#/.###.|D ####./#...#/#...#/#...#/#...#/#...#/####.|E #####/#..../#..../####./#..../#..../#####"
    "|F #####/#..../#..../####./#..../#..../#....|G .###./#...#/#..../#.###/#...#/#...#/.###.|H #...#/#...#/#...#/#####/#...#/#...#/#...#"
    "|I .###./..#../..#../..#../..#../..#../.###.|J ..###/...#./...#./...#./...#./#..#./.##..|K #...#/#..#./#.#../##.../#.#../#..#./#...#"
    "|L #..../#..../#..../#..../#..../#..../#####|M #...#/##.##/#.#.#/#.#.#/#...#/#...#/#...#|N #...#/##..#/#.#.#/#..##/#...#/#...#/#...#"
    "|O .###./#...#/#...#/#...#/#...#/#...#/.###.|P ####./#...#/#...#/####./#..../#..../#....|Q .###./#...#/#...#/#...#/#.#.#/#..#./.##.#"
    "|R ####./#...#/#...#/####./#.#../#..#./#...#|S .####/#..../#..../.###./....#/....#/####.|T #####/..#../..#../..#../..#../..#../..#.."
    "|U #...#/#...#/#...#/#...#/#...#/#...#/.###.|V #...#/#...#/#...#/#...#/#...#/.#.#./..#..|W #...#/#...#/#...#/#.#.#/#.#.#/##.##/#...#"
    "|X #...#/#...#/.#.#./..#../.#.#./#...#/#...#|Y #...#/#...#/.#.#./..#../..#../..#../..#..|Z #####/....#/...#./..#../.#.../#..../#####"
    "|! ..#../..#../..#../..#../..#../...../..#..|+ ...../..#../..#../#####/..#../..#../.....|. ...../...../...../...../...../.##../.##.."
    "|: ...../.##../.##../...../.##../.##../.....|- ...../...../...../#####/...../...../.....|x ...../#...#/.#.#./..#../.#.#./#...#/....."
)
FONT = {e[0]: e[2:].split("/") for e in _FT.split("|")}


class Grid:
    """A w x h grid of AP cells; each cell is None (clear) or a '#rrggbb' string."""

    def __init__(self, w, h):
        self.w, self.h = w, h
        self.d = [None] * (w * h)

    def put(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.d[y * self.w + x] = None if c is None else col(c)

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.d[y * self.w + x]
        return None

    def rect(self, x, y, w, h, c):
        for j in range(h):
            for i in range(w):
                self.put(x + i, y + j, c)

    def spr(self, x, y, rows, flip=False, mono=None):
        for j, r in enumerate(rows):
            for i, ch in enumerate(r[::-1] if flip else r):
                if ch not in ". ":
                    self.put(x + i, y + j, mono or ch)

    def blit(self, g, x, y):
        for j in range(g.h):
            for i in range(g.w):
                c = g.d[j * g.w + i]
                if c:
                    self.put(x + i, y + j, c)

    def text(self, x, y, s, c, shadow=None):
        """Mockup font: 5 x 7 glyphs on a 6 AP advance; optional hard shadow 1 AP down-right."""
        s = str(s)
        for paint, off in ([(shadow, 1)] if shadow else []) + [(c, 0)]:
            cx = x
            for ch in s:
                gl = FONT.get(ch.upper() if ch.upper() in FONT else ch)
                if gl:
                    for j, r in enumerate(gl):
                        for i, p in enumerate(r):
                            if p == "#":
                                self.put(cx + i + off, y + j + off, paint)
                cx += 6

    def scaled(self, k):
        g = Grid(self.w * k, self.h * k)
        for j in range(self.h):
            for i in range(self.w):
                c = self.d[j * self.w + i]
                if c:
                    g.rect(i * k, j * k, k, k, c)
        return g

    def flipped(self):
        g = Grid(self.w, self.h)
        for j in range(self.h):
            for i in range(self.w):
                g.d[j * self.w + (self.w - 1 - i)] = self.d[j * self.w + i]
        return g

    def mapped(self, fn):
        g = Grid(self.w, self.h)
        g.d = [fn(c) if c else None for c in self.d]
        return g

    def colours(self):
        return {c for c in self.d if c}

    def image(self, k=AP):
        im = Image.new("RGBA", (self.w * k, self.h * k), (0, 0, 0, 0))
        px = im.load()
        for j in range(self.h):
            for i in range(self.w):
                c = self.d[j * self.w + i]
                if c:
                    r, g, b = _rgb(c)
                    for dy in range(k):
                        for dx in range(k):
                            px[i * k + dx, j * k + dy] = (r, g, b, 255)
        return im


def parse(rows, name="?"):
    w = len(rows[0])
    for i, r in enumerate(rows):
        if len(r) != w:
            raise ValueError("%s: row %d is %d wide, expected %d: %r" % (name, i, len(r), w, r))
        bad = set(r) - TOKENS - set(". ")
        if bad:
            raise ValueError("%s: unknown palette letters %s" % (name, bad))
    g = Grid(w, len(rows))
    g.spr(0, 0, rows)
    return g


def rot90(rows):
    """Clockwise quarter turn of a map (list of strings)."""
    h, w = len(rows), len(rows[0])
    return ["".join(rows[h - 1 - j][i] for j in range(h)) for i in range(w)]


def swap(rows, table):
    return ["".join(table.get(ch, ch) for ch in r) for r in rows]


def dim(g, t):
    cache = {}
    return g.mapped(lambda c: cache.setdefault(c, mix(c, "K", t)))


def notch(n):
    def f(x, y, w, h):
        dx, dy = min(x, w - 1 - x), min(y, h - 1 - y)
        return not (dx < n and dy < n)

    return f


def slab(W, H, inside, face, hi_c=None, lo_c=None, ol="K", sh="K", shadow=True):
    """Port of the mockup's slab(): a mask, 1 AP outline, lit top-left, shaded bottom-right, hard 1 AP shadow down-right.
    The mask is W-1 x H-1 so the shadow has room; face(x, y, w, h) gives the base colour."""
    g = Grid(W, H)
    w, h = W - 1, H - 1

    def M(x, y):
        return 0 <= x < w and 0 <= y < h and inside(x, y, w, h)

    def F(x, y):
        return M(x, y) and M(x - 1, y) and M(x + 1, y) and M(x, y - 1) and M(x, y + 1)

    for y in range(H):
        for x in range(W):
            if M(x, y):
                if not F(x, y):
                    g.put(x, y, ol)
                    continue
                base = face(x, y, w, h)
                c = base
                if not F(x, y - 1) or not F(x - 1, y):
                    c = hi_c or hi(base)
                elif not F(x, y + 1) or not F(x + 1, y):
                    c = lo_c or lo(base)
                g.put(x, y, c)
            elif shadow and M(x - 1, y - 1):
                g.put(x, y, sh)
    return g


def stamp_rows(g, x, y, rows, mono=None):
    g.spr(x, y, rows, mono=mono)
    return g


def sheet_pack(entries, width=1024, pad=3):
    """entries: [(name, Grid)] -> (PIL image, {name: [x, y, w, h]}) with every AP baked to AP px. Shelf packing, pad px between."""
    x = y = row_h = 0
    placed = []
    for name, g in entries:
        w, h = g.w * AP, g.h * AP
        if x + w > width:
            x, y, row_h = 0, y + row_h + pad, 0
        placed.append((name, g, x, y))
        x += w + pad
        row_h = max(row_h, h)
    total = y + row_h
    ht = 1 << (max(total, 1) - 1).bit_length()
    sh = Image.new("RGBA", (width, ht), (0, 0, 0, 0))
    rects = {}
    for name, g, px, py in placed:
        sh.alpha_composite(g.image(), (px, py))
        rects[name] = [px, py, g.w * AP, g.h * AP]
    return sh, rects
