#!/usr/bin/env python3
"""Visual diff of two golden shot sets (R-0055, ticket VG1).

    python scripts/visual-diff.py diff <baseline dir> <new dir> --out <release dir> [--shots tests/golden-shots.json]
                                       [--pixel-threshold 24] [--min-share 0.0005]
    python scripts/visual-diff.py selftest

A shot set is a folder of images named <shot id>.jpg, .jpeg or .png (the ids are in tests/golden-shots.json).
`diff` compares the two folders shot by shot and writes <release dir>/diff.json and one <release dir>/diff/<id>.png per
changed shot (the new picture dimmed, changed pixels red, the box around them yellow). Exit 0 when no shot changed,
1 when a shot is changed, new, removed or has a new size, 2 when it could not run.

A pixel counts as changed when any colour channel moves by more than --pixel-threshold (24 of 255: it stays quiet on
JPEG noise). A shot counts as changed when the changed pixels are at least --min-share of the picture (0.05 percent by
default: a moved 44 px button on a 1566x753 view is about 0.16 percent). A shot in the shot list can carry `mask`
(a list of [x, y, w, h] boxes in the picture's pixels) or `maskRel` (the same as fractions of the picture's width and height) for a part that moves by design (a clock, a crowd); masked
pixels are never compared. A shot can also carry `minShare` to lift the share limit for its own picture.

Images: PNG decodes in pure Python; JPEG decodes through Pillow when it is installed, otherwise through Windows
PowerShell and System.Drawing (one call for the whole set). Nothing else is needed.
"""

import argparse
import json
import os
import struct
import subprocess
import sys
import tempfile
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
EXTS = (".png", ".jpg", ".jpeg")
DEFAULT_SHOTS = os.path.join(ROOT, "tests", "golden-shots.json")


# ---------------------------------------------------------------------------------------------------- images
class Image:
    """width, height and `rgb`: a bytearray of width*height*3 bytes."""

    def __init__(self, w, h, rgb):
        self.w, self.h, self.rgb = w, h, rgb

    def row(self, y):
        return self.rgb[y * self.w * 3 : (y + 1) * self.w * 3]


def decode_png(data):
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("not a PNG")
    pos, idat, w = 8, [], 0
    h = depth = ctype = interlace = 0
    palette = None
    while pos < len(data):
        n, kind = struct.unpack(">I4s", data[pos : pos + 8])
        body = data[pos + 8 : pos + 8 + n]
        pos += 12 + n
        if kind == b"IHDR":
            w, h, depth, ctype, _c, _f, interlace = struct.unpack(">IIBBBBB", body)
        elif kind == b"PLTE":
            palette = body
        elif kind == b"IDAT":
            idat.append(body)
        elif kind == b"IEND":
            break
    if depth != 8 or interlace != 0 or ctype not in (0, 2, 3, 6):
        raise ValueError("only 8-bit, non-interlaced PNG (grey, RGB, palette, RGBA) is supported")
    bpp = {0: 1, 2: 3, 3: 1, 6: 4}[ctype]
    raw = zlib.decompress(b"".join(idat))
    stride = w * bpp
    prev = bytearray(stride)
    out = bytearray()
    p = 0
    for _y in range(h):
        f = raw[p]
        cur = bytearray(raw[p + 1 : p + 1 + stride])
        p += 1 + stride
        if f == 1:
            for i in range(bpp, stride):
                cur[i] = (cur[i] + cur[i - bpp]) & 255
        elif f == 2:
            for i in range(stride):
                cur[i] = (cur[i] + prev[i]) & 255
        elif f == 3:
            for i in range(stride):
                left = cur[i - bpp] if i >= bpp else 0
                cur[i] = (cur[i] + ((left + prev[i]) >> 1)) & 255
        elif f == 4:
            for i in range(stride):
                a = cur[i - bpp] if i >= bpp else 0
                b = prev[i]
                c = prev[i - bpp] if i >= bpp else 0
                pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
                pr = a if pa <= pb and pa <= pc else (b if pb <= pc else c)
                cur[i] = (cur[i] + pr) & 255
        elif f != 0:
            raise ValueError("bad PNG filter")
        prev = cur
        if ctype == 2:
            out += cur
        elif ctype == 6:
            for i in range(0, stride, 4):
                out += cur[i : i + 3]
        elif ctype == 0:
            for v in cur:
                out += bytes((v, v, v))
        else:
            for v in cur:
                out += palette[v * 3 : v * 3 + 3]
    return Image(w, h, out)


def encode_png(img):
    raw = bytearray()
    stride = img.w * 3
    for y in range(img.h):
        raw.append(0)
        raw += img.rgb[y * stride : (y + 1) * stride]

    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body) & 0xFFFFFFFF)

    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", img.w, img.h, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(bytes(raw), 6)) + chunk(b"IEND", b"")


_PS = r"""
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$lines = Get-Content -LiteralPath $args[0] -Encoding UTF8
foreach ($line in $lines) {
  $pair = $line -split "`t"
  $bmp = [System.Drawing.Bitmap]::FromFile($pair[0])
  try {
    $rect = New-Object System.Drawing.Rectangle(0, 0, $bmp.Width, $bmp.Height)
    $d = $bmp.LockBits($rect, [System.Drawing.Imaging.ImageLockMode]::ReadOnly, [System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $n = [Math]::Abs($d.Stride) * $bmp.Height
    $buf = New-Object byte[] $n
    [System.Runtime.InteropServices.Marshal]::Copy($d.Scan0, $buf, 0, $n)
    $stride = $d.Stride
    $bmp.UnlockBits($d)
    $head = [System.BitConverter]::GetBytes([int]$bmp.Width) + [System.BitConverter]::GetBytes([int]$bmp.Height) + [System.BitConverter]::GetBytes([int]$stride)
    [System.IO.File]::WriteAllBytes($pair[1], $head + $buf)
  } finally { $bmp.Dispose() }
}
"""


def _decode_with_powershell(paths):
    """{path: Image} for JPEG (or any System.Drawing format) files, one PowerShell call for all of them."""
    out = {}
    with tempfile.TemporaryDirectory() as tmp:
        ps1 = os.path.join(tmp, "dec.ps1")
        lst = os.path.join(tmp, "list.txt")
        with open(ps1, "w", encoding="utf-8") as f:
            f.write(_PS)
        targets = {}
        with open(lst, "w", encoding="utf-8") as f:
            for i, p in enumerate(paths):
                t = os.path.join(tmp, f"{i}.raw")
                targets[p] = t
                f.write(os.path.abspath(p) + "\t" + t + "\n")
        r = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", ps1, lst], capture_output=True, text=True)
        if r.returncode != 0:
            raise RuntimeError("PowerShell could not decode the images: " + (r.stderr or r.stdout)[:300])
        for p, t in targets.items():
            data = open(t, "rb").read()
            w, h, stride = struct.unpack("<iii", data[:12])
            body = data[12:]
            rgb = bytearray(w * h * 3)
            for y in range(h):
                line = body[y * stride : y * stride + w * 3]  # B, G, R
                rgb[y * w * 3 : (y + 1) * w * 3 : 3] = line[2::3]
                rgb[y * w * 3 + 1 : (y + 1) * w * 3 : 3] = line[1::3]
                rgb[y * w * 3 + 2 : (y + 1) * w * 3 : 3] = line[0::3]
            out[p] = Image(w, h, rgb)
    return out


def load_images(paths):
    """{path: Image} for a list of files (PNG, JPEG)."""
    out, later = {}, []
    try:
        from PIL import Image as PILImage  # optional

        for p in paths:
            im = PILImage.open(p).convert("RGB")
            out[p] = Image(im.width, im.height, bytearray(im.tobytes()))
        return out
    except ImportError:
        pass
    for p in paths:
        if p.lower().endswith(".png"):
            try:
                out[p] = decode_png(open(p, "rb").read())
                continue
            except ValueError:
                pass
        later.append(p)
    if later:
        out.update(_decode_with_powershell(later))
    return out


# ---------------------------------------------------------------------------------------------------- diff
def list_set(folder):
    """{shot id: path} for the images in a folder (the last extension wins when two share an id)."""
    shots = {}
    for name in sorted(os.listdir(folder)):
        stem, ext = os.path.splitext(name)
        if ext.lower() in EXTS:
            shots[stem] = os.path.join(folder, name)
    return shots


def compare(a, b, threshold, masks=()):
    """(changed pixel count, bounding box [x,y,w,h] or None, largest channel move, list of changed (x,y)) for two Images of one size."""
    changed, maxd = 0, 0
    x0 = y0 = 10**9
    x1 = y1 = -1
    pts = []
    w = a.w
    for y in range(a.h):
        ra, rb = a.row(y), b.row(y)
        if ra == rb:
            continue
        masked = [(m[0], m[0] + m[2]) for m in masks if m[1] <= y < m[1] + m[3]]
        for x in range(w):
            i = x * 3
            if ra[i : i + 3] == rb[i : i + 3]:
                continue
            if any(lo <= x < hi for lo, hi in masked):
                continue
            d = max(abs(ra[i] - rb[i]), abs(ra[i + 1] - rb[i + 1]), abs(ra[i + 2] - rb[i + 2]))
            if d > threshold:
                changed += 1
                maxd = max(maxd, d)
                pts.append((x, y))
                x0, y0, x1, y1 = min(x0, x), min(y0, y), max(x1, x), max(y1, y)
    box = [x0, y0, x1 - x0 + 1, y1 - y0 + 1] if changed else None
    return changed, box, maxd, pts


def diff_image(new, pts, box):
    rgb = bytearray(v * 2 // 5 for v in new.rgb)  # the new picture at 40 percent
    for x, y in pts:
        i = (y * new.w + x) * 3
        rgb[i : i + 3] = b"\xff\x20\x20"
    if box:
        bx, by, bw, bh = box
        x0, y0, x1, y1 = max(0, bx - 2), max(0, by - 2), min(new.w - 1, bx + bw + 1), min(new.h - 1, by + bh + 1)
        for x in range(x0, x1 + 1):
            for y in (y0, y1):
                i = (y * new.w + x) * 3
                rgb[i : i + 3] = b"\xff\xe0\x20"
        for y in range(y0, y1 + 1):
            for x in (x0, x1):
                i = (y * new.w + x) * 3
                rgb[i : i + 3] = b"\xff\xe0\x20"
    return Image(new.w, new.h, rgb)


def run_diff(base_dir, new_dir, out_dir, shots_file=None, threshold=24, min_share=0.0005, write_images=True):
    spec = {}
    if shots_file and os.path.isfile(shots_file):
        for s in json.load(open(shots_file, encoding="utf-8"))["shots"]:
            spec[s["id"]] = s
    base, new = list_set(base_dir), list_set(new_dir)
    ids = sorted(set(base) | set(new), key=lambda i: (list(spec).index(i) if i in spec else 10**6, i))
    paths = [base[i] for i in ids if i in base and i in new] + [new[i] for i in ids if i in base and i in new]
    imgs = load_images(paths)
    rows = []
    os.makedirs(out_dir, exist_ok=True)
    for sid in ids:
        label = spec.get(sid, {}).get("label", "")
        if sid not in new:
            rows.append({"id": sid, "label": label, "status": "removed"})
            continue
        if sid not in base:
            rows.append({"id": sid, "label": label, "status": "new"})
            continue
        a, b = imgs[base[sid]], imgs[new[sid]]
        if (a.w, a.h) != (b.w, b.h):
            rows.append({"id": sid, "label": label, "status": "size-changed", "baselineSize": [a.w, a.h], "newSize": [b.w, b.h]})
            continue
        masks = list(spec.get(sid, {}).get("mask", []))
        for m in spec.get(sid, {}).get("maskRel", []):  # fractions of the picture: the pane size can change between runs
            masks.append([int(m[0] * a.w), int(m[1] * a.h), int(m[2] * a.w + 1), int(m[3] * a.h + 1)])
        limit = spec.get(sid, {}).get("minShare", min_share)
        n, box, maxd, pts = compare(a, b, threshold, masks)
        share = n / float(a.w * a.h)
        row = {"id": sid, "label": label, "status": "changed" if share >= limit and n > 0 else "same", "size": [a.w, a.h], "changedPixels": n, "share": round(share, 6), "maxDelta": maxd, "bbox": box}
        if row["status"] == "changed" and write_images:
            rel = "diff/" + sid + ".png"
            os.makedirs(os.path.join(out_dir, "diff"), exist_ok=True)
            with open(os.path.join(out_dir, rel), "wb") as f:
                f.write(encode_png(diff_image(b, pts, box)))
            row["diffImage"] = rel
        rows.append(row)
    summary = {k: sum(1 for r in rows if r["status"] == k) for k in ("same", "changed", "new", "removed", "size-changed")}
    doc = {"baseline": base_dir.replace("\\", "/"), "new": new_dir.replace("\\", "/"), "pixelThreshold": threshold, "minShare": min_share, "summary": summary, "shots": rows}
    with open(os.path.join(out_dir, "diff.json"), "w", encoding="utf-8", newline="\n") as f:
        json.dump(doc, f, indent=1)
        f.write("\n")
    return doc


# ---------------------------------------------------------------------------------------------------- selftest
def _solid(w, h, rgb):
    return Image(w, h, bytearray(bytes(rgb) * (w * h)))


def _paint(img, x, y, w, h, rgb):
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            i = (yy * img.w + xx) * 3
            img.rgb[i : i + 3] = bytes(rgb)


def selftest():
    fails = []

    def check(name, ok, detail=""):
        if not ok:
            fails.append(name + (": " + str(detail) if detail else ""))

    with tempfile.TemporaryDirectory() as tmp:
        a, b, out = (os.path.join(tmp, n) for n in ("a", "b", "out"))
        os.makedirs(a)
        os.makedirs(b)

        def put(folder, sid, img):
            with open(os.path.join(folder, sid + ".png"), "wb") as f:
                f.write(encode_png(img))

        def scene(button_x):
            im = _solid(200, 100, (30, 30, 60))
            _paint(im, button_x, 40, 44, 44, (250, 200, 40))  # the button
            _paint(im, 5, 5, 60, 10, (240, 240, 240))  # a title bar
            return im

        for sid in ("hud", "shop", "wheel"):
            put(a, sid, scene(100))
            put(b, sid, scene(100))
        # a PNG round trip
        im = decode_png(encode_png(scene(100)))
        check("png round trip keeps the pixels", im.w == 200 and im.h == 100 and im.rgb == scene(100).rgb)
        # nothing changed
        doc = run_diff(a, b, out)
        check("identical sets: 0 changed", doc["summary"]["changed"] == 0 and doc["summary"]["same"] == 3, doc["summary"])
        # one moved button: exactly that shot
        put(b, "shop", scene(112))
        doc = run_diff(a, b, out)
        changed = [r["id"] for r in doc["shots"] if r["status"] == "changed"]
        check("one moved button: only that shot changed", changed == ["shop"], changed)
        row = next(r for r in doc["shots"] if r["id"] == "shop")
        check("the box covers both button places", row["bbox"] == [100, 40, 56, 44], row["bbox"])
        check("a diff image was written", os.path.isfile(os.path.join(out, "diff", "shop.png")) and decode_png(open(os.path.join(out, "diff", "shop.png"), "rb").read()).w == 200)
        # noise under the threshold is ignored
        noisy = scene(100)
        for i in range(0, len(noisy.rgb), 7):
            noisy.rgb[i] = min(255, noisy.rgb[i] + 10)
        put(b, "shop", scene(100))
        put(b, "wheel", noisy)
        doc = run_diff(a, b, out)
        check("noise of 10 under the threshold of 24: 0 changed", doc["summary"]["changed"] == 0, doc["summary"])
        # a tiny change below the share limit is ignored, above it is found
        tiny = scene(100)
        _paint(tiny, 150, 10, 2, 2, (255, 0, 0))
        put(b, "wheel", tiny)
        doc = run_diff(a, b, out)
        check("4 pixels of 20000 (0.02 percent): not changed", doc["summary"]["changed"] == 0, doc["summary"])
        doc = run_diff(a, b, out, min_share=0.0001)
        check("same 4 pixels with a lower limit: changed", doc["summary"]["changed"] == 1, doc["summary"])
        # a mask hides a part that moves by design
        shots = os.path.join(tmp, "shots.json")
        with open(shots, "w") as f:
            json.dump({"shots": [{"id": "wheel", "label": "w", "mask": [[140, 0, 30, 30]], "minShare": 0.0001}]}, f)
        doc = run_diff(a, b, out, shots_file=shots, min_share=0.0001)
        check("a masked change is ignored", doc["summary"]["changed"] == 0, doc["summary"])
        # new, removed and resized shots
        put(b, "wheel", scene(100))
        put(b, "extra", scene(100))
        os.remove(os.path.join(a, "hud.png"))
        put(a, "hud", _solid(100, 50, (1, 2, 3)))
        os.remove(os.path.join(b, "shop.png"))
        doc = run_diff(a, b, out)
        st = {r["id"]: r["status"] for r in doc["shots"]}
        check("new, removed and size-changed shots are named", st == {"extra": "new", "hud": "size-changed", "shop": "removed", "wheel": "same"}, st)
        # the real shot list is well formed
        spec = json.load(open(DEFAULT_SHOTS, encoding="utf-8"))
        ids = [s["id"] for s in spec["shots"]]
        check("golden-shots.json: unique ids", len(ids) == len(set(ids)))
        check("golden-shots.json: 20 to 30 shots", 20 <= len(ids) <= 30, len(ids))
        check("golden-shots.json: every shot names a known device", all(s["device"] in spec["devices"] for s in spec["shots"]))
        check("golden-shots.json: 8 venue views with an eye and a zone", sum(1 for s in spec["shots"] if s["kind"] == "venue" and s.get("zone") and s.get("eye")) == 8)
        check("golden-shots.json: the three phone and tablet sizes are all used", {s["device"] for s in spec["shots"]} >= {"land", "port", "tab"})
    # a JPEG decodes (PowerShell route): a PNG written to disk and loaded with a .jpg path is not a JPEG, so only run when Pillow or Windows exist
    if os.name == "nt":
        with tempfile.TemporaryDirectory() as tmp:
            p = os.path.join(tmp, "x.jpg")
            # a real JPEG, 16x16 flat colour, written by System.Drawing itself
            ps = "Add-Type -AssemblyName System.Drawing; $b = New-Object System.Drawing.Bitmap 16,16; $g=[System.Drawing.Graphics]::FromImage($b); $g.Clear([System.Drawing.Color]::FromArgb(200,100,50)); $b.Save('%s',[System.Drawing.Imaging.ImageFormat]::Jpeg); $g.Dispose(); $b.Dispose()" % p
            r = subprocess.run(["powershell", "-NoProfile", "-Command", ps], capture_output=True, text=True)
            if r.returncode == 0 and os.path.isfile(p):
                im = load_images([p])[p]
                px = tuple(im.rgb[0:3])
                check("a JPEG decodes to its colour (within 6)", im.w == 16 and all(abs(px[i] - c) <= 6 for i, c in enumerate((200, 100, 50))), px)
    if fails:
        print("visual-diff selftest FAILED:")
        for f in fails:
            print("  " + f)
        return 1
    print("visual-diff selftest passed")
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    d = sub.add_parser("diff")
    d.add_argument("baseline")
    d.add_argument("new")
    d.add_argument("--out", required=True)
    d.add_argument("--shots", default=DEFAULT_SHOTS)
    d.add_argument("--pixel-threshold", type=int, default=24)
    d.add_argument("--min-share", type=float, default=0.0005)
    sub.add_parser("selftest")
    args = ap.parse_args()
    if args.cmd == "selftest":
        return selftest()
    for p in (args.baseline, args.new):
        if not os.path.isdir(p):
            print("visual-diff: not a folder: " + p, file=sys.stderr)
            return 2
    try:
        doc = run_diff(args.baseline, args.new, args.out, args.shots, args.pixel_threshold, args.min_share)
    except (OSError, ValueError, RuntimeError) as e:
        print("visual-diff: " + str(e), file=sys.stderr)
        return 2
    s = doc["summary"]
    print("visual-diff: %d same, %d changed, %d new, %d removed, %d size-changed -> %s" % (s["same"], s["changed"], s["new"], s["removed"], s["size-changed"], os.path.join(args.out, "diff.json")))
    for r in doc["shots"]:
        if r["status"] != "same":
            extra = " %s pixels (%.2f%%) in %s" % (r["changedPixels"], r["share"] * 100, r["bbox"]) if r["status"] == "changed" else ""
            print("  %-14s %s%s" % (r["status"], r["id"], extra))
    return 0 if not (s["changed"] or s["new"] or s["removed"] or s["size-changed"]) else 1


if __name__ == "__main__":
    sys.exit(main())
