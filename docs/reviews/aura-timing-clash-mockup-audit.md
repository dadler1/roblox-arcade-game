# Mockup audit: aura Timing Clash (R-0043), judge v2 rules M1 to M8

Page `docs/ui/aura-timing-clash.html`, run `node scripts/mockjudge/run.mjs docs/ui/aura-timing-clash.html`, 44 frames (11 states x 4 devices).
Result after 1 fix round: **exit 0, 0 FAIL, 36 PASS, 8 UNKNOWN only (M6), 0 WARN.** Start: 44 FAIL.

## Marks used (all listed under Exemptions in audit.md)

| Mark | On | Why |
| --- | --- | --- |
| `data-layer` | the world backdrop `svg` (stand-in for the 3D arena, full frame, under the whole HUD) | It is a backdrop, not UI: it covers every control by design, so M1 reported about 259 lines per device. `data-layer` cleared it; `data-skip` was not needed (and would also hide the avatar name tags). |
| `data-layer` | the green tick badge on the completed set card (menu frames) | A status badge that straddles the card corner. It now sits beside the card (not inside), so M2 no longer counts it as card content. |
| `data-skip` | `div.topbar` (Roblox top bar annotation, 4 variants by word count) | Unchanged from before; an annotation, not UI. |

## Changes (old to new)

1. **M1 backdrop**: `data-layer` on the world svg. Also `pointer-events:none` (no effect on the audit, which forces it on; harmless).
2. **M1 chevrons**: three 14x14 icons with `margin-left:-6px` (6x14 overlaps) replaced by one 30x14 icon `data-icon="chevs"` holding three chevrons at the same 8 px pitch. Same look, same width (30), no overlap. Pill height stays 44.
3. **M1 plates (real defect)**: the result plate class `.plate.win` collided with the window class `.win` (`position:absolute`), so the winning plate left the flex row and was drawn on top of the other one (Missed over 7, 9 over 4, 2 over 11, icons over numerals). Renamed the plate variant to `.plate.won`; plates are now `flex:1` with an 8 px gap (was width `(w-8)/2` each, 348 px on the 750 phone, now the same 348).
4. **M2 (menu frames, FAIL 2 or 3 per frame, not in the brief's list)**: the "3/3" card contained the absolutely placed tick badge, which pulled the content 7 to 31 px off centre; the badge now sits in a wrapper next to the card. The `.card` border is 2 px top and 4 px bottom, so content read 1 to 1.25 px high on tablets: set cards got `padding-top:2px` (content moves 1 px down; card height 68 unchanged).
5. **M7 gaps**:
   - Gaps scale with the window zoom: each `.ui` now carries `--u: 1/zoom` (1, 0.8 on the 1.25 tablets) and every flex/grid gap and margin is `calc(Npx * var(--u))`, so the on-screen gap lands on the scale (8 px design = 10 px on screen on a tablet was the cause of every "10 px" finding; README: "snap each gap per window"). The gap scale was not widened and no `mockjudge-gap-scale` meta was added (the page does not use a 3 px grid).
   - Off-scale design gaps moved to the nearest scale value: score pill word to chevrons 6 to 8; chevron spacing 2 to none (one icon); plate icon/word/star 10 to 8; aura row (icon, number, chip) 6 to 8 (chip margin 4 stays, so number to chip reads 12); set card icon to label 2 to 4 (selected card 5, see below); slot label 6 to 8; crowd row 10 to 8 and 6 to 8; set bonus chip 3 to 4.
   - Tilted parts: the audit measures the tilted bounding box, which shrinks a drawn gap by about 1.1 to 1.4 px. Perfect ribbon (-3deg) gap 8 to 9.4 (reads 8), "Battle gear" tab (-2deg) gap 8 to 9.1 (reads 8), selected set card (-2deg) gap 4 to 5 (reads about 4).
   - Tray tall buttons use `8*u` px for both the gap and the width maths so the pair stays symmetric.

No text size, tap target size, colour or copy changed.

## Size and layout numbers that did change

- Tablets: gaps between siblings 8 to 6.4 design px (still 8 on screen), 12 to 9.6, 4 to 3.2.
- Aura row on the match screens: gaps 6 to 8 (phone landscape width used 274 of 300 px before, about 280 now).
- Set cards: content 1 px lower (padding-top 2).
- Score pill: word to chevrons 6 to 8 px, chevron block width unchanged (30), pill about 2 px wider.

## Remaining: UNKNOWN (not a failure)

M6 on "12 to go" (match-win) and "30 to go" (match-keep), all 4 devices: text colour #c2b8e2 with no outline sits over the world svg in the audit's stack, which it cannot read. Measured by hand against the console gradient stops (#2b1c4f, #1a1030, #0f0820): 8.1:1, 9.7:1, 10.5:1, so it passes. Making it measurable would need the 5 px outline class `.o` on that text (a visual change), which was not done.

## Open questions

1. Add the `.o` outline to the "to go" text so M6 can measure it (changes its look; every other text in the HUD has it), or keep UNKNOWN?
2. The mockup files are LF, not CRLF as CLAUDE.md says; kept as found.
