"""Builds the game-art sheets into art/games/.

usage:
  python scripts/art/make_sheets.py retro            the retro arcade set (ticket arcade-retro-art): sheets r*.png, 9-slice images
                                                    img_*.png, contact sheets *_preview.jpg and retro_manifest.json (staging)
  python scripts/art/make_sheets.py retro --register after Daniel approved and the upload ids are in ids.json: merge retro_manifest.json
                                                    into manifest.json (then run gen_gameassets.py)
  python scripts/art/make_sheets.py [sheet ...]     the older sticker sheets (common, boards, balls, snake, snacks, runner, racers, images)

Old sticker sheets are modules named sheet_<name>.py with build() -> (PIL image, [names row-major], columns), or entries of
arcade_sprites.SHEETS. Needs Pillow (a venv: python -m venv v; v/Scripts/pip install Pillow).
"""
import importlib
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
OUT = os.path.join(HERE, "..", "..", "art", "games")
ALL = ["common", "boards", "balls", "snake", "snacks", "runner", "racers"]


def retro(register=False):
    from PIL import Image

    import retro_contact
    import retro_sprites
    from retrolib import AP, sheet_pack

    os.makedirs(OUT, exist_ok=True)
    staged_path = os.path.join(OUT, "retro_manifest.json")
    if register:
        with open(staged_path, encoding="utf-8") as f:
            staged = json.load(f)
        mpath = os.path.join(OUT, "manifest.json")
        with open(mpath, encoding="utf-8") as f:
            manifest = json.load(f)
        images = manifest.setdefault("images", {})
        for name, info in staged.items():
            if name == "images":
                images.update(info)
            else:
                manifest[name] = info
        with open(mpath, "w", encoding="utf-8") as f:
            json.dump(manifest, f, indent=1)
        print("registered", len(staged) - 1, "sheets and", len(staged.get("images", {})), "images into manifest.json")
        return

    staged = {}
    contact_parts = []
    for name, build in retro_sprites.SHEETS.items():
        entries = build()
        img, rects = sheet_pack(entries)
        img.save(os.path.join(OUT, name + ".png"))
        staged[name] = {"size": list(img.size), "rects": rects}
        cs = retro_contact.contact(name, entries)
        cs.convert("RGB").save(os.path.join(OUT, name + "_preview.jpg"), quality=92)
        contact_parts.append(cs)
        print(name, img.size, len(rects), "sprites")
    images = {}
    img_entries = []
    for name, (g, sl) in retro_sprites.build_images().items():
        g.image().save(os.path.join(OUT, "img_" + name + ".png"))
        images[name] = {"size": [g.w * AP, g.h * AP], "slice": sl}
        img_entries.append((name, g, sl))
    staged["images"] = images
    cs = retro_contact.contact_images(img_entries)
    cs.convert("RGB").save(os.path.join(OUT, "rimages_preview.jpg"), quality=92)
    contact_parts.append(cs)
    print("images", len(images))
    import retro_scenes

    scenes = retro_scenes.render_all()
    scenes.convert("RGB").save(os.path.join(OUT, "rscenes_preview.jpg"), quality=92)
    with open(staged_path, "w", encoding="utf-8") as f:
        json.dump(staged, f, indent=1)
    # one stacked contact sheet of everything
    w = max(p.size[0] for p in contact_parts)
    allsheet = Image.new("RGB", (w, sum(p.size[1] for p in contact_parts)), (24, 20, 44))
    y = 0
    for p in contact_parts:
        allsheet.paste(p.convert("RGB"), (0, y))
        y += p.size[1]
    allsheet.save(os.path.join(OUT, "retro_preview.jpg"), quality=90)


def main(names):
    if names and names[0] == "retro":
        retro(register="--register" in names)
        return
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
