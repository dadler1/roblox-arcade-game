# Card pack: remove the HUD aura pill

Requirement: R-0069. Ticket T2 of the public launch plan. Lane: ui. Risk: low (client HUD only). Builder: Sonnet. Review: none (launch rule). Studio: measure only.

## Status
| Step | Done |
|---|---|
| Designed (this pack, PO 5) | [x] |
| Approved by Daniel (plan, 2026-11-30) | [x] |
| Built | [ ] |
| Measured at 3 sizes | [ ] |
| Close-out cards | [ ] |

## Summary

Daniel, 2026-11-30: "The aura widget on the hud is unnecessary since it already hovers above the player's head at all times." The pill came with R-0067 (`pet-aura`). The head plate (`AuraTags`) shows the aura score and stays.

## Acceptance criteria

1. `src/client/AuraChip.luau` builds no `AuraPill` frame. Remove `pill`, `pillStroke`, `pillFlame`, `pillLabel`, `refreshPill` and `pillLayout`. In `showSlot` the pulse uses plain `rest.Y` again.
2. The "+N" pulse stays and rests at `chipPos`. `Config.Aura.Chip` and `Config.Aura.Pulse` stay.
3. `AuraLayout.restPill` goes away. `DoorLayout` uses `poolBottom` again where it used `pillBottom` and `pillBound` (door row, bottom-left column, notice top and left bound).
4. The head plate (`AuraTags`) and the Hide aura chip in the Style menu do not change.
5. The daily aura max toast still shows once in the window (it does not depend on the pill).
6. At 750x381, 401x778 and 1375x1032 no HUD element overlaps another, and the bottom-left door column sits where it sat before R-0067.

## Files (expected, the builder confirms)

`src/client/AuraChip.luau`, `src/shared/AuraLayout.luau`, `src/shared/DoorLayout.luau`, `tests/specs/auralayout.spec.luau`, `tests/specs/doorlayout.spec.luau`, `tests/specs/hudlayout.spec.luau` (if it reads AuraChip source), `tests/scenarios/petaura.scenario.luau` (pill lines only).

Do not edit `src/shared/Config.luau` in this card. Leave `Config.Aura.RestPill` in place with a comment "unused since R-0069" only if the type check needs it; otherwise leave it as is. T1 and T3 hold `Config.luau`. Do not touch `Menus.luau`, `Catalog`, `CosmeticService` or `AuraRules` (T3).

## Test plan

| AC | Layer | Test | Evidence |
|---|---|---|---|
| 1, 3 | L1 | `lune run tests/run auralayout`, `lune run tests/run doorlayout` | check output |
| 2, 5 | L2 | `lune run tests/run petaura` | check output |
| 6 | L4 | `scripts/studio/measure-ui.luau` at 3 sizes, one capture at 750x381 | `reports/2026-11-30-remove-aura-pill/` |

## Notes

- Studio: `studio-lock.py acquire t2 --wait 600`, one stretch of at most 5 minutes. Read `docs/studio-gotchas.md` first.
- Lessons that apply: 2026-11-03 HUD overlaps; 2026-11-02 overlap audit on every state.
