# PO progress note

The hand-over between PO sessions. The PO updates it at every dispatch, close-out and rotation. Keep it under 60 lines. Last updated: 2026-11-25 by PO 3 (`local_1e421b44-6b2a-411f-b8fc-49e889a17639`). The long note before this date is in git history (`c7ccda7`).

## State

- Ledger: 63 requirements. 12 `verified`, 32 `built`, 17 `ticketed`, 2 `clarified` (R-0025, R-0053). Run `python scripts/ledger.py summary`.
- No session pushed or published. Publishing stays Daniel's.
- PO 2 closed the launch blockers. R-0056 season wheel is `built` (`f73d79b`). Verify batch 4 (`32789ec`) passed the backup export. The open season cabinet waits for season content.
- Backlog sort (PO 2): 15 cards to Done, 2 to Cancelled, 87 left.
- Gate eyes-on plan: R-0057 to R-0063 `ticketed`, packs `docs/cards/gate-*.md`, rules `docs/ui/principles.md`, findings `docs/reviews/gate-shots-po-eyes-2026-11-25.md`. Trello cards 374 to 380.
- A PO session is always top level (Daniel, 2026-11-25, `ddcf476`).

## In flight (gate wave)

Group A started 2026-11-25 under Daniel's standing order to clear the backlog quickly. Sonnet builders, shared tree, disjoint files.

| Ticket | Req | Session | Studio | Note |
| --- | --- | --- | --- | --- |
| `gate-g1-shot-codes` | R-0057 | `local_7c28f768-033e-4719-be78-b3d27f3efa23` | none | first of G1, G2, G3 (same files) |
| `gate-hud-fixes` | R-0060 | `local_4bf3b889-6320-4c3c-ab0f-c9ebb97a3b5e` | captures | holds `Config.luau` |
| `gate-game-screens` | R-0062 | `local_98e77817-c226-44ba-ab9e-3111bbf6e1c4` | captures | no Config |
| `gate-venue-dress` zone plan | R-0063 | PO subagent (game-designer) | none | plan to `docs/cards/gate-venue-dress-zone-plan.md`, then Daniel's yes before a live venue edit |

## Next (in order)

1. Group B: `gate-panel-fixes` (R-0061) after `gate-hud-fixes` commits (shared `Config.luau`). `gate-g2-shot-states` (R-0058) after G1.
2. Show Daniel the venue zone plan. On his yes, start `gate-venue-dress`. G2 does the venue cameras again after it.
3. Group C: `gate-g3-eyes-on-pass` (R-0059) after G2.
4. One verifier session for R-0057 to R-0063 (`docs/product/verifier-brief.md`).
5. Decide the 10 routine decision cards: 118, 119, 200, 265, 302, 337, 339, 343, and 258 decisions 1, 2, 4.
6. Ask Daniel one batch: public name (cards 79, 108), ad budget and whose Robux (card 108).
7. R-0055: set `built`. Add "run the gate before a publish" to `docs/launch-checklist.md` if VG3 did not.
8. Low priority: R4 (Dev Pulse #373) ledger entry and pack. Card 6af5dc12 Quests and Aura layouts pack.

## Open decisions (ask Daniel in chat)

- The venue zone plan for R-0063 (live venue design edit).
- Public name and ad budget (cards 79, 108).
- R-0025 aura battle UI criteria and R-0053 (parked by "finish what is open first") stay `clarified`.

## Standing answers from Daniel

- Season wheel shows in the list only. Aura P7 is opt-in, display names only. The versus cap stays rolling 24 h.
- The PO approves cosmetics (card 105) and progression visuals (card 199).
- Process decisions go to the active PO, not to Daniel (`docs/product/active-po.json`).
