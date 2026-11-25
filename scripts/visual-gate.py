#!/usr/bin/env python3
"""Visual release gate: the folder and page tools (R-0055, ticket VG3).

    python scripts/visual-gate.py collect <label> <shot id> <picture file> [--rects <rects json>] [--viewport W H]
    python scripts/visual-gate.py compact <label> <shot id>   (compact rect lines on stdin)
    python scripts/visual-gate.py review  <label> [--title TEXT] [--inline]
    python scripts/visual-gate.py selftest

A release folder is docs/releases/<label>/ (docs/releases/README.md has the whole flow):
    shots/<id>.jpg           the golden shots of this set (tests/golden-shots.json lists the ids)
    rects/<id>.rects.json    the measured rects of each screen shot (scripts/studio/gate-measure.luau)
    audit/audit.json         the [M] audit (scripts/mockjudge/studio-audit.mjs audit)
    diff.json, diff/<id>.png the pixel diff against the baseline (scripts/visual-diff.py diff)
    verdicts/<id>.json       the judge verdict per shot (scripts/mockjudge/studio-audit.mjs verdicts)
    review.html              the page this tool writes

`collect` files one capture: it copies the picture into shots/ and, with --rects, writes the rects file with the "scale"
that maps the viewport to the picture. `review` writes review.html from whatever the folder holds: each changed shot before
and after with the diff image and the verdict, the [M] failures, and a contact sheet of every shot. Each picture carries
its shot code, group and device (tests/golden-shots.json), and the shots are ordered by group, then code number. Pictures are linked as files next to the page
(relative paths, so the page stays small: under 200 KB for 24 shots) unless --inline embeds them.
"""

import argparse
import base64
import html
import itertools
import json
import os
import re
import shutil
import struct
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
RELEASES = os.path.join(ROOT, "docs", "releases")
SHOTS = os.path.join(ROOT, "tests", "golden-shots.json")
EXTS = (".jpg", ".jpeg", ".png")


def read_json(path, default=None):
    if not os.path.isfile(path):
        return default
    with open(path, encoding="utf-8") as f:
        return json.load(f)


def image_size(path):
    with open(path, "rb") as f:
        b = f.read(65536)
    if b[:8] == b"\x89PNG\r\n\x1a\n":
        return struct.unpack(">II", b[16:24])
    if b[:2] == b"\xff\xd8":
        p = 2
        while p + 9 < len(b):
            if b[p] != 0xFF:
                p += 1
                continue
            m = b[p + 1]
            if 0xC0 <= m <= 0xCF and m not in (0xC4, 0xC8, 0xCC):
                h, w = struct.unpack(">HH", b[p + 5 : p + 9])
                return w, h
            p += 2 + struct.unpack(">H", b[p + 2 : p + 4])[0]
    return None


def find_shot(folder, sid):
    for ext in EXTS:
        p = os.path.join(folder, sid + ext)
        if os.path.isfile(p):
            return p
    return None


# ---------------------------------------------------------------------------------------------------- collect
def collect(label, sid, picture, rects=None, viewport=None):
    shots = os.path.join(RELEASES, label, "shots")
    os.makedirs(shots, exist_ok=True)
    ext = os.path.splitext(picture)[1].lower() or ".jpg"
    dest = os.path.join(shots, sid + ext)
    if not (os.path.exists(dest) and os.path.samefile(picture, dest)):  # filing a picture that is already in place only adds its rects
        shutil.copyfile(picture, dest)
    size = image_size(dest)
    out = [dest.replace("\\", "/") + (" %dx%d" % size if size else "")]
    if rects:
        doc = read_json(rects)
        vp = viewport or doc.get("viewport")
        if size and vp and vp[0]:
            doc["scale"] = round(size[0] / float(vp[0]), 4)
        doc["shot"] = sid
        rdir = os.path.join(RELEASES, label, "rects")
        os.makedirs(rdir, exist_ok=True)
        with open(os.path.join(rdir, sid + ".rects.json"), "w", encoding="utf-8", newline="\n") as f:
            json.dump(doc, f, indent=1)
        out.append("rects scale " + str(doc.get("scale")))
    return "; ".join(out)


def from_compact(label, sid, text):
    """Writes rects/<id>.rects.json from the compact lines of the GateCompact module (scripts/studio/gate-measure.luau)."""
    rects, groups, vp = [], [], [750, 381]
    kinds = {"t": "text", "c": "control", "i": "icon", "p": "panel", "l": "layer"}
    for line in text.strip().splitlines():
        f = line.strip().split("|")
        if f[0] == "V":
            vp = [float(f[1]), float(f[2])]
        elif f[0] == "G":
            groups = f[1:]
        elif f[0] in kinds and len(f) >= 9:
            r = {"k": kinds[f[0]], "name": f[6], "x": float(f[1]), "y": float(f[2]), "w": float(f[3]), "h": float(f[4])}
            if f[5]:
                r["px"] = float(f[5])
            if f[6]:
                r["text"] = f[6]
                if r["k"] == "control":
                    r["word"] = True
            if f[7]:
                r["group"] = groups[int(f[7]) - 1] if groups and int(f[7]) <= len(groups) else f[7]
            if f[8]:
                r["chip"] = True
            rects.append(r)
    doc = {"shot": sid, "viewport": vp, "offset": [0, 0], "scale": 1, "rects": rects}
    tmp = os.path.join(tempfile.gettempdir(), "gate-rects-%s.json" % sid)
    with open(tmp, "w", encoding="utf-8") as fh:
        json.dump(doc, fh)
    pic = find_shot(os.path.join(RELEASES, label, "shots"), sid)
    if not pic:
        raise SystemExit("visual-gate: no picture for " + sid + " in " + label)
    return collect(label, sid, pic, rects=tmp)


# ---------------------------------------------------------------------------------------------------- review page
def data_uri(path):
    mime = "image/png" if path.lower().endswith(".png") else "image/jpeg"
    with open(path, "rb") as f:
        return "data:%s;base64,%s" % (mime, base64.b64encode(f.read()).decode("ascii"))


CSS = """
:root{color-scheme:dark;--bg:#14121f;--card:#1f1c30;--line:#352f52;--ink:#f1eefc;--dim:#a9a2c8;--ok:#5be0a0;--warn:#ffc24b;--bad:#ff6b7a;--acc:#9d7bff}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.5 system-ui,Segoe UI,sans-serif}
main{max-width:1180px;margin:0 auto;padding:24px 18px 60px}h1{margin:0 0 4px;font-size:28px}h2{margin:34px 0 10px;font-size:21px}
.sub{color:var(--dim);margin:0 0 18px}.banner{border-radius:12px;padding:16px 18px;font-size:19px;font-weight:600;border:2px solid}
.banner.ok{border-color:var(--ok);background:#12302a}.banner.warn{border-color:var(--warn);background:#33290f}.banner.bad{border-color:var(--bad);background:#3a1620}
.counts{display:flex;flex-wrap:wrap;gap:10px;margin:14px 0}.counts div{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:8px 14px}
.counts b{display:block;font-size:24px}.shot{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:14px;margin:16px 0}
.shot h3{margin:0 0 2px;font-size:18px}.meta{color:var(--dim);font-size:14px;margin-bottom:10px}
.trio{display:grid;grid-template-columns:repeat(3,1fr);gap:10px}.trio figure{margin:0}.trio img{width:100%;height:auto;border-radius:8px;border:1px solid var(--line);background:#000}
.trio figcaption{font-size:13px;color:var(--dim);margin-top:3px}.tag{display:inline-block;border-radius:999px;padding:1px 10px;font-size:13px;font-weight:700;margin-right:6px}
.tag.ok{background:#12302a;color:var(--ok)}.tag.warn{background:#33290f;color:var(--warn)}.tag.bad{background:#3a1620;color:var(--bad)}.tag.dim{background:#2a2540;color:var(--dim)}
ul.find{margin:8px 0 0;padding-left:20px;font-size:14px}table{border-collapse:collapse;width:100%;font-size:14px;margin-top:8px}td,th{border-bottom:1px solid var(--line);padding:4px 8px;text-align:left;vertical-align:top}
.sheet{display:grid;grid-template-columns:repeat(auto-fill,minmax(210px,1fr));gap:10px}.sheet a{display:block;color:inherit;text-decoration:none;background:var(--card);border:1px solid var(--line);border-radius:10px;padding:6px}
.sheet img{width:100%;height:120px;object-fit:contain;background:#000;border-radius:6px}.sheet span{display:block;font-size:13px;margin-top:4px}.sheet .c{border-color:var(--warn)}.sheet .f{border-color:var(--bad)}
.tab{background:#ffd84d;color:#161225;border-radius:8px 8px 0 0;padding:3px 10px}
.tab b{display:block;font-size:30px;line-height:1.15;font-weight:800}.tab span,.sheet .tab span{display:block;margin:0;font-size:13px;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.tab+img{border-radius:0 0 8px 8px!important}.shot h3 b,.group b{color:#ffd84d}.group{margin:18px 0 8px;font-size:18px}
@media(max-width:760px){.trio{grid-template-columns:1fr}}
main img{cursor:zoom-in}.hint{color:var(--dim);font-size:14px;margin:4px 0 0}
#lb{position:fixed;inset:0;z-index:9;background:rgba(8,6,16,.96);display:none;flex-direction:column}#lb.on{display:flex}
#lb .bar{display:flex;align-items:center;gap:8px;padding:8px 12px;border-bottom:1px solid var(--line);flex-wrap:wrap}
#lb .bar b{flex:1;min-width:160px;font-size:15px}#lb button,#lb a{background:var(--card);color:var(--ink);border:1px solid var(--line);border-radius:8px;padding:6px 12px;font:inherit;font-size:14px;cursor:pointer;text-decoration:none}
#lb .stage{flex:1;overflow:auto;display:flex;align-items:center;justify-content:center;cursor:zoom-in}#lb .stage.z{display:block;cursor:grab}#lb .stage.z.drag{cursor:grabbing}
#lb .stage img{max-width:100%;max-height:100%;object-fit:contain;cursor:inherit;image-rendering:auto}#lb .stage.z img{max-width:none;max-height:none}
"""

VIEWER = """<div id="lb" role="dialog" aria-modal="true" aria-label="Shot viewer"><div class="bar"><b id="lbt"></b>
<button id="lbp" title="Previous (left arrow)">&#8592; Prev</button><button id="lbn" title="Next (right arrow)">Next &#8594;</button>
<button id="lbm" title="Zoom out (-)">&minus;</button><button id="lbf" title="Fit (0)">Fit</button><button id="lb1" title="Actual size (1)">100%</button><button id="lbz" title="Zoom in (+)">+</button>
<a id="lbo" target="_blank" rel="noopener">Open full size</a><button id="lbc" title="Close (Esc)">Close</button></div><div class="stage" id="lbs"><img id="lbi" alt=""></div></div>
<script>
(function(){var L=[].slice.call(document.querySelectorAll('main img')).filter(function(i){return i.getAttribute('src')}),k=0,s=0,
lb=document.getElementById('lb'),st=document.getElementById('lbs'),im=document.getElementById('lbi'),t=document.getElementById('lbt'),o=document.getElementById('lbo');
function cap(i){return i.getAttribute('data-title')||''}
function show(n){k=(n+L.length)%L.length;var i=L[k];im.src=i.src;o.href=i.src;t.textContent=cap(i)+'  ('+(k+1)+' of '+L.length+')';fit();lb.classList.add('on');document.body.style.overflow='hidden'}
function fit(){s=0;st.classList.remove('z');im.style.width=''}
function zoom(f,cx,cy){var w=im.naturalWidth||im.width;if(!s){s=Math.min(st.clientWidth/w,st.clientHeight/(im.naturalHeight||im.height),1)}
var r=st.getBoundingClientRect(),px=(cx==null?r.width/2:cx-r.left),py=(cy==null?r.height/2:cy-r.top),ox=(st.scrollLeft+px)/(w*s),oy=(st.scrollTop+py)/((im.naturalHeight||im.height)*s);
s=Math.max(.1,Math.min(8,f==='1'?1:s*f));st.classList.add('z');im.style.width=(w*s)+'px';st.scrollLeft=ox*w*s-px;st.scrollTop=oy*(im.naturalHeight||im.height)*s-py}
function close(){lb.classList.remove('on');document.body.style.overflow=''}
L.forEach(function(i,n){i.addEventListener('click',function(e){e.preventDefault();show(n)})});
document.getElementById('lbp').onclick=function(){show(k-1)};document.getElementById('lbn').onclick=function(){show(k+1)};
document.getElementById('lbz').onclick=function(){zoom(1.5)};document.getElementById('lbm').onclick=function(){zoom(1/1.5)};
document.getElementById('lbf').onclick=fit;document.getElementById('lb1').onclick=function(){zoom('1')};document.getElementById('lbc').onclick=close;
var d=null,moved=0;st.addEventListener('mousedown',function(e){if(!s)return;d=[e.clientX,e.clientY,st.scrollLeft,st.scrollTop];moved=0;st.classList.add('drag')});
addEventListener('mousemove',function(e){if(!d)return;moved+=Math.abs(e.movementX)+Math.abs(e.movementY);st.scrollLeft=d[2]-(e.clientX-d[0]);st.scrollTop=d[3]-(e.clientY-d[1])});
addEventListener('mouseup',function(){d=null;st.classList.remove('drag')});
st.addEventListener('click',function(e){if(e.target===st&&!s){close();return}if(moved>4)return;if(!s)zoom(2,e.clientX,e.clientY);else zoom(1.5,e.clientX,e.clientY)});
st.addEventListener('wheel',function(e){e.preventDefault();zoom(e.deltaY<0?1.2:1/1.2,e.clientX,e.clientY)},{passive:false});
addEventListener('keydown',function(e){if(!lb.classList.contains('on'))return;var m={Escape:close,ArrowLeft:function(){show(k-1)},ArrowRight:function(){show(k+1)},'+':function(){zoom(1.5)},'=':function(){zoom(1.5)},'-':function(){zoom(1/1.5)},'0':fit,'1':function(){zoom('1')}}[e.key];if(m){e.preventDefault();m()}});
})();
</script>"""

M_NAMES = {"M1": "overlap", "M2": "off-centre", "M3": "outside the screen", "M4": "text under 16 px", "M5": "tap target under 44 px", "M6": "contrast", "M7": "gap", "M8": "screen share", "M9": "sibling size"}


def shot_order(doc):
    """Sort key of a shot id: the group's place in "groups", then the code number. A shot with no code goes last."""
    groups = [g["name"] for g in doc.get("groups", [])]
    spec = {s["id"]: s for s in doc.get("shots", [])}

    def key(sid):
        sp = spec.get(sid, {})
        num = sp.get("code", "")[1:]
        return (groups.index(sp["group"]) if sp.get("group") in groups else len(groups), int(num) if num.isdigit() else 10**6, sid)

    return key


def build_review(label, title=None, inline=False):
    rel = os.path.join(RELEASES, label)
    if not os.path.isdir(rel):
        raise SystemExit("visual-gate: no folder " + rel)
    doc = read_json(SHOTS, {"shots": []})
    spec = {s["id"]: s for s in doc["shots"]}
    devices = doc.get("devices", {})
    diff = read_json(os.path.join(rel, "diff.json"))
    audit = read_json(os.path.join(rel, "audit", "audit.json"))
    frames = {f["name"]: f for f in (audit or {}).get("frames", [])}
    verdicts = {}
    vdir = os.path.join(rel, "verdicts")
    if os.path.isdir(vdir):
        for n in os.listdir(vdir):
            if n.endswith(".json"):
                verdicts[n[:-5]] = read_json(os.path.join(vdir, n))
    shots_dir = os.path.join(rel, "shots")
    ids = sorted({os.path.splitext(n)[0] for n in os.listdir(shots_dir)} if os.path.isdir(shots_dir) else set(), key=shot_order(doc))
    rows = {r["id"]: r for r in (diff or {}).get("shots", [])}
    base_dir = None
    if diff:
        b = diff["baseline"]
        base_dir = b if os.path.isabs(b) else os.path.join(ROOT, b)

    def src(path):
        if not path or not os.path.isfile(path):
            return None
        return data_uri(path) if inline else os.path.relpath(path, rel).replace("\\", "/")

    def about(i):
        """(code, group, device label) of a shot id. A shot that is not in the list shows "?"."""
        sp = spec.get(i, {})
        return sp.get("code", "?"), sp.get("group", "Other"), devices.get(sp.get("device"), {}).get("label", "unknown device").split(" (")[0]

    def tab(i):
        code, group, device = about(i)
        return '<div class="tab"><b class="code">%s</b><span>%s &middot; %s</span></div>' % (html.escape(code), html.escape(group), html.escape(device))

    def viewer_title(i, cap=None):
        code, group, device = about(i)
        return html.escape(" - ".join(x for x in (code, group, device, spec.get(i, {}).get("label", i), cap) if x))

    def img(i, path, cap):
        s = src(path)
        body = '<img loading="lazy" src="%s" alt="%s" data-title="%s">' % (s, html.escape(cap), viewer_title(i, cap)) if s else '<div class="meta">No picture.</div>'
        return "<figure>%s%s<figcaption>%s</figcaption></figure>" % (tab(i), body, html.escape(cap))

    changed = [i for i in ids if rows.get(i, {}).get("status") in ("changed", "size-changed")] + [i for i, r in rows.items() if r["status"] in ("new", "removed") and i not in ids]
    new_removed = [i for i, r in rows.items() if r["status"] in ("new", "removed")]
    m_fail = [i for i in ids if i in frames and frames[i]["status"] == "FAIL"]
    j_fail = [i for i, v in verdicts.items() if v.get("judged") and v.get("failedJ")]
    unmeasured = [i for i in ids if i in frames and frames[i]["status"] == "UNMEASURED"]
    look = [i for i in ids if i in changed or i in m_fail or i in j_fail]

    if not diff:
        kind, head = "warn", "No baseline was compared. This page shows the shots only."
    elif m_fail or j_fail:
        kind, head = "bad", "Look before you publish: %d shot(s) fail the measured or the judged lines." % len(set(m_fail + j_fail))
    elif changed:
        kind, head = "warn", "%d shot(s) changed since the baseline. Look at each one. No measured line failed." % len(changed)
    else:
        kind, head = "ok", "No shot changed since the baseline and no measured line failed."

    s = (diff or {}).get("summary", {})
    out = ["<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\"><title>%s</title><style>%s</style></head><body><main>" % (html.escape(title or "Visual release gate: " + label), CSS)]
    out.append("<h1>%s</h1>" % html.escape(title or "Visual release gate: " + label))
    out.append('<p class="sub">Set <b>%s</b>%s. %d shots. Each changed shot is shown before and after.</p>' % (html.escape(label), (" against baseline <b>%s</b>" % html.escape(os.path.basename(base_dir.rstrip("/\\")) if os.path.basename(base_dir.rstrip("/\\")) != "shots" else os.path.basename(os.path.dirname(base_dir.rstrip("/\\"))))) if base_dir else "", len(ids)))
    out.append('<div class="banner %s">%s</div>' % (kind, html.escape(head)))
    out.append('<p class="hint">Click a picture to open it large. Click or scroll on it to zoom, drag to move, and use the arrow keys for the next shot.</p>')
    out.append('<div class="counts">' + "".join('<div><b>%s</b>%s</div>' % (v, k) for k, v in (("%d" % len(ids), "shots"), ("%s" % s.get("changed", "-"), "changed"), ("%d" % len(new_removed), "new or removed"), ("%d" % len(m_fail), "measured fails"), ("%d" % len(j_fail), "judge fails"), ("%d" % len(unmeasured), "not measured"))) + "</div>")

    out.append("<h2>Look at these first (%d)</h2>" % len(look))
    if not look:
        out.append('<p class="sub">Nothing to look at.</p>')
    for i in look:
        r, f, v, sp = rows.get(i, {}), frames.get(i), verdicts.get(i), spec.get(i, {})
        tags = []
        st = r.get("status")
        if st:
            tags.append('<span class="tag %s">%s</span>' % ("ok" if st == "same" else "warn", html.escape(st)))
        if f and f["status"] == "FAIL":
            tags.append('<span class="tag bad">measured FAIL</span>')
        if v and v.get("judged"):
            tags.append('<span class="tag %s">judge %s</span>' % ("ok" if not v.get("failedJ") else "bad", "pass" if not v.get("failedJ") else "fail " + ",".join(v["failedJ"])))
        elif v is None and i in rows and sp.get("anchor") == "venue":
            tags.append('<span class="tag dim">venue view: diff only</span>')
        out.append('<section class="shot" id="%s"><h3><b>%s</b> %s</h3><div class="meta">%s &middot; %s &middot; %s</div>' % (html.escape(i), html.escape(about(i)[0]), html.escape(sp.get("label", i)), html.escape(i), html.escape(str(r.get("size") or (f or {}).get("pngSize") or "")), "".join(tags)))
        if st == "changed":
            out.append("<div class=\"meta\">%d pixels changed (%.2f percent), in the box %s.</div>" % (r["changedPixels"], r["share"] * 100, html.escape(str(r["bbox"]))))
        trio = []
        trio.append(img(i, find_shot(base_dir, i) if base_dir else None, "Before (baseline)"))
        trio.append(img(i, find_shot(shots_dir, i), "After (this set)"))
        trio.append(img(i, os.path.join(rel, r["diffImage"]) if r.get("diffImage") else None, "Difference (red = changed)"))
        out.append('<div class="trio">%s</div>' % "".join(trio))
        finds = [(rid, x["msg"]) for rid, rr in (f or {}).get("rules", {}).items() for x in rr["findings"]]
        if finds:
            out.append('<ul class="find">%s</ul>' % "".join("<li><b>%s %s:</b> %s</li>" % (rid, M_NAMES.get(rid, ""), html.escape(m)) for rid, m in finds))
        if v and v.get("judged") and v.get("J"):
            rows_j = "".join("<tr><td>%s</td><td>%s</td><td>%s</td><td>%s</td></tr>" % (html.escape(k), l["median"], "defect" if l["defectConfirmed"] else ("pass" if l["pass"] else "below the anchor"), html.escape((l["evidence"][0] if l["evidence"] else "")[:140])) for k, l in v["J"].items())
            out.append("<table><tr><th>Line</th><th>Median</th><th>Result</th><th>Evidence</th></tr>%s</table>" % rows_j)
        out.append("</section>")

    out.append("<h2>All shots (%d)</h2>" % len(ids))
    letters = {g["name"]: g["letter"] for g in doc.get("groups", [])}
    for group, members in itertools.groupby(ids, key=lambda i: about(i)[1]):
        out.append('<h3 class="group">%s%s</h3><div class="sheet">' % (html.escape(group), " <b>(%s)</b>" % html.escape(letters[group]) if group in letters else ""))
        for i in members:
            cls = "f" if (i in m_fail or i in j_fail) else ("c" if i in changed else "")
            sp = spec.get(i, {})
            out.append('<a class="%s" href="#%s">%s<img loading="lazy" src="%s" alt="" data-title="%s"><span>%s</span></a>' % (cls, html.escape(i) if i in look else "", tab(i), src(find_shot(shots_dir, i)) or "", viewer_title(i), html.escape(sp.get("label", i))))
        out.append("</div>")
    notes = []
    if unmeasured:
        notes.append("These shots have no measured rects, so the measured lines did not run: " + ", ".join("%s %s" % (about(i)[0], i) for i in unmeasured) + ".")
    notes.append("The measured lines M6 (contrast) and M8 (screen share) are not measured from a capture. The judge looks at them. Venue views have no anchor, so only the diff checks them.")
    out.append("<h2>What this page cannot show</h2><p class=\"sub\">%s</p>" % html.escape(" ".join(notes)))
    out.append("</main>" + VIEWER + "</body></html>")
    page = "\n".join(out)
    path = os.path.join(rel, "review.html")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(page)
    return path, {"shots": len(ids), "look": len(look), "changed": len(changed), "mFail": len(m_fail), "jFail": len(j_fail), "bytes": len(page.encode("utf-8"))}


# ---------------------------------------------------------------------------------------------------- selftest
def selftest():
    global RELEASES, SHOTS
    sys.path.insert(0, HERE)
    import importlib.util

    sp = importlib.util.spec_from_file_location("visual_diff", os.path.join(HERE, "visual-diff.py"))
    vd = importlib.util.module_from_spec(sp)
    sp.loader.exec_module(vd)
    fails = []

    def check(n, ok, d=""):
        if not ok:
            fails.append(n + (": " + str(d) if d else ""))

    old, old_shots = RELEASES, SHOTS
    with tempfile.TemporaryDirectory() as tmp:
        RELEASES = tmp
        try:
            def scene(x):
                im = vd.Image(120, 80, bytearray(b"\x1e\x1e\x3c" * 9600))
                for y in range(30, 70):
                    for xx in range(x, x + 40):
                        i = (y * 120 + xx) * 3
                        im.rgb[i : i + 3] = b"\xfa\xc8\x28"
                return im

            os.makedirs(os.path.join(tmp, "base", "shots"))
            os.makedirs(os.path.join(tmp, "new", "shots"))
            ids = [s["id"] for s in read_json(SHOTS)["shots"]][:3]
            for i in ids:
                for lab in ("base", "new"):
                    with open(os.path.join(tmp, lab, "shots", i + ".png"), "wb") as f:
                        f.write(vd.encode_png(scene(30)))
            with open(os.path.join(tmp, "new", "shots", ids[1] + ".png"), "wb") as f:
                f.write(vd.encode_png(scene(50)))
            vd.run_diff(os.path.join(tmp, "base", "shots"), os.path.join(tmp, "new", "shots"), os.path.join(tmp, "new"), SHOTS)
            # a 1x1 stand-in picture file made by collect
            src_png = os.path.join(tmp, "x.png")
            with open(src_png, "wb") as f:
                f.write(vd.encode_png(scene(30)))
            msg = collect("new", "extra-shot", src_png)
            check("collect copies the picture and names its size", os.path.isfile(os.path.join(tmp, "new", "shots", "extra-shot.png")) and "120x80" in msg, msg)
            with open(os.path.join(tmp, "r.json"), "w") as f:
                json.dump({"viewport": [60, 40], "rects": []}, f)
            collect("new", "rect-shot", src_png, rects=os.path.join(tmp, "r.json"))
            check("collect writes the scale", read_json(os.path.join(tmp, "new", "rects", "rect-shot.rects.json"))["scale"] == 2.0)
            path, info = build_review("new", inline=True)
            page = open(path, encoding="utf-8").read()
            check("review.html is written", os.path.isfile(path) and page.startswith("<!doctype html>"))
            check("exactly the moved shot is in the look list", info["look"] == 1 and ('id="%s"' % ids[1]) in page, info)
            check("the banner says one shot changed", "1 shot(s) changed" in page)
            check("before, after and diff pictures are embedded", page.count("data:image/png;base64") >= 3 + 3)
            check("the contact sheet lists every shot", page.count('<a class="') == info["shots"])
            _p, info2 = build_review("new")
            linked = open(path, encoding="utf-8").read()
            check("the default links the pictures as relative files and stays small", 'src="shots/' in linked and "data:image" not in linked and info2["bytes"] < info["bytes"])
            check("a baseline picture is linked next to the page, not embedded", 'src="../base/shots/' in linked, linked.count("src="))
            trio_titles = re.findall(r'<figure>.*?data-title="([^"]+)"', linked)
            check("the before, after and difference titles start with the code", len(trio_titles) == 3 and all(x.startswith("H2 - ") for x in trio_titles), trio_titles)
            # shot codes (R-0057): one shot of each group, from a shot list in reverse order
            real = read_json(SHOTS)
            picks = ["venue-lobby", "board-land", "shop-port", "shop-land", "wheel-menu-land", "hud-tab"]  # by id, P3 sorts after P7
            SHOTS = os.path.join(tmp, "reversed.json")
            with open(SHOTS, "w", encoding="utf-8") as f:
                json.dump(dict(real, shots=list(reversed(real["shots"]))), f)
            os.makedirs(os.path.join(tmp, "codes", "shots"))
            for i in picks:
                with open(os.path.join(tmp, "codes", "shots", i + ".png"), "wb") as f:
                    f.write(vd.encode_png(scene(30)))
            coded = open(build_review("codes")[0], encoding="utf-8").read()
            tabs = re.findall(r'<b class="code">([^<]+)</b><span>([^<]+)</span></div><img [^>]*src="shots/([a-z-]+)\.png" alt="" data-title="([^"]+)"', coded)
            check("the page orders the shots by group, then code number", [x[0] for x in tabs] == ["H3", "P3", "P6", "P7", "G1", "V1"], tabs)
            check("each picture shows its own code, group and device", [x[2] for x in tabs] == ["hud-tab", "wheel-menu-land", "shop-land", "shop-port", "board-land", "venue-lobby"] and tabs[1][1] == "Panels &middot; phone landscape", tabs)
            check("the viewer title starts with the code of the picture", all(x[3].startswith(x[0] + " - ") for x in tabs), tabs)
            check("each group has a heading, in order", re.findall(r'<h3 class="group">([A-Za-z]+)', coded) == ["HUD", "Panels", "Games", "Venue"])
            check("the code is large", ".tab b{display:block;font-size:30px" in coded)
            check("the viewer takes its title from the picture", "getAttribute('data-title')" in coded)
        finally:
            RELEASES = old
            SHOTS = old_shots
    if fails:
        print("visual-gate selftest FAILED:")
        for f in fails:
            print("  " + f)
        return 1
    print("visual-gate selftest passed")
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    c = sub.add_parser("collect")
    c.add_argument("label")
    c.add_argument("shot")
    c.add_argument("picture")
    c.add_argument("--rects")
    c.add_argument("--viewport", nargs=2, type=float)
    k = sub.add_parser("compact")
    k.add_argument("label")
    k.add_argument("shot")
    r = sub.add_parser("review")
    r.add_argument("label")
    r.add_argument("--title")
    r.add_argument("--inline", action="store_true", help="embed the pictures (a single big file); the default links them as files next to the page")
    sub.add_parser("selftest")
    a = ap.parse_args()
    if a.cmd == "selftest":
        return selftest()
    if a.cmd == "compact":
        print(from_compact(a.label, a.shot, sys.stdin.read()))
        return 0
    if a.cmd == "collect":
        print(collect(a.label, a.shot, a.picture, a.rects, a.viewport))
        return 0
    path, info = build_review(a.label, a.title, a.inline)
    print("visual-gate: %s (%d shots, %d to look at, %.1f MB)" % (path.replace("\\", "/"), info["shots"], info["look"], info["bytes"] / 1048576.0))
    return 0


if __name__ == "__main__":
    sys.exit(main())
