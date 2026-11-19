# Budget decisions: streamed_spawn_r96 and padinsets_parts (builder budgets-spawn-padinsets, 2026-11-18)

Offline; no Studio. Two decisions Daniel made in chat (see `fixes-budgets-docs-console-build.md` section 305, `annex-bumper-verify.md` Finding 2).

## 1. streamed_spawn_r96 re-baselined (commit c9cd78b)

`tests/adapters/budgets.json`: baseline 32,442 -> 38,422 (the verify rehearsal's measurement); cap 250,000 and the 5 percent growth ratchet unchanged. The old number was set 2026-11-02 (commit c725354); the +5,980 triangles near the lobby came in with the 2026-11-03 mesh batches and arcade-floor pockets. Not bisected to one part (the note on the row says so). `lune run tests/run adapters`: 655 checks, 0 failed.

## 2. Arcade/PadInsets: kept by design, saved place never had the folder

Evidence:
- `git log -S PadInsets`: 9bb9bac (2026-11-03) added `Arcade/PadInsets` and the row (cap 30); c9475d2 (arcade floor pass, 2026-11-03) made reserved slots invisible markers and set the row's baseline to 0 on purpose.
- The folder is **meant to stay, empty**: `VenueV2.buildSlots` (`src/server/VenueV2.luau:982`) still makes it on every fresh build; `arcadefloor.spec.luau:278` asserts it stays; `prizehall.spec.luau:583-585` and `venuev2.spec.luau:384` read it; `arcade-floor-plan.md` line 11 says "stays as an empty folder". W3/W4 (lounge and Jam deletions) did not touch it (no commit mentions it).
- Why it is missing from the saved place: the place was patched, not rebuilt. `scripts/studio/arcade-floor.luau` deletes the `Lit_Reserved_*` insets in the saved venue but never creates the folder. No `backups/venue-*.json` contains the name `PadInsets`, so the saved place never had it.

Decision: not retired (the specs and `PrizeHallDress` rely on the folder; deleting the row would need four spec edits for no gain), builder is not broken. Added `scripts/studio/pad-insets-folder.luau` (idempotent: creates the empty `Workspace.Venue.Arcade.PadInsets` folder) and a README row, plus a note on the row. **Not run** (no Studio).

## Left

- A Studio session runs `pad-insets-folder.luau` once in the Edit datamodel, backs up the venue and saves the place; the rehearsal's `padinsets_parts` row then reads 0 of 30. A verifier lane sets nothing here (no requirement touched).
- Other failing rows seen in the same rehearsals (`showlounge_parts` 205 vs 157 in `fix-wave-verify.md`) are outside this task.
