#!/usr/bin/env node
// mockjudge selftest: checks of the judge tooling that need no browser (run from tests/specs/judgerubric.spec.luau on every commit, a second or two).
// Each block is a probe for a tool bug found by the operators of judge v2, so a revert fails here:
//   aggregate  a defect is confirmed at a strict majority of the judgments present (2 of 3, 4 of 6), not a fixed 4;
//              unknown orders and verdicts are reported, a defect without a pixel box is not counted;
//   brief      several anchors in one run, a per-review note in every prompt, the real prompt count (3 or 6), waves of at most 8;
//   sample     frames that tie are not picked by file order: the binding layout 750x381 of every surface is always sampled;
//   run        an out folder owned by another operator or page is refused (exit 2) and its files are kept;
//              identical data-skip marks count once toward the limit of 5 different ones (countSkipMarks).
// The browser half (M1 to M8 and the probes for the rules) is `node scripts/mockjudge/plant.mjs`.
//
//   node scripts/mockjudge/selftest.mjs        exit 0 when every check passes, 1 otherwise

import { spawnSync } from "node:child_process";
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { aggregate, defectThreshold } from "./aggregate.mjs";
import { countSkipMarks, SKIP_LIMIT } from "./run.mjs";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.resolve(HERE, "..", "..");
const tmp = mkdtempSync(path.join(tmpdir(), "mockjudge-selftest-"));
let failed = 0, total = 0;
const check = (label, cond, detail = "") => {
	total++;
	if (!cond) {
		failed++;
		console.log(`FAIL ${label}${detail ? ": " + detail : ""}`);
	}
};
const node = (script, args) => spawnSync(process.execPath, [path.join(HERE, script), ...args], { encoding: "utf8", cwd: ROOT, timeout: 60000 });

try {
	// aggregate ------------------------------------------------------------------------------------------------------------------------
	check("defect threshold: 2 of 3, 4 of 6, 3 of 5, 1 of 1", defectThreshold(3) === 2 && defectThreshold(6) === 4 && defectThreshold(5) === 3 && defectThreshold(1) === 1);
	const J = (judge, order, defect, extra = {}) => ({ judge, order, frame: "f", lines: { H5: { verdict: "equal", defect, evidence: defect ? "10,20,30,40: flat" : "" }, ...extra } });
	const three = (defects) => aggregate(defects.map((d, i) => J(i + 1, i % 2 ? "anchor-first" : "frame-first", d)));
	check("3 judgments, 3 defect votes: confirmed", three([true, true, true]).H5.defectConfirmed === true);
	check("3 judgments, 2 defect votes: confirmed (strict majority)", three([true, true, false]).H5.defectConfirmed === true);
	check("3 judgments, 1 defect vote: not confirmed", three([true, false, false]).H5.defectConfirmed === false);
	const six = (n) => aggregate(Array.from({ length: 6 }, (_, i) => J(i + 1, i % 2 ? "anchor-first" : "frame-first", i < n)));
	check("6 judgments: 3 votes not confirmed, 4 votes confirmed", six(3).H5.defectConfirmed === false && six(4).H5.defectConfirmed === true);
	const problems = [];
	const bad = aggregate([J(1, "first", false), J(2, "frame-first", false, { H6: { verdict: "Equal", defect: false, evidence: "" } }), J(3, "anchor-first", true)], problems);
	check("an unknown order and an unknown verdict are reported as invalid", problems.filter((p) => p.kind === "invalid").length === 2, JSON.stringify(problems));
	const nobox = [], nb = aggregate([{ judge: 1, order: "frame-first", frame: "f", lines: { H5: { verdict: "equal", defect: true, evidence: "looks flat" } } }], nobox);
	check("a defect claimed without a pixel box is not counted", nb.H5.defectVotes === 0 && nobox.some((p) => p.kind === "warn") && bad.H5.defectVotes === 1);

	// a synthetic audit for brief and sample -----------------------------------------------------------------------------------------
	const rules = Object.fromEntries(["M1", "M2", "M3", "M4", "M5", "M6", "M7", "M8", "M9"].map((id) => [id, { status: "PASS", findings: [], unknown: 0 }]));
	const mkFrame = (file, w, h) => ({ file: file + ".png", png: path.join(tmp, file + ".png").split(path.sep).join("/"), size: [w, h], rules, hints: [], facts: { minTextPx: 16, controls: [{ label: "x", x: 1, y: 2, w: 44, h: 44 }], texts: [{ text: "Hi", px: 16, rect: "[0,0 10x10]" }] } });
	const frames = [];
	for (const s of ["alpha", "beta", "gamma"]) for (const [w, h] of [[1375, 1032], [401, 778], [750, 381]]) frames.push(mkFrame(`${s}-${w}x${h}`, w, h));
	const auditDir = path.join(tmp, "audit");
	mkdirSync(auditDir, { recursive: true });
	writeFileSync(path.join(auditDir, "audit.json"), JSON.stringify({ frames }));

	// brief: two anchors, a note, 3-judgment mode ------------------------------------------------------------------------------------
	const a1 = "scripts/mockjudge/anchors/wheel-reveal-750x381.jpg", a2 = "docs/ui/references/top-game-3.png";
	const out3 = path.join(tmp, "judge3");
	const b3 = node("brief.mjs", ["--audit", auditDir, "--frame", "alpha-750x381", "--anchor", `${a1}=H4,H5,H11`, "--anchor", a2, "--note", "Report a defect only if worse than the v9 frame.", "--mode", "3", "--write-all", out3]);
	check("brief mode 3 prints the real prompt count", /^3 prompts written/.test(b3.stdout || ""), (b3.stdout || b3.stderr || "").slice(0, 120));
	const tasks3 = JSON.parse(readFileSync(path.join(out3, "tasks-alpha-750x381.json"), "utf8"));
	check("brief mode 3 writes 3 tasks, judge 1 frame-first and judge 2 anchor-first", tasks3.length === 3 && tasks3[0].order === "frame-first" && tasks3[1].order === "anchor-first");
	const p1 = readFileSync(path.join(out3, "prompts", "alpha-750x381__frame-first__1.md"), "utf8");
	check("the prompt shows both anchors and names which lines each is for", /REFERENCE 1 \(for lines H4 H5 H11\)/.test(p1) && /REFERENCE 2 \(for lines H6 /.test(p1));
	check("the prompt carries the review note", p1.includes("REVIEW NOTE") && p1.includes("worse than the v9 frame"));
	check("the task prompt reads the prompt file, the frame and both anchors in one step", /\(4 Read calls/.test(tasks3[0].prompt));
	const out6 = path.join(tmp, "judge6");
	const b6 = node("brief.mjs", ["--audit", auditDir, "--frame", "alpha-750x381", "--anchor", a2, "--write-all", out6]);
	const tasks6 = JSON.parse(readFileSync(path.join(out6, "tasks-alpha-750x381.json"), "utf8"));
	check("brief mode 6 prints 6 prompts, in a single wave of at most 8", /^6 prompts written/.test(b6.stdout || "") && tasks6.length === 6 && tasks6.every((t) => t.wave === 1));

	// sample: all frames tie at zero findings ----------------------------------------------------------------------------------------
	const sm = node("sample.mjs", [auditDir, "--max", "8", "--json", path.join(tmp, "sample.json")]);
	const sample = JSON.parse(readFileSync(path.join(tmp, "sample.json"), "utf8"));
	const names = sample.sampled.map((s) => s.frame);
	check("every surface's 750x381 frame is sampled when all frames tie", ["alpha", "beta", "gamma"].every((s) => names.includes(`${s}-750x381`)), sm.stdout || sm.stderr);
	check("tied frames are not picked by file order (the first frames of the file, 1375x1032, are not all sampled)", !["alpha-1375x1032", "beta-1375x1032", "gamma-1375x1032"].every((n) => names.includes(n)));
	const again = node("sample.mjs", [auditDir, "--max", "8", "--json", path.join(tmp, "sample2.json")]);
	check("the sample is deterministic", readFileSync(path.join(tmp, "sample2.json"), "utf8") === readFileSync(path.join(tmp, "sample.json"), "utf8") && again.status === 0);

	// run: identical data-skip marks (same element description and text) count ONCE, different ones count each --------------------------
	const skip = (element, text) => ({ attr: "data-skip", element, text, value: "" });
	const same6 = Array.from({ length: 6 }, () => skip("div.note", "debug"));
	check("six identical data-skip marks count once and do not pass the limit", countSkipMarks(same6) === 1 && countSkipMarks(same6) <= SKIP_LIMIT);
	const diff6 = Array.from({ length: 6 }, (_, i) => skip("div.note", "debug " + i));
	check("six different data-skip marks count six and pass the limit of " + SKIP_LIMIT, countSkipMarks(diff6) === 6 && countSkipMarks(diff6) > SKIP_LIMIT);
	check("another element with the same text is a different mark; marks of other kinds are not counted", countSkipMarks([skip("div.a", "x"), skip("span.a", "x"), { attr: "data-layer", element: "div.b", text: "y", value: "" }]) === 2);

	// run: an out folder owned by someone else is refused ---------------------------------------------------------------------------
	const own = path.join(tmp, "owned");
	mkdirSync(own, { recursive: true });
	writeFileSync(path.join(own, ".mockjudge.json"), JSON.stringify({ page: "scripts/mockjudge/fixtures/good.html", owner: "operator-a" }));
	writeFileSync(path.join(own, "keep.txt"), "mine");
	const r = node("run.mjs", ["scripts/mockjudge/fixtures/good.html", "--out", own, "--owner", "operator-b"]);
	check("run.mjs refuses another operator's out folder (exit 2) and keeps its files", r.status === 2 && /belongs to/.test(r.stderr || "") && readFileSync(path.join(own, "keep.txt"), "utf8") === "mine", `exit ${r.status} ${(r.stderr || "").slice(0, 100)}`);
	const r2 = node("run.mjs", ["scripts/mockjudge/fixtures/adapter-with-data-frame.html", "--out", own, "--owner", "operator-a"]);
	check("run.mjs refuses a folder that belongs to another page", r2.status === 2 && /belongs to/.test(r2.stderr || ""), `exit ${r2.status}`);
} finally {
	rmSync(tmp, { recursive: true, force: true });
}
console.log(failed ? `selftest: ${failed} of ${total} checks FAILED` : `selftest: ${total} checks passed`);
process.exit(failed ? 1 : 0);
