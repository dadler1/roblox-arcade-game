# Arcade refresh: second verification run (wave `arcade-refresh`)

Verifier: `verifier-arcade-refresh-2`, 2026-11-07. Requirements R-0024 and R-0033 (the two the first run failed). Evidence folder: `docs/reviews/arcade-refresh-verify-2/` (87 screenshots, `offline-checks.md`, four `probe-*.txt` files, `judge-built-2.md`, `judge-built-2-banner.md`, the two judge input lists `_closed.txt` and `_open.txt`). The first run is `docs/reviews/arcade-refresh-verify.md` (findings F1 to F9).

## Result

| Id | Result | Why |
|---|---|---|
| R-0024 | **not verified** (stays `built`) | criterion 1 fails (judge FAIL, lowest line per game 2 to 4); criterion 4 passes where it was measured (56 audits, 0 overlaps) but only in intro and mid-play; criterion 2, 3 and 5 are not complete (no `playtester` pass, no `Sfx` list, no scored Basket Toss or Racers round) |
| R-0033 | **not verified** (stays `built`) | criterion 13 fails (both judge runs FAIL: closed set lowest 2 to 4 per game, open set lowest 4 per game); criteria 6, 7, 8, 9 (judge part), 11, 12 (judge part) fail on the judge; criteria 1, 3, 4 and 13 also wait for Daniel's own look |

No ledger status or evidence field changed; only the `notes` text of both entries.

## What was run

- **Offline** (`offline-checks.md`): `arcadelayout` 1963, `arcadescreens` 547, `replaycontract` 77, `arcadescore` 368, `gamelayout` 14057, `tournamentchip` 30, `ledger` 1013 checks, 0 failed.
- **Studio** (The Mog Arcade, place 138310403112781): sync check first (233 scripts; about 25 were stale in the playtest copy, put right through Rojo after Daniel clicked Connect; second check read 0 differ). Playtests on iPhone 17 Pro landscape (750x381) and portrait (401x778) and iPad Pro M5 13in landscape (1375x1032) and portrait (1032x1375). Per game and device: intro (banner closed), mid-play (banner closed) and mid-play (banner open, a tournament opened with `("tournament","open")` so the chip is up); Snake also intro with the chip. 87 screenshots. The simulator was stopped and reset afterwards.
- **Per capture, exact numbers** (`probe-*.txt`): the real `AbsoluteSize` of the lit screen (`ArcadeStage`), the field (`Play`) and the panel, against `ArcadeLayout.compute` for the same game and size; `LeaveHit`; where the Aura chip sits and whether it covers the field or another shell element; the overlap audit on the `Game` gui with the Tournament gui off and on.
- **Tools, honestly**: Studio refused HTTP to the report receiver in this session ("not in the Assistant HTTP allowlist"; the polish session hit the same), so `overlap-audit.luau` itself and `uicheck` were not installed. I wrote the repo's `tools/rbxtest/studio/overlap.luau` (`collect` and `find`, logic unchanged, comments and unused style fields dropped) into a temporary `ReplicatedStorage.UIAudit` in the Edit place and ran it through my own probe; `uicheck` (style checks) and `measure-ui.luau` as a file were not run. A button and small-text scan of the `Game` gui (the `measure-ui` checks) ran once on 750x381 Snack Drop: `LeaveHit` 45x45 and `PadLHit` 105x60, no button under 44 px, no text under 15.5 px. The temporary folder and the harness module are deleted (checked: both absent). Roblox's own TouchGui and ContextActionGui were switched off during probes (they overlap the game on the phone simulator).
- **Viewports render**: the Snack Drop 3D arena and the Mountain Racers road both appear in this Studio's captures (the polish-3 pack said ViewportFrames do not render; here they do), so no capture is marked NOT VERIFIED for that reason.
- **Two-player games** (Brick Buddies, Bagel Tennis): the real server game module run through the first run's harness with a stand-in that tracks the ball with both paddles, so the real client screens and the real remotes were used; no station, seat or payout layer.

## Measured against the layout numbers (both of Daniel's measures)

Screen = lit screen share of the game gui (frame, strips, marquee and deck included); fill = field extent across the screen's shorter side. In every one of the 28 cells the measured number equals the `arcadelayout` number to the printed digit (probe files).

| Game | 750x381 screen / fill | 401x778 | 1375x1032 | 1032x1375 |
|---|---|---|---|---|
| Snake | 90.3 / 99.0 | 91.7 / 99.2 | 95.5 / 87.2 | 96.1 / 95.3 |
| Snack Drop | 90.3 / 100 | 91.7 / 100 | 95.5 / 100 | 96.1 / 100 |
| Basket Toss | 90.3 / 87.4 | 94.1 / 99.2 | 95.5 / **82.8** | 97.5 / 99.4 |
| Run and Escape | 90.3 / **82.5** | 91.7 / 99.2 | 95.5 / **77.5** | 96.1 / 99.4 |
| Mountain Racers | 88.6 / 93.1 | 93.3 / 99.2 | 94.9 / **82.1** | 97.0 / 99.4 |
| Brick Buddies | 90.3 / 99.0 | 91.7 / 99.2 | 95.5 / **84.4** | 96.1 / 99.4 |
| Bagel Tennis | 91.6 / 93.1 | 93.7 / 99.2 | 96.6 / 88.4 | 97.3 / 99.4 |

Reading: screen share 85 percent or more in all 28 cells (88.6 to 97.5). Field fill 85 percent or more everywhere except the four allow-listed tablet-sideways cells (bold; the allow-list holds a reason and a floor each) and Run and Escape on 750x381 (a designed phone layout with no fill target). Whether the four allow-listed cells count as "where the game allows" is Daniel's call; Basket Toss and Run and Escape are width-limited, Mountain Racers (pad row and chip clear take height) and Brick Buddies (plaques, 0.6 point short) are design choices. Note what the fill measure does not capture: on 401x778 the wide fields (Run and Escape 384x216, Basket Toss 384x231, Racers 384x240, Bagel 384x240) fill the width but only a quarter to a third of the screen's height; the rest is marquee and deck art. The judge reads that as an empty-band and small-field defect (A6, A8).

## Overlap audit and sizes

| Check | Result |
|---|---|
| Overlap module on the `Game` gui, 7 games x 4 devices x banner closed and open | **0 unintended overlaps in all 56 audits**; 0 off-screen; 0 text overflow. `clipped` counts 0 to 108 (stage tiles cut by the screen clip, scenery; the same class the first run saw) |
| `LeaveHit` | 45x45 on all four devices (was 33x33 on 1032x1375 in run 1) |
| Move pad | 105x60 (Snack Drop, 750x381) |
| Chip against the field | off the field in every capture except Snack Drop (all four devices), where the chip sits in the top strip's free corner over the top 39 px of the full-bleed field, above its `safeTop` (the overlays pack's known case) |

## F1 to F9

| # | Status | Evidence |
|---|---|---|
| F1 banner over the field | **fixed**, with one note: the banner is a small chip in the strip or a gutter in every open capture; Snack Drop's chip lies over the top 39 px of its full-bleed field. The judge still scores the chip as a "pill" and a clutter source (A2, A12 at 4) | `*-mid-open.jpg`, `probe-*.txt`, `judge-built-2-banner.md` |
| F2 overlap audit | **fixed** (0 in 56 audits) | `probe-*.txt` |
| F3 field size and empty bands | **partly fixed**: screen share 88.6 to 97.5 percent everywhere; four tablet cells under 85 percent fill (allow-listed); portrait decks and marquees fill the bands but the judge still reads empty bands and small fields (A6 3, A8 2) | table above, `judge-built-2.md` |
| F4 intro cards Brick Buddies and Bagel Tennis | **fixed** (intro card seen on all four devices for both) | `*-brickbuddies-intro-closed.jpg`, `*-bageltennis-intro-closed.jpg` |
| F5 Bagel Tennis table flat | **fixed in the build** (lit bands, shadow, air holes, face-off ring on all four devices); judge A3 for Bagel 5 to 6, so not yet 8 | `*-bageltennis-mid-closed.jpg` |
| F6 unlabelled meters and duplicate counters | **partly fixed**: POWER label on the Basket Toss meter and the grey bar gone; Brick Buddies shows heart and flame together (two different meanings) and LEVEL and BRICKS plaques; Snake's side columns still carry scenery only; Snake's upright deck has an unlabelled joystick glyph and two coloured squares; Racers' two gauge bars read as unlabelled to the judge | `*-baskettoss-mid-closed.jpg`, `*-brickbuddies-mid-closed.jpg`, `401x778-snake-mid-closed.jpg` |
| F7 scored Basket Toss and Racers rounds | **not done** (see below) | none |
| F8 Leave hit on the portrait tablet | **fixed** (45x45) | `probe-1032x1375.txt` |
| F9 venue Results card pills and avatar | **not fixed**, outside the arcade shell (pill buttons "Again", "Leave", "Done" on the venue Results card) | `750x381-snake-results-venue-card.jpg`, `401x778-snake-results-venue-card.jpg` |

## Judge (independent Haiku runs, the rubric A1 to A15, the Thin Ice reference and my screenshots)

Closed set (53 shell captures plus one Snake crash frame; `judge-built-2.md`): **FAIL**. Lowest line per game: Snake A8 2 (750x381); Snack Drop A8 4 and A14 4 (401x778); Basket Toss A6 3 (1032x1375); Run and Escape A8 2 (401x778); Mountain Racers A8 2 (401x778); Brick Buddies A8 2 (750x381; also A5 3, A7 3, A13 3, A14 3); Bagel Tennis A10, A12, A14 and A15 4 (401x778). Lowest per line over all games: A1 5, A2 4, A3 4, A4 4, A5 3, A6 3, A7 3, A8 2, A9 5, A10 4, A11 4, A12 4, A13 3, A14 3, A15 4.

Open set (29 captures with the chip up; `judge-built-2-banner.md`): **FAIL**. Lowest line per game: Snake A2 4; Snack Drop A2 4; Basket Toss A12 4 (chip beside the power meter at 750x381); Run and Escape A2 4; Mountain Racers A2 4; Brick Buddies A2 4; Bagel Tennis A2 4. No Snake 750x381 capture is in the open set.

Read the judge with these cautions (they do not change the verdict, which stays FAIL): the judge is Haiku looking at scaled-down captures; its A8 scores (2 on four games) read the field against the frame and disagree with the measured screen share of 88 to 98 percent, because the wide fields are small against tall screens (above). It calls the Aura chip a rounded cyan pill, while `tournamentchip.spec` pins a stepped-corner pixel plate with no UICorner or UIStroke; a zoomed look at the chip would settle which is right. It scored the Snake crash frame and some intros, where a card covers the field. A few of its claims look wrong at 100 percent (for example "POWER label clipped"; the audit finds 0 text overflow and 0 off-screen elements there).

## Criteria

### R-0033
| # | Criterion | Result | Evidence |
|---|---|---|---|
| 1 | Retro read on all 7, three devices plus Daniel's eyes | **not verified**: judge A1 lowest 5; Daniel has not looked | `judge-built-2.md` |
| 2 | No round buttons or pills, no nested rectangles, own silhouette per role | **not verified**: `arcadescreens` passes; judge A2 4 (nested panels in Snake and Brick Buddies; the chip read as a pill) | `judge-built-2*.md` |
| 3 | References named, Daniel approved before the build | pass on paper (run 1); Daniel's look open | run 1 |
| 4 | Nothing flat, idle, hover and pressed | **not verified**: judge A3 lowest 4; no hover or pressed state seen with a mouse on the phone simulator | `judge-built-2.md` |
| 5 | No own-name box, turn ring without a face | **pass**: none on any of the 7 games on 4 devices | screenshots |
| 6 | Laid out as classic retro, balanced negative space | **fail** (A5 lowest 3) | `judge-built-2.md` |
| 7 | Looks complete, HUD grouped, no large empty region | **fail** (A6 lowest 3: upright Run and Escape, Racers, Basket Toss) | `judge-built-2.md` |
| 8 | Focus stays on the field | **fail** (A7 lowest 3 closed, 5 with the chip) | `judge-built-2*.md` |
| 9 | Screen about 90 percent; field fills 85 percent of the shorter side | measured: screen share passes in 28 of 28 cells; field fill passes in 23 of 28 (the four allow-listed cells and Run and Escape 750x381 are below); judge A8 lowest 2: **fail** on the judge | table above |
| 10 | One text size per element type | **not verified**: judge A9 lowest 5 (tiny score digits on Bagel Tennis; LEVEL and BRICKS plates differ); `arcadescreens` ratchet passes | `judge-built-2.md` |
| 11 | Every element has a function | **fail** (A10 lowest 4: Snake upright tray, Racers gauges, decorative stripes and bagel rows) | `judge-built-2.md` |
| 12 | No overlap, aligned; judge 8 or more on A12 and A13; audit 0 | audit **0** in 56 runs; judge A12 lowest 4, A13 lowest 3: **fail** on the judge | `probe-*.txt`, `judge-built-2.md` |
| 13 | Independent judge, every line 8 or more on every game | **fail** (both runs) | `judge-built-2.md`, `judge-built-2-banner.md` |

Criteria 1, 3, 4 and 13 also wait for Daniel's own look (the PO's rule), so they stay `built` even where a check passes.

### R-0024
| # | Criterion | Result | Evidence |
|---|---|---|---|
| 1 | Seven screens read as one arcade; 12 of 16, no zero line | **fail**: judge lowest per game 2 to 4; A14 lowest 3 (Brick Buddies stripe walls); the 16-point `ui-reviewer` lines were not run | `judge-built-2.md` |
| 2 | A child understands each objective in 5 seconds; distinct hero visual | **not verified**: intro cards now exist for all 7 (F4 fixed); judge A15 lowest 4 (Bagel's "You're cyan", Snake's unlabelled tray); no `playtester` pass | intro captures |
| 3 | Scoring feedback, nothing above 3 Hz, reduced motion | **not verified**: callouts seen on screen (BONK!, WHOOSH!, HIGH FIVE!, SAVED!, +1); not run: `Sfx` call list, blink count, reduced motion on any game | screenshots |
| 4 | 0 unintended overlaps and play minimums in every state on three devices | **pass for intro and mid-play** (56 audits 0; `arcadelayout` 1963, `gamelayout` 14057 pass; Leave 45x45); not run for results or other states; `uicheck` and `overlap-audit.luau` as files not run | `probe-*.txt`, `offline-checks.md` |
| 5 | Replay-contract checksums unchanged; Results score equals the game's own final score, one round each | `replaycontract` 77/0 and `arcadescore` 368/0 pass; rounds **not re-run**: Snake, Snack Drop and Run and Escape passed in run 1 (before the polish); Basket Toss and Mountain Racers still have no scored round (below) | `offline-checks.md`, run 1 `score-compare.md` |

### Scored rounds (open item from run 1), not done
A Basket Toss round that scores above zero needs the shot aimed and the power held to the right tenth of a second against a hoop that sways and a spot that changes with a random seed; a Mountain Racers finish needs a steered 100 s run. This session has no dev aid for either (`DevCommands` has no scoring round; Studio refused HTTP so the harness could not be extended with a shooter, and key presses through the keyboard tool carry a second or more of latency). I tried no blind rounds (run 1 already showed they score 0). A dev command that plays a round to a given score, or a Snake apple aid, is the card that closes it.

## Findings (new; the PO makes tickets)

| # | Requirement | What was seen | Evidence |
|---|---|---|---|
| N1 | R-0033 7 and 9, R-0024 1 | Upright screens (401x778, 1032x1375): Run and Escape, Mountain Racers, Basket Toss and Bagel Tennis fill the width but the field is a quarter to a third of the screen's height; the deck holds floating gauges, grilles and a small red box icon; judge A6 3 and A8 2 | `401x778-runescape-mid-closed`, `401x778-racers-mid-closed`, `1032x1375-baskettoss-mid-closed`, `judge-built-2.md` |
| N2 | R-0033 6 and 9 | 750x381: Snake (306 px field in a 708 px screen) and Brick Buddies (rainbow stripe walls take about half the width): judge A8 2, A5 3, A13 3, A14 3 | `750x381-snake-intro-closed`, `750x381-brickbuddies-mid-closed` |
| N3 | R-0033 2 | The Aura chip reads as a rounded pill to the judge at screen scale; the spec says it is a stepped-corner plate. Needs a zoomed look and, if it is a pill, a fix | `*-mid-open.jpg`, `judge-built-2-banner.md` |
| N4 | R-0033 11 and 10 | Snake's upright tray (red joystick glyph, green and pink squares) carries no label; Snake's side columns are still scenery only (F6 residual); Racers' two gauge bars unlabelled; Bagel Tennis score digits small next to other plates | `401x778-snake-mid-closed`, `1032x1375-racers-mid-closed`, `*-bageltennis-mid-closed` |
| N5 | R-0033 12 | Bagel Tennis intro: a red paddle marker sits over the card's "First to 3" caption on 401x778 and 1032x1375 | `401x778-bageltennis-intro-closed`, `1032x1375-bageltennis-intro-closed` |
| N6 | R-0033 6 and 14 | Brick Buddies' striped side walls are a different family from the navy strips of the other games; LEVEL and BRICKS plaques sit on the stripes | `1375x1032-brickbuddies-mid-closed` |
| N7 | R-0033 9 | Four tablet-sideways cells under 85 percent field fill (allow-listed); Daniel decides whether Racers (82.1) and Brick Buddies (84.4) count as "where the game allows" | table above |
| N8 | tooling | Studio's Assistant HTTP allowlist blocks the report receiver, push-scripts and the UI audit install; every Studio verification now has to paste kit modules inline | this report |

## Notes on how the checks were run
- Lock owner `verifier-arcade-refresh-2`, taken per device stretch and released between them (the first stretch ran about 7 minutes, flagged OVERLONG, nobody was queued; later stretches 3 to 5 minutes).
- Snake: a round without steering crashes within about a second, so the mid-play frames are crashed or early-play frames with the keyboard tool; Snake mid-closed on 1375x1032 and 1032x1375 and the Snake banner-open frame on 750x381 were not captured (the round ended first); the Snake frames that exist are listed in the judge input lists. I set `Config.Snake.StartInterval` to 0.5 in the client of one 750x381 playtest to slow the snake for a frame; it did not visibly change the speed and the playtest was restarted afterwards.
- `rojo serve` was started by this session (port 34872) and is still running; the report receiver started for the sync check was stopped.
- Results states were not audited: results cards appear only as the venue's Results card (Snake 750x381 and 401x778, Brick Buddies 750x381 without a partner), which is outside the arcade shell.

## Hand-off
- Done: both requirements re-checked on four devices; 87 captures, 56 audits (0 overlaps), measured screen share and field fill for all 28 cells, two independent judge runs (both FAIL); F1, F2, F4, F5, F8 fixed, F3 and F6 partly, F9 not, F7 not done; neither requirement set `verified`.
- Unverified: R-0024 2, 3 and 5; R-0033 1, 2, 4, 10 and Daniel's look (1, 3, 4, 13); results states; a scored Basket Toss and Racers round; reduced motion on the other six games; hover and pressed states.
- Files held: `docs/product/ledger.json` (notes only) and `docs/reviews/arcade-refresh-verify-2*` (released after the commit).
- Next session needs: tickets for N1 and N2 first (they decide A6 and A8 on re-judge), then N3 to N6; a Studio session where HTTP to the receiver is allowed (Assistant HTTP allowlist) so `overlap-audit.luau` and `uicheck` run as written; a dev aid for scored rounds.
- Outstanding items (Backlog cards): `Arcade: field and deck on upright screens (N1)`; `Arcade: Snake and Brick Buddies on phone sideways (N2)`; `Arcade: tournament chip silhouette check (N3)`; `Arcade: unlabelled Snake tray, Racers gauges, Snake side columns, Bagel score digits (N4)`; `Arcade: Bagel intro marker over caption (N5)`; `Arcade: Brick Buddies stripe walls vs the other six (N6)`; `Daniel: decide the four allow-listed tablet cells (N7)`; `Arcade: re-judge round 3`; `Daniel: look at the arcade screens` (R-0033 1, 3, 4, 13); `Arcade: scored-round dev aid for Basket Toss, Racers and Snake (F7)`; `Studio: allow 127.0.0.1 in the Assistant HTTP allowlist or give the audit another way in (N8)`; `Arcade: results and reduced-motion audits for the seven games`; `Arcade: venue Results card pills (F9, outside the shell)`.
