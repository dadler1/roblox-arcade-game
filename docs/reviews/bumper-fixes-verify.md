# Verification: R-0044 bumper cars, fixes 314 to 316 (wave bumper-fixes)

Verifier `verifier-bumper-fixes`, 2026-11-18, git HEAD `f6a5fbe` (commits under test `b206822` 316, `a96c4aa` 315, `182058a` 314, on top of `ee82817`). Studio place "The Mog Arcade", saved version 665 (not saved or published by me). No computer-use input, no `user_mouse_input` / `user_keyboard_input`, Studio at BelowNormal, the lock taken for 3 stretches (each under 5 minutes), nothing pushed, no game code, Config or spec changed.

**Studio was behind git and was put right by the pre-authorised script push.** The first sync check said `4 differ`: `client/BumperDrive`, `server/BumperCarService`, `shared/BumperRules`, `shared/Config` (the files of the three fix commits; Rojo not running). Only those 4 scripts were pushed from git HEAD through the receiver's `/src/<path>` route into the open place (the PO pre-authorised it, as for `verifier-1118-rerun`); nothing else was touched; the re-check said `0 differ (268 scripts)` and every later `restore` and `prepare` said the same. The venue is unchanged (7080:1928315745), so the place was not saved and the venue backup was not redone. Note: the open place now carries these 4 sources at HEAD while the saved version 665 and the published place do not.

Evidence in `docs/reviews/bumper-fixes-verify/`: `bounce-314.txt`, `sitter-316.txt`, `sparks-315.txt`, `regression.txt`.

## Result

| Requirement | Result | Ledger |
|---|---|---|
| R-0044 bumper cars | The three fixes hold in the engine (below). **Not verified**: real keyboard, gamepad and touch input, the bump sound (stand-in), two real players, a real avatar touch-sitting past the keep-out, Daniel's look. Criterion 1 names "keyboard, touch and gamepad" and "a playtester run on 4 devices", which no verifier can press. | stays `built` (notes updated) |

## Method

- **Offline first:** `scripts/check.sh --summary` 221,346 checks, 0 failed, 169 spec files.
- **Stretch 1 (lock 23:05 to about 23:08):** sync check, the 4-script push, re-check `0 differ`; three fresh playtests of the rehearsal (prepare, boot, the stations phase, two hand bounces, stop, restore each).
- **Stretch 2 (23:08:54 to 23:12:01):** one fresh playtest, no kit: card 316 sitters, the safety net forced, the quick-unseat race, card 315 sparks with a client probe.
- **Stretch 3 (23:12:06 to about 23:15):** a fresh playtest: the 61 s creep, the `world` phase (budgets), server and client console, restore.
- The playtest cannot post its report parts (HTTP not configured, `docs/studio-gotchas.md`), so rows are copied from the phase answers into the evidence files.

## Card 314: `bumper_bounce` after the stations phase (182058a)

| Run | Stations-phase row | Hand bounces right after the phase | Relaunch needed |
|---|---|---|---|
| 1 (060541) | ok, reversed 0.03 s after contact | reversed 0.199 and 0.232 s; movedA 2.13 / 2.15, movedB 2.13 / 2.15; upright 0.997 to 0.9998 | no |
| 2 (060638) | ok, reversed 0.07 s | 0.250 and 0.249 s; moved 2.35 / 2.20 | no |
| 3 (060732) | ok, reversed 0.03 s | 0.183 and 0.251 s; moved 2.10 / 2.20 | no |

3 of 3 stations phases ran 14 of 14 and 6 of 6 hand bounces reversed (contact at 0.1833 s, cars upright, speed cap 12.0). No row carried "(the first launch did not take, repeated 1x)" and no reading had a `relaunched` field, so the pass is **not** a pass by retry. The failure of 1118 (first bounce after the stations phase: no contact, endA 12, endB -12) did not recur in 3 of 3 runs. What this cannot say: whether the 0.25 s settle and the pre-clear fixed it or whether the fault was intermittent (1118 hit it 2 of 2). The root cause is still unknown (the build note says the same); the row passes, the cause stays open. If it comes back, the row now reports `movedA`, `movedB`, owner and joints.

## Card 316: a sitter in a free bay (b206822)

| Check | Result |
|---|---|
| `Seat:Sit` into a free parked bay (car 5) | put out at 0.78 s (grace 0.6 s plus one tick); evictions 0 -> 1; avatar on the deck, weld nil, car home by 0.90 s, prompt on. 1118: sitter stayed 12+ s with the car 11.5 studs out |
| re-sit mid-glide (car 3, bay returning) | put out 0.68 s after the sit, evictions 1, car glided home, bay free at 3.58 s, prompt on, never parked under the sitter |
| the net's occupied case, forced: re-seated 18 times through 7.5 s (past the net's 5.0 s deadline) | bay stayed `returning` while anybody sat; evictions 1 -> 13; occupied in 25 samples after 5 s; 0 samples of a parked car with an occupant; the car parked 0.2 s after the last put-out; no "was still returning" warning in the console |
| clean exit (car 4, no re-sit) | evictions 0 -> 0, bay free 3.47 s |
| quick-unseat race (car 4, re-sit at 0.8 s) | put out, evictions 0 -> 1, bay free 3.52 s, car home, avatar on the deck |

All pass. Not shown: the net's own park with an EMPTY seat (the glide parked every bay first; the L2 scenario 2 covers it), the late re-sit at 4.0 s (the loop ended before it; it is the same case as the free-bay sitter), and a real avatar touch-sitting past the keep-out (needs a real client).

## Card 315: car-to-car spectator sparks (a96c4aa)

Two server-owned cars and one watching client (about 35 studs away, range 80), head-on bounces: **3 bumps made 3 bursts** (at the contact point (-70, 0.9, -152)), one pooled `BumperSparks` part, 0 bursts in 2 s of idle with the cars beside each other. 1118 saw 0 for car-to-car. Not covered: the throttle and `SparkMaxPerSecond` cap (two cars make one pair, bumps 3.5 s apart; `bumperrules.spec` has the gate), a scrape, a car re-parked beside another (the reviewer's teleport minor), a six-car pile-up. **The L5 rig cannot cover this** (its fakes run in Lune and its one real client does not touch the rink); the Studio MCP cannot make a second Player. A real two-client Test tab run is a human step: a remote player's car as the spectator sees it, the look of the burst, the sound.

## Regression

| Row | Result |
|---|---|
| 61 s creep (idle by position only) | pass: crept 1.48 studs, released `idle` at 60.5 s, driver on the deck |
| `budgets` | 36 of 36 ("36 budgets within limits") |
| `world` | 21 of 22; `hint_server` failed because I left the avatar on the bumper deck (the row assumes the spawn). From the spawn the hint is `Snake_3`, the expected type: no game fault, not re-run as a row |
| console | server 2 of 2, client 1 of 1: 0 errors, 1 allowlisted warning each (a playtest without a mog battle or tournament) |
| contract, reachability 110 of 110, west_sealed, old_names, sky_door_open, audit_problems | ok |
| restore | 3 of 3 each run; place unchanged; 0 differ |

## Findings and process notes

| # | What was seen |
|---|---|
| 1 | 314: root cause of the old first-bounce no-contact still unknown; passes 3 of 3, may be intermittent. If it returns, read `movedA`, `movedB`, owner and joints from the row text. |
| 2 | `hint_server` assumes the player is at the spawn; any check that moves the avatar before `world` fails it (a test-order trap, not a game bug). |
| 3 | The open Studio place now has 4 scripts newer than saved version 665 (pushed by script, not saved). Daniel's next save, Rojo accept or publish carries them; the 316/315/314 fixes are not live until he publishes. |

## Outstanding items (for the PO to log as Backlog cards)

- Two real clients on the Test tab: spark burst for a remote driver's car, the look, a scrape, a re-parked car beside another, the spark cap (R-0044 AC 9; human).
- Real keyboard, gamepad and touch input, the X, B and Exit-button presses, the bump sound (stand-in), a real avatar touch-sitting past the keep-out (human).
- Daniel's look at the rink (open since the build).
- Daniel saves the place and publishes, so published equals git (the 4 fix scripts are only in the open Studio session).
- Optional: make `hint_server` stand the avatar at the spawn first; `mog_beats` Client timeout (Backlog 317) and flash safety (Backlog 318) unchanged.
- Code review minors from `bumper-fixes-314-316-code.md` (`pairState` cleanup, a teleport spark filter) are polish, still open.

## Hand-off

- Done: sync put right by the 4-script push, 3 fresh-playtest bounce runs, 316 sitter, net and race checks, 315 spark count, creep, world and console rows, restore.
- Unverified: R-0044 stays `built` (real input, two real players, sound, Daniel's look); no requirement reached `verified`.
- Files held: `docs/product/ledger.json` (notes only) and `docs/reviews/bumper-fixes-verify*`; released after the commit.
- Next session needs: this file and `docs/reviews/bumper-fixes-verify/*.txt`.
- Outstanding items: the list above.
