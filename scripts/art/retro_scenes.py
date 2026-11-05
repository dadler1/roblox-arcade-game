"""Assembly previews: the delivered retro assets composed into the seven 708 x 309 px arcade screens (236 x 103 AP) at 1:1 in-game size,
so Daniel can judge frame, stage, field, sprites, strips, keycaps and digits together. Positions follow docs/ui/arcade-hud-juice.md
section 3. This is a check of the art, not the screens: the real screens are built later by the games-ui tickets."""
import random

from PIL import Image, ImageDraw

import retro_sprites as RS
from retro_contact import _font, nine
from retrolib import AP, Grid, mix

SW, SH = 236, 103


def _libs():
    L = {name: dict(build()) for name, build in RS.SHEETS.items()}
    I = RS.build_images()
    return L, I


def _slap(g, sl):
    return (sl[0] // AP, sl[1] // AP, g.w - sl[2] // AP, g.h - sl[3] // AP)


def _tint(g, rgb):
    return g.mapped(lambda c: "#%02X%02X%02X" % tuple(int(int(c[i : i + 2], 16) * v / 255) for i, v in zip((1, 3, 5), rgb)))


def _rgb(h):
    return tuple(int(h[i : i + 2], 16) for i in (1, 3, 5))


def tilefill(g, tile, x, y, w, h, alt=None):
    for j in range(0, h, tile.h):
        for i in range(0, w, tile.w):
            t = alt if (alt is not None and ((i // tile.w) + (j // tile.h)) % 2) else tile
            sub = Grid(min(t.w, w - i), min(t.h, h - j))
            for b in range(sub.h):
                for a in range(sub.w):
                    sub.d[b * sub.w + a] = t.d[b * t.w + a]
            g.blit(sub, x + i, y + j)


def lit(ident):
    return mix(ident, "N", 0.5)


def bevel_field(g, x, y, w, h, ident, fill=None):
    c = fill or lit(ident)
    g.rect(x, y, w, h, c)
    dk, lt = mix(c, "K", 0.7), mix(c, "W", 0.3)
    g.rect(x - 1, y - 1, w + 2, 1, dk)
    g.rect(x - 1, y, 1, h, dk)
    g.rect(x - 1, y + h, w + 2, 1, lt)
    g.rect(x + w, y, 1, h, lt)


def stat(g, L, x, y, icon, digits):
    g.blit(L["rhud"][icon], x + 1, y)
    g.text(x + 10, y, digits, "W", "K")


def bar(g, I, kind, x, y, w):
    src, sl = I[kind]
    g.blit(nine(src, _slap(src, sl), w, 13), x, y)


def frame(g, I, name, ident):
    src, sl = I[name]
    ap = _slap(src, sl)
    g.blit(nine(src, ap, SW, SH), 0, 0)
    if name + "Stripe" in I:
        st, ssl = I[name + "Stripe"]
        g.blit(_tint(nine(st, ap, SW, SH), _rgb(mix(ident, "W", 0))), 0, 0)
    return ap


def leave(g, L, x=None, y=2):
    g.blit(L["rhud"]["leaveUp"], x if x is not None else SW - 7 - 13, y)


def pad(g, L, x, y, icon, flip=False, down=False):
    g.blit(L["rhud"]["padDown" if down else "padUp"], x, y)
    g.blit(L["rhud"][icon], x + 9, y + (6 if down else 3))


def scene_snake(L, I):
    g = Grid(SW, SH)
    s, t, b = 7, 2, 2
    tilefill(g, L["rsnake"]["grassA"], s, t, SW - 2 * s, SH - t - b, L["rsnake"]["grassB"])
    rnd = random.Random(3)
    for nm in ("bush", "tree", "mush", "bush", "rock", "tree", "flower", "mush"):
        for side in (0, 1):
            x = (s + 6 + rnd.randrange(0, 40)) if side == 0 else (SW - s - 16 - rnd.randrange(0, 40))
            g.blit(L["rsnake"][nm], x, t + 14 + rnd.randrange(0, 70))
    fx, fy, fw, fh = 74, 7, 88, 88
    blk = L["rsnake"]["wallBlock"]
    for k in range(0, fw, 4):
        for yy in (fy, fy + fh - 4):
            g.blit(blk, fx + k, yy)
    for k in range(4, fh - 4, 4):
        for xx in (fx, fx + fw - 4):
            g.blit(blk, xx, fy + k)
    ix, iy, iw, ih = fx + 4, fy + 4, fw - 8, fh - 8
    bevel_field(g, ix, iy, iw, ih, "G", lit("G"))
    for cy in range(ih // 8):
        for cx in range(iw // 8):
            if (cx + cy) % 2:
                g.rect(ix + cx * 8, iy + cy * 8, 8, 8, mix(lit("G"), "K", 0.14))
    sn = L["rsnake"]
    cells = [(7, 5, "tailL"), (6, 5, "bodyB"), (5, 5, "bodyA"), (4, 5, "bodyB"), (3, 5, "bodyA"), (3, 4, "bodyB"), (3, 3, "headU")]
    # tail at the end (right of the body), head at the other
    cells = [(8, 5, "tailR"), (7, 5, "bodyB"), (6, 5, "bodyA"), (5, 5, "bodyB"), (4, 5, "bodyA"), (4, 4, "bodyB"), (4, 3, "headU")]
    for cx, cy, nm in cells:
        g.blit(sn[nm], ix + cx * 8, iy + cy * 8)
    g.blit(sn["apple"], ix + 2 * 8, iy + 1 * 8)
    g.blit(sn["goldApple"], ix + 7 * 8, iy + 2 * 8)
    g.blit(sn["cherry"], ix + 1 * 8, iy + 7 * 8)
    g.blit(sn["orange"], ix + 8 * 8, iy + 8 * 8)
    bar(g, I, "tabTopL", s, t, 45)
    stat(g, L, s, t + 3, "iStar", "12")
    stat(g, L, s + 25, t + 3, "iFlame", "3")
    bar(g, I, "tabTopR", SW - s - 15, t, 15)
    leave(g, L)
    bar(g, I, "tabBottomL", s, SH - b - 13, 32)
    stat(g, L, s, SH - b - 10, "iCrown", "40")
    frame(g, I, "frameCabinet", "G")
    return g


def scene_snacks(L, I):
    g = Grid(SW, SH)
    s, t, b = 7, 2, 2
    ix, iy, iw, ih = s, t, SW - 2 * s, SH - t - b
    sn = L["rsnacks"]
    tilefill(g, sn["wallStripe"], ix, iy, iw, ih)
    floor_y = iy + ih - 24
    tilefill(g, sn["floorA"], ix, floor_y, iw, 24, sn["floorB"])
    g.rect(ix, floor_y, iw, 1, "W")
    # the lit field is the whole screen minus the stage rim: here a lit window with a bevel
    bevel_field(g, ix + 3, iy + 14, iw - 6, ih - 14 - 3, "Y", lit("O"))
    g.rect(ix + 3, floor_y, iw - 6, ih - (floor_y - iy) - 3, mix("U", "O", 0.18))
    for i, (nm, x, y) in enumerate((("donut", 40, 24), ("cookie", 90, 40), ("pizza", 140, 28), ("bowling", 180, 52), ("cupcake", 60, 60), ("donutGolden", 120, 66))):
        g.blit(sn[nm], x, y)
    g.blit(sn["mower"], 28, floor_y + 4)
    g.blit(sn["basket"], 108, floor_y + 6)
    g.blit(sn["stunSpark"], 112, floor_y - 3)
    g.blit(sn["warn"], 188, 22)
    bar(g, I, "barTop", s, t, SW - 2 * s)
    stat(g, L, s, t + 3, "iStar", "26")
    stat(g, L, 107, t + 3, "iClock", "41")
    leave(g, L)
    bar(g, I, "tabBottomL", s, SH - b - 13, 20)
    stat(g, L, s, SH - b - 10, "iFlame", "4")
    bar(g, I, "tabBottomR", SW - s - 32, SH - b - 13, 32)
    stat(g, L, SW - s - 32, SH - b - 10, "iCrown", "60")
    pad(g, L, s + 2, 62, "padMove")
    frame(g, I, "frameCabinet", "Y")
    return g


def scene_toss(L, I):
    g = Grid(SW, SH)
    s, t, b = 7, 2, 2
    ix, iy, iw, ih = s, t, SW - 2 * s, SH - t - b
    tz = L["rtoss"]
    tilefill(g, tz["netTile"], ix, iy, iw, ih)
    hz = iy + ih - 30
    tilefill(g, tz["woodA"], ix, hz, iw, 30, tz["woodB"])
    g.rect(ix, hz, iw, 1, "W")
    for k in range(10):
        g.blit(tz["crowd"], ix + k * 24 % (iw - 24) + (k % 3) * 5, hz - 7)
    bevel_field(g, ix + 3, iy + 13, iw - 6, ih - 13 - 3, "O", lit("O"))
    g.rect(ix + 3, hz + 4, iw - 6, ih - (hz - iy) - 4 - 3, mix("T", "K", 0.35))
    g.blit(tz["backboard"], 108, iy + 22)
    g.blit(tz["hoopSwish2"], 110, iy + 38)
    g.blit(tz["ball"], 66, hz + 4)
    g.blit(tz["flameTrail"], 58, hz - 6)
    g.blit(tz["ball"], 150, hz - 30)
    bar(g, I, "barTop", s, t, SW - 2 * s)
    stat(g, L, s, t + 3, "iStar", "18")
    stat(g, L, 107, t + 3, "iClock", "32")
    leave(g, L)
    bar(g, I, "tabBottomL", s, SH - b - 13, 20)
    stat(g, L, s, SH - b - 10, "iFlame", "2")
    frame(g, I, "frameHoop", "O")
    return g


def scene_runner(L, I):
    g = Grid(SW, SH)
    s, t, b = 7, 2, 2
    ix, iy, iw, ih = s, t, SW - 2 * s, SH - t - b
    rn = L["rrunner"]
    tilefill(g, rn["stars"], ix, iy, iw, ih)
    hz = iy + ih - 30
    for x in range(ix, ix + iw, 56):
        g.blit(rn["ridge"], x, hz - 15)
    g.blit(rn["planet"], ix + 28, iy + 20)
    tilefill(g, rn["moonA"], ix, hz, iw, 30, rn["moonB"])
    g.blit(rn["crater"], 120, hz + 10)
    g.blit(rn["crater"], 30, hz + 18)
    bevel_field(g, ix + 3, iy + 13, iw - 6, ih - 13 - 3, "V", mix("N", "V", 0.25))
    ground = hz + 12
    g.rect(ix + 3, ground, iw - 6, ih - (ground - iy) - 3, mix("g", "K", 0.55))
    g.rect(ix + 3, ground, iw - 6, 1, "W")
    g.blit(rn["run1"], 40, ground - 8)
    g.blit(rn["token1"], 80, ground - 22)
    g.blit(rn["token2"], 96, ground - 22)
    g.blit(rn["crusher"], 130, ground - 24)
    g.blit(rn["droneRed"], 165, ground - 30)
    g.blit(rn["doorShut"], 205, ground - 8)
    g.blit(rn["checkpoint"], 70, ground - 8)
    bar(g, I, "barTop", s, t, SW - 2 * s)
    stat(g, L, s, t + 3, "iStar", "9")
    stat(g, L, 107, t + 3, "iClock", "27")
    leave(g, L)
    bar(g, I, "tabBottomL", s, SH - b - 13, 20)
    stat(g, L, s, SH - b - 10, "iFlame", "3")
    pad(g, L, s + 2, 62, "padBolt")
    pad(g, L, SW - s - 37, 62, "padJump")
    frame(g, I, "frameCabinet", "V")
    return g


def scene_racers(L, I):
    g = Grid(SW, SH)
    s, t, b = 7, 2, 4
    ix, iy, iw, ih = s, t, SW - 2 * s, SH - t - b
    rc = L["rracers"]
    hz = iy + 32
    g.rect(ix, iy, iw, hz - iy, mix("U", "K", 0.55))
    for x in range(ix, ix + iw, 34):
        g.blit(rc["hills"], x, hz - 9)
    tilefill(g, rc["grassBandA"], ix, hz, iw, ih - (hz - iy), rc["grassBandB"])
    fx, fw = 126 // 3 * 1, 0
    # road: trapezoid, kerbs alternate
    cx = SW // 2
    for y in range(hz, iy + ih):
        half = 10 + (y - hz) * 100 // 70
        band = ((y - hz) // 4) % 2
        for x in range(cx - half - 2, cx + half + 3):
            if x < ix or x >= ix + iw:
                continue
            edge = abs(x - cx) > half - 1
            g.put(x, y, ("R" if band else "W") if edge else mix("g", "K", 0.55))
        if band:
            g.rect(cx, y, 1, 2, "W")
    for x, y, nm in ((cx - 70, hz + 4, "pine"), (cx + 62, hz + 8, "pine"), (cx - 100, hz + 20, "pine"), (cx + 90, hz + 26, "pine"), (cx - 40, hz + 1, "post")):
        g.blit(rc[nm], x, y)
    g.blit(rc["rock"], cx + 18, hz + 20)
    g.blit(rc["carCyan"], cx - 20, hz + 8)
    g.blit(rc["carLime"], cx + 12, hz + 14)
    g.blit(rc["carRed"], cx - 4, iy + ih - 12)
    g.blit(rc["boost"], cx - 4, hz + 36)
    g.blit(rc["finishBanner"], cx - 12, hz - 2)
    bar(g, I, "tabTopL", s, t, 20)
    stat(g, L, s, t + 3, "iTrophy", "2")
    bar(g, I, "tabTopR", SW - s - 15, t, 15)
    leave(g, L)
    bar(g, I, "tabBottomL", s, SH - b - 13, 39)
    g.blit(L["rhud"]["iCar"], s + 1, SH - b - 10)
    for i in range(1, 26, 3):
        g.rect(s + 9 + i, SH - b - 7, 2, 1, "Y" if i < 9 else mix("g", "W", 0.25))
    g.blit(L["rhud"]["iFlag"], s + 36, SH - b - 10)
    pad(g, L, s + 2, 58, "padLeft")
    pad(g, L, SW - s - 37, 58, "padRight", down=True)
    frame(g, I, "frameRig", "C")
    for x in range(s, SW - s, 6):
        g.blit(L["rframes"]["gaugeTile"], x, SH - 4 + 1)
    return g


def scene_bricks(L, I):
    g = Grid(SW, SH)
    s, t, b = 7, 2, 2
    ix, iy, iw, ih = s, t, SW - 2 * s, SH - t - b
    br = L["rbricks"]
    cols = ["Red", "Orange", "Yellow", "Green", "Cyan", "Violet"]
    for j in range(0, ih, 4):
        nm = "wall" + cols[(j // 4) % 6]
        off = 4 if (j // 4) % 2 else 0
        for i in range(-8, iw, 8):
            g.blit(br[nm], ix + i + off, iy + j)
    fx, fw = 54, 128
    bevel_field(g, fx, iy + 1, fw, ih - 2, "B", lit("B"))
    for j, nm in enumerate(["brickRed", "brickOrange", "brickYellow", "brickGreen", "brickCyan", "brickViolet"]):
        for i in range(16):
            if j == 2 and i in (5, 6):
                continue
            n = nm if not (j == 0 and i in (3,)) else "brickBoom"
            g.blit(br[n], fx + i * 8, iy + 16 + j * 4)
    g.blit(br["brickSteel"], fx + 40, iy + 24 + 2)
    g.blit(br["brickWide"], fx + 56, iy + 46)
    for k in range(1, 6):
        g.blit(br["trail%d" % k], fx + 60 + k * 3, iy + 80 - k * 4)
    g.blit(br["ball"], fx + 78, iy + 66)
    g.blit(br["paddleCyan"], fx + 56, iy + ih - 12)
    bar(g, I, "tabTopL", s, t, 36)
    stat(g, L, s, t + 3, "iHeart", "3")
    stat(g, L, s + 20, t + 3, "iFlame", "5")
    bar(g, I, "tabTopR", SW - s - 15, t, 15)
    leave(g, L)
    frame(g, I, "frameCabinet", "B")
    return g


def scene_bagel(L, I):
    g = Grid(SW, SH)
    s = 3
    ix, iy, iw, ih = s, s, SW - 2 * s, SH - 2 * s
    bg = L["rbagel"]
    tilefill(g, bg["tableTile"], ix, iy, iw, ih)
    cy = iy + ih // 2
    for y in range(iy, iy + ih, 4):
        g.blit(bg["centerDash"], SW // 2 - 1, y)
    g.rect(ix + 3, iy, 1, ih, "R")
    g.rect(ix + iw - 4, iy, 1, ih, "R")
    g.blit(bg["creaseL"], ix + 3, cy - 12)
    g.blit(bg["creaseR"], ix + iw - 15, cy - 12)
    g.blit(bg["goalSlotL"], 0, cy - 8)
    g.blit(bg["goalSlotR"], SW - 3, cy - 8)
    for x, y in ((ix - 2, iy - 2), (ix + iw, iy - 2), (ix - 2, iy + ih), (ix + iw, iy + ih)):
        g.blit(bg["cornerMark"], x, y)
    g.blit(bg["paddleCyanV"], ix + 14, cy - 8)
    g.blit(bg["paddleRedV"], ix + iw - 17, cy - 3)
    g.blit(bg["bagel"], 120, cy - 18)
    g.blit(bg["smashStar"], 150, cy + 10)
    bar(g, I, "tabTopR", SW - s - 15, s, 15)
    leave(g, L, SW - s - 14, s + 2)
    bar(g, I, "tabBottomL", s, SH - s - 13, 20)
    stat(g, L, s, SH - s - 10, "iPadCyan", "2")
    bar(g, I, "tabBottomR", SW - s - 20, SH - s - 13, 20)
    stat(g, L, SW - s - 20, SH - s - 10, "iPadRed", "1")
    frame(g, I, "frameTable", "T")
    return g


SCENES = [
    ("Snake", scene_snake),
    ("Snack Drop", scene_snacks),
    ("Basket Toss", scene_toss),
    ("Run and Escape", scene_runner),
    ("Mountain Racers", scene_racers),
    ("Brick Buddies", scene_bricks),
    ("Bagel Tennis", scene_bagel),
]


def render_all():
    L, I = _libs()
    f = _font(14)
    pad_px = 12
    ims = [(name, fn(L, I).image(AP)) for name, fn in SCENES]
    w = SW * AP + 2 * pad_px
    h = sum(im.size[1] + 34 for _, im in ims) + pad_px
    out = Image.new("RGBA", (w, h), (21, 18, 58, 255))
    d = ImageDraw.Draw(out)
    y = pad_px
    for name, im in ims:
        d.text((pad_px, y), "%s  (assembly check, 708 x 309 px at 1:1; not the built screen)" % name, fill=(255, 244, 220), font=f)
        out.alpha_composite(im, (pad_px, y + 22))
        y += im.size[1] + 34
    return out
