# What I saw: G2 captures (R-0058)

Result: the two sets are not equal. 18 of 24 shots are the same and 6 venue shots changed. The set does not meet A6, and some shots fail A5.

Pack: `docs/cards/gate-g2-shot-states.md`. Sets: `2026-11-29-g2a` and `2026-11-29-g2b`. Diff: `diff.json` in this folder.

## Build

| Shots | `git rev-parse HEAD` for both sets | Sync check in Studio |
| --- | --- | --- |
| 16 screen shots | `2b85003` | 0 differ (281 scripts) |
| 8 venue shots | `6bbf52f` | 0 differ (280 scripts), venue `parts=5624 stations=64 hash=504987907` |

- The source changed between the venue captures and the final screen captures. Commit `693195f` (R-0064) changed `Venue.luau` and added `VenueText.luau`. Each shot has the same build in set A and in set B.
- At the start, Studio held the uncommitted edit in `src/client/Quests.luau`. Another session committed it as `f4273c6`. All final shots include it.
- At the start, Studio held an old `DevCommands`. I put the HEAD source into the Edit datamodel. I did not save or publish the place.

## Capture method

These points differ from `docs/releases/README.md`.

- The default camera is not stable between two playtests. The first pair used it: 21 of 24 shots changed (15 screen shots and 6 venue shots). The G4 screen shot was the same.
- For the final screen shots, I pinned the camera at the V1 anchor. I did not pin it for G4.
- I ran `resetProfile` at the start of each playtest.
- A new profile does not show the Goals door or the Gift door. For H2 and H3 (both sets) and H1 (set A), I ran `quest reset` and `quest unlock Snake` first. H1 in set B showed the doors from the stored profile.
- I pasted the client steps of `gate-mode.luau` into `execute_luau`, with a loop that hides the first hint, the tournament chip and the name plates.

## Diff result

| Changed id | Cause |
| --- | --- |
| venue-raceway, venue-boardcafe | Only the Spin door ring. The mask in `golden-shots.json` is not on the ring at 1566x753. |
| venue-lobby | The ring, and the lights that move at the tunnel. |
| venue-arcade | The ring, the crowd and the battle clock. |
| venue-partyroom | The ring, and neon, balloon and cabinet pixels that move. |
| venue-videoalley | The ring, and the cabinet screens that move. |

Mask proposal (not applied): use `[0.89, 0.74, 0.11, 0.21]` for the ring on the venue shots. A trial with a copy of the shot list gave 20 same and 4 changed (lobby, arcade, partyroom, videoalley). The trial replaced the old venue masks.

The masks hide real differences. The wheel angle in P4 and P5 changes between runs.

## One line for each shot

| Code and id | Verdict | What I saw |
| --- | --- | --- |
| H1 hud-land | A5 fail, A6 pass | All controls show. No control covers sign text. Goals and Gift cover part of the compass inlay in the pinned view. |
| H2 hud-port | A5 pass, A6 pass | All controls show. The top icons cross the neon arch. Gift is near the inlay edge. |
| H3 hud-tab | A5 fail, A6 pass | Goals, Gift and Spin cover parts of the compass inlay in the pinned view. |
| P1 results-land | A1 pass, A6 pass | The Checkers card shows "You win!" and +10 tickets. |
| P2 results-tab | A1 pass, A6 pass | The same card shows at the center with +10 tickets. |
| P3 wheel-menu-land | A3 pass, A6 pass | 4 wheels show. Season 1 is locked with "Coming soon". |
| P4 wheel-reveal-land | A6 pass (masked) | The Epic result shows Claw Crab with Done and Wheels. |
| P5 wheel-reveal-tab | A6 pass (masked) | The result shows. A thin dark line shows on the lower part of the wheel. |
| P6 shop-land | A6 pass | 2 ticket packs show. Each Buy label is on one line. |
| P7 shop-port | A6 pass | 2 ticket packs show with full-width Buy buttons. |
| P8 shop-tab | A6 pass | The window fits its content. |
| P9 goals-land | A3 pass, A6 pass | 3 goals show. The weekly circles are clear of the reward. |
| G1 board-land | A6 pass | Checkers is in play against the practice bot with the timer at 27 s. |
| G2 arcade-land | A2 pass, A6 pass | Snake shows score 1. No Results card shows through the frozen copy. |
| G3 arcade-port | A2 pass, A6 pass | Snake shows score 1. No Results card shows through the frozen copy. |
| G4 clash-land | A2 pass, A6 pass (masked) | The meter is stopped near the middle. The opponent and the aura show. The blue ring is beside the player, not below the feet. |
| V1 venue-lobby | A4 pass, A5 pass, A6 fail | The inlay and the tunnel mouth are clear. The ticket pill covers part of a sign shape at the left edge, with no text under it. |
| V2 venue-arcade | A4 pass, A5 pass, A6 fail | The arena screen is visible. A magenta band crosses the view directly above its title, but does not cover the bracket. |
| V3 venue-raceway | A4 fail, A5 pass, A6 fail | All 4 Racers cabinets show. A pink bench stands in the foreground. A pillar covers part of the right side and the RACEWAY sign. |
| V4 venue-prizehall | A4 pass, A5 fail, A6 pass | The wheel and the counter are clear. Gate mode hides the 3D prizes. The Today card covers part of a neon sign at the left. |
| V5 venue-boardcafe | A4 pass, A5 fail, A6 fail | 3 rugs, tables and lamps show. The Today card covers part of the LOBBY neon sign. |
| V6 venue-foodcourt | A4 fail, A5 fail, A6 pass | The counter is small, far and too bright. Help, Battle and Emotes cover the PRIZE HALL sign. |
| V7 venue-partyroom | A4 fail, A5 pass, A6 fail | A yellow post and a glass wall cover the right half. Only 2 cabinets are fully clear of them. |
| V8 venue-videoalley | A4 pass, A5 pass, A6 fail | The cabinet arc, rings and chevrons show. Help covers a neon triangle. A large pillar fills the left edge. |

No venue camera is inside a model. The A4 table in the README has 8 rows. The A4 verdicts above tell if the picture agrees with the row.

## Camera proposals (not applied)

- V7: eye offset `(18, 8, -11)`, look offset `(35, 4.5, -31)`. The 3 cabinets and the full arch show between the post and the wall frame. The frame stays at both sides.
- V3: no better eye. Eyes `(29, 9, 0)` and `(19, 8, 0)` from the base still show the bench and the pillar. A prop move or a side view is necessary.

## Open problems

1. A6: move the venue ring mask. Then freeze or mask the crowd, clock, screens and moving lights.
2. A6: add the screen camera pin and the hide loop to `gate-mode.luau`.
3. The shot list must set the Goals state for H1 to H3, and `resetProfile` for each set.
4. A5: the HUD covers sign text in V4, V5 and V6.
5. V3, V6 and V7 cameras need work after `gate-venue-dress`. Capture all venue shots again on the new build.
6. Decide if the H1 and H3 overlap on the inlay counts, because a player does not see the pinned view.
7. I did not make rects, judge verdicts or the M audit.
