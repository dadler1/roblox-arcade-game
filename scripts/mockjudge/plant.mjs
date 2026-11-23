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
//   node scripts/mockjudge/plant.mjs [--out DIR] [--quick]       (default scripts/mockjudge/out/calibration)
//
// --quick is the check scripts/check.sh runs on every commit (R-0042): the good page and the all-defects page only (two audits, a few seconds). It
// exits 1 when the good page fails or any planted defect is not named, 2 when the audit cannot run (no Chrome or Node 22+), 0 otherwise.
//
// Writes <out>/planted/<name>.html, <out>/audits/<name>/ (PNG + audit.json + audit.md from run.mjs), <out>/calibration-script.json and
// <out>/calibration-script.md. Exit 0 when the script half of the calibration passes, 1 when a defect is missed or the good page fails.

import { spawnSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, writeFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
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
	{ name: "tap-just-under-44", frame: "good", css: "#q2-go{height:43.8px}", expect: { kind: "rule", rule: "M5", find: /q2-go.*43\.8/ }, note: "review probe: a button 43.8 px high must not pass as 44" },
	{ name: "fully-clipped", frame: "good", patch: [['<div class="body">', '<div id="clip-probe" style="position:absolute;left:150px;top:10px;width:120px;height:20px;overflow:hidden"><span style="position:absolute;top:60px;font-size:16px;color:#fff">hidden fully</span></div><div class="body">']], css: "", expect: { kind: "rule", rule: "M3", find: /hidden fully.*fully cut off/ }, note: "review probe: text wholly cut off by an overflow:hidden parent" },
	{ name: "low-opacity", frame: "good", css: "#q3-title{opacity:.15}", expect: { kind: "rule", rule: "M6", find: /Finish 1 aura battle.*contrast/ }, note: "review probe: the third row title at opacity .15 (white text, true contrast about 1.3:1)" },
	{ name: "own-text-vs-icon", frame: "good", patch: [['<div class="win">', '<div id="own-text" style="position:absolute;left:300px;top:3px;font-size:16px;line-height:18px;color:#fff">parent text<i data-icon style="position:absolute;left:0;top:0;width:14px;height:14px;background:#fff"></i></div><div class="win">']], css: "", expect: { kind: "rule", rule: "M1", find: /parent text.*overlaps icon/ }, note: "review probe: a parent's own words under a child icon" },
	{ name: "self-exempt-share", frame: "good-game", inAll: false, css: "#g-screen{width:600px;height:300px}", patch: [['id="g-screen" data-screen', 'id="g-screen" data-screen data-min-share="40"']], expect: { kind: "warn", attr: "data-min-share", rule: "M8", find: /data-min-share="40"/ }, note: "review probe: the page lowers its own screen-share limit to 40 and passes M8; the audit must WARN and list it" },
	{ name: "skip-hides-text", frame: "good", inAll: false, css: "#q1-title{color:#2a2142}", patch: [['<div class="title" id="q1-title">', '<div class="title" id="q1-title" data-skip>']], expect: { kind: "warn", attr: "data-skip", rule: "M6", find: /data-skip.*Play 2 different/ }, note: "review probe: a 20 px dim title hidden from the audit with data-skip; the audit must WARN and list it" },
	{ name: "svg-small-text", frame: "good", patch: [['<div class="win">', '<svg id="svg-small" style="position:absolute;left:450px;top:3px" width="110" height="20" viewBox="0 0 110 20"><text x="0" y="15" font-size="12" fill="#fff">svg tiny</text></svg><div class="win">']], css: "", expect: { kind: "rule", rule: "M4", find: /svg text "svg tiny" is 12/ }, note: "review probe: text drawn inside an svg at 12 px (a DOM-only audit never saw it)" },
	{ name: "svg-dim-text", frame: "good", patch: [['<div class="win">', '<svg id="svg-dim" style="position:absolute;left:570px;top:3px" width="110" height="20" viewBox="0 0 110 20"><text x="0" y="16" font-size="18" fill="#4a3f6b">svg dim</text></svg><div class="win">']], css: "", expect: { kind: "rule", rule: "M6", find: /svg text "svg dim" contrast/ }, note: "review probe: dim purple text inside an svg on the dark frame" },
	{ name: "input-dim-text", frame: "good", patch: [['<div class="tab" id="tab">Daily goals</div>', '<div class="tab" id="tab">Daily goals</div><input id="field-dim" aria-label="Name" value="Typed text" style="position:absolute;left:260px;top:8px;width:200px;height:44px;padding:0 8px;border:2px solid #4a3786;border-radius:8px;font:20px Arial;color:#4a3f6b;background:#1a0d33">']], css: "", expect: { kind: "rule", rule: "M6", find: /field text "Typed text" contrast/ }, note: "review probe: the typed value of a field in dim purple on a dark field" },
	{ name: "sibling-parity", frame: "good", patch: [['<button class="btn" id="q1-go" data-tap>', '<button class="btn" id="q1-alt" data-tap style="width:140px"><span>Alt</span></button><button class="btn" id="q1-go" data-tap>']], css: "", expect: { kind: "rule", rule: "M9", find: /q1-go.*sibling button#q1-alt.*width/ }, note: "review probe: a second button of the same family in the row is 140 px wide beside a 104 px one" },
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
	for (const d of defects) for (const [from, to] of d.patch || []) {
		if (!good.includes(from)) throw new Error(`plant: the patch for ${d.name} does not match the fixture: ${from}`);
		good = good.replace(from, to);
	}
	const css = defects.map((d) => `/* planted: ${d.name} (${d.note}) */\n${d.css}`).join("\n");
	return good.replace("</head>", `<style id="planted">\n${css}\n</style>\n</head>`);
}

function runAudit(page, outDir) {
	const r = spawnSync(process.execPath, [RUN, page, "--out", outDir], { encoding: "utf8", timeout: process.argv.includes("--quick") ? 60000 : 180000 });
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
	if (d.expect.kind === "warn") {
		// An evasion probe: the audit must still run to its normal result (no FAIL needed) but WARN and list the exemption.
		const w = f.warnings.filter((x) => d.expect.find.test(x));
		const listed = f.exemptions.some((x) => x.attr === d.expect.attr);
		return { caught: w.length > 0 && listed, named: w[0] || null, warnOnly: true, failedRules: rules, extraRules: rules.filter((r) => r !== d.expect.rule), exit: audit.exit, evaded: d.expect.rule ? f.rules[d.expect.rule].status !== "FAIL" : true };
	}
	const hit = f.hints.filter((h) => h.id === d.expect.id && d.expect.find.test(h.msg));
	return { caught: false, hinted: hit.length > 0, named: hit[0] ? hit[0].msg : null, failedRules: rules, extraRules: rules, exit: audit.exit, judged: d.judged };
}

const out = path.resolve(arg("--out", path.join(HERE, "out", "calibration")));
// Clear this script's own output, never the judge folder (the judges' prompts and answers live in <out>/judge and may belong to a run in progress).
for (const sub of ["planted", "audits"]) rmSync(path.join(out, sub), { recursive: true, force: true });
mkdirSync(path.join(out, "planted"), { recursive: true });
const good = readFileSync(GOOD, "utf8");
const results = [];
const QUICK = process.argv.includes("--quick");

// 1. the good page itself
const g = runAudit(GOOD, path.join(out, "audits", "good-page"));
const gFrames = g.json ? g.json.frames : [];
const goodFalseFail = g.exit !== 0 || gFrames.some((f) => failedRules(f).length || f.hints.length || f.warnings.length || f.exemptions.some((x) => x.attr !== "data-scroll"));
if (g.exit === 2 || !g.json) {
	console.error("plant: run.mjs could not audit the good page:\n" + g.stderr);
	process.exit(2);
}

// 2. one variant per defect
for (const d of QUICK ? [] : DEFECTS) {
	const page = path.join(out, "planted", d.name + ".html");
	writeFileSync(page, variantHtml(good, [d], d.frame === "good" ? d.name : null));
	const a = runAudit(page, path.join(out, "audits", d.name));
	results.push({ name: d.name, frame: d.frame, planted: d.note, ...check(d, a), exitCode: a.exit });
}

// 3. every defect at once
const allPage = path.join(out, "planted", "all-defects.html");
writeFileSync(allPage, variantHtml(good, DEFECTS.filter((d) => d.inAll !== false)));
const all = runAudit(allPage, path.join(out, "audits", "all-defects"));
if (all.exit === 2 || !all.json) {
	console.error("plant: run.mjs could not audit the all-defects page: " + all.stderr);
	process.exit(2);
}
const allNamed = DEFECTS.filter((d) => d.inAll !== false).map((d) => {
	const f = frameOf(all.json, d.frame);
	if (!f) return { name: d.name, named: false };
	if (d.expect.kind === "rule") return { name: d.name, named: f.rules[d.expect.rule].findings.some((x) => !x.unknown && d.expect.find.test(x.msg)) };
	return { name: d.name, named: f.hints.some((h) => h.id === d.expect.id && d.expect.find.test(h.msg)), hint: true };
});

if (QUICK) {
	const missed = DEFECTS.filter((d) => d.inAll !== false).map((d, i) => (allNamed[i].named ? null : d.name)).filter(Boolean);
	const quickOk = !goodFalseFail && all.exit === 1 && missed.length === 0;
	console.log(`judge v2 planted defects (quick): good page ${goodFalseFail ? "FALSE FAIL" : "ok"}, all-defects page exit ${all.exit} (1 expected), ${allNamed.length - missed.length} of ${allNamed.length} planted defects named${missed.length ? ", NOT REPORTED: " + missed.join(", ") : ""}: ${quickOk ? "PASS" : "FAIL"}`);
	process.exit(quickOk ? 0 : 1);
}

// 3b. behaviour probes for the tool bugs the judge-v2 operators found (each failed or misbehaved before the fix)
const behaviours = [];
{
	const fx = path.join(HERE, "fixtures", "adapter-with-data-frame.html");
	const list = spawnSync(process.execPath, [RUN, fx, "--list"], { encoding: "utf8", timeout: 120000 });
	behaviours.push({ name: "stateful adapter keeps its states when data-frame is present", ok: /4 frames \(adapter: board-games\)/.test(list.stdout || ""), detail: (list.stdout || "").trim().split(/\r?\n/).pop() });
	const a = runAudit(fx, path.join(out, "audits", "adapter-with-data-frame"));
	const ex = a.json ? a.json.exemptions : [];
	const hit = ex.filter((x) => x.attr === ".hit");
	behaviours.push({ name: "identical .hit exemptions are one row (6 elements in each of 4 frames)", ok: hit.length === 1 && hit[0].elements === 6 && hit[0].frames === 4, detail: JSON.stringify(hit.map((x) => ({ elements: x.elements, frames: x.frames }))) });
	behaviours.push({ name: "an ignored data-frame is reported as a WARN", ok: !!a.json && a.json.warnings.some((w) => /data-frame on 2 element\(s\) is ignored/.test(w.msg)), detail: a.json ? a.json.warnings.map((w) => w.msg.slice(0, 60)).join("; ") : "no audit" });
	// An out folder owned by another operator is refused (exit 2), nothing written.
	const own = path.join(out, "owned");
	mkdirSync(own, { recursive: true });
	writeFileSync(path.join(own, ".mockjudge.json"), JSON.stringify({ page: path.relative(process.cwd(), GOOD).split(path.sep).join("/"), owner: "operator-a" }));
	writeFileSync(path.join(own, "keep.txt"), "mine");
	const r = spawnSync(process.execPath, [RUN, GOOD, "--out", own, "--owner", "operator-b"], { encoding: "utf8", timeout: 60000 });
	behaviours.push({ name: "an out folder owned by another operator is refused, files kept", ok: r.status === 2 && /belongs to/.test(r.stderr || "") && readFileSync(path.join(own, "keep.txt"), "utf8") === "mine", detail: `exit ${r.status}; ${(r.stderr || "").trim().slice(0, 90)}` });
	// Signal cleanup: Ctrl-C or a kill must not leave Chrome or its temp profile behind. Node on Windows cannot send a catchable signal to a
	// child process, so run.mjs delivers the signal to its own handlers (MOCKJUDGE_TEST_SIGNAL) once Chrome is up. The temp folder is private to the probe.
	for (const sig of ["SIGINT", "SIGTERM"]) {
		const priv = mkdtempSync(path.join(tmpdir(), "mockjudge-signal-test-"));
		const sr = spawnSync(process.execPath, [RUN, GOOD, "--out", path.join(priv, "out"), "--no-png"], { encoding: "utf8", timeout: 60000, env: { ...process.env, MOCKJUDGE_TEST_SIGNAL: sig, TEMP: priv, TMP: priv, TMPDIR: priv } });
		const m = /chrome pid (\d+), profile (.+)/.exec(sr.stdout || "");
		let alive = true;
		if (m) {
			try { process.kill(Number(m[1]), 0); } catch (_) { alive = false; }
		}
		const profileGone = m ? !existsSync(m[2].trim()) : false;
		behaviours.push({ name: `${sig} stops Chrome and removes its temp profile (exit 130)`, ok: !!m && sr.status === 130 && !alive && profileGone, detail: m ? `exit ${sr.status}; chrome ${alive ? "STILL RUNNING" : "stopped"}; profile ${profileGone ? "removed" : "LEFT BEHIND"}` : `no test line from run.mjs (exit ${sr.status}): ${(sr.stderr || "").trim().slice(0, 80)}` });
		rmSync(priv, { recursive: true, force: true, maxRetries: 3, retryDelay: 200 });
	}
}

// 4. report
const measurable = results.filter((r) => !r.judged);
const caught = measurable.filter((r) => r.caught && r.exitCode === (r.warnOnly ? 0 : 1));
const clean = measurable.filter((r) => r.extraRules.length === 0);
const hinted = results.filter((r) => r.judged && r.hinted);
const lines = [];
lines.push("# Script half of the judge v2 calibration", "");
lines.push(`Good page: ${goodFalseFail ? "**FALSE FAIL**" : "passes (exit 0, no failed rule, no hint)"}. All-defects page: exit ${all.exit}, ${allNamed.filter((x) => x.named).length} of ${allNamed.length} planted defects named (the evasion probes are checked on their own pages).`, "");
lines.push("| Planted defect | Frame | Script | Failed rules | Names the element |", "| --- | --- | --- | --- | --- |");
for (const r of results) {
	const verdict = r.judged ? (r.hinted ? `hint ${DEFECTS.find((d) => d.name === r.name).expect.id} only: judged lines ${r.judged.join(", ")} decide` : "MISSED by the hint") : r.warnOnly ? (r.caught ? `WARNED and listed (exit ${r.exitCode}; ${r.evaded ? "the audit alone would have passed it" : "also failed"})` : "MISSED") : r.caught && r.exitCode === 1 ? "CAUGHT (exit 1)" : "MISSED";
	lines.push(`| ${r.name} | ${r.frame} | ${verdict} | ${r.failedRules.join(" ") || "none"}${r.extraRules.length && !r.judged ? " (extra: " + r.extraRules.join(" ") + ")" : ""} | ${r.named ? r.named.replace(/\|/g, "/") : "-"} |`);
}
lines.push("", `Measurable defects caught: ${caught.length} of ${measurable.length}; with no other rule failing: ${clean.length} of ${measurable.length}. Perceptual defects flagged by a hint: ${hinted.length} of ${results.filter((r) => r.judged).length} (the judged protocol must catch them).`);
const ok = behaviours.every((b) => b.ok) && !goodFalseFail && caught.length === measurable.length && hinted.length === results.filter((r) => r.judged).length && all.exit === 1 && allNamed.every((x) => x.named);
lines.push("", "Behaviour probes (tool bugs found by the operators of judge v2):", "", "| Probe | Result | Detail |", "| --- | --- | --- |");
for (const b of behaviours) lines.push(`| ${b.name} | ${b.ok ? "ok" : "FAILED"} | ${b.detail.replace(/\|/g, "/")} |`);
lines.push("", `Script half: ${ok ? "PASS" : "FAIL"}.`, "", `Frames for the judged half: ${path.join(out, "audits", "good-page", "good.png").replace(/\\/g, "/")} (the known-good frame, must not be failed), ${["flat-button", "no-label"].map((n) => path.join(out, "audits", n, n + ".png").replace(/\\/g, "/")).join(" and ")}. Brief the judges with: node scripts/mockjudge/brief.mjs --audit <audit dir> --frame <name> --anchor docs/ui/references/top-game-3.png --write-all <judge dir>.`);
writeFileSync(path.join(out, "calibration-script.md"), lines.join("\n") + "\n");
writeFileSync(path.join(out, "calibration-script.json"), JSON.stringify({ ok, behaviours, goodFalseFail, goodPage: { exit: g.exit }, allDefects: { exit: all.exit, named: allNamed }, results }, null, 1));
console.log(lines.join("\n"));
process.exit(ok ? 0 : 1);
