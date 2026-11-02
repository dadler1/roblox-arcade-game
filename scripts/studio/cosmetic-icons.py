"""Makes cosmetic icons from Studio screenshots (docs/cosmetics-plan-150.md, "Icons").

Method used for the 135 wave-2 icons (2026-11-02):
1. In Studio (Edit), clone each item from ReplicatedStorage.Assets.Cosmetics onto a row on a flat Neon magenta
   (255, 0, 255) wall, two items per camera shot: particle emitters, lights and attachments removed, scaled so the
   item's world-aligned width is 0.84 of its cell, turned 32 degrees, camera FOV 12 at 200 studs and tilted 20
   degrees down. Preload the meshes (ContentProvider:PreloadAsync) or they render grey or missing. Use a fresh
   clone of any helper ModuleScript when you require it (execute_luau caches modules).
2. `screen_capture` each pair (the 1282x753 JPEG lands in the Claude tool-results folder).
3. Run this script on a manifest: [{"file": "<jpg>", "ids": ["A", "B"], "rarity": {"A": "Common", ...}}].
   It floods the magenta from the border, removes enclosed magenta (rings, balls), trims, adds a soft rarity glow
   and writes <id>.png (512x512, transparent). Needs Pillow (`pip install Pillow` in a venv).
4. Serve the output folder on localhost (`python -m http.server 8765`) and call the Studio MCP `upload_image` with
   the URLs, 8 to 16 at a time (33 at once times out). It returns an rbxassetid per file; put it in `Catalog.luau`
   as `icon = "rbxassetid://..."`.
Why magenta: a screenshot has no transparency, so the backdrop has to be a colour that no item uses.

python scripts/studio/cosmetic-icons.py <manifest.json> <outdir>
manifest: [{"file": "<jpg path>", "ids": ["A", ... up to 6, row-major, left to right], "rarity": {"A": "Common", ...}}]
Each cell: flood-fill the magenta backdrop from the cell border, trim, pad to a square, add a soft rarity glow,
resize to 512 and save <id>.png (transparent background).
"""
import json
import os
import sys

from PIL import Image, ImageChops, ImageDraw, ImageFilter

GLOW = {
    "Common": (170, 178, 189),
    "Rare": (64, 156, 255),
    "Epic": (176, 92, 255),
    "Legendary": (255, 184, 48),
}
KEY = (255, 0, 255)
MARK = (1, 2, 3)
OUT = 512
COLS, ROWS = 2, 1  # two items per shot, side by side


def key_out(cell):
    """Returns an RGBA image whose backdrop (connected to the cell border) is transparent."""
    rgb = cell.convert("RGB")
    w, h = rgb.size
    work = rgb.copy()
    seeds = []
    for x in range(0, w, 24):
        seeds += [(x, 0), (x, h - 1)]
    for y in range(0, h, 24):
        seeds += [(0, y), (w - 1, y)]
    for seed in seeds:
        px = work.getpixel(seed)
        if px != MARK and sum(abs(px[i] - KEY[i]) for i in range(3)) < 200:
            ImageDraw.floodfill(work, seed, MARK, thresh=70)
    # background where the work image is the marker colour
    mark = Image.new("RGB", work.size, MARK)
    diff = ImageChops.difference(work, mark).convert("L")
    alpha = diff.point(lambda v: 0 if v < 3 else 255)
    # enclosed holes (a ring, a ball) are not reached from the border: take out anything that is still key-coloured
    r, g, bl = rgb.split()
    magenta = ImageChops.multiply(ImageChops.multiply(r.point(lambda v: 255 if v > 200 else 0), g.point(lambda v: 255 if v < 75 else 0)), bl.point(lambda v: 255 if v > 200 else 0))
    magenta = magenta.filter(ImageFilter.MaxFilter(3))
    alpha = ImageChops.multiply(alpha, magenta.point(lambda v: 0 if v else 255))
    alpha = alpha.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.7))
    out = rgb.copy().convert("RGBA")
    out.putalpha(alpha)
    return out


def despill(img):
    """Takes the magenta fringe off edge pixels: where green is far below red and blue, pull red and blue down."""
    r, g, b, a = img.split()
    px = img.load()
    w, h = img.size
    a_px = a.load()
    for y in range(h):
        for x in range(w):
            if 0 < a_px[x, y] < 255:
                pr, pg, pb, pa = px[x, y]
                limit = pg + 40
                if pr > limit and pb > limit:
                    px[x, y] = (min(pr, limit), pg, min(pb, limit), pa)
    return img


def make_icon(cell, rarity):
    item = despill(key_out(cell))
    bbox = item.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    if not bbox:
        return None
    item = item.crop(bbox)
    side = int(max(item.size) / 0.84)
    canvas = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    canvas.alpha_composite(item, ((side - item.width) // 2, (side - item.height) // 2))
    canvas = canvas.resize((OUT, OUT), Image.LANCZOS)
    # soft glow behind the item
    glow = Image.new("RGBA", (OUT, OUT), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse((OUT * 0.08, OUT * 0.08, OUT * 0.92, OUT * 0.92), fill=GLOW[rarity] + (150,))
    glow = glow.filter(ImageFilter.GaussianBlur(OUT * 0.09))
    glow.alpha_composite(canvas)
    return glow


def main():
    manifest = json.load(open(sys.argv[1], encoding="utf-8"))
    outdir = sys.argv[2]
    os.makedirs(outdir, exist_ok=True)
    made, empty = 0, []
    for shot in manifest:
        sheet = Image.open(shot["file"]).convert("RGB")
        w, h = sheet.size
        cw, ch = w / COLS, h / ROWS
        for i, item_id in enumerate(shot["ids"]):
            col, row = i % COLS, i // COLS
            cell = sheet.crop((round(col * cw), round(row * ch), round((col + 1) * cw), round((row + 1) * ch)))
            icon = make_icon(cell, shot["rarity"][item_id])
            if icon is None:
                empty.append(item_id)
                continue
            icon.save(os.path.join(outdir, item_id + ".png"))
            made += 1
    print("made", made, "empty", empty)


if __name__ == "__main__":
    main()
