#!/usr/bin/env node
// mockjudge studio-audit: judge v2 on a Studio capture instead of an HTML mockup (R-0055, ticket VG2).
// Protocol: docs/product/judge-v2.md ("Known limits": a Studio capture uses the same protocol, with facts from execute_luau measurements
// instead of audit.json). Node 24 only, no browser, no npm package.
//
//   node scripts/mockjudge/studio-audit.mjs audit    --shots DIR --rects DIR --out DIR [--only id,id] [--spec tests/golden-shots.json]
//   node scripts/mockjudge/studio-audit.mjs plan     --audit DIR --diff diff.json --judge DIR [--all] [--mode 3|6]
//   node scripts/mockjudge/studio-audit.mjs verdicts --audit DIR --judge DIR --out DIR
//   node scripts/mockjudge/studio-audit.mjs selftest
//
// audit     reads <shot id>.jpg|png in --shots and <shot id>.rects.json in --rects (written by scripts/studio/gate-measure.luau),
//           runs the [M] rules on the measured rects and writes DIR/audit.json (the same shape as run.mjs, so brief.mjs and sample.mjs
//           read it) and DIR/audit.md. A shot with no rects file is listed UNMEASURED: its [M] lines are not decided, never "pass".
// plan      for each CHANGED shot of diff.json (or every shot with --all) that has an anchor, runs brief.mjs --write-all (3 or 6 prompts)
//           and prints the agent tasks. The orchestrator hands each task to a `mockjudge` subagent, in waves of at most 8.
// verdicts  aggregates the judges' JSON files and writes DIR/<shot id>.json: the [M] status, every [J] line and one `pass`.
//
// Rects file (GUI pixels of the device, one object):
//   { "shot": "shop-land", "viewport": [750, 381], "offset": [0, 58], "scale": 1,
//     "rects": [ { "k": "text|control|icon|panel|layer", "name": "...", "text": "...", "x": 1, "y": 2, "w": 3, "h": 4,
//                  "px": 22, "group": "parent name", "chip": false, "word": true, "icon": false,
//                  "center": "x|y|xy", "centerIn": [x, y, w, h] } ] }
// `offset` and `scale` map GUI pixels to picture pixels (the top-bar inset, a scaled capture): the audit measures in GUI pixels, the judges'
// FACTS and boxes are in picture pixels. A `layer` rect is a declared overlay (a toast, a reveal card): exempt from M1 and M3.
// `center` asks M2 to check that the rect's centre is within 1 px of the centre of `centerIn` (default: the viewport) on that axis.
// M6 (contrast) and M8 (screen share) are not measured from a capture: M6 is UNKNOWN for every text, M8 is N/A. The judges settle them by eye.

import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, rmSync, writeFileSync } from "node:fs";
import { createHash } from "node:crypto";
import { tmpdir } from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { aggregate } from "./aggregate.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, "..", "..");
const fwd = (p) => p.replace(/\\/g, "/");
const SCALE = [4, 8, 12, 16, 24];
const RULE_TEXT = {
	M1: "overlap: boxes of text, icons and controls that intersect and are not nested or a declared layer",
	M2: "off-centre: a rect marked `center` more than 1 px from the centre of its container (default: the viewport)",
	M3: "outside the viewport: a rect beyond the screen edge",
	M4: "text under 16 px (real on-screen px)",
	M5: "tap target under 44 px on either axis",
	M6: "contrast: not measured from a capture (UNKNOWN for text; the judges look)",
	M7: "gaps between sibling controls that share a row or a column off the 4/8/12/16/24 scale",
	M8: "screen share: not measured from a capture (N/A)",
	M9: "sibling parity: controls of one group that share a row or column differ by more than 10 percent",
};

// ---------------------------------------------------------------------------------------------------------------- the rules
const r1 = (n) => Math.round(n * 10) / 10;
const box = (r) => `[${r1(r.x)},${r1(r.y)} ${r1(r.w)}x${r1(r.h)}]`;
const desc = (r) => `${r.k} ${JSON.stringify(r.text || r.name || "")} ${box(r)}`;
const nested = (a, b) => (a.x <= b.x + 0.5 && a.y <= b.y + 0.5 && a.x + a.w >= b.x + b.w - 0.5 && a.y + a.h >= b.y + b.h - 0.5) || (b.x <= a.x + 0.5 && b.y <= a.y + 0.5 && b.x + b.w >= a.x + a.w - 0.5 && b.y + b.h >= a.y + a.h - 0.5);
const onScale = (g) => g === 0 || SCALE.some((s) => Math.abs(g - s) <= 1) || g > 24;

export function runRules(shot) {
	const [vw, vh] = shot.viewport;
	const rects = (shot.rects || []).filter((r) => r.w > 0 && r.h > 0);
	const R = Object.fromEntries(Object.keys(RULE_TEXT).map((id) => [id, { status: "PASS", findings: [], checked: 0, unknown: 0 }]));
	const fail = (id, msg, rect) => {
		R[id].findings.push({ msg, rect: rect ? [r1(rect.x), r1(rect.y), r1(rect.w), r1(rect.h)] : undefined });
		R[id].status = "FAIL";
	};
	const solid = rects.filter((r) => r.k !== "layer" && r.k !== "panel");
	// M1
	for (let i = 0; i < solid.length; i++)
		for (let j = i + 1; j < solid.length; j++) {
			const a = solid[i], b = solid[j];
			R.M1.checked++;
			const ox = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x);
			const oy = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y);
			if (ox > 1 && oy > 1 && !nested(a, b)) fail("M1", `${desc(a)} overlaps ${desc(b)} by ${r1(ox)}x${r1(oy)} px`, a);
		}
	// M2
	for (const r of rects.filter((r) => r.center)) {
		R.M2.checked++;
		const c = r.centerIn || [0, 0, vw, vh];
		const dx = r.x + r.w / 2 - (c[0] + c[2] / 2), dy = r.y + r.h / 2 - (c[1] + c[3] / 2);
		if (r.center.includes("x") && Math.abs(dx) > 1) fail("M2", `${desc(r)} is ${r1(dx)} px off centre across`, r);
		if (r.center.includes("y") && Math.abs(dy) > 1) fail("M2", `${desc(r)} is ${r1(dy)} px off centre down`, r);
	}
	// M3 (panels count: an off-screen window is the worst case; a layer is exempt)
	for (const r of rects.filter((r) => r.k !== "layer")) {
		R.M3.checked++;
		if (r.x < -1 || r.y < -1 || r.x + r.w > vw + 1 || r.y + r.h > vh + 1) fail("M3", `${desc(r)} reaches outside the ${vw}x${vh} screen`, r);
	}
	// M4, M5, M6
	for (const r of rects.filter((r) => r.k === "text" || (r.k === "control" && r.px))) {
		if (!r.px) continue;
		R.M4.checked++;
		if (r.px < 16) fail("M4", `${desc(r)} is ${r.px} px text (under 16)`, r);
		R.M6.unknown++;
	}
	for (const r of rects.filter((r) => r.k === "control")) {
		R.M5.checked++;
		if (r.w < 43.99 || r.h < 43.99) fail("M5", `${desc(r)} is a tap target under 44 px`, r);
	}
	if (R.M6.unknown) R.M6.status = "UNKNOWN";
	// M7 and M9: siblings of one group
	const groups = {};
	for (const r of rects.filter((r) => r.k === "control" && r.group)) (groups[r.group] ||= []).push(r);
	for (const [g, list] of Object.entries(groups))
		for (let i = 0; i < list.length; i++)
			for (let j = i + 1; j < list.length; j++) {
				const a = list[i], b = list[j];
				const sameRow = Math.min(a.y + a.h, b.y + b.h) - Math.max(a.y, b.y) > 0;
				const sameCol = Math.min(a.x + a.w, b.x + b.w) - Math.max(a.x, b.x) > 0;
				if (sameRow && !sameCol) {
					R.M7.checked++;
					const gap = Math.max(a.x, b.x) - Math.min(a.x + a.w, b.x + b.w);
					if (!onScale(gap)) fail("M7", `gap ${r1(gap)} px between ${desc(a)} and ${desc(b)} in ${g}: not 4, 8, 12, 16 or 24`, a);
				} else if (sameCol && !sameRow) {
					R.M7.checked++;
					const gap = Math.max(a.y, b.y) - Math.min(a.y + a.h, b.y + b.h);
					if (!onScale(gap)) fail("M7", `gap ${r1(gap)} px between ${desc(a)} and ${desc(b)} in ${g}: not 4, 8, 12, 16 or 24`, a);
				}
				if (sameRow || sameCol) {
					R.M9.checked++;
					const chip = a.chip || b.chip;
					const differ = (p, q) => Math.abs(p - q) > 1 && Math.abs(p - q) / Math.max(p, q) > 0.1;
					const crossH = sameRow && differ(a.h, b.h), crossW = sameCol && differ(a.w, b.w);
					if (crossH || crossW || (!chip && sameRow && differ(a.w, b.w)) || (!chip && sameCol && differ(a.h, b.h))) {
						if (!(a.sizeDeclared || b.sizeDeclared)) fail("M9", `${desc(a)} and ${desc(b)} in ${g} differ by more than 10 percent`, a);
					}
				}
			}
	R.M8.status = "N/A";
	if (!R.M7.checked) R.M7.status = "N/A";
	if (!R.M9.checked) R.M9.status = "N/A";
	if (!R.M2.checked) R.M2.status = "N/A";
	return R;
}

// ---------------------------------------------------------------------------------------------------------------- image size
export function imageSize(buf) {
	if (buf.length > 24 && buf.readUInt32BE(0) === 0x89504e47) return [buf.readUInt32BE(16), buf.readUInt32BE(20)];
	if (buf[0] === 0xff && buf[1] === 0xd8) {
		let p = 2;
		while (p + 9 < buf.length) {
			if (buf[p] !== 0xff) { p++; continue; }
			const m = buf[p + 1];
			if (m >= 0xc0 && m <= 0xcf && m !== 0xc4 && m !== 0xc8 && m !== 0xcc) return [buf.readUInt16BE(p + 7), buf.readUInt16BE(p + 5)];
			p += 2 + buf.readUInt16BE(p + 2);
		}
	}
	return null;
}

// ---------------------------------------------------------------------------------------------------------------- audit
function frameFacts(shot) {
	const [ox, oy] = shot.offset || [0, 0];
	const k = shot.scale || 1;
	const rc = (n) => Math.round(n * 10) / 10;
	const px = (r) => ({ x: rc(r.x * k + ox), y: rc(r.y * k + oy), w: rc(r.w * k), h: rc(r.h * k) });
	const controls = shot.rects.filter((r) => r.k === "control").map((r) => ({ label: r.text || r.name || "(no label)", ...px(r), icon: !!r.icon, text: !!r.word || !!r.text, fontPx: r.px ?? null }));
	const texts = shot.rects.filter((r) => r.k === "text").map((r) => ({ text: r.text || "", px: r.px ?? null, rect: (({ x, y, w, h }) => `[${x},${y} ${w}x${h}]`)(px(r)) }));
	const sizes = shot.rects.filter((r) => r.px).map((r) => r.px);
	return { minTextPx: sizes.length ? Math.min(...sizes) : null, controls, texts, share: { screenShare: null, fieldShare: null } };
}

export function auditShot(id, imgFile, shot, size) {
	const rules = shot ? runRules(shot) : null;
	const frame = {
		name: id,
		file: id + ".png", // brief.mjs looks a frame up by "<name>.png"; `png` is the real file (a JPEG capture keeps its extension)
		png: fwd(path.resolve(imgFile)),
		sha256: createHash("sha256").update(readFileSync(imgFile)).digest("hex").slice(0, 16),
		size: size || (shot ? shot.viewport : [0, 0]),
		k: shot?.scale || 1,
		measured: !!shot,
		rules: rules || Object.fromEntries(Object.keys(RULE_TEXT).map((m) => [m, { status: "UNMEASURED", findings: [], checked: 0, unknown: 0 }])),
		hints: [],
		exemptions: [],
		warnings: shot ? [] : ["no rects file: the [M] lines are not decided for this shot"],
		facts: shot ? frameFacts(shot) : { minTextPx: null, controls: [], texts: [], share: { screenShare: null, fieldShare: null } },
		pngSize: size || null,
	};
	const st = Object.values(frame.rules).map((r) => r.status);
	frame.status = st.includes("FAIL") ? "FAIL" : st.includes("UNMEASURED") ? "UNMEASURED" : st.includes("UNKNOWN") ? "UNKNOWN" : "PASS";
	return frame;
}

function cmdAudit(a) {
	const shotsDir = need(a, "--shots"), rectsDir = need(a, "--rects"), out = need(a, "--out");
	const only = a["--only"] ? a["--only"].split(",") : null;
	const images = readdirSync(shotsDir).filter((f) => /\.(png|jpe?g)$/i.test(f)).sort();
	mkdirSync(out, { recursive: true });
	const frames = [];
	for (const f of images) {
		const id = f.replace(/\.[^.]+$/, "");
		if (only && !only.includes(id)) continue;
		const rf = path.join(rectsDir, id + ".rects.json");
		const shot = existsSync(rf) ? JSON.parse(readFileSync(rf, "utf8")) : null;
		const file = path.join(shotsDir, f);
		frames.push(auditShot(id, file, shot, imageSize(readFileSync(file))));
	}
	const summary = { frames: frames.length, fail: frames.filter((f) => f.status === "FAIL").length, unmeasured: frames.filter((f) => f.status === "UNMEASURED").length, unknown: frames.filter((f) => f.status === "UNKNOWN").length, pass: frames.filter((f) => f.status === "PASS").length };
	const doc = { page: "studio capture " + fwd(shotsDir), adapter: "studio-rects", chrome: null, gapScale: SCALE, fonts: "", exemptions: [], warnings: [], pageErrors: [], summary, rules: RULE_TEXT, frames };
	writeFileSync(path.join(out, "audit.json"), JSON.stringify(doc, null, 1));
	const md = ["# Studio capture audit", "", `${summary.frames} shots: ${summary.fail} FAIL, ${summary.unmeasured} UNMEASURED, ${summary.unknown} UNKNOWN (contrast), ${summary.pass} PASS.`, "", "| Shot | Picture | " + Object.keys(RULE_TEXT).join(" | ") + " |", "| --- | --- | " + Object.keys(RULE_TEXT).map(() => "---").join(" | ") + " |"];
	for (const f of frames) md.push(`| ${f.name} | ${f.pngSize ? f.pngSize.join("x") : "?"} | ` + Object.values(f.rules).map((r) => (r.status === "PASS" ? "ok" : r.status === "FAIL" ? "FAIL " + r.findings.length : r.status === "UNKNOWN" ? "? " + r.unknown : r.status === "UNMEASURED" ? "-" : "-")).join(" | ") + " |");
	for (const f of frames) {
		const lines = Object.entries(f.rules).flatMap(([id, r]) => r.findings.map((x) => `- ${id} ${x.msg}`));
		if (lines.length) md.push("", `## ${f.name}`, ...lines);
	}
	writeFileSync(path.join(out, "audit.md"), md.join("\n") + "\n");
	console.log(`studio-audit: ${summary.frames} shots, ${summary.fail} FAIL, ${summary.unmeasured} UNMEASURED -> ${fwd(path.join(out, "audit.json"))}`);
	return summary.fail ? 1 : 0;
}

// ---------------------------------------------------------------------------------------------------------------- plan and verdicts
const A = (p) => "scripts/mockjudge/anchors/" + p;
export function anchorsFor(shot) {
	const dev = shot.device;
	const tab = dev === "tab", port = dev === "port";
	switch (shot.anchor) {
		case "hud":
			return { rubric: "hangout", anchors: ["docs/ui/references/top-game-2.webp"] };
		case "window":
			return { rubric: "hangout", anchors: [`${A(tab ? "wheel-reveal-1375x1032.jpg" : "wheel-reveal-750x381.jpg")}=H4,H5,H11`, "docs/ui/references/top-game-3.png"] };
		case "board":
			return { rubric: "hangout", anchors: ["docs/ui/references/top-game-3.png", `${A("checkers-studio-750x381.jpg")}=H11`] };
		case "arcade":
			return { rubric: "arcade", anchors: [A(tab ? "arcade-baskettoss-1375x1032.png" : port ? "arcade-snake-401x778.png" : "arcade-snake-750x381.png")] };
		default:
			return null; // venue views: no anchor exists, so they are compared by the diff only
	}
}

function loadSpec(a) {
	const f = a["--spec"] || path.join(ROOT, "tests", "golden-shots.json");
	return Object.fromEntries(JSON.parse(readFileSync(f, "utf8")).shots.map((s) => [s.id, s]));
}

function cmdPlan(a) {
	const audit = JSON.parse(readFileSync(path.join(need(a, "--audit"), "audit.json"), "utf8"));
	const diff = a["--diff"] ? JSON.parse(readFileSync(a["--diff"], "utf8")) : null;
	const judgeDir = need(a, "--judge");
	const spec = loadSpec(a);
	const want = a["--all"] ? audit.frames.map((f) => f.name) : diff.shots.filter((s) => s.status === "changed" || s.status === "new").map((s) => s.id);
	const tasks = [], skipped = [];
	for (const id of want) {
		const frame = audit.frames.find((f) => f.name === id);
		const s = spec[id];
		const plan = s && anchorsFor(s);
		if (!frame || !plan) { skipped.push(id + (frame ? " (a venue view has no anchor: diff only)" : " (no capture in the audit)")); continue; }
		const args = ["scripts/mockjudge/brief.mjs", "--audit", path.join(need(a, "--audit"), "audit.json"), "--frame", id, "--rubric", plan.rubric, "--mode", a["--mode"] || "3", "--write-all", judgeDir, "--note", "A Studio capture of the built game. Judge only what the picture shows; the FACTS come from execute_luau measurements."];
		for (const an of plan.anchors) args.push("--anchor", an);
		const r = spawnSync(process.execPath, args, { cwd: ROOT, encoding: "utf8" });
		if (r.status !== 0) { console.error(r.stderr); return 2; }
		console.log(r.stdout.trim());
		tasks.push(...JSON.parse(readFileSync(path.join(judgeDir, `tasks-${id}.json`), "utf8")));
	}
	writeFileSync(path.join(judgeDir, "tasks.json"), JSON.stringify(tasks, null, 1));
	console.log(`studio-audit: ${tasks.length} judge tasks in ${fwd(path.join(judgeDir, "tasks.json"))} (waves of at most 8); skipped: ${skipped.length ? skipped.join("; ") : "none"}`);
	return 0;
}

export function verdictFor(frame, lineResult) {
	const m = Object.fromEntries(Object.entries(frame.rules).map(([id, r]) => [id, { status: r.status, findings: r.findings.map((x) => x.msg) }]));
	const mFail = Object.values(frame.rules).some((r) => r.status === "FAIL");
	const j = lineResult || {};
	const jFail = Object.values(j).some((l) => !l.pass);
	return { shot: frame.name, M: m, J: j, judged: !!lineResult, pass: !mFail && !jFail, failedM: Object.entries(frame.rules).filter(([, r]) => r.status === "FAIL").map(([id]) => id), failedJ: Object.entries(j).filter(([, l]) => !l.pass).map(([id]) => id) };
}

function cmdVerdicts(a) {
	const audit = JSON.parse(readFileSync(path.join(need(a, "--audit"), "audit.json"), "utf8"));
	const judgeDir = need(a, "--judge"), out = need(a, "--out");
	mkdirSync(out, { recursive: true });
	const byFrame = {};
	for (const f of readdirSync(judgeDir).filter((f) => f.endsWith(".json") && f.includes("__"))) {
		try {
			const j = JSON.parse(readFileSync(path.join(judgeDir, f), "utf8"));
			(byFrame[j.frame || f.split("__")[0]] ||= []).push(j);
		} catch (e) {
			console.error("studio-audit: INVALID judge file " + f + ": " + e.message);
			return 2;
		}
	}
	let failed = 0;
	for (const f of audit.frames) {
		const js = byFrame[f.name];
		const v = verdictFor(f, js ? aggregate(js, []) : null);
		if (!js && !Object.values(f.rules).some((r) => r.status === "FAIL") && f.measured === false) v.pass = null;
		writeFileSync(path.join(out, f.name + ".json"), JSON.stringify(v, null, 1));
		if (v.pass === false) failed++;
	}
	console.log(`studio-audit: ${audit.frames.length} verdict files in ${fwd(out)}, ${failed} shot(s) not passing`);
	return 0;
}

// ---------------------------------------------------------------------------------------------------------------- selftest
function selftest() {
	let bad = 0;
	const check = (name, ok, d = "") => { if (!ok) { bad++; console.log("FAIL " + name + (d ? ": " + d : "")); } };
	const base = () => ({
		shot: "t", viewport: [750, 381], rects: [
			{ k: "panel", name: "Window", x: 125, y: 40, w: 500, h: 300, center: "xy", centerIn: [0, 0, 750, 381] },
			{ k: "text", text: "Shop", x: 300, y: 60, w: 100, h: 28, px: 26 },
			{ k: "control", text: "Buy", x: 200, y: 280, w: 120, h: 48, px: 22, group: "Row", word: true },
			{ k: "control", text: "Close", x: 332, y: 280, w: 120, h: 48, px: 22, group: "Row", word: true },
		],
	});
	const status = (shot, id) => runRules(shot)[id].status;
	check("a clean shot passes every measured rule", ["M1", "M2", "M3", "M4", "M5", "M7", "M9"].every((id) => status(base(), id) !== "FAIL"), JSON.stringify(Object.fromEntries(Object.entries(runRules(base())).map(([k, v]) => [k, v.status]))));
	check("M6 is UNKNOWN, never pass", status(base(), "M6") === "UNKNOWN");
	const p = base(); p.rects[0].x += 9; // the planted fault: a panel 9 px off centre
	check("planted off-centre panel fails M2", status(p, "M2") === "FAIL" && runRules(p).M2.findings[0].msg.includes("off centre"));
	const o = base(); o.rects[3].x = 300; // overlap
	check("overlapping controls fail M1", status(o, "M1") === "FAIL");
	const s = base(); s.rects[1].px = 12;
	check("12 px text fails M4", status(s, "M4") === "FAIL");
	const t = base(); t.rects[2].h = 36;
	check("a 36 px tap target fails M5 (and M9 against its mate)", status(t, "M5") === "FAIL" && status(t, "M9") === "FAIL");
	const g = base(); g.rects[3].x = 330; // gap 10
	check("a 10 px gap fails M7", status(g, "M7") === "FAIL");
	const e = base(); e.rects[3].x = 700;
	check("a control off the screen fails M3", status(e, "M3") === "FAIL");
	const l = base(); l.rects.push({ k: "layer", name: "Toast", x: 320, y: 60, w: 100, h: 30 });
	check("a declared layer is exempt from overlap", status(l, "M1") === "PASS");
	// image size
	const png = Buffer.alloc(33); png.writeUInt32BE(0x89504e47, 0); png.writeUInt32BE(750, 16); png.writeUInt32BE(381, 20);
	check("png size", imageSize(png).join("x") === "750x381");
	const jpg = Buffer.from([0xff, 0xd8, 0xff, 0xe0, 0, 4, 0, 0, 0xff, 0xc0, 0, 11, 8, 0x02, 0xf1, 0x05, 0xdc, 1, 0, 0, 0]);
	check("jpeg size", imageSize(jpg)?.join("x") === "1500x753", String(imageSize(jpg)));
	// anchors
	check("window shot at tablet uses the 1375 anchor", anchorsFor({ anchor: "window", device: "tab" }).anchors[0].includes("1375x1032"));
	check("arcade portrait uses the 401 anchor and the arcade rubric", anchorsFor({ anchor: "arcade", device: "port" }).anchors[0].includes("401x778") && anchorsFor({ anchor: "arcade", device: "port" }).rubric === "arcade");
	check("a venue view has no anchor", anchorsFor({ anchor: "venue", device: "desk" }) === null);
	// a whole audit round trip through the files
	const tmp = mkdtempSync(path.join(tmpdir(), "studio-audit-"));
	try {
		mkdirSync(path.join(tmp, "shots")); mkdirSync(path.join(tmp, "rects"));
		writeFileSync(path.join(tmp, "shots", "ok.png"), png); writeFileSync(path.join(tmp, "shots", "bad.png"), png); writeFileSync(path.join(tmp, "shots", "none.png"), png);
		writeFileSync(path.join(tmp, "rects", "ok.rects.json"), JSON.stringify(base()));
		writeFileSync(path.join(tmp, "rects", "bad.rects.json"), JSON.stringify(p));
		const code = cmdAudit({ "--shots": path.join(tmp, "shots"), "--rects": path.join(tmp, "rects"), "--out": path.join(tmp, "out") });
		const doc = JSON.parse(readFileSync(path.join(tmp, "out", "audit.json"), "utf8"));
		const by = Object.fromEntries(doc.frames.map((f) => [f.name, f]));
		check("audit exits 1 with a FAIL", code === 1);
		check("audit: the planted fault fails its shot only", by.bad.status === "FAIL" && by.ok.status !== "FAIL");
		check("audit: a shot with no rects is UNMEASURED, not pass", by.none.status === "UNMEASURED" && by.none.rules.M1.status === "UNMEASURED");
		check("audit: frame file name ends .png for brief.mjs", by.ok.file === "ok.png" && by.ok.facts.controls.length === 2 && by.ok.facts.minTextPx === 22);
		const v = verdictFor(by.bad, { H5: { pass: true } });
		check("verdict: a failed [M] line fails the shot", v.pass === false && v.failedM.join() === "M2");
		check("verdict: a failed [J] line fails the shot", verdictFor(by.ok, { H5: { pass: false } }).pass === false);
		check("verdict: all pass", verdictFor(by.ok, { H5: { pass: true } }).pass === true);
		// brief.mjs reads the audit (the judge input path)
		const r = spawnSync(process.execPath, [path.join(HERE, "brief.mjs"), "--audit", path.join(tmp, "out"), "--frame", "ok", "--anchor", "docs/ui/references/top-game-3.png"], { cwd: ROOT, encoding: "utf8" });
		check("brief.mjs builds a prompt from a studio audit", r.status === 0 && r.stdout.includes("FACTS") && r.stdout.includes("at 200,280 size 120x48"), (r.stderr || "").slice(0, 200));
	} finally {
		rmSync(tmp, { recursive: true, force: true });
	}
	console.log(bad ? `studio-audit selftest FAILED (${bad})` : "studio-audit selftest passed");
	return bad ? 1 : 0;
}

// ---------------------------------------------------------------------------------------------------------------- main
function parse(argv) {
	const o = {};
	for (let i = 0; i < argv.length; i++) if (argv[i].startsWith("--")) o[argv[i]] = argv[i + 1] && !argv[i + 1].startsWith("--") ? argv[++i] : "1";
	return o;
}
function need(a, k) {
	if (!a[k]) (console.error("studio-audit: " + k + " is required"), process.exit(2));
	return a[k];
}
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	const [cmd, ...rest] = process.argv.slice(2);
	const a = parse(rest);
	const run = { audit: cmdAudit, plan: cmdPlan, verdicts: cmdVerdicts, selftest }[cmd];
	if (!run) (console.error("usage: node scripts/mockjudge/studio-audit.mjs audit|plan|verdicts|selftest ..."), process.exit(2));
	process.exitCode = run(a);
}
