# Visual release gate (R-0055)

Before a publish, run the visual release gate and open the page. The gate looks at the whole game, not at one card. Pack: `docs/cards/visual-release-gate.md`. Build notes: `docs/reviews/visual-release-gate-build.md`.

A release folder is `docs/releases/<label>/` (label: the date, for example `2026-11-24-baseline`). Git keeps the small files (`diff.json`, `audit/`, `rects/`, `verdicts/`). Git ignores the pictures (`shots/`, `diff/`, `judge/` and `review.html`): they are about 4 MB a set and the commands below make them again.

| Part | File or folder | Made by |
| --- | --- | --- |
| The 24 golden shots | `shots/<id>.jpg` | the Studio capture (below), filed by `scripts/visual-gate.py collect` |
| Measured rects of each screen | `rects/<id>.rects.json` | `scripts/studio/gate-measure.luau` |
| The pixel diff | `diff.json`, `diff/<id>.png` | `scripts/visual-diff.py diff` |
| The measured audit (M lines) | `audit/audit.json`, `audit/audit.md` | `scripts/mockjudge/studio-audit.mjs audit` |
| The judge verdicts ([J] lines) | `verdicts/<id>.json` | `studio-audit.mjs plan`, the `mockjudge` agents, `studio-audit.mjs verdicts` |
| The page for Daniel | `review.html` | `scripts/visual-gate.py review` |

The shot list is `tests/golden-shots.json` (ids, codes, groups, device, setup steps, anchor kind). Never rename an id: a rename looks like one removed and one new shot.

## Shot codes (R-0057)

Each shot has a short code and a group. Use the code to name a picture in a review or a chat. The review page shows the code large above each picture, with the group and the device. The viewer title starts with the same code. The page orders the shots by group, then by code number.

| Group | Codes in order |
| --- | --- |
| HUD (H) | H1 hud-land, H2 hud-port, H3 hud-tab |
| Panels (P) | P1 results-land, P2 results-tab, P3 wheel-menu-land, P4 wheel-reveal-land, P5 wheel-reveal-tab, P6 shop-land, P7 shop-port, P8 shop-tab, P9 goals-land |
| Games (G) | G1 board-land, G2 arcade-land, G3 arcade-port, G4 clash-land |
| Venue (V) | V1 lobby, V2 arcade, V3 raceway, V4 prizehall, V5 boardcafe, V6 foodcourt, V7 partyroom, V8 videoalley (ids `venue-<name>`) |

A new shot gets the next free number in its group. Never use a code again. The code `G1` is a shot code, not the card name "Gate G1". `lune run tests/run visualgate` fails on a missing or double code.

## The steps

1. Take the Studio lock: `python scripts/studio/studio-lock.py acquire visual-gate --wait 900 "visual gate capture"`. One stretch is at most 5 minutes.
   Then run `scripts/studio/gate-render.luau` in the Edit datamodel with `MODE = "fix"`. It holds the render quality at one level. Run it with `MODE = "restore"` before you release the lock.
2. Bring Studio to git HEAD: `python scripts/studio/sync-to-head.py`.
3. Capture the shots (the section "Capture a set" below). File each picture: `python scripts/visual-gate.py collect <label> <id> <picture> --rects <rects json>`.
4. Release the lock: `python scripts/studio/studio-lock.py release visual-gate`.
5. Diff against the baseline: `python scripts/visual-diff.py diff docs/releases/<baseline>/shots docs/releases/<label>/shots --out docs/releases/<label>`
6. Measure: `node scripts/mockjudge/studio-audit.mjs audit --shots docs/releases/<label>/shots --rects docs/releases/<label>/rects --out docs/releases/<label>/audit`
7. Brief the judges for the changed shots: `node scripts/mockjudge/studio-audit.mjs plan --audit docs/releases/<label>/audit --diff docs/releases/<label>/diff.json --judge docs/releases/<label>/judge`. Hand each task in `judge/tasks.json` to a `mockjudge` agent (waves of at most 8).
8. Write the verdicts: `node scripts/mockjudge/studio-audit.mjs verdicts --audit docs/releases/<label>/audit --judge docs/releases/<label>/judge --out docs/releases/<label>/verdicts`
9. Write the page: `python scripts/visual-gate.py review <label>`. The page links the pictures as files next to it (relative paths) and stays under 200 KB (23 KB for 23 shots). Publish it with its `shots/` and `diff/` folders, and the baseline `shots/` folder when a diff exists. `--inline` embeds the pictures in one big file instead. The PO publishes the page as a private Artifact and sends Daniel the link.

The first set is the baseline: skip steps 5, 7 and 8 and run `review` on it (the page says that no baseline was compared).

## Capture a set

Studio shows one device at a time, so group the shots by device (`land`, `port`, `tab`, then `desk` for the venue views). For each group:

1. In the Edit datamodel, set the device with the device simulator (`docs/studio-gotchas.md`, "Device simulator"). Do this before play. Then start play.
   Make sure that the Studio window draws the 3D view: a minimized window gives a white picture. Run `dev resetProfile`, then `dev gate on`, then `gate on` at the start of each playtest.
2. For each shot of the group, read its `setup` in `tests/golden-shots.json`. A `dev` step is `game.ServerStorage.DevCommands:Invoke(...)` in the Server datamodel. A `gate` step runs `scripts/studio/gate-mode.luau` in the Client datamodel: its value is `MODE`. A `click` step presses the named button. A `wait` step waits that many seconds.
3. Take the picture with `screen_capture`. The result names the JPG file on disk.
4. For a screen shot, run `scripts/studio/gate-measure.luau` in the Client datamodel with `SHOT` set to the id. Save the answer with the Write tool as the rects file.
5. Pin the camera before each picture: run `scripts/studio/gate-shots.luau` in the Client datamodel with `ZONE`, `BASE`, `EYE` and `LOOK`. A venue view uses its own values. A screen shot uses the values of V1. The camera stays pinned until the next run. Run it with `MODE = "restore"` before G4 and when the group ends.
6. Run the `teardown` steps of the shot.
7. File the picture: `python scripts/visual-gate.py collect <label> <id> <jpg> --rects <rects json>`.

Never save or publish the place. Never change the venue. A `Needs Human` shot is a shot that cannot be driven by script: mark it missing in the report and do not invent it.

## Shot states (R-0058)

Each shot must show a state that a player sees often. These Studio-only steps make the states.

| Shots | State | Made by |
| --- | --- | --- |
| P1, P2 | A won board match with a payout above 0. The command grants no tickets. | `dev results win` |
| P3 | The wheel menu with 4 wheels (the season wheel shows while it is shut) | `dev menu wheels` |
| P9 | 3 goals | `dev quest reset`, then `dev quest unlock Snake` |
| G2, G3 | Snake in play with 1 fruit eaten. A real match with a chosen seed. | `gate armsnake`, then `dev snakepose Snake_1` |
| G4 | An aura battle against a regular while the meter sweeps | `gate armclash`, then `dev aurapose PixelPete` |

1. Run `gate thaw` after a frozen shot. The step `teardown` has it.
2. Do not run `gate-mode.luau` with `MODE = "on"` during an aura battle. It turns the aura particles off.
3. Wait 20 s after G4. The battle must end before the next shot.
4. Run `dev gate pose` after the wait, because G4 shows the player again. The step `teardown` has it.

## Venue cameras (R-0058)

Each camera has a fixed anchor in `tests/golden-shots.json`, so a new prop does not move it. The values come from the layout data. Nobody checked them in Studio yet. A ray test on the venue backup `venue-2026-11-29-150835.json` set the V2, V3 and V7 eyes. The questions are the numbers in `docs/design-review-lens.md`.

| View | Eye (x, y, z) | Hero | Prop that shows what to do | Lens question |
| --- | --- | --- | --- | --- |
| V1 lobby | 100, 9, 188 | The compass inlay and the tunnel mouth | The lit tunnel mouth shows where to walk in | 2 (one hero), 12 (says what it does) |
| V2 arcade | 100, 12, -16 | The aura arena stage and its screen | The stage and its two marks show where a battle happens | 2 (one hero), 13 (every object has a reason) |
| V3 raceway | 153, 7, 82 | The Racers rigs | The rigs face the camera with their seats and wheels | 2 (one hero), 13 (every object has a reason) |
| V4 prizehall | -4, 11.2, 112 | The prize wheel with its prizes | The wheel on its dais and the prize counter show where to spend tickets | 2 (one hero), 12 (says what it does) |
| V5 boardcafe | -134, 11, 108 | The rugs of 3 game tables under their lamps | The boards and pieces on each table show the games | 1 (the subject), 12 (says what it does) |
| V6 foodcourt | -78, 9, 94 | The curved snack counter with the soft-serve machine | The counter stools show where to sit for a snack | 2 (one hero), 13 (every object has a reason) |
| V7 partyroom | 192, 8, -148 | The Brick Buddies arc under the balloon arch | The Orange floor rings show where to sit | 2 (one hero), 12 (says what it does) |
| V8 videoalley | 199, 8, -34 | The Run and Escape arc under violet light | The Lime chevrons and rings lead to the cabinets | 2 (one hero), 12 (says what it does) |

## What each part can and cannot see

- **The diff sees a moved button. The judge does not.** A 12 px move of one button changed 948 pixels, and only `visual-diff.py` flagged it. The measured lines did not flag it and 3 judges passed the shop on every line. Do not trust a clean judge verdict as proof that no layout changed. Read the diff first.
- **The measured lines (M) see only what the rects hold.** M6 (contrast) is UNKNOWN and M8 is N/A on a capture. Rects of the 3D venue views do not exist, so those shots have no M result.
- **Gate mode holds the idle motions and the arena clock still (R-0058, `src/shared/GateClock.luau`).**
- **Gate mode makes two captures of one build equal (R-0055).** Before the first shot, run `game.ServerStorage.DevCommands:Invoke("gate", "on")` in the Server datamodel. It puts the player at one fixed place, still and hidden, and freezes and hides the other rigs. Then run `scripts/studio/gate-mode.luau` in the Client datamodel: it hides toasts, the wheel showcase prizes, the walkers and the particles. It also keeps the first hint, the tournament chip and the aura name plates hidden. The run `2026-11-24-gateA` against `2026-11-24-gateB` gave 0 changed of 23 shots (see the build report for the masks and the missing `goals-land`). Open a menu from a clean state: a Results card stays on screen until the wheel reveal opens, so take the wheel reveal before the shop and the wheel menu, and wait 6 s for the reveal. For a venue view, move the player to the zone first (the world streams in around the player), then set the camera, then take the picture.
- **Captured size.** Screen shots are the Studio pane (627x288 for the phone, 1146x860 for the tablet), not the device size. The rects file carries the scale. The venue views were taken at tablet size.
