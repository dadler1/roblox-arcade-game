# Card pack: Board games join the arcade family (Checkers, Four in a Row, Mancala; UI-32, 33, 34, 36)
Slug: ui-board-games-arcade-family · Trends brief: n/a (UI review ticket; `docs/trends/card-pipeline.md` header not re-read for a visual-only card) · Date: 2026-11-08
Requirements: R-0040
Lane: UI · Product lane: ui · Risk: normal (no DataService, ShopService, ProcessReceipt, Net remote, payout or Robux code; server rules, turn logic and `TurnGame` do not change)
Source: the approved UI review `docs/reviews/ui-review-2026-11-07.md` (rows UI-32, UI-33, UI-34, UI-36; Daniel approved the whole report on 2026-11-07, "Approve all, ticket fixes"). Screenshots read: `docs/reviews/ui-review-2026-11-07/750x381-fourinrow.jpg`, `1375x1032-mancala.jpg`, `1032x1375-checkers.jpg`, `401x778-checkers.jpg` (also present: `750x381-checkers.jpg`, `750x381-mancala.jpg`). Retro direction read: `docs/ui/arcade-retro-style.md` (rules 2 to 8, palette), `docs/product/arcade-retro-rubric.md` (A1 to A15), `docs/ui/references/thin-ice-arcade-ui.jpg`, `docs/ui/arcade-hud-juice.html` (the arcade mockup's palette and grid).

**Order: this ticket must run after `ui-fix-sizes-and-overflows`** (R-0035, R-0036). That ticket fixes the 44 px targets (Mancala store pits, Checkers Leave), the Checkers `Tile41` clip and the `IntendedOverlap` marks in `GameShell.luau`, `Games/Checkers.luau`, `Games/FourInRow.luau`, `Games/Mancala.luau` and `GameLayout.luau`. This ticket rebuilds the same frame around them, so building it first would conflict and repeat the work. Both also share `Menus.luau`-free files only through `GameShell.luau`; no claim overlap once that ticket has committed and released.

## Requirements covered
| Id | Daniel's words (verbatim from the ledger) | Acceptance criterion and its check |
|---|---|---|
| R-0040 | "T7: board games join the arcade family (UI-32, 33, 34, 36) \| Daniel: I'd like you to do a thorough UI/UX review of each screen in the game and compile a report of the quality of the game's UI from an artistic perspective. Identify overlapping elements, objects that aren't centered, and anything other criteria used to judge UI/UX and anything that's wrong and document them thoroughly. Then, let me approve the report before you go and make appropriate fixes." Source: chat 2026-11-07; Daniel approved the whole report 2026-11-07 ("Approve all, ticket fixes"). Decision in the ledger notes (UI-34): "Decided by Daniel 2026-11-07 (UI-34): his 2026-11-04 rule applies to board games too, remove the boxes and the ring face." | (1) "Checkers, Four in a Row and Mancala have the arcade-family frame, a balanced layout with no panel touching the screen bottom, and the panel stays inside the area the engine touch controls leave free". Check: "ui-reviewer R7, R4 on the contact sheet at 4 devices; docs/product/arcade-retro-rubric.md lines A1 to A15 where they apply; Daniel's eyes". (2) "Board games show no name-and-portrait box and no face in the turn ring (Daniel, 2026-11-07: yes, remove them); in a 2-player board game the opponent's name stays as plain text". Check: "Grep of src/client/GameShell.luau and Games/Checkers, FourInRow, Mancala for the portrait box and ring face returns none; ui-reviewer R4, R7 on the contact sheet". |

Review findings served: UI-32 (750x381, Major: panel runs to the bottom edge, the board 4 px from it, left rail with an empty gap, right rail holding only "Tap a piece", about half the screen is rails), UI-33 (all devices, Major: flat navy and brown rectangles with cards in rails, no cabinet, no depth, no feedback, unlike the arcade shell), UI-34 (all, Minor: name-and-portrait boxes and a face in the turn ring remain; decided by Daniel), UI-36 (tablets, Minor: portrait board fills about half the panel width; landscape Mancala has the engine thumbstick and jump button over the panel's bottom corners).

## Preferences and lessons applied
Brief slice (pasted from `docs/product/preferences/ui.md`, lines 5 to 16):

- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Arcade game UI is retro (Daniel, 2026-11-04).** Study classic arcade games (Pac-Man, Galaga, Pong, Donkey Kong): simple, charming, chunky pixel-style shapes, a small fixed palette, a different silhouette per component role, and nothing flat: every element pops (depth, motion or feedback) so it is fun to engage with; no round buttons or pills, no rectangle nested in a rectangle as the default panel. Lay screens out the way classic arcade games do (balanced negative space; do not line everything up along the top; do not crowd one place or leave the screen sparse). No player name-and-portrait box in game HUDs, especially single-player; the turn ring carries no face. Keep it simple. A screen must look complete: group HUD elements into one or two clusters, and never leave a large region empty so it looks like something is missing (fill side and corner areas with purposeful art or panels, not by changing the play field). Keep the focus on the centre play field: calm sides (few bright modules, the rest low-contrast bezel art); a side panel that crowds the screen is as wrong as an empty one. The game screen is the biggest part of the UI (full-bleed stage, HUD over it, as in Snack Drop); one text size per element type; every element has a function (no duplicates or decoration for its own sake); controls match the other elements (no one-off shapes). The model is Club Penguin's Thin Ice (`docs/ui/references/thin-ice-arcade-ui.jpg`): the cabinet is visible around the game so the player feels inside a machine, the game screen is about 90 percent of the view, one thin status strip on top and one thin strip at the bottom, one consistent style, pixel graphics in the game. The frame matches the station: a cabinet bezel for cabinet games, an air hockey table rim for Bagel Tennis (Daniel, 2026-11-04). Replaces the glossy sticker look for arcade games only; the venue and menus keep `hangout-ui-style` until Daniel says otherwise.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail, games share one art system, battle screen one decision per state; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.

Lessons (by date and quote):
- 2026-11-04 "no need for a box that shows your own name and portrait ... don't line up all of the buttons ... at the top ... Refer to existing retro games ... negative space ... turn ring doesn't need a little face ... keep the UI simple" (the 2026-11-07 decision extends it to board games: no boxes, no ring face, opponent name as plain text).
- 2026-11-04 "[v4] spacing a lot better, but the UI feels too congested on the left and right side ... distracting and the user's focus is taken away from the center of the screen" (calm sides, the board is the one bright thing).
- 2026-11-04 "different sized texts for different UI elements of the same type feels off-putting" and "I would like the game screen to be a bigger part of the UI" (one 24 px text size; the board fills 86 to 96 percent of the shorter side on every device).
- 2026-11-04 "still sporadically laid out ... doesn't look complete" (no large empty region: calm table art fills, clusters are grouped).
- 2026-11-02 "in a couple of the UI screens ... a lot of the UI elements were overlapping each other in weird and unpredictable ways. That made it look extremely unprofessional and untouched up" (no-overlap table below; the audit reads 0).
- 2026-11-01 "The arcade machines and assets still look like basic polygons, this doesn't look like a professional Roblox game" (the frame must reach the arcade's bar; a flat panel does not).
- 2026-11-04 (rules row) "All arcade games share one art system and one shell" (the table reuses the shell's kit, not a second one).
- 2026-11-02 "Ask for approvals in the chat" (the questions in the Verdict go to Daniel in chat, and his answers are recorded here).

## Design update of 2026-11-08 (judge v2 and Daniel's decisions; supersedes the numbers below)
The mockup `docs/ui/ui-board-games-arcade-family.html` was rendered, fixed and judged with judge v2 on 2026-11-08 (`docs/reviews/ui-board-games-arcade-family-judge-v2.md`; protocol `docs/product/judge-v2.md`; earlier old-judge log `docs/reviews/ui-board-games-arcade-family-mockup-judge.md`). **Where this pack's numbers and the mockup differ, the mockup and the 'Pack changes needed' table at the end of the judge v2 log win** (16 px text, 44 px taps, the 9 px or 4/8/12/16/24 gap scale, labelled buttons). The measured audit (M1 to M8) passes on every frame; the judged lines and the questions that remain are listed in the log under 'gap to the anchor'. Questions in this pack's Verdict that Daniel has not answered are answered by the mockup's choice (the recommended option); he may change them when he looks at the mockup.
Decisions by Daniel, chat 2026-11-07 and 2026-11-08:
- The name-and-portrait boxes and the face in the turn ring are removed in board games (2026-11-07); the opponent name stays as plain text.
- **Art is drawn in code**: table props (not only piece trays), carved Mancala pits, glossy pads and keys, board bevels, built from code shapes in the build ticket (the judge's remaining defects are H5 flat Mancala pits and the opponent's-turn Done pad, and H10 the Mancala bottom panels: fix those with this art). No outside assets.
- Added copy in the mockup stays: `DONE`, `LEAVE`, `18s`, `THEIR TURN`, `PLEASE WAIT`.
- This ticket runs after `ui-fix-sizes-and-overflows` (done) and `ui-wave1-followups` (done: the board games' tournament chip slot is already in `GameLayout`).

## Status
| Step | Done |
|---|---|
| Designed (this pack, with mockup `docs/ui/ui-board-games-arcade-family.html`) | [x] 2026-11-08 |
| Mockup rendered and judged (PO renders the HTML at 100 percent zoom on four devices, runs the independent judge on rubric A1 to A15 where they apply, writes the report; the author could not render it: no browser tool in this session) | [ ] |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-08 (designs approved in chat: "Approve, start T4"; mockups judged with judge v2, Daniel's decisions in the Design update section) |
| Built (commit hash; after `ui-fix-sizes-and-overflows`) | [x] 36ba978 (2026-11-08, offline only; Studio rows are the verifier's) |
| Code review (docs/reviews/ui-board-games-arcade-family-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (contact sheet, 750x381, 401x778, 1375x1032, 1032x1375, three games, both turn states; rubric R1 to R10 and A1 to A15 where they apply) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/client/GameShell.luau` (route the three board games to the table shell; delete the cafe-table card, rail, ring-with-face, `UI.tableBezel` panel and `GameArt.cabinet` wood path for boards; seven arcade games already return early, they do not change)
- new `src/client/TableShell.luau` or a `table` branch in `src/client/ArcadeShell.luau` (builder's choice, one only; keeps the shell API `setTurn`, `setFooter`, `setStatus`, `contextButton`, `body`, `destroy`; `ArcadeShell` today has no-op `setFooter` and `contextButton`, so boards need a real hint line and a Done pad). Check `git ls-files src/client | grep -i table` before creating the file.
- `src/client/Games/Checkers.luau`, `src/client/Games/FourInRow.luau`, `src/client/Games/Mancala.luau` (board art sized to the new field; hint and Done go through the shell; no rule or input change)
- `src/shared/GameLayout.luau` and/or a new pure `src/shared/TableLayout.luau` (rectangles for the table shell per device; Lune-testable; reuses `ArcadeLayout.bands`, `designFor`, `intersects` where they fit); `GameLayout.GAMES` board rows (`short/narrow/wide`, `hintShort`) and `GameLayout.MinPlay` board rows change to the sizes below
- `src/shared/Config.luau` (a `Config.ArcadeHud.Table` block: `Rim = 6`, `NotchLeft`, `NotchRight`, `PhoneBottomBand = 150`, `TabletBottomBand = 210`, `PlaqueMin = 63`; the board sizes live with `GameLayout.MinPlay`; one place for every number)
- `src/client/GameHud.luau` only if a text helper or a rim image is needed (prefer no change)
- `src/client/ArcadeStage.luau` (a `Table` scene: cafe floor tiles behind the notched corners) if the builder reuses the stage; otherwise the floor is drawn in `TableShell`
- `src/shared/GameCopy.luau` (hint lines in upper case words that fit: "TAP A PIECE, THEN A SQUARE", "TAP A COLUMN TO DROP", "PICK A PIT"; the player-card strings are removed)
- Specs: `tests/specs/gamelayout.spec.luau`, `tests/specs/arcadelayout.spec.luau` (kept green), a new `tests/specs/tablelayout.spec.luau`
- No claim on `src/server/`, `src/shared/Rules/`, `Games/TurnGame` (server), `Net`, `DataService`, `Catalog`, `Icons.luau`.

## Design (numbers that must hold)
Mockup: `docs/ui/ui-board-games-arcade-family.html` (12 frames, all numbers below drawn to scale, with a built-in self-audit per frame; the Turn button flips your turn and Sam's). Known audit flag in the mockup as written: on 401x778 Four in a Row the plaque sits 3 px below the Leave hit area (least gap 3, needs 9); fix is `top0 = 57` instead of `51` in `layout()`, which also keeps Checkers exact (`lim - top0 = 513 = group height`). The PO fixes it when rendering.

**What to reuse and why.** A board game is a table, not a cabinet. Reuse from the arcade kit: `ArcadeShell`'s structure (full-view panel, stage behind, field in the middle, frame over it, `GameStage.make` with `backdrop`, `ArcadeLayout.designFor` for the design size), `GameHud.keycap` (Leave 33 with a 45 hit, Done as the 105x60 pad), `GameHud.turnRing` (square, 12 square bulbs, seconds inside, `RingRedAt = 3`), `GameHud.text`/`UIArcade` for the one text size, `ArcadePalette` (16 colours only, 8 per screen), `Config.ArcadeHud` (`TextSize 24`, `Gap 9`, `Inset 6`, `Edge 3`, `Key 33`, `KeyHit 45`, `BandMin 60`, `FieldFillMin 0.85`, `PressDrop`), `ArcadeLayout.bands` (a plaque only where 63 px or more is spare). Do not reuse: the station frame pictures and stripes (cabinet bezels; the nearest, `frameTable`, is an air hockey rim with goal slots and belongs to Bagel Tennis), `ArcadeStage` station interiors, move pads, the intro card (board games keep their brass plate intro). New: a wooden table rim drawn in code from palette rectangles (Brown, Peach, Void; stepped 2-AP, 6 px), a Night felt with low-contrast stripes, and the cafe floor behind it. Silhouettes per role: table rim (stepped), board (lit field with a 3 px Peach lip and a 3 px Void shadow), turn ring (square), keys (square keycaps), words (plain text). No `UICorner`, no `UIStroke`, no round shapes, no card, no portrait, no face.

**Elements (the same on every device; only the arrangement changes).**
- Turn cluster: the turn ring (51 px, the mover's colour behind the seconds: Red for seat 1, Blue for seat 2) and the words "YOUR TURN" or "SAM'S TURN". Plain text; no "You" tag, no avatar.
- Opponent name as plain text ("SAM" in side layouts, "VS SAM" in the upright strip), at most 7 characters on 750x381 Mancala, 10 elsewhere, truncated with "..." (`GameCopy.cardName`). Your own name is not shown. A solo or waiting state shows no name.
- Leave: the 33 px keycap with its 45 px hit (two taps as today).
- Hint line: plain text, two lines, upper case, 24 px Arcade font, Steel colour; Checkers also has Done (a 105x60 pad with a drawn tick) while a multi-jump can end.
- Plaque with the game's name, only where 63 px or more is spare (upright layouts: Four in a Row and Mancala on both uprights); otherwise no game name is shown (the player chose the table).
- Seconds, the lit bulbs and Leave's confirm bar behave as today; reduced motion holds the lit frame; the ring's bulbs step at 1.25 Hz or less (`Config.ArcadeHud.IntroBulbHz`).

**Per device.** Safe area is the screen less the 58 px top bar; the table frame is the whole safe area (rim 6 px), as the arcade frame is. Every number is a multiple of 3. Coordinates are from the safe area's top-left.

| Device (screen, safe) | Arrangement | Checkers | Four in a Row | Mancala |
|---|---|---|---|---|
| 750x381 (750x323) | Side columns. Board centred (x and y). Left column: turn ring at (12,12) 51x51, turn words at (12,72), opponent name at (12, 287). Right column: Leave keycap at (705,12) with its hit at (699,6) 45x45; hint at the bottom right (Checkers: hint at y 194, Done pad 105x60 at (633,251)). 12 px between board and any text. | 288x288 (cell 36) at (231,18); was 307x307 | 336x288 (cell 48) at (207,18); was 358x307 | 512x288 (pit 64 wide) at (119,18); was 454x252, grows |
| 401x778 (401x720) | Column: top strip 6..45 (opponent "VS SAM" left at (12,15), Leave at (356,9)); turn band (ring at x 12 and "YOUR TURN" at x 72); board centred; deck (hint left, Done right at x 284); the bottom 150 px (y 570 to 720) is table-edge art only, nothing interactive, under the engine's thumbstick and jump. Plaque only where spare height is 63 or more. Group height 63+3+board+3+60 centred between y 57 and y 570. | 384x384 (cell 48), x 8 | 378x324 (cell 54), x 12 | 384x216 (pit 48 wide), x 8; plaque 60 high above the turn band |
| 1375x1032 (1375x974) | Side columns as 750x381 with pad 24; the table is notched at both bottom corners round the engine zones, so the left column's lower items sit mid-height: opponent name at (24,525); right column: Leave at (1318,24), hint at y 450 (Checkers, Done at (1246,507)) or y 525. | 912x912 (cell 114), x 232 | 882x756 (cell 126), x 247 | 1008x504 (pit 126 wide), x 184 |
| 1032x1375 (1032x1317) | Column as 401x778 with pad 24 and board bands as the table of numbers; notched bottom corners; deck above y 1107; calm table art below the deck (at least 210 px at the bottom). Plaque 60 high (Four in a Row) or 150 high (Mancala) where the room is spare. | 888x888 (cell 111), x 72 | 882x756 (cell 126), x 75 | 1008x600 (pit 126 wide), x 12 |

Engine touch zones (measured from `1375x1032-mancala.jpg`, scale 1.2; the builder re-measures `TouchGui` `AbsoluteSize` in Studio and sets the numbers in `Config.ArcadeHud.Table`): thumbstick 210x210 at the bottom left, jump and sprint 200x260 at the bottom right. The table is notched 219x219 (left) and 209x270 (right), 9 px beyond the zones. No part of the table, a text, a key or the board lies inside a notch or a zone. Phone upright: 150x150 and 130x150 assumed; the bottom 150 px is art only until Studio measures. 750x381: no engine controls appear in the review shots; the builder confirms, and if they show, the same rule applies.

**No-overlap table** (audited in the mockup; the built audit must read the same): no two elements overlap (the Leave key is audited by its 45 px hit); least gap between two elements 9 px; between text and the board 12 px; between any element and the screen's edge or the notch 9 px; the board's lip and shadow (3+3 px) stay inside the felt; the board's own art (pieces, pits) is declared `IntendedOverlap` with scope inside, as the arcade field is; the table rim, felt and floor are stage scenery marked intended. The 750x381 left column holds the turn cluster (12..120) and the name (287..311): 167 px of calm table art between them, no bright module.

**Numbers that must hold.**
- Board field (the lit board) share of the shorter screen side: 750x381 0.89 (288 of 323), 401x778 0.96, 1375x1032 0.94 (Checkers), 1032x1375 0.86 (888 of 1032); never below `Config.ArcadeHud.FieldFillMin` 0.85 on Checkers, 0.85 on Four in a Row (882 of 1032 = 0.855), where the game's shape allows.
- Margins: board to screen edge at least 6 (rim) + 3 (lip) on every side; table frame flush with the screen except the tablet notches.
- Hit sizes: Leave hit 45x45; Done 105x60; Checkers hit circles 22 px radius on dark centres (diagonal spacing 50.9 px at cell 36, so they never overlap; the board-wide catcher is unchanged); Four in a Row columns at least 48 wide; Mancala pits at least 48 wide and the store pits stay at least 44 (kept by `ui-fix-sizes-and-overflows`).
- Text: one size, `Config.ArcadeHud.TextSize` 24 (21 px glyph), Arcade font, 3 px hard shadow; the ring's seconds use the digit strip. No text under 16.
- Colours: `ArcadePalette` only, at most 8 hues on the screen; Checkers squares Peach and Brown, Four in a Row Blue with Void holes, Mancala Brown pits with Cyan, Lime, Sun and Pink seeds.
- Icons: Leave X, the Done tick, ring bulbs, ring colour: drawn from rectangles or sprites; no emoji, no text glyph.

**Feedback (pop only on interactive or live things).** Keys press down 2 AP with the existing keycap sprites and sound; the turn ring steps its bulbs; on your turn the ring's seconds count down and the last 3 bulbs turn red and stay steady; the board's legal pits or pieces keep their current highlight (Mancala's Sun outline on your row). Nothing flashes more than 3 Hz.

**Copy.** "YOUR TURN", "SAM'S TURN" (the opponent's real name, upper case), "VS SAM", "TAP A PIECE, THEN A SQUARE", "TAP A COLUMN TO DROP", "PICK A PIT", and the game names on plaques.

**Benchmarks named.** Club Penguin Thin Ice (a visible machine around the game, thin strips, the screen about 90 percent of the view); Pong and air hockey for a table with a lit field; Pac-Man's balanced side margins.

## Acceptance criteria
R-0040 (1): frame, balance, touch area
1. [ui] Checkers, Four in a Row and Mancala each show the table frame (wood rim, felt, lit board) built from the arcade kit on 750x381, 401x778, 1375x1032 and 1032x1375; no `GameArt.cabinet` wood panel, side rail, player card or flat brown panel remains for the three games (UI-33).
2. [ui] The balanced layouts in the Design table hold on every device: the left and right areas hold clusters of at most three bright elements and calm table art, no area larger than 150 px on a side is empty of art, and nothing sits against the screen's bottom edge as a panel (UI-32).
3. [ui] On both tablets no part of the table, board, text or key lies inside the engine's thumbstick or jump zones (the notched corners); the upright phone's bottom 150 px holds art only (UI-36).
4. [ui] Board sizes, margins and hit sizes equal the "Numbers that must hold" list on all four devices; the portrait tablet board uses the width (888 or 882 of 1032), not half (UI-36).
5. [ui] One text size: every word on the three screens is `Config.ArcadeHud.TextSize`; no text under 16 px; the hint is Steel on Night at 4.5:1 or more.
6. [ui] Icons are drawn (Leave X, Done tick, ring); a grep for emoji and text glyphs in the three games and the table shell returns none.
7. [ui] The audit reports 0 undeclared overlaps, 0 clipped elements and 0 targets under 44 px on the three games on all four devices; least gap 9 px.
R-0040 (2): portrait boxes and ring face
8. [ui] No name-and-portrait box and no face in the turn ring on the three games; the ring is the square turn ring from `GameHud.turnRing`; a 2-player game shows the opponent's name as plain text and your own name nowhere (UI-34).
9. [spec] A grep of `GameShell.luau`, the table shell and the three games finds no `GetUserThumbnailAsync`, no `Avatar`, no `PlayerCard`/`_card` and no "You" tag for board games.
Shared
10. [spec] A new pure layout (`TableLayout` or `GameLayout` rows) returns the rectangles for all three games on the four devices; `tablelayout.spec` asserts the sizes in the table, no overlap, the 9 and 12 px gaps, the notch clearance and the field share; a mutation guard (shrink one board by 3 px, move a text into a notch) makes it fail.
11. [spec] Server rules, turn logic and `TurnGame` are unchanged: `git diff --stat` shows nothing under `src/server/`, `src/shared/Rules/` or `Net`; the existing board specs (`rules`, `gameshellrules`, `gamelayout`, `arcadelayout`) pass; moves, Done, forfeit and the results still work in Studio.
12. [ui] The mockup passed the independent judge (rubric A1 to A15 where they apply: A1 to A7, A9 to A14; A8 reads "the table is visible around the board") before the build began, and the built screens compare to the mockup render at the visual gate.
13. [ui] This ticket was built after `ui-fix-sizes-and-overflows` (its Tile41 fix, 44 px pits and `IntendedOverlap` marks are carried over, not undone).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 | L4 | ui-reviewer contact sheet, 3 games x 4 devices x both turn states, R7 and A1, A2, A8, A14 | docs/reviews/ui-board-games-arcade-family-ui.md | todo |
| 2 | L4 + L1 | contact sheet R4, A5, A6, A7, A13; `lune run tests/run tablelayout` (side-area art and clusters asserted by rectangle) | docs/reviews/ui-board-games-arcade-family-ui.md; spec output | L1 half done offline (tablelayout spec, 851 checks); Studio half todo |
| 3 | L4 + L1 | measure `TouchGui` rects and the table rects with `scripts/studio/measure-ui.luau` on 1375x1032 and 1032x1375; `tablelayout.spec` notch clearance | docs/reviews/ui-board-games-arcade-family-ui.md; spec output | todo |
| 4 | L1 + L4 | `lune run tests/run tablelayout gamelayout` (board size, margins, share); measured on Studio | spec output; ui review | L1 half done offline (tablelayout spec, 851 checks); Studio half todo |
| 5 | L0 + L4 | grep for `TextSize` and `MaxTextSize` literals in the table shell (only `Config.ArcadeHud.TextSize`); audit text-size and contrast checks | audit output | L1 half done offline (tablelayout spec, 851 checks); Studio half todo |
| 6 | L0 | grep for emoji and glyph characters in `TableShell`, `GameShell`, `Games/Checkers`, `FourInRow`, `Mancala` | grep output in the review | done offline (36ba978, review fixes) |
| 7 | L4 | audit overlap, clipped and tap-size checks on 3 games x 4 devices (as in `docs/reviews/arcade-refresh-verify-2.md`, section tools) | audit output | L1 half done offline (tablelayout spec, 851 checks); Studio half todo |
| 8 | L4 | contact sheet R4, R7, A4 on both turn states | docs/reviews/ui-board-games-arcade-family-ui.md | todo |
| 9 | L0 | `Grep` of the five files for `GetUserThumbnailAsync`, `Avatar`, `_card`, `PlayerCard` returns none | grep output in the review | done offline (36ba978, review fixes) |
| 10 | L1 | `lune run tests/run tablelayout` with the mutation guard | spec output | done offline (36ba978, review fixes) |
| 11 | L1 + L2 + L3 | `git diff --stat` on `src/server src/shared/Rules src/shared/Net.luau`; `lune run tests/run`; `studio-rehearsal` run of one match per game (move, Done, forfeit, results) | diff stat; spec output; rehearsal log | todo |
| 12 | L4 | PO renders the HTML on four devices and runs the judge (output format of `docs/product/arcade-retro-rubric.md`, at most 40 lines); visual-gate compare images of build against mockup | docs/reviews/ui-board-games-arcade-family-mockup-judge.md; compare images | todo |
| 13 | L0 | `git log` shows the `ui-fix-sizes-and-overflows` commit before this ticket's; the Checkers bottom row (`Tile41` Hit and Ring) 100 percent visible | git log; audit output | L1 half done offline (tablelayout spec, 851 checks); Studio half todo |
| 14 (added by the review, M3) Done is lit only while a jump can end and is inert when dim; a tap sends endTurn = true | L1 + L3 | `lune run tests/run tablelayout` (pure `TableLayout.doneLit` truth table and source pins); L3: one Checkers match, take a jump chain: Done lit, tap ends the turn; outside a chain it is dim and a tap does nothing | spec output; rehearsal log | L1 done offline; L3 todo |
| 15 (added by the review, M3) Leave needs two taps, shows Sure? and then forfeits through onForfeit | L1 + L3 | `tablelayout` spec (LeaveConfirm with the config's times, source pins on the fire branch); L3: seated match, tap Leave once (Sure?, no forfeit), tap again after 0.4 s (forfeit and results) | spec output; rehearsal log | L1 done offline; L3 todo |
| 16 (added by the review, M1 and M2) the words DONE, LEAVE, YOUR TURN, THEIR TURN, PLEASE WAIT, the hints and the numbers rim 6, gap 9, text gap 12, bands 150 and 210, pads 12 and 24 are pinned as literals | L1 | `lune run tests/run tablelayout` | spec output | done offline |

## Hand-off
- Done: 36ba978: `TableShell` (new), `TableArt` (new, all art drawn in code), `TableLayout` (new, pure, the mockup's layout ported and audited), `Config.ArcadeHud.Table`, `GameCopy.table`; `GameShell` is a router now (706 lines of cafe table, cards and ring face deleted); Checkers drives Done through `shell:doneKey`; Mancala has carved pits and stores; Four in a Row unchanged. Specs: `tablelayout` (777 checks, mutation-checked), pins in `gamelayout` and `tournamentchip` updated. Detail: `docs/reviews/ui-board-games-arcade-family-build.md` (deviations from the mockup: Done dim unless a jump can end, ring colour by seat, existing sprites for pieces and seeds, no board intro).
- Unverified: all on-screen rows (contact sheet 3 games x 4 devices x 2 turn states, mockup compare images, R1 to R10 and A1 to A15); the Arcade font's real character width (the layout assumes 14 px); `TouchGui` zones in Studio (notches 219x219 and 209x270, phone band 150, the 750x381 phone); press feedback and the Mancala end banner; the Studio audit's overlap, clip and tap-size counts; one match per game through the studio-rehearsal (move, Done, forfeit, results).
- Files held: none, released.
- Next session needs: the verifier lane reads this pack, the build note and the mockup; render with `node scripts/mockjudge/run.mjs docs/ui/ui-board-games-arcade-family.html --out <dir>` for the compare images.
- Outstanding items: Backlog names in the build note (six): remove the dead board rail layouts and MinPlay rows from GameLayout; delete unused `UI.tableBezel`, `GameArt.railSkin` and cabinet wood path; measure TouchGui zones in Studio and set the notches; replay the board intro or drop it from the design; table props with a purpose (judge art question 1); fix stale header comments naming GameShell's cafe table. PO logs them.

## Verdict
**Needs decisions** (six questions below; the design itself is ready to approve once you answer them and the mockup has passed the judge).

The three things Daniel most needs to know:
1. The board games become a wooden table with the same kit as the arcade (keycaps, square turn ring, 24 px text, the 16-colour palette); the player cards, portraits and the ring face go, the opponent is plain text "SAM", and the rails are gone (the review's "half the screen is rails" ends).
2. On 750x381 Checkers shrinks from 307 to 288 px and Four in a Row from 358x307 to 336x288 (Mancala grows from 454x252 to 512x288), so that all three boards share one height and sit inside a frame; the board still fills 89 percent of the usable height (the rule is 85). On tablets the boards grow a lot (Checkers 720 to 912 landscape).
3. The author could not render the mockup (no browser tool in this session) and the audit flags one 3 px gap; the PO must render it and run the judge before you approve the build. This ticket runs after `ui-fix-sizes-and-overflows`.

Questions for Daniel (to be asked in chat, answers recorded here):
1. Frame art: a table rim drawn in code from palette rectangles (recommended: no art request, matches the palette exactly), or a new rim picture made with `scripts/art/retrolib.py` like the arcade frames (richer wood, one art pass more)?
2. 750x381 board size: accept Checkers 288 and Four in a Row 336x288 (recommended, all three share one 288 px height, 0.89 of the usable height) or keep Checkers at 307 and Four in a Row at 358x307 with a thinner 3 px rim and no calm sides (tighter, less like the arcade)?
3. The Done button in Checkers: a tick pad with no word, as every arcade pad (recommended, plus the hint changes to "TAP DONE WHEN YOU ARE FINISHED" while a jump is open), or a tick pad with the word "DONE" on it (clearer for a child; breaks the arcade's no-word-on-a-pad rule)?
4. Game name: drop it from the HUD except on the plaque where room is spare (recommended, "no redundant element", the player picked the table), or keep a name plate on every device?
5. Mancala on the tablet held upright has 340 px spare even with a 150 px plaque and a 1008x600 board: fill with calm table art (recommended, as drawn) or make the pits taller still?
6. Engine touch controls on phones: the mockup assumes none at 750x381 and a 150 px art-only band at 401x778; if Studio shows controls at 750x381 as well, do you want the same notch rule there (it costs about 150 px of height, so Checkers would drop to about 240 px)? (Recommended: measure first, then decide.)

## Trello description (paste-ready; only when Daniel asks for Trello)
Board games (Checkers, Four in a Row, Mancala) join the arcade family: wooden table frame from the arcade kit, balanced layouts on 750x381, 401x778, 1375x1032, 1032x1375, no player cards, portraits or ring face (opponent name as plain text), the table stays out of the engine's thumbstick and jump zones on tablets. Requirement R-0040 (UI-32, 33, 34, 36). Runs after `ui-fix-sizes-and-overflows`.
Acceptance: frame on all three games; balanced layout, no panel on the bottom edge; inside the free touch area; board sizes and 9/12 px gaps hold; one text size 24; drawn icons; no overlaps, clips or targets under 44 px; no portrait box or ring face; server rules unchanged.
Pack: `docs/cards/ui-board-games-arcade-family.md`; mockup: `docs/ui/ui-board-games-arcade-family.html`.
