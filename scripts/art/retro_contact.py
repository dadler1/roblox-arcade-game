"""Contact sheets for the retro arcade art (what Daniel approves). Every sprite is shown at 6 px per AP (twice its in-game size),
on Night, with its name and size in AP under it; the 9-slice images are shown stretched to a sample size the way the game stretches them."""
from PIL import Image, ImageDraw, ImageFont

from retrolib import AP, Grid, mix

K = 6  # px per AP in a contact sheet
BG = (21, 18, 58)
TILE = (31, 27, 76)
INK = (255, 244, 220)
WIDTH = 1500


def _font(size=12):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def nine(src, sl, W, H):
    """Nearest-neighbour 9-slice of Grid src with border widths sl = (left, top, right, bottom) in AP to a W x H AP grid."""
    l, t, r, b = sl
    out = Grid(W, H)
    cw, ch = src.w - l - r, src.h - t - b
    for y in range(H):
        if y < t:
            sy = y
        elif y >= H - b:
            sy = src.h - (H - y)
        else:
            sy = t + min((y - t) * ch // max(1, H - t - b), ch - 1)
        for x in range(W):
            if x < l:
                sx = x
            elif x >= W - r:
                sx = src.w - (W - x)
            else:
                sx = l + min((x - l) * cw // max(1, W - l - r), cw - 1)
            out.d[y * W + x] = src.d[sy * src.w + sx]
    return out


def _tile_image(cells, title, cols_hint=None):
    """cells: [(label, PIL image already scaled)]. Flows left to right, wraps at WIDTH."""
    f = _font(12)
    big = _font(18)
    pad, label_h = 14, 30
    x = y = pad
    row_h = 0
    pos = []
    top = 44
    y = top
    for label, im in cells:
        w = max(im.size[0], 8 * K, len(label) * 7) + 8
        if x + w + pad > WIDTH:
            x, y, row_h = pad, y + row_h + pad, 0
        pos.append((label, im, x, y, w))
        x += w + pad
        row_h = max(row_h, im.size[1] + label_h)
    out = Image.new("RGBA", (WIDTH, y + row_h + pad), BG + (255,))
    d = ImageDraw.Draw(out)
    d.text((pad, 12), title, fill=INK, font=big)
    for label, im, px, py, w in pos:
        d.rectangle([px - 4, py - 4, px + w - 4, py + im.size[1] + label_h - 8], fill=TILE)
        out.alpha_composite(im, (px, py))
        d.text((px, py + im.size[1] + 4), label, fill=INK, font=f)
    return out


def contact(sheet, entries):
    cells = []
    for name, g in entries:
        im = g.image(K)
        cells.append(("%s %dx%d" % (name, g.w, g.h), im))
    return _tile_image(cells, "%s  (%d sprites, 6 px per AP = 2x in-game; AP = 3 px in game)" % (sheet, len(entries)))


def _tint(g, rgb):
    out = g.mapped(lambda c: "#%02X%02X%02X" % tuple(int(int(c[i : i + 2], 16) * v / 255) for i, v in zip((1, 3, 5), rgb)))
    return out


def contact_images(entries):
    """entries: [(name, Grid, slice px or None)]. Stripe layers are composited onto their frame tinted Cyan; the rest shown stretched."""
    by = {n: (g, sl) for n, g, sl in entries}
    cells = []
    for name, g, sl in entries:
        if name.endswith("Stripe"):
            continue
        slap = tuple(v // AP for v in (sl[0], sl[1], g.w * AP - sl[2], g.h * AP - sl[3])) if sl else None
        if name.startswith("frame"):
            W, H = 56, 26
            body = nine(g, slap, W, H)
            if name + "Stripe" in by:
                sg, ssl = by[name + "Stripe"]
                st = nine(sg, slap, W, H)
                body.blit(_tint(st, (46, 230, 245)).mapped(lambda c: mix(c, "K", 0.0)), 0, 0)
            bg = Grid(W, H)
            bg.rect(0, 0, W, H, "N")
            bg.blit(body, 0, 0)
            cells.append(("%s %dx%d -> %dx%d" % (name, g.w, g.h, W, H), bg.image(4)))
        elif name.startswith("bar") or name.startswith("tab"):
            W = 41 if name.startswith("bar") else 25
            bg = Grid(W, 13)
            bg.rect(0, 0, W, 13, "N")
            bg.blit(nine(g, slap, W, 13), 0, 0)
            cells.append(("%s %dx%d -> %dx13" % (name, g.w, g.h, W), bg.image(K)))
        elif name.startswith("key"):
            bg = Grid(35, 20)
            bg.rect(0, 0, 35, 20, "N")
            bg.blit(nine(g, slap, 35, 20), 0, 0)
            cells.append(("%s %dx%d -> 35x20" % (name, g.w, g.h), bg.image(4)))
        else:
            W, H = (45, 24) if name != "ribbon" else (45, 9)
            bg = Grid(W, H)
            bg.rect(0, 0, W, H, "N")
            bg.blit(nine(g, slap, W, H), 0, 0)
            cells.append(("%s %dx%d -> %dx%d" % (name, g.w, g.h, W, H), bg.image(5)))
    return _tile_image(cells, "rimages: 9-slice pictures (frames with the identity stripe tinted Cyan; keys, bars, tabs, cards stretched)")
