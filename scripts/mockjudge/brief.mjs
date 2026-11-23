#!/usr/bin/env node
// mockjudge brief: build the prompts for judge v2 (docs/product/judge-v2.md): one frame, one or more anchors, the judges and orders.
//
//   node scripts/mockjudge/brief.mjs --audit <out dir or audit.json> --frame <frame file name, no .png>
//        --anchor <image>[=H4,H5,H11] [--anchor <image2>[=lines] ...] [--rubric hangout|arcade] [--lines H5,H6]
//        [--note "text for every prompt"] [--note-file path] [--hints] [--facts-labels]
//        --write-all <dir> [--mode 6|3]          writes the prompts and tasks-<frame>.json, prints the real prompt count
//        | --order frame-first|anchor-first --judge 1 --result <path>      prints ONE prompt
//
// Anchors: repeat --anchor for several references in one run (for example the built reveal frame for H4 H5 H11 and Thin Ice or
// top-game-3 for the rest). `image=H4,H5` says which lines that anchor is for; an anchor with no `=lines` is for every line no other anchor
// claims. Each prompt shows the frame and all anchors (frame first or anchors first, by order), so one run answers every line.
// --note: a per-review note appended to every prompt (for example "report a defect only if the frame is worse than the v9 frame").
// --mode 6 (default): 3 judges x both orders = 6 prompts. --mode 3: judge 1 frame-first, judge 2 anchor-first, judge 3 alternating by frame.
// By default the judge sees only measured numbers (sizes, positions, text px), not which controls are icon-only or flat (--facts-labels,
// --hints add them): those are the judged lines, and giving them away would make the calibration circular.
//
// The prompt carries the measured numbers (from audit.json) as FACTS, the [J] lines of the rubric with their checklist questions
// (checklist.json) and the output format. Give it to a `mockjudge` subagent (model sonnet) with nothing else.

import { readFileSync, writeFileSync, mkdirSync, existsSync, statSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, "..", "..");
const argv = process.argv;

const arg = (name, dflt) => {
	const i = argv.indexOf(name);
	return i >= 0 && argv[i + 1] ? argv[i + 1] : dflt;
};
const argAll = (name) => argv.flatMap((v, i) => (v === name && argv[i + 1] ? [argv[i + 1]] : []));
const need = (name) => arg(name) || (console.error("brief: " + name + " is required"), process.exit(2));
const fwd = (x) => x.split(path.sep).join("/");

const auditArg = need("--audit");
const auditFile = existsSync(auditArg) && statSync(auditArg).isDirectory() ? path.join(auditArg, "audit.json") : auditArg;
const frameName = need("--frame");
const anchorArgs = argAll("--anchor");
if (!anchorArgs.length) (console.error("brief: --anchor is required (repeat it for several anchors)"), process.exit(2));
const order = arg("--order", "frame-first");
const judge = arg("--judge", "1");
const result = arg("--result", "result.json");
const rubricName = arg("--rubric", "hangout");
const mode = Number(arg("--mode", "6"));
if (![3, 6].includes(mode)) (console.error("brief: --mode is 6 or 3"), process.exit(2));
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
const wanted = arg("--lines") ? arg("--lines").split(",") : Object.keys(rubric.lines);

// Anchors: "path" or "path=H4,H5". Unclaimed lines go to the anchors with no list (or to the first anchor when all carry lists).
const anchors = anchorArgs.map((a) => {
	const eq = a.lastIndexOf("=");
	const hasLines = eq > 1 && /^[A-Z]\d+(,[A-Z]\d+)*$/.test(a.slice(eq + 1));
	const file = path.resolve(ROOT, hasLines ? a.slice(0, eq) : a);
	if (!existsSync(file)) (console.error("brief: anchor not found: " + file), process.exit(2));
	return { file: fwd(file), lines: hasLines ? a.slice(eq + 1).split(",") : null };
});
const claimed = new Set(anchors.flatMap((a) => a.lines || []));
const unclaimed = wanted.filter((id) => !claimed.has(id));
const open = anchors.filter((a) => !a.lines);
for (const a of anchors) if (!a.lines) a.lines = unclaimed;
if (!open.length && unclaimed.length) anchors[0].lines = [...anchors[0].lines, ...unclaimed];
for (const id of wanted) if (!anchors.some((a) => a.lines.includes(id))) console.error(`brief: warning: no anchor for line ${id}`);

let note = arg("--note", "");
if (arg("--note-file")) note = (note ? note + "\n" : "") + readFileSync(arg("--note-file"), "utf8").trim();

const F = [];
const status = Object.entries(frame.rules).map(([id, r]) => `${id} ${r.status}${r.findings.filter((f) => !f.unknown).length ? " (" + r.findings.filter((f) => !f.unknown).length + ")" : ""}`).join(", ");
F.push(`Audit by script (rules M1 overlap, M2 centring, M3 clipping, M4 text under 16 px, M5 taps under 44 px, M6 contrast, M7 gaps off the 4/8/12/16/24 scale, M8 screen share, M9 sibling sizes within 10 percent): ${status}. These lines are decided by the script, not by you.`);
F.push(`Frame size: ${frame.size[0]}x${frame.size[1]} px; one PNG pixel is one UI pixel. Smallest text: ${frame.facts.minTextPx} px.`);
const LABELS = argv.includes("--facts-labels"), HINTS = argv.includes("--hints");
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
	const refs = anchors.length > 1 ? anchors.map((a, i) => (a.lines.includes(id) ? i + 1 : 0)).filter(Boolean) : [];
	L.push(`${id} ${e.title}${refs.length ? ` [compare with REFERENCE ${refs.join(" and ")}]` : ""}. A 10 looks like: ${rubricText[id] || "(see the rubric)"}`);
	e.questions.forEach((q, i) => L.push(`   Q${i + 1}. ${HINTS ? q : q.replace(/ ?\(The hints[^)]*\)/, "")}`));
}

const frameImg = () => fwd(frame.png);
// The images a judge looks at, in order: the frame first or the anchors first.
function images(ord) {
	const fi = { label: "FRAME UNDER TEST", file: frameImg() };
	const ai = anchors.map((a, i) => ({ label: anchors.length > 1 ? `REFERENCE ${i + 1} (for lines ${a.lines.join(" ")})` : "REFERENCE", file: a.file }));
	return ord === "frame-first" ? [fi, ...ai] : [...ai, fi];
}

function buildPrompt(ord, judgeNo, resultPath) {
	const imgs = images(ord);
	const many = anchors.length > 1;
	return `You are judge ${judgeNo} in a UI review. You compare ONE frame of a game mockup (the FRAME UNDER TEST) with ${many ? "REFERENCE frames" : "a REFERENCE frame"} from ${many ? "top Roblox games and the approved design" : "a top Roblox game"}, line by line.

The PNG files below are read in one step together with this prompt (full resolution; read no other file, do not open the HTML). Look at them in this order:
${imgs.map((x, i) => `  ${i + 1}. ${x.label}: ${x.file}`).join("\n")}

FACTS about the frame under test, measured by a script from the browser's layout. They are exact. Never estimate a size, gap, contrast or alignment by eye and never contradict a fact; use these numbers.
${F.join("\n")}

For each LINE below, decide two things:
  verdict: how the frame under test compares with the reference${many ? " named for that line" : ""} on that line: "better", "equal", "slightly_worse" or "worse". The reference is a professional game or an approved design; "equal" means you could not tell which is better on that line.
  defect: true or false, from the line's questions: true only if you can point at a concrete defect in the frame under test. If true, "evidence" must quote the box in the frame's PNG pixels as x,y,w,h and say in under 20 words what is wrong there. If you cannot point at pixels, defect is false. Judge only what you see; do not give credit for intent. Check any position or alignment claim against the FACTS before writing it.
${note ? `\nREVIEW NOTE from the product owner (applies to every line): ${note}\n` : ""}
LINES:
${L.join("\n")}

OUTPUT: write this JSON to ${resultPath} with the Write tool, nothing else in the file, one key per line id above:
{"judge": ${judgeNo}, "order": "${ord}", "frame": "${frameName}", "lines": {"${wanted[0]}": {"verdict": "equal", "defect": false, "evidence": "x,y,w,h: what, or empty when no defect"}}}
Then reply with one word: done.`;
}

// The judgments to run: [judge number, order].
function plan() {
	if (mode === 6) return [1, 2, 3].flatMap((n) => ["frame-first", "anchor-first"].map((o) => [n, o]));
	let h = 0;
	for (const ch of frameName) h = (h * 31 + ch.charCodeAt(0)) >>> 0;
	return [[1, "frame-first"], [2, "anchor-first"], [3, h % 2 ? "frame-first" : "anchor-first"]];
}

const all = arg("--write-all");
if (all) {
	mkdirSync(path.join(all, "prompts"), { recursive: true });
	const tasks = [];
	for (const [n, o] of plan()) {
		const res = fwd(path.resolve(all, `${frameName}__${o}__${n}.json`));
		const pf = path.resolve(all, "prompts", `${frameName}__${o}__${n}.md`);
		writeFileSync(pf, buildPrompt(o, String(n), res));
		const reads = [fwd(pf), ...images(o).map((x) => x.file)];
		tasks.push({ frame: frameName, order: o, judge: n, wave: 0, result: res, prompt: `In ONE step (${reads.length} Read calls in the same message) read: ${reads.join(", ")}. Then follow the prompt (write the JSON it names with one Write call). Reply: done.` });
	}
	tasks.forEach((t, i) => (t.wave = Math.floor(i / 8) + 1)); // the concurrent-subagent limit is shared: launch a wave of at most 8 at a time
	writeFileSync(path.join(all, `tasks-${frameName}.json`), JSON.stringify(tasks, null, 1));
	console.log(`${tasks.length} prompts written for ${frameName} (mode ${mode}, ${anchors.length} anchor${anchors.length === 1 ? "" : "s"}${note ? ", with a review note" : ""}) in ${fwd(path.join(all, "prompts"))}; short agent prompts in tasks-${frameName}.json`);
} else console.log(buildPrompt(order, judge, result));
