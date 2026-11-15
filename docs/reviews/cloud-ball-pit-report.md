# Cloud run report: ball pit (R-0045), unattended

Branch `claude/sleepy-volta-srlo7b` (pushed; nothing on main). Built to `docs/cards/ball-pit.md`, D7: two commits plus fixes.

| Commit | What |
|---|---|
| `b2dd34c` P1 | pit (12 x 12 at 200,-146, kerb, bed, corner pads, balloon re-hung), wading and exits, hub removal, Lime, visit analytics |
| `e67bfe3` P2 | splash, bouncing balls, sound (BrickPop at pitch 0.7), crowd throttle, Studio storm hook |
| `d5c36cb` | review fixes (below) |

- **Step 0:** `rokit install` failed (the proxy blocks the GitHub API). I fetched the pinned lune, selene, StyLua, rojo and luau-lsp from release pages, and built selene from its tag with a local-file patch because it could not download its std. `scripts/check.sh` was green before each commit (170,250 checks, 0 failed). Nothing committed for this.
- **Review** (Sonnet, `docs/reviews/ball-pit-code.md`): 0 Blocker, 2 Major, both real and fixed. (1) Hub removal missed the old rug and four ghost Sit seats. (2) The sink recovered too slowly, so an avatar would reach the 0.9 kerb still sunk 0.86 stud and could stall; a mutation check reproduced it. Re-review: ready.
- **Not verified in the world.** The venue is in the place file and there was no Studio. The full checklist (storm hook, door clearance, four devices, walk in/out on all sides, hemmed-in, hub group name) is in `docs/reviews/ball-pit-build.md`.
- **Biggest risks:** the saved place's hub names may differ from the plan's; the HipHeight sink illusion is untested in the engine; the balloon template's real size is unseen.
- **Not built:** D4 sign (needs a UI pass and your look), D5 `PitSplash` sound (fallback in), ball texture (art), `contract.json`/`budgets.json`/rehearsal rows and the L2 scenario (other branches edit those; no rehearsal possible).
- Touched `Config.luau`, `VenueLayout.luau` and `Venue.luau` with small additive edits; ledger, Trello, Dev Pulse and the place untouched; no requirement set verified.
- The Co-Authored-By line uses a plain `@` (the brief's fullwidth `＠` looked like a paste artifact); the Claude-Session line sits above it.
- Morning: sync, run the checklist, export the venue backup, then decide on the sign and the sound.
