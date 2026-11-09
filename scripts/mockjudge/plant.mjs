#!/usr/bin/env node
// mockjudge plant: the calibration half of judge v2 (R-0042, docs/product/judge-v2.md, "Calibration").
// Takes the known-good page scripts/mockjudge/fixtures/good.html, writes one variant per planted defect (each variant differs from the
// good page by one CSS rule) plus an all-defects page, runs run.mjs on every one and checks:
//   - the good page passes the audit (exit 0, no hints): no false fail;
//   - every measurable defect (overlap, 6 px off-centre icon, 12 px text, 36 px tap target, low contrast, a 10 px gap, a small screen)
//     makes exactly its own rule FAIL and names the element;
//   - the two perceptual defects (a flat button, a button with no label) are not measured: the audit leaves them to the hints X2 / X1 and to
//     the judged protocol, so the script marks them "judged" and writes the frames the judges must look at;
//   - the all-defects page fails and names every planted defect.
//
//   node scripts/mockjudge/plant.mjs [--out DIR]       (default scripts/mockjudge/out/calibration)
//
// Writes <out>/planted/<name>.html, <out>/audits/<name>/ (PNG + audit.json + audit.md from run.mjs), <out>/calibration-script.json and
// <out>/calibration-script.md. Exit 0 when the script half of the calibration passes, 1 when a defect is missed or the good page fails.

import { spawnSync } from "node:child_process";
import { mkdirSync, readFileSync, writeFileSync, rmSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const RUN = path.join(HERE, "run.mjs");
const GOOD = path.join(HERE, "fixtures", "good.html");

// name: the defect; frame: where it is planted; css: the one change; expect: the audit result that proves it was caught.
//   kind "rule": FAIL of that rule on that frame with a finding matching `find`; kind "hint": that hint matching `find` (not a failure);
//   `judged` lists the rubric lines a model must judge, because no script rule measures it.
export const DEFECTS = [
	{ name: "overlap", frame: "good", css: "#q1-count{transform:translateX(-70px)}", expect: { kind: "rule", rule: "M1", find: /1 of 2/ }, note: "the ticket count slides 70 px left onto the progress text" },
	{ name: "offcentre-icon-6px", frame: "good", css: "#q1-icon svg{transform:translateX(6px)}", expect: { kind: "rule", rule: "M2", find: /q1-icon/ }, note: "the quest icon sits 6 px right of its tile's centre" },
	{ name: "small-text-12px", frame: "good", css: "#q1-note{font-size:12px}", expect: { kind: "rule", rule: "M4", find: /1 of 2.*12/ }, note: "the progress note is 12 px" },
	{ name: "tap-36px", frame: "good", css: "#q3-go{height:36px}", expect: { kind: "rule", rule: "M5", find: /q3-go.*36/ }, note: "the third Go button is 104x36" },
	{ name: "flat-button", frame: "good", css: "#q2-go{background:#7a4fd0!important;box-shadow:none!important;border:0!important}#q2-go:before{content:none!important}", expect: { kind: "hint", id: "X2", find: /q2-go/ }, judged: ["H5", "A3"], note: "the second Go button has no bevel, lip, shine or outline" },
	{ name: "no-label", frame: "good", css: "#q1-go span{display:none}", expect: { kind: "hint", id: "X1", find: /q1-go/ }, judged: ["H6"], note: "the first Go button shows only an arrow, no word" },
	{ name: "low-contrast", frame: "good", css: "#q2-note{color:#4a3f6b}", expect: { kind: "rule", rule: "M6", find: /0 of 30/ }, note: "extra: the second note is dim purple on purple" },
	{ name: "gap-10px", frame: "good", css: "#q1-row{gap:10px}", expect: { kind: "rule", rule: "M7", find: /q1-row/ }, note: "extra: the first row's gap is 10 px, off the scale" },
	{ name: "screen-share-63", frame: "good-game", css: "#g-screen{width:600px;height:300px}", expect: { kind: "rule", rule: "M8", find: /screen/ }, note: "extra: the lit screen shrinks to 63 percent of the view" },
];
// The all-defects page needs each defect on its own element: these are already distinct (q1-count, q1-icon, q1-note, q3-go, q2-go, q1-go,
// q2-note, q1-row, g-screen), except that q1-go and q1-row and q1-note are shared by two defects each in different properties, which is fine.

function arg(name, dflt) {
	const i = process.argv.indexOf(name);
	return i >= 0 && process.argv[i + 1] ? process.argv[i + 1] : dflt;
}

// A single-defect variant renames the window frame after its defect (flat-button.png), so the judges' file names never collide.
function variantHtml(good, defects, frameName) {
	if (frameName) good = good.replace('data-frame="good"', `data-frame="${frameName}"`);
	const css = defects.map((d) => `/* planted: ${d.name} (${d.note}) */\n${d.css}`).join("\n");
	return good.replace("</head>", `<style id="planted">\n${css}\n</style>\n</head>`);
}

function runAudit(page, outDir) {
	const r = spawnSync(process.execPath, [RUN, page, "--out", outDir], { encoding: "utf8", timeout: 180000 });
	let json = null;
	try {
		json = JSON.parse(readFileSync(path.join(outDir, "audit.json"), "utf8"));
	} catch (_) {}
	return { exit: r.status, json, stderr: (r.stderr || "").trim() };
}

const frameOf = (json, name) => json && json.frames.find((f) => f.file === name + ".png");
const targetFrame = (d) => (d.frame === "good" ? d.name : d.frame);
const failedRules = (f) => Object.keys(f.rules).filter((id) => f.rules[id].status === "FAIL");

function check(d, audit) {
	const f = frameOf(audit.json, targetFrame(d));
	if (!f) return { caught: false, why: "frame not audited" };
	const rules = failedRules(f);
	if (d.expect.kind === "rule") {
		const hit = f.rules[d.expect.rule].findings.filter((x) => !x.unknown && d.expect.find.test(x.msg));
		const others = rules.filter((r) => r !== d.expect.rule);
		return { caught: hit.length > 0, named: hit[0] ? hit[0].msg : null, failedRules: rules, extraRules: others, exit: audit.exit };
	}
	const hit = f.hints.filter((h) => h.id === d.expect.id && d.expect.find.test(h.msg));
	return { caught: false, hinted: hit.length > 0, named: hit[0] ? hit[0].msg : null, failedRules: rules, extraRules: rules, exit: audit.exit, judged: d.judged };
}

const out = path.resolve(arg("--out", path.join(HERE, "out", "calibration")));
rmSync(out, { recursive: true, force: true });
mkdirSync(path.join(out, "planted"), { recursive: true });
const good = readFileSync(GOOD, "utf8");
const results = [];

// 1. the good page itself
const g = runAudit(GOOD, path.join(out, "audits", "good-page"));
const gFrames = g.json ? g.json.frames : [];
const goodFalseFail = g.exit !== 0 || gFrames.some((f) => failedRules(f).length || f.hints.length);
if (g.exit === 2 || !g.json) {
	console.error("plant: run.mjs could not audit the good page:\n" + g.stderr);
	process.exit(2);
}

// 2. one variant per defect
for (const d of DEFECTS) {
	const page = path.join(out, "planted", d.name + ".html");
	writeFileSync(page, variantHtml(good, [d], d.frame === "good" ? d.name : null));
	const a = runAudit(page, path.join(out, "audits", d.name));
	results.push({ name: d.name, frame: d.frame, planted: d.note, ...check(d, a), exitCode: a.exit });
}

// 3. every defect at once
const allPage = path.join(out, "planted", "all-defects.html");
writeFileSync(allPage, variantHtml(good, DEFECTS));
const all = runAudit(allPage, path.join(out, "audits", "all-defects"));
const allNamed = DEFECTS.map((d) => {
	const f = frameOf(all.json, d.frame);
	if (!f) return { name: d.name, named: false };
	if (d.expect.kind === "rule") return { name: d.name, named: f.rules[d.expect.rule].findings.some((x) => !x.unknown && d.expect.find.test(x.msg)) };
	return { name: d.name, named: f.hints.some((h) => h.id === d.expect.id && d.expect.find.test(h.msg)), hint: true };
});

// 4. report
const measurable = results.filter((r) => !r.judged);
const caught = measurable.filter((r) => r.caught && r.exitCode === 1);
const clean = measurable.filter((r) => r.extraRules.length === 0);
const hinted = results.filter((r) => r.judged && r.hinted);
const lines = [];
lines.push("# Script half of the judge v2 calibration", "");
lines.push(`Good page: ${goodFalseFail ? "**FALSE FAIL**" : "passes (exit 0, no failed rule, no hint)"}. All-defects page: exit ${all.exit}, ${allNamed.filter((x) => x.named).length} of ${DEFECTS.length} planted defects named.`, "");
lines.push("| Planted defect | Frame | Script | Failed rules | Names the element |", "| --- | --- | --- | --- | --- |");
for (const r of results) {
	const verdict = r.judged ? (r.hinted ? `hint ${DEFECTS.find((d) => d.name === r.name).expect.id} only: judged lines ${r.judged.join(", ")} decide` : "MISSED by the hint") : r.caught && r.exitCode === 1 ? "CAUGHT (exit 1)" : "MISSED";
	lines.push(`| ${r.name} | ${r.frame} | ${verdict} | ${r.failedRules.join(" ") || "none"}${r.extraRules.length && !r.judged ? " (extra: " + r.extraRules.join(" ") + ")" : ""} | ${r.named ? r.named.replace(/\|/g, "/") : "-"} |`);
}
lines.push("", `Measurable defects caught: ${caught.length} of ${measurable.length}; with no other rule failing: ${clean.length} of ${measurable.length}. Perceptual defects flagged by a hint: ${hinted.length} of ${results.filter((r) => r.judged).length} (the judged protocol must catch them).`);
const ok = !goodFalseFail && caught.length === measurable.length && hinted.length === results.filter((r) => r.judged).length && all.exit === 1 && allNamed.every((x) => x.named);
lines.push("", `Script half: ${ok ? "PASS" : "FAIL"}.`, "", `Frames for the judged half: ${path.join(out, "audits", "good-page", "good.png").replace(/\\/g, "/")} (the known-good frame, must not be failed), ${["flat-button", "no-label"].map((n) => path.join(out, "audits", n, n + ".png").replace(/\\/g, "/")).join(" and ")}. Brief the judges with: node scripts/mockjudge/brief.mjs --audit <audit dir> --frame <name> --anchor docs/ui/references/top-game-3.png --write-all <judge dir>.`);
writeFileSync(path.join(out, "calibration-script.md"), lines.join("\n") + "\n");
writeFileSync(path.join(out, "calibration-script.json"), JSON.stringify({ ok, goodFalseFail, goodPage: { exit: g.exit }, allDefects: { exit: all.exit, named: allNamed }, results }, null, 1));
console.log(lines.join("\n"));
process.exit(ok ? 0 : 1);
