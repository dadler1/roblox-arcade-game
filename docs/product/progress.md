# PO progress note

The hand-over between PO sessions. The PO updates it at every dispatch, close-out and rotation. Keep it under 60 lines. Last updated: 2026-12-02 by PO 13 (`local_0ffb8f20-0479-482b-8837-56aedf0e552c`). Older notes are in git history (`e27f331`, `b3c35c3`).

## State

- Ledger: 84 requirements. 18 `verified`, 53 `built`, 12 `ticketed`, 1 `clarified` (R-0025, parked behind R-0043 by Daniel). Run `python scripts/ledger.py summary`.
- A PO session is always top level (Daniel, 2026-11-25).
- Publishing and pushing stay Daniel's. `origin/main` has PO 12's push (98b528c). PO 13 added 17 commits, not pushed. Place version 785 is saved, not published. Studio holds 2 scripts pushed to HEAD by the verifier (not saved).

## PO 13 work (2026-12-02), digest `docs/releases/2026-12-02-po13-digest.md`

- Tiny fixes (pack `docs/cards/tiny-fixes-po13.md`): 479 a53c3a7 pass, 497 6642460 pass, 496 1f521d7 FAIL (reopened), 498 fffb2be FAIL (reopened).
- Verifier pass 1 (35e86c7, `docs/reviews/audit-wave-verify.md`): R-0076 to R-0079 verified. R-0084 failed (Pet Book title row), back to `ticketed`. R-0083 blocked (measure-ui rows). R-0048, R-0080 to R-0082 blocked (Studio checks, cards 481, 482, 484).
- R-0083 criterion 1 reworded to pack decision D3 (Music row hidden while no music plays).
- Card 499: win order, Epic claw order and Skip pass. Close X at 1.5 s and the menus beat not run.
- R-0053: criteria rewritten for the claw reveal, `ticketed`, pack `docs/cards/claw-reveal-flash.md` (7b1d72d). PO 13 decided design choices 1 to 10 (autonomy rule). Not dispatched.

## Next (in order)

1. Daniel: listen to the sounds (card 481), push `main`, publish (card 452).
2. Done: second tiny-fix pass. 496 03f8f88 (pill width 176 px), 498 30492f4 (measure-ui picks the Menus gui with the panel). Not measured in Studio. The cause of the second `Menus` gui is not known: card 502 lists the PlayerGui children.
3. Done: card 501 (0774234). The rehearsal budgets and contract pass in Studio.
4. Done: card 502, verifier pass 2 (2e3ad40, ab984b5, d6f21b9; `docs/reviews/audit-wave-verify-2.md`). R-0083 and R-0084 verified. Card 499 passes. R-0048 failed (sticker shows "100%%", `WheelMenu.luau:1005`; AC13 and AC14 off by 4 px) and is `ticketed`: card 503 (`6b10a45a7098931dde766ea0`). R-0080 to R-0082 wait for cards 481, 482, 484.
5. Build `claw-reveal-flash` (R-0053, card 500): UI lane, Sonnet builder, code-reviewer, ui-reviewer. Touches `Config.luau`, `Sfx.luau`, `clawreveal` spec.
6. Follow-up cards 485 to 494 by priority. Low priority: R4 (Dev Pulse card 373).
7. Parked: G2 (R-0058), G3 (R-0059), the verifier for R-0057 to R-0065, cards 440 and 447.

## Open decisions (ask Daniel in chat)

- None open. Daniel 2026-12-02: R-0025 stays parked behind R-0043 (the sweep still flags it).

## Standing answers from Daniel

- StartingTickets 40. Pity: picked meter 4,000, Robux tickets fill it (2026-12-02).
- Sound candidate A ships. Daniel listens before a publish (2026-12-02).
- Season wheel shows in the list only. Aura P7 is opt-in, display names only. The versus cap stays rolling 24 h.
- The PO approves cosmetics (card 105) and progression visuals (card 199).
- Public name "Aura Arcade" (R-0064). Player text says "aura battle", not "mog".
- Process decisions go to the active PO, not to Daniel (`docs/product/active-po.json`).

## Card ids

Notes folder `local_864dc6d1-…/trello-card-ids.md` (cards 481 to 500). New: 501 Mog Arena rehearsal rows (`6b10771590b9e4fa96337449`), 502 verifier pass 2 (`6b1077181cf37be9f66bebbf`). Card 479 is `6b0f6cd15e686466d6724173`.
