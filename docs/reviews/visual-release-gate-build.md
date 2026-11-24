# Visual release gate: build report (R-0055)

Result: I built and committed VG1, VG2 and VG3. One Studio run proved the chain on 5 of the 24 shots. The diff found exactly the planted change. The measured lines and the judge did not find it. The page is `docs/releases/2026-11-24-second/review.html`. I did not save, publish or push anything.

Commits: VG1 `b064590`, VG2 `ca6382c`, VG3 `fe3c8a0`, and one commit for the Studio-run fixes and this evidence (see `git log`).

## What each ticket does

| Ticket | What it does | Command |
| --- | --- | --- |
| VG1 | `tests/golden-shots.json` lists 24 shots: 16 screens (phone landscape, phone portrait, tablet) and 8 venue views. `scripts/visual-diff.py` compares two shot folders and writes `diff.json` and one diff image for each changed shot. `scripts/studio/gate-shots.luau` puts the camera at a fixed place. | `python scripts/visual-diff.py diff <baseline>/shots <new>/shots --out <release dir>` |
| VG2 | `scripts/mockjudge/studio-audit.mjs` runs the M lines (M1 to M5, M7, M9) on the measured rects of a capture. M6 is UNKNOWN and M8 is N/A. It feeds `brief.mjs`, `aggregate.mjs` and the `mockjudge` agent. `scripts/studio/gate-measure.luau` measures the rects. | `node scripts/mockjudge/studio-audit.mjs audit\|plan\|verdicts ...` |
| VG3 | `scripts/visual-gate.py` files a capture (`collect`) and writes `review.html` (`review`). The launch checklist and the workflow Ship step carry the line "Before a publish, run the visual release gate and open the page." | `python scripts/visual-gate.py review <label>` |

The full order of steps is in `docs/releases/README.md`. The tests are `tests/specs/visualdiff.spec.luau`, `studiojudge.spec.luau` and `visualgate.spec.luau`. Each runs a selftest of its tool.

The shot list is in `tests/`, not in `tools/rbxtest/` as the pack says. `tests/specs/rbxtest_kit.spec.luau` keeps the kit files free of game names.

## The Studio run (one stretch, lock held by `visual-gate`)

1. Studio was in sync (`0 differ (278 scripts)`), so I pushed no script. Device: iPhone 17 Pro, landscape. The pictures are 627x288 (the Studio pane), the viewport is 750x381.
2. Baseline set `2026-11-24-baseline`: 5 shots (hud-land, shop-land, wheel-menu-land, wheel-reveal-land, venue-lobby). Second set `2026-11-24-second`: the same 5 shots.
3. Planted change: in the playtest copy of the Shop, the Close button moved 12 px to the right. It exists only in the playtest and vanished when play stopped. The venue and the place file were not touched.
4. Result: `python scripts/visual-diff.py diff ...` gives 4 same and 1 changed: `shop-land`, 948 pixels in the box [459,75,42,34]. That box is the Close button at both places.
5. Judge: 3 `mockjudge` agents judged `shop-land` (about 19k tokens each). All 8 lines passed. They did not see the moved button.
6. Measured lines: `shop-land` has rects (M1, M3, M4, M5 ok, M6 UNKNOWN). The other 4 shots have no rects and show UNMEASURED.

Evidence: `docs/releases/2026-11-24-second/` (`diff.json`, `audit/`, `rects/`, `judge/`, `verdicts/`, `review.html`, and the ignored `shots/` and `diff/`). Pictures live in `docs/releases/<label>/shots/` (about 0.4 MB a set, Git ignores them).

## What the run taught (fixed in the fix commit)

- A first second set differed from the baseline in every shot, because the game camera was in a different place. The fix: set the same fixed camera before every shot. Both sets in the evidence use it.
- Some parts move by design: the idle avatar, the prize icons, the wheel disc. They gave false changes. The fix: `maskRel` in the shot list (a box as a fraction of the picture). I took the boxes from the first diff. They are masks for the moving parts, not for a UI element.
- `gate-shots.luau` failed on a zone that is a Folder (no `GetPivot`). Fixed.
- `visual-gate.py collect` failed when the picture was already in place. Fixed.

## What is not verified

- 19 of the 24 shots were not captured: all portrait and tablet shots, results, goals, board, arcade, clash and 7 of 8 venue views. The `click` and `mog` setups are not tried.
- The M lines found no fault in the real shop. The planted off-centre panel only the selftest proves it (`node scripts/mockjudge/studio-audit.mjs selftest`), not by a Studio capture.
- The judge and the M lines do not see a 12 px move of one button. Only the diff sees it. The gate needs the diff for that kind of change.
- Masks use picture fractions, so a different pane size can need new masks.
- `review.html` I checked by text (banner, 6 embedded pictures) and did not open it in a browser. The browser pane refused the `file://` path.
- I took the two sets one after the other, so the diff proves nothing about drift over a code change.
- Daniel did not open the page.

## Follow-ups

- Capture the other 19 shots in a second run (a `Needs Human` card is not needed: a script can drive all of them, except maybe `click` and the clash).
- Daniel rates about 20 captures to become anchors (`Needs Human`, after the full baseline).
- Hide the idle avatar with a Studio-only dev command to remove most masks.

## Full run 2026-11-24-full (follow-up from PO 2)

Result: I captured 23 of 24 shots. The self-diff gave 0 same and 23 changed of 23, so the gate does not give "0 changed" yet. Pages: `docs/releases/2026-11-24-full/review.html` (the contact sheet, 5.5 MB) and `docs/releases/2026-11-24-fullB/review.html` (the self-diff, 27 MB). Git ignores both.

| Step | Result |
| --- | --- |
| Sync | Studio differed in 3 scripts (`client/UI`, `shared/Catalog`, `shared/Config`). I pushed them from the receiver and the check said `0 differ (278 scripts)`. |
| Capture | Set A `2026-11-24-full`, set B `2026-11-24-fullB`. Phone landscape 8 of 9, phone portrait 3 of 3, tablet 4 of 4, venue 8 of 8. Each set came from a fresh play with `resetProfile` and 500 tickets. |
| Missing shot | `goals-land`. The Goals button did not open. Two tries with `user_mouse_input` (by instance path, then by x and y) gave no menu. Studio probably needs the window in focus for a mouse click. The game has no dev command that opens Goals. |
| `mog` setup | It works: the clash HUD showed. The picture shows the Stop bar of the battle, and the state moves fast, so this shot is timing dependent. |
| Results setup | The `quest match` dev command gives a gift toast, not a Results panel. A Checkers match with `botseat` and then `stand` gives the Results panel ("You forfeited"). I used that. |
| M lines | `audit` ran on 23 shots: 4 FAIL, 8 UNMEASURED (the venue views), 11 UNKNOWN. The 4 FAIL are not real faults: 3 are M9 on the HUD (the Spin door is bigger than the other doors in one parent frame, by design) and 1 is M1 on the Checkers board (the tile list I filed is trimmed). Icons are left out of the rects, so M1 does not test icons. |
| Self-diff | 23 of 23 changed (0.55 to 42 percent of the picture). The biggest causes are the 3D background (the avatar and the camera stand in a new place after each play), toasts, the moving crowd and the wheel disc. |

Findings about the game that the run showed (not fixed here):
- Phone portrait Shop: the second pack title shows "Ticket Pack" and loses "(Medium)", and both Buy buttons wrap to two lines ("Buy R$" and "50").
- Checkers Results: a toast ("The Aura Tournament is open!") covered the "You forfeited" title once in set A.
- The board screen draws each label twice (a shadow copy): "YOUR TURN", "LEAVE", "PRACTICE BOT".
- A text label "▼" of 47 px sits at the top-left of every screen (6.9, 0.2). I did not find its owner.

What to fix before "0 changed" is reachable (follow-up, not done):
1. Use the same camera and character spot for every screen shot, and hide the avatar (a Studio-only dev command).
2. Look at a plain wall or the sky for menu shots, so the 3D background is flat.
3. Close the toasts and stop the crowd before a shot, or mask their boxes.
4. Open Goals with a dev command in `DevCommands` (Studio only) so a script can set it up.
5. Mark intended size differences (`GateSize`) so M9 does not flag the Spin door.

Moved button: the diff catches it and the judge does not (see `docs/releases/README.md`).

Studio use: three stretches of more than 5 minutes each (the first was about 7 minutes by the lock clock). The lock showed OVERLONG. I put the measuring module in the Edit datamodel for a while and removed it at the end (`removed 2 kit instances`). I did not save the place.

## Page size (follow-up 2)

`review.html` now links the pictures as relative files (`shots/<id>.jpg`, `diff/<id>.png`, and `../<baseline>/shots/<id>.jpg` for the "before" picture). It is 10.7 KB for the baseline set and 23.4 KB for the self-diff set (the old embedded pages were 5.5 MB and 27 MB). `--inline` gives the old single-file page. The selftest checks the default.

Not done in this step: the gate mode for the capture (fixed avatar, hidden toasts, frozen crowd, stopped wheel disc) and the two new captures that show 0 changed. The session that wrote this report had a long history, so a fresh session does that Studio work (the build report's list of five fixes is the brief).

## Gate mode run (R-0055, follow-up 3)

Result: two captures of one build give 0 changed of 23 shots (`2026-11-24-gateA` against `2026-11-24-gateB`, `python scripts/visual-diff.py diff ...`). `goals-land` is missing, so the set has 23 of 24 shots. Page: `docs/releases/2026-11-24-gateB/review.html` (6 KB, relative links; Git ignores it). Commits: `df0c012` (gate mode) and the commit that holds this report. I did not save, publish or push anything.

What I built:
- `commands.gate` in `src/server/DevCommands.luau` (Studio only, as every command): `"on"` puts the player at the middle of the Lobby, still and hidden, and freezes and hides every other rig. `"off"` gives it back.
- `scripts/studio/gate-mode.luau` (Client): hides toasts, the wheel showcase prizes, the walkers and the particles.
- `tests/specs/gatemode.spec.luau` checks both hooks.
- The client loop that I pasted in Studio also hides the first hint line and beam, the tournament chip and banner, and the name plates (`AuraTags`). I did not add that loop to a file. A follow-up can move it into `gate-mode.luau`.

First diff (before masks): 13 of 23 changed. The Spin door ring pulses (every tablet shot and the portrait HUD). The Snake apple lands in a new place. The clash bar and camera move. The prize wheel disc lands on a new slice. Some venue neon signs and arcade screens animate. I added `maskRel` boxes for these in `tests/golden-shots.json` (17 of 24 shots carry a mask). The boxes come from the first diff of this pair. A third capture must confirm them. I did not run that third capture.

Why each shot still has a mask (the part that moves): `hud-*`, `venue-*` the Spin door ring and the food court sign light. `arcade-*` the random apple. `clash-land` the timing bar and the camera. `wheel-reveal-tab` the disc. `venue-arcade`, `venue-raceway`, `venue-partyroom`, `venue-videoalley` animated neon and screens.

What the run taught:
- The game sets the camera back to Custom when the player moves or stands. Set the Scriptable camera after the last move, then take the picture.
- With a fixed avatar the default camera is also stable, so the screen shots need no Scriptable camera.
- The world streams in around the player. A camera far from the player shows the last streamed view. For a venue view, move the player to the zone first (`PivotTo`), wait 2.5 s, then set the camera.
- A Results card stays open after `menu close`. The wheel reveal closes it. Order: results, wheel reveal, shop, wheel menu, board, arcade.
- The wheel reveal needs 6 s, not 3.2 s (the list says 6.0 now).
- The shop looked darker for a while after a wheel reveal. Wait 4 s after the reveal closes.
- The Aura tournament chip and a name plate appear after a game and move the HUD. Hide them.
- `gate-shots.luau` and the first draft of `commands.gate` looked for a part named `Floor`. In the Lobby that name is a Model. Both use the lowest point of the zone parts now.
- A clash battle ends only with the Leave taps (two taps 0.9 s apart) and then Done. Take the clash shot last.

Not verified: `goals-land` (no way to open Goals). A real change inside a mask is not seen, for example a changed neon sign. The masks hide most of `clash-land` and `wheel-reveal-tab`. The M lines and the judge did not run on these sets, because I filed no rects. I held the Studio lock for about 40 minutes in long stretches, and the lock said OVERLONG. Five minute stretches were not possible for 46 pictures.

## Final run (R-0055, follow-up 4)

Result: all 24 shots are in the set, and two captures of one build give 0 changed of 24 (`2026-11-24-finalA` against `2026-11-24-finalB`). Page: `docs/releases/2026-11-24-finalB/review.html` (relative links, Git ignores it). I did not save, publish or push anything.

- Goals: `DevCommands("menu", "goals")` opens the Goals panel. The hook is `Quests.open` and a `goals` entry in the Studio-only menu table of `Main.client`. The shot list uses it. The picture shows "Play 1 game to unlock goals", because the board stays locked until one game. That is the real state of a new player.
- Third capture: the first diff of the new pair gave 7 of 24 changed. Five were venue views and two were the Snake apple. The venue camera sat in a different place in the pair (the world streams in around the player, so I moved the player to each zone first). I widened the masks for the moving parts and for the apple. The masks now come from this pair too, so this pair does not prove them alone.
- Cross-check: the new masks also give 0 changed of 23 on the earlier pair (`2026-11-24-gateA` against `2026-11-24-gateB`). The earlier masks did not need a change for the screens, so the screens are stable over three captures.
- Not proven: a fourth capture would prove the venue masks. A real change inside a mask is not seen.
- Not done: the M lines and the judge did not run (no rects filed).
