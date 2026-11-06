# Card pack: Arcade polish 1: tournament banner off the play field, overlap-audit marks, Leave hit size (F1, F2, F8)
Slug: arcade-polish-overlays · Trends brief: current (review by 2026-12-31) · Date: 2026-11-05
Requirements: R-0033, R-0024
Lane: UI (Fix lane, short form) · Product lane: ui · Risk: normal
Master design: approved mockup v9 (`docs/ui/arcade-hud-juice.html`, brief `docs/ui/arcade-hud-juice.md`, style `docs/ui/arcade-retro-style.md`); rubric `docs/product/arcade-retro-rubric.md`; the verifier's findings `docs/reviews/arcade-refresh-verify.md` (the polish wave Daniel approved on 2026-11-05: "Polish wave for findings 1 to 6 and 8"). Hand-offs of the build tickets: `docs/cards/arcade-hud-juice.md`, `arcade-live-finish.md`, `arcade-replay-2d.md`, `arcade-replay-3d.md`.

## Requirements covered
| Id | Daniel's words | Criterion (from the ledger) |
|---|---|---|
| R-0033 | "The diagrams you showed me still look rudimentary. I really don't like the basic shapes being used, and the circular shapes take away from the "arcade" aesthetic. It instead looks like a kid's first game in roblox. Also, All of the buttons and panels look way too basic. Having every UI component loo..." (full words in the ledger) | (12) No UI element overlaps another and edges, margins and baselines align on the pixel grid; HUD elements have breathing room and the top strip is not congested; (7) Every screen looks complete and visually appealing: HUD elements are grouped into one or two clusters (not scattered), and no large region is empty so that it looks like something is missing; side and corner areas carry purposeful content (cabinet art, hero art, how-to-play or high-score panel) without changing the play field or any rule |
| R-0024 | "the arcade games' UI, look and feel, and even the objectives of some games feel bland and not exciting, and because the art style is so inconsistent between games it looks unprofessional..." (full words in the ledger) | (4) 0 unintended overlaps and play minimums hold in every state on the three devices |

## Findings to fix (verifier, 2026-11-05)
- F1 The Aura Tournament banner (venue `Tournament` ScreenGui, `src/client/Tournament.luau`, `src/shared/TournamentLayout.luau`) sits over the arcade play field, time plate and intro card on phone and tablet (Snack Drop, Run and Escape, Brick Buddies, Bagel Tennis). Evidence: `docs/reviews/arcade-refresh-verify/401x778-brickbuddies-mid-tournament-banner-over-field.jpg`, `401x778-bageltennis-mid-tournament-banner-over-field.jpg`, `1375x1032-snackdrop-leave-tap1-sure-tournament-banner-over-field.jpg`.
- F2 `scripts/studio/overlap-audit.luau` fails on every arcade game and device: the shell's layered stage art has no `IntendedOverlap` marks (or the audit needs a rule for stage layers). Evidence: `docs/reviews/arcade-refresh-verify/audit-results.md`.
- F8 Leave hit area is 33x33 on the portrait tablet (1032x1375); minimum 44 px. Phone landscape and tablet landscape are 45x45.

## Preferences and lessons applied
Paste this block into a ui-lane brief. Name the lesson rows by date and quote; do not copy their text.

- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Arcade game UI is retro (Daniel, 2026-11-04).** Study classic arcade games (Pac-Man, Galaga, Pong, Donkey Kong): simple, charming, chunky pixel-style shapes, a small fixed palette, a different silhouette per component role, and nothing flat: every element pops (depth, motion or feedback) so it is fun to engage with; no round buttons or pills, no rectangle nested in a rectangle as the default panel. Lay screens out the way classic arcade games do (balanced negative space; do not line everything up along the top; do not crowd one place or leave the screen sparse). No player name-and-portrait box in game HUDs, especially single-player; the turn ring carries no face. Keep it simple. A screen must look complete: group HUD elements into one or two clusters, and never leave a large region empty so it looks like something is missing (fill side and corner areas with purposeful art or panels, not by changing the play field). Keep the focus on the centre play field: calm sides (few bright modules, the rest low-contrast bezel art); a side panel that crowds the screen is as wrong as an empty one. The game screen is the biggest part of the UI (full-bleed stage, HUD over it, as in Snack Drop); one text size per element type; every element has a function (no duplicates or decoration for its own sake); controls match the other elements (no one-off shapes). The model is Club Penguin's Thin Ice (`docs/ui/references/thin-ice-arcade-ui.jpg`): the cabinet is visible around the game so the player feels inside a machine, the game screen is about 90 percent of the view, one thin status strip on top and one thin strip at the bottom, one consistent style, pixel graphics in the game. The frame matches the station: a cabinet bezel for cabinet games, an air hockey table rim for Bagel Tennis (Daniel, 2026-11-04). Replaces the glossy sticker look for arcade games only; the venue and menus keep `hangout-ui-style` until Daniel says otherwise.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail, games share one art system, battle screen one decision per state; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.

Lessons (`docs/quality-lessons.md`): 2026-11-04 retro direction, layout, focus, stage size and text size rows; 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-02 overlap audit on every state.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-05 |
| Approved by Daniel (in chat) | [x] 2026-11-05: polish wave for findings 1 to 6 and 8, as recommended |
| Built (commit hash) | [x] 2026-11-06, hash in the commit that holds this line (see `git log -- docs/cards/arcade-polish-overlays.md`) |
| Code review (docs/reviews/arcade-polish-overlays-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| Re-judge A1 to A15 (Haiku, built screens, banner closed and open) | [ ] |
| Verified by the verifier lane | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Scope
While an arcade game screen is open the tournament banner must not cover the play field, strips or intro card: collapse it to a thin chip placed outside the field (or into the top strip's free corner) and restore it when the game closes; no change to tournament rules, payouts or the server. Mark stage layers `IntendedOverlap` in the shell (or add the audit rule) so `overlap-audit.luau` reads 0 unintended overlaps for every game on 750x381, 401x778 and 1375x1032. Leave hit at least 44x44 on every device, drawn size unchanged.

Order group: A (parallel with arcade-polish-live). Studio: verifier-style captures at the end: one stretch per device set (at most 5 minutes).

## Files this ticket will touch
- src/client/Tournament.luau
- src/shared/TournamentLayout.luau (read the tests `tournament*.spec` first)
- scripts/studio/overlap-audit.luau
- src/client/ArcadeShell.luau, src/shared/ArcadeLayout.luau (Leave hit and `IntendedOverlap` marks only)
- tests/specs/arcadelayout.spec.luau, tournament specs
Shared files (`Config.luau`, spec files) are held by one ticket at a time; claim first (`python scripts/agent-claims.py claim arcade-polish-overlays <paths>`).

## Acceptance criteria
- [x] `overlap-audit.luau` reports 0 unintended overlaps for all 7 games on the 3 devices (and 1032x1375), with the tournament banner open and closed. Result: 56 audits, all 0 (first commit, `docs/reviews/arcade-polish-overlays/audit-results.md`); after the review fixes the sweep was re-run on 750x381 for all 7 games, banner open and closed: all 0 (Snack Drop's marks changed; it was not re-run on the other three devices, the code path is the same).
- [x] The banner never overlaps the field, the strips or the intro card (captures on the 3 devices): `arcadelayout.spec` chip checks (1272 checks) plus the harness "over" column (nothing, except Snack Drop's chip over the top 39 px of its full-bleed field, above `safeTop`); screenshots in the evidence folder.
- [x] Leave hit 44x44 or more on all devices: `arcadelayout.spec` (5 scales x 4 devices x 7 games, mutation-checked by the reviewer) and Studio `LeaveHit` 45, 45, 45 and 44 (1032x1375).
- [x] (review) The chip restores when a game closes: `tournamentchip.spec` (rules and the source chain from every way out of a game to the banner) and a scripted Studio check: game open chip=true banner=false; after close chip=false banner=true; again on a second game.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 0 unintended overlaps, banner open and closed | L4 | harness `tools/arcade-audit-run.luau` over the repo's overlap and uicheck modules, 7 games x 4 devices (then 750x381 again after the review fixes) | `docs/reviews/arcade-polish-overlays/audit-results.md` | pass |
| Chip never on field, strips, intro | L1 + L4 | `lune run tests/run arcadelayout`; harness "over" check; captures | evidence folder `*-banner-open.jpg`, `*-pixel-chip.jpg` | pass |
| Leave hit 44 | L1 + L4 | `lune run tests/run arcadelayout`; `LeaveHit` AbsoluteSize in the harness | `audit-results.md` | pass |
| Chip restores on game close | L1 + L4 | `lune run tests/run tournamentchip`; scripted Studio open, close, open, close | `audit-results.md` (addendum) | pass |
| Chip is a pixel plate, no round shape or outline; marks stay narrow | L1 | `tournamentchip` (no UICorner or UIStroke in the chip, ten shell marks, none on a stat, Leave or pad face) | `tests/specs/tournamentchip.spec.luau` | pass |

## Hand-off
- Done: F1 the tournament banner turns into a thin chip (`Tournament.luau`) in a slot the shell reserves (`ArcadeLayout.chip`, the shell's empty `TournamentChipSlot` frame: the widest free stretch of the top strip's row, else the row under the strip in a stage gutter, 30 px clear of the field) while an arcade game is open, and is the normal banner again when the game closes; no change to tournament rules, payouts, remotes or the server. F2 `IntendedOverlap` marks on the shell's stage, frame pictures, strips, field (scope inside), pad icons, the full-bleed Snack Drop HUD and the Racers progress car; the audit reads 0 unintended overlaps for all 7 games on 750x381, 401x778, 1375x1032 and 1032x1375, banner open and closed (`docs/reviews/arcade-polish-overlays/audit-results.md`, 24 screenshots, harness in `tools/`). F8 the Leave hit is `max(45, ceil(44 / stage scale))` design px (45 on three devices, 44.3 on the glass at 1032x1375, was 33), drawn key unchanged; `arcadelayout.spec` grew from 350 to 1272 checks (scales, chip slot, hit area).
- Unverified: a real station match (the harness mounts the real shell and game screen without a server match, 4.5 s idle); the intro card, results card and waiting panel with the chip up; the expanded sign-up card and the "In!" line while a game is open (the chip shows one line only; Join is not offered in a game); `clipped` counts above 0 remain (stage tiles cut by the screen clip, scenery); no Haiku re-judge and no ui-reviewer run; no code review file yet; the venue banner outside a game was not re-checked.
- Files held: released after the commit (`src/client/Tournament.luau`, `ArcadeShell.luau`, `src/shared/ArcadeLayout.luau`, `Config.luau` (3 keys: ChipMinW, ChipMaxW, ChipFieldGap), `tests/specs/arcadelayout.spec.luau`, this pack, `docs/reviews/arcade-polish-overlays/`). `TournamentLayout.luau`, `overlap-audit.luau` and the tournament specs were not changed.
- Next session needs: code review of the diff (the marks: strips, frame pictures and the chip are marked without scope, so a future overlap that involves them is not found by the audit; the layout spec is the guard); re-judge A1 to A15 with the banner closed and open; `arcade-polish-live` edits the game files and `arcadescreens.spec`, so the final intro/field captures should be re-taken after both tickets land.
- Review fixes (second commit): the chip is a stepped-corner pixel plate in the arcade palette (no UICorner or UIStroke); the full-bleed marks moved from each stat, Leave and pad face to ONE mark on the field, so stat-vs-stat, stat-vs-pad and chip-vs-stat are audited and guarded (`arcadelayout.spec` plus `tournamentchip.spec` pin the marks); the restore chain has a spec and a scripted Studio check; `shared/TournamentChipRules` holds the pure rules.
- Outstanding items: none new as Backlog cards. Notes for the PO: (1) a player in a game cannot Join the tournament from the chip (it is read-only); (2) Basket Toss's rim hangs 26 px outside its field, which `ChipFieldGap` works around but a game-side fix would be cleaner.

## Verdict
Ready to dispatch (approved by Daniel on 2026-11-05).
