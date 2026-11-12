# Overlay mockup audit: aura Timing Clash (R-0043, criteria 3, 3b, 3c)

Designer pass by the UI designer. Page: `docs/ui/aura-timing-clash-overlay.html`; brief: `docs/ui/aura-timing-clash-overlay.md`. Judges not run (the PO does).

## Audit
`node scripts/mockjudge/run.mjs docs/ui/aura-timing-clash-overlay.html`: exit 0, 26 frames, 0 FAIL, 0 UNKNOWN, 26 PASS, 0 WARN, 4 exemptions. Three runs (rounds 1 and 2 were already clean; round 3 after the polish below). Out folder: `scripts/mockjudge/out/aura-timing-clash-overlay/`.

M6 reports ok on every frame, but text sits on translucent plates over the capture (pill, aura strip) and the audit does not read the capture. I checked by eye: the words are on an 86 percent dark plate or on an opaque candy face (Stop, plates, buttons); nothing sits on the bare capture.

## Frames (26)
750x381: waiting, ready, sweep, locked, round, missed, perfect, match-win, match-keep, menu, menu-set (11; the two gear panel frames are copied from the old mockup unchanged, over its drawn menu backdrop, which is not a battle view). 401x778: the same 9 battle states. Tablets: ready, sweep, match-win at 1375x838 (`-T`) and 1032x843 (`-TP`), the capture's own (cropped) size; the overlay sits at the bottom of the crop, so on a real tablet it is 194 px (landscape) or 532 px (portrait) lower.

Backdrops: waiting/ready/sweep/locked use `750x381-sweep`; round/missed/perfect `750x381-reveal`; match-win and match-keep `750x381-winner` (Pixel Pete won in that capture, so it fits match-keep exactly). 401x778 and both tablets use their `-sweep` capture for every state (no result capture exists for them; the tablet `-end` and `-pick` shots carry old pedestals that would clash with the bottom block, `1375x1032-reveal` has no avatars in view).

## Overlay share of the view (measured on the rendered frames by the page's own check, avatar boxes by eye plus or minus 8 px)
| Device | Bottom block, share of view height | Union of all overlay controls, share of view area |
| --- | --- | --- |
| 750x381 | block 87 px = 22.8 percent; 24.9 percent with the 8 px margin | 17.5 percent (7 states) to 18.9 percent (perfect, with the ribbon) |
| 401x778 | 14.9 percent | 18.3 to 19.6 percent |
| 1375x838 (T) | 17.3 percent | 7.8 to 8.1 percent |
| 1032x843 (TP) | 17.2 percent | 10.3 to 10.8 percent |

No overlay box intersects an avatar box in any of the 24 capture frames (the page's check fails the frame otherwise; it reports none). The tightest: at 750x381 the block ends at x 565 and Pixel Pete's box starts at 570 in the winner capture, so the camera rule "avatars stay outside the central 380 px strip" is in the brief.

## Marks used (Exemptions in `audit.md`)
- `data-layer` on `img.bg` (24 frames): the real Studio capture is the backdrop, not UI. Needed so the audit treats it as a layer.
- `data-skip` on `div.topbar` (26 frames): the stand-in for the Roblox top bar (the capture draws the real one, so it is empty and transparent). No UI text under it.
- `data-layer` on `svg` and `span.ab` (menu and menu-set only): the old mockup's menu backdrop and set-complete tick, carried over unchanged.
No `data-skip` over text, no `data-min-share`, no `data-scroll`.

## What changed from the rejected console mockup
Console, bezel, drawn avatars, world SVG and the 130 px bottom plate removed. The meter is a slim translucent glass track (22 px) with a 20-bulb clock over it and lamps at its ends; Stop is the only big thing. Result frames keep the meter and swap Stop for two plates, so the meter and Stop never move. Match result is one ribbon plus one aura strip plus two buttons in the same footprint. Defects of the first judged round avoided: no empty placeholder bars (the track always shows band, ticks and needle or pins), plates carry the button bevel and a brighter gold winner face, the wait-state Stop is a violet face with a Peach hazard stripe and a padlock (not grey). One rule fix against the old mockup: in the sweep the opponent's lamp is unlit (it lit before your lock there, against the lamp rule).

## Old in-game HUD in the captures that clashes or sits near the overlay
- match-win-L and match-keep-L (winner capture): the old toast "Pixel Pete wins the aura battle" (x 237 to 512, y 52 to 95) is mostly under the round pill; a sliver of its edge and text fragments show above and beside the pill. The old Skip pill (x 541 to 636) overlaps Report by about 10 px. Both go in the real build (Skip stays only as the intro/end-count button).
- All L frames and the portrait and tablet frames: the old Leave pill (top right) sits under my Report button (a 3 px sliver at 750x381; on the tablet the old Skip pill peeks out beside Report). The old pip rows over the heads and, in the reveal and portrait captures, the call-out bubbles "No move" and "Disrespect!" are old rock-paper-scissors elements; they do not overlap the overlay.
- T-sweep and L-sweep: old toast "Aura battle!" does not overlap anything. No old pedestal or pick label is under the bottom block in any frame (those captures were not used).

## What I could not do
- The camera drift and the pans cannot be shown in a still; the Play sweep chip animates only the meter and the clock. Calm and Off modes not drawn.
- Tablet frames are the cropped captures, not the full 1375x1032 and 1032x1375 screens.
- Portrait phone and both tablets have no result-beat capture, so their match frames sit on the sweep shot (where the player's body is cut by the screen edge in 401x778).
- Avatar boxes for the winner, reveal, portrait and tablet shots are my own by-eye measures (the README gives boxes for sweep, entrance and pick at 750x381 only).
- Judges not run; no Studio.

## Question for Daniel
Keep the Skip pill on the match result frames (it is in the capture, the old brief had it only while an intro or end count runs), or drop it from the real battle?

## Judge v2, round 1 (PO, 3-judgment mode, 5 frames at 750x381: sweep, perfect, match-win, locked, missed)

Anchors: `top-game-2.webp` for all lines, the built wheel reveal for H4, H5, H11. 45 lines judged: 3 confirmed defects, mean line median 7.2, 18 lines under 8 (a gap to the anchor, not defects). The three defects: match-win H10 (the half-hidden OLD in-game toast from the capture behind the round pill: not the mockup's work, the real build drops that toast), match-win H9 (progress bar and Rematch/Done tightly stacked at the bottom), missed H7 (Missed and 7 plates compete with the meter). Not judged: waiting, ready, round, match-keep (same overlay), the portrait and tablet frames and the menu frames (menu frames judged in the old mockup's rounds). The audit itself is clean on all 26 frames.


## locked-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 6 | 6 | 6 | 0/3 | pass |  |
| H5 | 6 | 7 | 6 | 0/3 | pass |  |
| H6 | 8 | 8 | 8 | 0/3 | pass |  |
| H7 | 8 | 8 | 8 | 0/3 | pass |  |
| H9 | 8 | 8 | 8 | 0/3 | pass |  |
| H10 | 8 | 8 | 8 | 0/3 | pass |  |
| H11 | 6 | 6 | 6 | 0/3 | pass |  |
| H12 | 8 | 8 | 6 | 1/3 | pass (order-sensitive) | judge 2/anchor-first: 186,297,380,28: meter with tiny ticks and padlocks is unexplained to a child without reading |

## match-win-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 7 | 8 | 1/3 | pass | judge 1/frame-first: 543,68,195,46: Skip and Report buttons differ in size and Report overlaps Skip |
| H4 | 6 | 7 | 6 | 1/3 | pass | judge 2/anchor-first: 626,66,112,44: Report outline and radius differ from the Skip pill beside it, overlapping at the e |
| H5 | 8 | 8 | 8 | 0/3 | pass |  |
| H6 | 8 | 8 | 8 | 0/3 | pass |  |
| H7 | 8 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H9 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 185,285,380,88: progress bar and Rematch/Done buttons stacked tightly at the bottom, crowded. |
| H10 | 6 | 6 | 8 | 2/3 | DEFECT (order-sensitive) | judge 1/frame-first: 237,52,270,20: half-hidden old toast text behind the round pill looks unfinished |
| H11 | 8 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H12 | 8 | 8 | 8 | 0/3 | pass |  |

## missed-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 6 | 6 | 6 | 0/3 | pass |  |
| H5 | 8 | 6 | 8 | 0/3 | pass (order-sensitive) |  |
| H6 | 8 | 8 | 7 | 1/3 | pass | judge 2/anchor-first: 186,330,380,46: Missed and 7 plates read as buttons but are status; no obvious Stop action visible |
| H7 | 6 | 6 | 7 | 2/3 | DEFECT | judge 3/anchor-first: 186,328,380,46: Missed and 7 plates plus meter compete; no single hero, avatars small |
| H9 | 8 | 8 | 8 | 0/3 | pass |  |
| H10 | 8 | 8 | 8 | 0/3 | pass |  |
| H11 | 6 | 6 | 6 | 0/3 | pass |  |
| H12 | 6 | 6 | 6 | 1/3 | pass | judge 1/frame-first: 185,328,380,38: no obvious Stop button; child cannot tell what to tap |

## perfect-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 6 | 6 | 6 | 0/3 | pass |  |
| H5 | 6 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H6 | 8 | 8 | 8 | 0/3 | pass |  |
| H7 | 6 | 6 | 7 | 1/3 | pass | judge 3/anchor-first: 185,328,380,44: score plates and Perfect banner compete; Stop main action not obvious |
| H9 | 8 | 8 | 8 | 0/3 | pass |  |
| H10 | 8 | 8 | 8 | 0/3 | pass |  |
| H11 | 6 | 6 | 6 | 0/3 | pass |  |
| H12 | 6 | 6 | 7 | 1/3 | pass | judge 1/frame-first: 185,296,380,56: no visible Stop button; child cannot tell what to tap, meter and score chips look a |

## sweep-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 6 | 6 | 6 | 0/3 | pass |  |
| H5 | 6 | 7 | 6 | 0/3 | pass |  |
| H6 | 8 | 8 | 8 | 0/3 | pass |  |
| H7 | 8 | 8 | 8 | 0/3 | pass |  |
| H9 | 8 | 8 | 8 | 0/3 | pass |  |
| H10 | 8 | 8 | 8 | 0/3 | pass |  |
| H11 | 6 | 6 | 6 | 0/3 | pass |  |
| H12 | 8 | 8 | 8 | 0/3 | pass |  |
