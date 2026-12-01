# PO progress note

The hand-over between PO sessions. The PO updates it at every dispatch, close-out and rotation. Keep it under 60 lines. Last updated: 2026-11-30 by PO 5 (`local_a5864a8d-0259-4214-9224-59f37f39494b`). The long note before this date is in git history (`c7ccda7`).

## State

- Ledger: 63 requirements. 12 `verified`, 32 `built`, see the summary command, 2 `clarified` (R-0025, R-0053). Run `python scripts/ledger.py summary`.
- No session pushed or published. Publishing stays Daniel's.
- PO 2 closed the launch blockers. R-0056 season wheel is `built` (`f73d79b`). Verify batch 4 (`32789ec`) passed the backup export. The open season cabinet waits for season content.
- Backlog sort (PO 2): 15 cards to Done, 2 to Cancelled, 87 left.
- Gate eyes-on plan: R-0057 to R-0063 `ticketed`, packs `docs/cards/gate-*.md`, rules `docs/ui/principles.md`, findings `docs/reviews/gate-shots-po-eyes-2026-11-25.md`. Trello cards 374 to 380.
- A PO session is always top level (Daniel, 2026-11-25, `ddcf476`).

## Public launch plan (PO 5, Daniel 2026-11-30)

Plan: `C:\Users\danie\.claude\plans\we-re-on-the-right-goofy-pizza-of-e0af458f-3982-4a69-8bc7-b004b38ea331.md`, approved; Daniel set it as his /goal. Ledger R-0068 to R-0075 (`9744492`). Builders run as background subagents of the PO (sessions cannot start from a hand-over turn).

| Ticket | Req | State |
| --- | --- | --- |
| T1 `remove-stadium-and-ball-pit` | R-0068, R-0075 | `built` (f25c276) |
| T2 `remove-aura-pill` | R-0069 | `built` (dea1357) |
| T3 `pets-only` | R-0070 | built (d6e27f7), Opus review and economy pass |
| T4 `pet-book` | R-0070 | built (0d03070); fix open: 2 full card rows at 750x381, rail buttons 56 |
| T5 `pets-90` | R-0071 | batch 1 of 6 built (e172812, place v736); batch 2 stopped (Studio 3D view blank), 9 meshes made |
| T6 `npc-real-looks` | R-0072 | built (8721161); fix open: drop 3 faces not right for kids; 9 pants accepted; live face load in Daniel's private test |
| T7 `coop-games` | R-0073 | Daniel picked Snack Tray Tilt, Bottle Splash Team, Mole Mallet, Tower Stack Together |
| T8 `claw-machine` | R-0074 | slices A and B built (6ca96bc, 885cb97); slice C (venue) open; Studio motion check open |

Next: Wave B after T3 (T4, T6, T5 art), then T8, then the games, then the close (rehearsal, backup, save, digest). No push, no publish.

## Launch mode (Daniel, 2026-11-30: live within 48 hours)

Plan: `C:\Users\danie\.claude\plans\temporal-tumbling-raven-of-8b48d498-e93b-4f7d-b2de-e068ae8e0f62.md`, approved by Daniel.
- Feature freeze. Only a bug that a new player meets in the first 5 minutes on a phone can block.
- One builder session and one Studio user at a time. Code review only for `DataService`, `ShopService`, `ProcessReceipt` or remotes. No UI re-review loop and no verifier before launch.
- Parked until after launch: G2 (R-0058), G3 (R-0059), the verifier for R-0057 to R-0065, cards 440 and 447.
- Daniel 2026-11-30: the shop opens at launch. Bumper cars are off for launch.
- Claude: C1 to C7 done on 2026-11-30. Digest: `docs/releases/2026-11-30-launch-digest.md`. Place saved as version 728, not published.
- Daniel 2026-11-30: aura battles hidden (R-0066, `Config.AuraBattles.Live = false`, built). Pets give aura, starter pet DicePup, cyan aura pill (R-0067, built).
- Daniel: D1 questionnaire, D2 store page, D3 Max Players 12, D4 private publish, D5 two-player test with one Small pack purchase. Then go public.

## In flight (gate wave)

Started under Daniel's standing order to clear the backlog quickly (2026-11-25, and "lets continue knocking out this backlog" on 2026-11-29). Sonnet builders, shared tree, disjoint files.

| Ticket | Req | State | Note |
| --- | --- | --- | --- |
| `gate-g1-shot-codes` | R-0057 | `built` | review ready |
| `gate-game-screens` | R-0062 | `built` | 12 Backlog cards |
| `gate-hud-fixes` | R-0060 | `built` (e70d8b1) | cards 395 to 405 |
| `gate-venue-dress` | R-0063 | `built` | V2, V5 to V8 captures in 2b85003; rehearsal stretches 3 and 4 not run |
| `gate-panel-fixes` | R-0061 | `built` (716c2a2) | UI gate not verified; cards 416 to 423 |
| `aura-arcade-name` | R-0064 | `built` (655b654) | card 424 (lobby ceiling hides the name sign) must be fixed before a publish; cards 424 to 434 |
| `medium-pack-bonus` | R-0065 | `built` (263673d) | 350 tickets for 150 Robux, tag `+50 bonus` |
| `gate-g2-shot-states` | R-0058 | open | A6: 22 of 24 match on 9058aa7. Cards 447 (wheel pictures), 440 (party lamps). Proposal "Finish gate G2: wheel pictures, party lamps, last captures" waits for Daniel's click; it captures 6 shots only (token care) |

## Next (in order)

1. Finish G2 (the proposal above).
2. `gate-g3-eyes-on-pass` (R-0059) after G2 A6 passes. It also adds "run the gate before a publish" to `docs/launch-checklist.md`. V6, H1 and H3 (card 445) go to G3.
3. One verifier session for R-0057 to R-0065 (`docs/product/verifier-brief.md`).
4. Door colours (card 119, PO decision).
5. Low priority: R4 (Dev Pulse #373) ledger entry and pack. Card 6af5dc12 Quests and Aura layouts pack.
6. Rotate PO 3 at the next session start (about 150k tokens used). The next PO must be top level.

## Decisions 2026-11-29

- PO decided cards 118, 119, 200, 265, 302, 339, 343 and 258 (1, 2, 4). Table and reasons: the PO 3 notes folder, `decision-cards-2026-11-29.md`. Comments are on the cards.
- Daniel: card 337 option (a), a report at a 0-0 tie ends the battle. Public name "Aura Arcade" (R-0064), and player text says "aura battle", not "mog". Ads: stage 1 at launch (100,000 Robux over 7 days). Whose Robux: ask Oblivonize before the campaign. Card 79 cancelled.
- R-0055 `built` (63f9c36).
- Daniel: "Give Medium a bonus" (R-0065). PO accepted 350 tickets at 150 Robux.

## Open decisions (ask Daniel in chat)

- R-0025 aura battle UI criteria and R-0053 (parked by "finish what is open first") stay `clarified`.

## Standing answers from Daniel

- Season wheel shows in the list only. Aura P7 is opt-in, display names only. The versus cap stays rolling 24 h.
- The PO approves cosmetics (card 105) and progression visuals (card 199).
- Process decisions go to the active PO, not to Daniel (`docs/product/active-po.json`).
