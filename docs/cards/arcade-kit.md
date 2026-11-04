# Card pack: Arcade kit: game template, checklist, kit spec, replay-contract spec (K1)
Slug: arcade-kit · Trends brief: current (review by 2026-12-31) · Date: 2026-11-04
Requirements: R-0029, R-0024
Lane: UI · Product lane: ui · Risk: normal (the replay-contract spec is reviewed at Risk high; no behaviour change)
Master plan: `docs/cards/arcade-games-refresh.md` (D1 to D10 approved as recommended, 2026-11-04). This pack is the short ticket for slice K1; read the plan sections named below, not the whole file. **Build is HELD until Daniel says "go".**

## Requirements covered
| Id | Daniel's words (verbatim unless marked) | Acceptance criterion and its check |
|---|---|---|
| R-0029 | "makes sure every arcade game now, and every one made later, has appropriate UI elements (paraphrase on the card, not verbatim)" | (1) A new arcade game that misses a kit item fails the build; the existing seven sit on a shrinking allow-list - check: `lune run tests/run gamekit` (AR-a); (2) A template, a checklist and a ui-reviewer rubric line R11 exist for the next game - check: `_Template.luau`, `docs/ui/new-arcade-game-checklist.md`, `ui-reviewer.md` R11 |
| R-0024 | "the arcade games' UI, look and feel, and even the objectives of some games feel bland and not exciting, and because the art style is so inconsistent between games it looks unprofessional" | (5) For the 5 client-replay games the replay-contract checksums are unchanged and the Results score equals the game's own score for one round of each - check: `replaycontract` spec plus one round each (AR-g) |

## Preferences and lessons applied
Paste this block into a ui-lane brief. Name the lesson rows by date and quote; do not copy their text.

- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail, games share one art system, battle screen one decision per state; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.

Lessons (read the rows in `docs/quality-lessons.md`): 2026-11-04 row 58 "games share one art system; objectives clear in five seconds; a distinct hero visual"; 2026-11-04 tooltips and plate hierarchy; 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-02 overlap audit on every state and negative-space pass.
Correction of 2026-11-04 (Daniel): a streak or combo display and a near-miss word only where they suit the game; every scoring event still gets feedback. (The plan's AR-e text says "each game"; this correction wins.)

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-04 |
| Approved by Daniel (in chat) | [x] 2026-11-04 plan D1 to D10 and this ticket split; build held until "go" |
| Built (commit hash) | [x] 2026-11-04, one commit "Arcade kit: ..." (R-0029, R-0024); hash is in the build report to the PO |
| Code review (docs/reviews/arcade-kit-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (`ui-reviewer`, contact sheet on three devices) | [ ] |
| Economy checked | [ ] not needed: no payout change (AR-i) |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Scope
Plan section 4 and the K1 row of section 5. Write the template game screen, the checklist, `gamekit.spec` (hard-fails a new arcade game that misses any registration or art item; the existing seven are on an allow-list that must shrink to empty by G5, D7) and `replaycontract.spec`. First action: `git ls-files` for `_Template` and `gamekit` names, claim the files.

Order group: A (parallel with arcade-art2). Studio: none. Builder: Sonnet; the replay-contract spec part gets a `code-reviewer` pass on Opus.

## Files this ticket will touch
- src/client/Games/_Template.luau (new; `git ls-files` for the name first)
- docs/ui/new-arcade-game-checklist.md (new)
- tests/specs/gamekit.spec.luau (new; allow-list for the existing seven)
- tests/specs/replaycontract.spec.luau (new; markers and checksums of the five client-replay files, no behaviour change)
- .claude/agents/ui-reviewer.md and docs/workflow.md (R11 line; if another session holds them, wait or ask the PO)
Shared files (`Config.luau`, spec files) are held by one ticket at a time; claim first (`python scripts/agent-claims.py claim arcade-kit <paths>`).

## Acceptance criteria
- [x] AR-a [spec] `gamekit.spec` passes for the existing seven via the allow-list and fails for a game missing any registration item (prove with a deliberately failing fixture inside the spec).
- [x] AR-g part [spec] `replaycontract.spec` records markers and checksums for Snake, Snack Drop, Basket Toss, Run and Escape and Mountain Racers and passes on today's code.
- [x] The checklist and R11 line exist and are linked from `docs/workflow.md`.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AR-a | L0/L1 | `lune run tests/run gamekit` | `docs/reviews/arcade-kit-build.md` | pass (257 checks) |
| AR-g part | L1 | `lune run tests/run replaycontract` | `docs/reviews/arcade-kit-build.md` | pass (77 checks) |
| R-0024 (5) second half: Results score equals the game's own score, one round of each of the five games | L4 | Studio, verifier lane: one round each, compare the Results score with the in-game score | `docs/reviews/arcade-kit-build.md` | not run (needs Studio) |
| checklist and R11 | L0 | grep R11 in ui-reviewer.md | `docs/reviews/arcade-kit-build.md` | pass |

## Hand-off
- Done: `src/client/Games/_Template.luau` (compiles, passes the spec's own source rules); `docs/ui/new-arcade-game-checklist.md` (sections A and B are the spec ids, C to F by hand); `tests/specs/gamekit.spec.luau` (audit of every non-cafe game in `Config.GameNames`, per-item ratchet `ALLOW` for the existing seven, fixture proof that dropping any one of the 18 items fails exactly that item (sprites through a `SHEET` constant are resolved), a frozen `BASELINE` so a row cannot grow, unknown game files fail, checklist and spec cannot drift); `tests/specs/replaycontract.spec.luau` (markers and SHA-256 of the five games' server module, Sim modules, Config tables and Payouts row; after the review the markers also pin the sim-advancing calls `Sim.step`, `Sim.new`, `Gen.generate` and the like, so file order fixes the send-before-step order); R11 in `.claude/agents/ui-reviewer.md`; link in `docs/workflow.md` (Build step, and "R1 to R11"). `scripts/check.sh` passes.
- Unverified: the **replaycontract part was reviewed at Risk high (`docs/reviews/arcade-kit-code.md`); the fixes of that review (commit after bff6bf2) need the PO's re-review**. Not run: the score-equality check (Results score equals the game's own score, one round each; Studio, AR-g second half), `ui-reviewer` on the template (no Studio), the template inside a real game in Studio. `gamekit` reads the code as text (the sprite, Sfx and registration checks are patterns, not the engine).
- Files held: released after the commit (claims: the six files above, this pack and `docs/reviews/arcade-kit-build.md`).
- Next session needs: G3 to G5 each delete their game's `ALLOW` row in the same commit that brings it up to the kit (the spec tells them which items now pass); an X-card that changes a Sim, server module or `Config` row of the five games updates the checksums in `replaycontract.spec` and is Risk high. A new game's sheet is named like the game (first letter lower case) and holds rects `hero`, `target`, `hazard`, `effect`; ART2 and K2 should keep that naming for new sheets.
- Outstanding items (Backlog cards): a **sixth client-run game gets a replay contract only through checklist section C** (no spec id yet; suggested follow-up: `replay-contract` item in `gamekit`); the server rate limit on `MatchInput`/`ArcadeInput` (the template reads `Config.GameShell.ArcadeSendHz`, the server does not enforce it); payout-rule pinning (`PayoutRules`, `VersusDailyCap`); the retro rewording of the template with R-0033. Also see the build report; not done here because they are outside the pack's file list: server stub `src/server/Games/_Template.luau` and a `Sim/` stub with a replay-seed contract; link from `docs/ui/arcade-game-style.md` section 7; the kit rows in the `game-designer` card spec template; update the other docs that say "R1 to R10" (`docs/design-review-lens.md`, `docs/product/*`, `docs/quality-lessons/ui-designer.md`); a `GameHud` plate version of the template's pills after K2.

## Verdict
Ready to dispatch when Daniel says go. Order and groups are in `docs/product/progress.md`.
