#!/usr/bin/env node
// mockjudge sample: choose which frames of a mockup the judges look at (docs/product/judge-v2.md, "Sampling rule").
// The audit covers every frame; judging every frame costs too much, so the judges see the worst case of each surface plus the frames the
// script could not settle.
//
//   node scripts/mockjudge/sample.mjs <audit.json or its dir> [--max 8] [--json OUT.json]
//
// Order of picks (each frame once, stopping at --max, default 8; what was cut is listed):
//   1. every frame whose audit has an UNKNOWN (text over art: only eyes can settle it): always kept, whatever --max says;
//   1b. the binding layout (750x381) of every surface: always kept too, so no surface is judged only on a tablet frame;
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
const CLASS_ORDER = { "phone-landscape": 0, "phone-portrait": 1, tablet: 2 };
// Worst frame of a list: most findings first; a tie is broken by device class (landscape, portrait, tablet) then by name, never by file order.
const worst = (list, skip = () => false) =>
	[...list].filter((i) => !skip(i)).sort((a, b) => score(b.f) - score(a.f) || CLASS_ORDER[a.cls] - CLASS_ORDER[b.cls] || (a.name < b.name ? -1 : 1))[0];
const isBinding = (i) => i.f.size[0] === 750 && i.f.size[1] === 381;

const surfaces = [...new Set(items.map((i) => i.surface))].sort();
// 1. every UNKNOWN frame, always.
for (const it of items.filter((i) => hasUnknown(i.f))) add(it, "UNKNOWN from the script");
// 2. the binding layout (750x381, the phone landscape the UI is built for) of EVERY surface, always: when a surface has no 750x381 frame, its
//    smallest phone-landscape frame stands in. Several states of one surface: the worst of them, ties to the first state seen.
for (const s of surfaces) {
	const own = items.filter((i) => i.surface === s);
	let pool = own.filter(isBinding);
	if (!pool.length) pool = own.filter((i) => i.cls === "phone-landscape").sort((a, b) => a.f.size[0] * a.f.size[1] - b.f.size[0] * b.f.size[1]).slice(0, 1);
	if (pool.length) add(worst(pool), `binding layout of ${s}`);
}
const firstState = new Map();
for (const it of items) {
	const k = it.surface + "|" + it.device;
	if (!firstState.has(k)) firstState.set(k, it.state);
}
const unk = picked.filter((p) => why.get(p.name) === "UNKNOWN from the script" || why.get(p.name).startsWith("binding layout"));
// 3. the worst of the rest, spread over the surfaces: a surface with findings gets its worst other frame (surfaces with the most findings first);
//    surfaces at zero findings get nothing extra here, so a clean mockup is not sampled by file order.
const extra = [];
for (const s of surfaces) {
	const w = worst(items.filter((i) => i.surface === s), (i) => why.has(i.name));
	if (w && score(w.f) >= 1) extra.push(w);
}
extra.sort((a, b) => score(b.f) - score(a.f) || (a.surface < b.surface ? -1 : 1));
for (const w of extra) add(w, `worst other frame of ${w.surface}`);
// 4. a device class (phone portrait, tablet) nobody covers yet: rotate through the surfaces so the picks differ between classes.
["phone-portrait", "tablet"].forEach((cls, ci) => {
	const inCls = items.filter((i) => i.cls === cls);
	if (!inCls.length || picked.some((p) => p.cls === cls)) return;
	const bySurface = [...new Set(inCls.map((i) => i.surface))].sort();
	const withFindings = worst(inCls);
	if (score(withFindings.f) >= 1) add(withFindings, `device class ${cls}`);
	else add(worst(inCls.filter((i) => i.surface === bySurface[(ci + 1) % bySurface.length])), `device class ${cls}`);
});
// 5. the worst frame of each changed state (a state other than the first one seen for that surface and device).
const changed = items.filter((i) => i.state !== firstState.get(i.surface + "|" + i.device));
for (const st of [...new Set(changed.map((i) => i.state))].sort()) add(worst(changed.filter((i) => i.state === st)), `changed state ${st}`);

// UNKNOWN and binding frames are always kept; the other picks fill what is left of --max (at least 2).
const rest = picked.filter((p) => !unk.includes(p));
const room = Math.max(2, max - unk.length);
const keep = [...unk, ...rest.slice(0, room)], cut = rest.slice(room);
const out = { audit: file.replace(/\\/g, "/"), frames: items.length, sampled: keep.map((i) => ({ frame: i.name, size: i.f.size.join("x"), class: i.cls, reason: why.get(i.name), findings: score(i.f) })), cut: cut.map((i) => ({ frame: i.name, reason: why.get(i.name) })) };
if (opt("--json")) writeFileSync(opt("--json"), JSON.stringify(out, null, 1));
console.log(`${keep.length} of ${items.length} frames to judge (max ${max}):`);
for (const s of out.sampled) console.log(`  ${s.frame}  ${s.size}  ${s.reason}  (${Math.floor(s.findings)} findings)`);
if (cut.length) console.log(`cut by --max (judge them too if budget allows): ${cut.map((c) => c.name + " (" + why.get(c.name) + ")").join("; ")}`);
