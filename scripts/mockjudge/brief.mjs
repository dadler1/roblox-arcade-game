#!/usr/bin/env node
// mockjudge brief: build the prompt for ONE judgment of judge v2 (docs/product/judge-v2.md): one frame, one anchor, one order, one judge.
//
//   node scripts/mockjudge/brief.mjs --audit <out dir or audit.json> --frame <frame file name, no .png> --anchor <anchor image>
//        --order frame-first|anchor-first --judge 1 --result <path the judge writes its JSON to> [--rubric hangout|arcade] [--lines H5,H6] [--hints] [--facts-labels]
//   By default the judge sees only measured numbers (sizes, positions, text px), not which controls are icon-only or flat (--facts-labels, --hints add them):
//   those are the judged lines, and giving them away would make the calibration circular.
//   node scripts/mockjudge/brief.mjs --audit <dir> --frame <name> --anchor <image> --write-all <dir>   (all 6 prompts: 3 judges x 2 orders)
//
// The prompt carries the measured numbers (from audit.json) as FACTS, the [J] lines of the rubric with their checklist questions
// (checklist.json) and the output format. Give it to a Sonnet subagent (Agent tool, model sonnet) with nothing else.

import { readFileSync, writeFileSync, mkdirSync, existsSync, statSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, "..", "..");

function arg(name, dflt) {
	const i = process.argv.indexOf(name);
	return i >= 0 && process.argv[i + 1] ? process.argv[i + 1] : dflt;
}
const need = (name) => arg(name) || (console.error("brief: " + name + " is required"), process.exit(2));

const auditArg = need("--audit");
const auditFile = existsSync(auditArg) && statSync(auditArg).isDirectory() ? path.join(auditArg, "audit.json") : auditArg;
const frameName = need("--frame");
const anchor = need("--anchor");
const order = arg("--order", "frame-first");
const judge = arg("--judge", "1");
const result = arg("--result", "result.json");
const rubricName = arg("--rubric", "hangout");
if (!["frame-first", "anchor-first"].includes(order)) (console.error("brief: --order is frame-first or anchor-first"), process.exit(2));

const check = JSON.parse(readFileSync(path.join(HERE, "checklist.json"), "utf8"));
const audit = JSON.parse(readFileSync(auditFile, "utf8"));
const frame = audit.frames.find((f) => f.file === frameName + ".png");
if (!frame) (console.error("brief: no frame " + frameName + " in " + auditFile), process.exit(2));
const rubric = check.rubrics[rubricName];
if (!rubric) (console.error("brief: unknown rubric " + rubricName), process.exit(2));

// The rubric's own words for each line.
const text = readFileSync(path.join(ROOT, rubric.file), "utf8").split(/\r?\n/);
const rubricText = {};
for (const row of text) {
	const c = row.split(" | ").map((x) => x.replace(/^\|\s*|\s*\|$/g, "").trim());
	if (/^[HA]\d+$/.test(c[0])) rubricText[c[0]] = c[3];
}
const wanted = (arg("--lines") ? arg("--lines").split(",") : Object.keys(rubric.lines));

const F = [];
const status = Object.entries(frame.rules).map(([id, r]) => `${id} ${r.status}${r.findings.filter((f) => !f.unknown).length ? " (" + r.findings.filter((f) => !f.unknown).length + ")" : ""}`).join(", ");
F.push(`Audit by script (rules M1 overlap, M2 centring, M3 clipping, M4 text under 16 px, M5 taps under 44 px, M6 contrast, M7 gaps off the 4/8/12/16/24 scale, M8 screen share): ${status}. These lines are decided by the script, not by you.`);
F.push(`Frame size: ${frame.size[0]}x${frame.size[1]} px; one PNG pixel is one UI pixel. Smallest text: ${frame.facts.minTextPx} px.`);
const LABELS = process.argv.includes("--facts-labels"), HINTS = process.argv.includes("--hints");
F.push(LABELS ? "CONTROLS (label, x, y, width, height in px, has icon, has word, text px):" : "CONTROLS (every tap target: x, y, width, height in px; what each one shows is for you to see):");
for (const c of frame.facts.controls) F.push(LABELS ? `  ${JSON.stringify(c.label)} at ${c.x},${c.y} size ${c.w}x${c.h} icon=${c.icon} word=${c.text} text=${c.fontPx ?? "-"}` : `  at ${c.x},${c.y} size ${c.w}x${c.h}`);
F.push("TEXTS (text, px, box x,y wxh):");
for (const t of frame.facts.texts.slice(0, 40)) F.push(`  ${JSON.stringify(t.text)} ${t.px} px ${t.rect}`);
if (HINTS && frame.hints.length) {
	F.push("HINTS from the CSS (not proof; confirm or deny each by looking): X1 = control with no visible word, X2 = control with no depth.");
	for (const h of frame.hints) F.push(`  ${h.id} ${h.msg}`);
} else if (HINTS) F.push("HINTS from the CSS: none.");

const L = [];
for (const id of wanted) {
	const e = rubric.lines[id];
	if (!e) continue;
	L.push(`${id} ${e.title}. A 10 looks like: ${rubricText[id] || "(see the rubric)"}`);
	e.questions.forEach((q, i) => L.push(`   Q${i + 1}. ${HINTS ? q : q.replace(/ ?\(The hints[^)]*\)/, "")}`));
}

const frameImg = () => frame.png;
function buildPrompt(order, judge, result) {
	const first = order === "frame-first" ? ["FRAME UNDER TEST", frameImg()] : ["REFERENCE", path.resolve(ROOT, anchor)];
	const second = order === "frame-first" ? ["REFERENCE", path.resolve(ROOT, anchor)] : ["FRAME UNDER TEST", frameImg()];
	return `You are judge ${judge} in a UI review. You compare ONE frame of a game mockup (the FRAME UNDER TEST) with a REFERENCE frame from a top Roblox game, line by line.

The two PNG files below are read in one step together with this prompt (full resolution; read no other file, do not open the HTML). Look at them in this order:
  1. ${first[0]}: ${first[1]}
  2. ${second[0]}: ${second[1]}

FACTS about the frame under test, measured by a script from the browser's layout. They are exact. Never estimate a size, gap, contrast or alignment by eye and never contradict a fact; use these numbers.
${F.join("\n")}

For each LINE below, decide two things:
  verdict: how the frame under test compares with the reference on that line: "better", "equal", "slightly_worse" or "worse". The reference is a professional game; "equal" means you could not tell which is better on that line.
  defect: true or false, from the line's questions: true only if you can point at a concrete defect in the frame under test. If true, "evidence" must quote the box in the frame's PNG pixels as x,y,w,h and say in under 20 words what is wrong there. If you cannot point at pixels, defect is false. Judge only what you see; do not give credit for intent.

LINES:
${L.join("\n")}

OUTPUT: write this JSON to ${result} with the Write tool, nothing else in the file, one key per line id above:
{"judge": ${judge}, "order": "${order}", "frame": "${frameName}", "lines": {"${wanted[0]}": {"verdict": "equal", "defect": false, "evidence": "x,y,w,h: what, or empty when no defect"}}}
Then reply with one word: done.`;
}

const all = arg("--write-all");
if (all) {
	// The full protocol: 3 judges x 2 orders = 6 prompt files in <dir>/prompts, results expected in <dir>/<frame>__<order>__<n>.json.
	mkdirSync(path.join(all, "prompts"), { recursive: true });
	const fwd = (x) => x.split(path.sep).join("/");
	const tasks = [];
	for (const o of ["frame-first", "anchor-first"]) {
		for (let n = 1; n <= check.judges; n++) {
			const res = fwd(path.resolve(all, `${frameName}__${o}__${n}.json`));
			const pf = path.resolve(all, "prompts", `${frameName}__${o}__${n}.md`);
			writeFileSync(pf, buildPrompt(o, String(n), res));
			console.log(fwd(pf));
			const imgs = (o === "frame-first" ? [frameImg(), path.resolve(ROOT, anchor)] : [path.resolve(ROOT, anchor), frameImg()]).map(fwd);
			tasks.push({ frame: frameName, order: o, judge: n, result: res, prompt: `In ONE step (three Read calls in the same message) read: ${fwd(pf)}, ${imgs[0]}, ${imgs[1]}. Then follow the prompt (write the JSON it names with one Write call). Reply: done.` });
		}
	}
	// tasks-<frame>.json: the short prompts to hand to the judge agents (subagent_type "mockjudge", model sonnet), so nobody pastes a long prompt.
	writeFileSync(path.join(all, `tasks-${frameName}.json`), JSON.stringify(tasks, null, 1));
} else console.log(buildPrompt(order, judge, result));
