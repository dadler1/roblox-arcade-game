// Filmstrip contact sheet: a folder of screen_capture JPGs plus the text trace from scripts/studio/filmstrip.luau, one PNG.
//
//   node scripts/studio/filmstrip-sheet.mjs <frames-dir> <trace.txt> <out.png> [--title "text"] [--lag 580] [--max 12]
//                                           [--cols 4] [--width 1600] [--chrome PATH]
//
// Needs Node 22+ and Chrome (default C:/Program Files/Google/Chrome/Application/chrome.exe, or CHROME_PATH, or --chrome).
// No npm packages: the sheet is an HTML page (the frames inlined) that Chrome renders to a PNG with --screenshot, the same
// Chrome the mockjudge scripts use (scripts/mockjudge/run.mjs).
//
// How a frame gets its time. Every screen_capture result is saved as mcp-Roblox_Studio-blob-<epochMs>-<id>.jpg; the epoch
// is the moment the capture finished. The trace header carries t0 (epoch ms at the start of the recording). Measured on
// 2026-11-14, the picture on the screen is about 580 ms older than that stamp, so a frame's time on the trace clock is
//   (epochMs - t0) / 1000 - lag        (lag = 0.58 s, change it with --lag)
// A frame whose file name has no stamp can carry its time in the name instead: any "t12.5" or "t=12.5" in it (seconds).
// More than --max frames (default and ceiling 12) are thinned evenly, keeping the first and the last.
//
// Under every frame: its time, the gap to the frame before, the camera, field of view and camera type, the UI elements
// the trace followed, and what the trace logged since the frame before (sounds, animation tracks, ScreenGuis).
// Under the grid: a timeline with a tick for every trace line (blue: the camera or a followed element changed), every
// event (green sounds, orange animation tracks, grey ScreenGuis) and every frame (red). Ticks with no red mark near them
// are things the strip did not catch.

import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, statSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";

function die(message) {
	console.error("filmstrip-sheet: " + message);
	process.exit(2);
}

// --- arguments ---------------------------------------------------------------------------------------------------
const args = process.argv.slice(2);
const positional = [];
const options = { lag: 0.58, max: 12, cols: 0, width: 1600, title: "", chrome: "" };
for (let i = 0; i < args.length; i++) {
	const a = args[i];
	if (a.startsWith("--")) {
		const key = a.slice(2);
		if (!(key in options)) die("unknown option " + a);
		options[key] = typeof options[key] === "number" ? Number(args[++i]) : args[++i];
	} else {
		positional.push(a);
	}
}
if (positional.length !== 3) die("usage: node filmstrip-sheet.mjs <frames-dir> <trace.txt> <out.png> [--title text] [--lag 580] [--max 12]");
const [framesDir, tracePath, outPath] = positional;
if (options.lag > 20) options.lag /= 1000; // --lag 580 means milliseconds
options.max = Math.max(1, Math.min(12, options.max));
if (!existsSync(framesDir) || !statSync(framesDir).isDirectory()) die("not a folder: " + framesDir);
if (!existsSync(tracePath)) die("no such trace: " + tracePath);

// --- the trace ---------------------------------------------------------------------------------------------------
const traceText = readFileSync(tracePath, "utf8").replace(/\r\n/g, "\n");
const header = traceText.split("\n").find((l) => l.startsWith("# filmstrip")) || "";
const t0Match = header.match(/t0=(\d+)/);
if (!t0Match) die("the trace has no header with t0=<epoch ms>");
const t0 = Number(t0Match[1]);
const beat = (header.match(/# filmstrip (\S+)/) || [])[1] || "beat";
const viewport = (header.match(/viewport=(\d+)x(\d+)/) || [null, "1566", "753"]).slice(1).map(Number);
const achieved = (header.match(/step [\d.]+ asked, ([\d.]+) achieved/) || [])[1];

const lines = []; // { t, fields } one per printed sample line; fields hold only what changed
const events = []; // { t, text }
let inEvents = false;
for (const raw of traceText.split("\n")) {
	if (raw.startsWith("# events")) {
		inEvents = true;
		continue;
	}
	if (raw.startsWith("#") || raw.trim() === "") continue;
	if (inEvents) {
		const m = raw.match(/^@([\d.]+) (.*)$/);
		if (m) events.push({ t: Number(m[1]), text: m[2] });
		continue;
	}
	const parts = raw.split(" | ");
	const m = parts[0].match(/^t=([\d.]+)$/);
	if (!m) continue;
	const fields = {};
	for (const p of parts.slice(1)) {
		if (p.startsWith("ui: ")) fields.ui = p.slice(4);
		else {
			const eq = p.indexOf("=");
			if (eq > 0) fields[p.slice(0, eq)] = p.slice(eq + 1);
		}
	}
	lines.push({ t: Number(m[1]), fields });
}
if (lines.length === 0) die("the trace has no sample lines");
const traceEnd = Math.max(lines[lines.length - 1].t, ...events.map((e) => e.t), 0.1);

function stateAt(t) {
	const state = {};
	for (const l of lines) {
		if (l.t > t + 1e-9) break;
		Object.assign(state, l.fields);
	}
	return state;
}

// --- the frames --------------------------------------------------------------------------------------------------
let frames = [];
for (const name of readdirSync(framesDir).sort()) {
	if (!/\.(jpe?g|png)$/i.test(name)) continue;
	const stamp = name.match(/blob-(\d{13})-/);
	const named = name.match(/t=?(\d+(?:\.\d+)?)/);
	let t;
	if (stamp) t = (Number(stamp[1]) - t0) / 1000 - options.lag;
	else if (named) t = Number(named[1]);
	else {
		console.error("skipped (no time in the name): " + name);
		continue;
	}
	frames.push({ name, t, file: path.join(framesDir, name) });
}
if (frames.length === 0) die("no frames with a time in " + framesDir);
frames.sort((a, b) => a.t - b.t);
const before = frames.length;
if (frames.length > options.max) {
	const picked = [];
	for (let i = 0; i < options.max; i++) picked.push(frames[Math.round((i * (frames.length - 1)) / (options.max - 1 || 1))]);
	frames = [...new Set(picked)];
}
const gaps = frames.slice(1).map((f, i) => f.t - frames[i].t);
const meanGap = gaps.length ? gaps.reduce((a, b) => a + b, 0) / gaps.length : 0;

// --- the page ----------------------------------------------------------------------------------------------------
const escape = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);
const cols = options.cols || (frames.length <= 3 ? frames.length : frames.length <= 8 ? 3 : 4);
const gap = 10;
const pad = 16;
const cardW = Math.floor((options.width - pad * 2 - gap * (cols - 1)) / cols);
const imgH = Math.round((cardW * viewport[1]) / viewport[0]);
const textH = 118;
const cardH = imgH + textH;
const rows = Math.ceil(frames.length / cols);
const titleH = 76;
const timelineH = 150;
const pageH = titleH + rows * (cardH + gap) + timelineH + pad * 2;

function eventClass(text) {
	if (/snd/.test(text)) return "snd";
	if (/anim/.test(text)) return "anim";
	return "gui";
}
function shortEvent(text) {
	return text.replace(/^\+snd (\S+) vol=([\d.]+).*$/, "+snd $1 v$2").replace(/ at=[\d.]+$/, "").replace("BiggestBoy20001:", "").replace(/@[\d.]+$/, "");
}

let cards = "";
frames.forEach((f, i) => {
	const state = stateAt(f.t);
	const prevT = i === 0 ? -1 : frames[i - 1].t;
	const seen = events.filter((e) => e.t > prevT && e.t <= f.t).map((e) => shortEvent(e.text));
	const shown = seen.slice(0, 5).join(", ") + (seen.length > 5 ? ` (+${seen.length - 5})` : "");
	const mime = /\.png$/i.test(f.file) ? "image/png" : "image/jpeg";
	const data = readFileSync(f.file).toString("base64");
	const cam = state.cam ? state.cam.split(",").map((v) => Number(v).toFixed(0)).join(",") : "?";
	cards += `<div class="card"><img src="data:${mime};base64,${data}" width="${cardW}" height="${imgH}">
<div class="txt"><div class="time">t = ${f.t.toFixed(2)} s <span class="dim">${i === 0 ? "" : "(+" + (f.t - frames[i - 1].t).toFixed(2) + ")"}${f.t > traceEnd + 0.15 ? " after the trace" : ""}${f.t < 0 ? " before the trace" : ""}</span></div>
<div>cam ${escape(cam)} &nbsp;yaw ${escape(state.yaw ?? "?")} pit ${escape(state.pit ?? "?")}</div>
<div>fov ${escape(state.fov ?? "?")} &nbsp;${escape(state.type ?? "")}</div>
<div class="ui">${state.ui ? "ui " + escape(state.ui) : "&nbsp;"}</div>
<div class="ev">${shown ? escape(shown) : "&nbsp;"}</div></div></div>\n`;
});

const tlW = options.width - pad * 2;
const x = (t) => 50 + ((tlW - 70) * Math.max(0, t)) / Math.max(traceEnd, frames[frames.length - 1].t, 0.1);
let svg = `<svg width="${tlW}" height="${timelineH - 10}" viewBox="0 0 ${tlW} ${timelineH - 10}" xmlns="http://www.w3.org/2000/svg" font-family="monospace" font-size="11">`;
const rowsY = { trace: 28, snd: 52, anim: 72, gui: 92, frame: 118 };
const rowLabel = { trace: "trace", snd: "sound", anim: "anim", gui: "gui", frame: "frames" };
for (const k of Object.keys(rowsY)) {
	svg += `<text x="0" y="${rowsY[k] + 4}" fill="#8a8aa8">${rowLabel[k]}</text><line x1="50" x2="${tlW - 20}" y1="${rowsY[k]}" y2="${rowsY[k]}" stroke="#34344a"/>`;
}
for (const l of lines) svg += `<rect x="${x(l.t) - 1}" y="${rowsY.trace - 9}" width="2" height="18" fill="#59a6ff"/>`;
const colours = { snd: "#58d68d", anim: "#f5a623", gui: "#aaaabc" };
for (const e of events) {
	const c = eventClass(e.text);
	svg += `<rect x="${x(e.t) - 1}" y="${rowsY[c] - 8}" width="2" height="16" fill="${colours[c]}"/>`;
}
frames.forEach((f, i) => {
	svg += `<polygon points="${x(f.t)},${rowsY.frame - 9} ${x(f.t) + 7},${rowsY.frame} ${x(f.t)},${rowsY.frame + 9} ${x(f.t) - 7},${rowsY.frame}" fill="#ff5a5a"/><text x="${x(f.t) - 6}" y="${rowsY.frame + 24}" fill="#ffb0b0">${i + 1}</text>`;
});
for (let s = 0; s <= Math.ceil(traceEnd); s++) svg += `<text x="${x(s) - 4}" y="12" fill="#8a8aa8">${s}s</text>`;
svg += "</svg>";

const title = options.title || `Filmstrip: ${beat}`;
const stats = `${frames.length} of ${before} frames shown, mean gap ${meanGap.toFixed(2)} s (about ${meanGap ? (1 / meanGap).toFixed(1) : "-"} frames/s); trace: ${lines.length} printed lines, step ${achieved ?? "?"} s, ${events.length} events; time = file stamp - t0 - ${options.lag.toFixed(2)} s`;
const html = `<!doctype html><meta charset="utf-8"><style>
html,body{margin:0;background:#15151f;color:#e8e8f4;font:13px/1.35 ui-monospace,Consolas,monospace}
.wrap{padding:${pad}px;width:${options.width - pad * 2}px}
h1{font:600 20px/1.2 system-ui,sans-serif;margin:0 0 4px}
.sub{color:#9a9ab4;height:${titleH - 36}px}
.grid{display:grid;grid-template-columns:repeat(${cols},${cardW}px);gap:${gap}px}
.card{background:#1f1f2e;border:1px solid #34344a;height:${cardH}px;overflow:hidden}
.card img{display:block;object-fit:cover}
.txt{padding:5px 8px;height:${textH}px;overflow:hidden;white-space:nowrap}
.time{font-weight:700;color:#ffd866}.dim{color:#8a8aa8;font-weight:400}.ui{color:#7fd4ff}.ev{color:#8fe3a8}
.tl{margin-top:${gap}px;height:${timelineH}px}
</style><div class="wrap"><h1>${escape(title)}</h1><div class="sub">${escape(stats)}</div>
<div class="grid">${cards}</div><div class="tl">${svg}</div></div>`;

// --- render ------------------------------------------------------------------------------------------------------
const chromePath = options.chrome || process.env.CHROME_PATH || "C:/Program Files/Google/Chrome/Application/chrome.exe";
if (!existsSync(chromePath)) die("Chrome not found at " + chromePath + " (use --chrome or CHROME_PATH)");
const work = mkdtempSync(path.join(tmpdir(), "filmstrip-"));
const htmlPath = path.join(work, "sheet.html");
writeFileSync(htmlPath, html);
mkdirSync(path.dirname(path.resolve(outPath)), { recursive: true });
const run = spawnSync(
	chromePath,
	[
		"--headless=new",
		"--no-first-run",
		"--no-default-browser-check",
		"--disable-extensions",
		"--hide-scrollbars",
		"--force-device-scale-factor=1",
		"--user-data-dir=" + path.join(work, "profile"),
		"--window-size=" + options.width + "," + pageH,
		"--screenshot=" + path.resolve(outPath),
		"file:///" + htmlPath.replace(/\\/g, "/"),
	],
	{ stdio: "ignore", timeout: 60000 }
);
rmSync(work, { recursive: true, force: true });
if (!existsSync(outPath)) die("Chrome produced no PNG (exit " + run.status + ")");
console.log(`wrote ${outPath} (${options.width}x${pageH}, ${frames.length} frames, ${statSync(outPath).size} bytes)`);
