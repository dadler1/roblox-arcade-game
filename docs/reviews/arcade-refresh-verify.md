# Arcade refresh: verification report (wave `arcade-refresh`)

Verifier: `verifier-arcade-refresh`, 2026-11-05. Requirements R-0024, R-0028, R-0029, R-0030, R-0031, R-0032, R-0033. Evidence folder: `docs/reviews/arcade-refresh-verify/` (63+ screenshots, `offline-checks.md`, `audit-results.md`, `score-compare.md`, `queue-test-R-0031.txt`, `judge-built-1.md`, `tools/`).

## Result per requirement

| Id | Result | Why |
|---|---|---|
| R-0028 | **verified** | `economy` and `replaycontract` pass; no Sim or server file and no existing Config value changed in the wave; no objective change was built, so no E card is due |
| R-0029 | **verified** | `gamekit` 124 checks with `ALLOW = {}`; template, checklist and R11 exist |
| R-0030 | **verified** | Hand-off sections in the three files |
| R-0031 | **verified** | queue run on a scratch copy by this session, and the rule text in four files |
| R-0032 | **verified** | rules in the three files |
| R-0024 | **failed** (stays `built`) | criterion 4 fails on the script's own verdict; criterion 5 is complete for 3 of 5 games; criteria 1 to 3 not passed (judge FAIL, no `playtester`/Daniel pass) |
| R-0033 | **failed** (stays `built`) | the independent judge scored FAIL (lowest line per game 3 to 4); criteria 1, 3, 4 and 13 also wait for Daniel's look |

## Criteria

### R-0028
| # | Criterion | Check run | Result | Evidence |
|---|---|---|---|---|
| 1 | No payout, cap, score rule or points-per-ticket change | `economy` 287/0, `replaycontract` 77/0, `git diff bff6bf2^ HEAD` on Sim and server empty, Config 100 insertions and 0 deletions | pass | `arcade-refresh-verify/offline-checks.md` |
| 2 | Each accepted objective change is its own E card with an economy report | grep for golden fruit and perfect run in `src`: none; no `arcade` economy report exists and none is due | pass (nothing to check: no objective change built) | `offline-checks.md` |

### R-0029
| # | Criterion | Check run | Result | Evidence |
|---|---|---|---|---|
| 1 | A game that misses a kit item fails the build; the seven sit on an allow-list that shrinks to empty | `lune run tests/run gamekit`: 124 checks, `ALLOW` is `{}` | pass | `offline-checks.md` |
| 2 | Template, checklist, R11 exist | files and grep | pass | `offline-checks.md` |

### R-0030, R-0031, R-0032
| Id | Criterion | Result | Evidence |
|---|---|---|---|
| R-0030 | Hand-off in ticket template, session brief template, verifier brief | pass (1, 1, 1) | `offline-checks.md` |
| R-0031 | 1: `status` shows holder, purpose, age, queue; OVERLONG past 5 minutes without releasing; `--wait` joins get the lock in order. 2: rule text in four files | pass: scratch copy run (alpha holds, intruder refused with exit 1, beta and gamma wait, status with a 7-minute backdated hold printed OVERLONG and kept the lock, release gave it to beta then gamma); grep 1, 1, 1, 2 | `queue-test-R-0031.txt`, `offline-checks.md` |
| R-0032 | Rules written in README, coordination, workflow | pass (2, 1, 1; received-reply rule at `docs/agent-coordination.md:107`) | `offline-checks.md` |

### R-0024
| # | Criterion | Check run | Result | Evidence |
|---|---|---|---|---|
| 1 | Seven screens read as one arcade; each game 12 of 16 with no zero line | screenshots on 750x381, 401x778, 1375x1032 and the Haiku judge (A1 to A15; the 16-point R-lines of `ui-reviewer` were not run) | **fail** (judge: lowest per game 3 to 4, A14 one arcade lowest 4) | `judge-built-1.md`, screenshots |
| 2 | A child understands each objective in five seconds; distinct hero visual | intro cards captured for the five single-player games; Brick Buddies and Bagel Tennis show **no intro card** (no `shell:intro` call in the two client files); no `playtester` pass | **not verified** (Brick Buddies and Bagel Tennis fail on the intro card) | `750x381-brickbuddies-start-no-intro-card`, `750x381-bageltennis-start-no-intro-card` |
| 3 | Scoring events have feedback; nothing blinks above 3 Hz; reduced motion skips motion | reduced motion run in Studio: intro bulbs hold one pattern over 4 samples at 0.35 s with `DevReducedMotion` on and alternate with it off; seen on screen: HUD pops, "HIGH FIVE!", "THEIR POINT", "LOCKED IN!", "WHOOSH!". Not run: the `Sfx` call list per event, a blink-rate count, reduced motion on the other six games | **not verified** (partial) | `750x381-runescape-intro-reduced-motion`, screenshots |
| 4 | 0 unintended overlaps and play minimums hold in every state on three devices | `overlap-audit` modules: FAIL on every game and device (raw 98 to 2158; foreground 0 to 209); play minimums rest on the passing `gamelayout`/`arcadelayout` specs; Studio check at mid-play only, not every state | **fail** | `audit-results.md` |
| 5 | Replay-contract checksums unchanged; Results score equals the game's own final score for one round of each of the five | `replaycontract` 77/0. Rounds: Snake 1=1, Snack Drop 10=10, Run and Escape 11=11 pass; Basket Toss only 0=0 (a scored round was not read at the HUD); Mountain Racers no scored finish | **partial, not verified** | `score-compare.md` |

### R-0033
| # | Criterion | Result | Evidence |
|---|---|---|---|
| 1 | Retro read on all 7, contact sheet on 3 devices plus Daniel's eyes | **not verified**: judge A1 lowest 5 (Snake, Snack Drop, Bagel Tennis); Daniel has not looked | `judge-built-1.md` |
| 2 | No round buttons or pills, no nested rectangles, own silhouette per role | **not verified**: `arcadescreens` (398/0) passes the scan for rounded corners; judge A2 lowest 3 to 4 (nested panels in Basket Toss, Brick Buddies, Snake intro; the pills it saw are the venue's tournament banner and Results card) | `offline-checks.md`, `judge-built-1.md` |
| 3 | Brief and mockup name the references; Daniel approves before the build | pass on paper: references in `docs/ui/arcade-retro-style.md` and the packs, approval recorded in `docs/cards/arcade-hud-juice.md`; Daniel's own look stays open | packs |
| 4 | Nothing flat; idle, hover and pressed per control | **not verified**: judge A3 lowest 3 (Bagel Tennis table flat); hover and pressed not seen with a mouse in the phone simulator; Daniel's eyes | `judge-built-1.md` |
| 5 | No own-name box, turn ring without a face | pass for the seven arcade screens (no own-name or portrait box on any captured screen; `gamelayout` passes). The venue waiting panel still shows an avatar circle (not arcade shell) | screenshots |
| 6 | Laid out as classic retro games; balanced negative space | **fail** (judge A5 lowest 4) | `judge-built-1.md` |
| 7 | Looks complete; HUD grouped; no large empty region | **fail** (judge A6 lowest 4: empty bands at 401x778 and 1375x1032) | `judge-built-1.md` |
| 8 | Focus stays on the play field | **fail** (judge A7 lowest 4: tournament banner pulls the eye) | `judge-built-1.md` |
| 9 | Game screen is the biggest part of the UI (about 90 percent), frame matches station | **fail** (judge A8 lowest 3: Snake on tablet, about 35 percent; phone portrait shows large green or purple bands; Racers in portrait about 40 percent of the height) | `judge-built-1.md`, `401x778-racers-mid` |
| 10 | One text size per element type | **not verified**: judge A9 6; `arcadescreens` text-size ratchet 0; the word callout font `Arcade` is flagged by the style check | `audit-results.md` |
| 11 | Every element has a function | **fail** (judge A10 lowest 4: unlabelled Basket Toss meters, duplicate heart and flame counters, empty striped side columns) | `judge-built-1.md` |
| 12 | No overlap, aligned; judge 8+ on A12 and A13; audit reads 0 | **fail** (overlap-audit not 0; the Aura Tournament banner covers the field on Snack Drop, Brick Buddies, Bagel Tennis; judge A12 3, A13 4) | `audit-results.md`, `judge-built-1.md` |
| 13 | Independent Haiku judge: every line 8+ on every game | **fail**: judge round 1 on the built screens: FAIL | `judge-built-1.md` |

The ledger lists 13 criteria for R-0033. Criteria 1, 3, 4 and 13 also wait for Daniel's own look (the PO's rule), so they stay open even where a check above passes.

Judge, lowest line per game (id, score): Snake A8 3; Snack Drop A2 3 and A12 3; Basket Toss A4 4; Run and Escape A6 4; Mountain Racers A12 3; Brick Buddies A12 3; Bagel Tennis A3 3 and A12 3. Lines under 8 anywhere: all fifteen (lowest per line: A1 5, A2 3, A3 3, A4 4, A5 4, A6 4, A7 4, A8 3, A9 6, A10 4, A11 6, A12 3, A13 4, A14 4, A15 6). PASS or FAIL: FAIL. Read the judge with two cautions: Haiku scored the whole captured frame, so the venue's tournament banner, leaderboard boards and Results/waiting cards (not the arcade shell) pulled A2, A7, A12 and A13 down; and it saw a stand-in partner for the two-player games. A shell-only re-judge with the banner closed would separate the two. This report does not loop or fix.

## Other checks

| Check | Result | Evidence |
|---|---|---|
| Two-tap Leave (1375x1032, Snack Drop, real taps) | pass: first tap shows "Sure?" and the round continues (clock 52); a second tap after the guard forfeits and shows the Results card ("Time's up!", score 0). Bagel Tennis first tap shows "Sure?". The phone-sized simulator did not register the mouse tool's taps (750x381 attempts, screenshots `750x381-leave-tap-attempt-*`), so phone Leave taps were not seen | `1375x1032-snackdrop-leave-tap1-*`, `...-tap2-results`, `1375x1032-bageltennis-leave-tap1-sure` |
| Snack Drop move pad | present bottom-left on all three devices; the keyboard moved the player; pad is 105x60 | `750x381-snackdrop-play-move-pad`, `1375x1032-snackdrop-mid` |
| Racers far road edge (TrackAhead) | seen: both edges run to the vanishing point on 750x381 and 1375x1032; no gap or pop-in seen in two stills (not a motion test) | `750x381-racers-mid`, `1375x1032-racers-mid` |
| Brick Buddies and Bagel Tennis with a second player | Studio gives one player and the station waits ("Waiting for a player"). I ran the real server game modules for the player plus a scripted stand-in partner through the real remotes (`tools/verify-harness.luau`); the station, seat and payout layer was skipped and the Results card was fed a made-up payload | `750x381-brickbuddies-waiting-panel-no-second-player`, `tools/` |
| Studio sync | two scripts (`StationService`, `MountainRacers`) were stale in Studio (Rojo was down) and were put right from the repo through the report receiver; 0 differ after | this report |

## Findings (failures; the PO makes tickets)

| # | Requirement | What was seen | Evidence |
|---|---|---|---|
| F1 | R-0033, R-0024 | The Aura Tournament banner (venue system, `Tournament` ScreenGui) sits over the arcade play field, time plate and intro card on phone and tablet: Snack Drop, Run and Escape, Brick Buddies, Bagel Tennis | `401x778-brickbuddies-mid-tournament-banner-over-field`, `401x778-bageltennis-mid-tournament-banner-over-field`, `1375x1032-snackdrop-leave-tap1-sure-tournament-banner-over-field` |
| F2 | R-0024 4 | `overlap-audit.luau` FAIL on all games: the new shell's layered stage art has no `IntendedOverlap` marks (or the audit needs a rule for stage layers) | `audit-results.md` |
| F3 | R-0033 9, R-0024 1 | Field size and empty bands: phone portrait leaves large bands above and below the field (Snake, Run and Escape, Racers, Basket Toss, Snack Drop); Snake on 1375x1032 is about 35 percent of the view | `401x778-*`, `1375x1032-snake-mid-score1` |
| F4 | R-0024 2 | Brick Buddies and Bagel Tennis have no intro card (`shell:intro` is never called) | `750x381-*-no-intro-card` |
| F5 | R-0033 4 | Bagel Tennis table renders as large flat teal rectangles on a flat blue plane (the known `tableTile` defect from the live-finish pack, still open) | `750x381-bageltennis-mid-their-point`, `1375x1032-bageltennis-mid` |
| F6 | R-0033 11 | Basket Toss's blue tick bar and grey power bar are unlabelled; Brick Buddies heart and flame counters read as duplicates; side columns of Brick Buddies and Snake carry no function | `1375x1032-baskettoss-mid`, `750x381-brickbuddies-level2` |
| F7 | R-0024 5 | Basket Toss round 1 showed `Score 2 · 1 baskets from 12 shots` but three later rounds with timed 0.3 to 0.5 s holds scored 0 baskets; Racers: a blind-steered run does not finish within the 100 s limit (18 crashes) | `score-compare.md` |
| F8 | R-0033 12 | Portrait tablet (1032x1375): the Leave hit is 33x33 (under the 44 px minimum; MAJOR from the style check). The phone-landscape and tablet-landscape hit is 45x45 | `audit-results.md` |
| F9 | R-0033 2 | The venue Results card and waiting panel (not the arcade shell) still use pill buttons and an avatar circle; outside this wave's scope, noted by the judge | `750x381-racers-lobby-waiting-panel` |

## Notes on how the checks were run

- One lock owner `verifier-arcade-refresh`. The landscape stretch ran about 16 minutes in one hold (flagged OVERLONG, nobody was queued); I released and re-acquired the lock before the portrait and tablet stretches, each about 4 to 6 minutes.
- Snake on 750x381 and 401x778 was seen at intro and field only: with no steering input the snake crashes within a second of the start, and keypresses cannot be timed against a random apple. The scored Snake round came on 1375x1032 where the first apple was straight ahead.
- Helper scripts I used are saved under `docs/reviews/arcade-refresh-verify/tools/` (they were removed from `scripts/studio/` so they do not enter the tree check). `reports/` was not used: the screenshots come from the MCP tool's capture folder and were copied in.
- Not run: `ui-reviewer` Part 2 contact sheet and compare image, `playtester`, the `Sfx` call list, a real two-player station match, results states on the tablet for most games, the 401x778 results states.

## Hand-off
- Done: seven requirements checked; five set `verified` (R-0028 to R-0032); R-0024 and R-0033 stay `built` with notes; evidence folder and report written.
- Unverified: R-0024 criteria 1 to 3 and 5 (Basket Toss and Racers rounds), R-0033 criteria 1, 2, 4, 10 and Daniel's look (1, 3, 4, 13); a real two-player station match; phone-size Leave taps.
- Files held: `docs/product/ledger.json` and `docs/reviews/arcade-refresh-verify*` (released after the commit).
- Next session needs: a ticket for F1 and F2 first (they decide whether a re-judge passes), then F3 to F6; re-run the judge on a shell-only capture (tournament banner closed) so shell defects and venue overlays are scored apart.
- Outstanding items (Backlog cards): `Arcade: tournament banner over the game screen` (F1); `Arcade: overlap-audit marks for stage layers` (F2); `Arcade: field size and empty bands in portrait and on Snake tablet` (F3); `Arcade: intro card for Brick Buddies and Bagel Tennis` (F4); `Arcade: Bagel Tennis table tile` (F5); `Arcade: labels or removal for Basket Toss meters, heart and flame duplicates` (F6); `Arcade: score-above-zero rounds for Basket Toss and Mountain Racers and a Snake apple test aid` (F7); `Arcade: Leave hit under 44 px on the portrait tablet` (F8); `Arcade: re-judge round 2` and `Daniel: look at the arcade screens` (R-0033 1, 3, 4, 13); `Arcade: real two-player station run with reduced motion for the six other games`.
