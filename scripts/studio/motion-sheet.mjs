// Motion strip and contact sheet from a motion recording (rig phase P1, R-0054).
//
//   node scripts/studio/motion-sheet.mjs <motion-dir> <out-prefix> [--trace trace.txt] [--title "text"] [--lag 0.11]
//                                        [--sheet 12] [--per-row 10] [--chrome PATH]
//   node scripts/studio/motion-sheet.mjs --selftest
//
// <motion-dir> is reports/<date>/<run>/motion/<beat>/ (frames.json and frame-NNNN.png, written by
// scripts/rig/motion-collect.py or the receiver's /motion/finish). Writes two PNGs:
//   <out-prefix>.strip.png  every frame, small, ten to a row in time order (one row is about 0.66 s at 15 frames a second),
//                           each cell labelled with its time: this is the one to read as motion
//   <out-prefix>.sheet.png  at most --sheet frames (default 12), large, evenly chosen, each labelled with its time and the
//                           gap to the frame before; with --trace (a scripts/studio/filmstrip.luau trace of the same beat,
//                           same t0 clock) each also shows the followed UI element and the events since the frame before
// Time on the page = the frame's completion time minus --lag (default 0.11 s: the picture is that much older than the
// callback; measured 2026-11-17 from an on-screen clock, docs/studio-gotchas.md "Motion capture").
// The header of both states the real frame rate (frames in, seconds, fps, longest gap), so nobody reads a sparse strip as smooth.
// Node 22+ and Chrome (default C:/Program Files/Google/Chrome/Application/chrome.exe, or CHROME_PATH, or --chrome); no packages.

import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, statSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";

function die(message) {
	console.error("motion-sheet: " + message);
	process.exit(2);
}

// --- pure helpers (checked by --selftest) ---------------------------------------------------------------------------
// Frames in time order, each { t, file }, t shifted by the lag.
export function orderFrames(frames, lag) {
	return frames.map((f) => ({ ...f, t: f.t - lag })).sort((a, b) => a.t - b.t);
}

// Evenly chosen indices, first and last always kept, no repeats.
export function pickEvenly(count, max) {
	if (count <= max) return Array.from({ length: count }, (_, i) => i);
	const picked = new Set();
	for (let i = 0; i < max; i++) picked.add(Math.round((i * (count - 1)) / (max - 1 || 1)));
	return [...picked].sort((a, b) => a - b);
}

// Strip geometry: rows of perRow cells, each cell cellW wide and tall enough for the viewport's aspect plus a label.
export function stripLayout(count, perRow, cellW, viewport, gap, pad, titleH, labelH) {
	const cols = Math.max(1, Math.min(perRow, count));
	const rows = Math.ceil(count / cols);
	const imgH = Math.round((cellW * viewport[1]) / viewport[0]);
	const cellH = imgH + labelH;
	return { cols, rows, imgH, cellH, width: pad * 2 + cols * cellW + (cols - 1) * gap, height: pad * 2 + titleH + rows * cellH + (rows - 1) * gap };
}

// Real rate of a frame list: frames per second between the first and the last, and the longest gap.
export function rate(frames) {
	if (frames.length < 2) return { fps: 0, longestGap: 0, seconds: 0 };
	const seconds = frames[frames.length - 1].t - frames[0].t;
	let longestGap = 0;
	for (let i = 1; i < frames.length; i++) longestGap = Math.max(longestGap, frames[i].t - frames[i - 1].t);
	return { fps: seconds > 0 ? (frames.length - 1) / seconds : 0, longestGap, seconds };
}

function parseTrace(text) {
	const lines = [];
	const events = [];
	let inEvents = false;
	for (const raw of text.replace(/\r\n/g, "\n").split("\n")) {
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
	return { lines, events };
}

const escapeHtml = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);

function render(html, width, height, outPath, chromeArg) {
	const chromePath = chromeArg || process.env.CHROME_PATH || "C:/Program Files/Google/Chrome/Application/chrome.exe";
	if (!existsSync(chromePath)) die("Chrome not found at " + chromePath + " (use --chrome or CHROME_PATH)");
	const work = mkdtempSync(path.join(tmpdir(), "motion-"));
	const htmlPath = path.join(work, "page.html");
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
			"--window-size=" + width + "," + height,
			"--screenshot=" + path.resolve(outPath),
			"file:///" + htmlPath.replace(/\\/g, "/"),
		],
		{ stdio: "ignore", timeout: 120000 }
	);
	rmSync(work, { recursive: true, force: true });
	if (!existsSync(outPath)) die("Chrome produced no PNG (exit " + run.status + ")");
	return statSync(outPath).size;
}

const CSS = (pad) => `html,body{margin:0;background:#15151f;color:#e8e8f4;font:12px/1.3 ui-monospace,Consolas,monospace}
.wrap{padding:${pad}px}h1{font:600 18px/1.2 system-ui,sans-serif;margin:0 0 4px}.sub{color:#9a9ab4;margin-bottom:10px}
.card{background:#1f1f2e;border:1px solid #34344a;overflow:hidden}.card img{display:block;object-fit:cover}
.time{font-weight:700;color:#ffd866}.dim{color:#8a8aa8;font-weight:400}.ui{color:#7fd4ff}.ev{color:#8fe3a8}
.txt{padding:3px 6px;white-space:nowrap;overflow:hidden}`;

function buildStrip(frames, meta, options) {
	const L = stripLayout(frames.length, options.perRow, options.cellW, meta.viewport, 6, 14, 64, 20);
	const r = rate(frames);
	let cells = "";
	for (const f of frames) {
		cells += `<div class="card" style="height:${L.cellH}px"><img src="data:image/png;base64,${readFileSync(f.file).toString("base64")}" width="${options.cellW}" height="${L.imgH}"><div class="txt"><span class="time">${f.t.toFixed(2)}</span></div></div>\n`;
	}
	const sub = `${frames.length} frames over ${r.seconds.toFixed(2)} s = ${r.fps.toFixed(1)} frames/s of real pixels, longest gap ${r.longestGap.toFixed(3)} s; ${L.cols} to a row, time in s (completion time - ${options.lag.toFixed(2)} s lag)`;
	const html = `<!doctype html><meta charset="utf-8"><style>${CSS(14)}.grid{display:grid;grid-template-columns:repeat(${L.cols},${options.cellW}px);gap:6px}</style>
<div class="wrap"><h1>${escapeHtml(options.title)} (strip)</h1><div class="sub">${escapeHtml(sub)}</div><div class="grid">${cells}</div></div>`;
	return { html, width: L.width, height: L.height };
}

function buildSheet(frames, meta, options, trace) {
	const idx = pickEvenly(frames.length, options.sheet);
	const picked = idx.map((i) => frames[i]);
	const cols = picked.length <= 3 ? picked.length : picked.length <= 8 ? 4 : 4;
	const pad = 16;
	const gap = 10;
	const cardW = Math.floor((1600 - pad * 2 - gap * (cols - 1)) / cols);
	const imgH = Math.round((cardW * meta.viewport[1]) / meta.viewport[0]);
	const textH = trace ? 72 : 40;
	const rows = Math.ceil(picked.length / cols);
	const r = rate(frames);
	let cards = "";
	picked.forEach((f, k) => {
		const prevT = k === 0 ? -Infinity : picked[k - 1].t;
		let extra = "";
		if (trace) {
			const state = {};
			for (const l of trace.lines) {
				if (l.t > f.t + 1e-9) break;
				Object.assign(state, l.fields);
			}
			const seen = trace.events.filter((e) => e.t > prevT && e.t <= f.t).map((e) => e.text.replace(/ at=[\d.]+$/, "").replace(/@[\d.]+$/, ""));
			const shown = seen.slice(0, 4).join(", ") + (seen.length > 4 ? ` (+${seen.length - 4})` : "");
			extra = `<div class="ui">${state.ui ? "ui " + escapeHtml(state.ui) : "&nbsp;"}</div><div class="ev">${shown ? escapeHtml(shown) : "&nbsp;"}</div>`;
		}
		cards += `<div class="card" style="height:${imgH + textH}px"><img src="data:image/png;base64,${readFileSync(f.file).toString("base64")}" width="${cardW}" height="${imgH}"><div class="txt" style="height:${textH - 6}px"><div class="time">frame ${idx[k] + 1} &nbsp;t = ${f.t.toFixed(2)} s <span class="dim">${k === 0 ? "" : "(+" + (f.t - picked[k - 1].t).toFixed(2) + " s)"}</span></div>${extra}</div></div>\n`;
	});
	const sub = `${picked.length} of ${frames.length} frames shown (evenly chosen); the whole recording is ${r.fps.toFixed(1)} frames/s of real pixels over ${r.seconds.toFixed(2)} s, longest gap ${r.longestGap.toFixed(3)} s${trace ? "; trace: " + trace.lines.length + " printed lines, " + trace.events.length + " events" : ""}`;
	const height = pad * 2 + 60 + rows * (imgH + textH) + (rows - 1) * gap;
	const html = `<!doctype html><meta charset="utf-8"><style>${CSS(pad)}.grid{display:grid;grid-template-columns:repeat(${cols},${cardW}px);gap:${gap}px}</style>
<div class="wrap"><h1>${escapeHtml(options.title)} (contact sheet)</h1><div class="sub">${escapeHtml(sub)}</div><div class="grid">${cards}</div></div>`;
	return { html, width: 1600, height };
}

export function buildAll(dir, outPrefix, options) {
	const metaPath = path.join(dir, "frames.json");
	if (!existsSync(metaPath)) die("no frames.json in " + dir);
	const meta = JSON.parse(readFileSync(metaPath, "utf8"));
	let viewport = meta.viewport || options.viewport;
	if (!meta.viewport && meta.frames.length > 0) {
		// the size of the first PNG (IHDR: width and height at bytes 16 to 24)
		const head = readFileSync(path.join(dir, meta.frames[0].file)).subarray(0, 24);
		if (head.length === 24 && head.toString("latin1", 1, 4) === "PNG") viewport = [head.readUInt32BE(16), head.readUInt32BE(20)];
	}
	const frames = orderFrames(
		meta.frames.map((f) => ({ t: f.t, file: path.join(dir, f.file) })),
		options.lag
	);
	if (frames.length === 0) die("frames.json lists no frames");
	const trace = options.trace ? parseTrace(readFileSync(options.trace, "utf8")) : null;
	const title = options.title || `Motion: ${meta.beat}`;
	const o = { ...options, title };
	const m = { viewport };
	const strip = buildStrip(frames, m, o);
	const sheet = buildSheet(frames, m, o, trace);
	const stripBytes = render(strip.html, strip.width, strip.height, outPrefix + ".strip.png", options.chrome);
	const sheetBytes = render(sheet.html, sheet.width, sheet.height, outPrefix + ".sheet.png", options.chrome);
	const r = rate(frames);
	console.log(`wrote ${outPrefix}.strip.png (${strip.width}x${strip.height}, ${stripBytes} bytes) and ${outPrefix}.sheet.png (${sheet.width}x${sheet.height}, ${sheetBytes} bytes); ${frames.length} frames, ${r.fps.toFixed(1)} fps, longest gap ${r.longestGap.toFixed(3)} s`);
	return { frames: frames.length, fps: r.fps, longestGap: r.longestGap };
}

// --- self test -------------------------------------------------------------------------------------------------------
function selftest() {
	let failed = 0;
	const check = (name, ok) => {
		if (!ok) {
			failed++;
			console.error("FAIL " + name);
		}
	};
	const frames = [{ t: 0.3, file: "c" }, { t: 0.1, file: "a" }, { t: 0.2, file: "b" }];
	const ordered = orderFrames(frames, 0.1);
	check("ordering by time", ordered.map((f) => f.file).join("") === "abc");
	check("lag shifts every frame", Math.abs(ordered[0].t - 0) < 1e-9 && Math.abs(ordered[2].t - 0.2) < 1e-9);
	check("pickEvenly keeps first and last", pickEvenly(76, 12)[0] === 0 && pickEvenly(76, 12).at(-1) === 75 && pickEvenly(76, 12).length === 12);
	check("pickEvenly short list is whole", pickEvenly(5, 12).join() === "0,1,2,3,4");
	check("pickEvenly no repeats", new Set(pickEvenly(13, 12)).size === 12);
	const L = stripLayout(76, 10, 150, [626, 744], 6, 14, 64, 20);
	check("strip rows", L.cols === 10 && L.rows === 8);
	check("strip width", L.width === 14 * 2 + 10 * 150 + 9 * 6);
	check("strip height keeps the aspect", L.imgH === Math.round((150 * 744) / 626) && L.height === 14 * 2 + 64 + 8 * L.cellH + 7 * 6);
	const r = rate([{ t: 0 }, { t: 0.5 }, { t: 1.0 }, { t: 1.2 }]);
	check("rate", Math.abs(r.fps - 3 / 1.2) < 1e-9 && Math.abs(r.longestGap - 0.5) < 1e-9);
	check("rate of one frame is zero", rate([{ t: 0 }]).fps === 0);
	// end to end with synthetic frames (a 1x1 PNG), when Chrome is there
	const chrome = process.env.CHROME_PATH || "C:/Program Files/Google/Chrome/Application/chrome.exe";
	if (existsSync(chrome)) {
		const work = mkdtempSync(path.join(tmpdir(), "motion-selftest-"));
		const png = Buffer.from("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==", "base64");
		const list = [];
		for (let i = 1; i <= 30; i++) {
			const name = `frame-${String(i).padStart(4, "0")}.png`;
			writeFileSync(path.join(work, name), png);
			list.push({ i, file: name, t: 0.1 + i * 0.066 });
		}
		writeFileSync(path.join(work, "frames.json"), JSON.stringify({ beat: "selftest", frames: list, viewport: [626, 744] }));
		const res = buildAll(work, path.join(work, "out"), { lag: 0.11, sheet: 12, perRow: 10, cellW: 80, title: "", trace: "", chrome: "", viewport: [626, 744] });
		check("end to end frames", res.frames === 30);
		check("end to end fps", Math.abs(res.fps - 1 / 0.066) < 0.01);
		check("end to end files", existsSync(path.join(work, "out.strip.png")) && existsSync(path.join(work, "out.sheet.png")));
		rmSync(work, { recursive: true, force: true });
	}
	if (failed) die(failed + " self-test check(s) failed");
	console.log("motion-sheet selftest: ok");
}

// --- command line ------------------------------------------------------------------------------------------------
const isMain = process.argv[1] && path.resolve(process.argv[1]) === path.resolve(new URL(import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, "$1"));
if (isMain) {
	const args = process.argv.slice(2);
	if (args.includes("--selftest")) {
		selftest();
	} else {
		const positional = [];
		const options = { trace: "", title: "", lag: 0.11, sheet: 12, perRow: 10, cellW: 150, chrome: "", viewport: [626, 744] };
		const names = { "per-row": "perRow", "cell-w": "cellW" };
		for (let i = 0; i < args.length; i++) {
			const a = args[i];
			if (a.startsWith("--")) {
				const key = names[a.slice(2)] || a.slice(2);
				if (!(key in options)) die("unknown option " + a);
				options[key] = typeof options[key] === "number" ? Number(args[++i]) : Array.isArray(options[key]) ? options[key] : args[++i];
			} else positional.push(a);
		}
		if (positional.length !== 2) die("usage: node motion-sheet.mjs <motion-dir> <out-prefix> [--trace t.txt] [--title text] [--lag 0.11] [--sheet 12] [--per-row 10]");
		if (options.lag > 5) options.lag /= 1000; // --lag 110 means milliseconds
		if (options.trace && !existsSync(options.trace)) die("no such trace: " + options.trace);
		buildAll(positional[0], positional[1], options);
	}
}
