<!-- Fixture for scripts/po/closeout-drafts.py selftest: sections copied verbatim from docs/reviews/bumper-fixes-verify.md (2026-11-19); Method and evidence tables left out. -->

# Verification: R-0044 bumper cars, fixes 314 to 316 (wave bumper-fixes)

## Result

| Requirement | Result | Ledger |
|---|---|---|
| R-0044 bumper cars | The three fixes hold in the engine (below). **Not verified**: real keyboard, gamepad and touch input, the bump sound (stand-in), two real players, a real avatar touch-sitting past the keep-out, Daniel's look. Criterion 1 names "keyboard, touch and gamepad" and "a playtester run on 4 devices", which no verifier can press. | stays `built` (notes updated) |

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
