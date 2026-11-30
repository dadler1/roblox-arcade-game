## UI brief: panels that fit their content (Results, Shop, wheel reveal, Goals)
Card: `gate-panel-fixes` (R-0061) · Trends brief: current (review again by 2026-12-31) · Mockup: `docs/ui/gate-panel-fixes.html` (hash `#shop/unequal` and so on)

Layout only. No price change. No change in `ShopService` or `ProcessReceipt`. Where this brief and an older brief disagree on a panel size, this brief wins for these four panels. The wheel list does not change.

**Player goal and moment.** The player has a result, wants tickets, has a prize, or wants a goal. In 10 seconds the player reads the one fact and presses the one button.

**Trend and benchmark.**
- Trend followed: honest and proportionate offers, no loss framing, cues that work without chat. It removes the badge when the packs are equal.

| Pattern in good mobile games | Source (rating) | What ours does better |
|---|---|---|
| A dialog takes the height of its content | `principles.md` S01 (H), S24 (M) | The height comes from pure functions, and a spec holds it |
| An empty state gives the reason and one action | S15 (M) | "Go" points to a real free cabinet in the world |
| Gain, then next goal, then one action | S01 (H), S35 (M) | The next goal uses the same words as the HUD meter |
| A value tag only when it is true | S06 (H), S30 and S31 (M) | The tag is calculated from the live prices and is absent on a tie |

Sources were opened on 2026-11-25 for `principles.md`. No new research was necessary.

Reference patterns (`docs/ui/references/README.md`): 1 colour with meaning, 2 chunky parts, 3 title tab, 4 blocks with art, 6 price in the button, 8 tight and even space.

**Lessons applied** (`docs/quality-lessons/ui-designer.md`): 11-02 overlap audit on every state; 11-02 negative space; 11-02 plus button (none on results or reveal); 11-02 wheel balance; 11-03 X and siblings; 11-04 large numbers; 11-25 gate shots.

### Design plan (tokens first)
- Colour: `Panel` #1A1430, `PanelLight` #2C2446, `Primary` #FF705C, `Accent` #FFC440 (tickets only), `Good` #5AC878, rarity colours.
- Type: `UI.Font` 26 (title), 20 (name, button), 16 (rest). `UI.BodyFont` 16 for the shop footer. The stub number stays 48 or 26.
- Layout: the panel hugs one centred stack. Spare tablet room goes to the prize art, not to blank panel.
- Principle: no new decoration. Each pixel is content or a gap of 4 to 24.

**Critique of the mockup against the plan.** (1) Without the badge, the two shop rows differ only in name, numbers and ticket art. This is true to the offer, and it is the weakest screen. (2) The Goals locked panel is small on a tablet, so its icon and button column grow on wide. (3) The shop shows two coral buttons, which breaks P02; kept, see open items. (4) The tablet spin view keeps blank room above and below the odds strip, inside its column only; no full-width band.

Design review lens: Q1, Q2, Q4, Q6, Q8, Q11, Q12 pass in the mockup. Q9 is not verified until Studio captures exist. No new colour or font.

## Sibling table
| Element | Size short / narrow / wide | Word and baseline | Icon | Corner, outline | Source |
|---|---|---|---|---|---|
| HUD Spin meter tag | 24 high, auto width | "Earn %d" / "Ready!", on the wheel's lower edge | ticket, per tag | 999, 2 | `Door.luau`, `DoorLayout.spinTag` |
| Results meter tag (changed) | 96x24, all | same words, on the ring's lower edge | same | same | `Results.luau` |
| Results Done / Again | 170x48 | centred, 20 to 32 (kit) | none | 16, 3 | `GameLayout` |
| Shop Buy (changed) | 144x56 / 361-16 = 345x48 / 144x56 | one line, 20 | none | 16, 3 | `Menus.luau` |
| Goals Go, empty (changed) | 160x52 | "Go", centred, 20 | `play` | 16, 3 | `Quests.luau` |
| Goals row Go | 80x44 | "Go" | `play` | 16, 3 | `Quests.luau` |
| Reveal Done / Wheels | 161x44 / 361x44 / 176x52 | centred | `left` on Wheels | 16, 3 | `WheelMenu.luau` |

Differences: the empty-state Go is larger than the row Go because it is the only action. The narrow Buy is full width so that the name keeps one line. The Results tag is a fixed 96 wide so that the layout is pure; the HUD tag keeps auto width.

## Numbers that must hold
1. Largest full-width empty band is at most 20% of panel height; inner margin is at least 12 px (each panel, each device, tolerance 0).
2. Shop height: 288 (short, wide), 400 (narrow). Restricted or unavailable: 136. Never more than screen height less 32.
3. Results height: `256 + D + B + N`, at most screen less 16 (short, narrow) or 32 (wide). D = 22 (short, wide) or 44 (narrow); B = 20 with a best line; N = 20 for each note line. Spacer 16, and 4 at least when capped.
4. Reveal: wheel bottom to panel bottom is at least 24 px (short, wide) in spin and reveal. Narrow: the buttons are 12 px (±1) from the panel bottom.
5. "Best value" shows only if one enabled, priced pack has strictly more tickets for each Robux than every other enabled, priced pack, and there are 2 or more such packs. Compare `a.tickets * b.price > b.tickets * a.price`.
6. Buy: `TextWrapped = false`, text 16 to 20, 144 wide or full row, at least 47 high; "Buy R$ 150" on one line. Pack name box at least 224 px wide on 401x778, one line.
7. Goals locked: one button 160x52, reason at most 8 words, panel 420x248 / 385x248 / 480x286.
8. Results meter text equals `DoorLayout.spinTag(earned, cost, balance)`; nil hides the tag; "x/50" appears nowhere.

## Layout, per panel
All coordinates are relative to the panel (x, y, w, h). The panel is centred in the safe area, except Results on short. Panel padding is 12 and the header row is 52 (y 12 to 64). The X is 44x44, 12 from the top and right.

### Shop
Rule: `h = 12 + 52 + row + 12 + row + 12 + 44 + 12`. Narrow means screen width below `ShopStackBelow` (500).

| Region (parent) | short and wide, 520x288 | narrow, 385x400 | Built by |
|---|---|---|---|
| Pack 1 (list) | 12, 64, 496, 72 | 12, 64, 361, 128 | `UIListLayout` gap 12, padding 8 |
| Pack 2 (list) | 12, 148, 496, 72 | 12, 204, 361, 128 | same |
| Footer (body) | 12, 232, 496, 44 | 12, 344, 361, 44 | in the same list |
| Art (row) | 8, 8, 56, 56 | 8, 8, 56, 56 | fixed |
| Name (row) | 76, 8, 260, 28 | 76, 8, 277, 28 | 20 px, one line |
| Count and tag (row) | 76, 40, 260, 24 | 76, 40, 277, 24 | horizontal list, gap 8 |
| Buy (row) | 344, 8, 144, 56 | 8, 72, 345, 48 | anchored right / under |
| Largest band | 12 px = 4% | 12 px = 3% | |

- The badge sits in the count list in all modes. Delete `ShopTagRow` and the third line.
- The gold row stroke and the badge go together. No badge means two `Outline` strokes.
- Short screens under 320 usable: `rowH = clamp(floor((available - 144) / 2), 60, 72)`, art stays 56 or less.
- Restricted and unavailable: 520x136 / 385x136, message at 12, 64, w, 60; unchanged strings; the X is the exit. Loading: full height, two blank rows, "Loading…" in the first, no height jump.

### Results (`GameLayout.results`, new option `fit = true`, passed by `Results.luau`)
Without `fit`, the function does not change, so `gamelayout.spec` stays valid. Widths do not change (550 / 385 / 560). With `fit`: height per number 3; short x = `safe.w - 8 - w`; y = `(safe.h - h) / 2` in all modes; x centred on narrow and wide.

| Region | Rect (base: no best, no note) | short 550x278 | narrow 385x300 | wide 560x278 |
|---|---|---|---|---|
| Header | 12, 12, cw, 44 | cw 526 | 361 | 536 |
| Title | 12, 60, cw, 32 | | | |
| Detail | 12, 96, cw, D | 22 | 44 | 22 |
| Hero | y after Detail + 8, h 72 | y 126 | y 148 | y 126 |
| Stub | `gx`, hero y, stubW, 72 | gx 121 | gx 38.5 | gx 126 |
| Meter ring | tag column + 16, hero y + 4, 64, 64 | x 349 | 266.5 | 354 |
| Meter tag | column x, hero y + 48, 96, 24 | x 333 | 250.5 | 338 |
| Best, Note | after hero + 4, 20 each | | | |
| Buttons | y = h - 60, h 48 | y 218 | y 240 | y 218 |
| Largest band | | 16 = 6% | 30 = 10% (one-line detail) | 16 = 6% |

- `gx = (w - (stubW + 12 + 96)) / 2`. This centres the hero row, which is left-aligned today.
- Maximum stub width is `cw - 108`. Mockup widths for large gains: `+1,234,567` is 339 (short, wide, 48 px) and 225 (narrow, 26 px).
- Heights: best only or one note 298 / 320 / 298. Best and one note 307 / 340 / 318. Best and two notes on short does not fit: the client drops the best line (as today).
- The stage `UIScale` and the 44 px rule do not change; a larger button adds to the height.

### Wheel spin and reveal (`WheelLayout`)
One size for both views. Calculate it at spin start with the item's perk flag (the result is already known), so the panel never resizes. `RevealClear = 12`.

| Region | short 594x288 | narrow 385x600 (perk 622) | wide 864x528 |
|---|---|---|---|
| Wheel | 24, 64, 200, 200 | 52.5, 64, 280, 280 | 24, 64, 440, 440 |
| Side column | 240, 64, 330, 200 | 12, 360, 361, 228 (250) | 480, 64, 360, 440 |
| Card | y 78, h 116 (perk 65, 142) | y 360, h 120 (142) | y 82, h 340 (perk 66, 372) |
| Art | 92, left | 96, left | 200, centred on top |
| Buttons | y 206 (219), two of 161x44 | y 492 (514), two of 361x44, gap 8 | y 434 (450), two of 176x52 |
| Wheel to panel bottom | 24 | not applicable | 24 |
| Largest band | 38 = 13% (perk 25 = 9%) | 12 = 2% | 42 = 8% (perk 26 = 5%) |
| Spin view band | column only | 90 = 15% (perk 101 = 16%) | none full width |

- Rule: side modes `w = 24 + wheel + 16 + side + 24`, `h = 12 + 52 + wheel + 12 + 12`. Narrow `h = 12 + 52 + 280 + 16 + card + 12 + 96 + 12`.
- Changes: short wheel 204 to 200; wide side 440 to 360, art 150 to 200, card content stacked and centred (top to bottom: art, rarity, name, shelf, perk; gaps 12 after art, then 4).
- Wide shelf row: width `ShelfGlyph + ShelfGap + shelfTextWidth(text)`, centred. The inner `Count` size expression does not change (the spec pins it).
- Layout and client must agree: Done and Wheels are 50/50 (the client does this; the layout says 40/60 today).
- Screens below about 317 usable: wheel = `min(S.wheel, bodyH - 12)`; a perk card can need 4 px more at 302 usable; the builder reduces card padding to 8 there.

### Goals (`Quests.luau`, sizes from a pure function)
Set the window's size cap in each `renderPanel`, from the state, before it reads `panel.AbsoluteSize`. Decide `compact` from the available height (`gui height - 32 < CompactBelow`), not from the panel height.

| State | short | narrow | wide |
|---|---|---|---|
| Locked, loading, error | 420x248 | 385x248 | 480x286 |
| Unlocked (3 goals) | 640x284 | 385x518 | 640x586 |

| Locked region | short | narrow | wide |
|---|---|---|---|
| Lock icon | 178, 64, 64 | 160.5, 64, 64 | 192, 64, 96 |
| Reason | 12, 140, 396, 28 (20 px) | 12, 140, 361, 28 | 12, 172, 456, 34 (26 px) |
| Button | 130, 184, 160x52 | 112.5, 184, 160x52 | 160, 222, 160x52 |
| Largest band | 16 = 6% | 16 = 6% | 16 = 6% |

Unlocked rule: compact `h = 76 + max(rows, right column)` = 76 + 208; else `h = 76 + n*rowH + (n-1)*8 + 8 + weekly + 8 + 44 + 8 + 22`.

**What "Go" does** (existing client functions only):
1. `closePanel()`.
2. `local target = nearestSeat(function(g) return inList(Q.Arcade, g) and Config.SeatsRequired[g] == 1 end)`. This is the nearest free one-player cabinet.
3. `Pointer.show(target, Q.ShowMeSeconds)` draws the beam and arrow for 25 s. It does not move or seat the player.
4. Result "ok": `Sfx.play("Point", 0.5)`. "here": `showNote("You're right here!", "flag")`. No target: `showNote("Nothing free to show right now", "help")`.
Put steps 3 and 4 in one local function that `showMe` also uses.

**Intended overlaps.**

| Layer | Covers | Reason | `IntendedOverlap` |
|---|---|---|---|
| Results bulbs | card top edge | existing | `GameLayout.Reasons.bulbs` |
| Meter ring | spin icon | existing | `Reasons.meter` |
| Meter tag (new) | ring lower 20 px | as on the HUD | "the count sits on the wheel's lower edge" (`Reasons.meterTag`) |
| Wheel pointer, hub, burst | wheel, body | existing | unchanged |

**No-overlap check** (state against device; all pass by arithmetic, Studio not run).

| Screen, worst state | short | narrow | wide |
|---|---|---|---|
| Results, large gain, best, note, rematch | 307 of 323; buttons 356 in 526: pass | 340; group 333 in 385; buttons 356 in 361: pass | 318: pass |
| Shop, badge shown | text 260, tag ends 270 < Buy 344: pass | tag ends 270 < 353: pass | as short: pass |
| Shop, "Coming soon" | 11 characters in 144: pass | 345: pass | pass |
| Wheel, perk, long name | block 198 in 200: pass | 250 in 250: pass | 436 in 440: pass |
| Goals, locked, error, loading | gaps 12 and 16: pass | pass | pass |
| Goals, unlocked | 284 of 291: pass | 518 of 688: pass | 586 of 600: pass |

**Spacing and centring.** Margin 12, row gap 12, block to button 12 or 16, header to body 8. Wheel group, Results hero row, buttons and the Goals stack are centred (±1 px). Cut: Results spare spacer, shop footer anchor and third badge line, wheel panel full-screen size, Goals fixed 600 height.

## States
| Panel | Default | Empty or locked | Loading | Error | Disabled or pending | Success |
|---|---|---|---|---|---|---|
| Results | gain, meter, Done or Again and Leave | `+0` or Done stub, unchanged | none | meter tag hidden if nil | none | count-up, flight |
| Shop | two rows | restricted 136 high | blank rows | unavailable 136 high | "Coming soon"; "…" | Roblox prompt |
| Wheel | spin | no item: "Prize saved. Rejoin to see it." | spin | same | X disabled while turning | reveal |
| Goals | unlocked | locked: icon, reason, Go | "Loading goals…" | "Couldn't load goals.", Try again | swap states unchanged | Go shows beam |

**Dismissal.** Every panel keeps `UI.closeButton` at top-right. Exception: the wheel X is disabled while the wheel turns.

## Feedback map
| Trigger | Visual | Sound | Motion | Reduced motion |
|---|---|---|---|---|
| Any button | kit press | `BrickPop` (kit) | 0.94, 0.08 s | no tween |
| Results open | card pop, count-up, ring, flight | `Point` | unchanged | final values at once |
| Reveal | card settles, burst | `Collect` | 0.92 to 1, 0.2 s | static |
| Buy pressed | "…", others inactive | kit | none | same |
| Goals Go | panel closes, beam | `Point` | none | same |

**Reward moment.** Unchanged timing. Results: gain (largest number), then "Earn N" or "Ready!", then one coral button. Reveal on tablet: the prize art grows from 150 to 200.

## Copy
"Done", "Again", "Leave", "Earn %d", "Ready!", "Buy R$ %d", "Coming soon", "Best value", "+%s tickets", "Spend tickets on prize wheels. You can earn everything by playing.", "Wheels", "Play 1 game to unlock goals", "Go", "Loading goals…", "Couldn't load goals.", "Try again", and the two unchanged shop messages. Pack names come from `Config.Products` and do not change.

## Text budget
| Surface | Words (names and numbers excluded) | Limit | Picture instead of words |
|---|---|---|---|
| Results | about 10, up to 15 with notes | 20 | stub, ring |
| Shop | 18 (20 with the badge) | 20 | ticket art |
| Shop restricted | 14 | 20 | existing string |
| Wheel reveal | about 6, up to 10 with perk | 20 | prize art, pips |
| Goals locked | 8 | 20 | lock icon |

Three text sizes or fewer for each surface, plus the Results stub number (existing).

## Immersion
Hero art: ticket stub (Results), ticket plates (Shop), prize (reveal), padlock (Goals). World: the Go beam. Motion: only on events. Cover the words: stub and number, tickets beside coral buttons, wheel and prize, lock above a play button all still read. Materials: cabinet panel, neon trim, marquee bulbs, tilted tab.

## Checks
- Accessibility and no chat: pass (44 px or more, 16 px or more, rarity has pips and a word, ready has a word, no chat).
- Ethics: no countdown pass; no loss framing pass; truthful value claim pass; no shop link on results or reveal pass; odds before spend unchanged pass; Goals has no streak pressure pass.

| Rubric | Answer |
|---|---|
| U1, U3, U9, U10 | Pass: one fact for each panel, all buttons have words, short copy, tag has a ticket |
| U2 | Pass, with one exception: two coral Buy buttons (existing, held by `shop.spec`) |
| U4 | Pass: 44 px or more, gaps 8 or more, actions below the top 20% |
| U5, U7 | Pass by arithmetic for the three sizes |
| U6, U8, U11, U12 | Pass: kit press, X or Done everywhere, price in the button, Roblox confirms a purchase |
| S1, S2, S4 | Pass: tokens and kit parts only |
| S3 | Reference files: `Results.luau`, `Quests.luau`, `WheelMenu.luau`, `references/top-game-3.png` |
| S5, S6, S7 | Pass in mockup; contrast to be measured in Studio |
| S8 | Not verified until captures exist |

Principles: P01 (capture a win for Results, not a forfeit), P06, P08, P10, P11, P14, P15, P17, P20, P21. P02 exception as above.

## Quality score (mockup)
1 Clarity 4 · 2 Feedback 4 · 3 Reward 4 · 4 Appeal 4 · 5 Motivation 5 · 6 Mobile 4 · 7 Polish 5 · 8 Immersion 4 (Shop is weakest) · 9 Text 5 · 10 Fun 4. A 10-year-old taps the big candy button beside the tickets or the prize. No line is under 4.

## New tokens and components
- `WindowLayout.fitHeight(bodyH)`, `WindowLayout.shop(safeW, safeH, state)`, `WindowLayout.goals(safeW, safeH, state, slots)`, `WindowLayout.bestValue(products, order) -> key?`.
- `Config.MenuLayout`: `ShopRow = 72`, `ShopRowStacked = 128`, `ShopRowMin = 60`, `ShopBuyW = 144`, `ShopFooterH = 44`, `GoalsEmpty = { w = 420, wideW = 480, icon = 64, wideIcon = 96 }`. Remove `ShopTagRow`.
- `GameLayout.C.Results`: `tagW = 96`, `tagH = 24`, `fitSpacer = 16`; `Reasons.meterTag`; option `fit`.
- `WheelLayout`: `RevealClear = 12`, size for each view (`panelSize(safe, view, opts)`), new short and wide sizes.
- Specs: rewrite the shop row model in `menulayout.spec` (lines 239 to 301); `shop.spec` adds equal, unequal, one-disabled and no-price cases; `windowlayout.spec` adds `fit` heights and bands; `wheellayout.spec` adds panel size, wheel clearance and bands.
- Check `drawnicons.spec`: the lobby board keeps `UI.icon("lock", 64)`; the panel can use the same call at 64 or 96.
- Files: only the pack's list.

## Acceptance criteria
- [ ] Numbers 1 to 8 hold in specs on 750x323, 401x720 and 1375x974.
- [ ] Captures at the three sizes show each panel with no band over 20% and margins of 12 or more. Use a win for Results.
- [ ] Taps are 44 px or more, text is 16 px or more, and a press answers within 0.1 s.
- [ ] No "Best value" with today's packs; the unequal spec case shows it on the correct pack.
- [ ] "Buy R$ 50", "Buy R$ 150" and both full names are on one line each on 401x778.
- [ ] The locked Goals "Go" closes the panel and shows the beam to a one-player cabinet.
- [ ] The Results tag reads the same words as the HUD Spin tag.

## Changes after the reviews (2026-11-29)
These points replace the numbers above.
- Unlocked Goals: the portrait window is 534 high and the tablet window is 558 high. The weekly card is 112 high (130 with two columns).
- The weekly card shows "3 goal days", the circles and the reward. It shows "New one next week" only after the payment. The stack is centred.
- Footer copy: "Swap", "No rush!", "1 free swap", "Back tomorrow", "Pick a goal".
- A goal row with a note has fixed boxes: title, bar and note end inside the 72 px inner height (`WindowLayout.goalRow`).
- Results: if the lines do not fit, the card can take half of each margin (319 high on a 323 px design).
- Wheel reveal on a low or narrow wide screen: the prize art shrinks (96 px or more), so the card and the buttons stay in the panel.
- Shop: the window is drawn again when the screen size changes the layout.

## Open items
1. Daniel: with equal packs the Medium pack has no advantage. Keep this, or give it more tickets in a later card (price or amount change)? Recommendation: keep for this card.
2. PO: P02 wants one coral button; the shop has two (R-0039). Recommendation: keep both and record the exception.
3. PO: "Go" points to a cabinet and does not seat the player. Recommendation: keep; seating needs new code.

**Mockup:** `docs/ui/gate-panel-fixes.html`
