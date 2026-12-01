## Code review: game-bottle-splash-team (review)
Lane: Game design · Risk: normal · Trends brief: current (review by 2026-12-31). The brief did not change what I checked (no duels, pets or paid-random items in this diff).
Quality lessons applied: none touch this diff (no venue art, sign or model change was reviewed by eye; Studio not run).

**Verdict:** ready (no Blocker, no Major). 5 Minor findings. Criteria U1 and the Studio playtest still need Studio.

**Checks:** `lune run tests/run bottlesplash`: 17,513 checks, 0 failed (spec and scenario). Also green: gameregistry, venuelayout, economy, howtoplay, gamelayout, arcadelayout, arcadescreens. `stylua --check` is clean on every Bottle Splash file. `scripts/check.sh --summary` is red, but only for another agent's work: `src/server/Games/SnackTray.luau` (type error, lint, missing from `Config.GameNames`), `traytilt.spec` and `snacktray.scenario` (files missing). None of these is a Bottle Splash file.

Scope check: no change to `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema` or `Net` (git diff is empty for them). Risk stays normal.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | src/server/Games/BottleSplash.luau:56-67, Config.luau:1005-1006 | The server trusts the client's `t` inside a window of 1 s ahead and 2 s behind its own clock. Belt visibility and the gold window are judged on that `t`. | A modified client can send a time in the past or future to tap a bottle that is off the belt for the server, or to make a double with taps 2 s apart. Autoplay is the real gain. Damage is capped at 4 tickets a round, `VersusDailyCap` and `CoopSteps`, so this is Minor. | Cut `TimeSlack` to about 0.3 and `PastSlack` to about 0.7 (one gold window plus lag). Then note it as accepted in the pack. |
| Minor | src/server/Games/BottleSplash.luau:78, src/shared/Sim/BottleSplash.luau:140 | `gold1` counts as a valid input for the idle gate (`CoopRules.hasInput`, `MinInputs` 3). | An AFK pal taps 3 gold bottles that the active player lights, then collects full pay. Splash taps on the pal's own colour would be the stronger proof of play. | Count only `splash` and `double` toward the gate, or count `gold1` at most once. Decide with the economy analyst. |
| Minor | src/client/Games/BottleSplash.luau:337-345 | The client predicts its own tap and never reconciles. A tap the server drops (past `PastSlack`, `MaxTaps`, a clock jump) still lights a splash, a pip and a wave on that screen. | On a player with a lag spike over 2 s the card can show 3 pips while the server pays 2. No value is lost or gained: the server pays from its own sim. Only the display disagrees. | Ignore for now, or in `onState` re-sync from the server's `ev.waves` and `ev.splashes` totals (they are already in each event). |
| Minor | src/server/StationService.luau:277-307 | The `waves` branch pays `players[1]` in a Studio bot match: `botMatch` is only read in the default branch. The sim is `solo` when `#ctx.players == 1` even with a bot seat. | In Studio only: a lone player with the dev bot seat makes doubles with one tap and gets full pair pay, not the practice or zero pay. The `levels` branch has the same gap. | Pay 0 when `botMatch`, as the default branch does. Studio only, so no live effect. |
| Minor | docs/cards/game-bottle-splash-team.md:7-16, 37-42 | The Status table and the Test plan still show `[ ]` and `todo` although the specs exist and pass. | The card looks unbuilt to the next agent. | Tick Built and set L1 and L2 rows to pass. Leave U1 for the Studio lane. |

**Server authority (checked, no finding):**
- Tap shape: `id` and `t` must be numbers, not NaN, `id % 1 == 0` (this also rejects inf). Unknown or negative ids return `none` from `Sim.tap`. Input before `start` is rejected because `startAt` is 0 and `t < now - PastSlack`. `payload.forfeit` only leaves for the sender.
- Rate: `MinTapGap` and `MaxTaps` 300 apply per player. `matchLimiter` (30 a second, burst 120) and payload-size checks sit in front in `StationService`.
- Replays: `s.hit[id]` stops a second splash. A `theirs` tap changes nothing and is not counted.
- A client cannot act for the other player: `index` comes from the seat, never from the payload.
- Gold slack: the server and the client sims both use `GoldWindow + LagSlack` (`Sim.new(seed, solo, C.LagSlack)` on both sides), so a double on one screen is a double on the server. Spec "B1" and the scenario "judges the gold window itself" cover it.
- Leaks: `destroy` sets `alive = false`, so the delayed finish is a no-op. The client disconnects `RenderStepped`, and `fx` frames are destroyed when their time ends or their parent goes. No tween is used. Cells are destroyed once past `nextId`.

**Co-op payout path (checked, no finding):**
- `StationService.payout` `waves` branch: `min(perWave * waves, maxTickets)`, `recordPair` only with two players, leaver paid 0 with outcome `forfeit`, stayer paid for the waves done. The idle gate (`payCoopSeat` -> `CoopRules.hasInput`), practice (`payCoopPractice`, from the `CoopPractice` pool key) and `payMatch` with `CoopSteps` come through the shared function. The `VersusDailyCap` applies through `payMatch`. Scenarios cover 2 waves, 4 waves, idle pal, CoopSteps 6 + 4, practice, no-wave practice and a leaving pal.
- `BottleSplash:leave` returns nil, but it calls `finish`, which ends the match, so `StationService.leave` takes the right path.
- PO decisions: 8 splashes a wave (`WaveSplashes`), a miss costs no time (no clock change in `Sim.tap`), practice pal half lit (`s.solo` makes a double of one tap, spec "practice"), pal leaves ends the round and pays waves done (scenario). All met.

**Acceptance criteria**
| Criterion | Status | Where |
|---|---|---|
| B1 pure, deterministic sim | met | `src/shared/Sim/BottleSplash.luau` (SeedMix, no `math.random`, `round3`); spec "B1" |
| B2 server game, judged taps, slack | met | `src/server/Games/BottleSplash.luau:44-79` |
| B3 registered, Config, HowToPlay | met | `GameRegistry.luau:26`, `StationService.luau:39`, `Config.luau:319,664,989`, `Main.client.luau:61` |
| B4 economy, caps, gate, practice, simulator | met | `StationService.luau:277`, `tests/lib/economy.luau:33,246`, economy spec |
| B5 colours and gold, left plaque YOU | met in code, needs Studio for the look | spec; `client/Games/BottleSplash.luau:113-118` |
| B6 two cabinets, `Venue.add*`, venuelayout | met | `Venue.luau:1057,1731`, `VenueLayout.luau:716`; venuelayout spec passes |
| B7 no loss framing | met in code (cyan water, no red, no buzzer) | client file; needs Studio for the look |
| U1 cell 72 px, clear of zones | needs Studio | `BottleSplashLayout` (`MinCell`); `measure-ui.luau` |

**Missing or untestable criteria:** nothing covers the forged-time bound (Minor 1) or the bot-seat payout (Minor 4) beyond the scenario "taps the server does not believe". The idle gate does not say whether `gold1` is a valid input (Minor 2).

**Missing tests:** none blocking. A scenario for the Studio bot seat would close Minor 4.

**Test plan**
| Row | Layer | Exists | Passes |
|---|---|---|---|
| B1, B5 | L1 `bottlesplash` | yes | yes |
| B3 | L1 `gameregistry` | yes | yes |
| B2, B4 | L2 `bottlesplash.scenario` | yes | yes |
| B4 | L1 `economy` | yes | yes |
| B6 | L1 `venuelayout` | yes | yes |
| U1 | L4 `measure-ui.luau` | n/a (Studio) | not run |

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| U1 and B5 and B7 look at 750x381 | Needs Studio | docs/cards/game-bottle-splash-team.md | `measure-ui.luau` and a playtest at SportsCourt |
| Tighten `TimeSlack` and `PastSlack` | Decision for the economy analyst | docs/cards/game-bottle-splash-team.md | scenario with a forged time |
| Idle gate and `gold1` | Shared rule with `coop-shared` | docs/cards/coop-shared.md | economy analyst run |
| Bot seat pays in the `waves` and `levels` branches | Studio only | docs/cards/coop-shared.md | scenario with `botSeat` |
