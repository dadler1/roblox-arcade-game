## UI brief: HUD and menu overhaul, pass 2 ("The ticket booth": less text, more arcade)
Card: HUD pack (`docs/cards/hud-overhaul.md`), HUD2-HUD7 plus new KIT2 and ICON1, and COPY1 for game-designer · Trends brief: current (last run 2026-11-01, review by 2026-12-31)

Devices, all in safe-area coordinates: **PL** phone landscape 750x381 (750x323 safe; this is the layout that binds), **PP** phone portrait 401x778 (401x720 safe, assuming a 58 px top inset), **T** tablet 1375x1032 (1375x974 safe). Pass 1 of this brief, in git history, fixed collisions and tap targets. This pass fixes what Daniel saw: "too text heavy and doesn't really immerse the user at all."

**Player goal & moment.** A 9-15 player with a phone held sideways, often with no chat. In the next 10 seconds they want to know: how many tickets do I have, how close is my next spin, where do I go to show off what I won, and did that match pay? They should get all of it from pictures and numbers: a gold arcade ticket with a number, a ring of bulbs that fills toward the wheel, round arcade buttons, and tickets that fly out of the results card into their counter. When they open a menu, they should feel they've walked up to an arcade object (a prize wheel, a mirror, a snack-bar menu board, a row of cabinets), not opened a web form.

**Art-director critique of today** (the four screenshots and the `Menus.luau` code):
- **HUD row (PL, PP, T):** eight surfaces in the same material, a dark rounded slab with a thin stroke. The ticket counter, Goals, Mog, the four dock cells and the hint all have the same visual weight, so nothing leads. The ticket is a red emoji, not our gold. "✨ Mog" is a word on a grey card. The dock icons are emoji, and the wrong metaphors at that: 🎡 is a Ferris wheel, not a prize wheel, and 👤 reads as "account settings", not "dress up". On the tablet, "Spin! / Customize / Emotes / How to Play" are 16-18 px words on 148x52 grey cards, which is the anti-pattern exactly. The CAS button says "Sprint". It reads as a web dashboard floating over a 3D arcade.
- **Quest board (world):** the right idea, because it is information in the world, but it is drawn as a flat slab under a plain yellow light bar, with web-list rows. In the screenshot an **empty dark plate floats above it** (about x 560-1005, y 126-181 at that capture size). It is probably an empty `FirstHint` or toast frame; ui-reviewer should identify it.
- **Prize Wheels:** a prize-wheel menu with **no wheel in it**. It is three grey rows of text and odds.
- **Spin reveal:** the wheel is the hero, but on PL (`short`) the code hides the wheel entirely, so on the device that binds, the hero vanishes. The wedges are grey on grey.
- **Customize:** text headers ("Pets", "Hats", "Back items"…) over the same grey tile for every item. You never see yourself wearing anything.
- **Emotes:** a grid of **text-only** buttons with item names.
- **Snack Bar:** a 12-word instruction line, emoji as art, "Snack · 3 uses" and "Buy · 8 🎟" on every row, and a red "Need N more tickets", which reads as failure.
- **How to Play:** text buttons with a second line of location text. Each guide runs to **110-140 words** of paragraphs.
- **Shop:** two text rows and a 25-word footer. Calm is right here, but it's flat.
- **Results card:** the payout number is good. The note "You can spin a prize wheel! Tap Spin!" explains a reward instead of showing it.
- **Quest panel and toasts:** they have visuals on every row (good). The panel runs 24 words, and the "All done" card 9.

**Trend & benchmark.**
- *Trends that changed the design* (`docs/trends.md`):
  - **Chat needs an age check (H, 2026-01-07).** Every cue on every surface is an icon, a number, a bulb or motion. The text budget in this brief is the hard form of that trend.
  - **First-minute bounce is scored in two bands (H, 2026-06-15).** The first 60 seconds must read with no reading at all. That's why the HUD at rest carries 0 words on phones, and why the dock has real, legible icons (ICON1).
  - **Readable in 3 s on a phone-recorded screen (ui-designer guidance).** The ticket-fly payoff and the reveal's ray burst are clip beats.
- *Trend ignored on purpose:* daily-loop and streak widgets (Test, no evidence). The HUD has no streak, timer or "come back" badge.
- *Benchmarks:*

| Pattern (mechanic) | Source and rating | What it does well | What ours does better or differently |
|---|---|---|---|
| Information drawn **in the world** (on the character, on objects) instead of on an overlay | Carleton study of HUD vs diegetic displays on mobile ([GEM 2015 PDF](https://www.csit.carleton.ca/~rteather/pdfs/GEM2015_HUDs.pdf)) M. Its evidence is mixed: diegetic displays were not worse for performance, and another study found HUDs less disruptive | Immersion with no reading; the world becomes the menu | We go world-first where the world already holds the thing: the quest board, the prize wheel, your own avatar (the Customize "mirror"), and your avatar dancing (Emotes). We keep exactly two persistent numbers on the HUD (tickets, spin meter), because the evidence says a pure diegetic display can be slower |
| Minimal, contextual HUD: little at rest, more when something changes | HUD pattern reference ([gaming-patterns](https://cdn.jsdelivr.net/npm/@hegemonart/get-design-done@1.60.4/reference/domains/gaming-patterns.md)) L, a hypothesis | Calm screen, big moments | We don't fade the HUD out (a 9-year-old needs the doors to stay put). Instead it carries no words, hides fully in games and in menus on phones (C3), and only moves when you earn |
| Earned currency flying into the counter; a single, clear currency | Fly-to-counter exists as a sold Roblox asset ([listing](https://builtbybit.com/resources/currency-popup-ui-system.108494/)) L; currency confusion erodes trust ([PocketGamer.biz, Edd Coates](https://www.pocketgamer.biz/currency-confusion-reduces-player-trust-f2p-edd-coates)) M | Tells you where the reward went, without words | One currency, drawn as a literal arcade ticket. Stubs fly **only for earned tickets** (one stub per 3 tickets, at most 8, so it's proportionate). Spends and purchases change the number quietly, with no fly and no fanfare |
| Real-world redemption arcade: tickets come out of the machine, and a lit prize counter | Physical arcades, no published source: L, a hypothesis | The material itself says "you won" | Our UI materials are those objects: ticket stubs, marquee bulbs, round push buttons, cabinet bezels. The world follow-ups (cabinets that spit tickets, per-player bulbs on the lobby wheel) are listed under New tokens as later venue cards |

**Layout.** One material system, the arcade kit (card **KIT2**). Every surface below uses it:
- **Ticket stub** (`UI.ticketStub`): gold Accent paper with a top-light gradient to `AccentDeep`, OnAccent ink, a dotted perforation, two punched notches (Outline circles) and a 3 px Outline outer stroke. **The only gold object on the HUD.**
- **Arcade push button** (`UI.arcadeButton`): a round cap (PanelLight with a top-light gradient), a 3 px Outline bezel, an inner white rim at 0.7 and a white icon. Neon ring (D1) only for a place you can walk to: the wheel is Pink, the arena Cyan. It sinks on press.
- **Bulbs** (`UI.bulbs`): 5-8 px circles in a row or a ring. Unlit is Ink with a Muted 1 px ring; lit is cream `Text` with a 2 px glow at 0.6, or the panel's trim colour. They are **steady at rest**. They chase once (0.6 s) only on a reward or when a panel opens.
- **Cabinet panel** (`UI.cabinetPanel`, which replaces the look of `Menus.window`): `UI.panel` geometry, `Active = true` (C3), an Ink to Panel vertical gradient, a 3 px Outline stroke plus a 2 px neon or chrome trim (`UI.neonTrim`), and a **marquee title plate** (48 tall, PanelLight, 12 bulbs along its top edge, menu icon 26 at the left, title FredokaOne 26 with a 16 floor; 24 on PL). Close is a 44 px round quiet arcade button, with the optional ticket stub (C3) to its left.
- **Tix** (`UI.mascot`): a ticket character built from frames (body, notches, eyes, mouth), with idle, happy, wow and point moods. It appears in empty states, the All done card, Epic and Legendary reveals and FirstHint. **Never on the shop or on any purchase.**

*Text sizes:* at most three per surface. Panels use 16 (names, legend, fine print), 20 (buttons, rows) and 26 (title). The results card uses 16, 26 and 48. The HUD uses 16, 18 and 28.

**HUD row** (all devices; geometry approved in HUD1 and X2, restyled):

| Part | PL | PP | T | Material and content |
|---|---|---|---|---|
| Ticket counter `TicketButton` | 12,12 168x48 | same | same | Ticket stub: ticket icon 28 (OnAccent) at x 8, number FredokaOne 28 at x 42-128, perforation at x 128 (x 144 without the tear-off), "+" tear-off end x 132-168 (only when `shopOffered()`), notches at the perforation, top and bottom. 0 words |
| Gain tag | x 120-176, y 46-68 | same | same | A small ticket tag hanging off the stub: Panel, 2 px Outline stroke, Good "+6" FredokaOne 18 |
| Goals `GoalsButton` | 188,12 48 round | same | same | Arcade button, star icon 20 (cream) at the top, 3 bulbs (7 px, 3 gap) along the bottom; lit bulbs are Good (approved pips). 0 words |
| Mog `MogButton` | **300,12 48 round** (was 96x48 with "Mog"; x 244 is the daily gift) | same | same | Arcade button, Cyan arena ring, `mog` icon 24. 0 words. The row now ends at x 348, 12 px clear of the chip at 360 |
| Tournament chip | x 360-738 y 12-64 | x 12-389 y 128-180 | x 985-1363 | Approved geometry (HUD4); restyled below |
| Sprint (CAS) | above jump | same | same | `SetImage(Icons.sprint)` with an empty title (needs ICON1; until then the word stays and the PL/PP census is 1, see D7) |

**Dock** (HudLayout geometry unchanged: PL a 2x2 grid of 46 at (12,72), (66,72), (12,126), (66,126); PP a 56 column at x 12-68 ending 190 above the safe bottom; T 148x52 cells):
- PL and PP: each cell **is** a round arcade button of the cell's diameter. Icons: `wheel` (a prize wheel with a pointer, not a Ferris wheel), `hanger` (Customize), `dance` (Emotes), `help`. Icon 20 on PL, 26 on PP.
- **Spin! meter (approved HUD3 rule, new form, D5):** a ring of 10 bulbs on the Spin! cap around the icon (PL radius 17, 5 px bulbs; PP radius 21, 6 px). Each bulb is 5 earned tickets toward the Basic Wheel: lit = `floor(min(spinnable, 50) / 5)`. The icon keeps ≥ 4 px clear of the ring and every bulb stays inside the cap. When it's full, the ring turns Good, chases one lap (0.6 s) and stays Good. There is no repeating pulse.
- T: a 148x52 plate (PanelLight, radius 26) holding a 44 round cap at the left (bulb ring radius 16, icon 18) and a one-word caption (FredokaOne 18). Spin! also shows `38/50` (FredokaOne 16, Muted) at the plate's right. Captions: `Spin!`, `Customize`, `Emotes`, `Help` (D10). That's 4 words, the tablet limit.
- No primary (gold) in the dock. Gold stays on the ticket.

**FirstHint line** (built; restyled in HUD7): a 30 px Tix in "point" mood at the left instead of an empty margin. The bare `×` (`FirstHint.luau` line 123, which the rendering-gotchas list forbids) becomes `UI.arcadeButton` quiet `close`, 44.

**Results card** (C1 approved: on PL x 191-591): 400x290, `UI.cabinetPanel` without a title plate. The neon trim is the game's identity colour (`UI.GameColors`, or WoodRim for board games). 10 bulbs line the top edge. In order:
1. the game name (Muted 16, exempt)
2. the title (FredokaOne 26, Accent; the same size as the buttons, so the card keeps 3 text sizes)
3. the server detail line (16)
4. the **hero**: a big ticket stub 200x72 with "+6" at 48. To its right is a **mini spin meter**, a 56 px wheel icon in a 10-bulb ring (no words).
5. the buttons (26): `Play again` primary and `Leave` quiet (or `OK`).

The note "You can spin a prize wheel! Tap Spin!" is deleted; the meter says it. `BestScores` lines stay (game-designer copy).

**Prize Wheels** (HUD5; cap 560x640; Pink "Wheel" trim): **hero = the three wheels as wheels.**

| Device | Panel / body | Arrangement |
|---|---|---|
| PL | 560x284 / 536x202 | A horizontal carousel of 240-wide wheel cards (gap 10): two full cards and a 36 px peek of the third, so the scroll needs no words. Each card has wheel art 88 (`UI.wheelArt`, static) at the left. At the right: the name FredokaOne 20 (exempt); the odds bar (8 tall, segments sized by %, coloured by `Config.RarityColors`); and the odds legend, one column of 4 lines at 16 px ("Legendary 0.5%" is about 119 px, so 2x2 doesn't fit on phones). Across the bottom, a 44 button row: `Prizes` as an icon-only 44 button (`list` icon, accessible name "Prizes & odds") and Spin primary filling the rest |
| PP | 369x634 / 345x558 | 3 rows of 176: wheel 116 at the left; at the right the name, odds bar, a one-column legend and a button row (`Prizes` with icon and word; Spin primary, the rest) |
| T | 560x640 / 536x564 | 3 rows of 180: wheel 160 at the left, the same parts at the right, with a 2x2 legend |

- Wheels differ by **rim and bulbs only**: Basic has a chrome rim and 8 bulbs, Epic a Pink rim and 12, Super Epic a Pink-and-Accent double rim and 16. Wedges stay uncoloured, as the reveal's rule says: equal slices must never imply odds.
- Odds (D3): each rarity's `"%s %s%%"` part from `oddsText()` is rendered as its own legend line in that rarity's colour (the same names and numbers; only the " · " joiner goes). The bar is decoration on top of the numbers, never instead of them.
- Not affordable: Spin is disabled and reads `Need 12 more 🎟`. Coming soon: disabled `Coming soon`.

**Prizes & odds** (HUD5): **hero = a prize shelf.** Each rarity is a ribbon (rarity colour, its policy string at 20 px), and under it "Each prize: 4.4%" at 16 px over a grid of prize capsules (the restyled `UI.itemTile`: a rarity glow disc behind the art, the name, and 1-4 rarity bulbs along the bottom, so rarity is never colour alone; owned items get a check badge in place of "Owned ✓"). Back is a round quiet arcade button `back` 44 at the plate's left. Spin is pinned as primary. The rounding note and refunds line (fine print, D2) stay word for word at 16 px at the end of the list on PL and PP, and in the footer on T.

**Spin reveal** (HUD5): **the wheel stays on every device.**
- PL: wheel 196 at the left of the body; reveal card at x 212-536: prize art 72 on a rarity glow, the rarity ribbon 16, the name 26, a `New!` tag (or `Duplicate` with a ticket stub "+5"), and the collection count `13/40` (number, `hanger` icon). The button row 44: **`Wear`** primary (D4), `Wheels` secondary (`back` icon), and Close as a round quiet 44.
- PP: wheel 280 at the top, the card overlapping its lower part by 56, the buttons stacked. T: wheel 360, the card under it.
- Emote prizes: `Wear` becomes `Try` (plays the emote once and closes). Animation, hat, pet and back items equip through the existing `Equip` remote.

**Shop** (HUD5; chrome trim, **no bulbs, no Tix, no gold**): two rows of 72. A pack art made from 3 or 6 fanned **white outline** ticket icons (not gold stubs), the pack name (exempt), `+100 tickets` at 16, and Buy as a secondary `R$ 49`. There is no ticket stub in the title. The footer disclosure stays word for word at 16 px (D2). Loading: spinner plus `Loading…`. Error and restricted states keep their existing strings.

**Customize** (HUD6a): **hero = you.** On open, `CameraDirector.mirror(true)` frames your own character in the world (D6).
- The panel docks to the side: PL x 338-738 (400x284); PP a bottom sheet of 401x420 (y 300-720); T 560x640 anchored right, 24 from the edge.
- The title plate holds `Customize`, a collection chip `13/40` (number) and Close.
- Tabs: 5 round 44 icon tabs (`paw`, `hat`, `backpack`, `run`, `dance`), each with a count badge. Words go.
- Tiles are prize capsules (4 columns). Worn: a gold check badge at the top right plus a Good outline. Emote items: a `dance` badge (replaces "Use in Emotes").
- Tap: pop and `BrickPop`, a small spinner badge, then the avatar in the world gets a local sparkle burst (12 parts, 0.5 s) and the badge pops in.
- Mog camera "Off", or a missing character: no camera move. Reduced motion: the camera cuts instead of gliding.

**Emotes** (HUD6a; cap 420x520): tiles 2 columns (PL, PP) or 3 (T): emote art 44 on a rarity glow, the name (exempt), and rarity bulbs. A tap plays the emote and closes the menu, and the avatar dancing in the world is the payoff.
- Seated: a 44 strip with the `seat` icon and `Stand up`. Tiles are disabled.
- Empty: see States.

**Snack Bar** (HUD6b; cap 560x600; Orange "Snack" trim): **a backlit menu board.** Cards of about 172x100 in 3 columns (PL, T) or 2 (PP). Each card has the snack art 44, the name (exempt), bite pips for the uses (bulbs; a `cup` or `fork` icon tells drink from snack), and a price button showing the ticket icon and the price (secondary, 44 tall, full card width). The 12-word header is deleted.
- After the **first** purchase in a session, one toast shows the snack icon with a `tap` hand that bobs 3 times: `Tap to eat` (3 words).
- Can't afford: the button is disabled and reads `🎟 3 more` in Muted (not Bad).

**How to Play** (HUD6b): **hero = a row of mini cabinets.**
- The list: cards of about 118x96 in 4 columns (PL, T) or 2 (PP). Each card has a bezel stroke in the game's identity colour (WoodRim for board games), the game icon 36, the name (exempt, 16, ellipsis), and a row with a `players` icon plus the number and a zone icon (`cup` café, `joystick` arcade, `hoop`). The `where` sentence goes.
- The guide: a title plate in the game's colour with the round Back; a goal line (≤ 6 words); **3 step cards** side by side (PL, T) or stacked (PP), each an icon 34-44 and ≤ 4 words; and a bottom row of input pictograms (`swipe`, `tap`, `joystick`) and ticket numbers (`trophy` 10 · `flag` 3). The copy comes from game-designer (**COPY1**). Until it lands, the old guide text sits in a scroller under the pictograms.

**Daily goals panel, quest board and toasts** (HUD7, restyling built X2):
- Panel: no marquee; instead today's 3 goal bulbs, large (16 px), sit in the title plate, so the header is the progress. Rows keep their icon tile, the goal text (game-designer copy, unchanged) and a "ticket tape" bar (a bar with perforation ticks every 20%). The reward is a mini ticket stub (muted once paid); ▶ (show me) is a round arcade button.
- Weekly card: 3 bulbs 24, `Goals on 3 days`, and a reward stub. "GOAL DAYS" and "Any 3 days" go.
- Swap: a secondary button with the `swap` icon, `Swap` and a Good `1` badge (swaps left today). Its caption shows only on the first visit.
- Board (world `SurfaceGui`, 800x600): a frame of 28 marquee bulbs (cream, steady), the header plate `YOUR GOALS` with an Accent glow, the same rows, and a 3-bulb goal row in place of the "Goal days" text row.
- All done card: 3 big Good bulbs stamp one by one (0.15 s each), Tix happy, `All done today!`, a ticket stub `+12`, `New goals tomorrow`, and Close as the icon. That's 6 words.

**Tournament** (HUD4; approved geometry and states from `docs/ui/tournament-banner.md`; restyle only):
- Card: Cyan arena trim with 12 bulbs along the top edge (one chase when it drops in), a 60 px `trophy` hero disc at the left of `MOG TOURNAMENT` (22, cream with a cyan glow, so Join stays the card's only gold), and the seat row: players show a `player` glyph, yours is gold with a star, and free seats are dashed rings holding a faint (40%) `regular` glyph, which says "a regular takes this seat" without words.
- The prize line becomes a **podium**: `crown ⚡25 · medal ⚡15 · flag ⚡10` (icons and numbers, D9). "Free seats get a regular" shows on a player's first card only, beside the seats.
- Locked (Duels off): the `Turn Duels on to join` caption goes. The secondary `Duels off` button with a `lock` icon says it, and tapping it opens the Mog menu as approved.
- Chip and reward card: as approved, in the kit materials. Didn't-start chip: the dimmed trophy with `Next one soon!` (D9).

**States.**

| Surface | Default | Empty | Loading | Error | Locked / disabled | Success |
|---|---|---|---|---|---|---|
| HUD row | stub, bulbs, round buttons | Goals hidden until unlock (built); FirstHint with Tix | — | — | — | gain: stubs fly in, count-up, tag |
| Spin! meter | 0-10 bulbs | 0 lit (also for a restricted profile with only bought tickets) | — | — | — | full: Good ring, one chase |
| Results | card with stub "+N" and meter | "+0": the stub is muted, no fly, no confetti (a loss stays kind) | — | — | — | win: confetti (built), stubs fly |
| Prize Wheels | 3 wheel cards | — | Spin shows the kit spinner | refusal toast; Spin back to default | `Need N more 🎟`, `Coming soon` | the reveal opens |
| Prizes & odds | ribbons, shelf, pinned Spin | a rarity with 0 prizes: ribbon plus `Coming soon` | — | — | Spin disabled as above | the reveal |
| Reveal | wheel turns (3.2 s), card pops | — | wheel turning | — | — | New! with Wear; Duplicate with a "+N" stub flying to the title stub |
| Shop | 2 pack rows | — | `Loading…` with spinner | existing string, no Tix | restricted string; `Coming soon` | prompt closes; the counter changes quietly |
| Customize | mirror, tabs, capsules | Tix and the pictogram strip (`joystick` → `ticket` → `wheel`), `See prizes` | spinner badge on the tile | `Denied`, tile shake ±2 px x3 | — | sparkle on the avatar, check badge pops |
| Emotes | art tiles | same as Customize | — | — | seated strip, tiles at 50% | menu closes, avatar dances |
| Snack Bar | menu-board cards | — | Buy spinner | server toast (game-designer copy) | `🎟 N more`, Muted | snack drops into the card; first time, "Tap to eat" |
| How to Play | cabinet cards | — | — | — | — | guide opens |
| Daily goals | header bulbs and rows | `Play 1 game to unlock` (built, with a lock icon) | `Loading goals…` with spinner (built) | `Couldn't load goals.` + `Try again` (built) | swap used: disabled `Swap` | bulb stamps |
| Tournament | as the banner brief | idle: nothing | Join spinner, ghost seat | shake and Bad flash | Duels off (no caption) | joined chip; reward card |

**Feedback map.**

| Trigger | Visual | Sound (Sfx) | Motion and timing | Reduced motion |
|---|---|---|---|---|
| Any arcade button tap | Cap sinks: scale 0.94 and the gradient darkens 15% | `BrickPop` at `Config.Hud.TapVolume` (0.3) | 0.08 s down, 0.12 s back (kit) | No scale; the gradient change stays; sound stays |
| Ticket gain (match, quest, refund) | Stubs fly from the source to the counter; counter count-up; tag "+N" | `Point`, pitch 1.0 rising to 1.2 for each landing stub | `flyCount = min(8, ceil(gain/3))` stubs, 0.5 s each, 0.04 s stagger, ease in-out on a curve; counter 0.4 s count-up from the first landing; stub pops 1.08 to 1 (0.14 s) per landing; tag 0.8 s | No fly; the number jumps; tag shown still for 0.8 s; one `Point` |
| Ticket purchase (shop) | The number changes, with a plain tag "+100" | — | Count-up 0.4 s, no fly, no bulbs | Jump |
| Ticket spend (spin, snack) | The number changes | — | Instant | Same |
| Spin meter change | Bulbs light up to the new count | — | 0.06 s per bulb, in order | Set at once |
| Spin meter full | Ring turns Good, one chase lap; icon glows | — (the gain already spoke) | 0.6 s once (`Config.UIKit.ChaseSeconds`) | Colour change only |
| Menu opens | Panel pops; plate bulbs chase once | `BrickPop` (from the tap) | 0.96 to 1 over 0.15 s; chase 0.6 s | Appears; bulbs steady |
| Menu closes | Panel goes | — | 0.1 s fade | Removed |
| Customize opens | Camera glides to the mirror shot | — | 0.4 s Quad Out | Cut |
| Tab switch | Tab cap lit, grid swaps | `BrickPop` 0.3 | Grid fade 0.1 s | Swap |
| Equip success | Sparkle on the avatar (world); check badge pops | `Point` 0.4 | Badge 1.3 to 1, 0.25 s Back Out; 12 sparkle parts 0.5 s | Badge appears; no particles |
| Equip timeout (3 s) | Tile shakes | `Denied` | ±2 px x3, 0.24 s | No shake |
| Spin pressed | Spin shows the kit loading state | `BrickPop` | ≤ 0.1 s | Same |
| Wheel turning | Wheel turns; **bulbs steady** (no chase: a chase during the spin reads as a slot machine) | — | 3.2 s Quart Out (built) | Stopped wheel at once |
| Wheel stops | Pointer flicks | `BrickPop` pitch 1.3 | -8° and back over 0.15 s | None |
| Reveal | Card pops; rays in the rarity colour; Tix "wow" for Epic and Legendary only | `Collect` (Common, Rare), `LevelUp` (Epic, Legendary) | Card 0.6 to 1 in 0.25 s Back Out; 8 rays scale out and fade in 0.6 s, then are destroyed | Card appears; no rays; Tix still |
| Duplicate refund | A "+N" stub flies to the title stub | `Point` | 0.5 s | Number changes |
| Snack buy | Snack art drops into its card, then the toast | `Collect` 0.4 | 0.3 s | Toast only |
| Disabled tap (can't afford) | The `🎟 N more` button nudges | `Denied` at 0.3 | ±2 px x2, 0.16 s | Sound only |
| Quest goal done, All done | As built, plus bulbs stamping | as built | 0.15 s per bulb | Set at once |
| Tournament | As the banner brief, plus a 0.6 s bulb chase on drop-in | as the banner brief | — | Steady |

**Reward moment** (a paid match; results mode, where the HUD counter is visible, as approved).
1. *Anticipation, 0-0.35 s:* the card springs in (built) and its top bulbs chase once in the game's colour.
2. *Payoff, 0.35-0.8 s:* the big stub counts "+0" to "+6" with `Point` ticks.
3. *Delivery, 0.85-1.4 s:* 2 mini stubs (6 / 3) fly from the card's stub to the HUD counter. Each landing pops the counter, and the counter counts up; the tag "+6" hangs for 0.8 s. The same number travels, so the player sees where it went.
4. *Next goal, 1.45-1.9 s:* the card's mini meter lights its new bulbs (for example 7 to 8 of 10). If it reaches 10, the ring turns Good and chases once. No words. When the card closes, the dock's Spin! ring already shows the same count (it fills 0.4 s on return, as approved).

The spin reveal is the second reward moment (feedback map): anticipation is the wheel turning (calm), payoff is the card plus rays, scaled to rarity, and the next goal is `Wear` plus `13/40`.

**Copy** (UI strings only; game-designer owns goal texts, guides, server notices, results titles and details, and the pitch).
- HUD: no strings on PL and PP. T captions: `Spin!` · `Customize` · `Emotes` · `Help`. Spin! number `%d/%d` (T only).
- Results: `Play again` · `Leave` · `OK` (built). Deleted: `You can spin a prize wheel! Tap Spin!`
- Prize Wheels: `Prize Wheels` · `Spin 🎟%d` · `Prizes` (PP, T; accessible name `Prizes & odds`) · `Need %d more 🎟` · `Coming soon`. Odds legend lines are the `oddsText()` parts, unchanged.
- Prizes & odds: unchanged policy strings (`%s: prizes & odds`, `%s · %s%% · %d prize(s)`, `Each prize: %s%%`, rounding note, refunds line). Back becomes an icon.
- Reveal: `New!` · `Duplicate` · `Wear` (`Try` for emotes) · `Wheels`. Deleted: `New! Find it in Customize.`, `Duplicate: +%d tickets refunded` (the stub shows "+N"), `Back to wheels`.
- Shop: `Shop` · `+%s tickets` · `R$ %d` · `Loading…` · footer, unavailable and restricted strings unchanged.
- Customize: `Customize` · `%d/%d` · `See prizes`. Deleted: the kind headers, `Equipped ✓`, `Use in Emotes`, the empty sentence.
- Emotes: `Emotes` · `Stand up` · `See prizes`. Deleted: the seated toast `Emotes are off while you're seated at a game.` (it stays as a fallback only if the strip fails), and the empty sentence.
- Snack Bar: `Snack Bar` · `🎟 %d` · `🎟 %d more` · `Tap to eat` (shown once). Deleted: the header line, `%s · %d uses`, `Buy · %d 🎟`, `Need %d more tickets`.
- How to Play: `How to Play`; guide slots from COPY1. Deleted: the `where` lines on the list, and the headings `How to play` / `How to win` (now icons).
- Daily goals: `Daily goals` · `Goals on %d days` · `Swap` · first-visit caption (built, game-designer copy). Deleted: `GOAL DAYS`, `Any 3 days`, `1 free swap a day` (the swap button's `1` badge says it).
- All done: `All done today!` · `New goals tomorrow`. Deleted: `from goals`, `Done` (now an icon).
- Tournament: as the banner brief, except the prize line (icons), the Duels-off caption (deleted), the first-card-only seat caption, and the didn't-start chip `Next one soon!` (D9).

**Accessibility & no-chat check.**

| Check | Result |
|---|---|
| Tap targets ≥ 44 px with ≥ 8 px gaps: stub 168x48, Goals 48, Mog 48, dock 46/56/148x52, Close and Back 44, tabs 44, every Spin, Buy, Wear and Swap 44 | Pass |
| Text ≥ 16 px: captions 18, legend 16, tags 18, fine print 16 | Pass |
| Contrast ≥ 4.5:1: OnAccent on Accent 10.3, OnAccent on AccentDeep about 6.9, Text on Ink about 17, Muted on Ink about 8.5, Text on PanelLight 12.5, Good on Panel 8.1 | Pass |
| Colour never the only signal: meter = number of lit bulbs (T adds `38/50`); rarity = bulb count 1-4 as well as colour; worn = check badge; can't afford = disabled plus `more`; seated = strip; full meter = chase as well as colour | Pass |
| Reduced motion for every animation (feedback map) | Pass |
| No chat needed: every cue is an icon, a number, a bulb, the avatar or Tix | Pass |
| Little reading: HUD 0 words on phones and 4 on T; every panel ≤ 20 (Text budget) | Pass (Sprint needs ICON1, guides need COPY1) |
| Thumb zones: unchanged HUD1 geometry; nothing interactive in the bottom 150 px on PL; the PP Customize sheet keeps its tabs at y ≥ 352 and the thumbstick is hidden in menu mode (C3) | Pass |
| Camera comfort: the mirror shot respects reduced motion (cut), the mog camera "Off" setting (no move) and never runs during a game or cutscene | Pass |
| Gamepad: dock order as HudRules; each menu selects its primary on open; B = Close | Pass (build note) |

**Ethics check** (`player-motivation`).

| Line | Result |
|---|---|
| No loss-framed pressure: no timers on the HUD; can't-afford is Muted "more", not red; the meter only ever fills | Pass |
| No grinding to exhaustion: All done keeps "New goals tomorrow"; no nudge to play more | Pass |
| Purchases separate from play: the shop has no gold, no bulbs and no Tix; purchased tickets don't fly; no buy button anywhere near Spin or Play; the meter has no shop link | Pass |
| No pay-to-win | Pass |
| Paid random items: odds are on the wheel card itself, before every Spin, with the same numbers; the meter counts **earned** tickets only (`spinnable()`); restricted players see an empty meter and no shop; **no bulb chase or light show while the wheel turns**; the celebration scales with rarity but never offers another spin (the primary is `Wear`) | Pass |
| Social pressure positive: Legendary announcements unchanged; no counts of other players' wins | Pass |
| Works for a 9-year-old with no Robux: every surface works with earned tickets; Tix and the pictogram strip teach the loop (play, tickets, wheel) without words | Pass |
| Mascot rule: Tix never appears on the shop, a price or a purchase | Pass |

**Text budget.** Words a player sees at once, not counting item, game, rarity, wheel, snack or player names, or numbers. Policy fine print (D2) is listed separately. The mockup counts these live in each frame.

| Surface (device, state) | Before | After | Limit | What replaced the words |
|---|---|---|---|---|
| HUD at rest, PL | 2 (Mog, Sprint) | **0** (1 until ICON1 gives Sprint its icon) | 0 | Mog icon, Sprint icon |
| HUD at rest, PP | 2 | **0** (1 until ICON1) | 0 | same |
| HUD at rest, T | 8 (Spin!, Customize, Emotes, How to Play, Mog, Sprint) | **4** | 4 | `Help`, Mog icon, Sprint icon |
| FirstHint (banner) | 4 ("Try … Follow the arrow."); pitch 11 for 6 s | 4; pitch is COPY1's job | 6 | Tix points; pitch flagged |
| Results card | 19 | **≤ 9** (2 title + ≤ 4 detail + 3 buttons) | 20 | spin meter replaces the 8-word note |
| Prize Wheels | 14 | **8** (PL 6) | 20 | wheel art, odds bar, icon Prizes |
| Prizes & odds | 34 (16 fine print) | 15 + fine print 16 at the list end | 20 | Back icon, prize shelf |
| Spin reveal | 9 | **3** | 20 | Wear button, `13/40`, rays, close icon |
| Shop | 28 (25 footer) | 3 + footer 25 (D2) | 20 | pack art |
| Customize (full collection) | about 26 | **1** | 20 | icon tabs, badges, the mirror |
| Customize empty | 10 | **3** | 20 | Tix and the pictogram strip |
| Emotes | 1, but text-only rows | 1, art tiles | 20 | emote art |
| Emotes seated | 1 + a 9-word toast | 3 | 20 | seat strip |
| Snack Bar | 35 (plus 3 per can't-afford row) | **2-9** | 20 | menu-board cards, pips, stub prices |
| How to Play list | about 43 | **3** | 20 | cabinet cards, player and zone icons |
| Game guide | 110-140 | **≤ 18** (with COPY1) | 20 | step cards, input pictograms, ticket numbers |
| Daily goals panel | about 24 | **12** (≤ 16 with the first-visit caption) | 20 | header bulbs, swap badge |
| All done card | 9 | **6** | 6 | stub, close icon |
| Tournament card | 13 (approved brief) | **5** (10 the first time) | 6 | podium icons, regular glyph |
| Didn't-start chip | 7 | 3 | 6 | dimmed trophy |
| Mog menu (out of scope) | about 55 | — | 20 | a follow-up brief (MOGUI) |

Every surface after this pass uses at most 3 text sizes.

**Immersion.**

| Surface | Hero visual (art, not text) | Diegetic part (the world) | What moves, and when | Cover-the-words test | Materials |
|---|---|---|---|---|---|
| HUD row | the gold ticket stub | — | count-up and fly on gain only | gold ticket with a number = my tickets; round buttons = doors. Pass | stub, push buttons, bulbs |
| Dock | 4 push buttons, the Spin! bulb ring | the ring matches the lobby wheel's pink | ring fills on gain; one chase when full | wheel button with lights filling = spin soon. Pass | push buttons, bulbs, Pink neon |
| Results | the big ticket stub | stubs fly into the HUD | spring, count, fly, meter | big gold ticket "+6" flying into my counter = I won tickets. Pass | cabinet panel in game colour, stub, bulbs |
| Prize Wheels | three wheels | the wheel is the lobby wheel in small | plate bulbs chase on open | wheels, gold buttons with prices. Pass | wheel art, bulbs, Pink trim |
| Reveal | the wheel and the prize art with rays | — | wheel turns, card pops, rays | wheel landed, a prize popped out, a gold button. Pass | wheel, rays, rarity glow, Tix |
| Customize | **your own avatar** in the world | camera mirror; sparkle on you | glide on open, sparkle on equip | me plus a grid of items with checks. Pass | capsules, icon tabs |
| Emotes | emote art | your avatar dances | the dance | dance pictures; my avatar moves. Pass | capsules |
| Snack Bar | snack art on a lit board | the counter stool opens it (built) | snack drop on buy | food with ticket prices. Pass | menu board, Orange neon, bulbs |
| How to Play | a row of mini cabinets in game colours | cabinets match the world's glow | — | cabinets and player counts. Pass | bezels in identity colour |
| Daily goals and board | the header bulbs | the board in the lobby (built) | bulbs stamp | three lights, bars, ticket rewards. Pass | marquee, tape bars, stubs |
| Tournament | trophy disc and seats | the arena's big screen holds the bracket (built) | chase on drop-in | trophy, seats filling, a gold Join. Pass | Cyan arena trim, bulbs |
| Shop (deliberately quiet) | pack art | — | nothing | ticket bundles with prices. Pass | chrome only |

**Quality score.**

| Line | Score | Note |
|---|---|---|
| 1. Clarity | 4 | One gold object on the HUD, one primary per panel. Icon-only phones depend on ICON1's art: with emoji glyphs the dock would drop to 3 |
| 2. Feedback | 5 | Every input answers in ≤ 0.1 s with sight and sound; every state is listed |
| 3. Reward moments | 4 | The payoff travels (fly), the next goal is a picture (bulbs), and the size is proportionate. Not 5: Flex still has nowhere to be seen (carried from the banner brief), and the fly needs a playtest to confirm it reads on a 750 px screen |
| 4. Visual appeal | 4 | A cohesive material system; gold kept for tickets and the one primary. Without ICON1 art and the Tix illustration it's a 3 |
| 5. Motivation without manipulation | 5 | Earned-only meter, a calm wheel, a quiet shop, Wear over spin again |
| 6. Mobile and access | 4 | Approved HUD1 geometry; the mirror camera and the bulb ring must be measured on a real phone |
| 7. Polish and cost | 4 | About 30 extra instances on the HUD (bulbs) and ≤ 60 per panel; nothing moves at rest; fly stubs are destroyed. Mini wheel art must stay ≤ 40 instances each (`Config.WheelArt.MiniSlivers`) or come as an ICON1 image |
| 8. Immersion | 4 | World-first where the world has the thing (board, wheel colours, mirror, dancing avatar), arcade materials everywhere, one art hero per surface. Not 5: the strongest world moves (cabinets that spit tickets, per-player bulbs on the lobby wheel, cabinet attract screens as guides) are venue cards outside this pack |
| 9. Text load | 4 | HUD 0/0/4; every panel ≤ 20 apart from the policy fine print (D2). Goes to 5 when COPY1 lands and ICON1 frees the Sprint word |

**New tokens/components** (the main session adds them; nothing inline).
- **`UI.luau`, tokens:**
  - `UI.Colors.AccentDeep = #D99A1E` (the stub gradient's bottom and the perforation)
  - `UI.PlaceColors = { Wheel = Pink, Arena = Cyan, Snack = Orange }` (D1)
  - `UI.Colors.Chrome = Muted` (alias for the trim of "you" menus and the shop)
- **`UI.luau`, components (card KIT2):**
  - `UI.arcadeButton(parent, opts)`: `icon`, `size`, `ring?`, `caption?`, `role`, `onClick`; built on the `chunkyButton` internals; ≤ 8 instances.
  - `UI.ticketStub(parent, opts)`: `value`, `size` (`hud`, `title`, `mini`, `big`), `tearOff?`, `muted?`; returns `{ frame, set(n), pop() }`; ≤ 14 instances.
  - `UI.bulbs(parent, opts)`: `count`, `shape = "row" | "ring"`, `radius?`, `size`, `litColor`; returns `{ frame, set(lit), chase() }`.
  - `UI.neonTrim(frame, color)`: a 2 px stroke plus a 6 px glow stroke at 0.75 on a wrapper; returns the strokes.
  - `UI.cabinetPanel(parent, name, maxSize, opts)`: `title`, `icon`, `trim`, `tickets?`, `marquee?`, `back?`; `Active = true`; returns `panel, body, plate`. `Menus.window` uses it.
  - `UI.mascot(parent, mood, size)`: Tix; ≤ 12 instances; moods `idle`, `happy`, `wow`, `point`.
  - `UI.flyTickets(fromGui, toStub, amount)`: honours reduced motion; destroys its stubs.
  - `UI.rays(parent, color)`: 8 plain rotated frames (not a `CanvasGroup`), self-destroying.
  - `UI.wheelArt(parent, size, tier)`: extracted from `Menus.playSpin`, static, with `MiniSlivers`.
  - From pass 1, kept: `UI.progressBar`, `UI.countUp`, `UI.gainPill` (now `gainTag`), `UI.seatRow`, `UI.stepTrack`.
- **Shared pure module `ArcadeKit.luau`** (for Lune): `ringPositions(count, radius)`, `litBulbs(spinnable, cost, count)`, `flyCount(gain)`, `wordCount(text, names)`.
- **`Icons.luau`** (card ICON1, white PNGs; glyphs stay as fallback): `wheel` (redrawn: a prize wheel with a pointer), `hanger`, `dance`, `help`, `mog`, `sprint`, `ticket`, `star`, `close`, `back`, `list`, `seat`, `paw`, `hat`, `backpack`, `run`, `swap`, `lock`, `check`, `trophy`, `crown`, `medal`, `flag`, `zap`, `timer`, `player`, `regular`, `players`, `cup`, `fork`, `joystick`, `hoop`, `tap`, `swipe`, `play`, plus the 10 game icons and 7 snack icons. The mockup's SVGs show the intended weight and style.
- **`Config.UIKit`:** `BulbSize = 6`, `MarqueeBulbs = 12`, `ChaseSeconds = 0.6`, `FlySeconds = 0.5`, `FlyStagger = 0.04`, `FlyMax = 8`, `TicketsPerStub = 3`, `HeroMinShare = 0.2`, `CountUpSeconds = 0.4`.
- **`Config.Hud`:** `MogSize = 48`, `SpinBulbs = 10`, `TapVolume = 0.3`, `ResultsShiftCompact = 16` (C1), `EquipTimeoutSeconds = 3`. `SpinPulseSeconds` and `SpinPulseThickness` go (replaced by the chase).
- **`Config.WheelArt`:** `MiniSlivers = 3`.
- **`CameraDirector.mirror(on)`:** the Customize shot (6 studs in front, 15° down, character on the left third on PL and T, top half on PP). It's a no-op in Off mode, during a cutscene or when there is no character.
- **`HudRules.dock`** captions: `Help` for How to Play (D10).
- **Sfx:** nothing new (`BrickPop`, `Point`, `Collect`, `LevelUp`, `Denied`).
- **Later venue cards, not in this pack:** VR-LIGHTS (the lobby wheel's bulbs light per client to your own meter, drawn locally like the quest board), VR-TICKETS (a cabinet spits ticket parts on a win), VR-ATTRACT (cabinet screens loop the guide's 3 step cards), MOGUI (a brief for the Mog menu, about 55 words today).

**Acceptance criteria.** Build order: HUD2 → KIT2 → HUD3a → HUD3b → HUD4 → HUD5 → HUD6a → HUD6b → HUD7. ICON1 runs in parallel; it is blocked on an asset upload and must not be built around silently. COPY1 goes to game-designer. Measure with `scripts/studio/measure-ui.luau` on PL 750x381, PP 401x778 and T 1375x1032.

*Two checks every UI card in this pack must pass (ui-reviewer runs them):*
- [ ] **Text census:** for each surface, count words in every visible `TextLabel` and `TextButton` under `PlayerGui`. Split on whitespace; drop tokens with no letter; drop tokens in the names list (`Config.GameNames`, catalog item names, `Config.Rarities`, wheel and snack names, player display names); drop instances tagged `FinePrint`. The result is ≤ the "After" column of the Text budget table.
- [ ] **Immersion check:**
  - **Cover the words:** with `execute_luau`, set `TextTransparency = 1` on every text instance containing a letter under the surface, then screenshot. The reviewer writes down what the surface is and what its primary action is; this passes if both match the Immersion table.
  - **Hero:** the surface has a descendant named `Hero` whose area is ≥ `HeroMinShare` of the panel (HUD row: `TicketButton`).
  - **Materials:** the surface has a `NeonTrim` or `TicketStub` instance.
  - **Motion:** one tween starts ≤ 0.1 s after opening, and 2 s later no tween is playing.

*HUD2 (visibility rules; scope unchanged, plus approved C1 and C3):*
- [ ] Every [spec] and [ui] HUD2 criterion in the pack, with C1 (results card left edge ≥ 191 on PL) and C3 (no HUD element visible with a menu open on PL and PP; panels `Active = true`).

*KIT2 (new: the arcade kit, before any restyle):*
- [ ] `DevCommands("uikit")` opens a gallery of every component in every state and size (the mockup's "Kit gallery" tab); ui-reviewer screenshots it on all three devices.
- [ ] `arcadeButton` ≥ 44 on every side, pressed scale in the next frame, ≤ 8 instances; `ticketStub` ≤ 14; `mascot` ≤ 12; an empty `cabinetPanel` ≤ 40.
- [ ] `bulbs.chase()` ends ≤ `ChaseSeconds` + 0.05 s and leaves no running tween; with reduced motion no tween is created by any kit part.
- [ ] Lune spec `arcadekit.spec`: `ringPositions` (10 bulbs, radius 17, every 5 px bulb inside a 46 cap), `litBulbs` (0, 4, 5, 49, 50, 80 tickets → 0, 0, 1, 9, 10, 10), `flyCount` (1 → 1, 6 → 2, 30 → 8), `wordCount`.
- [ ] No `Color3.fromRGB` outside `UI.Colors`, `UI.PlaceColors` and game `COLORS` tables.

*ICON1 (new; blocked until the PNGs are uploaded to the group):*
- [ ] Every name in the ICON1 list has an `id`; no emoji glyph renders in the HUD, the dock or the menus (scan text for emoji code points).
- [ ] The Sprint CAS button has an image and an empty title.

*HUD3a (HUD row and dock skin):*
- [ ] Text census: PL 0 and PP 0 (1 until ICON1), T ≤ 4.
- [ ] `TicketButton` 168x48 at (12,12) built from `ticketStub`, OnAccent number ≥ 26 px; `GoalsButton` 48 at (188,12); `MogButton` **48x48 at (300,12)** (the daily gift entry already holds x 244-292); no word on Goals or Mog.
- [ ] Dock positions and sizes exactly as HUD1; each cell is an `arcadeButton`; Spin! has a Pink ring and 10 `SpinBulb` descendants (inside a `SpinBulbs` frame), each inside the cap edge and ≥ 4 px from the icon.
- [ ] `("tickets", 30)` on a fresh profile lights 6 bulbs; `("tickets", 20)` more lights 10, turns them Good and plays one 0.6 s chase; a restricted profile with only bought tickets shows 0.
- [ ] T: captions `Spin!`, `Customize`, `Emotes`, `Help` at ≥ 16 px with none clipped; Spin! shows `N/50`.
- [ ] Nothing in the HUD tweens at rest (no `Heartbeat` connection, no playing tween 2 s after the last change).

*HUD3b (ticket gain and results card):*
- [ ] After a paid match, stubs leave the results card ≤ 0.9 s after it opens and the counter reaches the new value ≤ 1.5 s after it opens; stub count = `flyCount`; every stub is destroyed ≤ 0.1 s after landing.
- [ ] A snack buy, a spin and a pack purchase create no fly stubs.
- [ ] Reduced motion: the counter shows the new value in the same frame; no stub is created.
- [ ] Results card: no `You can spin a prize wheel!` string; a mini meter with 10 bulbs; a `Hero` ticket stub; at most 3 text sizes; census ≤ 9 (excluding the server's detail line); on PL the left edge is ≥ 191.

*HUD4 (tournament; approved criteria stand, plus):*
- [ ] Card census ≤ 5 words after a player's first card (10 on the first); the prize line is 3 icons and 3 numbers; `NeonTrim` is Cyan; PL card bottom ≤ 172 (C2).
- [ ] The card's bulbs chase once on drop-in and are still 1 s later.

*HUD5 (wheels and shop):*
- [ ] Prize Wheels: three `wheelArt` heroes (PL 88, PP 116, T 160), each ≤ 40 instances; an odds bar plus legend lines whose texts equal the `oddsText()` parts exactly; census ≤ 8; on PL the third card peeks ≥ 30 px.
- [ ] Every Spin button is ≥ 44 tall and inside the safe area on PL; `Prizes` reaches the odds list in one tap.
- [ ] Reveal on PL: the wheel is visible (≥ 180 px) alongside the card; `Wear` is primary; no rays and no Tix for Common and Rare; no bulb tween while the wheel turns.
- [ ] Shop: no Accent-coloured element, no `UI.bulbs`, no mascot; footer string byte-identical and tagged `FinePrint`.

*HUD6a (Customize and Emotes):*
- [ ] Customize: the camera reaches the mirror shot ≤ 0.45 s after opening (a cut with reduced motion; no move with mog camera Off) and returns on close; the panel never covers the character's head on PL (panel x ≥ 338).
- [ ] Census: Customize 1, empty 3; Emotes 1, seated 3, empty 3.
- [ ] Equip: the check badge pops ≤ 0.1 s after the profile push; timeout shake after 3 s.
- [ ] Emotes seated: every tile `Active = false` at 50%; `Stand up` strip visible.

*HUD6b (Snack Bar and How to Play):*
- [ ] Snack Bar census ≤ 9; every card has art, pips and a ≥ 44 tall price button; can't-afford text in Muted.
- [ ] How to Play list census 3; every card's stroke is the game's identity colour (WoodRim for board games).
- [ ] Guide census ≤ 20 once COPY1 lands (until then the old text sits under the step cards and the card stays In Progress).

*HUD7 (quests and FirstHint):*
- [ ] Daily goals panel census ≤ 16; the header bulbs equal today's done count.
- [ ] Board: 28 marquee bulbs, steady (no tween), and the floating empty plate seen in the 2026-11-01 lobby screenshot is gone.
- [ ] All done census 6; FirstHint uses a close icon (no `×` text).

**Open decisions for Daniel** (each blocks only the criteria that name it):
- **D1 (conflicts with `hangout-ui-style`):** the guide allows neon only for a game's identity. This design also gives neon to **places you can walk to**: Pink for the wheel (Spin! already uses it), Cyan for the arena (Mog and the tournament) and Orange for the Snack Bar. Which wins? Recommendation: extend the guide.
- **D2:** policy fine print (the rounding note, the refunds line and the shop footer) is exempt from the 20-word budget, kept word for word at 16 px, at the end of the list on phones. Recommendation: yes.
- **D3:** odds on the wheel list are shown as a bar plus a legend with the same names and numbers (the " · " joiner goes). This changes HUD5's "byte-identical" check to "identical per part". Recommendation: yes; code-reviewer diffs the parts.
- **D4:** the reveal's primary becomes `Wear` (it equips through the existing remote), with `Wheels` secondary, replacing "New! Find it in Customize." Recommendation: yes. It's healthier than pointing back at the wheels.
- **D5:** the approved Spin! progress bar becomes a 10-bulb ring (same rule: earned tickets only, Basic Wheel). Recommendation: the ring.
- **D6:** Customize moves the camera to a "mirror" of your own avatar. Recommendation: yes; the alternative is a `ViewportFrame` preview (more instances, less immersive).
- **D7 (asset upload):** ICON1 needs about 50 white PNG icons uploaded to Aether Sim Studio (Lucide or Tabler MIT, Kenney CC0, or made for us). Until then, glyphs remain and Visual appeal is a 3.
- **D8:** Tix, a 2D ticket mascot (a frame-built placeholder until an illustration matches the planned 3D kiosk), appears in empty states, All done, big reveals and FirstHint, and never on a purchase. Recommendation: yes.
- **D9:** the tournament restyle changes approved copy. The prize line becomes podium icons; "Free seats get a regular" shows only on a player's first card (afterwards a faint regular glyph sits in each free seat); the Duels-off caption goes; and the didn't-start chip reads `Next one soon!`.
- **D10:** the tablet caption for How to Play is `Help` (the menu title stays "How to Play").

**Mockup** — docs/ui/hud-overhaul.html
