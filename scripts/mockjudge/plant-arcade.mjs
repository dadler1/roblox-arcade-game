#!/usr/bin/env node
// mockjudge plant-arcade: the arcade half of the judge v2 calibration (card 8b6022; docs/product/judge-v2.md, "Calibration").
// Takes the known-good arcade frame scripts/mockjudge/fixtures/good-arcade.html and writes four planted frames, each carrying several defects
// that belong to DIFFERENT arcade lines (A1 to A15 of docs/product/arcade-retro-rubric.md). The judged half then briefs the arcade rubric
// against the arcade anchor for the good frame and the four planted ones (brief.mjs --rubric arcade) and counts, per line, whether the
// judges confirmed the planted defect (strict majority of the judgments, as in the protocol).
//
//   node scripts/mockjudge/plant-arcade.mjs [--out DIR]      (default scripts/mockjudge/out/arcade-calibration)
//
// Writes <out>/planted/<frame>.html, <out>/audits/<frame>/ (PNG + audit.json + audit.md from run.mjs) and <out>/plan.json (frame, planted
// line, the box a judge should quote). Exit 0 when the good frame passes the audit, 1 when it fails, 2 when the audit cannot run.

import { spawnSync } from "node:child_process";
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const RUN = path.join(HERE, "run.mjs");
const GOOD = path.join(HERE, "fixtures", "good-arcade.html");

const argIndex = process.argv.indexOf("--out");
const OUT = path.resolve(argIndex >= 0 ? process.argv[argIndex + 1] : path.join(HERE, "out", "arcade-calibration"));

// Each planted frame: a name and its defects. A defect has the rubric line, what is wrong, the box (x,y,w,h in the frame's pixels) a judge
// should quote, `css` (rules appended to the page) and/or `html` (added at the end of the container named by `into`).
export const FRAMES = [
	{
		name: "arcade-forms",
		defects: [
			{ line: "A1", what: "the Score plate is a smooth gradient with rounded vector corners, not a pixel plate", box: "18,18,81,72", css: "#score{clip-path:none;background:linear-gradient(180deg,#ffb347,#ff5e62);border-radius:18px}#score>div{background:linear-gradient(180deg,#7a4fd0,#4f2d9c);border-radius:15px}" },
			{ line: "A2", what: "the Pause control is a circle", box: "673,18,45,45", css: "#pause{width:45px;height:45px;border-radius:50%;left:664px}" },
			{ line: "A3", what: "the Leave key is flat: no bevel, no drop edge", box: "660,75,72,45", css: "#leave{border:0;box-shadow:none}" },
			{ line: "A9", what: "the Time value is 16 px, the Score value 24 px (one plate type, two sizes)", box: "18,102,81,72", css: "#time .v{font-size:16px;line-height:18px}" },
		],
	},
	{
		name: "arcade-content",
		defects: [
			{ line: "A11", what: "the Pause control is an octagon, a one-off shape beside the Leave keycap", box: "660,18,72,45", css: "#pause{border:0;clip-path:polygon(30% 0,70% 0,100% 30%,100% 70%,70% 100%,30% 100%,0 70%,0 30%)}" },
			{ line: "A4", what: "an own-name and portrait box (DANIEL) under the plates", box: "18,186,81,81", into: "hud-left", html: '<div id="me" style="position:absolute;left:9px;top:177px;width:81px;height:81px;background:#2B2468;border:3px solid #2EE6F5"><div style="width:42px;height:42px;margin:6px auto 0;background:#FFC49A;border:3px solid #FFF4DC"></div><span style="display:block;text-align:center;font-size:16px;line-height:18px;margin-top:6px">DANIEL</span></div>' },
			{ line: "A10", what: "the score is shown a second time under the keys (120 twice)", box: "660,309,72,27", into: "hud-right", html: '<div id="score2" style="position:absolute;left:651px;top:300px;width:72px;text-align:center;font-size:24px;line-height:27px;color:#FFE23A">120</div>' },
			{ line: "A15", what: "an unexplained plate with codes (KQ-7, 3F) that a child cannot read", box: "660,209,81,72", into: "hud-right", html: '<div class="plate" id="odd" style="left:651px;top:200px"><div><span class="w">KQ-7</span><span class="v">3F</span></div></div>' },
		],
	},
	{
		name: "arcade-layout",
		defects: [
			{ line: "A13", what: "four more plates stacked 3 px apart in the left column: a crowded cluster", box: "18,18,81,300", css: "#score,#time,.crowd{height:54px}#score{top:9px!important}#time{top:66px!important}.plate>div{gap:0}", into: "hud-left", html: '<div class="plate crowd" style="left:9px;top:123px"><div><span class="w">BEST</span><span class="v">300</span></div></div><div class="plate crowd" style="left:9px;top:180px"><div><span class="w">COMBO</span><span class="v">x3</span></div></div><div class="plate crowd" style="left:9px;top:237px"><div><span class="w">LEVEL</span><span class="v">04</span></div></div><div class="plate crowd" style="left:9px;top:294px"><div><span class="w">LIVES</span><span class="v">03</span></div></div>' },
			{ line: "A6", what: "the field is a small box in the top left; the right and bottom of the screen are empty", box: "108,18,300,200", css: "#field{width:300px;height:200px}" },
			{ line: "A7", what: "a huge bright BONUS banner over the field pulls the eye from the play", box: "159,159,432,72", into: "hud-right", html: '<div id="banner" style="position:absolute;left:150px;top:150px;width:432px;height:72px;background:#FFE23A;color:#FF2E3E;font-size:48px;line-height:72px;text-align:center">BONUS!!!</div>' },
		],
	},
	{
		name: "arcade-family",
		defects: [
			{ line: "A5", what: "the HUD lies over the play field (plates in the field's corners, keys on its edge) instead of the cabinet columns", box: "108,18,534,345", css: "#score{left:120px!important;top:24px!important}#time{left:531px!important;top:24px!important}#pause{left:120px!important;top:288px!important}#leave{left:531px!important;top:288px!important}.plate{z-index:2}" },
			{ line: "A14", what: "a pastel palette, a sans-serif font and rounded wooden plates: it does not belong to the arcade family", box: "0,0,750,381", css: ".frame{background:#f4e3c1}.screen{background:#ffd9a0;outline-color:#8b5a2b}.field{background:#b5e48c;border-color:#8b5a2b}.plate{background:#8b5a2b}.plate>div{background:#fff1d6}.plate .w{color:#8b5a2b}.plate .v{color:#d1495b}.key{font-family:Arial,sans-serif;border-radius:12px}body,.frame{font-family:Arial,sans-serif}" },
		],
	},
];

function build(frame) {
	let html = readFileSync(GOOD, "utf8");
	html = html.replace('data-frame="arcade-good"', 'data-frame="' + frame.name + '"');
	const css = frame.defects.map((d) => d.css || "").join("\n");
	html = html.replace("</style>", css + "\n</style>");
	for (const d of frame.defects) {
		if (!d.html) continue;
		const open = '<div id="' + d.into + '">';
		const at = html.indexOf(open);
		if (at < 0) throw new Error("no #" + d.into + " in the good frame");
		const close = html.indexOf("\n  </div>", at);
		html = html.slice(0, close) + "\n   " + d.html + html.slice(close);
	}
	return html;
}

function audit(file, outDir) {
	return spawnSync(process.execPath, [RUN, file, "--out", outDir], { encoding: "utf8" });
}

mkdirSync(path.join(OUT, "planted"), { recursive: true });
const plan = { good: "arcade-good", frames: [] };
const good = audit(GOOD, path.join(OUT, "audits", "arcade-good"));
process.stdout.write(good.stdout.split("\n").filter((l) => l.startsWith("| arcade") || l.includes("WARN")).join("\n") + "\n");
for (const frame of FRAMES) {
	const file = path.join(OUT, "planted", frame.name + ".html");
	writeFileSync(file, build(frame));
	const r = audit(file, path.join(OUT, "audits", frame.name));
	process.stdout.write(r.stdout.split("\n").filter((l) => l.startsWith("| " + frame.name)).join("\n") + "\n");
	plan.frames.push({ name: frame.name, defects: frame.defects.map((d) => ({ line: d.line, what: d.what, box: d.box })) });
}
writeFileSync(path.join(OUT, "plan.json"), JSON.stringify(plan, null, 2) + "\n");
console.log("wrote " + path.join(OUT, "plan.json"));
process.exit(good.status === 2 ? 2 : good.status === 0 ? 0 : 1);
