# UI design wave: verification (wave `ui-design-wave`)

Verifier `verifier-ui-design`, 2026-11-09, Sonnet, HEAD `e562270` (code of ad47b2e, c1dc4d7, 28e6245, 36ba978, ce5463c, 160cabb, fdc4585). Requirements R-0037, R-0039, R-0040, R-0041. Measured output: `ui-design-wave-verify/audit-output.md` (read its "Tool and sync" section first); offline: `ui-design-wave-verify/offline-check.txt`, `offline-specs.txt`; captures: `ui-design-wave-verify/captures/`. First attempt (same day) stopped at a stale Studio; this run follows Daniel's Rojo connect: sync 241 scripts, digest 885758487, 0 differ.

## Result

| Requirement | Result | Why |
| --- | --- | --- |
| R-0037 window family | **failed** | The Wheels list's three Odds buttons have their lit face 11 px off centre on all four devices (rim 54x42 in an 84x44 button; capture). How to Play's `More games` and `Back to top` buttons still draw the emoji glyphs "❓" and "⏫" (750x381). The Results card Close is 33x33 and Done 127x36 on 1032x1375. The rest holds (below). Gift not audited |
| R-0039 art and content | **not verified** | Tile art 10 of 10, pie 96, Style chips, Shop footer and Buy, snapping, Aura two columns all measured and pass. Open: the Shop on 401x778 has the BestValue badge over the Buy button (2 undeclared overlaps), and the Odds tap that opens the odds and the shown-equals-server check could not be driven (no click) |
| R-0040 board games table shell | **failed** | On Checkers (750x381, 1032x1375) and Mancala (1032x1375) the board is not drawn: a flat peach rectangle covers the squares, pieces and pits (`TableScenery.BoardLip` z 7 over `Play.Frame.Board` z 1 in a Global-ZIndex gui). Frame, no portrait box, no ring face, touch-zone clearance and layout numbers all measured fine |
| R-0041 arcade follow-ups | **not verified (every measured number passes)** | 28 of 28 cells: Leave 48/42/45, words on the status icons, share 88.6 to 97.5 percent, fill under 85 percent only in the five allow-listed cells. Waits for Daniel's eyes on 401x778 (his criterion) and the Basket Toss HUD against Results score check, which needs a scored round |

## Offline (no Studio)

| Command | Result |
| --- | --- |
| `scripts/check.sh --summary` | 117,097 checks, 0 failed, 138 spec files, all checks passed |
| `lune run tests/run <name>`: windowlayout, menulayout, quests, drawnicons, wheellayout | 1,144 / 199 / 1,217 / 92 / 728 checks, 0 failed |
| stylemenulayout, listsnap, tablelayout, gamelayout, arcadelayout | 130 / 515 / 851 / 16,044 / 2,556 checks, 0 failed |
| arcadescreens, replaycontract, arcadescore, arcadescore3d, judgerubric | 619 / 77 / 368 / 99 / 196 checks, 0 failed |

## One row per requirement and criterion

| Id | Criterion | Check run | Result | Evidence |
| --- | --- | --- | --- | --- |
| R-0037 | 1. One window title and frame style across Menus, Quests, Gift, Aura Battles; chunky Done/Leave/Back/Again with a lit face centred on the button (including the Results card) | own-gui and all-guis audit per Menu on 4 devices; `Rim` centre against button centre; Results card on 4 devices; Quests (clone) and Aura Battles (clone) on 750x381, Aura on 3 more | **fail**: faces centred (dx, dy 0.0) on 26 of 29 measured chunky buttons at 750x381 and on every Shop, Snack Bar, Style, Emotes, Results, Quests, Aura and How to Play button; the 3 Odds buttons are 11 px off on every device. Tab, red Close X (44x44), lime Results tab, Aura wording ("Watch the fight", Auto, Cinematic hint) pass. Results Close 33x33 and Done 127x36 on 1032x1375. Gift and the real Quests door not driven | audit-output.md (R-0037); captures/750x381-wheels-odds-face-offset.jpg, 750x381-results-card.jpg, 401x778-results-card.jpg, 750x381-quests-clone.jpg |
| R-0037 | 2. Snack item art, Quests goal icons, the Wheels arrow and the ticket glyph in Buy buttons are drawn icons, not emoji or text glyphs | emoji and arrow scan of every visible TextLabel on the audited screens; grep of `src/client` | **fail on the screens**: How to Play `More` "❓" and `Back to top` "⏫"; Quests Toast "🎁". The four named items themselves (snack art, goal icons, Wheels arrow, Buy ticket glyph) show no glyph in the scan. Known Backlog: gift and lock emoji in Gift and Quests captions, the `Icons.luau` glyph fallback table, flame | audit-output.md; grep in the Hand-off below |
| R-0039 | 1. Each How to Play tile has the cabinet's art; the wheel list uses the reveal wheel's art at small size | tile `Art` images; pie sizes | pass for presence and size: 10 of 10 tiles with an `Art` image on 4 devices; pies 96, 92, 240, 240. The cover-the-words judgement (R10) is Daniel's | audit-output.md (R-0039) |
| R-0039 | 2. Lists snap to whole rows; Style chips stay on one row (Daniel accepted one non-scrolling row of six on 750x381, two rows of three narrower); Shop footer under 12 words with a coral primary Buy; wheel Odds hold the odds | scroll cuts, chip rects, word count, Buy `Role`, Aura switch rects; Odds click not driven | partly pass: snap (scroll cuts 0 in Snack Bar and Aura; How to Play 2, 5, 3, 3 whole rows), chips (1 row of 6 on 750x381 and both tablet cells, 2 rows of 3 at 401x778), footer 11 words at 16 px, Buy `primary` 163x56 and 117x56, Aura two columns on 750x381. **Open:** Shop 401x778 `BestValue` over `BuyTicketsSmall` (358 px2); Odds opening and odds equal to the server wheel not driven | audit-output.md |
| R-0040 | 1. Arcade-family frame, balanced layout, no panel touching the bottom, panel inside the area the engine touch controls leave free | audit and TouchGui measurement on 3 games x 4 devices; captures on 750x381 and 1032x1375 | **fail**: frame, balance and clearance pass (Play bottom gap 17 at 750x381; zone hits 0 against `ThumbstickStart` and `JumpButton` on all 12 states), but the board itself is hidden by a peach rectangle (Checkers 750x381 and 1032x1375, Mancala 1032x1375 captured; same code on the other states) | audit-output.md (R-0040); captures/*-board-hidden.jpg |
| R-0040 | 2. No name-and-portrait box and no face in the ring; opponent's name plain text | grep and screen | pass: grep finds only comments; screens show "PIXEL PETE" / "VS PIXEL ..." text, ring with seconds and no face | audit-output.md |
| R-0041 | 1. Words on the status icons, dimmed Brick wall, Leave X near 44 with the 45 px hit | 7 games x 4 devices | pass (measured): words listed in audit-output.md; Leave tab 48x48, key 42x42, hit 45x45 in 28 of 28; Brick wall dim in `captures/401x778-brickbuddies.jpg` (visual) | audit-output.md; captures/401x778-brickbuddies.jpg |
| R-0041 | 2. Allow-list cells; phone-upright bands carry play space or purposeful content; replay contract untouched | fill and share per game and device; specs; captures | pass for the numbers: fill under 0.85 only in the five allow-listed cells (77.5 to 84.4 percent tablets, Run and Escape 82.5 on 750x381), share 0.886 to 0.975; arcadelayout, gamelayout, replaycontract, arcadescore specs pass. Bands show plaques, hint, POWER meter and pads; **Daniel's eyes on 401x778 pending**. HUD score equal to the Results score for Basket Toss not run | audit-output.md; captures/401x778-brickbuddies.jpg, 401x778-runescape.jpg |

## Failures and findings (the PO makes the tickets)

| # | Requirement | What was seen | Evidence |
| --- | --- | --- | --- |
| V1 | R-0040 | Board games draw no board: the peach `BoardLip` (z 7) and `BoardShadow` (z 6) of `TableScenery` sit above `Play.Frame.Board` (z 1) and its pits in a `ZIndexBehavior.Global` gui, on Checkers and Mancala as captured (all three games share the shell). Squares, pieces and pits are not visible; the game is unplayable by sight | captures/750x381-checkers-board-hidden.jpg, 1032x1375-checkers-board-hidden.jpg, 1032x1375-mancala-board-hidden.jpg |
| V2 | R-0037 | Wheels list Odds buttons: the lit face (`Rim`) is 11 px right of centre and narrower than the button (54x42 in 84x44; 60x42 in 90x44; 66x50 in 96x52), on all four devices and all three cabinets | captures/750x381-wheels-odds-face-offset.jpg; audit-output.md |
| V3 | R-0037 | How to Play `More games` and `Back to top` icons are the glyphs "❓" and "⏫" (750x381; the buttons show only while the list scrolls) | audit-output.md |
| V4 | R-0037 | Results card on 1032x1375 (stage scale 0.75): Close 33x33, Done 127x36 (under 44); this is the earlier finding F7, unchanged | audit-output.md |
| V5 | R-0039 | Shop on 401x778: the `BestValue` badge and its label overlap `BuyTicketsSmall` by 358 and 116 px2, undeclared | audit-output.md |
| V6 | tooling and design hygiene | Layered drawn parts are not declared `IntendedOverlap`: key `Base` under `Face` (Leave and Done: 20 pairs in Checkers, 10 in the other two), `Plaque.Lip`/`Base`/`Bulb` (60 pairs on Four in a Row and Mancala upright), drawn icon parts (Quests, Snack art, Aura shield). Any strict overlap audit reads 10 to 180 findings per board-game state | audit-output.md (R-0040), counts in each state |
| V7 | outside the criteria | Arcade pad hit areas (and their words) lie inside the engine thumbstick (Snack Drop, Run and Escape, Mountain Racers on 750x381 and both tablets; Snake and Bagel words on the upright phone) | audit-output.md (R-0041) |
| V8 | tool | Plugin HTTP to localhost is refused; the Studio MCP and `VirtualInputManager` cannot click, so Gift, the Goals door, the Odds button and the two-tap Leave cannot be driven; the audit kit was re-implemented compactly | audit-output.md |

## What stayed unverified, and why

- **Gift** (R-0037): its door cannot be clicked and its panel needs Quests' toast kit; not audited. Quests only on 750x381, through a clone, without the HUD step-aside.
- **Odds opens and equals the server wheel** (R-0039): needs a click.
- **Leave needs two taps and forfeits; Done lit only while a jump can end; THEIR TURN** (R-0040): no click or partner move was driven (Done was unlit at turn start, the ring and "YOUR TURN" were measured); the `leaveconfirm` logic is covered offline.
- **Basket Toss HUD score equals the Results score** (R-0041): needs a scored round.
- **Contact sheets, mockup compare and judge v2**: not made; I read the 11 captures myself. Contrast: shadow labels read 1.0 (exempt); every other label passes; the rows over images are not read.
- Quests and Aura on 1032x1375, Quests on three devices, the board-game captures on 401x778 and 1375x1032 (same code as the captured ones).
- Studio: the simulator was reset (`StopSimulationAsync`), the temporary `VAudit`, `VProbe`, `VHarness`, `VListener`, `VReq` are gone (0 left), the lock was released after the sync check of the first attempt, the second attempt's sync check and the single long audit stretch (about 90 minutes: OVERLONG; nobody was queued).

## Hand-off
- Done: offline checks green (117,097 checks, 15 filtered specs); Rojo sync 0 differ; Studio audits on 4 devices for the menus, board games, arcade games, Results card and Aura Battles; evidence in `docs/reviews/ui-design-wave-verify/`; ledger notes updated, statuses unchanged (`built`).
- Unverified: see above (Gift, Odds click, two-tap Leave, Done and THEIR TURN states, Basket Toss score equality, Daniel's eyes on 401x778, contact sheets).
- Files held: none, released
- Next session needs: V1 (board hidden) fixed first, then V2, V3, V4, V5; a re-run of R-0040 (captures on all four devices with the board visible, touch zones again) and R-0037, R-0039 criterion rows; the audit kit sources are in this report's tool section.
- Outstanding items: "Board games: board hidden behind TableScenery BoardLip (z order)" (V1); "Wheels Odds button lit face off centre by 11 px" (V2); "How to Play More and Back to top glyph icons" (V3); "Results card tap size on the portrait tablet" (V4, F7); "Shop BestValue badge over Buy on the portrait phone" (V5); "Declare IntendedOverlap on drawn key, plaque and icon layers" (V6); "Arcade pads over the engine thumbstick" (V7); "Studio MCP cannot click or fetch local files: Gift, Goals door, Odds, Leave taps unverified" (V8); "Daniel: look at the arcade screens on 401x778 (R-0041)"; "Verify Gift panel, Odds, two-tap Leave, Basket Toss score equality in Studio"
