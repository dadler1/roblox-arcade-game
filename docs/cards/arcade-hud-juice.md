# Card pack: Arcade shared HUD and juice (K2)
Slug: arcade-hud-juice · Trends brief: current (review by 2026-12-31) · Date: 2026-11-04
Requirements: R-0024
Lane: UI · Product lane: ui · Risk: normal
Master plan: `docs/cards/arcade-games-refresh.md` (D1 to D10 approved as recommended, 2026-11-04). This pack is the short ticket for slice K2; read the plan sections named below, not the whole file. **Build is HELD until Daniel says "go".**

## Requirements covered
| Id | Daniel's words (verbatim unless marked) | Acceptance criterion and its check |
|---|---|---|
| R-0024 | "the arcade games' UI, look and feel, and even the objectives of some games feel bland and not exciting, and because the art style is so inconsistent between games it looks unprofessional" | (1) The 7 arcade screens side by side read as one arcade (same frame, plate, outline weight, type); each game 12+ of 16, no zero line - check: `ui-reviewer` contact sheet on 3 devices (AR-c); (2) A child understands each objective in five seconds without reading; each game has a distinct hero visual - check: intro card per game, `playtester` (AR-d); (3) Every scoring event has feedback (burst, score pop, named Sfx); streak/combo display and near-miss word only where they suit the game (Daniel); nothing blinks above 3 Hz; reduced motion skips motion - check: `GameFx` clamp spec, `DevReducedMotion` run, `Sfx` console list (AR-e); (4) 0 unintended overlaps and play minimums hold in every state on the three devices - check: `gamelayout`, `overlap-audit.luau`, `measure-ui.luau` (AR-f) |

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
| Designed (this pack; designer brief docs/ui/arcade-hud-juice.md) | [x] 2026-11-04 |
| Approved by Daniel (in chat) | [x] 2026-11-04 plan D1 to D10 and this ticket split; build held until "go" |
| Built (commit hash) | [ ] |
| Code review (docs/reviews/arcade-hud-juice-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (`ui-reviewer`, contact sheet on three devices) | [ ] |
| Economy checked | [ ] not needed: no payout change (AR-i) |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Scope
Plan sections 2 and 3 and the K2 row of section 5, built against `docs/ui/arcade-hud-juice.md` (written by `ui-designer` for this ticket). `GameHud` (score, time, level, combo plates from the `plate` image), `GameFx` additions (field nudge, near-miss word, streak meter, used only by the games the brief names), shell intro pictograms and turn-ring bulbs as sprites, `Config` streak thresholds, about 6 new sounds listed for Daniel to approve (D9).

Order group: B (after arcade-kit; uses arcade-art2 sprites when they exist). Studio: one stretch per device set (750x381, 401x778, 1375x1032). Builder: Sonnet.

## Files this ticket will touch
- src/client/GameHud.luau (new; `git ls-files` for the name first)
- src/client/GameFx.luau
- src/client/GameShell.luau
- src/shared/Config.luau (streak thresholds only; line range, not the whole file)
- tests/specs/gamelayout.spec.luau, gameshellrules.spec.luau
- docs/ui/arcade-hud-juice.md and .html (the designer's brief and mockup; build against them)
Shared files (`Config.luau`, spec files) are held by one ticket at a time; claim first (`python scripts/agent-claims.py claim arcade-hud-juice <paths>`).

## Acceptance criteria
- [ ] The shell and HUD match the designer's mockup (compare image) on three devices.
- [ ] Intro card: up to 3 pictograms and 8 words per game.
- [ ] `GameFx` clamps hold: nothing blinks above 3 Hz; reduced motion skips motion.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| mockup match | L4 | `ui-reviewer` Part 2 compare + contact sheet | `docs/reviews/arcade-hud-juice-*.md` | todo |
| 5-second intro | L4 | intro card per game | `docs/reviews/arcade-hud-juice-*.md` | todo |
| clamps | L1 | `lune run tests/run gameshellrules`, `gamelayout` | `docs/reviews/arcade-hud-juice-*.md` | todo |

## Hand-off
- Done:
- Unverified:
- Files held:
- Next session needs:
- Outstanding items:

## Verdict
Ready to dispatch when Daniel says go. Order and groups are in `docs/product/progress.md`.
