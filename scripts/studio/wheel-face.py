"""Draws the Prize Hall floor wheel's face decal (docs/cards/wheel-engaging.md, card B; neon palette per Daniel 2026-11-02).

python scripts/studio/wheel-face.py <out.png>   (needs Pillow: pip install Pillow in a venv)

1024x1024, an opaque circle on transparent corners. Eight equal wedges alternate glowing coral and teal on a deep
navy face with dark divider lines; one neon-outlined ornament sits in each wedge (star, ticket stub, dice, controller,
twice round); a ring of 24 teal pegs runs round the edge and a teal hub disc sits in the middle. No letters, no
rarity colours, no item art, no red with gold. The wheel's chrome rim, the teal pointer and the real Hub part are
parts, not decal.
"""
import math
import sys

from PIL import Image, ImageDraw, ImageFilter

S = 2048  # drawn at twice the size, then reduced
C = S // 2
NAVY = (10, 9, 24)
CORAL = (255, 122, 89)
TEAL = (47, 184, 172)
PEACH = (255, 207, 174)
HONEY = (255, 196, 64)
INK = (20, 16, 30)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def polar(angle_deg, radius):
    a = math.radians(angle_deg)
    return (C + math.sin(a) * radius, C - math.cos(a) * radius)


def wedge_layer(center_deg, color):
    """One wedge, brighter towards the edge, as its own RGBA layer."""
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    mask = Image.new("L", (S, S), 0)
    pts = [(C, C)]
    for k in range(0, 46):
        pts.append(polar(center_deg - 22.5 + k, C))
    ImageDraw.Draw(mask).polygon(pts, fill=255)
    grad = Image.new("RGB", (S, S), NAVY)
    px = grad.load()
    # a radial ramp: dark at the hub, the full colour at the edge
    for y in range(0, S, 2):
        for x in range(0, S, 2):
            d = math.hypot(x - C, y - C) / C
            c = lerp(lerp(NAVY, color, 0.25), color, min(1.0, d))
            px[x, y] = c
            if x + 1 < S:
                px[x + 1, y] = c
            if y + 1 < S:
                px[x, y + 1] = c
                if x + 1 < S:
                    px[x + 1, y + 1] = c
    layer.paste(grad, (0, 0), mask)
    return layer


def star(draw, cx, cy, r, color, width):
    pts = []
    for k in range(10):
        rr = r if k % 2 == 0 else r * 0.42
        a = math.radians(-90 + k * 36)
        pts.append((cx + math.cos(a) * rr, cy + math.sin(a) * rr))
    draw.polygon(pts, fill=INK, outline=color, width=width)


def ticket(draw, cx, cy, r, color, width):
    w, h = r * 1.5, r * 0.95
    draw.rounded_rectangle((cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2), radius=r * 0.18, fill=INK, outline=color, width=width)
    for ny in (cy - h / 2, cy + h / 2):
        draw.ellipse((cx - w * 0.06 - 8, ny - r * 0.16, cx + w * 0.06 + 8, ny + r * 0.16), fill=NAVY, outline=color, width=width // 2)
    draw.line((cx - w * 0.1, cy - h * 0.3, cx - w * 0.1, cy + h * 0.3), fill=color, width=width // 2)


def dice(draw, cx, cy, r, color, width):
    s = r * 1.2
    draw.rounded_rectangle((cx - s / 2, cy - s / 2, cx + s / 2, cy + s / 2), radius=r * 0.22, fill=INK, outline=color, width=width)
    for dx, dy in ((-1, -1), (1, -1), (0, 0), (-1, 1), (1, 1)):
        px, py = cx + dx * s * 0.25, cy + dy * s * 0.25
        draw.ellipse((px - 14, py - 14, px + 14, py + 14), fill=color)


def controller(draw, cx, cy, r, color, width):
    w, h = r * 1.7, r * 0.95
    draw.rounded_rectangle((cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2), radius=h * 0.45, fill=INK, outline=color, width=width)
    draw.line((cx - w * 0.28, cy - h * 0.2, cx - w * 0.28, cy + h * 0.2), fill=color, width=width)
    draw.line((cx - w * 0.28 - h * 0.2, cy, cx - w * 0.28 + h * 0.2, cy), fill=color, width=width)
    for dx in (0.22, 0.36):
        draw.ellipse((cx + w * dx - 16, cy - 16, cx + w * dx + 16, cy + 16), fill=color)


ORNAMENTS = [star, ticket, dice, controller, star, ticket, dice, controller]
COLORS = [CORAL, TEAL, CORAL, TEAL, CORAL, TEAL, CORAL, TEAL]
EDGE = [HONEY, PEACH, PEACH, HONEY, HONEY, PEACH, PEACH, HONEY]


def main():
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    face = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(face).ellipse((0, 0, S - 1, S - 1), fill=NAVY + (255,))
    for i in range(8):
        face.alpha_composite(wedge_layer(i * 45, COLORS[i]))
    draw = ImageDraw.Draw(face)
    for i in range(8):  # dark dividers with a faint light edge
        a = i * 45 + 22.5
        draw.line((C, C, *polar(a, C)), fill=INK + (255,), width=22)
    for i in range(8):
        cx, cy = polar(i * 45, C * 0.62)
        ORNAMENTS[i](draw, cx, cy, C * 0.17, EDGE[i] + (255,), 14)
    # the pegs: 24 teal dots between the dividers' ends
    for k in range(24):
        px, py = polar(k * 15 + 7.5, C * 0.925)
        draw.ellipse((px - 22, py - 22, px + 22, py + 22), fill=TEAL + (255,), outline=INK + (255,), width=6)
    draw.ellipse((C - C * 0.15, C - C * 0.15, C + C * 0.15, C + C * 0.15), fill=TEAL + (255,), outline=INK + (255,), width=10)
    # a neon glow just inside the edge
    glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse((26, 26, S - 27, S - 27), outline=PEACH + (200,), width=18)
    face.alpha_composite(glow.filter(ImageFilter.GaussianBlur(6)))
    # clip to the circle (transparent corners)
    mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(mask).ellipse((0, 0, S - 1, S - 1), fill=255)
    img.paste(face, (0, 0), mask)
    img.resize((1024, 1024), Image.LANCZOS).save(sys.argv[1])
    print("wrote", sys.argv[1])


if __name__ == "__main__":
    main()
