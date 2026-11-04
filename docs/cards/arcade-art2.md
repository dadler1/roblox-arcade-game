# Card pack: Arcade art: the ~40 new sprites, contact sheets, upload (ART2)
Slug: arcade-art2 · Trends brief: current (review by 2026-12-31) · Date: 2026-11-04
Requirements: R-0024
Lane: UI · Product lane: ui · Risk: normal
Master plan: `docs/cards/arcade-games-refresh.md` (D1 to D10 approved as recommended, 2026-11-04). This pack is the short ticket for slice ART2; read the plan sections named below, not the whole file. **Build is HELD until Daniel says "go".**

## Requirements covered
| Id | Daniel's words (verbatim unless marked) | Acceptance criterion and its check |
|---|---|---|
| R-0024 | "the arcade games' UI, look and feel, and even the objectives of some games feel bland and not exciting, and because the art style is so inconsistent between games it looks unprofessional" | (1) The 7 arcade screens side by side read as one arcade (same frame, plate, outline weight, type); each game 12+ of 16, no zero line - check: `ui-reviewer` contact sheet on 3 devices (AR-c); (2) A child understands each objective in five seconds without reading; each game has a distinct hero visual - check: intro card per game, `playtester` (AR-d) |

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
| Built (commit hash) | [ ] |
| Code review (docs/reviews/arcade-art2-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (`ui-reviewer`, contact sheet on three devices) | [ ] |
| Economy checked | [ ] not needed: no payout change (AR-i) |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Scope
Plan section 3 (the sprite list) and the ART2 row of section 5. Add the ~40 sprites to the generator in the kept sticker style (D4), build the sheets, show each contact sheet to the PO for Daniel's approval (send the preview files, not chat prose), then `upload_image` under the Studio lock, update `art/games/ids.json`, run `gen_gameassets.py`. The bulk import to the group (D3, AR-h) is a Daniel task, not this ticket.

Order group: A (parallel with arcade-kit). Studio: one upload stretch (at most 5 minutes) under the lock; Daniel approves each new contact sheet before use. Builder: Sonnet.

## Files this ticket will touch
- scripts/art/arcade_sprites.py
- scripts/art/make_sheets.py (Pillow venv, see docs/ui/games-asset-list.md)
- art/games/* (new sheets, previews, ids.json)
- src/client/GameAssets.luau and tools/gen_gameassets.py output (ids only)
- docs/ui/games-asset-list.md
Shared files (`Config.luau`, spec files) are held by one ticket at a time; claim first (`python scripts/agent-claims.py claim arcade-art2 <paths>`).

## Acceptance criteria
- [ ] Every new sprite is in the sticker style (thick Ink outline, glossy gradient, palette tokens) and appears in a contact sheet Daniel approved.
- [ ] `gameassets.spec` passes: every id in `GameAssets` exists in `ids.json`, no asset id outside `GameAssets`.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| sticker style, approved | L4 (Daniel's eyes) | contact sheets in `art/games/*_preview.jpg` | `docs/reviews/arcade-art2-*.md` | todo |
| ids consistent | L1 | `lune run tests/run gameassets` | `docs/reviews/arcade-art2-*.md` | todo |

## Hand-off
**SUPERSEDED 2026-11-04** by R-0033 / ticket `arcade-retro-art`; no upload will happen. See `docs/reviews/arcade-art2-build.md`.
- Done: 39 sprites drawn in 7 new sheets, contact sheets built (`art/games/arcade2_preview.jpg`), `gameassets` passes. Waiting for Daniel's approval; then upload under the Studio lock, ids into `ids.json`, `gen_gameassets.py`.
- Unverified: never seen in a game screen; Daniel has not approved the look yet (see `docs/reviews/arcade-art2-build.md`).
- Files held: none (claims released).
- Next session needs:
- Outstanding items: the sticker sheets are not uploaded and the sheet PNGs are untracked; the retro ticket decides whether they are deleted.

## Verdict
Ready to dispatch when Daniel says go. Order and groups are in `docs/product/progress.md`.
