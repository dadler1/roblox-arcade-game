// Frames and contact sheets from a screen recording (card 3c72ea; the kid playtest flow in docs/playtest-kids.md).
//
//   node scripts/frames-from-video.mjs <video> <out-dir> [--every 2] [--max 150] [--width 480] [--sheet 12] [--per-row 10]
//                                      [--title "text"] [--chrome PATH]
//   node scripts/frames-from-video.mjs --selftest
//
// Writes one PNG for the middle of each --every seconds (default 2) into <out-dir>/frame-NNNN.png, a frames.json
// (same shape as the motion recordings), and the same two sheets as scripts/studio/motion-sheet.mjs:
//   <out-dir>/sheet.strip.png   every frame, small, ten to a row, each labelled with its time in seconds
//   <out-dir>/sheet.sheet.png   at most --sheet frames (default 12), large, each labelled with its time
// A long recording never gives more than --max frames: the step grows to duration / max.
//
// How it works: this script starts a small web server on 127.0.0.1 (the video and a page) and runs headless Chrome as a child
// process, the same way as scripts/studio/motion-sheet.mjs and scripts/mockjudge. The page seeks the video, draws each frame to a
// canvas and posts the PNG back. Node 22+ and Chrome (default C:/Program Files/Google/Chrome/Application/chrome.exe, or
// CHROME_PATH, or --chrome); no packages and no ffmpeg.
// Chrome decodes what Chrome plays: MP4 with H.264 (Android, Windows recorder, iPhone set to "Most Compatible") and WebM. If Chrome
// cannot decode the file (iPhone HEVC on a PC without the HEVC extension), the script stops with exit code 3 and says so: the next
// step is a decision about ffmpeg, which is Daniel's.

import { spawn, spawnSync } from "node:child_process";
import { createReadStream, existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, statSync, writeFileSync } from "node:fs";
import http from "node:http";
import { tmpdir } from "node:os";
import path from "node:path";
import { buildAll } from "./studio/motion-sheet.mjs";

const CHROME_DEFAULT = "C:/Program Files/Google/Chrome/Application/chrome.exe";

function die(message, code = 2) {
	console.error("frames-from-video: " + message);
	process.exit(code);
}

// --- pure helpers (checked by --selftest) ---------------------------------------------------------------------------
// The times to sample: the middle of each `every`-second interval. A long video widens the step so that there are at most `max`.
export function frameTimes(duration, every, max) {
	if (!(duration > 0) || !(every > 0) || !(max > 0)) return { step: every, times: [] };
	const step = Math.max(every, duration / max);
	const times = [];
	for (let start = 0; start < duration; start += step) {
		const t = Math.min(start + step / 2, duration - 0.05);
		if (t > 0) times.push(Math.round(t * 1000) / 1000);
	}
	return { step, times };
}

// Canvas size for a video of w x h pixels scaled to `width` wide. Never larger than the video.
export function frameSize(w, h, width) {
	const outW = Math.min(width, w);
	return [outW, Math.max(1, Math.round((outW * h) / w))];
}

// A byte range of a file for an HTTP Range header ("bytes=0-", "bytes=100-199"), or null when it is not a valid range.
export function parseRange(header, size) {
	const m = /^bytes=(\d*)-(\d*)$/.exec(header || "");
	if (!m || (m[1] === "" && m[2] === "")) return null;
	let start = m[1] === "" ? size - Number(m[2]) : Number(m[1]);
	let end = m[1] === "" || m[2] === "" ? size - 1 : Math.min(Number(m[2]), size - 1);
	if (start < 0) start = 0;
	if (start > end || start >= size) return null;
	return { start, end };
}

// --- the page that Chrome runs ---------------------------------------------------------------------------------------
const EXTRACT_PAGE = `<!doctype html><meta charset="utf-8"><body><script>
const post = (p, body) => fetch(p, { method: "POST", body });
const once = (el, ev) => new Promise((res) => el.addEventListener(ev, res, { once: true }));
(async () => {
	try {
		const cfg = await (await fetch("/config")).json();
		const v = document.createElement("video");
		v.muted = true; v.playsInline = true; v.preload = "auto"; v.src = "/video";
		const fail = new Promise((_, rej) => v.addEventListener("error", () => rej(new Error("video error code " + (v.error ? v.error.code : "?") + ": " + (v.error ? v.error.message : "")))));
		const ready = (ev) => Promise.race([once(v, ev), fail]);
		await ready("loadedmetadata");
		// A recording without a stored length (some WebM files) reports Infinity: seek far past the end to learn it.
		if (!isFinite(v.duration)) {
			v.currentTime = 1e101;
			for (let i = 0; i < 100 && !isFinite(v.duration); i++) await new Promise((r) => setTimeout(r, 50));
			v.currentTime = 0;
			await ready("seeked");
		}
		const w = v.videoWidth, h = v.videoHeight, duration = v.duration;
		if (!w || !h) throw new Error("video has no picture size (Chrome cannot decode its video track)");
		// the same rule as frameTimes() above
		const step = Math.max(cfg.every, duration / cfg.max), times = [];
		for (let s0 = 0; s0 < duration; s0 += step) { const t = Math.min(s0 + step / 2, duration - 0.05); if (t > 0) times.push(Math.round(t * 1000) / 1000); }
		const outW = Math.min(cfg.width, w), outH = Math.max(1, Math.round(outW * h / w));
		await post("/meta?w=" + w + "&h=" + h + "&duration=" + duration + "&outW=" + outW + "&outH=" + outH + "&count=" + times.length);
		const canvas = document.createElement("canvas");
		canvas.width = outW; canvas.height = outH;
		const ctx = canvas.getContext("2d", { willReadFrequently: true });
		for (let i = 0; i < times.length; i++) {
			v.currentTime = times[i];
			await ready("seeked");
			for (let k = 0; k < 40 && v.readyState < 2; k++) await new Promise((r) => setTimeout(r, 25));
			await new Promise((r) => setTimeout(r, 40));
			ctx.drawImage(v, 0, 0, outW, outH);
			// A frame that is all one flat colour of black means the decoder gave no picture.
			let lit = 0;
			for (let s = 0; s < 64; s++) {
				const px = ctx.getImageData(Math.floor((s % 8) * outW / 8), Math.floor(Math.floor(s / 8) * outH / 8), 1, 1).data;
				if (px[0] + px[1] + px[2] > 12) lit++;
			}
			const blob = await new Promise((r) => canvas.toBlob(r, "image/png"));
			await post("/frame?i=" + (i + 1) + "&t=" + times[i] + "&blank=" + (lit === 0 ? 1 : 0), blob);
		}
		await post("/done");
	} catch (e) {
		await post("/error", String(e && e.message || e));
	}
})();
</script>`;

// The self-test page: Chrome records 3 s of a canvas that changes colour every second (red, green, blue) as a WebM and posts it.
const GEN_PAGE = `<!doctype html><meta charset="utf-8"><body><script>
(async () => {
	try {
		const c = document.createElement("canvas"); c.width = 160; c.height = 120;
		const g = c.getContext("2d");
		const colours = ["#ff0000", "#00ff00", "#0000ff"];
		const start = performance.now();
		const draw = () => {
			const t = (performance.now() - start) / 1000;
			g.fillStyle = colours[Math.min(2, Math.floor(t))]; g.fillRect(0, 0, 160, 120);
			g.fillStyle = "#fff"; g.fillRect(10, 10, 20 + (t * 30) % 100, 10);
			if (t < 3.2) requestAnimationFrame(draw);
		};
		draw();
		const rec = new MediaRecorder(c.captureStream(30), { mimeType: "video/webm;codecs=vp8" });
		const parts = [];
		rec.ondataavailable = (e) => parts.push(e.data);
		const stopped = new Promise((r) => (rec.onstop = r));
		rec.start();
		await new Promise((r) => setTimeout(r, 3100));
		rec.stop();
		await stopped;
		await fetch("/gen-video", { method: "POST", body: new Blob(parts, { type: "video/webm" }) });
		await fetch("/done", { method: "POST" });
	} catch (e) {
		await fetch("/error", { method: "POST", body: String(e && e.message || e) });
	}
})();
</script>`;

// --- Chrome and the local server -------------------------------------------------------------------------------------
function readBody(req) {
	return new Promise((resolve) => {
		const chunks = [];
		req.on("data", (c) => chunks.push(c));
		req.on("end", () => resolve(Buffer.concat(chunks)));
	});
}

// Runs `pageHtml` in headless Chrome against a local server. `routes` handles POST paths: (url, body) => void. Resolves with
// { ok, error } when the page posts /done or /error, or when the time runs out.
function runPage({ pageHtml, videoPath, config, routes, chromeArg, timeoutMs }) {
	const chromePath = chromeArg || process.env.CHROME_PATH || CHROME_DEFAULT;
	if (!existsSync(chromePath)) die("Chrome not found at " + chromePath + " (use --chrome or CHROME_PATH)");
	return new Promise((resolve) => {
		const work = mkdtempSync(path.join(tmpdir(), "frames-"));
		let finished = false;
		let child = null;
		const finish = (result) => {
			if (finished) return;
			finished = true;
			clearTimeout(timer);
			if (child) child.kill();
			server.close();
			setTimeout(() => {
				try {
					rmSync(work, { recursive: true, force: true });
				} catch {}
				resolve(result);
			}, 400);
		};
		const server = http.createServer(async (req, res) => {
			const url = new URL(req.url, "http://127.0.0.1");
			if (req.method === "GET" && url.pathname === "/") {
				res.writeHead(200, { "content-type": "text/html" }).end(pageHtml);
			} else if (req.method === "GET" && url.pathname === "/config") {
				res.writeHead(200, { "content-type": "application/json" }).end(JSON.stringify(config));
			} else if (req.method === "GET" && url.pathname === "/video" && videoPath) {
				const size = statSync(videoPath).size;
				const range = parseRange(req.headers.range, size);
				const type = videoPath.toLowerCase().endsWith(".webm") ? "video/webm" : "video/mp4";
				if (range) {
					res.writeHead(206, { "content-type": type, "accept-ranges": "bytes", "content-range": `bytes ${range.start}-${range.end}/${size}`, "content-length": range.end - range.start + 1 });
					createReadStream(videoPath, range).pipe(res);
				} else {
					res.writeHead(200, { "content-type": type, "accept-ranges": "bytes", "content-length": size });
					createReadStream(videoPath).pipe(res);
				}
			} else if (req.method === "POST") {
				const body = await readBody(req);
				res.writeHead(204).end();
				if (url.pathname === "/done") finish({ ok: true });
				else if (url.pathname === "/error") finish({ ok: false, error: body.toString("utf8") });
				else routes[url.pathname]?.(url, body);
			} else {
				res.writeHead(404).end();
			}
		});
		const timer = setTimeout(() => finish({ ok: false, error: "timeout after " + timeoutMs / 1000 + " s" }), timeoutMs);
		server.listen(0, "127.0.0.1", () => {
			const port = server.address().port;
			child = spawn(
				chromePath,
				[
					"--headless=new",
					"--no-first-run",
					"--no-default-browser-check",
					"--disable-extensions",
					"--autoplay-policy=no-user-gesture-required",
					"--mute-audio",
					"--user-data-dir=" + path.join(work, "profile"),
					"--window-size=800,600",
					`http://127.0.0.1:${port}/`,
				],
				{ stdio: "ignore" }
			);
			child.on("error", (e) => finish({ ok: false, error: "cannot start Chrome: " + e.message }));
		});
	});
}

export async function main(video, outDir, options) {
	if (!existsSync(video)) die("no such video: " + video);
	const out = await extractFrames(video, outDir, options);
	if (out.error) die("Chrome could not read the video: " + out.error + "\nIf this is a codec problem (iPhone HEVC), the next step is an ffmpeg decision for Daniel.", 3);
	if (out.count === 0) die("the video gave no frames", 3);
	if (out.blank === out.count) die(`all ${out.count} frames are black: Chrome has no decoder for this video. The next step is an ffmpeg decision for Daniel.`, 3);
	buildAll(outDir, path.join(outDir, "sheet"), { lag: 0, sheet: options.sheet, perRow: options.perRow, cellW: 150, title: options.title || "Recording: " + path.basename(video), trace: "", chrome: options.chrome, viewport: [options.width, 0] });
	console.log(`frames-from-video: ${out.count} frames, one every ${out.step.toFixed(2)} s of ${out.duration.toFixed(1)} s${out.blank ? `, ${out.blank} black` : ""}; wrote ${outDir}/frame-NNNN.png, sheet.strip.png and sheet.sheet.png`);
	return out;
}

// Extracts the frames of `video` into `outDir` and writes frames.json. Returns { count, blank, step, duration } or { error }.
async function extractFrames(video, outDir, options) {
	mkdirSync(outDir, { recursive: true });
	const frames = [];
	let meta = null;
	let blank = 0;
	const result = await runPage({
		pageHtml: EXTRACT_PAGE,
		videoPath: video,
		config: { width: options.width, every: options.every, max: options.max },
		routes: {
			"/meta": (url) => {
				meta = Object.fromEntries([...url.searchParams].map(([k, v]) => [k, Number(v)]));
			},
			"/frame": (url, body) => {
				const i = Number(url.searchParams.get("i"));
				const file = `frame-${String(i).padStart(4, "0")}.png`;
				writeFileSync(path.join(outDir, file), body);
				if (url.searchParams.get("blank") === "1") blank++;
				frames.push({ i, file, t: Number(url.searchParams.get("t")) });
			},
		},
		chromeArg: options.chrome,
		timeoutMs: options.timeoutMs || 10 * 60 * 1000,
	});
	if (!result.ok) return { error: result.error };
	frames.sort((a, b) => a.i - b.i);
	writeFileSync(path.join(outDir, "frames.json"), JSON.stringify({ beat: path.basename(video), video: path.basename(video), duration: meta?.duration, every: options.every, frames, viewport: [meta?.outW, meta?.outH] }, null, 1));
	return { count: frames.length, blank, duration: meta?.duration, step: frameTimes(meta?.duration, options.every, options.max).step };
}

// --- self test -------------------------------------------------------------------------------------------------------
async function selftest() {
	let failed = 0;
	const check = (name, ok) => {
		if (!ok) {
			failed++;
			console.error("FAIL " + name);
		}
	};
	const a = frameTimes(10, 2, 150);
	check("5 frames for 10 s at 2 s", a.times.length === 5 && a.times[0] === 1 && a.times[4] === 9 && a.step === 2);
	const b = frameTimes(1200, 2, 150);
	check("a 20 minute video gives at most 150 frames", b.times.length === 150 && b.step === 8);
	check("a very short video gives one frame", frameTimes(1, 2, 150).times.length === 1);
	check("no duration gives none", frameTimes(0, 2, 150).times.length === 0 && frameTimes(NaN, 2, 150).times.length === 0);
	check("the last time stays inside the video", Math.max(...frameTimes(3, 2, 150).times) < 3);
	check("size keeps the aspect", frameSize(1080, 2340, 480).join() === "480,1040");
	check("size never grows the video", frameSize(320, 240, 480).join() === "320,240");
	check("range from a start", JSON.stringify(parseRange("bytes=0-", 1000)) === '{"start":0,"end":999}');
	check("range with both ends", JSON.stringify(parseRange("bytes=100-199", 1000)) === '{"start":100,"end":199}');
	check("range of the last bytes", JSON.stringify(parseRange("bytes=-100", 1000)) === '{"start":900,"end":999}');
	check("range past the file is null", parseRange("bytes=2000-", 1000) === null && parseRange("bad", 1000) === null);
	// end to end: Chrome records a 3 s WebM (red, green, blue), then this tool takes a frame every second from it
	const chrome = process.env.CHROME_PATH || CHROME_DEFAULT;
	if (existsSync(chrome)) {
		const work = mkdtempSync(path.join(tmpdir(), "frames-selftest-"));
		const video = path.join(work, "clip.webm");
		const gen = await runPage({ pageHtml: GEN_PAGE, routes: { "/gen-video": (_u, body) => writeFileSync(video, body) }, timeoutMs: 60000 });
		check("Chrome records the test clip: " + (gen.error || ""), gen.ok && existsSync(video) && statSync(video).size > 1000);
		if (gen.ok && existsSync(video)) {
			const out = await extractFrames(video, path.join(work, "frames"), { every: 1, max: 150, width: 160, chrome: "", timeoutMs: 60000 });
			check("frames come out: " + (out.error || ""), !out.error && (out.count === 3 || out.count === 4)); // the 3.1 s recording can be a little over 3 s long
			if (!out.error) {
				check("no frame is black", out.blank === 0);
				const sizes = [1, 2, 3].map((i) => readFileSync(path.join(work, "frames", `frame-000${i}.png`)));
				check("the frames differ (red, green, blue)", sizes[0].compare(sizes[1]) !== 0 && sizes[1].compare(sizes[2]) !== 0);
				const meta = JSON.parse(readFileSync(path.join(work, "frames", "frames.json"), "utf8"));
				check("frames.json lists every frame and the first is near 0.5 s", meta.frames.length === out.count && Math.abs(meta.frames[0].t - 0.5) < 0.6);
				const sheets = buildAll(path.join(work, "frames"), path.join(work, "frames", "sheet"), { lag: 0, sheet: 12, perRow: 10, cellW: 80, title: "selftest", trace: "", chrome: "", viewport: [160, 120] });
				check("both sheets are written", sheets.frames === out.count && existsSync(path.join(work, "frames", "sheet.strip.png")) && existsSync(path.join(work, "frames", "sheet.sheet.png")));
			}
		}
		rmSync(work, { recursive: true, force: true });
	} else {
		console.log("frames-from-video selftest: Chrome not found, end-to-end check skipped");
	}
	if (failed) die(failed + " self-test check(s) failed");
	console.log("frames-from-video selftest: ok");
}

// --- command line ------------------------------------------------------------------------------------------------
const isMain = process.argv[1] && path.resolve(process.argv[1]) === path.resolve(new URL(import.meta.url).pathname.replace(/^\/([A-Za-z]:)/, "$1"));
if (isMain) {
	const args = process.argv.slice(2);
	if (args.includes("--selftest")) {
		await selftest();
	} else {
		const positional = [];
		const options = { every: 2, max: 150, width: 480, sheet: 12, perRow: 10, title: "", chrome: "" };
		const names = { "per-row": "perRow" };
		for (let i = 0; i < args.length; i++) {
			const a = args[i];
			if (a.startsWith("--")) {
				const key = names[a.slice(2)] || a.slice(2);
				if (!(key in options)) die("unknown option " + a);
				options[key] = typeof options[key] === "number" ? Number(args[++i]) : args[++i];
			} else positional.push(a);
		}
		if (positional.length !== 2) die("usage: node scripts/frames-from-video.mjs <video> <out-dir> [--every 2] [--max 150] [--width 480] [--sheet 12] [--per-row 10] [--title text]");
		await main(positional[0], positional[1], options);
	}
}
