# UI design wave follow-ups: re-verification (ticket `ui-design-wave-followups`)

Verifier `verifier-ui-design`, 2026-11-12, Sonnet, HEAD `a2e0633` (fix commits 4981c1e V1, 3dc7927 V2, c8ed264 V3, 09cddb8 V4, 99813ea V5, 134c46f). Re-check of findings V1 to V5 of `docs/reviews/ui-design-wave-verify.md`. Evidence: this file, `ui-design-wave-followups-verify/captures/` (12 board captures). Method and tool: the first report's `ui-design-wave-verify/audit-output.md` ("Tool and sync"); the compact audit module was written again from the same rules (own gui, text under 15.5 px with `UITextSizeConstraint` minimums, taps under 44, contrast, overlaps with `IntendedOverlap`, lit-face centre against button centre) and the board games ran through the real `Server/Games` modules (stand-in partner). Studio: 750x381, 401x778, 1375x1032, 1032x1375; sync check first: 241 scripts, digest 163667240 in Studio equal to the repo (the two earlier attempts today read the stale 885758487 and stopped). Lock stretches per device, released after each; temporary instances and the simulator are cleaned up.

## Result

| Finding | Result | Measured |
| --- | --- | --- |
| V1 board visible (R-0040) | **pass** | Checkers, Four in a Row and Mancala show squares, pieces, discs and pits on all four devices (12 captures); no opaque element sits above `Play` over 20 percent of it (0 in 12 states) |
| V2 Odds lit face (R-0037) | **pass** | rim 76x42 in 84x44 (750x381), 82x42 in 90x44 (401x778), 88x50 in 96x52 (both tablets); faces off by more than 1 px: 0 of 8, 8, 8, 8 chunky buttons on the Wheels list |
| V3 How to Play emoji (R-0037) | **pass** | emoji scan 0 on all four; `More games` button's icon is a drawn Frame (was "❓") and the Back to top icon too (no button shown below 750x381 scrolling) |
| V4 Results card taps (R-0037) | **pass** | 1032x1375: Close 44x44, Done 127x44 (was 33x33 and 127x36); 750x381: Close 44x44, Done 170x48; 401x778 and 1375x1032 the same 44x44 and 170x48; tap under 44: 0 on all four |
| V5 Shop on 401x778 (R-0039) | **pass** | own-gui overlaps 0 (was 2); `BestValue` badge 88x24 at 96,290 on its own line clear of Buy (117x56); 0 on the other three devices |

## Regression sweep (menus own gui, board games, Results card), 4 devices

| Check | 750x381 | 401x778 | 1375x1032 | 1032x1375 |
| --- | --- | --- | --- | --- |
| Menus (Wheels, Shop, Style, Emotes, How to Play, Snack Bar): own overlaps | 0 each | 0 each, Snack 4 (drawn pizza, cup and pretzel parts, as before) | same | same |
| text under 15.5 px, taps under 44, clipped, off-screen, overflow, contrast, emoji | 0 on every state | 0 | 0 | 0 |
| Lit-face centre (button against `Rim`, 1 px) | 0 off in 22 buttons | 0 off in 23 | 0 off in 23 | 0 off in 23 |
| Style chips | one row of six (87x44) | two rows of three (73x44) | one row of six | one row of six |
| How to Play tiles with art | 10 of 10 | 10 of 10 | 10 of 10 | 10 of 10 |
| Shop footer, Buy | 11 words, 163x56 primary | 117x56 primary | 163x56 primary | 163x56 primary |
| Board games: own overlaps other than the drawn key and plaque layers | 0 | 0 | 0 | 0 |
| Board games: Play rect | Checkers 231,18 288x288; Four in a Row 207,18 336x288; Mancala 119,18 512x288 | 8,126 384x384; 11,186 378x324; 8,198 384x264 | 231,30 912x912; 236,99 903x774; 99,84 1176x588 | 72,132 888x888; 75,204 882x756; 12,210 1008x720 |
| Board games: tap under 44, text under 15.5, clipped | 0 | 0 | 0 | 0 |
| Engine touch controls against keys, text and `Play` | not repeated (Play rects equal the first run's) | not repeated (same) | not repeated (same) | re-measured: `ThumbstickStart` 58,1131 148x148, zone hits 0 |

HUD step-aside: Menus against other guis (cross) 0 on every state (AuraTags plate set aside as before). The Play rects of all 12 board states equal the first run's, so the first run's touch-zone measurement (0 hits in 12 states, jump 1205,764 120x120, thumbstick 58,788 148x148 on 1375x1032) stands; only 1032x1375 was re-measured.

## Ledger

| Requirement | Result |
| --- | --- |
| R-0039 art and content | **verified** (V5 closed; every ledger criterion measured; the Odds tap and shown-equals-server check could not be clicked and are listed below) |
| R-0040 board games table shell | **verified** (V1 closed; frame, layout rects, no portrait box or ring face, touch-zone clearance all measured) |
| R-0037 window family | stays `built`: V2, V3, V4 pass, but Gift was never rendered and Quests only through a clone on 750x381 (no click in Studio MCP) |
| R-0041 | not touched (waits for Daniel's eyes on 401x778 and the Basket Toss score check) |

## What stayed unverified, and why

- **Gift panel and the real Quests/Goals door** (R-0037): not reachable without a click; the clone route for Gift needs Quests' toast kit. Quests clone (first report): 6 chunky faces at 0.0, tab and Close as the family.
- **Odds opens the odds; shown odds equal the server wheel; two-tap Leave; Done lit while a jump can end; THEIR TURN**: need clicks or a partner move.
- Touch-zone clearance on 750x381, 401x778 and 1375x1032 not repeated (layout rects identical; see above).
- Judged lines (R1 to R10, A1 to A15), contact sheet, mockup compare and judge v2: not run; I read the 12 captures myself.
- Studio: the lock was taken per device stretch (about 5 to 8 minutes each, the first including the kit install).

## Hand-off
- Done: sync 0 differ; V1 to V5 re-checked on 4 devices with 12 board captures; regression sweep of menus, boards and Results; ledger: R-0039 and R-0040 verified.
- Unverified: Gift and the Goals door (R-0037), the Odds tap, two-tap Leave, Done and THEIR TURN states, the Basket Toss score check and Daniel's eyes on 401x778 (R-0041).
- Files held: none, released
- Next session needs: R-0037 closes when Gift is rendered (a click path or a Gift clone with the Quests kit); R-0041 still waits for Daniel.
- Outstanding items: "Verify Gift panel and Goals door in Studio (R-0037)"; "Verify Odds tap, two-tap Leave and Done/THEIR TURN states in Studio"; "Declare IntendedOverlap on drawn key, plaque and icon layers" (V6, from the first report); "Arcade pads over the engine thumbstick" (V7); "Studio MCP cannot click or fetch local files" (V8); "Daniel: look at the arcade screens on 401x778 (R-0041)"
