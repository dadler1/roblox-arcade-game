## UI brief: Claw reveal flash (the prize reveal in the prize claws)
Card: claw-reveal-flash (R-0053, lane UI, risk normal) · Trends brief: current (`Review again by` 2026-12-31, not passed) · Mockup: `docs/ui/claw-reveal-flash.html` · Spec: game-designer card spec (budgets, per-rarity table, A1 to A14).
Baseline: the R-0074 reveal as built (`docs/ui/claw-machine.md`, `src/shared/ClawReveal.luau`, `src/client/ClawArt.luau`, `WheelMenu.luau` lines 1470 to 1760). The server, odds, costs and payouts do not change.
**Status of this brief:** the designer had no browser and no shell. The mockup was NOT rendered and the numbers in "Layout" were computed by hand from `WheelLayout.luau`. The reviewer must open the mockup at three sizes and run `measure-ui.luau`.

## Player goal and moment
A 9 to 15 year old on a phone has paid tickets and watches the claw take a capsule. In the next 6 seconds the player wants to feel the build-up, see the prize burst out, and know the rarity at a glance, also in a phone clip. The player may tap Skip from 1.0 s. After the card shows, the player taps Done or Claws.

## Trend and benchmark
Trend followed (`docs/trends/ui-designer.md`): "make mog reveals readable in 3 seconds on a phone-recorded screen", silhouette and rarity colour first, proportionate rewards, no loss framing, every cue works without chat and has a reduced-motion version. Trend ignored: none.
| Pattern from best-in-class | Source (rating) | What it does well | What ours does better |
| --- | --- | --- | --- |
| Escalating glow and a rarity tell before the pet shows (a star that brightens, a glow that grows) | PC Gamer on a space-rail gacha's pull animations (M, search summary); an essay on colour, motion and sound as rarity signals (L, search summary) | The player feels the result coming; the tier reads from colour and motion alone | The tell is the same time for every rarity (lit at 1.95 s), so time is never a clue, and pips repeat the colour. The build-up grows only after the colour shows, so there is no near-miss |
| Choreographed steps: anticipation, impact, payoff, with a different pack opening for each tier | A card-pack reveal article on Medium (L, search summary) | Drama comes from build-up and a clear burst | Three beats on one hero (charge, crack, burst), and the burst has four measured sizes with a floor (Common) that is still a real burst |
| Early exit ramp and no long fake-outs | A gacha animation piece (L, search summary) | Skip keeps the loop fast | Skip from 1.0 s (unchanged), total at most 5.0 s (6.5 s Legendary), and the reduced-motion player gets the same sounds |
Reference patterns used (`docs/ui/references/README.md`): 1 colour has meaning (every effect is the rarity colour; coral is Done), 2 chunky (3 px rings, thick outlines), 4 blocks of colour with big art (the lit capsule and the pet are the art), 8 even negative space (the column is unchanged). Pattern name: pop-up window with a hero stage.
Evidence is L or M only. Treat "bigger and longer is more satisfying" as a hypothesis. The metrics in the spec (skip rate per rarity, plays per player per day) test it.

## Sibling table
Not a HUD, door, chip or button change: no new element joins a row. The claw box and its column keep every size from `claw-machine.md`. For the record, the neighbours of the effects:
| Neighbour | Size per device (WxH) | Changes? |
| --- | --- | --- |
| Claw box | 200, 280, 440 square | Effects only, all inside it (`ClawBox.ClipsDescendants`) |
| Strip chips and Skip | chips 56x68 (landscape); Skip 161x44 (landscape), 176x44 (portrait), 176x52 (tablet) | No |
| Card | 330x116, 361x120, 360x340 (from `WheelLayout`) | No (spec decision 6) |
| Done and Claws | 161x44 side by side, 361x44 stacked, 176x52 side by side | No |
Differences the new element makes: none to the set. One change inside the box: the nine marquee bulbs rest dim (reason: a Common grey fill on a lit steel bulb row would not show).

## Numbers that must hold
1. Claw steps are 0.6, 0.55, 0.3, 0.65, 0.35 (carry end 2.45 s), crack 0.35, pop 0.45 at perk 1, and equal for all four rarities (tolerance 0.001). The charge sits between carry end and crack, never inside a claw step.
2. Charge seconds Common, Rare, Epic, Legendary = 0.35, 0.55, 0.80, 0.90 (x perk, floor 0.25). Done armed = Common 4.10, Rare 4.30, Epic 4.55 (limit 5.0), Legendary 6.25 (limit 6.5), also at perk 0.8 and 0.6 (tolerance 0.001).
3. Charge starts at least `lightFrom + LightSeconds x perk` (1.95 s at perk 1); from the light to the card the capsule shows one colour.
4. Rings 1, 2, 2, 3 with reach 60, 75, 90, 100 grid; shell fly 20, 26, 32, 38; spark reach x1.0, 1.15, 1.3, 1.45; rays 0, 0, 6, 10. No value gets smaller Common to Legendary and at each step one is strictly bigger.
5. Flash: peaks 1, 1, 2, 3; at most 3 in any 1 s (the mockup readout shows 1, 1, 2, 3 at perk 1 and 0.6); peak alpha at most 0.5; the flash rect equals the box rect; colour is the rarity colour. Ring alpha at most 0.6. Nothing white except the existing core.
6. During charge shake amplitude, halo size and halo alpha never decrease; each bulb changes colour at most once before the card (dim to rarity colour).
7. `stateAt(plan, plan.cardAt)` has 0 rings, 0 sparks, 0 shell pieces, 0 rays, 9 bulbs lit (this is also `skippedState`).
8. ClawBox holds at most 220 instances at its busiest, per rarity (hand count: Common 189, Rare 198, Epic 206, Legendary 212; baseline 183, 195, 197, 219). Every new instance is a descendant of ClawBox.

## Layout
Unchanged from `claw-machine.md` except the numbers below, which I recomputed from `WheelLayout.luau` (`cardHeight`, `_spin`). Where they differ from `claw-machine.md` the code wins (card 116 and 120, not 110; portrait panel 600).
| Device | Panel (WxH at screen x,y) | Box (panel x,y; size) | Column (panel x,y; WxH) | Card (column y; WxH) | Buttons |
| --- | --- | --- | --- | --- | --- |
| 750x381 (safe 750x323) | 594x288 at (78,75) | (24,64); 200 | (240,64); 330x200 | y 14; 330x116 | y 142 in column; Done 161x44, Claws 161x44 at x 169 |
| 401x778 (safe 401x720) | 385x600 at (8,118) | (52,64); 280 | (12,360); 361x228 | y 0; 361x120 | Claws 361x44 at y 132, Done 361x44 at y 184 |
| 1375x1032 (safe 1375x974) | 864x528 at (255,281) | (24,64); 440 | (480,64); 360x440 | y 18; 360x340 | y 370 in column; Done 176x52, Claws 176x52 |
Effect scale: grid unit u = box / 200 (1, 1.4, 2.2). Every effect size below is in grid units times u, rounded with `px()`.
Hierarchy: the burst in the box is the one hero. The primary action stays Done (coral).

## Layout map
| Region | Anchor | Size | Parent | Min gap | Built with |
| --- | --- | --- | --- | --- | --- |
| Panel, header, box, column | unchanged | see Layout | `UI.window` body | 16 box to column, 12 card to buttons, 8 between buttons | `UIListLayout`, constraints (unchanged) |
| Halo discs 1 to 3 (glow, then rings) | centre of the held capsule | 28u x HALO_SCALE x scale x glow | ClawBox | n/a (art object) | free offsets, one art object |
| Shell halves | the held capsule | 28u wide | ClawBox | n/a | clipped frames, moved in x and y, never rotated |
| Rays (6 Epic, 10 Legendary) | pet or capsule centre | 5u x 50u (Epic), 5u x 70u (Legendary) | ClawBox | n/a | one plain frame per ray, placed by formula |
| Sparks (10 or 15) | pet centre | 10x8 or 7x8 grid | ClawBox | n/a | pooled frames (existing pool) |
| Flash | box | box size | ClawBox | n/a | existing frame, rarity colour |
States: idle (rest, nothing moves, bulbs dim), playing (charge, crack, burst), Skip shown from 1.0 s, card, reduced motion (still frame then card), duplicate card (unchanged), long item name (unchanged), large numbers (unchanged), disabled (X greyed until the card, Done and Claws arm 0.5 s after the card). The same regions hold on all three devices; only u changes.
Intended overlaps (declare `IntendedOverlap`):
| Layer | Covers | Why | String |
| --- | --- | --- | --- |
| Halo discs, rings, rays, sparks, flash | the claw window | reveal juice, clipped by the box | "reveal burst over the claw box" (existing) |
| Pips over the lit capsule | the dome | rarity as a count | "rarity pips over the lit capsule" (existing) |
No-overlap check: the effects never leave ClawBox (clipped), so no state x device overlaps the column. Box 200 plus gap 16 plus column 330 = 546 inside body 570 (landscape); 280 + 16 + 228 = 524 inside body 524 (portrait); 440 + 16 + 360 = 816 inside 840 (tablet). All pass, unchanged from R-0074.

## Spacing and centring
Unchanged (12 round the panel, 16 box to column, 12 card to buttons, 8 between buttons). Card block centred in the column: 14 above and below (landscape), 0 (portrait, the column is the block), 18 (tablet). All effects are centred on the capsule or pet by construction: capsule centre box (100, 92) grid, pet centre (100, 96) grid. Added: nothing outside the box. Cut: the first-pass white flash, camera shake and word burst (see the mockup comment).

## States
| State | Looks like |
| --- | --- |
| Default (rest) | Claw parked, 12 equal capsules, nine dim bulbs |
| Claw steps | As R-0074; the capsule lights at 1.95 s |
| Charge | Lit capsule centred at 1.9x, shaking sideways, three halo discs growing, bulbs filling left to right in the rarity colour, riser sound |
| Crack | Squash 0.12 s, shell halves fly sideways and fade, flash |
| Burst (pop) | Rings out, sparks, Epic and Legendary rays, the pet pops (Back out) |
| Card | As R-0074 |
| Skipped | The card state at once: pet standing, nine bulbs lit, no rings, sparks or shells |
| Reduced motion | One still frame of the lit capsule in the claw for 0.8 s, then the card; same stings |
| Error ("Prize saved. Rejoin to see it.") and duplicate | Unchanged |

## Dismissal
Unchanged. The X is disabled from the first claw step to the card (a reward is being settled). Skip is not a close. The charge phase adds no new dismiss rule.

## Feedback map
| Trigger | Visual | Sound (`Sfx` name, volume) | Motion and timing | Reduced motion |
| --- | --- | --- | --- | --- |
| Charge starts (carry end) | Capsule shakes sideways, halos grow, bulbs fill | `ClawCharge` riser 0.3 (NEW), stops at crack start (`stopAt`) | Shake 12 Hz, amplitude up by quad in to 1, 1.5, 2, 2.5 grid; halo to x1.15, 1.25, 1.35, 1.45; 9 bulbs spread over the charge | None |
| Crack (squash end) | Halves fly sideways 20 to 38 grid and fade, flash (peak 0.28 to 0.45) | `CapsuleCrack` 0.5 (existing) | 0.12 x perk squash, then 0.23 x perk open | None (sounds kept) |
| Pop | Rings, sparks, rays (Epic 6, Legendary 10), pet pop | `Collect` 0.5 plus the sting: `RevealCommon` 0.4 (NEW), `RevealRare` 0.5 (NEW), `RewardBig` 0.55 | Ring, sparks and rays end exactly at the card (0.45 x perk) | Same sounds, no motion |
| Legendary extra | 10 rays turn 24 degrees a second, core stays lit | `LegendaryStinger` 0.6 at the extra | 1.6 s, not scaled by the perk | Same sound |
| Skip tap | Card state at once | `finalCues` (Collect plus sting), motors and riser stop within 0.15 s | 0.1 s answer | Skip is not shown |
| Card shows | Card pop 0.25 s Back out (unchanged) | none new | unchanged | No pop |
Every sound is played through `Sfx.play`. New ids need a creator check and Daniel's ear (A14).

## Reward moment
Anticipation: 0.35 to 0.9 s of charge. Payoff: crack, then the burst, sized by rarity. Next goal: unchanged (the card shelf line "Pets 14/58"). Proportion: Common is a real but small burst (1 ring to 60, 10 sparks, 1 flash 0.28); Legendary is the largest (3 rings to 100, 15 sparks x1.45, 10 rays, 3 flashes). Nothing is inflated past the box.

## Copy (exact strings)
No new text. Existing: "Skip", rarity word, item name, "Pets 14/58", "Done", "Claws", "Duplicate", "Prize saved. Rejoin to see it."

## Text budget
| Surface and state | Words visible | Limit | What replaced the rest |
| --- | --- | --- | --- |
| Reveal, playing, 0 to 1.0 s | 0 | 20 | Pictures and motion |
| Reveal, playing, Skip shown | 1 (Skip) | 20 | Colour, pips, rings |
| Card, any device | 4 (rarity, Pets, Done, Claws) plus the item name | 20 | Pet art in the box |

## Immersion
Hero: the claw box. The reveal lives in the world (the capsule, the marquee bulbs, the glass window) and not in a panel. Moves: only the capsule (sideways), halos, bulbs, rings, shell halves, sparks and rays, and only between 2.45 s and the card. Idle: nothing moves. Cover-the-words test: the bulbs fill, the capsule shakes and glows, bursts into rings and sparks, and the pet appears; the player reads "something good is coming" without a word. Materials: marquee bulbs, chrome claw, glass dome, neon trim.

## Checks
Accessibility: text unchanged (at least 16 px), colour is never the only signal (pips, ring count, burst size), no flash above 0.5 or 3 a second, no red flash (rarity colours are grey, blue, violet, gold), no white flash, reduced motion honoured. No chat needed. Ethics (`player-motivation`): PASS (no loss framing, no countdown, no buy prompt, cosmetic only, odds strip unchanged, one colour only, same claw steps for all rarities, no near-miss, same quality for a player with no Robux).
Flash safety note: the only full-box luminance change is the existing flash frame (at most 3 peaks a second, at most 0.45 alpha, rarity colour). Rings are 1 to 3 px outlines, rays cover under 3% of the box, sparks are small. The shake is movement of a 53 grid capsule by 2.5 grid at most with no luminance change. I did not run a flash analyser: a reviewer should record the filmstrip and count.
Rubric (`hangout-ui-style`): U1 yes (colour and burst). U2 Done stays the one coral action. U3 labels unchanged. U4 taps unchanged. U5 nothing pushed off. U6 Skip answers within 0.15 s. U7 states above. U9 no new copy. U10 unchanged. U11 odds strip unchanged. U12 n/a. S1 tokens and rarity colours only. S2 kit parts only (plain frames, `UIStroke`). S3 matches `claw-machine.html` and the `WheelMenu` reveal. S4 no emoji, drawn shapes. S5 marquee, chrome, glass. S6 shared sound names. S7 text contrast unchanged. S8 beyond the R-0074 baseline; not yet compared with a render.
Rule ids to pass (the "most missed" list in `hangout-ui-style`): P01 real state in the shot (use Epic and Legendary pop frames), P06 full frame, P10 each number has meaning, P11 no large empty band (see Spec conflict 5), P12 glyph centred (unchanged).

## Quality score
Self-scored from the design, not from a render.
| Line | Score | Note |
| --- | --- | --- |
| 1 Clarity | 4 | One hero, one action; the burst is the point |
| 2 Feedback | 4 | Skip answer and sound per beat; unchecked in a render |
| 3 Reward moments | 4 | Charge, burst, existing next goal; proportionate |
| 4 Visual appeal and consistency | 4 | Same palette and kit; stacked-disc glow is a limit of the build |
| 5 Motivation without manipulation | 5 | No near-miss, no pressure, same quality for all |
| 6 Mobile and access | 4 | Flash and reduced-motion rules met on paper; shake is 1 to 2.5 px |
| 7 Polish and cost | 4 | 189 to 212 instances; no tween objects; idle is still |
| 8 Immersion | 4 | World-first reveal; bulbs and halos do the work |
| 9 Text load | 5 | Zero new words |
| 10 Fun and delight | 4 | Why a 10-year-old taps it: the bulbs fill, the capsule shakes, then it explodes into rings |
Nothing is under 4. Scores are unverified until the mockup is rendered and the build filmed.

## New tokens and components
None in `UI.luau`, `Icons.luau` or `DrawnIcons.luau`. `Config.ClawReveal` gets the spec block (ChargeSeconds, ChargeMinSeconds, ShakeGrid, ShakeHz, ChargeGlow, ChargeCore, Rings, RingReach, RingSeconds, RingAlpha, RingThickness, ShellFly, Sparks, SparkReach, Rays, EpicRayLength, Sounds and Volumes entries, `Config.Sound.StandIns.RevealCommon`). See Spec conflicts 1 and 2 for two values to change. New Sfx names: `ClawCharge`, `RevealCommon`, `RevealRare`.

## Criteria (tagged for the pack)
Pixel numbers are hand-computed from `WheelLayout.luau`. Tolerance is 2 px unless stated (floor rounding of half pixels). Screen coordinates use the panel origins in "Layout". Card-relative means from the card's top-left.
- [ui][R-0053][A1] Each rarity has a charge phase after carry and before crack; lengths 0.35, 0.55, 0.80, 0.90 s at perk 1. The capsule centre moves in x only, bulbs fill, halos grow.
- [ui][R-0053][A13] Motion sheet per rarity (below) shows a clearly bigger reveal than the baseline sheet of the same rarity: more rings, farther sparks, shells apart, bulbs lit before the pop.
- [ui][R-0053][A9] Every effect instance is inside the box rect; `ClawBox.ClipsDescendants` is true; the flash rect equals the box rect.
- [ui][R-0053][A12] 750x381: box (102,139) 200x200; pet centre = box centre x (202) within 2 px and y = box y + 96 (235); card at (318,153) 330x116, centre (483,211); text block centre y equals card centre y (within 2): rarity row centre card-y 26, name row centre card-y 57, shelf row centre card-y 89. Rarity pips and word are one left-aligned group at card x 12.
- [ui][R-0053][A12] 401x778: box (60,182) 280x280; pet centre x 200 (within 2), y = box y + 134 (316); card at (20,478) 361x120, centre (200,538); rarity row centre card-y 28, name row 59, shelf row 91 (block centre 60).
- [ui][R-0053][A12] 1375x1032: box (279,345) 440x440; pet centre x 499, y = box y + 211 (556); card at (735,363) 360x340, centre (915,533); rows are centred on card x 180: rarity pips-and-word group centre x 180, name 180, shelf 180 (each within 2); rarity row centre card-y 129, name 164, shelf 205. No two of the prize, name and rarity label overlap.
- [ui][R-0053][A8] Flash peaks in any 1 s are 3 or fewer, flash alpha 0.5 or less, ring alpha 0.6 or less, at factors 1, 0.8, 0.6, and the sample at 60 Hz agrees with `flashPeaks`.
- [ui][R-0053][A10] Reduced motion: one still frame 0.8 s, then the card; no shake, riser, ring or spark.
- [ui][R-0053][A11] Instances in ClawBox at the busiest moment: 220 or fewer per rarity, no `[ClawArt]` warning.

## Pixel notes (what the Luau build must do differently from the mockup)
1. **Glow is stacked discs.** The mockup default draws the same three discs. The smooth switch is a gradient the build cannot draw. Judge the build against the disc default.
2. **Rings reuse the 3 halo discs.** At the pop: fill transparency 1, enable a `UIStroke` created at build (Enabled false), size = 2 x radius minus thickness. Thickness is `max(2, round(3u))` falling to `max(1, round(u))`. Discs beyond the rarity's ring count hide. Rings start at the capsule edge (radius 27 grid), not at the halo size (Spec conflict 3).
3. **Shell halves** move in x and y (`top` at -fly and -18, `bottom` at +fly and +12, all times u) and fade. The build fades only the light and core today. Cache `Shell`, `Dome`, `Gloss` once and write their transparency only during the open window. Never rotate them.
4. **Core during the Legendary extra.** Today `partAlpha` is 0 there, so the core and light are transparent and the halves stay split for 1.6 s (code reading, unverified). Use a separate core alpha that stays 1 through the extra, and fade the shells at the crack.
5. **Rays are one frame each**, centre = pivot + (sin a, -cos a) x mid x u, `Rotation = a`, no holder frame. Legendary drops from 20 to 10 instances; Epic adds 6 (created only when the rarity is Epic). Never a `CanvasGroup`.
6. **Bulbs** rest at `look.bulb:Lerp(Ink, 0.6)` inside the reveal box only (the list cabinet keeps its lit bulbs). Bulb i takes the rarity colour at `charge.from + (i/9) x charge`; write only when the lit count changes.
7. **Sparks** use the existing pool: count 10 (Common) or 15, distance x reach x `quadOut(age / (0.667 x popLen))`, alpha `1 - (age / popLen)^2` so it is 0 at the card. Today alpha is 0.65 when `confettiAge` is cut at the card.
8. **Shake** is whole pixels (`px()`): at the 200 box a 1 grid amplitude jumps between -1, 0 and 1 px. Halos, pips and core follow the capsule.
9. **Time is real time.** Shake phase uses `t - charge.from`; everything else is a function of `stateAt`. No `TweenService`, no new connection; `apply` is the only writer, so nothing moves when idle. Skip and calm motion call `stateAt` at `cardAt` or the still frame.
10. **Sound.** `cues(plan)` adds `ClawCharge` with `stopAt = crack.from`; the existing cue loop in `WheelMenu` already keeps `stopAt` cues in `motors` (spec decision 7). Skip stops the riser within `MotorFadeSeconds`.
11. **Layout is unchanged**; do not add a region. The mockup uses SVG strokes, fallback fonts and an outline on the pips; the build has no pip outline (rarity colour on a rarity-lit dome: check contrast in the capture).

## Motion sheet (frames to capture per rarity, seconds from the server result; perk 1)
Capture the baseline sheet from the commit before the build at the same phases. Frames are 150 px boxes in the mockup.
| Frame | Common | Rare | Epic | Legendary | Baseline time |
| --- | --- | --- | --- | --- | --- |
| lit | 1.95 | 1.95 | 1.95 | 1.95 | 1.95 |
| carry end | 2.45 | 2.45 | 2.45 | 2.45 | 2.45 |
| charge 50% | 2.63 | 2.73 | 2.85 | 2.90 | 2.45 |
| charge peak | 2.76 | 2.96 | 3.21 | 3.31 | 2.45 |
| crack squash | 2.92 | 3.12 | 3.37 | 3.47 | 2.57 |
| crack open | 3.04 | 3.24 | 3.49 | 3.59 | 2.69 |
| extra +0.4, +1.0, end | - | - | - | 4.10, 4.70, 5.25 | 3.20, 3.80, 4.35 |
| pop +0.00 | 3.15 | 3.35 | 3.60 | 5.30 | 2.80 (Leg 4.40) |
| pop +0.08 | 3.23 | 3.43 | 3.68 | 5.38 | 2.88 (Leg 4.48) |
| pop +0.18 | 3.33 | 3.53 | 3.78 | 5.48 | 2.98 (Leg 4.58) |
| pop +0.30 | 3.45 | 3.65 | 3.90 | 5.60 | 3.10 (Leg 4.70) |
| card | 3.60 | 3.80 | 4.05 | 5.75 | 3.25 (Leg 4.85) |
Also capture: reduced motion (0.4 s still, 1.2 s card) and Skip at 1.2 s for Epic. The filmstrip sees about one frame a second, so use the 15 fps playtest rig (`playtest-rig`) and say what it missed (lessons row 2026-11-14). Capture on a Basic claw for Common (the weakest case) and on an Epic claw for the others.

## Spec conflicts
1. **RingSeconds 0.5 is longer than PopSeconds 0.45 (0.27 at perk 0.6).** A ring would still show at `cardAt`, but A7 needs none there. Set the ring to last exactly the pop length: change `RingSeconds` to 0.45 and scale it by the perk, or drop the key.
2. **ShellFlySeconds 0.3 is longer than the open window (0.23 s, 0.138 at perk 0.6)** and the shells are hidden at the pop. Drive the fly from the open progress and drop the key.
3. **RingReach Common 60 is below the Common halo radius at the end of the charge (58.5 x 1.15 = 67 grid).** A ring that starts at the halo size would shrink. Start rings at the capsule edge (27 grid). "Halo discs become rings" then means instance reuse only.
4. **Instance budget.** My hand count of today's Legendary is 219 (spec: 215 to 220). Three strokes make 222, over the 220 limit, and 12 Epic ray instances do not fit Legendary. One frame per ray fixes it: Legendary 212, Epic 206 (Pixel note 5).
5. **A12 says "the prize ... inside the card".** In the build the pet stands in the claw box and the card holds words only (`WheelMenu` line 1656). The card is left-aligned on phones, so "centred" can only mean centred in its own row. The criteria above use that. Also `WheelLayout.cardHeight` reserves an art slot (card 116, 120, 340), and the card code draws none. On the tablet that leaves about 200 px empty above the words (code reading, not seen): a P11 finding to confirm in Studio and give to the PO as its own ticket.
6. **Legendary extra today** (see Pixel note 4): `partAlpha` 0 hides the core, so "gold core" in the spec may not render at all. Confirm in a capture.
7. **Sparks and the card cut.** Existing confetti alpha is 0.65 at the card, then `confettiAge` is cleared. The new alpha formula fixes the pop-off and satisfies A7.

## Open choices (recommendation)
1. Bulbs rest dim in the reveal box (needed so each bulb changes once and Common shows): yes. Fallback: keep lit bulbs and accept a weak Common fill.
2. Legendary charge 0.9 s (total 6.25) or 0.6 s (5.95): 0.6, because the Legendary already waits 1.6 s in the extra and the colour is known from 1.95 s. Evidence is L (watch the Legendary skip rate). The ladder then breaks (Epic 0.8 is longer); A4 does not test charge length.
3. Common shake amplitude 1 grid shows as plus or minus 1 px: raise Common to 1.5 if the motion review cannot see it.
4. Ring thickness 3 as grid units scaled by u (3, 4.2, 6.6 px): yes.
5. Perk shortens the charge with a 0.25 s floor: yes (spec).

## Acceptance criteria
- [ ] Tap targets unchanged on all three devices (Skip 44 px, Done and Claws 44 px, 52 px on tablet).
- [ ] No text below 16 px; no new text.
- [ ] Skip, close and sound answer within 0.15 s on all three devices.
- [ ] Numbers that must hold 1 to 8 pass in `lune run tests/run clawreveal` where they live in `ClawReveal`.
- [ ] The Criteria list above passes at 750x381, 401x778 and 1375x1032 for all four rarities (`measure-ui.luau`).
- [ ] Motion sheet captured per rarity and reviewed against the baseline sheet; the reviewer names what the capture missed.
- [ ] The mockup renders (not done by the designer) and the build matches it except the listed Pixel notes.

## Mockup
`docs/ui/claw-reveal-flash.html`. Switches: prize rarity, show (new, baseline, side by side), device (three sizes), claw tier, perk (normal or x0.6), reduced motion, smooth glow, play, replay, 0.25x and a scrubber. Readouts: step, flash peaks in the last second and the most in any second, alpha now, instance count (hand count), active effects. Below: a storyboard timeline per rarity with sound cue marks, a table of totals, a motion sheet (baseline row above new row) per rarity, the card state on the three devices and the reduced-motion frames. Native pixels: `#solo=reveal&dev=short&r=Epic&t=3.7&v=new` (dev short, narrow or tablet; v new or base; rm=1, f=0.6, tier=basic, smooth=1). Not rendered by the designer.
Design review lens: Q1 (grounded: marquee bulbs, chrome claw, glass dome) pass; Q2 (one hero, the box) pass; Q5 (motion only on the one moment, 3 Hz and reduced motion respected) pass on paper; Q7 (token plan and critique are in the mockup comment: three cuts) done; Q8 (one palette, no new colour) pass; Q9 (three sizes) not verified; Q11 (beside siblings) not verified without a render.
