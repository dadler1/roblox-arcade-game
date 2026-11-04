"""Builds every game-art sheet into art/games/<sheet>.png and a manifest art/games/manifest.json.

usage: python scripts/art/make_sheets.py [sheet ...]   (default: all)
Sheets are modules named sheet_<name>.py with build() -> (PIL image, [names row-major], columns).
Needs Pillow (a venv: python -m venv v; v/Scripts/pip install Pillow).
"""
import importlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
OUT = os.path.join(HERE, "..", "..", "art", "games")
ALL = ["common", "boards", "balls", "snake", "snacks", "runner", "racers"]


def main(names):
    os.makedirs(OUT, exist_ok=True)
    manifest_path = os.path.join(OUT, "manifest.json")
    manifest = {}
    if os.path.exists(manifest_path):
        with open(manifest_path, encoding="utf-8") as f:
            manifest = json.load(f)
    from stickerlib import preview

    import arcade_sprites

    for name in [n for n in (names or ALL) if n != "images"]:
        if name in arcade_sprites.SHEETS:
            img, rects = arcade_sprites.pack(arcade_sprites.SHEETS[name])
        else:
            mod = importlib.import_module("sheet_" + name)
            img, cells, cols = mod.build()
            rects = {c: [(i % cols) * 128, (i // cols) * 128, 128, 128] for i, c in enumerate(cells)}
        img.save(os.path.join(OUT, name + ".png"))
        preview(img, os.path.join(OUT, name + "_preview.jpg"), 1)
        manifest[name] = {"size": list(img.size), "rects": rects}
        print(name, img.size, len(rects), "sprites")
    if not names or "images" in names:
        import images_frames

        images = {}
        for iname, (img, sl) in images_frames.build_all().items():
            img.save(os.path.join(OUT, "img_" + iname + ".png"))
            images[iname] = {"size": list(img.size), "slice": sl}
        manifest["images"] = images
        print("images", len(images))
    with open(manifest_path, "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=1)


if __name__ == "__main__":
    main(sys.argv[1:])
