#!/usr/bin/env node
// mockjudge aggregate: turn the judges' JSON files into the per-line result of judge v2 (docs/product/judge-v2.md, "Aggregation").
//
//   node scripts/mockjudge/aggregate.mjs <dir with judgment json files> [--frame NAME] [--json OUT.json]
//
// Files are named <frame>__<order>__<n>.json (order frame-first or anchor-first), as written by the judges briefed with brief.mjs. Per line:
//   score of one judgment = scoreMap[verdict], capped at 7 when that judge reported a defect (with a pixel box in its evidence);
//   line score = the median of all judgments; per-order medians are shown, and a gap of 2 or more between them flags order sensitivity;
//   defect CONFIRMED when a strict majority of the judgments on that line report one (4 of 6, 2 of 3: floor(n / 2) + 1);
//   the line passes (`passScore` or more) only when the median is that in BOTH orders and no defect is confirmed.
// Bad input fails loudly: an unreadable file, an unknown order or an unknown verdict is reported as INVALID and the exit code is 2 (the
// run must not be trusted); a defect claimed without a pixel box is dropped with a warning (the protocol says no pixels, no defect).

import { readFileSync, readdirSync, writeFileSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const check = JSON.parse(readFileSync(path.join(HERE, "checklist.json"), "utf8"));
const BOX = /\d+(\.\d+)?\s*,\s*\d+(\.\d+)?\s*,\s*\d+(\.\d+)?\s*,\s*\d+(\.\d+)?/;

// A defect is confirmed at a strict majority of the judgments present on that line: 4 of 6, 2 of 3 (the 3-judgment mode), 3 of 5.
export const defectThreshold = (n) => Math.floor(n / 2) + 1;

export function median(a) {
	const s = [...a].sort((x, y) => x - y);
	const n = s.length;
	return n ? (n % 2 ? s[(n - 1) / 2] : (s[n / 2 - 1] + s[n / 2]) / 2) : null;
}

// `problems` collects what was wrong with the input: kind "invalid" (an unknown order or verdict: a judgment or line is dropped, so the run
// must not be trusted) or "warn" (a defect claimed without a pixel box: not counted).
export function aggregate(judgments, problems = []) {
	const lines = {};
	for (const j of judgments) {
		const tag = `judge ${j.judge}/${j.order}/${j.frame}`;
		if (!["frame-first", "anchor-first"].includes(j.order)) {
			problems.push({ kind: "invalid", msg: `${tag}: unknown order "${j.order}" (frame-first or anchor-first): the whole judgment is dropped` });
			continue;
		}
		for (const [id, v] of Object.entries(j.lines || {})) {
			const base = check.scoreMap[v.verdict];
			if (base === undefined) {
				problems.push({ kind: "invalid", msg: `${tag} ${id}: unknown verdict "${v.verdict}" (${Object.keys(check.scoreMap).join(", ")}): the line is dropped` });
				continue;
			}
			const L = (lines[id] ||= { scores: [], byOrder: { "frame-first": [], "anchor-first": [] }, defects: 0, evidence: [] });
			let defect = !!v.defect;
			if (defect && !BOX.test(String(v.evidence || ""))) {
				problems.push({ kind: "warn", msg: `${tag} ${id}: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted` });
				defect = false;
			}
			const s = defect ? Math.min(base, check.defectCap) : base;
			L.scores.push(s);
			L.byOrder[j.order].push(s);
			if (defect) {
				L.defects++;
				L.evidence.push(`judge ${j.judge}/${j.order}: ${v.evidence}`);
			}
		}
	}
	const out = {};
	for (const [id, L] of Object.entries(lines)) {
		const med = median(L.scores), a = median(L.byOrder["frame-first"]), b = median(L.byOrder["anchor-first"]);
		const confirmed = L.defects >= defectThreshold(L.scores.length);
		out[id] = { n: L.scores.length, median: med, frameFirst: a, anchorFirst: b, orderSensitive: a !== null && b !== null && Math.abs(a - b) >= 2, defectVotes: L.defects, defectConfirmed: confirmed, pass: med >= check.passScore && a >= check.passScore && b >= check.passScore && !confirmed, evidence: L.evidence };
	}
	return out;
}

function main() {
	const dir = process.argv[2];
	if (!dir) (console.error("usage: node scripts/mockjudge/aggregate.mjs <dir> [--frame NAME] [--json OUT.json]"), process.exit(2));
	const fi = process.argv.indexOf("--frame");
	const frame = fi >= 0 ? process.argv[fi + 1] : null;
	const files = readdirSync(dir).filter((f) => f.endsWith(".json") && f.includes("__") && (!frame || f.startsWith(frame + "__")));
	const byFrame = {};
	let invalid = 0;
	for (const f of files) {
		let j;
		try {
			j = JSON.parse(readFileSync(path.join(dir, f), "utf8"));
		} catch (e) {
			console.error("aggregate: INVALID: " + f + " is not valid JSON: " + e.message);
			invalid++;
			continue;
		}
		(byFrame[j.frame || f.split("__")[0]] ||= []).push(j);
	}
	const result = {};
	for (const [name, js] of Object.entries(byFrame)) {
		const problems = [];
		result[name] = { judgments: js.length, lines: aggregate(js, problems), problems };
		for (const p of problems) {
			console.error(`aggregate: ${p.kind === "invalid" ? "INVALID" : "warning"}: ${p.msg}`);
			if (p.kind === "invalid") invalid++;
		}
	}
	const ji = process.argv.indexOf("--json");
	if (ji >= 0) writeFileSync(process.argv[ji + 1], JSON.stringify(result, null, 1));
	for (const [name, r] of Object.entries(result)) {
		console.log(`\n## ${name} (${r.judgments} judgments)\n`);
		console.log("| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence |", "\n| --- | --- | --- | --- | --- | --- | --- |");
		for (const [id, l] of Object.entries(r.lines)) console.log(`| ${id} | ${l.median} | ${l.frameFirst} | ${l.anchorFirst} | ${l.defectVotes}/${l.n} | ${l.defectConfirmed ? "DEFECT" : l.pass ? "pass" : "below anchor"}${l.orderSensitive ? " (order-sensitive)" : ""} | ${(l.evidence[0] || "").replace(/\|/g, "/").slice(0, 120)} |`);
	}
	if (invalid) {
		console.error(`aggregate: ${invalid} invalid input(s) above: do not trust this result; fix or rerun those judgments`);
		process.exitCode = 2;
	}
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) main();
