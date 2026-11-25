## UI brief: HUD doors ("prize-counter stickers")
Card: HUD doors redesign (replaces the HUD3a dock, Goals, Mog and stub-as-button; follows `docs/reviews/hud-overhaul-kit-hud3a-ui.md`) · Trends brief: current (last run 2026-11-01, review by 2026-12-31)

Devices, all in safe-area px (y = 0 under the Roblox top bar): **PL** phone landscape 750x381 (750x323 safe, binding), **PP** phone portrait 401x778 (401x720 safe), **T** tablet 1375x1032 (1375x974 safe). Desktop uses the T layout.

**Daniel's decisions applied (2026-11-01, binding):** every non-universal door wears a persistent word on every device; no sentences; at most 6 words on the HUD; on phones the doors sit top-right; the ticket stub is a readout with its own separate "+" (shop only); "Customize" is "Style" on the HUD; **no tiles, plates or discs**.

**Player goal & moment.** A 9-15 player, phone sideways, no chat, standing in the lobby. In the next 10 seconds they want to know: how many tickets do I have, what can I do from here, and is anything waiting for me (a spin, a gift, a new item)? Each door must answer "what happens if I tap this?" **before** the tap: by its silhouette (a prize wheel, a T-shirt, a dancing figure, a gift box, a clipboard, a crown, a "?" coin), by one word under it, and by a badge when something is waiting. The ticket stub only says how many tickets they hold.

**Trend & benchmark.**
- *Trends that changed the design* (`docs/trends.md`, ui-designer block):
  - **"Make the first 3 minutes legible without reading"** and **chat needs an age check (H)**. These were read in HUD3a as "zero words on a phone". This brief reads them as "no sentences": a door is a name, not an instruction, and one word is faster than guessing an icon. Instructions, rewards and social cues stay icon-only.
  - **"Readable in 3 s on a phone-recorded screen."** This is why the doors are filled silhouettes with a thick dark outline, not thin line icons on dark discs: they survive video compression and a busy 3D background.
  - *Ignored on purpose:* streak and daily-timer widgets. No door shows a countdown.
- *Benchmarks* (the mechanic, not the game):

| Pattern | Source and rating | What it does well | What ours does better or differently |
|---|---|---|---|
| A visible text label under every non-universal icon | Nielsen Norman Group, "Icon Usability" ([nngroup.com](https://www.nngroup.com/articles/icon-usability/)) **M**: "a text label must be present alongside an icon"; "Icon labels should be visible at all times"; most icons "continue to be ambiguous" | Removes guessing. The study is on adults; for 9-15s who can read, the effect should be stronger | 5 doors carry one persistent word. The 2 near-universal ones (gift box, "?") are icon-only with a label on first sessions, hover and press-and-hold. That they are universal enough for 9-year-olds is a hypothesis (L): the playtester checks it |
| Big, colour-coded, touch-friendly buttons with clear icons and minimal text, in top Roblox games for young players | Adopt Me! described in [creation.dev, Roblox UI design best practices](https://www.creation.dev/blog/roblox-ui-design-best-practices) (search summary; the page returned 402) **L**; Grow a Garden's "3 buttons at the top" that teleport to the Seeds shop, the Garden and the Sell stall, each a word ([GamerTweak guide](https://gamertweak.com/how-to-play-grow-a-garden/)) **L** | Colour tells the doors apart before reading; a place door takes you to a place | Colour comes from the **art itself** (a pink wheel, a cyan crown), not from a coloured slab behind it. Place doors use their place's neon (the wheel is Pink, the arena Cyan, D1), so the door and the world object match: the HUD wheel is a little copy of the lobby wheel |
| Vibrant hues for what matters, grey for unusable, and little bright motion | Roblox Creator Hub, [UI/UX design](https://create.roblox.com/docs/production/game-design/ui-ux-design) **H**: "Use vibrant hues for crucial text, buttons"; "Excessive use of bright, moving elements might overwhelm and confuse players"; grey for unusable buttons | A plain hierarchy rule from the platform | Doors are vibrant and still. They move only on an event (tap, ready, return to the lobby), three hops at most, then rest. Disabled doors fade to 45% with a Muted word, and colour is never the only signal |
| Young users misread informal symbols such as progress bars, and decorating them makes it worse | Hiniker et al. 2016, summarised by [UW CHiLL lab](https://depts.washington.edu/chilllab/research/childrens-understanding-of-symbolism-in-user-interfaces/) **M** | A warning about meters | The Spin! meter is a plain ring of 10 equal dashes (not 5 px dots), it turns Good with a tick badge when ready (shape plus colour), and on tablet it also shows `38/50` |
| Glossy, outlined, colour-coded icon art with no plate behind it, in top mobile and Roblox games | No published source: **L**, a hypothesis | Reads as a toy or prize, not as a settings page | We frame it as the arcade's **prize-counter sticker sheet**, the same family as the ticket stub. Stickers belong to the arcade, so this is a material, not a style borrowed from another game |

**Two directions** (same slots, same words, same states; they differ only in material). The mockup shows both on all three devices.

| | **A. Prize-counter stickers (recommended)** | **B. Neon signs on a marquee rail** |
|---|---|---|
| Door | A filled, full-colour sticker of the thing itself (wheel, shirt, dancer, gift, clipboard, crown, "?" coin) with a baked 3 px Outline edge and a 2 px foot shadow. Under it, one word in FredokaOne, cream with a 2 px Outline stroke ("sticker text"). Nothing behind it | The same silhouettes drawn as glowing neon tubes (2.5 px line in the door's colour, white core, soft glow). The word in neon lettering (cream core, coloured glow). The row hangs from one chrome rail with a steady bulb between doors |
| For | The strongest silhouettes, readable over any part of the scene; cheapest; colour lives in the art; matches the stub (paper prizes) | The most "arcade at night"; one unifying object |
| Against | Needs real sticker art (ICON1 change, Q4) | Puts neon on every door, which breaks D1 (neon is only for identities and places); line art loses to a bright background and to video compression; the rail is a plate in disguise; about 30% more instances |
| Score (Immersion / Text load) | 4 / 4 | 4 / 4, but Clarity 3 and Visual appeal 3 |

**Recommendation: A.** Keep B's material for the world (the wheel's rim, the arena's sign, the quest board's marquee), where neon already means "a place".

**Taxonomy (which control is what; this brief decides it).**

| Class | Rule | Here |
|---|---|---|
| **Door with a word** | Opens a menu or system that a new player could not name from the picture in 1 s | Spin!, Style, Emotes, Goals, Mog |
| **Door, icon only** | The picture is near-universal for 9-15s; its word shows on first sessions, on hover and on press-and-hold | Gift (gift box), Help ("?" coin) |
| **Readout** | Shows a number; not tappable | Ticket stub |
| **Quiet action** | A universal symbol beside the thing it acts on | "+" (shop), only when the shop is offered |
| **Attention layer** | A badge or a short motion on a door, never a door by itself | count badge, "!" badge, Good tick, lock |
| **World object** | The real thing in the venue; the door is its shortcut | prize wheel (Spin!), quest board (Goals), arena (Mog), cabinets (Help) |

**Primary door: Spin!** It is the loop's payoff (play, then tickets, then a spin), it is the only door with live progress, and its picture is the lobby's biggest object. It is the biggest door, it sits in the top-right corner, and its word is the only one at 20 px on phones. It is not gold: gold stays on the ticket stub.

**Layout.** Door anatomy (A); B uses the same boxes.

| Part | Phone (PL, PP) | Tablet / desktop (T) |
|---|---|---|
| Standard door: hit box (a transparent `TextButton`, fixed size) | **56 x 64** | **80 x 92** |
| art box at the top of the hit box / sticker inside it | 44 x 44 / **40** | 64 x 64 / **56** |
| word box under the art (FredokaOne, cream, 2 px Outline stroke, centred, 64 / 88 wide so it can overhang by 4) | y 46-64, **16 px** | y 68-92, **20 px** |
| Primary door Spin!: hit box | **68 x 78** | **96 x 112** |
| wheel sticker / ring of 10 dashes (radius, dash w x l) | 36 / r 23, 4 x 8, box 56 | 52 / r 34, 5 x 12, box 84 |
| word | y 56-78, **20 px** | y 88-112, **20 px** |
| tablet only: count tag on the wheel's bottom edge | — | `38/50`, 16 px, cream on Ink pill, 2 px Outline |
| Badge (top-right of the art box, offset +4, -4) | 22 px circle | 26 px circle |
| Gap between hit boxes | 8 | 12 |

The 10 dashes start 18° right of the top (so none sits under the wheel's pointer) and light clockwise.

Rows (x ranges are hit boxes; order from the corner inward: **Spin!, Style, Emotes, Gift, Goals, Mog, Help**; hidden doors are skipped and the rest close up toward the corner):

| Device | Row placement | Slots (x from-to; y) |
|---|---|---|
| **PL** | one row, right edge 738, top 8 | Spin! 670-738 (y 8-86) · Style 606-662 · Emotes 542-598 · Gift 478-534 · Goals 414-470 · Mog 350-406 · Help 286-342 (y 8-72) |
| **PP** | row 1 (right edge 389, top 8): Spin!, Style. Row 2 (right edge 389, top 94): the other 5 | Row 1: Spin! 321-389 (y 8-86), Style 257-313 (y 8-72). Row 2: Emotes 333-389, Gift 269-325, Goals 205-261, Mog 141-197, Help 77-133 (y 94-158) |
| **T** (and desktop) | one row, right edge 1363, top 12 | Spin! 1267-1363 (y 12-124) · Style 1175-1255 · Emotes 1083-1163 · Gift 991-1071 · Goals 899-979 · Mog 807-887 · Help 715-795 (y 12-104) |

- **Ticket stub** (all devices): `UI.ticketStub` size `hud`, 168 x 48 at (12,12), **a `Frame`, not a button** (`Active = false`), tear-off removed (the perforation sits at 0.857 of the width).
- **"+" shop action** (only when `shopOffered()`): a 44 x 48 hit box at (188,12); art is (changed 2026-11-02 at Daniel's request, "gold like the wheel") the same 44 px gold round arcade button as the wheel list's plus (`UI.arcadeButton`, role primary, icon `plus`). Was: a chunky cream "+" sticker (30 px) with the Outline edge. Gold now (see above); never badged, never animated. On phones it is the full screen width away from Spin!.
- **Moved to make room:**
  - **Tournament chip** (HUD4 geometry, approved, now moves): PL x 360-738, **y 94-146**; PP x 12-389, **y 166-218**; T x 985-1363, **y 132-184**. Always 8 px under the lowest door.
  - **Toasts** hang under the stub, left-aligned: PL x 12-278, y 72-120 (8 px clear of Help at 286); PP x 12-389 at y 166, or y 226 when the chip shows; T x 12-532, y 72-120.
- **Thumb zones:** nothing interactive in the bottom 190 px on touch (unchanged). Top-right is a reach for the right thumb on PL, but these are menu doors, not in-play controls; the jump button keeps its corner.
- **No plates anywhere on the HUD.** The old `Plate` + `Cap` pair, the arcade-button discs and the 2x2 dock go.
- **Gamepad:** the row is one selection group in the order above, then the "+". The selected door shows its hold label and a 1.08 scale (the same as hover).
- **Kit parts:** `UI.ticketStub` (readout), `UI.bulbs` maths reused for the dash ring (`ArcadeKit.ringPositions`), new `UI.door` (see New components). `UI.arcadeButton` stays for panel Close/Back only.

**States.**

| State | What it looks like (A) | Says |
|---|---|---|
| **Default** | Sticker at 100%, word cream. Spin! ring: `floor(min(earned, 50) / 5)` dashes lit Pink, the rest Ink with a Muted 1 px edge. Goals: the clipboard's 3 boxes, ticked for each goal done today | the 5 words |
| **Pressed** | The art holder (not the hit box) squashes to 0.88 and drops 2 px; the word stays put | — |
| **Hover** (mouse) / **selected** (gamepad) | Art 1.08 and tilted -6°; after 0.3 s the hold label shows | hold label |
| **Hold** (touch, ≥ 0.45 s) | A label pill appears under the door (Ink at 0.1, 2 px Outline, cream 16 px). Releasing after a hold does **not** open the door | hold label (≤ 3 words) |
| **Badge: count** | A 22 / 26 px `Badge` red circle with a white number (1-9, then `9+`). Style: new items not yet seen. Emotes: new emotes | number |
| **Badge: "!"** | The same circle with "!" | Gift: ready to claim. Goals: new day's goals not yet opened |
| **Ready (Spin!)** | All 10 dashes Good, plus a Good tick badge on the wheel. One celebration when it turns ready (see the feedback map), then **steady**: no repeating pulse on the paid-random door | Spin! |
| **Done (Gift claimed today)** | A Good tick badge | — |
| **Locked (Mog with Duels off)** | A small Ink badge with a white `lock` icon; the door still opens the Mog menu, where Duels is switched on | Mog |
| **Disabled** (a feature briefly unavailable, e.g. Spin! when wheels are "Coming soon", Emotes while seated) | Art at 0.55 transparency, word Muted. A tap nudges ±2 px twice and plays `Denied`; with Emotes while seated, the Emotes menu's seat strip explains | the word, Muted |
| **Loading** (the door's menu waits on data: Goals, Gift) | A spinner in the badge slot within 0.1 s of the tap, until the menu opens | — |
| **Empty / not yet unlocked** | Goals is hidden until the first game; Gift until its first appearance (existing rules). The row closes up toward the corner | — |
| **Error** | The menu shows its own error (existing strings); the door goes back to default | — |
| **Hidden in game / results / menu open (phones, C3)** | The whole `Doors` group slides up 12 px and fades out in 0.12 s; the stub stays in results mode (HUD2) | — |
| **Back to the lobby** | Doors drop in from -16 px, staggered 0.04 s from the corner, 0.18 s each, Back Out; then Gift and Goals hop if they have "!" (see the cooldown) | — |

**Feedback map.**

| Trigger | Visual | Sound (Sfx) | Motion and timing | Reduced motion |
|---|---|---|---|---|
| Press down on a door or "+" | art squashes 0.88, drops 2 px | `BrickPop`, volume 0.3 (`Config.Hud.TapVolume`), at press-down so it lands within 0.1 s | 0.06 s Quad Out | No scale; art brightens 15% for the press; sound stays |
| Release (opens) | art springs back with an overshoot 1.05 then 1 | — | 0.16 s Back Out | Instant |
| Hover (mouse) | art 1.08, tilt -6° | `BrickPop`, pitch 1.5, volume 0.12 | 0.12 s Quad Out; back on leave | No scale or tilt; sound stays |
| Hold ≥ 0.45 s (touch) | label pill fades in under the door | `BrickPop`, pitch 1.6, volume 0.1 | fade 0.1 s; hides 1.5 s after release | Appears at once |
| Tap on a disabled door | ±2 px nudge twice | `Denied`, volume 0.3 | 0.16 s | Sound only |
| A badge appears | badge pops 0 to 1.2 to 1 | `Point`, volume 0.3 (Gift ready only; other badges silent) | 0.25 s Back Out | Appears |
| Gift ready / Goals new day | the sticker hops 3 times, 6 px | — | 3 x 0.3 s, then still; again only on the next return to the lobby, at most once per 120 s (`HopCooldownSeconds`) | No hop; the badge carries it |
| Spin! meter gains | dashes light one by one up to the new count | (the ticket gain's own `Point`) | 0.06 s per dash | Set at once |
| Spin! turns ready | dashes turn Good and chase one lap; the wheel art ticks 30° and settles; the tick badge pops | — (the gain already spoke) | chase 0.6 s (`ChaseSeconds`); tick 0.35 s Back Out; then **nothing repeats** | Colour and badge only |
| Doors hide (game, results, menu on phones) | group fades out and moves up 12 px | — | 0.12 s Quad In | Visible = false |
| Doors return | staggered drop-in from the corner | — | 0.18 s Back Out, 0.04 s stagger (7 doors in 0.42 s) | Visible = true |
| Ticket stub value changes | count-up and swell (built, KIT2) | as built | as built | as built |

**Reward moment** (Spin! turning ready, the HUD's one reward beat):
1. *Anticipation (results card, approved HUD3b):* the card's mini meter lights its dashes.
2. *Payoff (back in the lobby, 0-0.42 s):* the doors drop in; the Spin! ring already shows the new count. If it just filled, at 0.45 s the dashes chase once in Good, the wheel ticks, and the Good tick badge pops (0.25 s).
3. *Next goal:* the ring stays Good with the tick badge until the spin; the lobby wheel is the world twin. After a spin the ring empties and shows the earned remainder: the next goal is visible as dark dashes. No words.

**First-session guidance** (stored per profile; each shows once):
- **Help's word:** "Help" shows under the "?" coin in the player's first 2 sessions, until the first tap on Help, and only while the HUD census is ≤ 6 (it retires the moment Goals unlocks, so the count never goes over).
- **Gift:** no teach label. Its first appearance already comes with the built toast "Gift ready! Tap to open" (5 words, a toast), plus the hop and "!" badge.
- **First Spin! ready:** the door grows to 1.15 for 3 s while its ring chases, and a toast says `Prize spin ready!` (3 words). On PL and T, Tix (30 px, "point" mood) and a 3-bob arrow appear under the Spin! door and the toast shows a small wheel. On PP, row 2 sits under Spin!, so Tix rides inside the toast instead and there is no arrow. Once per profile. Reduced motion: no grow and no bob; Tix and the toast stay for 3 s.
- **Goals unlock:** the existing unlock pop, plus 3 hops and the "!" badge.
- **Hold label** on every door, forever, for anyone who forgets.
- The FirstHint arrow and beam to the first cabinet are unchanged.

**Copy.**
- Door words (persistent): `Spin!` · `Style` · `Emotes` · `Goals` · `Mog`.
- Teach word (first sessions only): `Help`.
- Hold, hover and gamepad labels (≤ 3 words): Spin! `Prize wheels` · Style `Style` · Emotes `Emotes` · Gift `Daily gift` · Goals `Daily goals` · Mog `Mog arena` · Help `How to play` · "+" `Get tickets`.
- Toast (new): `Prize spin ready!` (first time only). Existing toasts are unchanged.
- Badges: numbers, `9+`, `!`; ticks and the lock are icons.
- Tablet Spin! count: `%d/%d`.
- Accessible names (the hit box `Name` and the gamepad label) equal the hold labels.

**Accessibility & no-chat check.**

| Check | Result |
|---|---|
| Targets ≥ 44 px, ≥ 8 px apart: doors 56 x 64 / 68 x 78 (phone), 80 x 92 / 96 x 112 (tablet), "+" 44 x 48; gaps 8 (phone), 12 (tablet), 25 between "+" and Style on PP | Pass |
| Text ≥ 16 px: words 16 (phone), 20 (Spin! on phone, all on tablet); badges and labels 16 | Pass |
| Contrast ≥ 4.5:1: cream on the 2 px Outline stroke about 17:1 over any scene; white on `Badge` #C8323C about 5.3:1 (white on `Bad` would be about 3.7:1, which fails, hence the new token); Muted (disabled) on Outline about 8:1; cream on Ink (count tag) about 17:1 | Pass |
| Colour never the only signal: every door has a distinct silhouette and (5 of 7) a word; ready = Good **plus** a tick badge; locked = a lock icon; new = a number or "!" | Pass |
| Reduced motion for every animation (feedback map) | Pass |
| No chat needed: no door relies on chat | Pass |
| Little reading: 5 one-word names, no sentences | Pass |
| Text fits: "Emotes" at 16 px FredokaOne is about 54 px in a 64 px word box. ui-reviewer measures it; if it is over 60, phone doors become 60 wide (the PL row grows by 28 px and still clears the "+" by 26) | Needs Studio |
| Thumb zones: nothing interactive in the bottom 190 px | Pass |
| Gamepad: one selection group; the hold label doubles as the focus caption | Pass (build note) |

**Ethics check** (`player-motivation`).

| Line | Result |
|---|---|
| No loss-framed pressure: no timers or countdowns on any door; badges only say "something is here", never "it will go" | Pass |
| No grinding to exhaustion: Goals' "!" is for a new day's goals, not a "play more" nudge; Gift's hop is limited by a cooldown | Pass |
| Purchases separate from play: the "+" is quiet cream, never badged or animated, hidden when the shop is not offered, and on phones it sits the full width of the screen away from Spin!; the stub no longer opens anything | Pass |
| No pay-to-win | Pass |
| Paid random items: Spin! (tickets can be bought, so a spin is a paid random item) gets **no repeating attention motion**, only one celebration when the meter fills, then a steady Good ring; the ring counts earned tickets (D5; see Q8 for the built code); odds stay on the wheel cards before every spin (HUD5) | Pass, with Q8 |
| Social pressure positive: no counts of other players' activity on doors | Pass |
| Works for a 9-year-old with no Robux: every door works with earned tickets; the "+" is hidden for restricted accounts | Pass |
| Mascot rule: Tix appears only on the first-spin teach, never near the "+" | Pass |

**Text budget.** Words a player sees on the HUD at rest (numbers, `!` and names excluded). `Sprint` is Roblox's own touch button (CAS) and keeps its word until ICON1's `sprint` icon lands.

| Surface (device, state) | Words | Limit (new rule) | What replaced the rest |
|---|---|---|---|
| HUD, PL / PP / T, all doors unlocked | **5** (`Spin!`, `Style`, `Emotes`, `Goals`, `Mog`) + `Sprint` = 6 | 6 | Gift box and "?" coin are icon-only; badges are numbers or icons |
| HUD, first session (Goals and Gift hidden, Help taught) | 4 + `Help` + `Sprint` = 6 | 6 | — |
| HUD, after ICON1 gives Sprint an icon | 5 | 6 | the sprint icon |
| HUD, Spin! ready | 5 (+ Sprint) | 6 | Good ring and a tick, no "Ready" word |
| Hold / hover label (transient, one at a time) | ≤ 3 | ≤ 3 (a label) | — |
| First-spin teach toast | 3 | 6 (toast) | Tix and the arrow |
| Before → after: HUD3a phones 0 (icon-only, failed the cover-the-words test), tablet 4 (Goals, Mog and Gift unlabelled) | → 5 on every device | | |

At most 3 text sizes on the HUD: phone 16 / 20 / 28 (stub); tablet 16 (badges, tag, label) / 20 / 28.

**Immersion.**

| Item | Answer |
|---|---|
| Hero visual | The Spin! wheel sticker with its ring of rim lights, a small copy of the lobby's prize wheel (same Pink rim) |
| Diegetic links | Spin! is Pink like the lobby wheel; Mog is Cyan like the arena; Goals' clipboard ticks equal the quest board's ticks; each door's hold label names the place. Later venue cards: VR-LIGHTS (the lobby wheel's bulbs show your own meter), VR-ATTRACT (the cabinets show Help's steps) |
| What moves, and when | Only on events: press, hover, a badge arriving, a door becoming ready, returning to the lobby. Nothing moves at rest. Spin! never repeats a nudge |
| Cover-the-words test | Wheel = spin; T-shirt = clothes; dancing figure = dance; gift box = gift; clipboard with ticks = to-do list; "?" = help; crown with a zap = a contest, but **not "Mog"**: that word is ours, so Mog keeps its word. Passes for 6 of 7 without words; all 7 with them |
| Arcade materials | Prize-counter stickers (die-cut, glossy, outlined), the gold ticket stub, rim-light dashes (bulbs), Tix. No slabs, plates or discs |

**Quality score** (Direction A; B in brackets).

| Line | Score | Note |
|---|---|---|
| 1. Clarity | 5 [3] | Every door is named by its silhouette and a word before the tap; one primary (the biggest, in the corner, with the only live meter); the stub is plainly a readout. B's thin lines read worse over the scene |
| 2. Feedback | 5 [5] | Press, release, hover, hold, disabled, loading, badge, ready and hide all have sight and sound within 0.1 s, each with a reduced-motion version |
| 3. Reward moments | 4 [3] | The Spin! ready beat is clear and proportionate. Not 5: its payoff is still a HUD effect until VR-LIGHTS puts it on the real wheel |
| 4. Visual appeal | 4 [3] | Coloured, glossy, outlined art with no slabs; gold is still only the stub. **Drops to 2 while emoji placeholders stand in for the sticker art (ICON1, Q4)** |
| 5. Motivation without manipulation | 5 [5] | No repeating nudge on the paid-random door, a quiet "+", earned-only meter, hop cooldown |
| 6. Mobile and access | 4 [4] | 44 px or more, 16 px or more, 5.3:1 badges, hold labels. Not 5: the top-right corner is a stretch for the right thumb on PL, and "Emotes" needs measuring |
| 7. Polish and cost | 4 [3] | About 74 instances for the whole HUD at rest (below); nothing tweens at rest; the hit box never moves |
| 8. Immersion | 4 [4] | The arcade's own prize material, the doors match their places' neon, the wheel is the hero. Not 5: no door lives in the world yet (VR cards) |
| 9. Text load | 4 [4] | 5 one-word names; no sentences; within the new 6-word rule. Not 5 because phones went from 0 to 5 words, on Daniel's call (right for clarity) |

**Daniel's bar** ("top Roblox games, never a prototype, says what it does before a press"): A meets it **once the sticker art exists**. Each door has a recognisable object, a word, depth (outline, gloss, foot shadow), a press you can see, hover and sound, and a badge language. With emoji placeholders it still looks like a prototype, so ICON1 is the gate, not the code.

**Instance budget.**

| Part | At rest | Lazily, when needed |
|---|---|---|
| Standard door (hit `TextButton`, art holder `Frame` + `UIScale`, art `ImageLabel`, word `TextLabel` + `UIStroke`) | **6** | badge +4 (`Frame`, `UICorner`, `UIStroke`, `TextLabel`/icon) |
| Goals | 6 + 3 tick `ImageLabel`s = **9** | badge +4 |
| Spin! | 6 + ring holder + 10 plain dash `Frame`s (no corners) = **17**; tablet + count tag 2 = 19 | tick badge +4 |
| "+" | **3** (`TextButton`, `ImageLabel`, `UIScale`) | — |
| `Doors` group frame | 1 | — |
| Hold label (one, shared by the row) | 0 | +4 |
| Ticket stub (built) | 14 | — |
| **HUD total** | **about 74** (A); about 96 (B: glow strokes and the rail) | — |

**How this replaces what HUD3a built.**

| HUD3a (built, uncommitted) | Becomes | Keep from it |
|---|---|---|
| Ticket stub as a `TextButton` that opens Wheels (before the first spin) or the Shop; "+" tear-off | A `Frame` readout; the tear-off goes; a separate "+" (188,12) opens the Shop only when offered; nothing opens Wheels from the stub | `ticketStub`, count-up, swell, fly target, boost badge |
| Goals: 48 px disc at (188,12), star and 3 bulbs | The Goals door in the row: clipboard sticker with 3 tick boxes, word `Goals`; same unlock rule | `goalsPips` data → ticks; the unlock pop; `newDot` → the "!" badge |
| Mog: 48 px disc at (300,12), cyan ring, sparkle | The Mog door: cyan crown-with-zap sticker, word `Mog`, a lock badge when Duels is off | the menu it opens |
| Daily gift entry at (244,12) (`Config.DailyGift.Entry`) | The Gift door in the row; `Gift.placeEntry` takes the row slot from `HudLayout.doors` | `readyDot` → "!" badge, `doneBadge` → Good tick |
| Dock: PL 2x2 grid of 46 px discs, PP 56 px column, T 148 x 52 `Plate` + `Cap` with captions | Gone. Spin!, Style, Emotes and Help join the top-right row | `Config.Hud.DockOrder` → `Config.Hud.DoorOrder` |
| Spin! ring: 10 bulbs of 5 px at radius 17 | 10 dashes 4 x 8 at radius 23 (phone), 5 x 12 at radius 34 (tablet); Good plus a tick badge when ready; `38/50` on tablet | `ArcadeKit.litBulbs`, `ringPositions`, the transition-only chase rule |
| `UI.arcadeButton` as a HUD control | Panels only (Close, Back) | — |
| Code-review minors | Mog/gift position (Minor 1): gone, the row owns both. Caption and count overlap on T (Minor 3): gone, no plate. Press caching the hit size (Minor 4): gone, the door animates its art holder, never the hit box. Ring counting bought tickets (Minor 2): still open, **Q8** | — |

**New tokens/components** (the main session adds them; nothing inline).
- **`UI.luau` tokens:** `UI.Colors.Badge = #C8323C` (white text 5.3:1). Art hues for door stickers only, never chrome: `UI.Colors.Violet = #9A7BFF`, `UI.Colors.Sky = #4DB8FF`, `UI.Colors.Coral = #FF7A59`. `UI.DoorColors = { Spin = Pink, Style = Sky, Emotes = Coral, Gift = Violet, Goals = Good, Mog = Cyan, Help = Text }` (used by the glyph fallback, the disabled tint and the mockup; real art carries its own colour).
- **`UI.door(parent, opts)`** (new, in `UIArcade.luau`): `id`, `art` (Icons name), `word?`, `label` (hold/hover/gamepad), `primary?`, `size` ("phone" | "tablet"), `onClick`. Fixed hit box; animates only `Art` (a holder with `UIScale`). Returns `{ button, setBadge(kind, value), setState("default" | "disabled" | "loading"), setWordVisible(bool), hop(), pulseReady() }`. ≤ 6 instances at rest.
- **`UI.spinRing(door, opts)`**: 10 dashes from `ArcadeKit.ringPositions`, each rotated to its angle (plain frames, not a `CanvasGroup`); `set(lit)`, `setReady(bool)`, `chase()`.
- **`UI.holdLabel(row)`**: one shared label pill, shown on hover (0.3 s), hold (0.45 s) and gamepad selection.
- **`HudLayout.doors(viewport, visibleIds, touch)`** (pure, shared, Lune spec): returns slots per the table above (PL one row, PP two rows split after `PortraitRowOne` doors, T one row) plus `chipTop` and `toastRect`.
- **`Config.Hud`** (new keys; remove `CompactCell`, `CompactTop`, `CompactLeft`, `NarrowCell`, `WideSize`, `MogSize`, `MogLeft`, `DockOrder`): `DoorOrder = { "Spin", "Style", "Emotes", "Gift", "Goals", "Mog", "Help" }`, `DoorWords = { Spin = "Spin!", Style = "Style", Emotes = "Emotes", Goals = "Goals", Mog = "Mog" }`, `DoorLabels` (the hold labels above), `Door = { phone = { size = Vector2.new(56, 64), art = 40, word = 16, gap = 8, top = 8 }, tablet = { size = Vector2.new(80, 92), art = 56, word = 20, gap = 12, top = 12 } }`, `SpinDoor = { phone = { size = Vector2.new(68, 78), art = 36, word = 20, ringRadius = 23, dash = Vector2.new(4, 8) }, tablet = { size = Vector2.new(96, 112), art = 52, word = 20, ringRadius = 34, dash = Vector2.new(5, 12) } }`, `RingStartDegrees = 18`, `PortraitRowOne = 2`, `RowTwoTop = 94`, `TabletShortSide = 700`, `BadgeSize = { phone = 22, tablet = 26 }`, `PlusLeft = 188`, `PressScale = 0.88`, `PressDrop = 2`, `HoverScale = 1.08`, `HoverTilt = -6`, `HoldSeconds = 0.45`, `HoverLabelSeconds = 0.3`, `Hops = 3`, `HopPixels = 6`, `HopSeconds = 0.3`, `HopCooldownSeconds = 120`, `DropInSeconds = 0.18`, `DropInStagger = 0.04`, `HideSeconds = 0.12`, `TeachSessions = 2`, `TeachScale = 1.15`, `TeachSeconds = 3`, `BelowDoorsGap = 8`. Keep `SpinBulbs = 10`, `TapVolume = 0.3`.
- **`Config.DailyGift.Entry`:** removed (the row places the Gift door).
- **Profile flags** (client-side teach state; game-designer and code-reviewer to confirm where they live): `taught.help`, `taught.spinReady`; `seenItems` for the Style and Emotes count badges (if not already tracked).
- **`Icons.luau` / ICON1 change (Q4):** door art as **full-colour sticker PNGs**, 128 x 128, art inside 112, with a baked Outline edge (about 10 px at 128, so 3 px at 40) and a 6 px foot shadow, plus a **white silhouette** of each for the disabled and press tint: `door_spin` (two-tone Pink and cream wedges, cream hub, cream pointer; **no gold**), `door_style` (Sky T-shirt on a hanger hook), `door_emotes` (Coral dancing figure, arms up, with a cream music note), `door_gift` (Violet box, cream ribbon and bow), `door_goals` (Good clipboard, grey clip, 3 empty cream boxes with lines; ticks are code), `door_mog` (Cyan crown with a cream zap in the middle), `door_help` (cream coin with a Muted rim and an Outline "?"), `plus` (cream chunky plus). White icons as before: `check`, `lock`, `spinner`, `sprint`. Glyph fallbacks (🎡 👕 💃 🎁 📋 👑 ❓ ➕) are placeholders only. The mockup's SVGs show the intended shapes, colours and weight.
- **Sfx:** nothing new (`BrickPop`, `Point`, `Denied`).
- **`hangout-ui-style`** (Daniel to approve; the main session edits it): the HUD rule becomes "no sentences; one word per door; at most 6 words"; "nothing animates at rest" gains the exception "attention hops on an event, at most 3, with a cooldown, never on a paid-random door"; "no plates on the HUD".

**Acceptance criteria** (measure with `scripts/studio/measure-ui.luau` on PL 750x381, PP 401x778, T 1375x1032).
- [ ] Lune spec `hudlayout.spec`: `HudLayout.doors` returns exactly the slot table above for PL, PP and T with all 7 doors; with Goals and Gift hidden the rest close up toward the corner; no two hit boxes are closer than 8 px (12 on T); nothing inside the bottom 190 px.
- [ ] Every door's hit box is at least 56 x 64 (phone) and 80 x 92 (tablet); the "+" is 44 x 48 at (188,12); measured positions are within 1 px of the table.
- [ ] Text census on the HUD at rest: ≤ 6 words on each device, counting `Sprint`; door words exactly `Spin!`, `Style`, `Emotes`, `Goals`, `Mog`; no word under 16 px; no word clipped (`TextFits` true); "Emotes" fits its box.
- [ ] No `Frame` with a visible background sits behind any door (no plates): every door's hit box and art holder have `BackgroundTransparency = 1`.
- [ ] The ticket stub is not a `GuiButton` and `Active = false`; the "+" exists only when `shopOffered()`; tapping the stub does nothing.
- [ ] Press: the art's `UIScale` reaches 0.88 within 0.1 s of `InputBegan` and `BrickPop` plays; the hit box's `Size` and `Position` never change.
- [ ] Hold 0.5 s on Help shows `How to play` and releasing does not open the menu; a quick tap opens it.
- [ ] Spin! ring: `("tickets", 30)` on a fresh profile lights 6 dashes; 20 more turns all 10 Good, pops the tick badge and plays one chase; 2 s later no tween is running and nothing repeats.
- [ ] Gift ready: the "!" badge shows and the door hops 3 times; returning to the lobby within 120 s does not hop again.
- [ ] Badges: Style shows the count of unseen items and clears on opening; white on `Badge` measured ≥ 4.5:1.
- [ ] Hidden in a game and with a menu open on phones (C3); doors return with the staggered drop-in; with reduced motion no door tween is created.
- [ ] Tournament chip and toasts never overlap a door: chip top = lowest door bottom + 8 on each device; PL toast inside x 12-278.
- [ ] Instance count under the `Doors` group at rest ≤ 60 (A).
- [ ] Cover-the-words: with all text transparent, the reviewer names 6 of 7 doors from the screenshot.

**Questions for Daniel** (each with a recommendation):
1. **Direction:** A (prize-counter stickers) or B (neon signs on a rail)? *Recommend A.*
2. **Words:** 5 doors keep a persistent word (`Spin!`, `Style`, `Emotes`, `Goals`, `Mog`); Gift and Help are icon-only, with their word on first sessions (Help), on hover and on press-and-hold. That stays within 6 words, counting Roblox's `Sprint`. *Recommend yes.* (Alternative: all 7 worded, which needs the limit raised to 8.)
3. **Three new art hues** for door stickers only (Violet, Sky, Coral; never chrome or panels), with Pink and Cyan kept for the place doors and Good for Goals. *Recommend yes.*
4. **ICON1 changes:** the 7 doors and the "+" become full-colour sticker PNGs (plus a white silhouette each) instead of white glyph icons. *Recommend yes.* Without this, Visual appeal is 2 and the bar is not met.
5. **Spin! attention:** one celebration when it fills, then a steady Good ring and tick badge, with **no repeating pulse** (a spin is a paid random item). Gift and Goals may hop 3 times, again on a return to the lobby, at most once per 120 s. *Recommend yes.*
6. **Phone portrait:** two right-aligned rows (Spin! and Style, then the other 5), or a single right-hand column? *Recommend two rows*: it keeps your "top-right row" and the chip keeps its full width.
7. **Moving approved geometry:** the tournament chip goes under the doors (PL y 94, PP y 166, T y 132) and toasts hang under the stub (PL x 12-278). This changes approved HUD4 positions and the C2 card-bottom check must be re-measured. *Recommend yes.*
8. **What the Spin! ring counts** (carried from the HUD3a code review, Minor 2): earned tickets only (D5 as written; the code must change for unrestricted places) or every spendable ticket? *Recommend earned only*: bought tickets never light the HUD's nudge.
9. **Door order** from the corner: Spin!, Style, Emotes, Gift, Goals, Mog, Help. *Recommend yes.*
10. **Press-and-hold labels** on touch (hold 0.45 s shows the name and cancels the tap). *Recommend yes.*
11. **Style guide edits** (the 6-word HUD rule, the event-only hop exception, "no plates on the HUD"). *Recommend yes.*
12. **Badge red:** a new darker `Badge` token (#C8323C), because white on `Bad` is about 3.7:1. *Recommend yes.*

**Mockup** — docs/ui/hud-doors.html

## Built as (2026-11-02, card HUD3a-v2)

Built: the ticket readout (a plain stub), the shop "+", seven sticker doors in `DoorLayout` slots (`client/Door`, `client/Doors`), press-and-hold names (touch) and hover names (mouse), badges (count, "!", tick, lock), the Spin! dash ring (earned tickets only, one chase when it fills, Good with a tick), Gift and Goals as doors, drop-in on return, and `Doors.below()` for toasts, the first-hint line and the tournament banner (they re-place when a door appears or the screen turns). Checked in Studio against the brief on phone landscape, phone portrait and a wide desktop.

Differences from this brief:
- Toasts, the hint line and the banner are **centred under the doors** (`Doors.below()`), not left-aligned under the stub; the banner keeps its old gap below the hint lane (`Config.Tournament.BannerTop - 70`).
- The row wraps to another line when a door would reach the readout and the "+" (`Config.Doors.LeftBound`), so narrow phones (360 wide) get three short rows.
- The Spin! tablet tag `38/50` is built (`setMeterText`); Goals shows a small Good count badge until the sticker PNG is uploaded (the ticks are placed for the PNG).
- Instance count under `Doors` is about 82 at rest (badges and tags build lazily); the 60 budget was for the brief's smaller door.

Not built yet (each its own follow-up): the Help word for a player's first 2 sessions, gamepad selection, the first-Spin Tix arrow and toast, Style and Emotes count badges, the Mog lock and the Emotes-while-seated disabled state, the loading spinner, the "+" hold label. The welcome toast and first-hint pitch ("Play arcade games, win style, mog your friends in the arena.", 11 words) is Daniel's decided pitch copy and is over the in-play text budget while it shows: Daniel decides.

## Rebalance (2026-11-03, after the VR9 cutover; session hud-balance)

Daniel's feedback on the live HUD, and what changed (supersedes the layout above where they differ):

| Feedback | Change |
| --- | --- |
| The aura oval was much bigger than the ticket count; the ticket count had empty room | Ticket readout 136x44 (was 168x48). Daniel then asked for the aura chip to go altogether (the plate over the head already shows it): `AuraChip` keeps only the "+N" pulse, the title popover and the toasts, resting under the readout (`Config.Aura.Chip.Pos`, width capped at 220). |
| The `+` beside the tickets looked odd | It is docked on the readout's rounded end (44 px gold cap, 10 px overlap, a bold drawn plus), like the add button of a currency pill in the top games. |
| Some doors had a word, some did not; Spin!'s word sat low | Every door has a word (Style, Emotes, Battle, Help, Gift, Goals, Spin!). The word is the last line of each door's box, and doors that share an edge share a baseline. Spin!'s "20/50" count is inside the art, on the wheel's lower edge, on every device. |
| Use the rest of the screen: Spin, Gift, Goals bigger, bottom corners | Gift and Goals (72x86 px on a phone) sit bottom left and Spin! (92x104) bottom right, 200 px in from each side (250 on a tablet) so the thumbstick and jump zones stay free; on a phone held upright they sit just above the bottom 190 px (left edge and right edge). With a mouse they go to the corners. The top-right row keeps Style, Emotes, Battle, Help (two rows of two upright). |
| The check mark in the Daily Gift was small and thin | `DrawnIcons` "tick" redrawn bold (4.4 of 20 units thick, 90% of the square wide); used for the Gift door's "claimed" badge, the ink mark on a stamped tile (two thirds of the ring) and the "Stamped today." line. |

Word sizes: 16 on the top doors; 20 under the bottom doors on a phone (26 on a tablet), so one row has one size. The top doors share the readout's top edge (y 12). Seven words show at once (the brief's cap was six; Daniel asked for a word on every door; "Help" is the one to drop if it is too busy).

Numbers: `Config.Doors` (Top, BottomLeft, BottomRight, Kind, Phone/Tablet), `Config.UIKit.Stubs.hud`, `Config.Aura.Chip`, `Config.DailyGift.Tick`; the layout is `DoorLayout.slots(size, present, touch)`.

### Round 2 (2026-11-03, after Daniel's playtest)

| Feedback | Change |
| --- | --- |
| The `+` overlapped the readout and looked off; big counts must not clip | The `+` sits `Config.Doors.PlusGap` (10 px) right of the readout (the readout swells 12% when tickets land), a white heavy-font plus on a dark outline on the gold cap. The ticket number never goes below `Config.UIKit.StubReadable` (20 px): 12,450 stays whole at 20-22 px, 123,456 shortens to 123K, 99,999 to 99,999 or 99.9K by box (`ArcadeKit.formatShort`). |
| Goals above Gift, not beside it | Bottom-left column: Gift on the bottom edge, Goals one gap above; Gift and Spin! share the baseline. |
| Spin! bigger, and it should draw the eye when a spin is affordable | Phone 108x122, tablet 150x164. A soft halo breathes behind the wheel (1.6 s, 0.6 Hz; transparency 0.88 to 0.68) only while tickets cover the first wheel and no menu or results card is open; never with reduced motion (`Door.setPulse`, `Config.Doors.Pulse*`). |
| The check read as two bare lines | `DrawnIcons` "tick" takes `{ outline, sparkle }`: white fill, dark outline, and a small sparkle on the Gift tile and status line; the Gift badge and Goals ticks use the outline. |
| Redundant tooltips run off the screen | `Config.Doors.Labels` is empty; a door with no label has no pill and a touch hold on it still taps. A pill that does show flips above the door and stays on screen. |
| "Arena" is ambiguous | The word is "Battle". |

Decision recorded (Daniel, 2026-11-03, round 2): the brief and the style guide say a prize wheel never pulses; Daniel asked for a gentle repeated glow on Spin! while a spin is affordable, so that rule has this one exception. It is a soft halo behind the wheel (0.6 Hz, transparency 0.88 to 0.68, nothing sharp), only while the ring is full (tickets EARNED cover the first wheel, never because tickets were bought), stopped with reduced motion, while any panel is open or a results card is up, and off the moment the ring is not full.

## Declared sizes (2026-11-08, ticket ui-hud-tablet-scale, R-0038, UI-05 and UI-06; supersedes every size table above)

These are the built numbers (`Config.Doors.Phone`, `Config.Doors.Tablet`, `Config.UIKit.Stubs`); `tests/specs/doorlayout.spec.luau` fails if this table and `Config` drift apart. Hit boxes, w x h px:

| Door | Phone (PL, PP) | Tablet / desktop (T) | Tablet over phone |
| --- | --- | --- | --- |
| Top row: Style, Emotes, Battle, Help | 56 x 64 | 80 x 92 | 1.43 x 1.44 |
| Goals and Gift column | 72 x 86 | 104 x 124 | 1.44 x 1.44 |
| Spin! (the primary door) | 108 x 122 | 150 x 164 | 1.39 x 1.34 |
| Ticket readout | 136 x 44 | 170 x 55 | 1.25 x 1.25 |
| Shop "+" | 44 x 44 | 55 x 55 | 1.25 x 1.25 |

- **Three door sizes on purpose (UI-06).** Spin! is the main action and the biggest; Goals and Gift are the big daily doors in the bottom-left column; the four top doors are the quiet row. The Goals and Gift column is not meant to match the top row: it is 1.29 times the top row's width and 1.34 times its height. The rule that holds on every device is the order Spin! > Goals and Gift > top row, with Spin! at least `Config.Doors.SpinOverBig` (1.3) times the column both ways.
- **The tablet scale (UI-05).** A tablet (`DoorLayout.device` = "tablet": a screen not short and at least `Config.Hud.NarrowWidth` wide) draws every door at least `Config.Doors.TabletOverPhone` (1.25) times its phone size each way, with a 12 px gap and a bigger art box, word and badge. The readout and the "+" grow 1.25 times too (`Config.UIKit.Stubs.hudTablet` 170 x 55, `Config.Doors.TabletPlusSize` 55 x 55, plus 42 px); `DoorLayout.readout(size)` returns their positions. On a 1032 px screen the top door is 7.8 percent of the width (it was 5.4) and the readout 16.5 percent. The phone layout does not change.
- **The tournament banner** docks at the top edge between the readout and the doors' row (`TournamentLayout.strip`), 60 to 80 px tall; under the doors' row only on a phone held upright (`docs/reviews/ui-hud-tablet-scale-build.md`).

## Centring rules (R-0049 phase 2, 2026-11-18, `docs/reviews/hud-centring-audit-build.md`)

- **Ticket pill:** the coin and the number are one group centred in the capsule (`ArcadeKit.stubGroup`, `UI.ticketStub` option `centerGroup`, used by the HUD readout); it moves as the number grows.
- **Earned-today bar:** as wide as the whole pill-and-"+" cluster (`DoorLayout.readout.poolSize`: 190 phone, 235 tablet). The 10 px gap between the pill and the "+" (`Config.Doors.PlusGap`) stays as designed.
- **Margins:** the readout and the top doors keep `Config.Doors.Margin` (12) each side. The bottom row keeps the thumb-zone inset (200 phone landscape, 250 tablet, 12 phone upright) on both sides, equal left and right while Goals/Gift and Spin! are both present. A lone Spin! row (Goals and Gift hidden) is left as designed: nothing balances it.
- **One axis for the notices:** while the tournament banner shows, the hint line takes its centre and width (`TournamentLayout.shared`); on a phone held upright the banner is centred between 8 px margins (no left menu column). Toasts share the axis where nothing is in the way.
- **Clear of the doors:** a hint line or toast never covers the bottom-left column (`DoorLayout.roomAbove`, `noticeSpan`; `Config.Doors.NoticeGap` 8): the hint is cut to the room above Goals (hidden under `Config.Doors.NoticeMinHeight` 36), a toast moves to the band right of the column. Both stay right of the ticket pill, "+" and bar while they are beside them (`DoorLayout.readoutLimit`); on a phone held upright notices start under the bar (`DoorLayout.below`).
- **Toast cards draw over their panel:** the `Toasts` gui is `ZIndexBehavior.Sibling`, so a card's text can never hide behind its own panel (R-0050). One toast at a time: a new notice, ribbon or card takes the spot from the older one.

## HUD fixes (2026-11-25, R-0060; supersedes the numbers above where they differ)

Brief and numbers: `docs/ui/gate-hud-fixes.md`. `tests/specs/doorlayout.spec.luau` asserts them. The door sizes in "Declared sizes" do not change.

- **Plus.** Four drawn bars, all centred on the button (`DoorLayout.plusBars`, `Config.Doors.PlusMark`). The text plus is gone.
- **Ticket cluster.** One gap of 8 px (`Config.Doors.PlusGap` = `Config.UIKit.PoolBar.gap`). The ticket swell is 1.08.
- **Today bar.** Corner 12, dark outline, no inner track box. The gold fill sits 4 px inside. The ticket icon and the words are one centred group.
- **Spin!.** On a wide touch screen its right edge is the Battle door's right edge. It keeps one rect when Gift and Goals hide. On a tablet the bottom doors use the Jump button's bottom line (90 px).
- **Meter.** "Earn 38" with a ticket icon, or "Ready!" on green. The tag hides when bought tickets already pay for the wheel (`DoorLayout.spinTag`).
- **Top doors.** Help, Battle, Emotes, Style, left to right and then top to bottom, on every device.
