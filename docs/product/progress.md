# PO progress note

The hand-over between PO sessions. The PO updates it at every dispatch, close-out and rotation. Keep it under 60 lines. Last updated: 2026-11-25 by PO 3 (`local_1e421b44-6b2a-411f-b8fc-49e889a17639`). The long note before this date is in git history (`c7ccda7`).

## State

- Ledger: 63 requirements. 12 `verified`, 32 `built`, see the summary command, 2 `clarified` (R-0025, R-0053). Run `python scripts/ledger.py summary`.
- No session pushed or published. Publishing stays Daniel's.
- PO 2 closed the launch blockers. R-0056 season wheel is `built` (`f73d79b`). Verify batch 4 (`32789ec`) passed the backup export. The open season cabinet waits for season content.
- Backlog sort (PO 2): 15 cards to Done, 2 to Cancelled, 87 left.
- Gate eyes-on plan: R-0057 to R-0063 `ticketed`, packs `docs/cards/gate-*.md`, rules `docs/ui/principles.md`, findings `docs/reviews/gate-shots-po-eyes-2026-11-25.md`. Trello cards 374 to 380.
- A PO session is always top level (Daniel, 2026-11-25, `ddcf476`).

## In flight (gate wave)

Started under Daniel's standing order to clear the backlog quickly (2026-11-25, and "lets continue knocking out this backlog" on 2026-11-29). Sonnet builders, shared tree, disjoint files.

| Ticket | Req | State | Note |
| --- | --- | --- | --- |
| `gate-g1-shot-codes` | R-0057 | `built` (2494f13, 7ca6962, 64b5973) | review ready |
| `gate-game-screens` | R-0062 | `built` (025c73b, adc53dd, 63884b5) | re-reviews closed Blockers and Majors; 12 Backlog cards |
| `gate-hud-fixes` | R-0060 | fix session `local_7493f8a7-6a51-4044-9ebd-43c58b15b7fe` | build 53fde9e; PO decided F1 and F2 fix, F3 to Backlog |
| `gate-venue-dress` | R-0063 | builder `local_22810db6-6fb6-4da6-8be7-3b28f39f44cd` | plan 3123534 approved by Daniel; PO chose light option A (64-light limit kept) |

## Next (in order)

1. `gate-panel-fixes` (R-0061) after `gate-hud-fixes` closes (shared `Config.luau`).
2. `gate-g2-shot-states` (R-0058) after `gate-venue-dress` (G2 sets the venue cameras again).
3. `gate-g3-eyes-on-pass` (R-0059) after G2. It also adds "run the gate before a publish" to `docs/launch-checklist.md`.
4. `aura-arcade-name` (R-0064, pack `docs/cards/aura-arcade-name.md`) after the HUD and panel fixes (shared Menus, Quests, Doors).
5. One verifier session for R-0057 to R-0064 (`docs/product/verifier-brief.md`).
6. Door colours (card 119, PO decision) after `gate-hud-fixes`.
7. Low priority: R4 (Dev Pulse #373) ledger entry and pack. Card 6af5dc12 Quests and Aura layouts pack.

## Decisions 2026-11-29

- PO decided cards 118, 119, 200, 265, 302, 339, 343 and 258 (1, 2, 4). Table and reasons: the PO 3 notes folder, `decision-cards-2026-11-29.md`. Comments are on the cards.
- Daniel: card 337 option (a), a report at a 0-0 tie ends the battle. Public name "Aura Arcade" (R-0064), and player text says "aura battle", not "mog". Ads: stage 1 at launch (100,000 Robux over 7 days). Whose Robux: ask Oblivonize before the campaign. Card 79 cancelled.
- R-0055 `built` (63f9c36).

## Open decisions (ask Daniel in chat)

- R-0025 aura battle UI criteria and R-0053 (parked by "finish what is open first") stay `clarified`.

## Standing answers from Daniel

- Season wheel shows in the list only. Aura P7 is opt-in, display names only. The versus cap stays rolling 24 h.
- The PO approves cosmetics (card 105) and progression visuals (card 199).
- Process decisions go to the active PO, not to Daniel (`docs/product/active-po.json`).
