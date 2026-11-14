#!/usr/bin/env node
// pixelfont: builds the 5x7 "Arcade" pixel font used by the Fizz Float mockup (docs/ui/idea-robloxian-slingshot.html) as a TrueType file.
// One art pixel (AP) = 100 font units, em = 8 AP, a letter is 5 AP wide with 1 AP of space (advance 6 AP), caps are 7 AP tall.
// At font-size 24 px one AP is 3 px (phones); at 48 px it is 6 px (tablet). Every outline is a rectangle on the grid, so the text is crisp.
//   node scripts/pixelfont.mjs [out.ttf]     writes the file and prints the base64 on stdout when no path is given
import { writeFileSync } from "node:fs";

const G = {
A: ".###.|#...#|#...#|#####|#...#|#...#|#...#", B: "####.|#...#|#...#|####.|#...#|#...#|####.",
C: ".####|#....|#....|#....|#....|#....|.####", D: "####.|#...#|#...#|#...#|#...#|#...#|####.",
E: "#####|#....|#....|####.|#....|#....|#####", F: "#####|#....|#....|####.|#....|#....|#....",
G: ".####|#....|#....|#.###|#...#|#...#|.###.", H: "#...#|#...#|#...#|#####|#...#|#...#|#...#",
I: "#####|..#..|..#..|..#..|..#..|..#..|#####", J: "..###|...#.|...#.|...#.|...#.|#..#.|.##..",
K: "#...#|#..#.|#.#..|##...|#.#..|#..#.|#...#", L: "#....|#....|#....|#....|#....|#....|#####",
M: "#...#|##.##|#.#.#|#.#.#|#...#|#...#|#...#", N: "#...#|##..#|##..#|#.#.#|#..##|#..##|#...#",
O: ".###.|#...#|#...#|#...#|#...#|#...#|.###.", P: "####.|#...#|#...#|####.|#....|#....|#....",
Q: ".###.|#...#|#...#|#...#|#.#.#|#..#.|.##.#", R: "####.|#...#|#...#|####.|#.#..|#..#.|#...#",
S: ".####|#....|#....|.###.|....#|....#|####.", T: "#####|..#..|..#..|..#..|..#..|..#..|..#..",
U: "#...#|#...#|#...#|#...#|#...#|#...#|.###.", V: "#...#|#...#|#...#|#...#|#...#|.#.#.|..#..",
W: "#...#|#...#|#...#|#.#.#|#.#.#|##.##|#...#", X: "#...#|#...#|.#.#.|..#..|.#.#.|#...#|#...#",
Y: "#...#|#...#|.#.#.|..#..|..#..|..#..|..#..", Z: "#####|....#|...#.|..#..|.#...|#....|#####",
0: ".###.|#...#|#..##|#.#.#|##..#|#...#|.###.", 1: "..#..|.##..|..#..|..#..|..#..|..#..|.###.",
2: ".###.|#...#|....#|...#.|..#..|.#...|#####", 3: ".###.|#...#|....#|..##.|....#|#...#|.###.",
4: "...#.|..##.|.#.#.|#..#.|#####|...#.|...#.", 5: "#####|#....|####.|....#|....#|#...#|.###.",
6: ".###.|#....|#....|####.|#...#|#...#|.###.", 7: "#####|....#|...#.|..#..|.#...|.#...|.#...",
8: ".###.|#...#|#...#|.###.|#...#|#...#|.###.", 9: ".###.|#...#|#...#|.####|....#|....#|.###.",
"+": ".....|..#..|..#..|#####|..#..|..#..|.....", "!": "..#..|..#..|..#..|..#..|..#..|.....|..#..",
".": ".....|.....|.....|.....|.....|.....|..#..", ":": ".....|..#..|.....|.....|.....|..#..|.....",
"-": ".....|.....|.....|.###.|.....|.....|.....", "'": "..#..|..#..|.....|.....|.....|.....|.....",
"?": ".###.|#...#|....#|...#.|..#..|.....|..#..", "/": "....#|....#|...#.|..#..|.#...|#....|#....",
" ": ".....|.....|.....|.....|.....|.....|.....",
};
const AP = 100, ADV = 600, ASC = 700;
const names = Object.keys(G);
const u16 = (v) => { const b = Buffer.alloc(2); b.writeUInt16BE(v & 0xffff); return b; };
const i16 = (v) => { const b = Buffer.alloc(2); b.writeInt16BE(v); return b; };
const u32 = (v) => { const b = Buffer.alloc(4); b.writeUInt32BE(v >>> 0); return b; };
const pad4 = (b) => (b.length % 4 ? Buffer.concat([b, Buffer.alloc(4 - (b.length % 4))]) : b);
function rects(name) { // merge each row run into one rectangle, y up, baseline at the bottom row
	const rows = G[name].split("|"), out = [];
	rows.forEach((row, ri) => { let x = 0; while (x < 5) { if (row[x] !== "#") { x++; continue; } let e = x; while (e < 5 && row[e] === "#") e++; out.push([x * AP, (6 - ri) * AP, e * AP, (7 - ri) * AP]); x = e; } });
	return out;
}
const glyphs = [Buffer.alloc(0)]; // glyph 0 .notdef: empty
const gbox = [null];
names.forEach((n) => {
	const rs = rects(n);
	if (!rs.length) { glyphs.push(Buffer.alloc(0)); gbox.push(null); return; }
	const pts = []; const ends = [];
	rs.forEach((r) => { pts.push([r[0], r[1]], [r[0], r[3]], [r[2], r[3]], [r[2], r[1]]); ends.push(pts.length - 1); });
	const xs = pts.map((p) => p[0]), ys = pts.map((p) => p[1]);
	const box = [Math.min(...xs), Math.min(...ys), Math.max(...xs), Math.max(...ys)];
	const parts = [i16(ends.length), i16(box[0]), i16(box[1]), i16(box[2]), i16(box[3])];
	ends.forEach((e) => parts.push(u16(e)));
	parts.push(u16(0));
	pts.forEach(() => parts.push(Buffer.from([1])));
	let px = 0; pts.forEach((p) => { parts.push(i16(p[0] - px)); px = p[0]; });
	let py = 0; pts.forEach((p) => { parts.push(i16(p[1] - py)); py = p[1]; });
	glyphs.push(pad4(Buffer.concat(parts))); gbox.push(box);
});
const nG = glyphs.length;
// loca (long) and glyf
let off = 0; const loca = []; glyphs.forEach((g) => { loca.push(u32(off)); off += g.length; }); loca.push(u32(off));
const glyf = Buffer.concat(glyphs);
const hmtx = Buffer.concat(glyphs.map((g, i) => Buffer.concat([u16(ADV), i16(gbox[i] ? gbox[i][0] : 0)])));
// cmap: every char, plus lower case onto the capitals
const map = []; names.forEach((n, i) => { map.push([n.charCodeAt(0), i + 1]); if (/[A-Z]/.test(n)) map.push([n.toLowerCase().charCodeAt(0), i + 1]); });
map.sort((a, b) => a[0] - b[0]);
const segs = map.concat([[0xffff, 0]]);
const sc = segs.length;
const cm = [u16(4), u16(0), u16(0), u16(sc * 2)];
let sr = 1, es = 0; while (sr * 2 <= sc) { sr *= 2; es++; }
cm.push(u16(sr * 2), u16(es), u16(sc * 2 - sr * 2));
segs.forEach((s) => cm.push(u16(s[0]))); cm.push(u16(0));
segs.forEach((s) => cm.push(u16(s[0])));
segs.forEach((s, i) => cm.push(u16(i === sc - 1 ? 1 : s[1] - s[0])));
segs.forEach(() => cm.push(u16(0)));
const sub = Buffer.concat(cm); sub.writeUInt16BE(sub.length, 2);
const cmap = Buffer.concat([u16(0), u16(1), u16(3), u16(1), u32(12), sub]);
const head = Buffer.concat([u32(0x00010000), u32(0x00010000), u32(0), u32(0x5f0f3cf5), u16(0x000b), u16(800), Buffer.alloc(16), i16(0), i16(0), i16(500), i16(700), u16(0), u16(8), i16(2), i16(1), i16(0)]);
const hhea = Buffer.concat([u32(0x00010000), i16(ASC), i16(-100), i16(0), u16(ADV), i16(0), i16(100), i16(500), i16(1), i16(0), i16(0), Buffer.alloc(8), i16(0), u16(nG)]);
const maxp = Buffer.concat([u32(0x00010000), u16(nG), u16(200), u16(40), u16(0), u16(0), u16(2), u16(0), u16(0), u16(0), u16(0), u16(0), u16(0), u16(0), u16(0)]);
const os2 = Buffer.concat([u16(4), i16(ADV), u16(400), u16(5), u16(0), i16(0), i16(0), i16(0), i16(0), i16(0), i16(0), i16(0), i16(0), i16(50), i16(300), i16(0), Buffer.alloc(10), u32(1), u32(0), u32(0), u32(0), Buffer.from("PIXL"), u16(0x0040 | 0x0080), u16(32), u16(122), i16(ASC), i16(-100), i16(0), u16(ASC), u16(100), u32(1), u32(0), i16(ASC), i16(ASC), u16(0), u16(32), u16(0)]);
function nameTable() {
	const strs = [[1, "Arcade5x7"], [2, "Regular"], [4, "Arcade5x7"], [6, "Arcade5x7"]];
	const recs = [], data = []; let o = 0;
	strs.forEach(([id, s]) => { const b = Buffer.from(s, "utf16le").swap16(); recs.push(Buffer.concat([u16(3), u16(1), u16(0x409), u16(id), u16(b.length), u16(o)])); data.push(b); o += b.length; });
	return Buffer.concat([u16(0), u16(strs.length), u16(6 + 12 * strs.length), ...recs, ...data]);
}
const post = Buffer.concat([u32(0x00030000), u32(0), i16(-100), i16(50), u32(1), u32(0), u32(0), u32(0), u32(0)]);
const tables = { "OS/2": os2, cmap, glyf, head, hhea, hmtx, loca: Buffer.concat(loca), maxp, name: nameTable(), post };
const tags = Object.keys(tables).sort();
function sum(b) { const p = pad4(b); let s = 0; for (let i = 0; i < p.length; i += 4) s = (s + p.readUInt32BE(i)) >>> 0; return s; }
let offset = 12 + 16 * tags.length; const dir = [], body = [];
tags.forEach((t) => { const b = pad4(tables[t]); dir.push(Buffer.concat([Buffer.from(t), u32(sum(tables[t])), u32(offset), u32(tables[t].length)])); body.push(b); offset += b.length; });
let sr2 = 1, es2 = 0; while (sr2 * 2 <= tags.length) { sr2 *= 2; es2++; }
const hdr = Buffer.concat([u32(0x00010000), u16(tags.length), u16(sr2 * 16), u16(es2), u16(tags.length * 16 - sr2 * 16)]);
const font = Buffer.concat([hdr, ...dir, ...body]);
const adj = (0xb1b0afba - sum(font)) >>> 0;
const hOff = 12 + 16 * tags.length; let o2 = hOff; for (const t of tags) { if (t === "head") break; o2 += pad4(tables[t]).length; }
font.writeUInt32BE(adj, o2 + 8);
if (process.argv[2]) writeFileSync(process.argv[2], font); else process.stdout.write(font.toString("base64"));
