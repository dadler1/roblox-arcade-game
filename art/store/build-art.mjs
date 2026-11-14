// Store art builder: turns the raw Studio captures in art/store/raw/*.jpg into the candidate PNGs and the contact sheet.
//
//   node art/store/build-art.mjs [--chrome PATH]
//
// Needs Node 22+ and Chrome (default C:/Program Files/Google/Chrome/Application/chrome.exe, or CHROME_PATH). No packages: every
// image is an HTML page that Chrome renders to a PNG, the same way scripts/studio/filmstrip-sheet.mjs works.
//
// What it makes (nothing is scaled up silently):
//   raw/<asset>-<n>.jpg            the screen_capture files, 1566x753, as Studio gave them (kept, never edited)
//   <asset>-<n>.png                a native crop: thumbnails 1339x753 (16:9 cut from the middle), icons 753x753 (square around the avatar)
//   <asset>-<n>-1080p-upscaled.png only for the PICKS of the thumbnails: the crop stretched to 1920x1080 by Chrome's smooth scaling
//   icon-<n>-512.png               only for the icon pick: the 753 square shrunk to 512x512 (a downscale)
//   contact-sheet.png              every candidate in one picture, with the icons also shown at 64 px
import { spawnSync } from "node:child_process";
import { existsSync, mkdtempSync, readFileSync, rmSync, statSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const argChrome = process.argv.indexOf("--chrome");
const chrome = (argChrome > 0 && process.argv[argChrome + 1]) || process.env.CHROME_PATH || "C:/Program Files/Google/Chrome/Application/chrome.exe";
if (!existsSync(chrome)) {
	console.error("Chrome not found at " + chrome);
	process.exit(2);
}

const SRC_W = 1566;
const SRC_H = 753;
const THUMB_W = 1339; // 753 * 16 / 9, rounded down: the widest 16:9 cut the 753 px tall capture holds
// Middle of the subject in the raw capture, for the square icon crops. Thumbnails are cut from the middle (783).
const ICON_CX = { 1: 770, 2: 765, 3: 740, 4: 790 };
const CANDIDATES = {
	icon: { count: 4, pick: 2, title: "Icon (512x512, square crop of a 1566x753 capture)", notes: ["wide: avatar, ring, pet, 2 cabinets", "close: one cabinet, avatar, pet, ring", "side-on: two cabinets, avatar cut at the knees", "very close: avatar fills the frame, ring out of shot"] },
	t1: { count: 3, pick: 3, title: "T1 Entrance Plaza into the Arcade (1920x1080 wanted)", notes: ["plaza floor, arena behind, one regular", "low and wide, regular at the cabinets", "raised view: cabinets, regulars, arena, avatar"] },
	t2: { count: 4, pick: 1, title: "T2 Prize Hall wheel (1920x1080 wanted)", notes: ["wheel, four pedestals, odds sign, avatar and pet left", "front: wheel and odds sign, avatar blocks the right", "angled from the left: wheel, avatar and regulars", "close: wheel face and pedestals, avatar at the edge"] },
	t3: { count: 4, pick: 1, title: "T3 Aura Arena (1920x1080 wanted)", notes: ["front: stage, bracket screen, crowd both sides", "from the left: stage marks and host", "stage level: marks, host, bracket screen", "after the final: champion on the screen"] },
	t4: { count: 3, pick: 1, title: "T4 Board Cafe (1920x1080 wanted)", notes: ["two avatars face to face at a table, side on", "wide from above: table, booths, Board Cafe sign", "low from behind the guest: Lobby and Food Court doors"] },
};

function pngSize(file) {
	const b = readFileSync(file);
	return [b.readUInt32BE(16), b.readUInt32BE(20)];
}

function render(html, out, w, h) {
	const work = mkdtempSync(path.join(tmpdir(), "storeart-"));
	const page = path.join(work, "p.html");
	writeFileSync(page, html);
	spawnSync(chrome, ["--headless=new", "--no-first-run", "--no-default-browser-check", "--disable-extensions", "--hide-scrollbars", "--force-device-scale-factor=1", "--allow-file-access-from-files", "--user-data-dir=" + path.join(work, "profile"), "--window-size=" + w + "," + h, "--screenshot=" + out, "file:///" + page.replace(/\\/g, "/")], { stdio: "ignore", timeout: 90000 });
	rmSync(work, { recursive: true, force: true });
	if (!existsSync(out)) throw new Error("Chrome made no PNG for " + out);
	const [gw, gh] = pngSize(out);
	if (gw !== w || gh !== h) throw new Error(`${out}: wanted ${w}x${h}, got ${gw}x${gh}`);
}

const url = (p) => "file:///" + path.resolve(p).replace(/\\/g, "/");
// A page that shows the raw capture cut to (x0, 0, cw, SRC_H) and drawn at out w x h.
function cropHtml(raw, x0, cw, w, h) {
	const k = w / cw;
	return `<html><body style="margin:0;background:#000;width:${w}px;height:${h}px;overflow:hidden"><img src="${url(raw)}" style="position:absolute;left:${-x0 * k}px;top:0;width:${SRC_W * k}px;height:${SRC_H * k}px"></body></html>`;
}

const made = [];
for (const [asset, c] of Object.entries(CANDIDATES)) {
	for (let n = 1; n <= c.count; n++) {
		const raw = path.join(here, "raw", `${asset}-${n}.jpg`);
		if (!existsSync(raw)) throw new Error("missing " + raw);
		const isIcon = asset === "icon";
		const cw = isIcon ? SRC_H : THUMB_W;
		const x0 = isIcon ? ICON_CX[n] - Math.floor(SRC_H / 2) : Math.floor((SRC_W - THUMB_W) / 2);
		const out = path.join(here, `${asset}-${n}.png`);
		render(cropHtml(raw, x0, cw, cw, SRC_H), out, cw, SRC_H);
		made.push(out);
		if (n === c.pick) {
			if (isIcon) {
				const o = path.join(here, `${asset}-${n}-512.png`);
				render(cropHtml(raw, x0, cw, 512, 512), o, 512, 512);
				made.push(o);
			} else {
				const o = path.join(here, `${asset}-${n}-1080p-upscaled.png`);
				render(cropHtml(raw, x0, cw, 1920, 1080), o, 1920, 1080);
				made.push(o);
			}
		}
	}
}

// Contact sheet: 1800 px wide; thumbnails 428x241 (4 per row), icons 241x241 plus the same icon at 64 px.
const SHEET_W = 1800;
const TW = 428;
const TH = 241;
let rows = "";
let height = 70;
for (const [asset, c] of Object.entries(CANDIDATES)) {
	let tiles = "";
	for (let n = 1; n <= c.count; n++) {
		const file = path.join(here, `${asset}-${n}.png`);
		const [w, h] = pngSize(file);
		const pick = n === c.pick ? '<span class="pick">PICK</span>' : "";
		const small = asset === "icon" ? `<img class="s64" src="${url(file)}">` : "";
		tiles += `<div class="tile"><img class="big" src="${url(file)}" style="width:${asset === "icon" ? TH : TW}px;height:${TH}px">${pick}${small}<div class="cap">${asset}-${n} &middot; ${w}x${h}<br>${c.notes[n - 1]}</div></div>`;
	}
	rows += `<h2>${c.title}</h2><div class="row">${tiles}</div>`;
	height += 44 + TH + 70;
}
const sheet = `<html><head><style>
body{margin:0;background:#150d24;color:#e9dcff;font:15px Segoe UI,Arial,sans-serif;width:${SHEET_W}px}
h1{margin:0;padding:14px 22px 6px;font-size:22px}
h2{margin:0;padding:10px 22px 4px;font-size:17px;color:#ff7bdc}
.row{display:flex;gap:14px;padding:0 22px;align-items:flex-start}
.tile{position:relative}
.big{display:block;object-fit:cover;border:1px solid #3a2a5a}
.cap{font-size:12px;color:#bfaedc;padding-top:4px;width:${TW}px;height:40px;overflow:hidden}
.pick{position:absolute;left:6px;top:6px;background:#ff2fc8;color:#fff;font-weight:700;font-size:12px;padding:2px 8px;border-radius:10px}
.s64{position:absolute;right:6px;bottom:48px;width:64px;height:64px;border:2px solid #ffffff55;background:#000}
</style></head><body><h1>The Aura Arcade: store art candidates (Studio captures, 2026-11-14; the PICK tags are Claude's suggestion, Daniel decides)</h1>${rows}</body></html>`;
const out = path.join(here, "contact-sheet.png");
render(sheet, out, SHEET_W, height);
made.push(out);
for (const f of made) console.log(path.basename(f), pngSize(f).join("x"), statSync(f).size);
