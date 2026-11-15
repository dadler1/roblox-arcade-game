# Cloud run report: Fizz Float FF-1 (R-0027), unattended

Branch `claude/compassionate-keller-7dwjxi` (pushed, no PR, main untouched). Requirement statuses and the ledger are untouched; nothing set to `verified`.

**Step 0.** `rokit install` cannot run here (it calls the GitHub API, which the proxy blocks). I installed lune, selene, StyLua, luau-lsp and rojo from their release downloads, and built selene 0.31 from crates.io with the Roblox API dump read from a local file (selene's own TLS ignores the proxy CA). `scripts/check.sh` was green before and after (needs `bash scripts/check.sh`; the file is not executable). Neither the tools nor `roblox.yml` are committed.

**Commits (4, all green):** the build; the economy report; the review fixes; the re-review minors with this report.

**Built (FF-1 only):** `Sim/FizzFloat`, server module, client screen on the retro shell, `DrawnSprites` (pixel art drawn in code, sheet `rfizz` flagged `drawn`), registrations, `fizzfloat.spec` (330 checks), `fizzfloat.scenario` (44), search bot, 3 mutations (caught), replay-contract entry, economy model. Details and deviations: `docs/reviews/fizzfloat-ff1-build.md`.

**Reviews:** economy `docs/reviews/fizzfloat-economy.md` (approve with changes: fair play pays under Snake, the 56-point rule does not fire, ceiling 110; jitter raised, fixed). Code `docs/reviews/fizzfloat-ff1-code.md` (Opus; 4 Majors, all fixed or handed to Daniel; re-review: no new Blocker or Major).

**Needs Daniel (two open Majors):**
1. **Payout vs D3.** His last chat decision said no own cap, scores and boards only. The task said to use the pack's numbers, so it pays 8 points a ticket, 20 tickets a day on its own record (solo ceiling 90 to 110). Unwind steps are in the build note; one-line switch to "pays 0" if he wants scores only.
2. **Instance count** is about 350 on the field against the brief's 160 (it was 650). Measure on a phone, then waive or coarsen the art.

**Needs Studio:** the screen on 750x381, 401x778, 1375x1032 and 1032x1375, the feel (taps per plate 6 to 9, steer, bounce), sounds (BrickPop, PaddleHit, WallBounce, Collect, LevelUp), X key, headshot in the bubble, pixel grid at 3 and 6 px, How to Play with 11 tiles (a More button appears on a phone), plates and pads on the counter after the bigger jitter.

**Deviations to know:** no split steer plate, tube or rack kit module (steer is one pad with two halves, SHAKE is the right pad or the field; rack and tube sit in the top band of the field); results use the existing card; intro 4 s; How to Play tile art is a placeholder. FF-2 (stations 59 to 62, bank sign, board, Studio script, backup) is not started; `venuelayout.spec` has `NO_STATIONS_YET` until then. Publish FF-1 only with FF-2.

**Also noted:** tests use Lune's Random, not Roblox's. An AFK player who taps once is not "idle" for quests (economy minor). Results card lacks an "N more points for a ticket" line.
