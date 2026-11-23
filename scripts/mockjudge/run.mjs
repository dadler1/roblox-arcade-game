#!/usr/bin/env node
// mockjudge run: export every frame of an HTML mockup as a 1:1 PNG and audit it (rules M1 to M9) from the browser's own layout numbers.
// Judge v2 (R-0042, docs/product/judge-v2.md): measured rubric lines are decided HERE, by script; a model only judges what is left.
//
//   node scripts/mockjudge/run.mjs <mockup.html> [--out DIR] [--only TEXT] [--frames CSS] [--gap-scale 4,8,12,16,24]
//                                  [--viewport 1600x1000] [--chrome PATH] [--no-png] [--list] [--fail-unknown]
//
// Needs Node 24 (global WebSocket, no npm packages) and Chrome (default C:/Program Files/Google/Chrome/Application/chrome.exe, or
// CHROME_PATH / --chrome). Drives headless Chrome over the DevTools protocol at device pixel ratio 1. Exit 0 = no FAIL (UNKNOWN is not a
// pass but does not fail unless --fail-unknown), 1 = at least one FAIL, 2 = could not run (Chrome missing, bad page, bad arguments).
// Writes <out>/<frame>.png, <out>/audit.json and <out>/audit.md (default out: scripts/mockjudge/out/<mockup name>/).
//
// Which frames: see README.md. In short: elements with data-frame="name" are frames; the four R-0034..R-0041 mockups written before that
// convention are supported by adapters (window-family, art-and-content, board-games, followups); --frames CSS picks frames by selector;
// otherwise the whole page is one frame.
// Marks the page may carry: data-layer (a declared overlay, exempt from M1), data-skip (ignore this subtree), data-scroll (clipping is
// by design), data-tap (a tap target), data-center (check this box's content is centred; ="x" or "y" for one axis), data-screen and
// data-field (M8), data-min-share / data-min-fill (a declared lower limit), data-hit (an enlarged tap area), data-size (a declared size difference for M9),
// aria-label (a label).

import { spawn, execFileSync } from "node:child_process";
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { createHash } from "node:crypto";
import { tmpdir } from "node:os";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
const DEFAULT_CHROME = "C:/Program Files/Google/Chrome/Application/chrome.exe";

// The rule table. The rubric tags ([M] "M1" ...) and tests/specs/judgerubric.spec.luau read these ids from this file as text.
export const RULES = {
	M1: "overlap: boxes of text, icons and controls that intersect and are not nested or a declared layer",
	M2: "off-centre: content of a control (or a data-center box) more than 1 px from its container's centre",
	M3: "clipped or outside: content beyond the frame, a clipping parent, its own plate, or text cut off",
	M4: "text under 16 px (real on-screen px)",
	M5: "tap target under 44 px on either axis",
	M6: "contrast under 4.5:1 (UNKNOWN over an image or sprite)",
	M7: "gap between siblings off the scale (0, 4, 8, 12, 16, 24)",
	M8: "screen share of the view and field share of the shorter side under 85 percent (data-screen, data-field)",
	M9: "sibling parity: controls (and chips, pills, doors) that share a row or a column differ by more than 10 percent in size (data-size declares a difference)",
};

// M4 and M6 also read text that is not a DOM text node: svg <text>, and the value, placeholder or selected option of an input, a textarea
// and a select. (A field's rect is its whole box; M1 to M3 do not see these texts.)
// How many different data-skip elements a page uses: identical marks (same element description and text) count ONCE, however many there are.
export function countSkipMarks(exemptions) {
	return new Set(exemptions.filter((x) => x.attr === "data-skip").map((x) => x.element + "|" + x.text)).size;
}
export const SKIP_LIMIT = 5;

// ------------------------------------------------------------------------------------------------------------------------------
// The audit that runs inside the page. It is serialised with toString(), so it must not use anything from this file.
// ------------------------------------------------------------------------------------------------------------------------------
function pageAudit(frame, cfg) {
	const SCALE = cfg.gapScale;
	const css = document.createElement("style");
	css.textContent = "*{pointer-events:auto!important}";
	document.head.appendChild(css);
	const fr = frame.getBoundingClientRect();
	const k = frame.offsetWidth ? fr.width / frame.offsetWidth : 1;
	const rules = {};
	for (const id of ["M1", "M2", "M3", "M4", "M5", "M6", "M7", "M8", "M9"]) rules[id] = { status: "PASS", findings: [], checked: 0, unknown: 0 };
	const hints = [];
	const bad = (id, msg, extra) => {
		rules[id].findings.push(Object.assign({ msg }, extra || {}));
	};
	const rnd = (n) => Math.round(n * 10) / 10;
	const R = (e) => {
		const r = e.getBoundingClientRect();
		return { l: (r.left - fr.left) / k, t: (r.top - fr.top) / k, r: (r.right - fr.left) / k, b: (r.bottom - fr.top) / k, w: r.width / k, h: r.height / k };
	};
	const desc = (e) => {
		let s = e.tagName.toLowerCase();
		if (e.id) s += "#" + e.id;
		else if (e.className && typeof e.className === "string") s += "." + e.className.trim().split(/\s+/).slice(0, 2).join(".");
		return s;
	};
	const label = (e) => ((e.getAttribute("aria-label") || e.textContent || e.getAttribute("title") || "").replace(/\s+/g, " ").trim().slice(0, 28));
	const where = (r) => `[${rnd(r.l)},${rnd(r.t)} ${rnd(r.w)}x${rnd(r.h)}]`;
	const visible = (e) => {
		try {
			if (!e.checkVisibility({ checkOpacity: true, checkVisibilityCSS: true })) return false;
		} catch (_) {}
		const r = e.getBoundingClientRect();
		return r.width > 0 && r.height > 0;
	};
	const inSvg = (e) => e.closest("svg") && e.closest("svg") !== e;
	// Everything below the frame that is visible, not skipped, not inside an svg.
	const all = [...frame.querySelectorAll("*")].filter((e) => !["SCRIPT", "STYLE", "NOSCRIPT", "BR"].includes(e.tagName) && !e.closest("[data-skip]") && !inSvg(e) && visible(e));
	const matrixScale = (n) => {
		const t = getComputedStyle(n).transform;
		if (!t || t === "none") return 1;
		const m = t.match(/matrix(3d)?\(([^)]+)\)/);
		if (!m) return 1;
		const v = m[2].split(",").map(parseFloat);
		return m[1] ? Math.hypot(v[0], v[1]) : Math.hypot(v[0], v[1]);
	};
	// Real on-screen font size relative to the frame: font-size times every zoom and transform scale between the text and the frame.
	const fontPx = (e) => {
		let z = 1;
		for (let n = e; n && n !== frame; n = n.parentElement) {
			const cs = getComputedStyle(n);
			const zm = parseFloat(cs.zoom);
			if (zm && zm !== 1) z *= zm;
			z *= matrixScale(n);
		}
		return parseFloat(getComputedStyle(e).fontSize) * z;
	};
	// Content boxes -----------------------------------------------------------------------------------------------------------
	const ICON = "svg,img,canvas,video,[data-icon],.icon,.ic,.gl";
	const CTL = "[data-tap],button,a[href],[role=button],input,select,textarea,.tap,.btn,.key,.pad,.x";
	// One box per text node (not one per element): "Go [icon] now" gives two boxes, so the icon between them is not inside a merged box.
	const textRects = (e) => {
		const out = [];
		for (const n of e.childNodes) {
			if (n.nodeType !== 3 || !n.textContent.trim()) continue;
			const rg = document.createRange();
			rg.selectNodeContents(n);
			const rs = [...rg.getClientRects()].filter((r) => r.width > 0 && r.height > 0);
			if (!rs.length) continue;
			const l = Math.min(...rs.map((r) => r.left)), t = Math.min(...rs.map((r) => r.top)), r2 = Math.max(...rs.map((r) => r.right)), b = Math.max(...rs.map((r) => r.bottom));
			out.push({ text: n.textContent.replace(/\s+/g, " ").trim().slice(0, 28), rect: { l: (l - fr.left) / k, t: (t - fr.top) / k, r: (r2 - fr.left) / k, b: (b - fr.top) / k, w: (r2 - l) / k, h: (b - t) / k } });
		}
		return out;
	};
	// The part of a box that can be seen: its rect cut by every clipping ancestor (overflow hidden, clip, scroll, auto). null = fully hidden.
	const clipRect = (e, r) => {
		const c = { l: r.l, t: r.t, r: r.r, b: r.b };
		for (let n = e.parentElement; n && n !== frame; n = n.parentElement) {
			const cs = getComputedStyle(n);
			if (cs.overflowX === "visible" && cs.overflowY === "visible") continue;
			const q = R(n);
			c.l = Math.max(c.l, q.l); c.t = Math.max(c.t, q.t); c.r = Math.min(c.r, q.r); c.b = Math.min(c.b, q.b);
		}
		return c.r > c.l && c.b > c.t ? c : null;
	};
	const boxes = [];
	for (const e of all) {
		for (const t of textRects(e)) boxes.push({ kind: "text", el: e, rect: t.rect, text: t.text, name: `text "${t.text}"` });
		if (e.matches(ICON) && !e.matches(CTL)) boxes.push({ kind: "icon", el: e, rect: R(e), name: `icon ${desc(e)}` });
		if (e.matches(CTL)) boxes.push({ kind: "ctl", el: e, rect: R(e), name: `control ${desc(e)} "${label(e)}"` });
	}
	for (const b of boxes) b.v = clipRect(b.el, b.rect);
	// Text that is not a DOM text node: svg <text>, and the value, placeholder or chosen option of a field. Only M4 and M6 read these.
	const extraText = [];
	for (const e of frame.querySelectorAll("svg text")) {
		const s = (e.textContent || "").replace(/\s+/g, " ").trim();
		if (!s || e.closest("[data-skip]") || !visible(e)) continue;
		extraText.push({ kind: "text", svg: true, el: e, rect: R(e), text: s.slice(0, 28), name: `svg text "${s.slice(0, 28)}"` });
	}
	for (const e of frame.querySelectorAll("input,textarea,select")) {
		if (e.closest("[data-skip]") || !visible(e) || ["checkbox", "radio", "range", "color", "file", "hidden", "button", "submit", "reset", "image"].includes(e.type)) continue;
		let s = e.tagName === "SELECT" ? (e.selectedOptions[0] ? e.selectedOptions[0].textContent : "") : e.value;
		let placeholder = false;
		if (!String(s).trim() && e.placeholder) { s = e.placeholder; placeholder = true; }
		s = String(s).replace(/\s+/g, " ").trim();
		if (s) extraText.push({ kind: "text", field: true, placeholder, el: e, rect: R(e), text: s.slice(0, 28), name: `field text "${s.slice(0, 28)}"` });
	}
	for (const b of extraText) b.v = clipRect(b.el, b.rect);
	// An svg's on-screen scale (user units to frame px): font sizes and stroke widths inside it are in user units.
	const svgScale = (e) => { const m = e.getScreenCTM && e.getScreenCTM(); return m ? Math.hypot(m.a, m.b) / k : 1; };
	const layered = (e) => !!e.closest("[data-layer]");
	// A text box is its font's content area; shrink it a tenth top and bottom so two tight lines do not count as touching.
	const ov = (b) => (b.v ? (b.kind === "text" ? { l: b.v.l, r: b.v.r, t: b.v.t + (b.v.b - b.v.t) * 0.1, b: b.v.b - (b.v.b - b.v.t) * 0.1 } : b.v) : null);
	// M1 overlap ----------------------------------------------------------------------------------------------------------------
	for (let i = 0; i < boxes.length; i++) {
		for (let j = i + 1; j < boxes.length; j++) {
			const a = boxes[i], b = boxes[j];
			// Nested boxes are not overlaps, except an element's own text against something inside it (a parent's words under a child icon).
			if (a.el === b.el) continue;
			if (a.el.contains(b.el) && a.kind !== "text") continue;
			if (b.el.contains(a.el) && b.kind !== "text") continue;
			if (layered(a.el) || layered(b.el)) continue;
			const ra = ov(a), rb = ov(b);
			if (!ra || !rb) continue;
			rules.M1.checked++;
			const ow = Math.min(ra.r, rb.r) - Math.max(ra.l, rb.l);
			const oh = Math.min(ra.b, rb.b) - Math.max(ra.t, rb.t);
			if (ow > 1 && oh > 1) bad("M1", `${a.name} ${where(a.rect)} overlaps ${b.name} ${where(b.rect)} by ${rnd(ow)}x${rnd(oh)}`, { a: where(a.rect), b: where(b.rect) });
		}
	}
	// M3 clipped or outside -----------------------------------------------------------------------------------------------------
	const frameR = { l: 0, t: 0, r: fr.width / k, b: fr.height / k };
	const boxedAncestor = (e) => {
		for (let n = e.parentElement; n && n !== frame; n = n.parentElement) {
			const cs = getComputedStyle(n);
			const solid = cs.backgroundColor && !/rgba\(\s*\d+,\s*\d+,\s*\d+,\s*0\s*\)|transparent/.test(cs.backgroundColor);
			const edge = parseFloat(cs.borderTopWidth) > 0 && cs.borderTopStyle !== "none";
			if (solid || edge || cs.backgroundImage !== "none") return n;
		}
		return null;
	};
	// The first clipping ancestor that is not a scroller and that the box lies wholly outside of (null when there is none).
	const hardCutter = (e, r) => {
		for (let n = e.parentElement; n && n !== frame; n = n.parentElement) {
			const cs = getComputedStyle(n);
			if (cs.overflowX === "visible" && cs.overflowY === "visible") continue;
			if (n.hasAttribute("data-scroll") || ["auto", "scroll"].includes(cs.overflowX) || ["auto", "scroll"].includes(cs.overflowY)) continue;
			const c = R(n);
			if (r.r <= c.l || r.l >= c.r || r.b <= c.t || r.t >= c.b) return n;
		}
		return null;
	};
	for (const b of boxes) {
		if (b.kind === "ctl" && !b.el.matches(".x,[data-tap],button")) continue;
		rules.M3.checked++;
		const r = b.rect;
		if (!b.v) {
			// Wholly hidden: fine inside a scroller (scrolled out of sight by design), a FAIL when a fixed overflow:hidden parent cuts it all.
			const hard = hardCutter(b.el, r);
			if (hard && !layered(b.el)) bad("M3", `${b.name} ${where(r)} is fully cut off by ${desc(hard)} ${where(R(hard))}`);
			continue;
		}
		if (!layered(b.el) && (b.v.l < frameR.l - 1 || b.v.t < frameR.t - 1 || b.v.r > frameR.r + 1 || b.v.b > frameR.b + 1)) bad("M3", `${b.name} ${where(r)} reaches outside the frame ${rnd(frameR.r)}x${rnd(frameR.b)}`);
		for (let n = b.el.parentElement; n && n !== frame; n = n.parentElement) {
			const cs = getComputedStyle(n);
			if (cs.overflowX === "visible" && cs.overflowY === "visible") continue;
			if (n.hasAttribute("data-scroll") || cs.overflowX === "auto" || cs.overflowX === "scroll" || cs.overflowY === "auto" || cs.overflowY === "scroll") continue;
			const c = R(n);
			const over = Math.max(c.l - r.l, c.t - r.t, r.r - c.r, r.b - c.b);
			if (over > 1 && r.w > 0) {
				bad("M3", `${b.name} ${where(r)} is cut by ${desc(n)} ${where(c)} (${rnd(over)} px)`);
				break;
			}
		}
		if (b.kind === "text") {
			const e = b.el, cs = getComputedStyle(e);
			const clips = cs.overflowX !== "visible" || cs.overflowY !== "visible" || cs.textOverflow === "ellipsis";
			if (clips && e.clientWidth > 0 && (e.scrollWidth > e.clientWidth + 1 || e.scrollHeight > e.clientHeight + 1) && !e.hasAttribute("data-scroll")) bad("M3", `${b.name} is cut off (${e.scrollWidth}x${e.scrollHeight} in ${e.clientWidth}x${e.clientHeight})`);
			const p = boxedAncestor(e);
			if (p && !layered(e)) {
				// Compare the visible part (b.v), not the raw rect: a half-scrolled chip in a data-scroll row is cut by design, not spilling.
				const c = R(p), vv = b.v;
				const over = Math.max(c.l - vv.l, c.t - vv.t, vv.r - c.r, vv.b - c.b);
				if (over > 1) bad("M3", `${b.name} ${where(vv)} spills out of ${desc(p)} ${where(c)} by ${rnd(over)} px`);
			}
		}
	}
	// M4 text size ----------------------------------------------------------------------------------------------------------------
	let minPx = 999;
	const textFacts = [];
	for (const b of [...boxes, ...extraText]) {
		if (b.kind !== "text") continue;
		rules.M4.checked++;
		const px = b.svg ? parseFloat(getComputedStyle(b.el).fontSize) * svgScale(b.el) : fontPx(b.el);
		minPx = Math.min(minPx, px);
		textFacts.push({ text: b.text, px: rnd(px), rect: where(b.rect) });
		if (px < 15.95) bad("M4", `${b.name} is ${rnd(px)} px (16 px needed) ${where(b.rect)}`);
	}
	// M5 tap targets ---------------------------------------------------------------------------------------------------------------
	// Enlarged tap areas (often hidden debug overlays): measure them even when display:none, then put them back.
	const hits = [...frame.querySelectorAll(".hit,[data-hit]")].map((e) => {
		const was = e.style.getPropertyValue("display"), pr = e.style.getPropertyPriority("display");
		if (getComputedStyle(e).display === "none") e.style.setProperty("display", "block", "important");
		const r = R(e);
		if (was) e.style.setProperty("display", was, pr); else e.style.removeProperty("display");
		return r;
	}).filter((r) => r.w > 0 && r.h > 0);
	const ctls = boxes.filter((b) => b.kind === "ctl");
	const ctlFacts = [];
	for (const c of ctls) {
		rules.M5.checked++;
		let r = c.rect;
		const cx = (r.l + r.r) / 2, cy = (r.t + r.b) / 2;
		for (const h of hits) if (cx > h.l && cx < h.r && cy > h.t && cy < h.b && h.w * h.h > r.w * r.h) r = h;
		const inner = boxes.filter((b) => b.kind !== "ctl" && c.el.contains(b.el));
		const fonts = inner.filter((b) => b.kind === "text").map((b) => fontPx(b.el));
		ctlFacts.push({ label: label(c.el) || "(no label)", x: rnd(c.rect.l), y: rnd(c.rect.t), w: rnd(r.w), h: rnd(r.h), icon: inner.some((b) => b.kind === "icon"), text: inner.some((b) => b.kind === "text"), fontPx: fonts.length ? rnd(Math.min(...fonts)) : null });
		if (r.w < 43.99 || r.h < 43.99) bad("M5", `${c.name} is ${rnd(r.w)}x${rnd(r.h)} (44x44 needed) ${where(c.rect)}`);
	}
	// M2 off-centre ---------------------------------------------------------------------------------------------------------------
	const centred = [...new Set([...ctls.map((c) => c.el), ...all.filter((e) => e.hasAttribute("data-center"))])];
	for (const c of centred) {
		// The control's content: its own bare text (b.el === c) and everything inside it that no inner control owns.
		const mine = boxes.filter((b) => b.kind !== "ctl" && c.contains(b.el) && (b.el === c || !c.matches(CTL) || (b.el.parentElement && b.el.parentElement.closest(CTL)) === c));
		if (!mine.length) continue;
		const cs = getComputedStyle(c), dc = c.getAttribute("data-center");
		const wantX = dc === "" || dc === "x" || dc === "xy" || (dc === null && (["center", "space-around", "space-evenly"].includes(cs.justifyContent) || cs.textAlign === "center"));
		const wantY = dc === "" || dc === "y" || dc === "xy" || (dc === null && cs.alignItems === "center");
		const u = { l: Math.min(...mine.map((b) => b.rect.l)), r: Math.max(...mine.map((b) => b.rect.r)), t: Math.min(...mine.map((b) => b.rect.t)), b: Math.max(...mine.map((b) => b.rect.b)) };
		const cr = R(c);
		rules.M2.checked++;
		const dx = (u.l + u.r) / 2 - (cr.l + cr.r) / 2, dy = (u.t + u.b) / 2 - (cr.t + cr.b) / 2;
		if (wantX && Math.abs(dx) > 1.01) bad("M2", `content of ${desc(c)} "${label(c)}" ${where(cr)} is ${rnd(dx)} px off centre horizontally`);
		if (wantY && Math.abs(dy) > 1.01) bad("M2", `content of ${desc(c)} "${label(c)}" ${where(cr)} is ${rnd(dy)} px off centre vertically`);
	}
	// M6 contrast --------------------------------------------------------------------------------------------------------------------
	const num = (s) => s.match(/-?\d*\.?\d+(?:e-?\d+)?/g).map(parseFloat);
	const parseCol = (s) => {
		if (!s) return null;
		let m = s.match(/^rgba?\(([^)]+)\)$/);
		if (m) { const p = num(m[1]); return { c: [p[0], p[1], p[2]], a: p.length > 3 ? p[3] : 1 }; }
		m = s.match(/^color\(srgb ([^)]+)\)$/);
		if (m) { const p = num(m[1]); return { c: [p[0] * 255, p[1] * 255, p[2] * 255], a: p.length > 3 ? p[3] : 1 }; }
		return null;
	};
	const over = (fg, bg) => [0, 1, 2].map((i) => fg.c[i] * fg.a + bg[i] * (1 - fg.a));
	const lum = (c) => { const a = c.map((v) => { v /= 255; return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }); return 0.2126 * a[0] + 0.7152 * a[1] + 0.0722 * a[2]; };
	const ratio = (a, b) => { const x = lum(a), y = lum(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); };
	const prune = (alts) => {
		const seen = new Map();
		for (const a of alts) seen.set(a.map((v) => Math.round(v)).join(","), a);
		let out = [...seen.values()];
		if (out.length > 24) { out.sort((p, q) => lum(p) - lum(q)); out = out.filter((_, i) => i % Math.ceil(out.length / 24) === 0 || i === out.length - 1); }
		return out;
	};
	// The opacity an element is drawn with: its own times every ancestor's.
	const opac = (e) => {
		let o = 1;
		for (let n = e; n && n.nodeType === 1; n = n.parentElement) o *= parseFloat(getComputedStyle(n).opacity);
		return o;
	};
	// root: for svg text, the outermost svg. The glyph itself may not be hit at the sample point, so the layers are the svg, everything under it
	// and the svg shapes drawn before the text (each shape's fill is its colour; a gradient, a pattern or an <image> fill is UNKNOWN).
	const backdrop = (el, x, y, root) => {
		const stack = document.elementsFromPoint(x, y);
		const i = stack.indexOf(root || el);
		if (i < 0) return { skip: true };
		let alts = [[255, 255, 255]];
		let layers = stack.slice(i).reverse();
		if (root) layers = layers.concat(stack.slice(0, i).filter((L) => L !== el && !L.contains(el) && !L.matches("text,tspan") && el.compareDocumentPosition(L) & Node.DOCUMENT_POSITION_PRECEDING).reverse());
		for (const L of layers) {
			if (root && L !== root && L instanceof SVGElement) {
				const sc = getComputedStyle(L);
				if (L.tagName === "image") return { unknown: "an image under the text: " + desc(L) };
				if (/url\(/.test(sc.fill)) return { unknown: "a gradient or pattern fill under the text: " + desc(L) };
				const f = parseCol(sc.fill);
				if (!f && sc.fill && sc.fill !== "none") return { unknown: "a colour this audit cannot read (" + sc.fill.slice(0, 30) + ") under the text: " + desc(L) };
				if (f && f.a > 0) alts = alts.map((a) => over({ c: f.c, a: f.a * (parseFloat(sc.fillOpacity) || 1) * opac(L) }, a));
				continue;
			}
			const cs = getComputedStyle(L);
			if (["IMG", "CANVAS", "VIDEO", "svg", "SVG", "PICTURE"].includes(L.tagName) && L !== el && L !== root) return { unknown: "an image or drawing under the text: " + desc(L) };
			const bi = cs.backgroundImage;
			const bcRaw = cs.backgroundColor;
			const bc = parseCol(bcRaw);
			const lo = opac(L); // a layer (or any ancestor of it) with opacity under 1 shows less of its colour
			if (!bc && bcRaw && !/^(transparent|rgba\(\s*0,\s*0,\s*0,\s*0\s*\))$/.test(bcRaw)) return { unknown: "a colour this audit cannot read (" + bcRaw.slice(0, 30) + ") under the text: " + desc(L) };
			if (bc && bc.a > 0) alts = alts.map((a) => over({ c: bc.c, a: bc.a * lo }, a));
			if (bi && bi !== "none") {
				if (/url\(/.test(bi)) return { unknown: "a background image under the text: " + desc(L) };
				if (/(oklch|oklab|lab|lch|hsl|hwb)\(/.test(bi)) return { unknown: "a gradient in a colour space this audit cannot read under the text: " + desc(L) };
				const stops = (bi.match(/rgba?\([^)]*\)|color\([^)]*\)/g) || []).map(parseCol).filter(Boolean);
				if (stops.length) {
					const next = [];
					for (const a of alts) for (const s of stops) next.push(over({ c: s.c, a: s.a * lo }, a));
					alts = prune(next);
				}
			}
		}
		return { alts };
	};
	const svgRootOf = (e) => { let s = e.closest("svg"); while (s && s.parentElement && s.parentElement.closest("svg")) s = s.parentElement.closest("svg"); return s; };
	for (const b of [...boxes, ...extraText]) {
		if (b.kind !== "text") continue;
		if (!b.v) continue; // scrolled out of sight: nothing to read
		const cs = getComputedStyle(b.el);
		// The text colour: `color` for DOM text, `fill` for svg text, the ::placeholder colour for a field that shows its placeholder.
		const colour = b.svg ? cs.fill : b.placeholder ? getComputedStyle(b.el, "::placeholder").color : cs.color;
		const fg0 = parseCol(colour);
		if (!fg0 && colour && !/^(transparent|none)$/.test(colour)) {
			rules.M6.checked++;
			rules.M6.unknown++;
			rules.M6.findings.push({ msg: `UNKNOWN ${b.name}: a text colour this audit cannot read (${colour.slice(0, 30)})`, unknown: true });
			continue;
		}
		if (!fg0 || fg0.a === 0) continue;
		const fg = { c: fg0.c, a: fg0.a * (b.svg ? parseFloat(cs.fillOpacity) || 1 : 1) * opac(b.el) }; // faint text (opacity under 1) is read at its real strength
		rules.M6.checked++;
		const strokeW = b.svg ? (parseFloat(cs.strokeWidth) || 0) * svgScale(b.el) : parseFloat(cs.webkitTextStrokeWidth) || 0;
		const strokeCol = strokeW >= 2 ? parseCol(b.svg ? cs.stroke : cs.webkitTextStrokeColor) : null;
		const tr = { l: b.rect.l * k + fr.left, t: b.rect.t * k + fr.top, r: b.rect.r * k + fr.left, b: b.rect.b * k + fr.top };
		const pts = [[0.5, 0.5], [0.2, 0.3], [0.8, 0.3], [0.2, 0.7], [0.8, 0.7]].map(([u, v]) => [tr.l + (tr.r - tr.l) * u, tr.t + (tr.b - tr.t) * v]);
		let worst = 99, unk = null, got = 0;
		for (const [x, y] of pts) {
			// A heavy outline (2 px or more) is the backdrop the letters are read against.
			const bd = strokeCol && strokeCol.a > 0.9 ? { alts: [strokeCol.c] } : backdrop(b.el, x, y, b.svg ? svgRootOf(b.el) : null);
			if (bd.skip) continue;
			if (bd.unknown) { unk = bd.unknown; continue; }
			got++;
			for (const a of bd.alts) worst = Math.min(worst, ratio(over(fg, a), a));
		}
		if (worst < 4.5 && got) bad("M6", `${b.name} contrast ${rnd(worst)}:1 (4.5:1 needed) ${where(b.rect)}`);
		else if (unk) { rules.M6.unknown++; rules.M6.findings.push({ msg: `UNKNOWN ${b.name}: ${unk}`, unknown: true }); }
		else if (!got) { rules.M6.unknown++; rules.M6.findings.push({ msg: `UNKNOWN ${b.name}: no backdrop sample`, unknown: true }); }
	}
	// M7 gaps ------------------------------------------------------------------------------------------------------------------------
	const okGap = (g) => g < 0.75 || SCALE.some((s) => Math.abs(g - s) <= 1);
	for (const p of [frame, ...all]) {
		const kids = [...p.children].filter((c) => !["SCRIPT", "STYLE", "BR"].includes(c.tagName) && !c.closest("[data-skip]") && !c.hasAttribute("data-layer") && visible(c) && !inSvg(c));
		const flow = kids.filter((c) => !["absolute", "fixed"].includes(getComputedStyle(c).position));
		const use = p.hasAttribute("data-gaps") ? kids : flow;
		if (use.length < 2) continue;
		const rs = use.map((c) => R(c));
		for (let i = 0; i < use.length; i++) {
			for (let j = 0; j < use.length; j++) {
				if (i === j) continue;
				const a = rs[i], b = rs[j];
				// b is to the right of a (or below), and they share a row (or a column)
				for (const axis of ["x", "y"]) {
					const [a0, a1, b0, b1, c0, c1, d0, d1] = axis === "x" ? [a.l, a.r, b.l, b.r, a.t, a.b, b.t, b.b] : [a.t, a.b, b.t, b.b, a.l, a.r, b.l, b.r];
					const g = b0 - a1;
					if (g < -0.5) continue;
					const cross = Math.min(c1, d1) - Math.max(c0, d0);
					if (cross < Math.min(c1 - c0, d1 - d0) * 0.5) continue;
					if (g > SCALE[SCALE.length - 1] + 1) continue;
					let between = false;
					for (let m = 0; m < use.length; m++) {
						if (m === i || m === j) continue;
						const q = rs[m];
						const [m0, m1, n0, n1] = axis === "x" ? [q.l, q.r, q.t, q.b] : [q.t, q.b, q.l, q.r];
						if (m0 >= a1 - 0.5 && m1 <= b0 + 0.5 && Math.min(n1, d1) - Math.max(n0, c0) > 0) between = true;
					}
					if (between) continue;
					rules.M7.checked++;
					if (!okGap(g)) bad("M7", `gap ${rnd(g)} px ${axis === "x" ? "between" : "above and below"} ${desc(use[i])} and ${desc(use[j])} in ${desc(p)} ${where(a)} (scale ${SCALE.join("/")})`);
				}
			}
		}
	}
	// M9 sibling parity ----------------------------------------------------------------------------------------------------------------
	// In-flow siblings of the same tag and class that share a row or a column. A control (a tap target) must be within 10 percent of its
	// mates in width and height; a chip, pill or door (text-sized) only across the shared axis (the heights of a row, the widths of a
	// column), because its length follows its word. `data-size` on either one declares a difference (the main action larger); it is listed.
	const SIB = CTL + ",.chip,.pill,.door,[data-sibling]";
	const close = (a, b) => Math.abs(a - b) <= Math.max(1, 0.1 * Math.max(a, b));
	for (const p of [frame, ...all]) {
		const kids = [...p.children].filter((c) => c.matches(SIB) && !c.matches("input,select,textarea") && !c.closest("[data-skip]") && !c.hasAttribute("data-layer") && visible(c) && !inSvg(c) && !["absolute", "fixed"].includes(getComputedStyle(c).position));
		if (kids.length < 2) continue;
		const groups = new Map();
		for (const c of kids) {
			const key = c.tagName + "." + (typeof c.className === "string" ? c.className.trim().split(/\s+/).filter(Boolean).sort().join(".") : "");
			if (!groups.has(key)) groups.set(key, []);
			groups.get(key).push(c);
		}
		for (const g of groups.values()) {
			for (let i = 0; i < g.length; i++) {
				for (let j = i + 1; j < g.length; j++) {
					const a = R(g[i]), b = R(g[j]);
					const rowShare = Math.min(a.b, b.b) - Math.max(a.t, b.t) >= Math.min(a.h, b.h) * 0.5;
					const colShare = Math.min(a.r, b.r) - Math.max(a.l, b.l) >= Math.min(a.w, b.w) * 0.5;
					if (!rowShare && !colShare) continue;
					if (g[i].hasAttribute("data-size") || g[j].hasAttribute("data-size")) continue;
					rules.M9.checked++;
					const isCtl = g[i].matches(CTL);
					const wDiffers = !close(a.w, b.w), hDiffers = !close(a.h, b.h);
					const bad9 = isCtl ? wDiffers || hDiffers : (rowShare && hDiffers) || (colShare && !rowShare && wDiffers);
					if (bad9) bad("M9", `${desc(g[j])} "${label(g[j])}" ${where(b)} is ${rnd(b.w)}x${rnd(b.h)} but its sibling ${desc(g[i])} "${label(g[i])}" ${where(a)} is ${rnd(a.w)}x${rnd(a.h)}: more than 10 percent apart in ${wDiffers && hDiffers ? "width and height" : wDiffers ? "width" : "height"}`);
				}
			}
		}
	}
	// M8 screen and field share --------------------------------------------------------------------------------------------------------
	const scr = frame.querySelector("[data-screen]"), fld = frame.querySelector("[data-field]");
	const m8 = { screenShare: null, fieldShare: null };
	if (scr) {
		const s = R(scr);
		const share = (s.w * s.h) / ((fr.width / k) * (fr.height / k)) * 100;
		const min = parseFloat(scr.getAttribute("data-min-share")) || 85;
		m8.screenShare = rnd(share);
		rules.M8.checked++;
		if (share < min - 0.05) bad("M8", `lit screen is ${rnd(share)} percent of the view (${min} needed)`);
		if (fld) {
			const f = R(fld);
			const along = s.w <= s.h ? f.w : f.h;
			const fill = (along / Math.min(s.w, s.h)) * 100;
			const fmin = parseFloat(fld.getAttribute("data-min-fill")) || 85;
			m8.fieldShare = rnd(fill);
			rules.M8.checked++;
			if (fill < fmin - 0.05) bad("M8", `field is ${rnd(fill)} percent of the screen's shorter side (${fmin} needed)`);
		}
	} else rules.M8.status = "N/A";
	// Exemptions: every mark in the mockup that switches a check off or lowers it. The page being audited chose them, so the report lists
	// them all, and WARNs about the ones that look like tuning the audit (a data-skip over real UI text, a share limit under 85).
	const exemptions = [], warnings = [];
	const EX = ["data-layer", "data-skip", "data-scroll", "data-min-share", "data-min-fill", "data-hit", "data-size"];
	for (const e of frame.querySelectorAll("[data-layer],[data-skip],[data-scroll],[data-min-share],[data-min-fill],[data-hit],[data-size],.hit")) {
		for (const a of EX) if (e.hasAttribute(a)) exemptions.push({ attr: a, element: desc(e), text: label(e).slice(0, 24), value: e.getAttribute(a) });
		if (e.matches(".hit") && !e.hasAttribute("data-hit")) exemptions.push({ attr: ".hit", element: desc(e), text: "", value: "" });
	}
	for (const e of [frame, ...frame.querySelectorAll("*")]) {
		const cs = getComputedStyle(e);
		if (["auto", "scroll"].includes(cs.overflowX) || ["auto", "scroll"].includes(cs.overflowY)) if (e !== frame && visible(e)) exemptions.push({ attr: "overflow:auto|scroll", element: desc(e), text: "", value: "" });
	}
	for (const s of frame.querySelectorAll("[data-skip]")) {
		for (const e of [s, ...s.querySelectorAll("*")]) {
			if (!visible(e) || inSvg(e)) continue;
			const own = [...e.childNodes].filter((n) => n.nodeType === 3 && n.textContent.trim()).map((n) => n.textContent.trim()).join(" ");
			if (own && fontPx(e) >= 15.95) warnings.push(`data-skip on ${desc(s)} hides text "${own.slice(0, 24)}" at ${rnd(fontPx(e))} px: skip is for annotations, not UI text, so this text was not audited`);
		}
	}
	for (const attr of ["data-min-share", "data-min-fill"]) {
		for (const e of frame.querySelectorAll("[" + attr + "]")) {
			const v = parseFloat(e.getAttribute(attr));
			if (!(v >= 85)) warnings.push(`${attr}="${e.getAttribute(attr)}" on ${desc(e)} lowers the limit from 85 percent: a declared exception, check that Daniel approved it`);
		}
	}
	// Hints (advisory, never fail): inputs for the judged lines H5 / H6 / A3 -------------------------------------------------------------
	for (const c of ctls) {
		const e = c.el, cs = getComputedStyle(e);
		const inner = boxes.filter((b) => b.kind !== "ctl" && e.contains(b.el));
		const hasText = inner.some((b) => b.kind === "text"), hasIcon = inner.some((b) => b.kind === "icon");
		const named = e.getAttribute("aria-label") || e.getAttribute("title");
		if (!hasText && !named) hints.push({ id: "X1", msg: `${c.name} ${where(c.rect)} has no visible word${hasIcon ? " (icon only)" : " and no icon (empty)"}` });
		const depth = cs.boxShadow !== "none" || cs.backgroundImage !== "none" || cs.filter !== "none" || ["before", "after"].some((p) => { const c2 = getComputedStyle(e, "::" + p).content; return c2 && c2 !== "none" && c2 !== "normal"; }) || parseFloat(cs.borderBottomWidth) !== parseFloat(cs.borderTopWidth);
		if (!depth && !e.matches("input,select,textarea")) hints.push({ id: "X2", msg: `${c.name} ${where(c.rect)} looks flat (no shadow, gradient, bevel or lip)` });
	}
	for (const id of Object.keys(rules)) {
		const r = rules[id];
		if (r.status === "N/A") continue;
		const fails = r.findings.filter((f) => !f.unknown);
		r.status = fails.length ? "FAIL" : r.unknown ? "UNKNOWN" : "PASS";
	}
	css.remove();
	return { size: [Math.round(fr.width / k), Math.round(fr.height / k)], k: rnd(k), rules, hints, exemptions, warnings, facts: { minTextPx: minPx === 999 ? null : rnd(minPx), controls: ctlFacts, texts: textFacts.slice(0, 80), share: m8 } };
}

// ------------------------------------------------------------------------------------------------------------------------------
// Minimal DevTools-protocol client (Node's global WebSocket, no packages)
// ------------------------------------------------------------------------------------------------------------------------------
class Cdp {
	constructor(ws) {
		this.ws = ws;
		this.id = 0;
		this.pending = new Map();
		this.listeners = [];
		ws.addEventListener("message", (ev) => {
			const m = JSON.parse(typeof ev.data === "string" ? ev.data : Buffer.from(ev.data).toString());
			if (m.id && this.pending.has(m.id)) {
				const { res, rej, method } = this.pending.get(m.id);
				this.pending.delete(m.id);
				if (m.error) rej(new Error(`${method}: ${m.error.message}`));
				else res(m.result);
			} else if (m.method) for (const l of this.listeners) l(m);
		});
	}
	send(method, params = {}, sessionId) {
		const id = ++this.id;
		return new Promise((res, rej) => {
			this.pending.set(id, { res, rej, method });
			this.ws.send(JSON.stringify({ id, method, params, sessionId }));
		});
	}
	waitEvent(method, sessionId, ms = 30000) {
		return new Promise((res, rej) => {
			const t = setTimeout(() => rej(new Error("timeout waiting for " + method)), ms);
			const l = (m) => {
				if (m.method === method && (!sessionId || m.sessionId === sessionId)) {
					clearTimeout(t);
					this.listeners = this.listeners.filter((x) => x !== l);
					res(m.params);
				}
			};
			this.listeners.push(l);
		});
	}
}

function die(msg, code = 2) {
	console.error("mockjudge: " + msg);
	process.exit(code);
}

// An out folder belongs to one page and one owner: a marker file records them. Writing into a folder that belongs to another page or another
// owner is refused (exit 2), so two operators can never overwrite each other's PNGs and audits. --force takes the folder over.
function claimOutDir(outDir, file, owner, force) {
	const marker = path.join(outDir, ".mockjudge.json");
	const mine = { page: path.relative(process.cwd(), file).split(path.sep).join("/"), owner };
	if (existsSync(marker) && !force) {
		let m = {};
		try { m = JSON.parse(readFileSync(marker, "utf8")); } catch (_) {}
		if (m.page !== mine.page || (m.owner || "") !== owner) die(`${outDir} belongs to ${m.page || "another run"}${m.owner ? " (owner " + m.owner + ")" : ""}, not to ${mine.page}${owner ? " (owner " + owner + ")" : ""}: nothing was written. Use --out <your own folder>, give each operator its own --owner, or --force to take the folder over.`);
	}
	mkdirSync(outDir, { recursive: true });
	writeFileSync(marker, JSON.stringify(mine));
}

function parseArgs(argv) {
	const a = { file: null, out: null, only: null, frames: null, gapScale: null, viewport: null, chrome: null, png: true, list: false, failUnknown: false, failWarn: false, owner: "", force: false };
	for (let i = 0; i < argv.length; i++) {
		const v = argv[i];
		const next = () => (i + 1 < argv.length ? argv[++i] : die(`${v} needs a value`));
		if (v === "--out") a.out = next();
		else if (v === "--only") a.only = next();
		else if (v === "--frames") a.frames = next();
		else if (v === "--gap-scale") a.gapScale = next().split(",").map(Number);
		else if (v === "--viewport") a.viewport = next().split("x").map(Number);
		else if (v === "--chrome") a.chrome = next();
		else if (v === "--no-png") a.png = false;
		else if (v === "--list") a.list = true;
		else if (v === "--fail-unknown") a.failUnknown = true;
		else if (v === "--fail-warn") a.failWarn = true;
		else if (v === "--owner") a.owner = next();
		else if (v === "--force") a.force = true;
		else if (v.startsWith("--")) die(`unknown option ${v}`);
		else if (!a.file) a.file = v;
		else die(`unexpected argument ${v}`);
	}
	return a;
}

const slug = (s) => s.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-+|-+$/g, "").slice(0, 60) || "frame";

// ------------------------------------------------------------------------------------------------------------------------------
// Frame discovery: what frames does this page offer, and how to put the page in each one
// ------------------------------------------------------------------------------------------------------------------------------
function probeExpr() {
	return `(() => {
	const o = { adapter: "page", frames: [] };
	const txt = (e) => (e ? e.textContent.replace(/\\s+/g, " ").trim() : "");
	const df = [...document.querySelectorAll("[data-frame]")];
	// A page with a STATEFUL adapter (window-family: surface x device x state; board-games: both turn states) keeps its adapter even when data-frame
	// is present, because data-frame cannot express those states. Static adapters (art-and-content, followups) yield to data-frame.
	const stateful = (typeof S !== "undefined" && typeof D !== "undefined" && typeof render === "function" && typeof surf !== "undefined" && !!document.getElementById("stage")) || (!!document.getElementById("turnBtn") && !!document.querySelector(".wrap > .dev"));
	if (df.length && stateful) o.dfIgnored = df.length;
	if (df.length && !stateful) {
		o.adapter = "data-frame";
		o.frames = df.map((e, i) => ({ name: e.getAttribute("data-frame") || "frame" + i, locate: "document.querySelectorAll('[data-frame]')[" + i + "]" }));
		return o;
	}
	if (typeof S !== "undefined" && typeof D !== "undefined" && typeof render === "function" && typeof surf !== "undefined" && document.getElementById("stage")) {
		o.adapter = "window-family";
		for (const s of S) for (const d of Object.keys(D)) for (const alt of (typeof ALT !== "undefined" && ALT[s]) ? [false, true] : [false]) {
			o.frames.push({ name: s + " " + d + (alt ? " " + ALT[s] : ""), setup: "document.body.classList.add('shot');surf=" + JSON.stringify(s) + ";dev=" + JSON.stringify(d) + ";alt=" + alt + ";bar();render();", locate: "document.getElementById('stage')", viewport: D[d] });
		}
		return o;
	}
	if (typeof FR !== "undefined" && Array.isArray(FR) && FR.length && FR[0].id) {
		o.adapter = "art-and-content";
		o.frames = FR.map((f) => ({ name: f.id, hash: f.id, locate: "document.getElementById(" + JSON.stringify(f.id) + ")", viewport: [f.w, f.h] }));
		return o;
	}
	if (document.getElementById("turnBtn") && document.querySelector(".wrap > .dev")) {
		o.adapter = "board-games";
		const wraps = [...document.querySelectorAll(".wrap")];
		const names = wraps.map((w) => { let h = w.closest(".row") && w.closest(".row").previousElementSibling; return (h ? txt(h).replace(/ on four devices/, "") : "game") + " " + txt(w.parentElement.querySelector(".cap")).replace(/\\(.*\\)/, "").trim(); });
		for (const turn of ["yours", "theirs"]) wraps.forEach((w, i) => o.frames.push({ name: names[i] + " turn " + turn, setup: turn === "theirs" ? "if(document.getElementById('turnBtn').textContent.includes('yours'))document.getElementById('turnBtn').click();" : "if(document.getElementById('turnBtn').textContent.includes('Sam'))document.getElementById('turnBtn').click();", locate: "document.querySelectorAll('.wrap')[" + i + "]", auditLocate: "document.querySelectorAll('.wrap > .dev')[" + i + "]" }));
		return o;
	}
	const fr = [...document.querySelectorAll(".fr")];
	if (fr.length) {
		o.adapter = "followups";
		o.frames = fr.map((e, i) => { const c = e.closest(".fcell"); const lab = c && c.querySelector(".lab"); let h = c && c.closest(".row") && c.closest(".row").previousElementSibling; while (h && !/^H[12]$/.test(h.tagName)) h = h.previousElementSibling; return { name: ((h ? txt(h).slice(0, 36) + " " : "") + (lab ? txt(lab) : "") + " " + (i + 1)).trim(), locate: "document.querySelectorAll('.fr')[" + i + "]" }; });
		return o;
	}
	return o;
})()`;
}

async function main() {
	const args = parseArgs(process.argv.slice(2));
	if (!args.file) die("usage: node scripts/mockjudge/run.mjs <mockup.html> [--out DIR] [--only TEXT] [--frames CSS] [--gap-scale 4,8,12,16,24] [--viewport 1600x1000] [--no-png] [--list]");
	if (!process.versions.node || Number(process.versions.node.split(".")[0]) < 22 || typeof WebSocket === "undefined") die("Node 22 or newer with the global WebSocket is needed (this is " + process.version + ")");
	const file = path.resolve(args.file);
	if (!existsSync(file)) die("no such page: " + file);
	const name = slug(path.basename(file, path.extname(file)));
	const owner = args.owner || process.env.MOCKJUDGE_OWNER || "";
	const outDir = path.resolve(args.out || path.join(HERE, "out", owner ? name + "-" + slug(owner) : name));
	claimOutDir(outDir, file, owner, args.force);
	const chromePath = args.chrome || process.env.CHROME_PATH || DEFAULT_CHROME;
	if (!existsSync(chromePath)) die(`Chrome not found at ${chromePath}. Install Chrome, or pass --chrome <path to chrome.exe>, or set CHROME_PATH. Nothing was audited.`);
	const html = readFileSync(file, "utf8");
	const metaScale = html.match(/<meta\s+name=["']mockjudge-gap-scale["']\s+content=["']([^"']+)["']/i);
	const gapScale = args.gapScale || (metaScale ? metaScale[1].split(",").map(Number) : [4, 8, 12, 16, 24]);

	const profile = mkdtempSync(path.join(tmpdir(), "mockjudge-"));
	const chrome = spawn(chromePath, ["--headless=new", "--remote-debugging-port=0", "--user-data-dir=" + profile, "--allow-file-access-from-files", "--force-device-scale-factor=1", "--hide-scrollbars", "--no-first-run", "--no-default-browser-check", "--disable-extensions", "--font-render-hinting=none", "--disable-lcd-text", "about:blank"], { stdio: "ignore" });
	chrome.on("error", (e) => die("could not start Chrome: " + e.message));
	const cleanup = () => {
		try { if (process.platform === "win32") execFileSync("taskkill", ["/pid", String(chrome.pid), "/T", "/F"], { stdio: "ignore" }); else chrome.kill("SIGKILL"); } catch (_) {}
		try { rmSync(profile, { recursive: true, force: true, maxRetries: 3, retryDelay: 200 }); } catch (_) {}
	};
	process.on("exit", cleanup);
	// Ctrl-C or a kill must not leave Chrome and its temp profile behind.
	for (const sig of ["SIGINT", "SIGTERM", "SIGHUP"]) process.on(sig, () => { cleanup(); process.exit(130); });
	let portFile = path.join(profile, "DevToolsActivePort"), tries = 0;
	while (!existsSync(portFile)) {
		if (++tries > 100) die("Chrome started but never opened its DevTools port (waited 10 s)");
		await new Promise((r) => setTimeout(r, 100));
	}
	await new Promise((r) => setTimeout(r, 100));
	const [port, wsPath] = readFileSync(portFile, "utf8").trim().split(/\r?\n/);
	const ws = new WebSocket(`ws://127.0.0.1:${port}${wsPath}`);
	await new Promise((res, rej) => { ws.addEventListener("open", res); ws.addEventListener("error", () => rej(new Error("DevTools websocket failed"))); });
	const cdp = new Cdp(ws);
	const version = await cdp.send("Browser.getVersion");
	// Test hook (plant.mjs, "signal cleanup"): deliver the named signal to this process's own handlers once Chrome is up, as a Ctrl-C does.
	// Node on Windows cannot send a catchable signal to a child process, so the test cannot send one from outside.
	if (process.env.MOCKJUDGE_TEST_SIGNAL) {
		console.log("mockjudge test: chrome pid " + chrome.pid + ", profile " + profile);
		process.emit(process.env.MOCKJUDGE_TEST_SIGNAL);
	}
	const { targetId } = await cdp.send("Target.createTarget", { url: "about:blank" });
	const { sessionId } = await cdp.send("Target.attachToTarget", { targetId, flatten: true });
	const S = (m, p) => cdp.send(m, p, sessionId);
	await S("Page.enable");
	await S("Runtime.enable");
	// Errors thrown by the page's own scripts: a mockup that breaks half way renders half a page, so say so in the report.
	const pageErrors = [];
	cdp.listeners.push((m) => {
		if (m.method === "Runtime.exceptionThrown" && m.sessionId === sessionId) {
			const d = m.params.exceptionDetails;
			pageErrors.push(((d.exception && d.exception.description) || d.text || "error").split(/\r?\n/)[0].slice(0, 200) + (d.lineNumber !== undefined ? ` (line ${d.lineNumber + 1})` : ""));
		}
	});
	const ev = async (expression) => {
		const r = await S("Runtime.evaluate", { expression, awaitPromise: true, returnByValue: true });
		if (r.exceptionDetails) throw new Error("page script failed: " + (r.exceptionDetails.exception?.description || r.exceptionDetails.text));
		return r.result.value;
	};
	const setViewport = (w, h) => S("Emulation.setDeviceMetricsOverride", { width: Math.max(100, Math.round(w)), height: Math.max(100, Math.round(h)), deviceScaleFactor: 1, mobile: false });
	const settle = async () => {
		await ev(`(async () => {
			const t = (p, ms) => Promise.race([p, new Promise((r) => setTimeout(r, ms))]);
			// Freeze CSS motion so two runs measure the same rects.
			if (!document.getElementById("mj-freeze")) { const s = document.createElement("style"); s.id = "mj-freeze"; s.textContent = "*,*::before,*::after{animation:none!important;transition:none!important}"; document.head.appendChild(s); }
			if (document.fonts && document.fonts.ready) await t(document.fonts.ready, 10000);
			await t(Promise.all([...document.images].map((i) => i.complete ? 1 : new Promise((r) => { i.onload = i.onerror = r; }))), 10000);
			await new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r)));
			await new Promise((r) => setTimeout(r, 150));
		})()`);
	};
	const load = async (url) => {
		await S("Page.navigate", { url: "about:blank" });
		await new Promise((r) => setTimeout(r, 30));
		const done = cdp.waitEvent("Page.loadEventFired", sessionId, 30000);
		await S("Page.navigate", { url });
		await done;
		await settle();
	};
	const base = pathToFileURL(file).href;
	const vp0 = args.viewport || [1600, 1000];
	await setViewport(vp0[0], vp0[1]);
	await load(base);

	let probe;
	if (args.frames) {
		const n = await ev(`document.querySelectorAll(${JSON.stringify(args.frames)}).length`);
		probe = { adapter: "--frames " + args.frames, frames: Array.from({ length: n }, (_, i) => ({ name: "frame " + (i + 1), locate: `document.querySelectorAll(${JSON.stringify(args.frames)})[${i}]` })) };
	} else probe = await ev(probeExpr());
	if (!probe.frames.length) probe = { adapter: "page", frames: [{ name: "page", locate: "document.body" }] };
	const used = new Set();
	for (const f of probe.frames) {
		let s = slug(f.name), n = 2;
		while (used.has(s)) s = slug(f.name) + "-" + n++;
		used.add(s);
		f.file = s;
	}
	let frames = probe.frames;
	if (args.only) frames = frames.filter((f) => f.name.toLowerCase().includes(args.only.toLowerCase()) || f.file.includes(slug(args.only)));
	if (args.list) {
		for (const f of frames) console.log(f.file + "\t" + f.name);
		console.log(`${frames.length} frames (adapter: ${probe.adapter})`);
		await cdp.send("Browser.close").catch(() => {});
		return;
	}

	const auditSrc = `(${pageAudit.toString()})`;
	const results = [];
	let fontNote = "";
	for (const f of frames) {
		if (f.hash !== undefined) await load(base + "#" + f.hash);
		if (f.setup) {
			if (f.viewport) await setViewport(f.viewport[0], f.viewport[1]);
			await ev(f.setup);
			await settle();
		}
		// Make the viewport as big as the page (or the frame), so every point can be sampled and every pixel captured at 1:1.
		if (!f.viewport) {
			const dim = await ev(`[Math.max(document.documentElement.scrollWidth, ${vp0[0]}), Math.min(document.documentElement.scrollHeight, 16000)]`);
			await setViewport(dim[0], dim[1]);
		} else if (f.hash !== undefined) await setViewport(Math.max(f.viewport[0], 200), Math.max(f.viewport[1], 200));
		await ev(`window.scrollTo(0,0)`);
		const audit = await ev(`(${auditSrc})(${f.auditLocate || f.locate}, ${JSON.stringify({ gapScale })})`);
		const box = await ev(`(() => { const r = ${f.locate}.getBoundingClientRect(); return [r.left + scrollX, r.top + scrollY, r.width, r.height]; })()`);
		const rec = { name: f.name, file: f.file + ".png", png: null, sha256: null, ...audit };
		if (args.png) {
			const shot = await S("Page.captureScreenshot", { format: "png", fromSurface: true, captureBeyondViewport: true, clip: { x: Math.round(box[0]), y: Math.round(box[1]), width: Math.round(box[2]), height: Math.round(box[3]), scale: 1 } });
			const buf = Buffer.from(shot.data, "base64");
			const p = path.join(outDir, f.file + ".png");
			writeFileSync(p, buf);
			rec.png = p.replace(/\\/g, "/");
			rec.sha256 = createHash("sha256").update(buf).digest("hex").slice(0, 16);
			rec.pngSize = [Math.round(box[2]), Math.round(box[3])];
		}
		results.push(rec);
	}
	fontNote = await ev(`[...document.fonts].map((f) => f.family.replace(/"/g, "") + " " + f.weight + ":" + f.status).join(", ")`);
	const fontBad = await ev(`[...new Set([...document.fonts].filter((f) => f.status === "error").map((f) => f.family.replace(/"/g, "")))]`);
	await cdp.send("Browser.close").catch(() => {});

	// Reports -------------------------------------------------------------------------------------------------------------------------
	const ids = Object.keys(RULES);
	const frameStatus = (r) => (ids.some((id) => r.rules[id].status === "FAIL") ? "FAIL" : ids.some((id) => r.rules[id].status === "UNKNOWN") ? "UNKNOWN" : "PASS");
	const failed = results.filter((r) => frameStatus(r) === "FAIL");
	const unknown = results.filter((r) => frameStatus(r) === "UNKNOWN");
	// Exemptions the mockup chose (marks that switch a check off), counted over frames, and the warnings they raise.
	const exMap = new Map(), warnMap = new Map();
	for (const r of results) {
		// Identical marks (same mark, element description, text and value) are ONE row: `elements` is the most of them in a single frame,
		// `frames` the number of frames that carry the mark (24 hidden .hit boxes in 4 frames is one row, not 96 lines).
		const local = new Map();
		for (const x of r.exemptions) {
			const key = [x.attr, x.element, x.text, x.value].join("|");
			local.set(key, { x, n: (local.get(key) ? local.get(key).n : 0) + 1 });
		}
		for (const [key, { x, n }] of local) {
			const e = exMap.get(key) || { ...x, frames: 0, elements: 0 };
			e.frames++;
			e.elements = Math.max(e.elements, n);
			exMap.set(key, e);
		}
		for (const w of r.warnings) warnMap.set(w, (warnMap.get(w) || 0) + 1);
	}
	const exemptions = [...exMap.values()];
	const skipCount = countSkipMarks(exemptions);
	if (skipCount > SKIP_LIMIT) warnMap.set(`the mockup uses data-skip on ${skipCount} different elements (more than ${SKIP_LIMIT}): check each one is an annotation, not UI`, results.length);
	if (probe.dfIgnored) warnMap.set(`data-frame on ${probe.dfIgnored} element(s) is ignored: the ${probe.adapter} adapter drives this page's states (surfaces, devices, turns), which data-frame cannot express`, results.length);
	for (const f of fontBad) warnMap.set(`font "${f}" failed to load: the measurements use a fallback font`, results.length);
	const warnings = [...warnMap.entries()].map(([msg, frames]) => ({ msg, frames }));
	const json = { page: path.relative(process.cwd(), file).replace(/\\/g, "/"), adapter: probe.adapter, chrome: version.product, gapScale, fonts: fontNote, exemptions, warnings, pageErrors: [...new Set(pageErrors)], summary: { frames: results.length, fail: failed.length, unknown: unknown.length, pass: results.length - failed.length - unknown.length }, rules: RULES, frames: results.map((r) => ({ ...r, status: frameStatus(r) })) };
	writeFileSync(path.join(outDir, "audit.json"), JSON.stringify(json, null, 1));
	const L = [];
	L.push(`# Mockup audit: ${json.page}`, "");
	L.push(`${results.length} frames (adapter: ${probe.adapter}), ${failed.length} FAIL, ${unknown.length} with UNKNOWN only, ${json.summary.pass} PASS. ${json.chrome}, gap scale ${gapScale.join("/")}. Fonts: ${fontNote || "none declared"}.`, "");
	if (pageErrors.length) L.push(`**Page script errors (the mockup may be half drawn, fix these first):** ${[...new Set(pageErrors)].join("; ")}`, "");
	if (warnings.length) L.push("**WARN** " + warnings.length + " warning(s), see Exemptions below. A WARN does not fail the audit (exit 0 or 1 is unchanged; `--fail-warn` makes it fail).", "");
	L.push("Rules: " + ids.map((id) => `**${id}** ${RULES[id]}`).join("; ") + ".", "");
	L.push(`| Frame | Size | ${ids.join(" | ")} | Result |`, `| --- | --- | ${ids.map(() => "---").join(" | ")} | --- |`);
	const cell = (r) => (r.status === "FAIL" ? `FAIL ${r.findings.filter((f) => !f.unknown).length}` : r.status === "UNKNOWN" ? `? ${r.unknown}` : r.status === "N/A" ? "-" : "ok");
	for (const r of results) L.push(`| ${r.file.replace(/\.png$/, "")} | ${r.size[0]}x${r.size[1]} | ${ids.map((id) => cell(r.rules[id])).join(" | ")} | ${frameStatus(r)} |`);
	L.push("", "`ok` passes, `FAIL n` has n findings, `? n` could not be measured (text over an image or sprite: UNKNOWN, not a pass), `-` has nothing to measure.", "");
	L.push("## Exemptions", "");
	if (!exemptions.length && !warnings.length) L.push("None: the page uses no mark that switches a check off.", "");
	else {
		L.push("Marks in the mockup that switch a check off or lower it (the page chose them; the audit lists them so none is silent):", "", "| Mark | Element | Text | Value | Elements per frame | Frames |", "| --- | --- | --- | --- | --- | --- |");
		for (const x of exemptions.slice(0, 60)) L.push(`| ${x.attr} | ${x.element} | ${x.text.replace(/\|/g, "/")} | ${x.value} | ${x.elements} | ${x.frames} |`);
		if (exemptions.length > 60) L.push(`| ... | ${exemptions.length - 60} more rows in audit.json | | | | |`);
		const counts = {};
		for (const x of exemptions) counts[x.attr] = (counts[x.attr] || 0) + 1;
		L.push("", "Distinct marks by kind (identical ones are one row): " + (Object.entries(counts).map(([a, n]) => `${a} ${n}`).join(", ") || "none") + ".", "");
		for (const w of warnings) L.push(`- **WARN** ${w.msg} (${w.frames} frame${w.frames === 1 ? "" : "s"})`);
		L.push("");
	}
	for (const r of results) {
		const fails = ids.flatMap((id) => r.rules[id].findings.filter((f) => !f.unknown).map((f) => `- **${id}** ${f.msg}`));
		const unk = r.rules.M6.findings.filter((f) => f.unknown);
		const hints = r.hints.map((h) => `- (${h.id}) ${h.msg}`);
		if (!fails.length && !unk.length && !hints.length) continue;
		L.push(`## ${r.file.replace(/\.png$/, "")}`, "");
		if (fails.length) L.push(...fails.slice(0, 40), fails.length > 40 ? `- ... and ${fails.length - 40} more (audit.json)` : "");
		if (unk.length) L.push(`- **M6** UNKNOWN for ${unk.length} text(s), first: ${unk[0].msg.replace(/^UNKNOWN /, "")}`);
		if (hints.length) L.push("", "Hints for the judged lines (not failures): X1 = a control with no visible word, X2 = a control with no depth.", ...hints.slice(0, 12));
		L.push("");
	}
	writeFileSync(path.join(outDir, "audit.md"), L.join("\n"));
	console.log(L.slice(0, 4 + 3 + results.length + 1).join("\n"));
	console.log(`\nwrote ${path.join(outDir, "audit.md").replace(/\\/g, "/")} and audit.json${args.png ? " and " + results.length + " PNG files" : ""}`);
	console.log(`${warnings.length} WARN, ${exemptions.length} exemption(s) used (see Exemptions in audit.md)`);
	process.exitCode = failed.length || (args.failUnknown && unknown.length) || (args.failWarn && warnings.length) ? 1 : 0;
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
	main().then(() => process.exit(process.exitCode || 0), (e) => { console.error("mockjudge: " + (e && e.stack ? e.stack : e)); process.exit(2); });
}
