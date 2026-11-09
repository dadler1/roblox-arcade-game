# Card pack: Arcade follow-ups: words on the status icons, dimmed Brick Buddies wall, bigger Leave X, tablet allow-list, phone-upright bands with a purpose
Slug: ui-arcade-followups · Trends brief: current (review by 2026-12-31) · Date: 2026-11-08
Requirements: R-0041 (belongs to R-0033, arcade retro; reads R-0024)
Lane: UI · Product lane: ui · Risk: normal (see "Replay contract guard": if any guard below fails because of a change, the ticket becomes Risk high)

Source: the approved UI review `docs/reviews/ui-review-2026-11-07.md`, findings UI-37, UI-38, UI-39, UI-40 (Daniel approved the whole report on 2026-11-07: "Approve all, ticket fixes"; his UI-37 decision is below). Numbers: `docs/reviews/arcade-refresh-verify-2.md`, `docs/cards/arcade-polish-fieldsize.md`. Screens looked at: `docs/reviews/ui-review-2026-11-07/750x381-arcade-{brickbuddies,baskettoss,runescape}.jpg`, `401x778-arcade-snake.jpg`, and `docs/reviews/arcade-refresh-verify-2/401x778-{runescape,racers,baskettoss,bageltennis}-mid-closed.jpg`.
Mockup: `docs/ui/ui-arcade-followups.html` (18 frames, before and after, each with its own audit). Retro direction: `docs/ui/arcade-retro-style.md`, `docs/product/arcade-retro-rubric.md` A1 to A15, `docs/ui/arcade-hud-juice.html` and `.md`.

## Requirements covered
| Id | Daniel's words (verbatim, from the ledger) | Acceptance criterion and its check |
|---|---|---|
| R-0041 | "T8: arcade follow-ups after Daniel's own look (UI-37, 38, 39, 40) \| Daniel: I'd like you to do a thorough UI/UX review of each screen in the game and compile a report of the quality of the game's UI from an artistic perspective. Identify overlapping elements, objects that aren't centered, and anything other criteria used to judge UI/UX and anything that's wrong and document them thoroughly. Then, let me approve the report before you go and make appropriate fixes." (ledger flag `verbatim: false`: the first part is the PO's title; approval "Approve all, ticket fixes", 2026-11-07) | (1) "Status icons carry a word or an obvious number style, the Brick Buddies wall stripes are dimmed, and the drawn Leave X is near 44 px with its 45 px hit area kept". Check: ui-reviewer R12 on the 7 arcade games, 750x381; arcadelayout and gamelayout specs pass |
| R-0041 | same | (2) "Decided by Daniel 2026-11-07 (UI-37): the four tablet cells (77.5 to 84.4 percent field fill) and Run and Escape at 82.5 percent on 750x381 go on the allow-list; on phone portrait (401x778) the empty bands around the wide fields carry play space or purposeful content, not only art, without changing any rule or the replay contract". Check: screen share and field fill measured per game and device as in docs/reviews/arcade-refresh-verify-2.md; arcadelayout and gamelayout specs with the allow-list; Daniel's eyes on 401x778 |

R-0033 criteria that this ticket must not break (verbatim from the ledger, short): 2 "No round buttons or pills and no rectangle nested in a rectangle"; 5 no own-name box; 7 "no large region is empty ... side and corner areas carry purposeful content (cabinet art, hero art, how-to-play or high-score panel) without changing the play field or any rule"; 8 "side areas are calm (at most 3 bright foreground modules per side...)"; 10 one text size per type; 11 "Every element has a function: no decorative or duplicate elements"; 12 no overlap, on the pixel grid; 13 independent judge, every line 8 or more.

## Preferences and lessons applied
- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Arcade game UI is retro (Daniel, 2026-11-04).** Study classic arcade games (Pac-Man, Galaga, Pong, Donkey Kong): simple, charming, chunky pixel-style shapes, a small fixed palette, a different silhouette per component role, and nothing flat: every element pops (depth, motion or feedback) so it is fun to engage with; no round buttons or pills, no rectangle nested in a rectangle as the default panel. Lay screens out the way classic arcade games do (balanced negative space; do not line everything up along the top; do not crowd one place or leave the screen sparse). No player name-and-portrait box in game HUDs, especially single-player; the turn ring carries no face. Keep it simple. A screen must look complete: group HUD elements into one or two clusters, and never leave a large region empty so it looks like something is missing (fill side and corner areas with purposeful art or panels, not by changing the play field). Keep the focus on the centre play field: calm sides (few bright modules, the rest low-contrast bezel art); a side panel that crowds the screen is as wrong as an empty one. The game screen is the biggest part of the UI (full-bleed stage, HUD over it, as in Snack Drop); one text size per element type; every element has a function (no duplicates or decoration for its own sake); controls match the other elements (no one-off shapes). The model is Club Penguin's Thin Ice (`docs/ui/references/thin-ice-arcade-ui.jpg`): the cabinet is visible around the game so the player feels inside a machine, the game screen is about 90 percent of the view, one thin status strip on top and one thin strip at the bottom, one consistent style, pixel graphics in the game. The frame matches the station: a cabinet bezel for cabinet games, an air hockey table rim for Bagel Tennis (Daniel, 2026-11-04). Replaces the glossy sticker look for arcade games only; the venue and menus keep `hangout-ui-style` until Daniel says otherwise.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail, games share one art system, battle screen one decision per state; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.

Lessons rows by date and quote (`docs/quality-lessons.md`):
- 2026-11-04 "The UI elements are still sporadically laid out across the screen ... a ton of underutilized negative space to the point where it looks like eleme..." (the empty bands, UI-37).
- 2026-11-04 "The UI feels too congested on the left and right side of the screen to the point where it's distracting and the user's focus is taken away from the center of the screen." (at most 3 bright modules per side; plaques stay at 2 per column).
- 2026-11-04 "Snack drop is the best looking game UI so far ... I would like the game screen to be a bigger part of the UI. Also, having different sized texts for different UI elements of the same t..." (one text size: every new word is the Arcade 24).
- 2026-11-04 "The center of the screen is fine, but the UI elements feel incredibly congested and there is some overlap and misallignment between UI components." (9 px least gap, 3 px grid).
- 2026-11-04 "There is no need for a box that shows your own name and portrait ..." (Bagel Tennis plaques carry YOU and THEM, a paddle colour and a number, no name, no face).
- 2026-11-04 "the arcade games feel bland and look unprofessional, and the art is not consistent" (one plaque family, one key family).
- 2026-11-03 "this does not look like the mockup" (compare the built screens with the mockup render).
- 2026-11-02 overlap audit on every state.

## Design update of 2026-11-08 (judge v2 and Daniel's decisions; supersedes the numbers below)
The mockup `docs/ui/ui-arcade-followups.html` was rendered, fixed and judged with judge v2 on 2026-11-08 (`docs/reviews/ui-arcade-followups-judge-v2.md`; protocol `docs/product/judge-v2.md`; earlier old-judge log `docs/reviews/ui-arcade-followups-mockup-judge.md`). **Where this pack's numbers and the mockup differ, the mockup and the 'Pack changes needed' table at the end of the judge v2 log win** (16 px text, 44 px taps, the 9 px or 4/8/12/16/24 gap scale, labelled buttons). The measured audit (M1 to M8) passes on every frame; the judged lines and the questions that remain are listed in the log under 'gap to the anchor'. Questions in this pack's Verdict that Daniel has not answered are answered by the mockup's choice (the recommended option); he may change them when he looks at the mockup.
Decisions by Daniel, chat 2026-11-07 and 2026-11-08:
- The four tablet cells (77.5 to 84.4 percent field fill) and Run and Escape at 82.5 percent on 750x381 go on the allow-list; on phone portrait the empty bands carry play space or purposeful content (2026-11-07).
- **Keep the words on the status icons and the single goal cell** on Run and Escape and Racers 401x778 (judges read them as filler under A10; Daniel's rule 'children understand without reading' wins; the duplicates of the pads and the Leave X are already gone from the mockup). The arcade rubric is not calibrated for judge v2, so its A-line results are advisory; the measured audit is the gate.
- The measured defects the audit found were fixed in the mockup (cream X on the red key contrast, teal pads, a pad label 1.5 px low).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-08 |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-08 (designs approved in chat: "Approve, start T4"; mockups judged with judge v2, Daniel's decisions in the Design update section) |
| Judge run on the mockup (PO: independent Haiku on `docs/ui/ui-arcade-followups.html` renders, rubric A1 to A15, before the build) | [ ] |
| Built (commit hash) | [x] 160cabb, fdc4585 (2026-11-08; offline only, no Studio; note `docs/reviews/ui-arcade-followups-build.md`) |
| Code review (docs/reviews/ui-arcade-followups-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (ui-reviewer, contact sheet 4 devices, compare with the mockup, R12) | [ ] |
| Re-judge on the built screens (PO, rubric A1 to A15) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Replay contract guard (why Risk is normal)
Snake, Snack Drop, Run and Escape, Basket Toss and Mountain Racers run on the client and the server replays them from a seed to decide the payout. **No send, step, seed marker or score literal may change.** The edits here are HUD and band drawing and the position and size of on-screen controls; a control keeps calling the same handlers (a held pad still sets and clears the same input; the Basket Toss meter reads the same value the in-field meter reads). Guards that must stay green and unchanged: `tests/specs/replaycontract.spec.luau` (the marker lines of each `Games/*.luau`: Sim requires, every send, payloads; run `lune run tests/run replaycontract`), `tests/specs/arcadescore.spec.luau`, `tests/specs/arcadescore3d.spec.luau`. If a marker line of a Games file has to change, or any of the three specs needs an updated value, stop: the ticket is Risk high (code-reviewer on Opus, re-review, PO decision), and the checksum is not "refreshed" by the builder. `Config.ArcadeHud` is not hashed by the contract; keep new constants there and add nothing to the Sim or payout tables.

## Decision of Daniel already taken (2026-11-07, UI-37)
Accept the four tablet cells (Basket Toss 82.8, Run and Escape 77.5, Mountain Racers 82.1, Brick Buddies 84.4 percent field fill on 1375x1032) and Run and Escape at 82.5 percent on 750x381 as allow-listed; fill the phone-portrait bands.

## Design

### D1. The allow-list (UI-37, decided)
The allow-list is one table, `ALLOW` in `tests/specs/arcadelayout.spec.luau` (about line 374). It is not in `Config` (`Config.ArcadeHud` holds only `FieldFillMin` and `ScreenShareMin`, 0.85), and `gamelayout.spec` has none. Change: (a) each of the four `@wide` entries gets `decided = "Daniel, 2026-11-07"`; (b) add `["RunEscape@short"] = { floor = 0.82, decided = ..., why = "designed phone layout: 453x255 in 708x311 (82.5%)" }`; (c) the guard no longer skips `mode == "short"`: field fill is checked on 750x381 for every game (the other six are 87.4 to 100, so only Run and Escape needs the entry); (d) the mutation check and the "entry names a real cell under the target" check include `short`. Leave a comment in `Config.ArcadeHud` next to `FieldFillMin` pointing at the table. No field changes: all 28 cells keep the verify-2 numbers (table at the bottom of the mockup).

### D2. Words on the status icons (UI-38)
Rule, one function in `ArcadeLayout` (pure, spec-tested): **no stat is ever an icon alone.** Words come from `GameCopy` (new keys: SCORE, TIME, BEST, COMBO, LIVES, PLACE, SPEED; existing: JUMP, BLAST, AIM, HOLD, SHOOT, FIRST TO n). Each is drawn in the one Arcade 24 size (18 px a letter, `Config.ArcadeHud.TextSize`; the arcadescreens "one text size" spec stays).
| Where | Style | Widths (px) |
|---|---|---|
| A full strip with room for 9 px gaps (750x381 top bars; every bar on the tablet and tablet upright) | icon + word + number | SCORE 3 digits 180, TIME 2 digits 144 |
| A full strip on the phone upright (screen 387 wide) | word + number (the icon is dropped, never the word) | SCORE 153, TIME 117, COMBO 135, BEST 135, PLACE 117, SPEED 153 |
| Side-column tabs on 750x381 (Basket Toss, Run and Escape, Mountain Racers bottom tabs; the field is 3 px from them so the tab cannot widen) | tab unchanged; the word is a **decal** on the stage right above its tab (COMBO 90 wide at x 6, BEST 72 wide right-aligned), Steel colour, 3 px above the tab | no tab width changes |
| Snake and Brick Buddies on 750x381 (tabs capped at 201 and 150 px by the field) | the stat becomes a **plaque** in the side column: the Brick Buddies plaque (114x66, label over number, lip in the stat colour) generalised from `BrickHud.plaqueAt` to 4 slots: Snake left SCORE, right COMBO; Brick left LEVEL over LIVES, right BRICKS over COMBO (heart and flame get a word and keep their icon). Snake keeps BEST in its tab with a decal. The top-left tab of both is removed | plaque 114x66, 12 px between two |
| Pads (UI-38 "bolt in Run and Escape") | the pad names itself: BLAST, JUMP, LEFT, RIGHT, MOVE. On 750x381 under the pad (3 px gap, pads move up to y 149 so the word, the COMBO or BEST decal and the tab stack with 9 px gaps); on the upright phone the key is large (D4) with the icon over the word | |
| Course progress (car, dashed track, flag) | stays a drawn pictogram: a child reads it without a word (listed as the one exception) | |
| Mountain Racers place | trophy + digit becomes PLACE 1 (full strips) | |
Bagel Tennis keeps its paddle-and-number tabs on 750x381 (the paddle colour is the label; unchanged by Daniel's earlier approval). Brick Buddies' show rules (`BrickHud.tabs`: heart from 2 balls or a streak, flame from `Streak.ShowFrom`) carry over to the LIVES and COMBO plaques (they fade in and out, they do not shift anything).

### D3. Brick Buddies wall (UI-39)
The rainbow wall stays as the stage but is dimmed: an op `dim` in `ArcadeScenery` (a Void rectangle over the wall outside the field at `Config.ArcadeHud.WallDim = 0.60` opacity), built once per side column and for the bands on the upright phone, not under the plaques, not over the field. Criterion: the brightest wall stripe is no brighter than 45 percent of the field's brick colours, so the field is the brightest thing (A7); the bevel and the plaque lips stay full colour. Instance count stays under `StageBudget` 600.

### D4. Leave X (UI-40)
`Key` goes from 33 to 42 px (14 AP): the drawn keycap is a rectangles-only build (up, hover, pressed, same family as the pads, 3 AP skirt, hard shadow), because the sheet sprite is 33 px and scaling it 1.27 times would blur it; no new upload. It hangs 3 px into the frame's top body (y = -3) so it fits the 39 px strip and never lies on the field (the Basket Toss bar sits flush on the field). The hit area stays 45 px (`KeyHit`; `ArcadeLayout.hitSize` still grows it on a scaled-down stage), centred on the key, so it is 1.5 px larger each side. The right top tab widens by 9 px (45 to 54); chip slots follow (`tournamentchip` and the chip checks in `arcadelayout`). "Sure?" and the confirm flow are unchanged.

### D5. Phone portrait 401x778 and tablet upright (UI-37): bands carry play space or a purpose
Fields do not change (width-limited at 384 of 387 px). The screen is 387x684; bars 39; the room above (marquee) and below (deck) the field is now content, not art. Per game (before: marquee art + sprite row + small pads; after):
| Game (field) | Marquee | Deck | Purposeful share of marquee + deck |
|---|---|---|---|
| Run and Escape (384x216 at y 213) | title sign 330x54 + how-to row: three cells 117x60 (JUMP, BLAST, EXIT: the intro card pictograms, kept on screen) | two thumb keys 183x120 at y 513 (BLAST, JUMP; icon over word); coin door art above | 20.2 to 54.9% |
| Mountain Racers (384x240 at y 201) | sign + cells STEER, BOOST, FINISH | two keys 183x111 at y 522 (LEFT, RIGHT); gauges stay art | 21.5 to 56.1% |
| Basket Toss (384x231 at y 240) | sign + cells AIM, HOLD, SHOOT | POWER meter plate 369x96 at y 510, 12 segments drawn wide under the thumb (the game's own count; the in-field meter is hidden on this layout only; same value) | 12.3 to 51.2% |
| Bagel Tennis (table, 384x240 at y 234) | title printed on the table + cell FIRST TO 3 | two scoreboard plaques 183x96 (cyan paddle YOU, red paddle THEM, big number); the two corner tabs go on this layout | 8.4 to 41.3% |
| Snake (384x384 at y 162) | sign + fruit row (unchanged) | three cells SWIPE, EAT, AVOID (new copy EAT, AVOID; replaces the unlabelled joystick glyph and the two squares) | 20.7 to 45.3% |
| Brick Buddies (384x288) | unchanged: LEVEL plaque in the wall above | BRICKS plaque below; LIVES and COMBO in the top bar as words | unchanged, stripes dimmed (D3) |
| Snack Drop | unchanged (full-bleed, shelves under the arena) | | n/a |
The same components apply to the tablet upright (1032x1317) at the sizes its bands allow (keys 183 wide up to 240, plaque and cells as above); the tablet sideways cells are accepted as they are. New constants in `Config.ArcadeHud`: `Words`, `WallDim`, `KeyDraw = 42`, `Band = { CellW = 117, CellH = 60, KeyH = 120, KeyGap = 9, MeterH = 96, PurposeMin = 0.40 }`.

### Numbers that must hold
- Every field rectangle, `screenShare` and `fieldFill` in all 28 cells equal the verify-2 table to the printed digit; the lit screen stays 88.6 to 97.5 percent.
- Leave: drawn 42 px or more (target "near 44"), hit 45 px or more, hit contains the key, 6 px or more clear of the chip and every stat; the chip slot still exists where it did.
- Every HUD element on the 3 px grid (the 750x381 screen is 311 px tall, so its edge elements sit on 311 minus a multiple of 3: the mockup's audit lists those; the layout spec measures from the strip, as today), least gap 9 px between any two HUD elements (the one pair gap is a pad to its own word, 3 px), nothing off the screen, 0 overlaps on the 7 games on 4 devices.
- Hit areas 44 px or more for every control, including the new big keys (183x111 to 183x120).
- Purposeful share of marquee plus deck on 401x778 at least `PurposeMin` 0.40 for Run and Escape, Mountain Racers, Basket Toss, Bagel Tennis and Snake (computed in the layout from the panel rectangles; the mockup gets 54.9, 56.1, 51.2, 41.3 and 45.3).
- Text: only the Arcade 24 size (`arcadescreens` size scan); no new rounded shape (no UICorner, UIStroke, pill).
- Per side column on 750x381: at most 3 bright modules (plaque, plaque, tab).

### No-overlap table (mockup audit, 0 overlaps in all 18 frames, measured in the browser pane by script)
| Frame | Items checked | Result |
|---|---|---|
| 750x381 Basket Toss, Run and Escape (after) | strips, stats, decals, pads, pad words, key, field | 0 overlaps; least gap 96 and 72 px (pad pairs excluded) |
| 750x381 Snake, Brick Buddies (after) | plaques, tabs, key, field | 0; least gap 81 and 12 px |
| 401x778 Run and Escape, Racers, Basket Toss, Bagel, Snake (after) | strips, stats, plate, cells, keys, meter, plaques | 0; least gap 9 px in each |
Not seen by eye: the browser pane's screenshots came out unreadable (about 387 px wide), so the mockup was checked by DOM and script measurement only (no text overflow, nothing outside its frame, no JS error). The PO's judge and Daniel's eyes are the first look at it: list that step before the build.

## Files this ticket will touch
- `src/shared/ArcadeLayout.luau` (key size, stat word rule, plaque slots, band panels, pad positions), `src/shared/ArcadeScenery.luau` (`dim` op, band content), `src/shared/BrickHud.luau` (four plaque slots)
- `src/shared/Config.luau` (`Config.ArcadeHud` keys only; shared file, claim it), `src/shared/GameCopy.luau` (new words; shared file)
- `src/client/ArcadeShell.luau`, `src/client/ArcadeStage.luau`, `src/client/GameHud.luau` (stat words, drawn Leave key, big keys, plaques, deck panels)
- `src/client/Games/{Snake,BrickBuddies,RunEscape,BasketToss,MountainRacers,SpellVolley}.luau`: placement of pads, meter and score plaques only; **no marker line of `replaycontract` may change**
- `tests/specs/arcadelayout.spec.luau` (allow-list, key, bands, share), `arcadescreens.spec.luau`, `gamelayout.spec.luau`, `tournamentchip.spec.luau` if the chip slot moves; `docs/ui/arcade-hud-juice.md` (record sections 2, 4, 9 changes)

## Acceptance criteria
- [ ] [ui] **R-0041 (1)** Every stat on 7 games, 4 devices carries a word (SCORE, TIME, BEST, COMBO, LIVES, PLACE, SPEED) or is the course-progress pictogram; none is an icon alone; every pad carries its word (BLAST, JUMP, LEFT, RIGHT, MOVE).
- [ ] [ui] **R-0041 (1)** Brick Buddies wall stripes dimmed by `WallDim`; the field is the brightest region; plaques stay full colour.
- [ ] [ui] **R-0041 (1)** The Leave X is drawn 42 px (near 44), the hit area is 45 px and contains it; no overlap with the chip, stats or field.
- [ ] [spec] **R-0041 (2)** The allow-list holds the four tablet cells and `RunEscape@short`, each marked with Daniel's decision; the guard checks 750x381; a halved field still fails it.
- [ ] [ui] **R-0041 (2)** On 401x778 the bands of Run and Escape, Mountain Racers, Basket Toss, Bagel Tennis and Snake carry controls or how-to content (D5), share at least 0.40, same inputs; Daniel's eyes on 401x778.
- [ ] [spec] **R-0041 (2)** All 28 cells keep their verify-2 field fill and screen share; fields unchanged.
- [ ] [spec] Replay contract untouched: `replaycontract`, `arcadescore`, `arcadescore3d` unchanged and green.
- [ ] [ui] No overlap (audit 0), 3 px grid, hit areas 44 px or more, one text size, no round shape, at most 3 bright modules per side (R-0033 8, 10, 12).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| Every stat and pad carries a word; none icon-only | L1 | `lune run tests/run arcadelayout` and `arcadescreens` (new: word rule per game and device, widths fit with 9 px gaps) | `scripts/check.sh` output | todo |
| Wall stripes dimmed, outside field and plaques, under `StageBudget` | L1 | `arcadelayout` / `arcadescreens` (the `dim` op rectangles) | check output | todo |
| Leave drawn 42, hit 45 containing it, clear of chip and stats | L1 | `arcadelayout` (leave, hit, chip on 5 devices), `tournamentchip` | check output | todo |
| Allow-list entries, `RunEscape@short`, guard on short, mutation fails | L1 | `arcadelayout` (field fill and screen share per game and device, 28 cells) | check output | todo |
| Bands carry content, share at least 0.40, inside screen, off the field | L1 | `arcadelayout` (band panels), `gamelayout` | check output | todo |
| 28 cells unchanged | L1 | `arcadelayout` (numbers pinned to verify-2) | check output | todo |
| Replay contract untouched | L1 | `lune run tests/run replaycontract`, `arcadescore`, `arcadescore3d`; `git diff` shows no marker line changed | check output | todo |
| One text size, no round shape | L1 | `arcadescreens` scans | check output | todo |
| Nothing overlaps, hit areas 44 px, new states idle/hover/pressed | L4 | Studio device matrix: 750x381, 401x778, 1375x1032, 1032x1375, 7 games, overlap audit (`overlap-audit.luau`, `uicheck`), `measure-ui.luau` | `docs/reviews/ui-arcade-followups/` | todo |
| Looks like the mockup; words readable; bands read as complete | L4 | `ui-reviewer` contact sheet, compare against `docs/ui/ui-arcade-followups.html` render, R12 | `docs/reviews/ui-arcade-followups-ui.md` | todo |
| Judge A1 to A15, every line 8 or more | PO step | independent Haiku on mockup renders (before build) and on built captures (after) | `docs/reviews/arcade-retro-judge-<round>.md` | todo |
| Daniel's eyes on 401x778 and 750x381 | manual | Daniel in chat | ledger note | todo |
| Scored rounds still match (Snake, Snack Drop, Run and Escape) | L4 | the verify-1 `score-compare` harness, if Studio allows HTTP | `docs/reviews/ui-arcade-followups/` | todo |

## Hand-off
- Done: `160cabb` allow-list (four tablet cells and `RunEscape@short`, each with `decided`; the guard checks 750x381). `fdc4585` words on every stat (bar, decal or plaque), 42 px Leave key in a 48 px tab, dimmed Brick wall, pads that name themselves (111 x 84 beside the field, 180 x 102 thumb keys in the deck), phone-upright bands (title plate, how-to cells, wide POWER meter, Bagel scoreboards, share 48 to 54 percent), 28 cells pinned to verify-2. Replay-contract specs pass untouched.
- Unverified: every drawn part in the engine (keys, X, decals, plaques, cells, meter, veil), contact sheets on 4 devices, compare with the mockup, the judge re-run, Daniel's eyes on 401x778, `score-compare`. Closes with the ui-reviewer (Studio) and verifier lanes.
- Files held: none, released (see the claims table).
- Next session needs: `docs/reviews/ui-arcade-followups-build.md` (decisions 1 to 7 and the mutation list); code review (Sonnet is enough: Risk normal, no replay line changed: confirm with `git diff 3bc3bde..HEAD -- tests/specs/replaycontract.spec.luau tests/specs/arcadescore.spec.luau tests/specs/arcadescore3d.spec.luau`, empty).
- Outstanding items: Snack Drop phone-upright tournament chip slot; Basket Toss deck-meter sweet-spot hint; Studio pass incl. `WordW`; rubric A10 versus R-0041; tablet-upright sizes for cells and keys (names in the build note; the PO logs the cards).

## Verdict
**Needs decisions** (four questions, recommendations given). Three things Daniel most needs to know: (1) the words cost the icon on the phone upright (strips there are 387 px wide, so SCORE 123 and TIME 73 fit only as words) and Snake and Brick Buddies on 750x381 move their stats into side plaques; (2) the phone-upright bands now carry controls and how-to cells, but the fields stay the same size (they are width-limited), so the judge may still call the fields small; (3) nothing here touches a send, step, seed or score, with `replaycontract`, `arcadescore` and `arcadescore3d` as guards, and the mockup was measured by script, not seen by eye.

Questions for Daniel:
1. Words on the strips: word plus number with the icon only where it fits (recommended), or words everywhere with no icons at all?
2. Bagel Tennis scoreboard plaques carry the words YOU and THEM on the phone upright (the 2026-11-04 rule bans a name-and-portrait box; a one-word side label is not one): accept (recommended), or leave the paddle colour alone as the label?
3. Basket Toss: hide the in-field POWER meter on phone upright and show the wide one in the deck (recommended), or keep both?
4. Leave X 42 px hanging 3 px into the frame top (recommended), or 39 px flush in the strip (smaller change, farther from 44)?
