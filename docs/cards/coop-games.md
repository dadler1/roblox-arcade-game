# Card pack: Co-op games menu (T7)
Slug: coop-games · Trends brief: current (review by 2026-12-31) · Date: 2026-11-30
Requirement: R-0073
Lane: Risk high
Risk: high (every game touches payout and ticket paths)

This pack is a menu. Daniel picks which of the 5 games to build. Each chosen game becomes its own card with its own pack and `ui-designer` mockup.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (pick games) | [ ] |
| Built | [ ] |
| Code review (docs/reviews/coop-games-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked after build, if Economy lane | [ ] |
| Playtested, if player-facing | [ ] |
| Close-out: every outstanding item is its own Backlog card (`docs/workflow.md`) | [ ] |

## Acceptance criteria
Per chosen game (all [spec] unless tagged):
- [spec] The game is registered in `GameRegistry`, `Config` (`GameNames`, `SeatsRequired`, `Payouts`) and `HowToPlay`, and its cabinet stands in the reserved slot.
- [spec] Co-op games: two seats, one shared score, each player has a visible role, no chat needed.
- [spec] The server runs the same `Sim/` module as the client and decides the payout. Clients send inputs only.
- [spec] A round pays as in the table below. No daily ceiling rises (versus cap 60, arcade pool 90).
- [spec] No loss framing: a lost round shows a shared line ("you built 23 floors"), never which partner failed.
- [ui] Retro pixel art, phone landscape 750x381, touch targets big, checked with the device matrix (per game, after its mockup).
- [economy] Payout rates match `docs/reviews/coop-games-economy.md`. The simulator has the game in `ASSUMPTIONS`, `basePayout` and `isVersus`.
- [economy] Co-op rounds need at least one valid input per player to pay (idle-partner gate).
- [economy] Solo games have a per-round maximum (Mole Mallet 50 boops, Ramp Roll 400 points).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| Sim is deterministic and replay equals client score (each game) | L1 | `lune run tests/run <game>` (new spec per game) | tests/specs/<game>.spec.luau | todo |
| Registry, Config, HowToPlay rows agree | L1 | `lune run tests/run gameregistry` | tests/specs | todo |
| Server decides payout, caps hold, idle-partner gate | L2 | `lune run tests/run --layer L2` (new scenario per game) | tests/scenarios | todo |
| Payout rates and caps | L1 | `lune run tests/run economy` | docs/reviews/coop-games-economy.md | todo |
| Data and receipts untouched, tickets via `DataService.addTickets` | L2 | `lune run tests/run --layer L2` plus code-reviewer on Opus and a re-run after fixes | docs/reviews/coop-games-code.md | todo |
| Cabinet fits slot, no overlap | L1 | `lune run tests/run venuelayout` | tests/specs | todo |
| Cabinets stand in the venue | L3 | `studio-rehearsal` skill | docs/reviews | todo |
| Phone, tablet and desktop layout | L4 | `scripts/studio/measure-ui.luau` per game | docs/ui/<game>.md | todo |

## Verdict
Needs decisions: the menu is ready, and Daniel picks the games and answers 3 questions.
1. The designer proposed 2 tickets per unit for the co-op games. The economy check says this pays 1.8 to 3.6 tickets per minute against 1.0 for Brick Buddies, so this pack uses 1 ticket per unit.
2. Co-op games need a partner. A player with no friend online cannot use 3 of the 5 cabinets unless there is a solo practice mode.
3. The same-friend diminishing rule would cut co-op pay too early. A small `StationService` change is needed (`CoopSteps`).

## Daniel's pick (2026-11-30, in chat)

Daniel chose 4 games to build before the public launch: **Snack Tray Tilt, Bottle Splash Team, Mole Mallet and Tower Stack Together.** Ramp Roll is not picked; it goes to the Backlog.

PO 5 decisions (2026-11-30, routine design, the recommendations of this pack): solo practice mode yes, `CoopSteps` yes, idle-partner gate yes, footprints w 7 yes, 1 ticket per unit (the economy value).

Build order: Mole Mallet first (no shared co-op work), the shared co-op work next (Risk high, Opus code review), then Snack Tray Tilt, Bottle Splash Team and Tower Stack Together. One build ticket per game: `game-mole-mallet`, `coop-shared`, `game-snack-tray-tilt`, `game-bottle-splash-team`, `game-tower-stack-together`. Each game gets a ui-designer mockup before its build.

## The menu

| # | Game | Kind and slot | Round | Payout (checked) | Size | Risk |
|---|---|---|---|---|---|---|
| 1 | Snack Tray Tilt | co-op, PartyRoom `ShuffleSlide` | 2-3 min | 1 ticket per tray cleared | M | Replaces versus Shuffle Slide; two flipped views |
| 2 | Bottle Splash Team | co-op, SportsCourt `BottleSplash` | 60-90 s | 1 ticket per wave (max 4) | S-M | Lag in the gold-bottle window; water look, no glass |
| 3 | Tower Stack Together | co-op, RetroCorner `TowerStack` | 60-120 s | 1 ticket per 10 floors (max 6) | M | Drop timing and lag; 7-wide cabinets leave 2 studs gap |
| 4 | Mole Mallet | solo, VideoAlley `MoleMallet` (Trello G5) | 45 s | pooled, 1 per 5 boops, Share 20, max 50 boops | S-M | Low |
| 5 | Ramp Roll | solo, SportsCourt `RampRoll` (Trello X3) | 60 s | pooled, 1 per 40 points, Share 20, max 400 points | M (L with a world ball) | World ball must match screen; never use the real game's name |

### 1. Snack Tray Tilt (co-op)
- Pitch: two players sit at the two ends of a table and tilt one serving tray together to roll snacks into matching cut-outs.
- Goal and MDA: M: player 1 tilts left and right, player 2 tilts toward and away. Three snacks can fall off before the tray is lost (one shared count). D: both make small moves together and read the other tilt. A: fellowship and silly near-misses. Needs: relatedness (neither can win alone), competence.
- Phone: two big arrow buttons per player, showing only that player's axis. Keys A/D and W/S.
- Round: 2-3 min. One tray is one level, a new layout every 40-60 s.
- Slot: `ShuffleSlide`, 6w x 8 deep, 3 tables on the west wall, seats at the two ends.
- Payout: 1 ticket per tray, from the 60 versus cap.
- Build: M. `Sim/TrayTilt` (deterministic, no engine physics), server game, client screen, Config, HowToPlay, table model (reuse the Bagel Tennis table shell), Sim and L2 tests.
- Risk: it drops Shuffle Slide (versus). Daniel asked for co-op, so this is on purpose.

### 2. Bottle Splash Team (co-op)
- Pitch: two water squirters splash bottles on a belt. Gold bottles need both players within 0.5 s.
- Goal and MDA: M: tap a bottle, the arc aims itself. Blue bottles are player 1, orange are player 2. A miss takes time off one shared clock. D: players watch each other and time double splashes. A: fellowship, challenge, a big splash. Needs: relatedness, competence.
- Phone: tap the bottle. Large targets, auto-aim.
- Round: 60-90 s, a wave is about 20 s.
- Slot: `BottleSplash`, 2 cabinets at pitch 10 (a 7-wide two-seat cabinet fits).
- Payout: 1 ticket per wave, max 4.
- Build: S-M. `Sim/BottleSplash`, server game, client screen, Config, HowToPlay, two-seat cabinet, tests.
- Risk: the server judges the gold window by the tick each client sends. Bottles pop corks, no broken glass.

### 3. Tower Stack Together (co-op)
- Pitch: two friends build one tower by taking turns to drop a swinging block.
- Goal and MDA: M: a block swings, a tap drops it, overhang falls off. Turns go P1, P2, P1. A perfect drop grows the block back. D: each player sets up the next drop for the partner and tension rises with height. A: fellowship, then challenge.
- Phone: one big DROP button or a tap anywhere. A colour ring shows whose turn it is.
- Round: 60-120 s. It ends when a block misses.
- Slot: `TowerStack`, 3 cabinets on the RetroCorner arc (pitch 9.0).
- Payout: 1 ticket per 10 floors, max 6.
- Build: M. `Sim/TowerStack`, server game (Brick Buddies pattern), client screen, Config, HowToPlay, retro sheet, two-seat cabinet, tests.
- Risk: lag. The client sends the tick of the drop, and the server accepts it in a slack window. If `venuelayout.spec` fails, use 2 cabinets.

### 4. Mole Mallet (solo)
- Pitch: boop cheeky moles in hard hats with a squeaky mallet before they duck.
- Goal and MDA: M: 9 holes, moles rise in a seeded pattern, golden mole is 3 points, a sleepy cat costs the combo. D: speed rises and a combo builds. A: challenge, play. Needs: competence.
- Phone: tap a hole (3x3 grid). Keys Q-W-E, A-S-D, Z-X-C.
- Round: 45 s. Slot: `MoleMallet`, 3 cabinets in the VideoAlley wall row.
- Payout: pooled, 1 ticket per 5 boops (5.0 to 7.0 tickets per minute), Share 20, max 50 boops.
- Build: S-M. `Sim/MoleMallet`, server game on `SoloReplay`, `GamePayouts` row, client screen, Config, HowToPlay, cabinet, replay spec.
- Risk: low. Soft tone: a squeak, no hit sounds.

### 5. Ramp Roll (solo)
- Pitch: roll 9 balls up a long ramp into rings worth 10 to 50, with a bonus cup at the top.
- Goal and MDA: M: one tap locks the swinging aim, a second tap locks the power. The path is calculated. D: players learn the power for each ring and go for 50. A: challenge with a fairground feel.
- Phone: two taps on one big ROLL button.
- Round: about 60 s (9 balls). Slot: `RampRoll`, 6 lanes, each 6w x 18 deep.
- Payout: pooled, 1 ticket per 40 points (3.6 to 6.4 tickets per minute), Share 20, max 400 points.
- Build: M (L if the world lane shows the ball). `Sim/RampRoll`, server game on `SoloReplay`, client screen, Config, HowToPlay, lane model, replay spec.
- Risk: screen only at launch. Never use the real game's name.

## Daniel to approve
- [ ] Which games to build. Recommendation: build 1, 2, 4 first, then 3, then 5.
- [ ] Snack Tray Tilt takes the Shuffle Slide slot, so versus Shuffle Slide leaves the plan. Recommendation: yes.
- [ ] Co-op payouts share the versus cap of 60 and use 1 ticket per unit (not 2). Recommendation: yes.
- [x] Add a solo practice mode for co-op games (one player, pool key `CoopPractice`, Share 10, half the tickets, pays only for progress). Recommendation: yes.
- [x] Add `Config.DiminishingReturns.CoopSteps` (6 full, 4 half) in `StationService`. Recommendation: yes.
- [x] Add an idle-partner gate: one valid input per player per round to pay. Recommendation: yes.
- [x] Widen the `TowerStack` and `BottleSplash` footprints to w 7 with a seat value. Recommendation: yes.

## Conflicts for Daniel
- The designer proposed 2 tickets per unit and the economy-analyst says 1. I used the economy value. It protects fair-first. Daniel can overrule.
- Arcade pool shares add to 150 against a pool of 90 (seven solo games). A late game can find the pool empty. This is a design choice for Daniel (see the economy report).

## Recommended build order and total estimate
Size units: S = 1 day, M = 2 days, L = 4 days (one Claude session each, with review). Estimates are rough.
1. Shared work first: `CoopSteps` rule, idle-partner gate, practice mode, simulator rows. About 2 days. Risk high: needs `code-reviewer` on Opus and a re-review.
2. Snack Tray Tilt (M, 2 days). Strongest co-op.
3. Bottle Splash Team (S-M, 1.5 days).
4. Mole Mallet (S-M, 1.5 days). Lowest risk, fills VideoAlley. It can go first if Daniel wants a quick win, because it needs none of the shared co-op work.
5. Tower Stack Together (M, 2 days).
6. Ramp Roll (M, 2 days; 4 with a world ball).
Total for all 5: about 11 days of build, plus the shared work 2 days, plus per-game `ui-designer` mockups and reviews. About 13 days. Build three (1, 2, 4) in about 7 days.

## Card spec
The game-designer menu is in "The menu" above (summarised without changes to its numbers, apart from the co-op payout). The full designer text had no extra rules.

## UI brief
No UI change in this pack. `ui-designer` runs per approved game. Retro pixel art per `docs/product/preferences/ui.md`; look up zone colours in `docs/venue-aesthetic-map.md`.

## Economy check
Report: `docs/reviews/coop-games-economy.md`. Verdict: co-op payouts as first proposed change (1.8 to 3.6 tickets per minute against 1.0 for Brick Buddies). Use 1 ticket per unit (Tower Stack per 10 floors, max 6; Snack Tray per tray; Bottle Splash per wave, max 4). The four-game co-op mix caps in 57 min typical, 48 min best. Solo games are ok (Mole Mallet 5.0 to 7.0 tickets per minute, Ramp Roll 3.6 to 6.4). No ceiling rises. Round sizes are guesses: log one analytics event per finished round.

## Proposed docs/design.md changes
- Games table: one row per approved game.
- Economy rules: "Co-op games pay per level inside `VersusDailyCap`. New solo games join the arcade pool. Neither one raises a daily ceiling."
- `docs/arcade-plan.md` 5b: move Tower Stack and Bottle Splash to co-op (2 seats). Replace Shuffle Slide with Snack Tray Tilt.

## Trello description (paste-ready, under 15 lines)
R-0073: 5 new arcade games menu. Co-op: Snack Tray Tilt, Bottle Splash Team, Tower Stack Together. Solo: Mole Mallet (G5), Ramp Roll (X3).
Co-op pays 1 ticket per unit from the 60 versus cap. Solo pays from the 90 pool, Share 20.
Decisions: pick games, practice mode, CoopSteps rule, idle gate.
Pack: docs/cards/coop-games.md. Economy: docs/reviews/coop-games-economy.md.
