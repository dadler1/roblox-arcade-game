## UI brief: HUD fixes (Plus, Today bar, Spin! slot, Spin! meter, icon order)
Card: `docs/cards/gate-hud-fixes.md` (R-0060) · Trends brief: current (review again by 2026-12-31)

Mockup: `docs/ui/gate-hud-fixes.html`. All numbers are px in the HUD safe area: phone landscape (PL) 750x323, phone portrait (PP) 401x720, tablet (T) 1375x974. This brief replaces the older numbers in `docs/ui/hud-doors.md` where the two differ.

### Decisions
| Id | Decision |
| --- | --- |
| A1 | Draw the plus with 2 outlined rounded frames, centred on the button by construction. The error is 0 px. |
| A2 | One gap of 8 between the pill, the plus and the Today bar. The bar has no inner track box. Its icon and words are one centred group. |
| A3 | Spin! is centred under a top door column that is clear of Jump: Battle on a phone, Help on a tablet (review F1). Gift and Goals start on the right edge of the ticket cluster. On a tablet, the bottom row sits on the bottom line of the Jump button. |
| A4 | The meter shows "Earn 38" with a ticket icon. At 50 it shows "Ready!". |
| A5 | All devices read Help, Battle, Emotes, Style. |
| Tablet sign | No HUD change. See "The PRIZES sign". |

### Player goal and moment
A player aged 9 to 15 stands in the lobby. In 10 seconds the player must see the ticket count, the progress to the next spin, and the button to press.

### Trend and benchmark
The trend brief says that each cue must read without chat. The "Ready!" state uses a word, a colour and the full ring.

| Pattern | Source and rating | What ours does better |
| --- | --- | --- |
| A currency pill with its own add button | `docs/ui/references/top-game-2.webp`, M | The plus is on the same grid as the pill and the bar. |
| A visible progress mark next to the next reward | [Udonis progression guide](https://www.blog.udonis.co/mobile-marketing/mobile-games/progression-systems), L (a hypothesis) | The mark says what to do ("Earn 38"). It counts earned tickets only. |
| A bottom action button that lines up with the jump control | House reasoning, L (a hypothesis) | The button keeps one rect when Gift and Goals are hidden. |

A web search found no direct source for the "N more under a button" pattern. Reference patterns used: 1 (colour has a meaning), 7 (HUD stickers, pill counters) and 8 (tight, even space) from `docs/ui/references/README.md`.

Quality lesson rows applied (by date): 2026-11-02 plus button, overlap, negative space. 2026-11-03 HUD set, mockup compare. 2026-11-04 balance readout, door labels. 2026-11-25 eyes-on review.

### Design plan and critique
- **Colour:** `PanelLight` to `Ink` (capsules), `Accent` to `AccentDeep` (tickets and progress), `Good` with `OnGood` (ready), `Text` (words), `Outline` (edges).
- **Type:** `UI.Font` only, 3 sizes for each device: 16, 20, 26 (phone) and 20, 26, 32 (tablet).
- **Layout:** 2 vertical grid lines on the left (x 12 and the cluster right edge). 1 column line on the right (the Battle door). 1 bottom line for the doors.

```
|12 [ 520 ]8(+)|                     [Help][Battle][Emotes][Style] 12|
|   [Today 0/90]|                          |
|               |[Goals]                   |
|  (stick)      |[Gift]              [ Spin! ]|      (jump)
```
- **Principle:** each widget names the edge that it shares. Spin! stays the only bright hero.
- **Critique:** the first plan kept a track inside the Today pill. That was the box-in-box that looks awkward, so the plan removes it.

- **Rejected:** a centred Spin! covers the avatar. A Spin! on the screen margin hits the Jump button.

- **Cost:** on PL the left inset (200) and the right inset (140) differ. Each edge now has a grid reason.
- **Review lens (`docs/design-review-lens.md`):** questions 1, 4, 8, 9, 11, 12 and 13 pass in the mockup. Question 3 passes with 3 sizes. Questions 2, 5, 6, 7 and 10 pass. Question 14 does not apply.

### Sibling table (after the change)
| Element | PL and PP size | T size | Word and baseline | Icon | Corner and outline | Source |
| --- | --- | --- | --- | --- | --- | --- |
| Ticket pill | 136x44 | 170x55 | number 26 / 32, centred | coin 26 / 32 | 999, gold 2 | `UIArcade.ticketStub` |
| Plus | 44x44 | 55x55 | none | mark 22x22 / 27x27 | circle, dark 3 | `Main.client` |
| Today bar | 188x44 | 233x55 | "Today 0/90" 20 / 26, centred | ticket 24 / 28 | 12, dark 2 | `Progress.buildBar` |
| Top doors (4) | 56x64 | 80x92 | 16 / 20, last line of box | 40 / 56 | sticker | `Door` |
| Goals, Gift | 72x86 | 104x124 | 20 / 26, shared bottom | 56 / 80 | sticker | `Door` |
| Spin! | 108x122 | 150x164 | 20 / 26, shared bottom | 56 / 74, ring | sticker | `Door` |
| Spin! meter tag | height 24, width 108 max | height 28, width 150 max | 16 / 20 | ticket 16 / 20 | 999, dark 2 | `Door.setMeterText` |
| Sprint, Jump, stick | engine | engine | engine | engine | engine | `Sprint`, `Config` |
| Aura "+N" slot | y 116 | y 138 | not changed | | | `AuraChip` |

Differences, each with a reason:
- The Today bar has a 12 corner and a dark outline. It is a meter, not a balance. Gold shows only as progress.
- The Today ticket sits on a dark disc, not on the gold coin of the pill. The coin marks the balance (review F6).
- The Today bar is wider than the pill. It spans the pill and the plus, so both outer edges match.
- Spin! is bigger than the other doors. It is the primary action (no change).

### Layout and numbers

#### A1: the plus
| Part | Phone (button 44) | Tablet (button 55) |
| --- | --- | --- |
| White bars (2, crossed) | 22x8, corner 3 | 27x9, corner 3 |
| Outline bars behind (2) | 28x14, corner 6 | 33x15, corner 6 |
| White bar span in the button | x 11 to 33, y 18 to 26 | x 14 to 41, y 23 to 32 |

- Remove the "+" `TextLabel`. Put the 4 frames in a holder named `Icon` (full button size).
- Set `AnchorPoint` (0.5, 0.5) and `Position` scale (0.5, 0.5) on each bar.
- Set `ZIndex` 2 on the outline bars and 3 on the white bars. The `Hud` gui uses Global order.
- Set `IntendedOverlap = "drawn icon: the bars of one plus"` and `IntendedScope = "inside"` on the holder.
- Do not change `DrawnIcons.luau`. It is not in the file list of the card.
- Known risk: `uicheck.luau` can report `unlabelled`, because the button then has no text and no image. Do not add hidden text. Report the row to the PO. The fix is 1 line in the audit tool (a drawn `Icon` holder counts as an image).

#### A2: the ticket cluster
| Rect (x, y, w, h) | PL and PP | T |
| --- | --- | --- |
| Pill | 12, 12, 136, 44 | 12, 12, 170, 55 |
| Plus | 156, 12, 44, 44 | 190, 12, 55, 55 |
| Today bar | 12, 64, 188, 44 | 12, 75, 233, 55 |
| Fill track (in the bar) | 4, 4, 180, 36 | 4, 4, 225, 47 |
| Cluster right edge | 200 | 245 |

- Set `Config.Doors.PlusGap = Config.UIKit.PoolBar.gap` (8). Use it in `PlusPosition` too.
- Set `Config.UIKit.SwellScale` to 1.08. The swell then adds 5.4 px (phone) and 6.8 px (tablet) on each side. It does not reach the plus.
- Remove the stroke and the dark box of `Track`. The track is the inside of the bar, transparent.
- Fill: gold gradient, corner 8, from the left. Keep `fillWidth` (6 of 90 gives 12 px on a phone).
- Words: a `Frame` the size of the bar, with a horizontal `UIListLayout`, centred on both axes, padding 8. It holds the ticket icon and the label (`AutomaticSize` X). `ZIndex` 3. Do not put the list layout in the track, because it moves the fill.
- Set `IntendedOverlap = "the words sit on the fill"` on the word frame.
- At 90/90 a tick takes the place of the ticket (review F2): a white outlined tick on a green disc (24 / 28). It keeps clear of the plus.
- The full 188x44 bar stays the tap target.

#### A3: Spin!, Gift and Goals
Rects are x, y, w, h. "All" and "hidden" mean Gift and Goals shown or hidden.

| Door | PL | PP | T |
| --- | --- | --- | --- |
| Spin! (all) | 528, 189, 108, 122 | 281, 408, 108, 122 | 972, 720, 150, 164 |
| Spin! (hidden) | 528, 189, 108, 122 | 281, 408, 108, 122 | 972, 720, 150, 164 |
| Gift (all) | 200, 225, 72, 86 | 12, 444, 72, 86 | 245, 760, 104, 124 |
| Goals (all) | 200, 131, 72, 86 | 12, 350, 72, 86 | 245, 624, 104, 124 |
| Gift or Goals (hidden) | no slot | no slot | no slot |

| Shared line | PL | PP | T |
| --- | --- | --- | --- |
| Spin! line | centre 582 = Battle centre | right 389 = Style and Battle right, 12 margin | centre 1047 = Help centre |
| Gift and Goals left edge | 200 = cluster right | 12 = pill left | 245 = cluster right |
| Bottom line | 311 = 12 margin (Jump bottom is 303) | 530 = thumb reserve line | 884 = Jump bottom |
| Gap to Jump button | 19 across (button x 655) | 100 down (button y 630) | 83 across (button x 1205) |

Rules for `DoorLayout.slots`:
1. On touch, not narrow: centre Spin! on the third top door column from the corner (Battle). If it is not 9 px clear of Jump, use the fourth column (Help). Use the full door sizes, so the doors that show do not change the rect.
2. If neither column keeps Spin! a gap right of the left column, use `width - inset`. `inset` comes from the full widths of Gift and Spin!.
3. Narrow screens and mouse screens keep their current rule.
4. Set `Config.Doors.Tablet.inset` to 245 (was 250).
5. Add `Config.Doors.Tablet.touchBottomMargin = 90`. Use it only on touch in wide mode. The shorter side must be 700 or more (`BigFrom`).

On PL the bottom line stays 12 from the edge. A line at 303 leaves the first hint only 31 px above Goals, and its minimum is 36. P04 accepts the 12 margin.

Clear space (touch, keep-out 9 round each engine control):

| Device | Thumbstick rect and gap to Gift | Sprint (above Jump, gap 12) and Spin! |
| --- | --- | --- |
| PL | x 29 to 103. Gift starts at 200: 97 | Sprint x 655 or more. Spin! ends at 636: 19 or more |
| PP | y 627 to 701. Gift ends at 530: 97 | Sprint y 573 or more. Spin! ends at 530: 43 or more |
| T | x 58 to 206. Gift starts at 245: 39 | Sprint x 1205 or more. Spin! ends at 1122: 83 or more |

The Sprint size comes from the engine. The reviewer must measure it in Studio. The Spin! halo (106 at most on a phone) stays inside the 108 box.

#### A4: the meter
`earned = max(0, tickets - paidTickets)`, `cost = Config.Wheels[1].cost`.

| State | Condition | Tag | Look |
| --- | --- | --- | --- |
| Not full | `earned < cost` and `tickets < cost` | [ticket] "Earn 38" (the number is `cost - earned`) | `Ink` fill, `Text` words |
| Full | `earned >= cost` | "Ready!" (no icon) | `Good` fill, `OnGood` words, full ring, current halo |
| Covered by bought tickets | `earned < cost` and `tickets >= cost` | hidden | the ring stays |
| Profile not loaded | no profile | hidden | empty ring |

- The hidden state prevents a false claim. A player who can pay does not read "Earn 50".
- Tag y in the door: `ph - pWordH - tagH - 4`. That is 72 (phone) and 104 (tablet). On the screen: PL y 261, PP y 480, T y 824.
- Build: a `Frame` named `MeterTag` with a horizontal list layout (padding 4), side padding 8, `AutomaticSize` X, centred on the door.
- Width estimate for "Earn 50" (0.55 em for each letter): 98 of 108 (phone), 117 of 150 (tablet).
- Keep the `IntendedOverlap` string "the count sits on the wheel's lower edge".

#### A5: the top doors
Fill each row from the reading list Help, Battle, Emotes, Style. Count how many doors fit the row (2 at most on a narrow screen). Take that many from the list. Place them from the right edge, the last one first. Hidden doors close up.

| Door (x, y) | PL | PP | T |
| --- | --- | --- | --- |
| Help | 490, 12 | 269, 12 | 1007, 12 |
| Battle | 554, 12 | 333, 12 | 1099, 12 |
| Emotes | 618, 12 | 269, 84 | 1191, 12 |
| Style | 682, 12 | 333, 84 | 1283, 12 |

#### The PRIZES sign (tablet)
The HUD layout cannot fix this. The sign is a world object, and its place on the screen changes with the camera. A move of the icons only moves the collision.

A back plate breaks the "no plates" rule. Keep the HUD. Log 1 Backlog card for the venue lane or the gate-shot lane. The card frames the lobby view with the sign clear of the top row. `P07` fails for `hud-tab` before that change.

### Layout map
| Region | Anchor | Parent | Min gap | Build |
| --- | --- | --- | --- | --- |
| Ticket cluster | top left, 12 | `Hud` | 8 inside | `DoorLayout.readout` |
| Top doors | top right, 12 | `Doors` | 8 (T: 12) | `DoorLayout.slots` |
| Left column | left, on the cluster right edge | `Doors` | 8 (T: 12) | `DoorLayout.slots` |
| Spin! | right, on the door column | `Doors` | 26 to Jump | `DoorLayout.slots` |
| Toasts and hints | under the top row | existing | 8 | not changed |

Intended overlaps:

- The plus bars (one drawn mark).
- The Today words on the fill.
- The meter tag, the ring and the halo on the wheel.
- The door badges.

No other overlap is permitted.

| State | PL | PP | T |
| --- | --- | --- | --- |
| All doors | pass: Help 490, cluster 200 | pass: Help 269, cluster 200, 69 apart | pass: Help 1007, cluster 245 |
| Goals above bar column | pass: top 131, bar bottom 108 | pass: top 350 | pass: top 624, bar bottom 130 |
| Gift to Spin! | pass: 272 to 528 | pass: 84 to 281 | pass: 349 to 972 |
| Meter long text | pass: 98 of 108 | pass: 98 of 108 | pass: 117 of 150 |
| 123,456 tickets | pass: "123K" in the pill | pass | pass |
| Today 90/90 | pass: group 153 of 180 | pass: 153 of 180 | pass: group 193 of 225 |

### Spacing and centring
- Margin 12 at the top and the sides. Cluster gaps 8 and 8. Top doors 8 apart (tablet 12). Meter tag 4 above the word.
- Plus mark centre = button centre. Today group centre = bar centre. Meter tag centre = door centre.
- Cut: the inner track box of the Today bar. Added: nothing.

### States
| Element | Default | Empty or loading | Success | Hidden or locked |
| --- | --- | --- | --- | --- |
| Plus | gold, white mark | not applicable | press pop | hidden for `ShopRestricted` and in the current step-aside cases. The bar keeps 188 / 233 |
| Today bar | "Today 45/90", half fill | "Today 0/90", no fill (also for old-day data) | "Today 90/90", full fill, tick | hides with the HUD |
| Spin! | "Earn 38" | no tag | "Ready!" | see A4 |
| Gift, Goals | no change | wait for unlock | no change | the others do not move |

Error and disabled states do not change. A long or translated string must stay in the tag at 16 px or more.

### Dismissal
This card adds no panel, banner or pop-up. No new X.

### Feedback map
| Trigger | Visual | Sound | Motion | Reduced motion |
| --- | --- | --- | --- | --- |
| Press plus | button sinks | current | current press pop | no pop |
| Press Today bar | opens the card | `BrickPop` (current) | none new | same |
| Tickets arrive | pill swells, bar fills, meter number drops | current | swell 1.08 for 0.18 s, fill 0.3 s | values change at once |
| Meter becomes full | tag turns green, "Ready!", ring lap, halo | current | current 1 lap | no lap, no halo |
| Press Spin! | art squashes | current | current | no squash |

### Reward moment
The player earns tickets. The number in "Earn N" drops. At 0 the tag shows "Ready!" and the ring runs 1 lap. The next goal is the spin.

### Copy
| Key | String | Where |
| --- | --- | --- |
| `Config.Doors.SpinTag.Earn` | `Earn %d` (with the ticket icon) | Spin! meter, not full |
| `Config.Doors.SpinTag.Ready` | `Ready!` | Spin! meter, full |
| `PoolLayout.barLabel` | `Today %d/%d` (no change, with the ticket icon) | Today bar |
| Door words | `Help`, `Battle`, `Emotes`, `Style`, `Goals`, `Gift`, `Spin!` | no change |

"Ready" means that earned tickets pay for the Basic Wheel. A press on Spin! opens the wheel list, which shows the cost and the odds.

### Text budget
| Surface | Words (numbers not counted) | Limit | Note |
| --- | --- | --- | --- |
| HUD, all doors, not full | 9: 7 door words, "Today", "Earn" | door count (7) | 2 over, see below |
| HUD, all doors, full | 9: 7 door words, "Today", "Ready!" | 7 | 2 over |
| HUD, covered by bought tickets | 8 | 7 | 1 over |

"Today" is current text. The card asks for a text or a mark that says what the meter counts. One word with the ticket icon is the shortest clear answer. `P13` gets this recorded exception.

### Immersion
- Hero: the Spin! wheel sticker with its ring. The ticket coin is the second.
- World: no change. Motion: only on events, plus the current halo.
- Cover the words: the coin, the gold fill, the wheel and the ring still read. A green tag shows "ready".
- Materials: dark glass capsules, gold ticket trim, sticker doors.

### Checks
- Access: PASS targets 44 px or more. PASS text 16 px or more. PASS white words keep a 2 px dark outline on gold. PASS ready state has colour, word and ring. PASS reduced motion. PASS no chat needed.
- Ethics: PASS earned tickets only. PASS no countdown. PASS no loss words. PASS no new purchase prompt. PASS bought tickets never start the pulse.

| Line | Answer |
| --- | --- |
| U1, U2 | Pass. Spin! is the one primary action. |
| U3 | Pass for doors and bar. The plus uses a mark that all players know. See the audit risk in A1. |
| U4, U5 | Pass. See the rect tables. |
| U6, U7 | Pass. Current press feedback. States above. |
| U8, U12 | Not applicable (no panel, no costly action). |
| U9, U10, U11 | Pass. "Earn 38" has a unit icon. The wheel list shows cost and odds. |
| S1, S2 | Pass. Current tokens, `ticketStub`, `arcadeButton`, `Door`, `UI.icon`. |
| S3 | Compare with `top-game-2.webp`, the current ticket pill (`UIArcade.luau`) and the door row (`Door.luau`). |
| S4, S5, S6, S7, S8 | Pass in the mockup. The reviewer judges the build. |

### Numbers that must hold
1. Plus: mark centre minus button centre is 0 in the layout, 1 px at most in Studio (3 devices).
2. Cluster: pill x = bar x = 12. Bar right = plus right = 200 / 200 / 245. `PlusGap` = `PoolBar.gap` = 8. Swell growth on one side is 8 at most.
3. Gift and Goals x = cluster right (PL 200, T 245). On PP x = pill x = 12.
4. Spin! rects are exactly as in A3, for each set of present doors.
5. Spin! centre = Battle centre on PL (582) and Help centre on T (1047). PP right = 389. Gift bottom = Spin! bottom (311, 530, 884). T bottom = Jump bottom.
6. Spin! to the Jump rect: 9 px or more (19 / 100 / 83).
7. Meter tag: height 24 / 28, door y 72 / 104, width 108 / 150 at most, text 16 / 20.
8. Top doors sorted by y, then x, read help, mog, emotes, style on 3 devices.

Make 1, 4 and 7 pure functions: `DoorLayout.plusBars(size)`, `DoorLayout.slots`, `DoorLayout.spinTag(size, earned, cost, tickets)`.

### Spec changes for the builder
| Spec | Change |
| --- | --- |
| `doorlayout` | New PL and T Spin!, T Gift and Goals, PP top rects. Replace "ends left of the jump zone by `inset`" with number 6. Add numbers 1, 4, 7, 8. |
| `hudcentring` | Replace the icon and track margin rows (track inset 4 on all sides). Replace "left margin equals right margin" on touch wide screens with numbers 3 and 5. Keep the mouse and PP checks. Add `PlusGap == PoolBar.gap`. |
| `poollayout` | Remove `bar.icon.x` and `bar.icon.y` checks. Check track inset 4, and group width (icon + 8 + words) inside the track. |
| `hudlayout` | No change is expected. |

Also run `bumperhudlayout`, `tournamentlayout`, `hudstepaside`, `siblingparity` and `auralayout`. They read these layouts and are not in the file list. If one fails, tell the PO before you edit it.

### Quality score
| 1 Clarity | 2 Feedback | 3 Reward | 4 Look | 5 Motivation | 6 Mobile | 7 Cost | 8 Immersion | 9 Text | 10 Fun |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 4 | 4 | 4 | 4 | 5 | 4 | 5 | 4 | 4 | 4 |

No line is under 4. Line 4 depends on the Studio compare of the PL left and right insets. A 10-year-old taps Spin! because the number drops with each game and the tag turns green.

### New tokens and components
- `Config.Doors.PlusGap` takes the value of `PoolBar.gap`.
- `Config.Doors.PlusMark`: phone 22, 8, 3. Tablet 27, 9, 3.
- `Config.Doors.SpinTag`: the 2 strings. Tag height 24 / 28, icon 16 / 20, text 16 / 20.
- `Config.Doors.Tablet`: `inset` 245, `touchBottomMargin` 90.
- Remove `PlusText`, `PlusStroke` and `TabletPlusText`.
- `Config.UIKit.PoolBar`: `{ gap = 8, inset = 4, radius = 12, fillRadius = 8, icon = 24, iconTablet = 28, iconGap = 8, text = 20, textTablet = 26 }`.
- `Config.UIKit.SwellScale` = 1.08.
- No new colour, icon or image.

### Outstanding items (each needs a Backlog card)
1. The results card meter in `Results.luau` still shows "x/50". Use the same words.
2. The `uicheck.luau` rule for drawn button icons, if the row appears.
3. The PRIZES sign under the top icons in the lobby view.

### Acceptance criteria
- [ ] Plus mark centre within 1 px on 3 devices (`measure-ui.luau`, captures).
- [ ] Today bar edges and gaps match number 2 (spec and captures).
- [ ] Spin!, Gift and Goals rects match numbers 3 to 6, with Gift and Goals shown and hidden.
- [ ] Meter shows each A4 state, 16 px or more, inside the door box.
- [ ] Top order matches number 8.
- [ ] Targets 44 px or more. Press feedback within 0.1 s. 0 overlap with engine controls on 3 devices.

### Change in the build
The Studio capture showed that the gold ticket icon vanished on the gold fill. The build puts the ticket on a dark disc (24 / 28) with a dark outline.
