#!/usr/bin/env node
// mockjudge sample: choose which frames of a mockup the judges look at (docs/product/judge-v2.md, "Sampling rule").
// The audit covers every frame; judging every frame costs too much, so the judges see the worst case of each surface plus the frames the
// script could not settle.
//
//   node scripts/mockjudge/sample.mjs <audit.json or its dir> [--max 8] [--json OUT.json]
//
// Order of picks (each frame once, stopping at --max, default 8; what was cut is listed):
//   1. every frame whose audit has an UNKNOWN (text over art: only eyes can settle it): always kept, whatever --max says;
//   2. for each surface, its worst frame by the audit numbers (FAIL findings, then UNKNOWN count);
//   3. a frame for each device class (phone landscape, phone portrait, tablet) not yet covered, the worst of that class;
//   4. for each changed state (a state other than the first one seen for that surface and device), the worst such frame of that state.
// A surface is the frame name without its device size and state; a device class comes from the frame's size.

import { readFileSync, existsSync, statSync, writeFileSync } from "node:fs";
import path from "node:path";

const args = process.argv.slice(2);
const src = args.find((a) => !a.startsWith("--") && args[args.indexOf(a) - 1] !== "--max" && args[args.indexOf(a) - 1] !== "--json");
if (!src) (console.error("usage: node scripts/mockjudge/sample.mjs <audit.json or dir> [--max 8] [--json OUT.json]"), process.exit(2));
const opt = (n, d) => (args.includes(n) ? args[args.indexOf(n) + 1] : d);
const max = Number(opt("--max", 8));
const file = existsSync(src) && statSync(src).isDirectory() ? path.join(src, "audit.json") : src;
const audit = JSON.parse(readFileSync(file, "utf8"));

const DEVICE_WORDS = /-?(phone|tablet)-(landscape|portrait)/;
function parse(f) {
	const name = f.file.replace(/\.png$/, "");
	const size = name.match(/-?(\d+)x(\d+)/);
	const w = f.size[0], h = f.size[1];
	const cls = w >= 1000 || h >= 1000 ? "tablet" : h > w ? "phone-portrait" : "phone-landscape";
	let surface = name, state = "";
	if (size) {
		surface = name.slice(0, size.index);
		state = name.slice(size.index + size[0].length).replace(DEVICE_WORDS, "").replace(/^-+/, "");
	}
	return { f, name, surface: surface.replace(/-+$/, "") || name, cls, state, device: size ? size[1] + "x" + size[2] : w + "x" + h };
}
const score = (f) => Object.values(f.rules).reduce((n, r) => n + r.findings.filter((x) => !x.unknown).length + 0.01 * (r.unknown || 0), 0);
const hasUnknown = (f) => Object.values(f.rules).some((r) => r.unknown > 0);

const items = audit.frames.map(parse);
const picked = [];
const why = new Map();
const add = (it, reason) => {
	if (!why.has(it.name)) {
		why.set(it.name, reason);
		picked.push(it);
	}
};
const worst = (list) => [...list].sort((a, b) => score(b.f) - score(a.f) || b.f.size[0] * b.f.size[1] - a.f.size[0] * a.f.size[1])[0];

for (const it of items.filter((i) => hasUnknown(i.f))) add(it, "UNKNOWN from the script");
const surfaces = [...new Set(items.map((i) => i.surface))];
for (const s of surfaces) add(worst(items.filter((i) => i.surface === s)), `worst frame of ${s}`);
for (const cls of ["phone-landscape", "phone-portrait", "tablet"]) {
	const inCls = items.filter((i) => i.cls === cls);
	if (inCls.length && !picked.some((p) => p.cls === cls)) add(worst(inCls), `device class ${cls}`);
}
const firstState = new Map();
for (const it of items) {
	const k = it.surface + "|" + it.device;
	if (!firstState.has(k)) firstState.set(k, it.state);
}
const changed = items.filter((i) => i.state !== firstState.get(i.surface + "|" + i.device));
for (const st of [...new Set(changed.map((i) => i.state))]) add(worst(changed.filter((i) => i.state === st)), `changed state ${st}`);

// Every UNKNOWN frame is always kept; the other picks fill what is left of --max (at least 2).
const unk = picked.filter((p) => why.get(p.name) === "UNKNOWN from the script"), rest = picked.filter((p) => !unk.includes(p));
const room = Math.max(2, max - unk.length);
const keep = [...unk, ...rest.slice(0, room)], cut = rest.slice(room);
const out = { audit: file.replace(/\\/g, "/"), frames: items.length, sampled: keep.map((i) => ({ frame: i.name, size: i.f.size.join("x"), class: i.cls, reason: why.get(i.name), findings: score(i.f) })), cut: cut.map((i) => ({ frame: i.name, reason: why.get(i.name) })) };
if (opt("--json")) writeFileSync(opt("--json"), JSON.stringify(out, null, 1));
console.log(`${keep.length} of ${items.length} frames to judge (max ${max}):`);
for (const s of out.sampled) console.log(`  ${s.frame}  ${s.size}  ${s.reason}  (${Math.floor(s.findings)} findings)`);
if (cut.length) console.log(`cut by --max (judge them too if budget allows): ${cut.map((c) => c.name + " (" + why.get(c.name) + ")").join("; ")}`);
