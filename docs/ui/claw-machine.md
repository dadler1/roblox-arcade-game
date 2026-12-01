## UI brief: Claw machine reveal (replaces the prize wheel screens)
Card: claw-machine (T8, requirement R-0074) · Trends brief: current (`Review again by` 2026-12-31, not passed). Mockup: `docs/ui/claw-machine.html`.

Status check of "not built" (verified in `src/`): there is no `Config.ClawReveal`, no claw menu, no claw icon in `DrawnIcons`, no claw door art. `src/server/Venue.luau` has an old 3D prop `clawMachine` and `PrizeHallDress.luau` says "no claw prop". Nothing in the UI uses the word "claw" except the pet `ClawCrab`.

Limit of this brief: I have no browser tool, so I did not render the mockup. The main session must render it at the three sizes and look at it before Daniel sees it. The numbers below come from `WheelLayout`, `WindowLayout` and `Config.Doors`, not from the render.

## Player goal and moment
A 9 to 15 year old taps Play on a claw. In the next 10 seconds the player wants to see a claw grab a capsule and to learn what is inside. The player has paid tickets, so the wait must be short, fair and fun. Phone landscape 750x381 is the binding layout.

## Trend and benchmark
Trend followed (`docs/trends/ui-designer.md`): "make reveals readable in 3 seconds on a phone-recorded screen", "silhouette and rarity colour first", no "new" or "limited" tags, neutral tile backgrounds. The capsule lights at 1.55 s and the pet shows at 2.8 s, so a 3 second clip holds the whole story. The pile and the pet stage stay neutral and dark. Only the grabbed capsule carries the rarity colour.

Patterns that best-in-class games use (the mechanic, not the game). All sources are search summaries (rating: M credible third party, L community or fan page, so L is a hypothesis).
| Pattern | What it does well | What ours does better | Source (rating) |
| --- | --- | --- | --- |
| A rarity tell before the reveal (colour and glow of the pod or card) | The player feels the build-up and can read the result early | The tell is the same time for every rarity (the lift), so time is never a clue. Pips (1 to 4 dots) repeat it, so colour is not the only signal | hostedgg "gacha pull reveal color culture" (L); a Medium article on card-pack reveals, rarity by colour, contrast and movement (M) |
| A short sequence with a skip | Players skip routine pulls and keep the slow version for ones they care about | Skip shows from 1.0 s, one tap, same result, never on Space. Claw steps are 3.25 s, usable Done at 3.75 s | the same Medium article (M); a Roblox DevForum thread "What makes a good loot box opening animation" (L) |
| A physical object does the reveal (lever, pod, tearing a pack) | The reveal feels made, not drawn | A real claw with squash and stretch. The claw never misses (no near miss, no slip), which is the fair choice for a young audience | PC Gamer on Honkai: Star Rail gacha animations (M); interactive pack opening examples (L) |

Reference patterns used (`docs/ui/references/README.md`): 1 colour has a meaning (coral Play and Done, violet Odds, red X), 2 chunky (thick outlines, candy buttons), 3 the title is an object (tilted tab with a claw icon), 4 cards are blocks of colour with big art (cabinet cards), 5 tilted tags (the rarity ribbon at -3 degrees), 6 the price is part of the cabinet (cost stub), 7 HUD sticker door, 8 tight even negative space. Pattern name for the whole reveal: pop-up window with a hero stage.

Quality lessons applied (`docs/quality-lessons/ui-designer.md`): 2026-11-02 "prize wheels are empty" (the strip shows the four rarities and their odds before and during play; "Prizes & odds" stays); 2026-11-02 overlap (layout map and no-overlap table below); 2026-11-02 ticket plus (plus on the list only, none on the reveal); 2026-11-02 palette (tokens only); 2026-11-02 negative space (one margin 12, equal left and right 24); 2026-11-03 every optional surface has an X; 2026-11-03 and 2026-11-04 HUD siblings and door labels; 2026-11-04 tooltips (none); 2026-11-13 Space is the jump key (Skip is not on Space); 2026-11-25 eyes-on (real state in every frame, glyph centred, nothing off screen). The retro arcade row (2026-11-04) is for arcade games only, so it does not apply to this menu.

Principles from `docs/ui/principles.md` that this screen must pass (I did not read the whole file): P01 real state in the shot, P06 full frame on screen, P10 each number has a meaning, P11 no large empty band, P12 glyph centred in its shape, P15 true value claim.

## Sibling table (the HUD door, from `Config.Doors` and `DoorLayout`)
| Element | Size WxH phone / tablet | Word and baseline | Icon weight and size | Corner and outline | Source |
| --- | --- | --- | --- | --- | --- |
| Ticket readout | 136x44 / 170x55 | none | coin 26 | capsule, gold outline | `Config.UIKit.Stubs.hud` |
| Shop plus | 44 / 55 | none | bold white bars | round, dark outline | `DoorLayout.plusBars` |
| Top doors (Help, Battle, Emotes, Style) | 56x64 / 80x92, art 44 / 64, sticker 40 / 56 | word box 18 / 24 high, 16 / 20 px, last line of the box | filled outlined sticker | none, sticker | `Config.Doors.Phone`, `Door.luau` |
| Big doors (Gift, Goals) | 72x86 / 104x124, art 62 / 88, sticker 56 / 80 | word box 20 / 26, 20 / 26 px | sticker | none | `Config.Doors` |
| Primary door Spin! (becomes Claw!) | 108x122 / 150x164, art 90 / 128, sticker 56 / 74, ring r 40 / 54, 10 dashes | word box 22 / 28, 20 / 26 px | sticker 56 | dash ring, meter tag 24 high on the art | `Config.Doors`, `Door.luau` |
Differences the new door makes, and why:
1. The word changes from "Spin!" to "Claw!". Both have five letters, so the door keeps its width and the shared baseline.
2. The sticker is a claw head gripping a coral capsule, not a wheel. It fills the same 56 px sticker box, outline 3 px, so weight matches its siblings.
3. Size, ring, meter tag ("Earn 44" or "Ready!") and position do not change. The door id stays `spin` in code so saved layouts and tests keep working.
4. The window title icon and the Back button use a new line icon `claw` (20 grid, stroke 2.2, which is 0.11 of the square).

## Numbers that must hold
Where possible these live in two pure modules: `ClawTimeline` (the steps, the flash times, `stateAt`) and `ClawLayout` (the rects). A Lune spec asserts them.
1. Claw steps are 0.6, 0.55, 0.3, 0.65, 0.35, 0.35, 0.45 s, sum 3.25 s (tolerance 0.001). Fast perk (x0.6) shortens the claw steps only. Usable Done = steps + Legendary extra + 0.5 s guard: Common, Rare, Epic 3.75 s (limit 5.0). Legendary 5.35 s (limit 6.5). Steps are equal length for all rarities.
2. Flash: number of peaks equals `FlashPulses` (1, 1, 2, 3), peaks are at least 0.34 s apart (at most 3 a second), peak alpha at most 0.5, the flash rect equals the claw window rect, flash colour is the rarity colour, never white. White area (the capsule core) is at most 15 percent of the claw box.
3. The claw box is a square with side 200 (phone landscape), 280 (portrait), 440 (wide). Box and column are one group, centred: left margin equals right margin (24 px on landscape and wide, panel padding 12 plus clear 12).
4. Skip is 44 px tall (52 on wide), half the column wide, right-aligned in the column, hidden before 1.0 s, 12 px under the prize strip. On phone landscape its right edge is at most 100 px from the screen edge, and its centre is in the lower-right quarter of the screen. It is not bound to Space.
5. Card and buttons: card to buttons 12 px, button to button 8 px, buttons 44 px (52 wide) tall, all text at least 16 px, every `TextBounds` inside its box.
6. The pile has 12 capsules that render the same. Exactly one capsule is lit. Lit capsule shows 1 to 4 pips equal to the rarity.
7. Glyph centring: the X cross, the Skip icon with its word, the claw icon in the title tab and the lock badge are centred in their shapes within 1 px. The lock badge is 24 px.
8. The Close X is disabled (greyed) from the start of the claw steps to the card, enabled at the card, 44 px, top-right, `inset = 0` in the padded content.
9. Instances: at most 220 in the claw box at the peak of the burst, confetti pool at most 56, no instance created per frame, nothing animating when the card is idle.
10. HUD: the Claw! door is 108x122 phone and 150x164 tablet, the word sits on the baseline shared with Gift and Goals.

## Layout
Panel facts come from `WheelLayout.spinPanel` (the window takes the size of its content). The claw box takes the old wheel rect. The view has three regions: header (tilted tab, ticket stub, red X), the claw box (hero), and a column (prize strip with Skip while the claw runs, then the card with Done and Claws).

Phone landscape 750x381 (safe area 750x323), reveal:
- Panel 594x288 at screen (78, 75). Header: X 44x44 at (538, 12), stub 112x36 at (418, 16), tab at (14, 16) 38 high.
- Claw box 200x200 at (24, 64). Column 330x200 at (240, 64). Gap 16.
- Playing: prize strip of 4 chips (56 wide, disc 48, percent 16 px) at column y 38 to 106. Skip 161x44 at column (169, 118).
- Card: card 330x110 at column y 17, buttons at column y 139: Done 161x44 at x 0 (primary coral), Claws 161x44 at x 169 (quiet, back icon).
- Card contents: tilted rarity ribbon (24 high, pips beside the word), item name (26 px, 32 high), shelf line (20 px, 24 high). A perk line adds 32 px, and the block is then 198 of 200 px high, which still fits.

Phone portrait 401x778 (safe area 401x720): panel 385x590 at (8, 123). Box 280 at (52, 64). Column 345 wide at (20, 360): card 110 high, Claws 345x44 at y 482, Done 345x44 at y 534 (stacked, Done at the thumb). Skip 168x44 right-aligned under the strip.

Tablet 1024x768 and desktop 1920x1080 (both wide mode): panel 864x528 (centred). Box 440 at (24, 64). Column 360 wide at (480, 64). Card 154 high (ribbon 32, name 48 px in 56, shelf 26 px in 34), buttons 176x52. The block is 218 of 440 px, centred, so 111 px above and below. Skip 176x52. Panel does not grow on 1920 (existing cap).

List screen (`Prize Claws`, "Claws" when narrow): four cabinet cards side by side on landscape and wide, stacked and scrolling on portrait.
- Phone landscape: panel 734x291, body 710x215. Card 171.5x198, gap 8. Inside (pad 8): name row 24 (18 px), 6, a 100 px block with the cabinet art 72x92 on the left and on the right the micro cost stub 75.5x28 over a 2x2 grid of 32 px prize pictures with pips (percent is behind Odds, as today), 8, then Play 83.5x44 and Odds 64x44.
- Portrait: card 361x168, art 92, name 16 px, stub 88x30, four chips 50 wide with percent 16 px, Play and Odds (90). The fourth card shows 84 px, which tells the player to scroll (same as today).
- Wide: panel 960x640, card 228x440: art 208 high (163 wide), name 20 px in 28, cost stub 88x30 centred under it, four chips 46 wide with percent 20 px, Play 116x52 and Odds 88x52.
- The cost stub moves from beside the name to under it on wide, because "Super Epic Claw" is wider than the 116 px left beside a stub.
- Name sizes: 18 landscape, 16 portrait, 20 wide, one size per device so siblings match.
- Season card: art is an empty cabinet at 50 percent with a 60 percent veil over art and chips and a 24 px lock badge on the art corner. The Play slot says "Coming soon" on two 16 px lines in a disabled face. Odds works.

## Layout map
| Region | Anchor | Size (landscape) | Parent | Min gap | Built with |
| --- | --- | --- | --- | --- | --- |
| Panel | centre of safe area | 594x288 | gui | 8 to edges | `UI.window` |
| Header | top | 570x44 | panel | 8 to body | `UI.titleTab`, stub, `UI.closeButton` (inset 0) |
| Body | under header | 570x212 | panel | 12 pad | `UIPadding` 12 |
| ClawBox | left of the group | 200x200 | body | 16 to column | `UIListLayout` horizontal, `UIAspectRatioConstraint` 1 |
| Column | right of the group | 330x200 | body | 16 | `UIListLayout` vertical, centred |
| Strip | column top group | 248x68 | column | 12 to Skip | `UIListLayout` horizontal, gap 8 |
| Skip | column, right | 161x44 | column | 12 | `UI.chunkyButton` quiet, inside a row frame (no free offset) |
| Card | column | 330x110 | column | 12 to buttons | `UIListLayout` vertical (ribbon, name, shelf), `UIPadding` 12 |
| Buttons | column bottom | 330x44 | column | 8 between | `UIListLayout` horizontal, `UIFlexItem` half and half |
Free offsets are used only inside one art object: the cabinet (bulbs, rail, pile, claw), a capsule (halves, pips, halo), the burst. The strip and the card replace each other in the same column (the strip is hidden when the card shows).

Intended overlaps (declare `IntendedOverlap`):
| Layer | Covers | Why | String |
| --- | --- | --- | --- |
| Pips on a chip | the chip disc edge | rarity as a count | "pips badge on the chip corner" |
| Lock badge | the shut cabinet art corner | state badge | "lock badge on the pie corner" (existing string) |
| Pips over the lit capsule | the claw window | rarity as a count, not colour only | "rarity pips over the lit capsule" |
| Burst and flash | the claw window only | reveal juice, never the column | "reveal burst over the claw box" |
| Card scale pop | its own rect | 0.85 to 1.0 pop | "card pop" |
| Rarity ribbon | the card top edge | tilted tag at -3 degrees | "tilted tag on the card" |
| Title tab | the panel edge | the title is an object | existing `UI.titleTab` string |
| Meter tag on the door | the door art lower edge | existing | existing |
| Drawn icon bars | each other | one shape | existing |

No-overlap check (states x devices, arithmetic):
| State | Landscape | Portrait | Wide |
| --- | --- | --- | --- |
| Playing (box, strip, Skip) | box 24..224, column 240..570, gap 16 ok. Strip 102..170, Skip 182..226 (panel y), gap 12 ok. Bottom 226 < 276 ok | box 64..344, column y 360, gap 16. Strip 405..477, Skip 489..533 < 578 ok | box 64..504, strip 204..300, Skip 312..364 < 504 ok |
| Card | card 81..191, buttons 203..247, gap 12 ok, bottom 247 < 276 | card 360..470, Claws 482..526, Done 534..578, gaps 12 and 8 ok | card 175..329, buttons 341..393 < 504 ok |
| Duplicate | same rects; the refund stub 88x24 sits in the shelf row (24 high), 8 right of "Duplicate" | same | stub 88x30 in the 34 row |
| Reduced motion | same as card | same | same |
| Long item name | one line, `TextScaled` 20 min to 26 max, `TextTruncate` | same | min 24 max 48 |
| Big number (+1,250 refund) | "+1,250" is 6 characters at 16 px, about 53 px, stub 88 wide with the coin 24: fits | same | same |

## Spacing and centring
Margins 12 round the panel. Gap 16 between box and column. Gap 12 between strip and Skip and between card and buttons. Gap 8 between buttons and between chips. Cabinet padding 8, 4 inside a chip. Container and content are equal centres: group left margin 24 equals right margin 24 on landscape and wide. The column block (card and buttons, or strip and Skip) is centred in the 200 px column on landscape, so 17 px above and below. I cut the pet art from the card: it made a second pet beside the one in the claw box and left the wide column too full. I added the strip while the claw runs so the column is never empty. Wide column keeps 111 px above and below the block: this is calm, not a gap, because the card ribbon, name and buttons are large type.

## States
| State | Looks like | Says |
| --- | --- | --- |
| List default | four cabinet cards in tier looks | cost, "Play", "Odds" |
| Loading (after Play, before the server answers) | the Play button shows the drawn spinner (`UI.setButtonState loading`). The window is still the list | nothing |
| Animating | claw box, strip, X greyed, Skip from 1.0 s | Skip |
| Card | pet in the box, ribbon, name, shelf, Done, Claws | rarity word, name, "Pets 14/58" |
| Duplicate | same card; shelf row shows "Duplicate" and a "+25" stub. The refund flies to the header stub (`UI.flyTickets`) | "Duplicate" |
| Error (server refused) | the list stays; Play returns to default; one toast | "Need 50 tickets" (proposal: keep the current text if one exists) |
| Disabled Play (not enough tickets) | Play in the disabled face (`UI.setButtonState`), cost stub still shows the price | cost number |
| Locked season | see List screen | "Coming soon" |
| Reduced motion | one still frame 0.8 s, then the card | none |
| Empty | not applicable (the list always has four cabinets) | none |

## Dismissal
The X is on the list and on the reveal (`UI.closeButton`, 44 px, top-right, inset 0). Exceptions: the X is disabled from the first claw step to the card (a reward is being settled), as the wheel does today with `UI.setArcadeEnabled`. Skip is not a close. At the card the X does what Done does (closes). Back ("Claws") returns to the list.

## Storyboard (the table the build follows)
Times are seconds from the moment the server result arrives. Design grid 200x200 (one unit is box/200 px). Capsule diameter 28. Rest: claw x 100, hub y 52, rail y 30. The pick is any capsule of the top row (x 71, 100 or 129, y 113), chosen at random for looks only. The prize is already decided.
| # | t start | t end | What moves | Easing | Sound | On screen |
| --- | --- | --- | --- | --- | --- | --- |
| 0 | -0.15 | 0 | Play button press pop (0.94 over 0.08 s). Window swaps to the claw view | Quad Out | existing tap | box at rest, strip |
| 1 Move | 0.00 | 0.60 | claw x 100 to the pick x. Prongs open 12 to 34 degrees from 0.15 s | Quad InOut, prongs Quad Out | none | pile, claw |
| 2 Drop | 0.60 | 1.15 | hub y 52 to pick y - 22 (91). Cable grows. No bounce, no sway | Quad Out | none | |
| 3 Grab | 1.15 | 1.45 | prongs close 34 to 4 degrees by 1.40 s (Quad In). At contact (1.30 s) hub squashes to 0.9 tall and 1.07 wide, capsule to 0.92 tall, back in 0.12 s | Quad In, squash bump | BrickPop at 1.28 | |
| 4 Lift | 1.45 | 2.10 | hub y 91 to 52 with the capsule. Hub stretches 1.06 tall at 1.50 s. From 1.55 s the dome lights inside in the rarity colour (0.4 s). Halo grows. Pips show | Sine InOut, light Quad Out | none | lit capsule |
| 5 Carry | 2.10 | 2.45 | capsule x to 100, y 74 to 92, scale 1 to 1.9 ("to the front"). Pile dims to 50 percent. Claw dims to 60 percent and opens from 2.33 s | Quad InOut | none | |
| 6 Crack | 2.45 | 2.80 | 2.45 to 2.57 anticipation: capsule squashes wide (1.09) and flat (0.90), core light swells. 2.57 flash 1. 2.57 to 2.80 halves part (top up 18 units, bottom down 12) and fade | Quad Out, Back Out on the squash release | BrickPop at 2.57 | halves, core |
| 7 Pop | 2.80 | 3.25 | pet scale 0.25 to 1.0 with overshoot, y 104 to 96. Ring shock, confetti, pad glow, bulbs turn rarity colour. Epic flash 2 at 3.02 s | Back Out | Collect at 2.80 | pet, burst |
| 8 Card | 3.25 | 3.50 | card pops 0.85 to 1.0 (alpha 0 to 1). Strip and Skip go. X enables | Back Out 0.25 s | none | card |
| 9 Armed | 3.50 | 3.75 | Done and Claws wear the disabled face for 0.5 s (from 3.25), then the default face | step | none | Done armed at 3.75 |
Legendary variant: steps 1 to 6 are the same. Then the extra 1.6 s (2.80 to 4.40): gold rays (10) fade in over 0.35 s and turn 24 degrees a second, the core grows to 1.5 times, 12 gold sparks fly inward (anticipation), 16 sparks leave at 2.80 s, flash 2 at 3.35 s. Then the pop (4.40 to 4.85) with 40 confetti pieces and flash 3 at 4.40 s. Card at 4.85 s, Done armed at 5.35 s. Sound: LevelUp at 2.80 s, Collect at 4.40 s. The extra starts only after the capsule has shown gold (it lit at 1.55 s, 1.25 s earlier).
Skip: shows at 1.0 s (fade 0.15 s). One tap jumps to the card state at once: no travel, flash or confetti, pet standing, bulbs in rarity colour, sound Collect once. The same result. Card buttons arm 0.5 s after the card shows.
Reduced motion (`UI.reducedMotion()`): one still frame (claw holding the lit capsule, pips shown) for `HoldSeconds` = 0.8 s, then the card with no pop. No travel, no crack, no flash, no confetti, no ray turn, no count-up. Skip is never shown (0.8 s is under 1.0 s).
Pile fairness: all 12 capsules use one drawing. Nothing else lights. The claw never swings back, never slips, never wobbles and always lifts the capsule it grabbed.

## Feedback map
| Trigger | Visual | Sound (`Sfx.play`) | Motion and timing | Reduced motion |
| --- | --- | --- | --- | --- |
| Tap Play | press pop 0.94, loading spinner on the button | existing button tap | 0.08 s | no pop, spinner stays |
| Result arrives | window swaps to the claw view | none | cut, then step 1 | cut |
| Grab | prongs close, squash | BrickPop (stand-in) | 0.12 s squash | none |
| Light-up | dome lights, halo, pips | none (open: a soft chime) | 0.4 s | still frame already lit |
| Crack | squash, halves part, flash | BrickPop (stand-in) | 0.35 s | none |
| Pop | pet, ring, confetti, pad | Collect (stand-in) | 0.45 s | pet appears at once |
| Legendary extra | gold rays, sparks, 3 flashes | LevelUp (stand-in) | 1.6 s | none |
| Card shows | card pop | none | 0.25 s Back Out | no pop |
| Tap Skip | goes to the card at once | Collect | within 0.1 s | not shown |
| Tap Done | window closes (about 0.15 s) | existing tap | Quad Out | closes |
| Tap Claws | list opens | existing tap | 0.15 s | cut |
| Tap X while greyed | nothing happens (no sound, no shake) | none | none | none |
| Tap X on the card | window closes | existing X sound | 0.15 s | closes |
| Duplicate refund | tickets fly to the header stub, stub counts up 0.4 s | Collect | 0.3 s delay then the fly | stub changes at once |
Open sound question: the library has only a few ids (`BrickPop`, `Collect`, `Point`, `LevelUp`). A motor whirr for steps 1 and 4 does not exist. I keep the move and lift silent, which also keeps the claw from sounding like a near miss. Ask the PO if a Pro Sound Effects whirr should be approved.

## Reward moment
Anticipation: the claw runs and the capsule lights (1.55 s). Payoff: the crack and pop. Next goal: the shelf line "Pets 14/58" is the next goal for a new prize, and "Duplicate +25" gives the refund for a duplicate. No play-again button, no shop link, no countdown. Proportion: Common has 1 flash and 8 pieces, Legendary has 3 flashes and 40 pieces (the existing `Config.WheelSpin.Burst`).

## Copy (exact strings)
| Where | String |
| --- | --- |
| Window title (list) | "Prize Claws" (narrow: "Claws") |
| Cabinet names | "Basic Claw", "Epic Claw", "Super Epic Claw", "Season 1 Claw" |
| Buttons | "Play", "Odds", "Skip", "Done", "Claws" (back, with the back icon), "Coming soon" (two lines) |
| Odds screen title | "Prizes & odds" (unchanged) |
| Rarity words | "Common", "Rare", "Epic", "Legendary" |
| Shelf line | "Pets 14/58" (kind words as today: Pets, Hats, Backs, Moves, Emotes) |
| Duplicate | "Duplicate" and a stub "+25" |
| HUD door | "Claw!" (the meter tag stays "Earn 44" or "Ready!") |
| Error toast | "Need 50 tickets" (proposal) |
The words "gacha" and "capsule" never show. The reveal has no other words.

## Text budget
| Surface | Words visible (not counting names and numbers) | Limit | What replaced the rest |
| --- | --- | --- | --- |
| HUD at rest | 7, one per door | one per door | the claw sticker says what it is |
| List | Prize Claws (2), Play x3, Coming soon (2), Odds x4 = 11 | 20 | cabinet pictures, prize pictures, pips |
| Claw view | 1 (Skip, from 1.0 s) | 20 | the claw is the demonstration |
| Card | 4 (rarity, Pets or Duplicate, Done, Claws) | 20 | the pet and the burst |
| Toast | 3 ("Need 50 tickets") | 6 | none |
Text sizes per surface: at most 3 (list: name 18/16/20, button 24, chip 16/20; card: 26, 20, 18). No sentence anywhere.

## Immersion
Hero: the claw box, a cabinet window with a rail, a pile of 12 capsules and a steel claw. Information is in the world first: the claw box shows the grab, the light and the pet, the card only names it. Covering the words still tells the story (a claw, a lit capsule, a pet pops out). Arcade materials: neon tube trim in the tier colour, marquee bulbs (static, they turn rarity colour once at the pop), glass with a gloss streak, a dark floor. Tier looks: Basic chrome, Epic pink, Super Epic double gold and pink. Season 1: cyan thin line and violet shell. Moves only on events. Nothing moves when idle.

## Checks
Accessibility and no-chat: pass. Rarity is colour, pips and a word. Reduced motion version exists. No audio is needed to read it. No chat. Flash at most 3 a second, inside the box, not white.
Ethics (my reading of the spec and `player-motivation`; I did not load the skill): pass. Odds shown before every play. No near miss, slip, fake drop or wobble. The same time for every rarity until the Legendary extra, which starts after the gold has shown. No play-again, no shop link, no countdown, no "limited" or "new" tags. Duplicate refund shown plainly. Server result decided before the animation.

Usability and consistency rubric:
| # | Answer |
| --- | --- |
| U1 | Pass. A claw, a capsule, a pet: clear in 3 s. |
| U2 | Pass. One primary (coral Play on the list, coral Done on the card). Odds violet, Claws quiet, X red. |
| U3 | Pass. Every button has a word or the X icon. "Coming soon" says why. |
| U4 | Pass. 44 px (52 wide), 8 px apart. Skip and Done are bottom right. |
| U5 | Pass. The no-overlap table. Panel fits 288 of 323. |
| U6 | Pass. Press pop 0.08 s, loading spinner, disabled face, Skip within 0.1 s. |
| U7 | Pass. States table. |
| U8 | Pass. X, Claws and Done always lead out, except the greyed X while the claw runs (3.75 s at most, Skip after 1.0 s). |
| U9 | Pass. 11 words on the list, 4 on the card. |
| U10 | Pass. Cost stub, percent, "+25" at 16 px or more. |
| U11 | Pass. Cost on the cabinet, odds one tap away on landscape and shown on portrait and wide. |
| U12 | Pass with note. Play spends tickets without a second prompt. This matches the wheel today. Ask the PO if a confirm is wanted. |
| S1 | Tokens only (see New tokens). |
| S2 | `UI.window`, `UI.titleTab`, `UI.chunkyButton`, `UI.closeButton`, stub, `UI.rays`, `UI.flyTickets`. |
| S3 | Matches `src/client/WheelMenu.luau` list and reveal and `Results.luau`: same window, tab, stub, X, button rows, card. |
| S4 | No emoji, no default font, drawn icons only. |
| S5 | Neon trim, bezel, glow, one hero. |
| S6 | `Sfx` names, press pop, reward pop, reduced motion. |
| S7 | Ink text on the rarity ribbon is above 4.9:1 on all four colours. Light text on dark panels. |
| S8 | An art director would ship it after the render is checked (see Quality score). |

## Quality score (self-scored from code and numbers, not from a render)
| # | Line | Score | Note |
| --- | --- | --- | --- |
| 1 | Clarity | 4 | one hero, one action per state |
| 2 | Feedback | 4 | all states; the sound set is small |
| 3 | Reward moments | 4 | proportionate; next goal only on new items |
| 4 | Visual appeal and consistency | 4 | needs a render check against the siblings |
| 5 | Motivation without manipulation | 4 | no loss framing; the fixed timing hides nothing |
| 6 | Mobile and access | 4 | centred by construction; Skip near the jump zone, see risk 3 |
| 7 | Polish and cost | 4 | instance budget 220, pooled confetti |
| 8 | Immersion | 4 | world first, panel second |
| 9 | Text load | 5 | 4 words on the card |
| 10 | Fun and delight | 4 | squash and stretch, light-up, burst. A 10 year old wants to tap Play to watch the claw grab |
Total 41 of 50. Nothing under 4. The honest limit: no render yet.

## How each visual is drawn
| Visual | Built with | Notes |
| --- | --- | --- |
| Cabinet window (reveal) | `UI.make` frames: body (UICorner 14, UIStroke tier trim, a second inner stroke frame for Super Epic), window frame with a vertical `UIGradient`, floor, rail, 9 bulbs (Frame + UICorner 999) | no PNG |
| Capsule | function `ClawArt.capsule(parent, size, tier)`: bottom half and top dome are each a `ClipsDescendants` frame (unrotated) holding one circle (UICorner 999, UIStroke 2), a seam band, a gloss pill | halves never rotate: they move apart, because clipping fails on rotated frames. About 12 instances each |
| Capsule light | a rarity-colour disc in the dome clip, `BackgroundTransparency` 1 to 0.1, a white core disc, and a halo of three stacked discs (transparency 0.75, 0.85, 0.92) | Roblox `UIGradient` is linear only, so the build uses stacked discs. The mockup shows smooth radial glows: accepted difference |
| Claw head, open and closed | hub frame (Steel gradient, outline, tier stripe), cable frame (its height is tweened), a darker back prong, two front prongs. Each front prong is a transparent square "hinge holder" centred on the hinge; its `Rotation` is tweened (open 34, closed 4) and it holds three rotated bars (arm, bow, hook) | the holder pattern gives a hinge, because rotation pivots on the centre |
| Pile | 12 capsules from the same function, static | 12 x 12 = 144 instances, fine for a modal that shows for 4 s. Cap total at 220 |
| Flash | one window-size frame, rarity colour, `BackgroundTransparency` 1 to 0.6 to 1 (0.3 s) with its own `UICorner 8` | not full screen, not white |
| Rays | `UI.rays`, extended with `count`, `turnSeconds` options (new) | only Legendary |
| Confetti | pooled `Frame` pieces (square, strip, disc via UICorner; a star is two squares, one rotated 45) in rarity colour, a light tint, a dark tint and white | the same formula as `ClawTimeline` (position by time). Pool 56, destroyed at 1.3 s |
| Pet | the item art through `UI.itemArt` (preloaded during steps 1 to 5, as `WheelMenu.itemDisc` does) | any prize kind: hats and backs also pop out |
| List cabinet front | `ClawArt.cabinet(parent, tier, height, shut)`: body, bulbs, window, 12 mini capsules, claw, control deck (stick and two buttons), chute | no PNG |
| HUD claw icon and title icon | `DrawnIcons.claw` from 9 bars: cable 1, hub 1, centre prong 1, and per side arm, bow, hook | stroke 2.2 of 20 |
| HUD door sticker | `Door.luau` art: hub, two prong bars, a coral capsule (circle, dome clip, seam), a gold spark | 56 px sticker box, outline 3 px |
No PNG and no asset upload is needed. One optional upgrade: a single soft circle PNG for glows.

## New tokens and components (the main session adds them)
- `src/shared/Config.luau`: `Config.ClawReveal = { Move=0.6, Drop=0.55, Grab=0.3, Lift=0.65, Carry=0.35, Crack=0.35, Pop=0.45, LegendaryExtraSeconds=1.6, SkipAfterSeconds=1.0, HoldSeconds=0.8, FlashPulses={Common=1,Rare=1,Epic=2,Legendary=3}, FlashPeak={Common=0.28,Rare=0.34,Epic=0.40,Legendary=0.45}, FlashMinGap=0.34 }`. `RevealGuardSeconds` stays in `Config.WheelSpin` or moves with it. `Config.Doors.Words.spin = "Claw!"`. Wheel names become the four claw names.
- `src/shared/ClawTimeline.luau` (pure): `plan(rarity, fast)`, `flashTimes`, `stateAt`. Spec: sums, Legendary 5.35, pulse gaps, equal steps.
- `src/shared/ClawLayout.luau` (pure): the rects above, per device, with the intended-overlap list. Spec: no overlaps, centring, tap sizes, Skip rect.
- `src/client/ClawArt.luau`: capsule, claw, cabinet, confetti pool.
- `src/client/ClawMenu.luau` replaces `WheelMenu.luau` (keep the host API: `register`, `close`, `setBusy`, `openWheels` becomes `openClaws`).
- `src/client/DrawnIcons.luau`: kinds `claw` and `skip` (a double chevron). `Icons.luau`: `claw = { drawn = "claw" }`.
- `src/client/UI.luau`: `UI.ClawTier = { basic, epic, super, season }` with `trim`, `trim2`, `shell`, `seam`, `bulb`, all from `VenuePalette` tokens (Steel, Chain, Magenta, Gold, GoldDeep, Cyan, Violet, Ink). `UI.rays` options. `UI.PlaceColors.Claw = Pink` (alias of `Wheel`). No new palette tokens.
- `Door.luau` and `Doors.luau`: swap the wheel art for the claw sticker. Keep the ring, tag, halo and the door id.
- Tests: `clawtimeline.spec`, `clawlayout.spec`, `iconweight.spec` (the claw icon), `siblingparity.spec` (the Claw! door).

## Acceptance criteria [ui]
Measure on phone landscape 750x381, portrait 401x778, tablet 1024x768 and desktop 1920x1080 with `measure-ui.luau` and `overlap-audit.luau`.
- [ ] [ui] Claw step table, totals and the Legendary total match numbers 1 and 2 (Lune spec on `ClawTimeline`).
- [ ] [ui] Frames of the reveal at 0, 0.6, 1.15, 1.31, 1.8, 2.45, 2.57, 2.68, 3.0, 3.25 s match the storyboard (reviewer compare with the mockup render).
- [ ] [ui] The claw never misses: in 20 recorded plays the grabbed capsule is always lifted, the pile capsules never light, no wobble.
- [ ] [ui] Pile has 12 equal capsules. Only one is lit. Pips equal the rarity.
- [ ] [ui] Flash: peak count equals `FlashPulses`, gap at least 0.34 s, never white, never outside the claw box, on all four rarities (frame record at 15 fps, `playtest-rig`).
- [ ] [ui] Skip appears at 1.0 s (plus or minus 0.1), is 44 px (52 wide), right-aligned in the column, within 0.1 s of tap goes to the card, is not on Space. Its right edge is at most 100 px from the screen edge on landscape.
- [ ] [ui] Done and Claws ignore taps for 0.5 s after the card shows and show the disabled face in that time.
- [ ] [ui] X is greyed during the claw steps and works at the card. All other buttons are 44 px or more, 8 px apart, text 16 px or more.
- [ ] [ui] Reduced motion: one still frame for 0.8 s then the card. No tween, no confetti, no flash (check with `UI.reducedMotion()` set).
- [ ] [ui] Duplicate card shows "Duplicate" and the refund stub, the refund flies to the header stub.
- [ ] [ui] Season card shows "Coming soon" on two lines, the lock badge, the empty cabinet, and Odds still opens the list.
- [ ] [ui] No overlap outside the intended list, on every state and device (`overlap-audit.luau`). No clipped text. Glyphs centred within 1 px (X, Skip, claw icon, lock).
- [ ] [ui] Instance count in the claw view at most 220. Nothing animates when the card is idle. Tweens are cleaned up when the window closes.
- [ ] [ui] HUD: the Claw! door is 108x122 (150x164 tablet) with the word on the shared baseline. The claw icon fills at least 60 percent of its square and its stroke is at least 0.09 of it.
- [ ] [ui] "Gacha" is not in any string.

## Conflicts with the spec, risks and questions
1. Card art: the spec lists the pet on the card. I keep the pet in the claw box next to the card and give the card text only. A second pet duplicated the hero and the wide column was too full. Easy to reverse if the PO wants it.
2. Season colour: the spec makes Epic pink (Magenta). `UI.Colors.Season` is also Magenta. I propose Season 1 as a cyan thin line with a violet shell. Cyan is allowed as a thin glow line.
3. Skip and the jump button: on landscape Skip ends 102 px from the screen edge, close to the touch jump button. Check `Config.ArcadeHud.Jump` at build. If it touches, move Skip to the left half of the column.
4. Shell and light colours: gold Super Epic shell and grey Basic shell are close to Legendary gold and Common grey. I darken the shells (Chain, GoldDeep mixed 25 percent with Ink). The light has a white core and a halo, and pips repeat the rarity.
5. Legendary order: the spec puts "1.6 s after the crack" and a 0.45 s pop inside the 3.25 s. I put the extra between the crack and the pop. If the PO means the extra comes after the pop, the pet would stand for 1.6 s before the card.
6. `HoldSeconds` has no value in the spec. The old wheel value is 0.15 s, too short to read a still frame. I propose 0.8 s.
7. Percent on landscape list chips: the spec says "percents per rarity". Phone landscape has no room (four cabinets in 710 px, `chipPercent` is false there since 2026-11-18). Percent shows on portrait and wide, and always on the Odds list. The odds list stays one tap away.
8. Prize kinds: wheel prizes include hats, backs, moves and emotes, not only pets. The pop shows the item art for any kind.
9. Sounds: only `BrickPop`, `Collect`, `Point`, `LevelUp` exist in the approved set. No whirr (open question for the PO). I also suggest a soft light-on chime at 1.55 s.
10. Wide panel: at 1920x1080 the panel stays 864x528 (45 percent of the width), the existing cap. Open question: scale the window 1.25 times above 1400 px?
11. Door word: I recommend "Claw!" over "Prizes". It says what the door does in a child's words and keeps the width of "Spin!". A "Prizes" door would not show the new machine.
12. Mockup differences accepted: radial glows (build uses stacked discs), SVG strokes (build uses `UIStroke`), HTML text outline (build uses `UI.cartoonText`), simple stand-in stickers for the sibling doors, one generic pet art with a hue shift (build uses item art).
13. Venue note (slice C, not my scope): six claw cabinets and a hero claw in the Prize Hall use the `prizeHall` look (coral, peach and honey neon, warm spot light, neon plate signs) and the same tier trims as the menu (chrome, pink, double gold and pink). The old 3D prop `clawMachine` in `Venue.luau` is a grey and pink stand-in. Its colours do not follow the map.

## Mockup
`docs/ui/claw-machine.html`. Use the bar to play, scrub and change tier, prize, device, duplicate and reduced motion. It also shows the storyboard, the Legendary variant, the rarity tells, the tier looks, the reveal and list screens on four devices, the Skip, duplicate, reduced-motion and season states, the HUD with the Claw! door and the icon sheet. Add `#solo=reveal&dev=short&tier=epic&r=Epic&t=3.6` (or `solo=list`, `solo=hud`, `dev=w1024`, `dev=w1920`, `dev=narrow`) to the address to show one frame at native pixels for `docs/ui/claw-machine-mockup-<device>.png`.
