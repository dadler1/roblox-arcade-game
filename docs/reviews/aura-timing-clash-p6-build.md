# R-0043 P6 build note: the Timing Clash overlay (aura-clash-p6, 2026-11-14)

Pack `docs/cards/aura-timing-clash.md`, spec `docs/cards/aura-timing-clash-spec.md`, approved overlay `docs/ui/aura-timing-clash-overlay.html` and `.md`. `Config.AuraClash.Enabled` stays **false**. Built on Sonnet 5.5. No server code touched. Studio evidence below was taken with the flag patched to true in Studio's own copy of `Config` (never saved), then put back.

## What changed
| File | Change |
|---|---|
| `src/shared/ClashLayout.luau` (new, pure) | Every number of the overlay for any screen size (`metrics`), the needle, band, core, clock bulbs, start lamps, what the big control is per phase (`faceFor`), the lock-lamp rule (`lampsFor`), result plates, Perfect ribbon, verdict, aura strip, decimal rule (`formatAura`), the set-bonus disclosure line (`setBonusLine`), worn gear (`ownedWorn`, `wornSetId`, `setProgress`, `wornWiden`). |
| `src/shared/ClashScript.luau` (new, pure) | What the client plays from each server message: the opening without pedestals, the held shot, the sweep drift from the sweep start, the result (reveal shot, poses, cannon and winner moment), `over`, and the presentation of worn gear on the three fixed beats through `ClashShowcase.effectFor` (empty `ById` seam kept; nothing in the sweep). |
| `src/client/ClashMeter.luau` (new) | The overlay: Leave, Report, Skip, round pill, clock, glass meter with needle, band and pins, two lock lamps, and the one big control (Stop wait, Stop, Locked, two plates, or Rematch and Done), the Perfect and verdict ribbons, the aura strip with the set chip and goal bar, the disclosure line. A model plus `render`; live messages and `showState` (the Studio preview) both set the model. Sends only `MogPick(round)` and `MogRematchVote`. |
| `src/client/MogCutscene.luau` | `msg.mode == "clash"`: builds the overlay instead of the Leave/Report/Skip pills, no pedestals or lanterns, `handleClash` takes `round`, `stopped`, `opponentStopped`, `roundResult`, `over`, `aura`, `skipped`; `showcase` and `clashPhase` actions; `MogCutscene.showcaseLog` and `showcaseHandler` (the seam for P7's world effects). The read-based flow is untouched. |
| `src/client/Mog.luau` | Routes the clash messages and the `aura` message to the cutscene; a clash tournament match uses the cutscene, not the legacy panel; the set-bonus disclosure on both challenge cards and in the Aura Battles menu; with the clash on the menu says "Battle gear" (Round 1 to 3 win, Finisher) and lists the 8 sets with their "n/3". |
| `src/client/DrawnIcons.luau`, `Icons.luau` | Drawn kinds `lock`, `stop`, `diamond`, `disc`, `leave`; entries `stopSign`, `padlock`, `exitDoor`, `reportFlag`, `plateYou`, `plateThem`. No emoji. |
| `src/shared/Config.luau` | `Config.AuraClash.UI` (every overlay number) and `Config.AuraClash.DisclosureShown = true`. |
| Specs | `clashlayout.spec` (226 checks: four devices, 44 px and 16 px, 25 percent, clock, lamps, plates, verdict words, disclosure mount, worn gear), `clashscript.spec` (102 checks). |
| `scripts/studio/clash-overlay-check.luau` | The Studio audit (nine preview states or the live overlay). |

## The set bonus disclosure (gate for P7)
- Text: `ClashLayout.setBonusLine()` = "Worn set bonus +25% aura, never taken." (the percent is read from `Config.AuraClash.SetBonus`).
- Shown before a battle: both challenge cards and the Aura Battles menu (above the Challenge buttons, again next to the set list); in the result: above the verdict ribbon whenever the player wears a complete set or the `aura` message carries a `setBonus`. All of these appear only while `Config.AuraClash.Enabled` is true (the only battle that pays the bonus).
- The gate: `AuraService.setBonusFor` already pays only while `Enabled` is true (P5). New: `Config.AuraClash.DisclosureShown` and a spec (`clashlayout.spec`) that fails if `Enabled` is true while it is false, and scans `Mog.luau` and `ClashMeter.luau` for the line. So the bonus cannot pay unseen. One optional line for P7 or P8 (not mine, `AuraService` is out of scope): make `setBonusFor` also require `Config.AuraClash.DisclosureShown`.

## Deviations from the mockup (decide if any matters)
1. Leave, Report, Skip and Done use the `secondary` role recoloured to `PanelLight` (the mockup's `quiet` role is a flat button in `UI.chunkyButton`); Stop's wait look is the violet face and a padlock without the Peach hazard stripe.
2. The overlay is hidden during the intro close-ups (only Leave, Report and Skip show); the block and the round pill appear at the end of the intro as the `waiting` state.
3. After a missed stop your own lock lamp stays dark (you never locked); the mockup lit it. The opponent's lamp follows the lamp rule in every state.
4. The Perfect ribbon shows for either player's perfect stop (the spec's "Perfect stop (anyone)"), not only yours.
5. While the lamps get ready the camera holds the sweep shot's first moments (the two-shot with the avatars at the edges) and the drift restarts from the sweep start; the sweep drift is therefore the only camera move in a round besides the reveal.
6. Stop icon is a stop-sign octagon drawn in the button's text colour (dark on coral), the winner star is dark on the gold plate (a gold star vanished on the gold face).
7. The Battle gear panel is NOT the mockup's full panel (no Wear button, no crowd card): the existing Aura Battles menu gains the clash labels for the four emote slots and a plain list of the 8 sets with "n/3" and "Worn +25%". See "Not done".

## Not done or not verified
- The Battle gear panel of the mockup (Wear button, the crowd card, the 2-column set grid, the menu and menu-set frames at 750x381).
- The world effects of the presentation table (spotlight, floor ring burst, pet hop and trail, confetti, the Perfect sign over heads, crowd or rim roar): P6 ships the plan (`ClashScript.showcasePlan`), the log (`MogCutscene.showcaseLog`) and the seam (`showcaseHandler`); P7 builds them. The client only knows its own worn gear, so the opponent's entrance has no gear until the server sends it (P7).
- The tutorial "tell" (`clashTell`) is P7.
- Tournament clash matches use the cutscene now; not run in Studio (the tournament flow with the clash on is P7/P8's rehearsal row).
- Camera framing at tablet aspect: at 1375x1032 the two avatars are cut off by the screen edges in the sweep shot (P4's pair fit; a P7 camera item, not the overlay).
- The `perfectWiden` display path runs through `ClashLayout.wornWiden` (wrong slot and unowned items count for nothing; spec) but `PerksLive` is false so it is always 0.

## Results by device and state (Studio, Full camera)
Nine preview states per device (`scripts/studio/clash-overlay-check.luau`, same numbers as the mockup): no overlap between tagged boxes, no tap target under 44 px, no text under 16 px, block centred within 1 px, 8 px (design) above the bottom.

| Device | Block | Share of view height (with margin) | Controls, share of the view area | Stop |
|---|---|---|---|---|
| 750x381 | 380x87 at x 185 | 24.9 percent (limit 25) | about 18 percent (waiting) to 23.6 (match panel with the disclosure line) | 380x44 |
| 401x778 | 377x108 | 14.9 percent | 18.7 percent (waiting), 24.0 (match panel) | 377x56 |
| 1375x1032 | 475x135 (380x108 at scale 1.25) | 14.1 percent | 6.5 to 8.3 percent | 475x70 |
| 1032x1375 | 475x135 | 10.6 percent | 6.5 to 8.3 percent | 475x70 |

Live battles against Pixel Pete (Full camera, phone landscape, then the verifier agent on all four): intro with no pill, then waiting, sweep, locked, plates, next round, match panel with verdict ribbon, aura strip, Rematch and Done, in that order. Needle centre matches the numbers to 1 px. Sweep drift: camera Y 7.62 to 8.71 over 2.2 s (Full); Still shots (Calm): 8.97 to 8.97 (still); My camera (Off): the cutscene never moved the camera. Beats: largest lateness 34 ms, 2 of 13 beats over the 25 ms rehearsal limit (+32, +34; both the held sweep shot at round open, task.delay and clock-estimate jitter; the sweep start itself was +0 to +16). No console errors. Rematch: the NPC accepted at once and a second match started at Round 1, 0-0. Done: cutscene ended in about 2.5 s, Hud back, MogHud gone, camera and controls returned. Evidence and per-image notes: `docs/reviews/aura-timing-clash-p6-ui/README.md` (17 JPGs, a filmstrip trace and sheet).

Findings that are not the overlay (for P7 or the PO):
- At 401x778 both avatars are cut by the screen edges in the sweep and result shots and at 1375x1032 the left one is almost out of frame (the P4 pair fit at those aspects); the match-panel (winner or cannon) shot shows empty floor at 401x778 and 1032x1375.
- The server notice "Aura battle!" (`MogService.luau:590`) is drawn as a toast across the middle of the stage over an avatar's hat for the whole intro; the overlay brief says to remove the toast bar. MogService is not in P6's scope.
- The filmstrip captured at 0.5 s per frame, so the sheet covers the entrance and the first sweep but has a gap before the round result; the round-result move itself is only in the trace.
- The Report button was never on screen (the opponent was an NPC), so Report was measured in preview only.
- Unverified: Calm and Off were checked by camera numbers only, not the full `mog_beats` rehearsal; Rojo reverted the Studio-memory `Enabled` patch between runs, so it was re-applied before each playtest and restored at the end.

## Facts worth knowing
- `UI.chunkyButton` places its icon from screen-pixel `AbsoluteSize` and `TextBounds` against design-pixel offsets, so inside a `UIScale` (the overlay's tablet scale 1.25) the icon landed on the words. `ClashMeter:_placeIcon` places it again from design pixels (deferred, after the button's own handlers). Any other UIScale parent will hit the same.
- Plugin-context `require` in `execute_luau` is a different module state from the game's: flipping `Config.AuraClash.Enabled` or a camera mode that way does nothing. For a Studio check patch the `Config` script Source in the Edit datamodel (and put it back).
- The meter is drawn from `ClashRules.position(serverNow - sweepAt)`, the same function the server scores; a tap sends only the round number. The pin of your own stop is drawn where your needle was; the server's positions in `roundResult` replace it.

## Follow-up after the UI and code reviews (same ticket, one more commit)
| Review finding | Fix |
|---|---|
| Blockers: avatars cropped or missing at 1375x1032, 401x778 and 1032x1375; the match-panel shot looked at empty floor | The pair fit takes the screen's own aspect (`Context.aspect`, from the camera's viewport in `CameraDirector.contextFrom`), a clash passes a wider margin (`Config.AuraClash.UI.PairMargin` 4.0 studs, a back item or a pet) and a longer pull-back (`MaxPairDistance` 60; the cutscene's 40 cannot fit an upright phone); new portrait variant `goodGamePortrait` (the other client's end shot had none); upright sweep and goodGame at fov 70. The contexts are cached per aspect. The read-based flow keeps its margin 1.5 and cap 40. |
| Major: back item clipped at 750x381 | Same margin; the new spec `mogshotsaspect.spec` projects both avatars (outer 4.0, inner 1.8 studs, floor to hat) on 750x381, 401x778, 1375x1032, 1032x1375 and 16:9 in the ring, through the sweep, reveal, wash and end shots: whole avatar inside the frame, and (sweep) clear of Leave, Report, the pill and the block with 20 design px of give (the block's end lamp). |
| Major: bare plate numbers | Every plate reads "N off" (16 px unit beside the number); lower wins |
| Minor: stale "Round 2" pill | The pill reads "Final" after the match, chevrons off |
| Minor: Stop icon reads as a dot | Octagon with a thicker coral bar (the bar takes the button's own colour) |
| Minor: disclosure line | On a dark gold-ringed chip, 14 px above the tilted ribbon; 16 px text |
| Code Minors | Spec pins the exact disclosure words and the Final and "off" copy; the round-result `task.delay` is stored and cancelled in `destroy` and `resetMatch` |
| Out of scope (PO logs) | The "Aura battle!" toast (MogService) |

Camera passes in Studio (three, each on all four devices, projecting every part and the pet): after the last one the sweeps and round results have both avatars with hat and back item fully in frame on 750x381, 401x778, 1375x1032 and 1032x1375 (401x778 needed an upright margin of 6.5 studs, camera 44 studs out, avatars about 14 percent of the view height), and every match panel shows both avatars with nothing visible behind the ribbon, strip, Rematch or Done. Because the winner close-up sat behind the ribbon, a clash now shows everyone the end two-shot (`ClashScript.twoShotEnding`; the winner loses the orbit, the cannon shot is unchanged). The landscape margin stays 4.0: 4.2 or more pushes the avatars into the block's lane at 750x381.
Still open: the pet hops out of frame by 0.05 to 0.13 of the width at some moment on 750x381 and 1375x1032 (it is a hop, a sample per state); on 750x381 the opponent's feet ring touches the top of the Kept strip in the match panel; the pair sits a little left of centre in portrait; the filmstrips and beat lateness were recorded with the first camera and not repeated; the winner's end two-shot was seen live on one device only.

Unverified here: the pet and back item extents are judged by eye and by the projected part boxes the verifier took in Studio (see the README in `docs/reviews/aura-timing-clash-p6-ui/`); the set bonus chip live (the test avatar wears no full set).
