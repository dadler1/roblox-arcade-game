# Card pack: Mole Mallet (solo arcade game)
Slug: game-mole-mallet · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirement: R-0073 · Ticket: T7 game 1 of 4 (parent pack `docs/cards/coop-games.md`, section 4)
Lane: Game design (UI lane for the screen)
Risk: normal (new solo game on `SoloReplay`; tickets only through the existing `PayoutRules` pool path; no `DataService`, `ShopService` or remote change)

## Status
| Step | Done |
|---|---|
| Designed (parent pack, Daniel picked it 2026-11-30) | [x] |
| UI mockup (`docs/ui/mole-mallet.md`, `docs/ui/mole-mallet.html`) | [x] |
| Built | [x] |
| Code review (`docs/reviews/game-mole-mallet-code.md`) | [x] |
| Economy checked after build | [ ] |
| Playtested (cabinet in VideoAlley, screen at 750x381) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## The game
Boop cheeky moles in hard hats with a squeaky mallet before they duck. 9 holes in a 3x3 grid. Moles rise in a pattern from the round seed. A golden mole gives 3 boops. A sleepy cat in a hole ends the combo when tapped (no points lost). Speed rises during the round and a combo builds. Round 45 s. Phone: tap a hole. Keys Q W E, A S D, Z X C. Soft tone: a squeak, no hit sounds, no harm to the moles (they pop back down with a dizzy star).

## Acceptance criteria
- [ ] [spec] M1. `src/shared/Sim/MoleMallet.luau` is pure and deterministic: the same seed and the same input list give the same score on client and server.
- [ ] [spec] M2. The server game `src/server/Games/MoleMallet.luau` uses `SoloReplay` (model: `SnackDrop`). The client sends inputs only. The server replays and decides the boops.
- [ ] [spec] M3. Registered in `GameRegistry`, `StationService.GameModules`, client `GameUIs`, `Config` (`GameNames`, `SeatsRequired` 1, `Payouts`) and `HowToPlay`.
- [ ] [economy] M4. Pooled payout: 1 ticket per 5 boops, Share 20 of the arcade pool of 90, at most 50 boops count in a round. No daily ceiling rises. The economy simulator has the game in `ASSUMPTIONS` and `basePayout`.
- [ ] [spec] M5. Inputs are rate limited and checked: a hole index 1 to 9 and a time inside the round. A forged list cannot score more than the Sim allows.
- [ ] [spec] M6. 3 cabinets stand in the reserved `MoleMallet` slots (VideoAlley, `VenueLayout.luau:707`) through a `Venue.addMoleMalletCabinets`-style function. `venuelayout` spec passes.
- [ ] [spec] M7. No loss framing: the result says "You booped N moles!".
- [ ] [ui] U1. The screen follows the mockup. At 750x381 the 3x3 grid fits, each hole is at least 72 px, and nothing overlaps the jump button.
- [ ] [ui] U2. Every new sound goes through `Sfx.play` (Pro Sound Effects or Daily Sounds only).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| M1, M5 | L1 | `lune run tests/run molemallet` | tests/specs/molemallet.spec.luau | built |
| M3 | L1 | `lune run tests/run gameregistry` | tests/specs | built |
| M2, M4 | L2 | `lune run tests/run --layer L2` (new scenario) | tests/scenarios | built |
| M4 | L1 | `lune run tests/run economy` | docs/reviews/coop-games-economy.md | built |
| M6 | L1 | `lune run tests/run venuelayout` | tests/specs | built |
| U1 | L4 | `scripts/studio/measure-ui.luau` in a playtest | docs/ui/mole-mallet.md | todo (Studio) |
