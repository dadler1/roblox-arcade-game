# Card pack: Arcade replay games 2D: Snake, Basket Toss, Run and Escape (G4)
Slug: arcade-replay-2d · Trends brief: current (review by 2026-12-31) · Date: 2026-11-04
Requirements: R-0024, R-0028, R-0033
Lane: UI · Product lane: ui · Risk: **Risk high**: Opus code review, `roblox-dev:roblox-reviewer`, re-review, checksum spec, score-equality check
Master plan: `docs/cards/arcade-games-refresh.md` (D1 to D10 approved as recommended, 2026-11-04). This pack is the short ticket for slice G4; read the plan sections named below, not the whole file. **Build is HELD until Daniel says "go".**

## Requirements covered
| Id | Daniel's words (verbatim unless marked) | Acceptance criterion and its check |
|---|---|---|
| R-0024 | "the arcade games' UI, look and feel, and even the objectives of some games feel bland and not exciting, and because the art style is so inconsistent between games it looks unprofessional" | (1) The 7 arcade screens side by side read as one arcade (same frame, plate, outline weight, type); each game 12+ of 16, no zero line - check: `ui-reviewer` contact sheet on 3 devices (AR-c); (2) A child understands each objective in five seconds without reading; each game has a distinct hero visual - check: intro card per game, `playtester` (AR-d); (3) Every scoring event has feedback (burst, score pop, named Sfx); streak/combo display and near-miss word only where they suit the game (Daniel); nothing blinks above 3 Hz; reduced motion skips motion - check: `GameFx` clamp spec, `DevReducedMotion` run, `Sfx` console list (AR-e); (4) 0 unintended overlaps and play minimums hold in every state on the three devices - check: `gamelayout`, `overlap-audit.luau`, `measure-ui.luau` (AR-f); (5) For the 5 client-replay games the replay-contract checksums are unchanged and the Results score equals the game's own score for one round of each - check: `replaycontract` spec plus one round each (AR-g) |
| R-0028 | "even the objectives of some games feel bland and not exciting" | (1) The refresh changes no payout, cap, score rule or points-per-ticket value - check: `economy` and `replaycontract` specs unchanged (AR-i); (2) Each accepted objective change is its own E card with an economy-analyst report and Daniel's approval first - check: no E card is built in this ticket; list proposals only |
| R-0033 | "The diagrams you showed me still look rudimentary. I really don't like the basic shapes being used, and the circular shapes take away from the "arcade" aesthetic. It instead looks like a kid's first game in roblox. Also, All of the buttons and panels look way too basic. Having every UI component look like a rectangle nested in a rectangle feels unprofessional. / Look at some of the old retro arcade games like pac-man, galaga, pong, donkey kong, etc; They all have simplistic but charming graphics. I'd like you to study those games capture that aesthetic in all of these arcade games. It should all feel retro. / additionally, none of it should feel flat. All UI elements should pop somehow so they feel fun to engage with" | (1) All 7 arcade games (shell, HUD plates, buttons, intro cards, sprites) read as classic retro arcade: chunky pixel-style forms, a small fixed palette - check: `ui-reviewer` contact sheet and Daniel's eyes; (2) No round buttons or pills and no rectangle nested in a rectangle as the default panel; each component role has its own silhouette - check: designer's silhouette table, `ui-reviewer` retro line, `gamescreens` scan for rounded corners on arcade screens; (4) Nothing feels flat: every UI element pops (depth, motion or feedback) so it is fun to engage with - check: `ui-reviewer` pop line (pressed, hover and idle state per control) and Daniel's eyes |

## Preferences and lessons applied
Paste this block into a ui-lane brief. Name the lesson rows by date and quote; do not copy their text.

- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Arcade game UI is retro (Daniel, 2026-11-04).** Study classic arcade games (Pac-Man, Galaga, Pong, Donkey Kong): simple, charming, chunky pixel-style shapes, a small fixed palette, a different silhouette per component role, and nothing flat: every element pops (depth, motion or feedback) so it is fun to engage with; no round buttons or pills, no rectangle nested in a rectangle as the default panel. Replaces the glossy sticker look for arcade games only; the venue and menus keep `hangout-ui-style` until Daniel says otherwise.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail, games share one art system, battle screen one decision per state; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.

Lessons (read the rows in `docs/quality-lessons.md`): 2026-11-04 row 58 "games share one art system; objectives clear in five seconds; a distinct hero visual"; 2026-11-04 tooltips and plate hierarchy; 2026-11-04 retro direction (Daniel: "It should all feel retro", "none of it should feel flat"); 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-02 overlap audit on every state and negative-space pass.
Correction of 2026-11-04 (Daniel): a streak or combo display and a near-miss word only where they suit the game; every scoring event still gets feedback. (The plan's AR-e text says "each game"; this correction wins.)

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-04 |
| Approved by Daniel (in chat) | [x] 2026-11-04 plan D1 to D10 and this ticket split; build held until "go" |
| Built (commit hash) | [ ] |
| Code review (docs/reviews/arcade-replay-2d-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (`ui-reviewer`, contact sheet on three devices) | [ ] |
| Economy checked | [ ] not needed: no payout change (AR-i) |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Scope
Plan section 5, G4 row: presentation only. The replay-contract markers and the `Sim/` modules stay untouched; the score on Results equals the game's own final score. No payout, cap or points-per-ticket change (D1); objective ideas (Snake golden fruit, Run and Escape perfect run) are only written up as proposals for E cards. RETRO DIRECTION (Daniel, 2026-11-04, R-0033): classic arcade look (Pac-Man, Galaga, Pong, Donkey Kong): chunky pixel-style forms, small fixed palette, a distinct silhouette per component role, nothing flat. This replaces the sticker style (D4). Build against the approved retro brief `docs/ui/arcade-hud-juice.md` and its mockup; the older sticker sprites are superseded.

Order group: D (after arcade-live-finish). Studio: one stretch. Builder: Sonnet builds; Opus reviews.

## Files this ticket will touch
- src/client/Games/Snake.luau
- src/client/Games/BasketToss.luau
- src/client/Games/RunEscape.luau
- tests/specs/gamelayout.spec.luau, replaycontract.spec.luau (read only)
- src/shared/Sim/* are NOT touched
Shared files (`Config.luau`, spec files) are held by one ticket at a time; claim first (`python scripts/agent-claims.py claim arcade-replay-2d <paths>`).

## Acceptance criteria
- [ ] `replaycontract` checksums unchanged after the build.
- [ ] One round of each game: Results score equals the game's own final score.
- [ ] Any change to `Sim/`, `Config.Payouts` or the server replay is a stop sign: ask the PO.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AR-g | L1/L4 | `replaycontract`, `snake`, `basket`, `runescape`; one round each | `docs/reviews/arcade-replay-2d-*.md` | todo |
| AR-i | L1 | `economy` spec unchanged | `docs/reviews/arcade-replay-2d-*.md` | todo |

## Approved design (Daniel, 2026-11-04)
Mockup v9 (`docs/ui/arcade-hud-juice.html`, brief `docs/ui/arcade-hud-juice.md`, style guide `docs/ui/arcade-retro-style.md`) is approved as the build target, with the judge's open defects fixed IN THE BUILD (not in the mockup): `docs/reviews/arcade-retro-judge-4.md` (round 4: all games capped at 7, lowest lines A2 nested rectangles, A3 pop and pressed states, A8 stage versus field on narrow fields; the corner overlap of the Leave X and score tags on the play surface). Rounds 1 to 3 are in `docs/reviews/arcade-retro-judge-1.md` to `-3.md`.
- **Snack Drop stays full-bleed** (708x309, the screen Daniel liked best): the move pad sits at an edge, not on a narrowed field. The mockup's narrowed field is not approved; check the real field size in the build.
- **Real play fields and rules never change** (presentation only).
- **Acceptance of the built screens** repeats the judge loop: rubric `docs/product/arcade-retro-rubric.md`, an independent Haiku judge renders the built screens in Studio, every line 8 or more, then Daniel looks.
- The older sticker sprites (ART2, `f47ed4e`) and sticker sheets are superseded; new sprites are pixel art in the v9 style.

## Hand-off
- Done:
- Unverified:
- Files held:
- Next session needs:
- Outstanding items:

## Verdict
Ready to dispatch when Daniel says go. Order and groups are in `docs/product/progress.md`.
