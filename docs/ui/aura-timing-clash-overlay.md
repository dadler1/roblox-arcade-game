## UI brief: Timing Clash battle overlay (R-0043, criteria 3, 3b, 3c)
Replaces the battle screen of `docs/ui/aura-timing-clash.md` (rejected: arcade console, drawn figures). Mockup: `docs/ui/aura-timing-clash-overlay.html` (26 frames, each over a real Studio capture from `docs/ui/references/aura-battle/`). Audit: `docs/reviews/aura-timing-clash-overlay-audit.md`. The copy list, the token plan, the lock lamp rule, the never-a-loss-colour rule and the Battle gear panel (menu, menu-set, carried over unchanged at 750x381) stay as in the old brief. Style: window family (`hangout-ui-style`), chunky outlines, candy faces, translucent only where words are not at stake.

**The battle is a world scene.** Both real avatars (hats, back items, pets, emotes) stay on screen in the private ring; the UI is a light overlay. No bezel, no console, no drawn figures. Controls cover at most about a quarter of the view height; the avatars sit at the screen edges and the overlay never touches them.

### One decision per state
| State | The one decision | Overlay |
| --- | --- | --- |
| waiting | wait for the start | Stop shown as a wait state (violet face, Peach hazard stripe, padlock), three unlit Peach start lamps, needle parked left |
| ready | get ready | same, the Peach lamps light one by one |
| sweep | tap Stop at the gold centre | Stop live (coral), 20-bulb clock lit, needle sweeping, lock lamps unlit (the opponent's lamp never lights before you lock) |
| locked | nothing (you locked) | Stop becomes a green Locked, your pin on the track, both lamps lit, clock frozen and dimmed |
| round | see who was closer | the meter keeps both pins; two number plates in Stop's place, winner plate gold with a star |
| missed | see the result | same, your plate says Missed (violet, never red), no pin of yours |
| perfect | see the result | same plus a gold Perfect ribbon above the meter |
| match-win, match-keep | Rematch or Done | a ribbon (You win! gold, or Good match violet with a shield) above one aura strip (+5 or Kept 120, set chip, goal bar, "12 to go") and Rematch / Done in Stop's place |

### Overlay geometry (design px; tablets draw at UI scale 1.25, so a tablet px is 1.25 of these)
| Piece | 750x381 (usable 750x323) | 401x778 (usable 401x720) | Tablets (3 states each; the captures are cropped to 1375x838 and 1032x843) |
| --- | --- | --- | --- |
| Top row y | 8 | 8; score pill on a second row at y 60 | 8 |
| Meter block | 380 wide, centred (x 185 to 565), 8 above the bottom, height 87 (clock 8, gap 4, track 22, 8, Stop 44) | W-24 = 377, height 108 (clock 10, 4, track 28, 8, Stop 56) | 380 design wide (475 px), height 108 design (135 px) |
| Track | 324 x 22 (inner 320: 1 point = 1.52 px, gold band 45.6 px, core 9.1 px), 2 px cyan ring on a translucent dark glass | 305 x 28 (1 point = 1.415 px) | as 401x778 |
| Lock lamps | 24, 4 from each track end, centred on the track | 32 | 32 |
| Clock | 20 bulbs of 8 px over the track (3 Peach lamps in waiting and ready) | 10 px | 10 px |
| Stop / plates / Rematch + Done | 380 x 44 (Rematch and Done 186 x 44 side by side) | 377 x 56 | 380 x 56 design (475 x 70 px) |
| Ribbon (Perfect 200x44, verdict 240x44) | bottom 12 above the block top (y 230) | same rule | same rule |
| Share of the view | block incl. margin 24.9 percent of the height; all controls 17.5 to 18.9 percent of the area | 14.9 percent of the height; 18.3 to 19.6 percent of the area | 17.2 to 17.3 percent of the cropped height; 7.8 to 10.8 percent of the area |

The meter and Stop have the same box in every battle state, so nothing moves when the camera does.

### Sibling table
| Element | Size | Label | Icon | Role |
| --- | --- | --- | --- | --- |
| Leave (top left, hidden in the match result) | 112x44 | "Leave" 20 | `leave` 24 | `quiet`, 16 radius, 3 px outline |
| Report (top right) | 112x44 | "Report" 20 | `flag` 24 | `quiet` |
| Round pill (top centre) | about 314x44 | "Round N" 20, 4 sockets, 3 chevrons | star sockets 28 | 999 radius, translucent dark (86 percent), magenta inner line |
| Stop | 380x44 (L), 56 high elsewhere | "Stop" 26 (L) / 34 | `stop` octagon 26 / 30 | candy coral; wait state = violet + Peach stripe + padlock; Locked = good green |
| Result plates | half of Stop's width each | number 26 / 34 | diamond (you, cyan), disc (them, magenta), star on the winner | quiet violet, winner gold face |
| Timing meter | see the table above | none | lock lamps | translucent glass track, gold band, white needle |
| Rematch / Done | 186x44 / 56 | 26 (34 on tablets) | `play`, `tick` | coral / violet |

### Numbers that must hold
1. Stop and Rematch/Done at least 44 px in both directions on every device; text 16 px or more; the lock-lamp rule: the opponent's lamp lights only after your own lock.
2. The meter block is 380 wide (or W-24), centred within 1 px, 8 above the bottom; its height is at most 25 percent of the view height at 750x381 (87 px, 95 with the margin) and the controls' union is at most about 20 percent of the area.
3. No overlay box intersects an avatar box: at 750x381 the avatars stay outside x 185 to 565 down to the bottom (player x 0 to 138, Pixel Pete x 570 to 750). This is a camera rule for `MogShots`: the sweep, result and finisher shots keep both avatars at the screen edges.
4. Gold band is plus or minus 15 points of the half-travel, core plus or minus 3, the needle centre equals centre plus x times the half-travel to 1 px; clock bulbs = ceil(20 x remaining / 3.0), the last 5 Coral.
5. One go colour (Coral) and one wait look; never a red or a grey Stop; Perfect ribbon never covers the meter.

### What the real build changes
- Remove the old pedestal staging in the battle (the three move pedestals, the pick labels, the pip rows over heads, call-out bubbles, the toast bar); the meter replaces them. Keep Leave, Report and the Skip pill (Skip 112x44 left of Report only while an intro or end count runs).
- Keep the `MogCutscene` camera beats (entrance, round result, finisher, winner) and add one sweep drift beat: during the 3 s sweep the camera drifts slowly while the overlay stays fixed; Calm and Off keep still shots. The shots must keep the avatars outside the central strip (number 3).
- Hide the touch controls during a battle (as before); the block sits above the bottom safe area.
- Build with `UI.make` in `--!nonstrict` files; numbers in `Config` (`ClashLayout`: block width 380, Stop 44 / 56, track 22 / 28, lamp 24 / 32, margin 8).
