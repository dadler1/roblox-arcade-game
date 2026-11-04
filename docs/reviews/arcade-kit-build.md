# Build report: arcade kit (K1)

Pack: `docs/cards/arcade-kit.md` · Requirements: R-0029, R-0024 (criterion 5, replay-contract part) · Owner id: `arcade-kit` · 2026-11-04 · Builder: Sonnet, no Studio.

## Evidence

| Criterion | Check | Result |
| --- | --- | --- |
| R-0029 (1) a new arcade game that misses a kit item fails the build; the existing seven sit on a shrinking allow-list | `lune run tests/run gamekit` | pass, 213 checks. Fixture `ZedBlast` passes all 18 items; removing any one item fails exactly that item (18 cases); a game with nothing registered misses the 10 registration items; a game file not in `Config.GameNames` fails |
| R-0029 (2) template, checklist, R11 exist | `src/client/Games/_Template.luau`, `docs/ui/new-arcade-game-checklist.md`, `.claude/agents/ui-reviewer.md` R11 | exist; the spec fails if the checklist stops naming an item id or the template breaks a source rule; R11 and the checklist link are in `docs/workflow.md` (Build step) |
| R-0024 (5) replay-contract checksums unchanged | `lune run tests/run replaycontract` | pass, 65 checks, on today's code (no replay file, Sim, Config row or `Config.Payouts` row was touched) |
| whole tree | `scripts/check.sh --summary` | "All checks passed" (107,563 checks, 124 spec files) |

Mutation sanity done by hand: removing `"no-emoji"` from the allow-list rows made 3 games fail ("misses kit item"); adding a passing item (`client-module`) to a row failed with "delete it from its ALLOW row".

## What the allow-list holds today (the backlog for G3 to G5)

| Game | Items still missing |
| --- | --- |
| Snake | game-copy, asset-sheet, sprites-exist, sfx-names, no-raw-colours, no-tweenservice |
| Snack Drop | game-copy, layout-row, asset-sheet, sprites-exist, no-ui-button, no-raw-colours, no-tweenservice, no-emoji |
| Basket Toss | game-copy, asset-sheet, sprites-exist, no-tweenservice |
| Run and Escape | game-copy, asset-sheet, sprites-exist, no-tweenservice |
| Mountain Racers | game-copy, asset-sheet, sprites-exist, no-raw-colours, no-tweenservice, no-emoji |
| Bagel Tennis | game-copy, asset-sheet, sprites-exist, no-emoji |
| Brick Buddies | asset-sheet, sprites-exist |

## Design choices to know about

- **Arcade game = anything in `Config.GameNames` except Checkers, Mancala and Four in a Row.** A new game is therefore checked by default; it cannot hide by omitting its `GameLayout` row.
- **The ratchet is per item, not per game**: a listed game may not miss an unlisted item (no regression) and must drop an item the moment it passes.
- **Sheet convention for new games**: the sheet is named like the game (first letter lower case) with rects `hero`, `target`, `hazard`, `effect`. The existing sheets (`snake`, `snacks`, `runner`, ...) use their own rect names, so every existing game fails `asset-sheet` until its slice; ART2 can keep its current naming without breaking the spec.
- **Sfx**: `Sfx.luau` holds 10 effects today; the spec asks for three different names from it. K2's new sounds (D9) just add names.
- **replaycontract markers** are the client lines that make the contract (Sim requires, `ctx.send`, `report`, payload building, `SEND_EVERY`, `PROGRESS_INTERVAL`, `table.insert(pending ...)`), compared after trimming, so G4/G5 may move code and add presentation lines. Checksums cover the server module, every Sim module the game replays, the `Config.<Game>` table (canonical text, key-order independent) and the `Config.Payouts.<Game>` row.

## Needs the PO

- **Risk-high review of `tests/specs/replaycontract.spec.luau`** (Opus `code-reviewer`; not done by the builder). Questions for it: are the marker patterns enough to catch a changed payload (a payload built in a helper outside those patterns would not show), and is `Config.<Game>` plus `Config.Payouts.<Game>` the right set of config (Mountain Racers also reads `Config.LobbySeconds`, not recorded).
- Not run: the score-equality half of AR-g (one round each in Studio), `ui-reviewer` and the device matrix on the template.

## Outside the pack's file list (not done here; Backlog cards proposed)

1. Server stub `src/server/Games/_Template.luau` and a `Sim/` stub with the replay-seed contract (plan section 4, item 1).
2. Link the checklist from `docs/ui/arcade-game-style.md` section 7 (plan section 4, item 5).
3. Kit rows in the `game-designer` card spec template (plan section 4, item 5).
4. Other docs that still say "R1 to R10": `docs/design-review-lens.md`, `docs/product/preferences/ui.md`, `docs/product/verifier-brief.md`, `docs/quality-lessons/ui-designer.md`.
5. After K2: switch the template's pills and stage to `GameHud` and the shared backdrop (comments mark the places).

## Fixes after the Risk-high review (docs/reviews/arcade-kit-code.md)

| Finding | Fix | Check |
| --- | --- | --- |
| Major 1: markers did not pin send versus step order | `replaycontract.spec` markers now include `Sim.step(`, `Sim.new(`, `Sim.newGame(`, `Sim.schedule(`, `Sim.shoot(`, `Sim.clampToFloor(`, `Gen.generate(` and the `math.floor(t * C.TickRate)` target line; re-recorded; tool test that moving the insert below the step changes the markers; a test that Run and Escape and Mountain Racers record the insert before the step | `lune run tests/run replaycontract`: 77 checks |
| Major 2: `sprites-exist` ignored the `SHEET` constant | the audit resolves `local NAME = "sheet"` constants; unresolved names are a miss; a failure prints a hint for a template copy; the template is self-checked for `sprites-exist`, `sfx-names` and `asset-sheet` against a fixture sheet; drop cases for a mistyped rect behind the constant, an unresolved sheet name and the constant-only form | `lune run tests/run gamekit`: 257 checks |
| Minor: allow-list could grow | frozen `BASELINE` (34 items); `ALLOW` must be a subset; checked by hand that adding an item to Snake's row fails | same |
| Minor: checklist A1/A2 claimed more than the spec checks | reworded to "file exists, shape checked by hand"; A11 says the constant form is resolved; section F explains `BASELINE` | doc |
| Minor: template tunables, destroy check, device | `Config.GameShell.ArcadeSendHz = 30` (one line in `Config.luau`), read by the template; `alive` flag plus `IsDescendantOf(game)`; intro device from `UserInputService` | spec self-check, `scripts/check.sh` |
| Minor: no plan row for the score-equality half | row added to the pack's Test plan (L4, Studio, verifier lane, not run) | pack |

Skipped as instructed: a sixth replay-game contract (noted in the pack's Hand-off as outstanding), the retro wording of the template (R-0033), the StationService rate limit (the PO logs it).
