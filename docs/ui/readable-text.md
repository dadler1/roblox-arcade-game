## UI brief: Readable text (Pet Book names, toasts, label floor, claw Skip)
Card: readable-text (R-0079, "P4 Readable text") · Trends brief: current (review by 2026-12-31)
Lane: ui, fix to existing screens, no new screen. Source: `docs/reviews/audit-2026-12-02-ui.md` findings 1, 2, 3, 6.

**Player goal & moment** — A 9 to 15 year old on a phone held sideways. Pet Book: "which pet is this, how much does it earn" in one look. Toast: read a short notice in time, even when two arrive together. Claw reveal: tap Skip with the right thumb without hitting Jump.

**Trend & benchmark** — Trend followed (trends brief, ui-designer): "read without chat, readable on a phone-recorded screen"; pet tiles show silhouette and rarity first, no "new" or "limited" tags (nothing added here). Benchmarks (mechanics only; all L, from design practice, not re-fetched today): (1) Top mobile games queue notices one at a time in a fixed slot, never stack or cut the first (L). We do the same, with a 2-deep cap so a burst cannot back up. (2) Collection grids keep a 2-line name and a number under the art and shorten a long name with a short form (L). We keep the full name on tap. (3) Skip buttons stay in the thumb zone but off the jump and stick corners (L). We test it against a jump rect, not by eye. Better than the standard: dwell time grows with length (3 s plus 0.05 s a character above 40), and every size floor is a number a spec holds. Reference patterns (`docs/ui/references/README.md`): sticker/pill toast and the cabinet panel card; no new pattern.

**Sibling table** (toast spot, all under the doors row via `Doors.toastRect`)
| Element | Size WxH (750 / 401 / 1375) | Label and baseline | Corner, outline | Source |
| --- | --- | --- | --- | --- |
| Toast (today) | min(520, 0.8 vw) x 40 or 56 | body 20 max, centred in box | r10, no stroke | Main.client:319-352 |
| Toast (new) | 520 / 320 / 520 x 40, 56 or 72 | body 16 to 20, left of icon pad 8+28+8 | r12, 2 px PanelLight stroke | same |
| QuestToast | width 440 max x card height | card text | r12, 2 px stroke (Accent or PanelLight), pad 8 | Quests.luau:287-293 |
| AuraToast | auto X, max K.MaxWidth x K.Height | chip text | r16, 2 px colour stroke | AuraChip.luau:164-176 |
| Tournament banner | 60 to 80 tall, top slot | n/a | n/a | `docs/ui/hud-doors.md` |
Differences the new toast makes: radius 10 to 12 and a 2 px stroke, to match QuestToast, its neighbour in the same spot (one set; the old r10 plain box was the odd one out). Height now 40, 56 or 72, never over 80 (banner cap). AuraToast keeps r16 as its own chip shape (declared, unchanged). Pet Book card: same 104 px cell, same Name row (32 px) and Rate row (20 px); only the side pad changes 4 to 2.

**Numbers that must hold**
1. No text under 16 px (`Config.UIKit.MinText`) in a toast, a Pet Book card or any `UI.label`; `UI.label` default MinTextSize = 16.
2. Pet Book: every Catalog pet name wraps to at most 2 lines in the Name box (cellW - 2 x NamePad = 100 px at cellW 104, 16 px FredokaOne), measured with `TextService:GetTextSize` for all 147 names; no word wider than the box. If a name still needs 3 lines, add Catalog `shortName` (no pet needs it by estimate: longest word "Hedgehog" is about 72 px).
3. Toast height is 40, 56 or 72 px, never over 80; width min(520, 0.8 x viewport width); top = `Doors.below()`; 8 px or more to the nearest door or banner.
4. Toast time = max(3, 3 + 0.05 x (chars - 40)) s: 40 chars 3.0 s, 80 chars 5.0 s, 120 chars 7.0 s.
5. Queue: at most 1 showing and 2 waiting; a third drops the oldest waiting; an identical text already showing or waiting is dropped; an urgent toast replaces the shown one at once and keeps the queue.
6. Claw Skip: at least 44x44 px; at least 8 px clear of the jump zone; fully inside the safe area; also clear of the strip chips by `WheelLayout.SkipGap` (12).
7. Jump zone for the test: the bottom-right 120x120 px of the viewport (new `Config.UIKit.TouchJumpZone = { w = 120, h = 120 }`, conservative for the Roblox jump button), 750x381 and 401x778.
8. Every label that clipped after the new default is fixed by box or copy, never by a size under 16; `grep MinTextSize` in `src/client` finds no literal under 16 except listed exceptions (none today).

**Layout**
- Phone landscape 750x381 (323 usable, binding): Pet Book cell 104 wide, compact card 112 tall (art 52, name 32, rate 20, pads 4). Name label x 2, width 100. Toast centred under the doors, 520 wide. Claw Skip stays on the LEFT half of the side column (`WheelLayout.skipLeft("short")`), 44 tall, half the column wide.
- Phone portrait 401x778: card 136 tall (art 76). Toast 320 wide (0.8 x 401), up to 72 tall. Skip right-aligned in its column (not short mode); check against the jump zone.
- Tablet 1375x1032: card 136 tall, toast 520 wide, Skip right-aligned, far from the jump zone.
- One primary action per surface is unchanged (equip tap, none for a toast, Skip as quiet button). No new kit parts.

**Layout map** (builds by construction)
| Region | Parent | Anchor and size | Build | Min gap |
| --- | --- | --- | --- | --- |
| Card Name | card button | x 2, y 4 + art, (1,-4) x 32 | TextWrapped, TextTruncate AtEnd, centred | 0 to art, 0 to rate row |
| Card Rate | card button | centred, 20 tall | measured width (existing) | 4 |
| Toast | Toasts ScreenGui | AnchorPoint (0.5,0), `Doors.placeToast(t, 520, h)` | UIPadding 8 (+ icon 44 left), TextWrapped, height from `TextService:GetTextSize` | 8 to doors |
| Toast icon | toast | 28 px, left, centred in height | existing | 8 |
| Claw Skip | SideColumn | per `WheelLayout` rect "Skip" | existing | 12 under strip |
Intended overlaps: toast icon inside its toast (art object part; `IntendedOverlap` unchanged). Otherwise none. No-overlap check: toast 72 tall at top Doors.below() (about 70 at 750x381) ends about 142, bottom-left column starts about 250 (Goals/Gift): pass. Queue shows one toast at a time, so a toast never overlaps a toast.

**Spacing and centring** — Card pads 2 (text edge, a text inset, not a gap), 4 art to edge as today. Toast pad 8 all sides; icon 28 centred vertically (`(h - 28)/2`: 6, 14, 22). Toast box and its text are centred on the toast cx; the text block is centred vertically in its box. Nothing added, nothing cut.

**States**
| State | Pet Book name | Toast | Skip |
| --- | --- | --- | --- |
| Idle / short | "Dice Pup" 1 line | 1 line, 40 tall, 20 px | visible after SkipAfterSeconds |
| Long text | "Gilded Claw Moose" 2 lines, centred | 2 lines 56 tall at 20 px, or 3 lines 72 tall at 16 px | n/a |
| Queued | n/a | next shows after the first ends (fade hand-off); at most 2 wait | n/a |
| Urgent | n/a | replaces the shown toast at once (fade in 0.08 s) | n/a |
| Loading | rate "..." (existing) | n/a | n/a |
| Disabled | dark card has no name (unchanged) | n/a | n/a |

**Dismissal** — Toasts clear themselves (listed exception: notice that clears itself, no action). Tap-away on a toast skips to the next one (optional, not required). Pet Book and claw reveal keep their existing X. Skip is the claw reveal's own in-card exit.

**Feedback map**
| Trigger | Visual | Sound | Motion and timing | Reduced motion |
| --- | --- | --- | --- | --- |
| Toast shows | box in at spot | none (as today) | fade in 0.12 s, scale 0.94 to 1 over 0.15 s (as QuestToast) | instant |
| Queued hand-off | first fades out, next fades in, same spot | none | out 0.12 s then in 0.12 s, no slide, no overlap | instant swap |
| Urgent replace | old removed at once, new fades in | existing urgent sound if any | in 0.08 s | instant |
| Skip pressed | kit press pop (0.94 over 0.08 s) | existing button sound | existing | no tween |
| Pet card tap | existing (equip, tag) | existing | existing | existing |

**Reward moment** — none.

**Copy** — Server and game strings stay as written. Examples for the specs and mockup: "Not enough tickets" (3 words, urgent, panel feedback); "You won a Gilded Claw Moose! Open the Pet Book to wear it." (queued, 12 words); "Daily gift ready" (3 words). Skip button: "Skip". Pet names are Catalog names; optional `shortName` only if measured to need it (e.g. "Gold Claw Moose"), and the tap tag shows the full name.

**Text budget**
| Surface | Words visible | Limit | Note |
| --- | --- | --- | --- |
| Pet Book card (owned) | name (not counted) + rate "1.2/min" | 0 sentences | rate is a number |
| Toast of our own | 6 or fewer | 6 | house rule; builder checks new strings |
| Toast from the server | up to about 14 words (3 lines of 16 px at 320 px) | over budget by design | this card keeps them readable; PO decision: cut server copy later (open question 1) |
| Skip | 1 | 1 | |

**Immersion** — No new art. The toast gains the sticker outline of its Quest sibling. Hero visual of Pet Book stays the pet art; cover-the-words still reads (art, gem, number).

**Checks** — Accessibility: contrast Text on Panel above 4.5:1 (existing tokens); colour not the only signal; reduced-motion fallback listed. No chat dependence. Ethics: no timers on paid items, no loss framing (pass). Rubric: U1 pass; U4 pass (Skip 44); U5 pass (safe area test); U7 pass (long text and queue); U9 pass except the server-toast word count (see budget); U10 pass; S1 to S6 pass with tokens `UI.Colors.Panel`, `PanelLight`, `Text`, `UI.BodyFont`, `UI.Font`; matches Quests.luau QuestToast and Menus.luau Pet Book cards.

**Quality score** — 1 Clarity 5 · 2 Feedback 4 · 3 Reward n/a · 4 Visual 4 (toast now matches its sibling) · 5 Motivation 5 · 6 Mobile 5 · 7 Cost 5 (one toast instance, tweens cancelled on replace) · 8 Immersion 4 · 9 Text load 4 (server toasts stay over 6 words; fixed by keeping them to 3 lines, cutting copy is a later card) · 10 Fun 4 (no new delight; fix card). Nothing under 4.

**Label default (finding 3)** — `UI.label` default MinTextSize = `Config.UIKit.MinText`. Fix order for a label that now clips: (1) give the box the room (wider, or two lines of height), (2) shorten the copy or use an icon, (3) split into two labels. Never lower the floor. Run `scripts/studio/overlap-audit.luau` on every screen on 3 devices and list each label whose TextBounds exceed its box; fix in this card, or log a Backlog card for any screen the run cannot reach. Add a spec that `UI.label` with no MinTextSize reports 16.

**Skip (finding 6) decision** — The spec asked for the centre in the right half. By construction that is the wrong side on a phone held sideways: the right half of the column lies beside the jump button (the code says so, WheelLayout.luau:144). Recommendation: keep Skip left in short mode and make the claim measurable, not the side. Build: measure the rect at 750x381, 401x778, 1375x1032 and assert numbers 6 and 7 in `wheellayout.spec` (the pure rect already exists). Move only if a number fails. Fallback target if it must move: left half of the side column, `x = side.x`, `y = stripBottom + 12`, width max(44, (side.w - 8)/2), height 44. Open question 2 for the PO: accept "clear of jump, side free" instead of "right half".

**New tokens/components** — `Config.PetBook.NamePad = 2`; `Config.UIKit.TouchJumpZone = { w = 120, h = 120 }`; `Config.Toast = { MaxWidth = 520, Heights = {40, 56, 72}, BaseSeconds = 3, FreeChars = 40, SecondsPerChar = 0.05, MaxWaiting = 2, FadeSeconds = 0.12, UrgentFadeSeconds = 0.08 }`; a pure `ToastQueue` module (push, urgent, next, dedupe, seconds) for a Lune spec; optional Catalog `shortName`.

**Acceptance criteria** (3 devices)
- [ ] 0 text under 16 px in Pet Book, toasts, claw reveal (`overlap-audit`).
- [ ] All 147 pet names at most 2 lines in the Name box (spec or Studio measure).
- [ ] Toast 40/56/72 tall, never over 80, under the doors, 8 px clear.
- [ ] Toast time matches number 4; queue rules match number 5 (Lune spec on `ToastQueue`).
- [ ] Two toasts in 1 s both show, in order; a third drops the oldest waiting; urgent replaces at once.
- [ ] Hand-off under Reduced Motion is an instant swap.
- [ ] Skip at least 44x44, 8 px clear of the jump zone, in the safe area, on all three devices; rects saved with one capture each.
- [ ] `UI.label` default 16; labels that clipped are fixed.

**Mockup** — docs/ui/readable-text.html (frames at 750x381, 401x778, 1375x1032; word count in each corner; hand-off demo respects `prefers-reduced-motion`).

**Decisions of the fix pass (PO, 2026-12-02)**
- Toast width is min(520, 0.8 x screen width, the door band). At 750x381 the band makes the toast 334 px wide. This is accepted.
- A toast can have 4 lines at 16 px and then is 80 px tall (the banner cap). This is accepted. Heights are 40, 56, 72 or 80.
- The text is 20 px when it fits in 3 lines (`Config.Toast.MaxLines20`), else 16 px. At 1375x1032 a 111-character toast is 3 lines at 20 px in 80 px.
- The toast box is nearly solid (`Config.Toast.BoxTransparency` 0.02), so a world sign does not show through.
- The Pet Book grid shows a soft fade over its bottom edge while it has more to scroll (`Config.PetBook.FadeHeight`). A phone hides the scroll bar.
- Built images: `docs/ui/readable-text-built-750x381.png`, `-401x778.png` and `-1375x1032.png` (Pet Book, toast and claw Skip side by side).
