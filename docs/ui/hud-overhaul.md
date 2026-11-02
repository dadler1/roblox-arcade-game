## UI brief: HUD and menu overhaul (HUD row, menu dock, visibility rules, tap and reward feedback, tournament chip, menus on the kit)
Card: HUD1-HUD6 pack (`docs/cards/hud-overhaul.md`) · Trends brief: current (last run 2026-11-01, review by 2026-12-31)

All coordinates are in the safe area (`CoreUISafeInsets`), the same space as the HUD. Devices: **PL** phone landscape 750x381 (750x323 safe, the binding layout), **PP** phone portrait 401x778 (the mockup assumes 401x720 safe: 58 px top inset), **T** tablet 1375x1032 (1375x974 safe). Rows in tables are measurable with `scripts/studio/measure-ui.luau`.

**Player goal & moment.** A 9-15 player holds a phone sideways and has just spawned, finished a match or won a spin. In the next 10 seconds they want to: see how many tickets they have and how close the next spin is; open Customize or Emotes to show off what they won, in one tap; know that a tournament is on and join it in one tap; and see a match pay out ("+6"), without reading or chat. Today they can't do the second one on a landscape phone: the menu column is scaled to 0.6 (38 px), starts at y -35 and overlaps the ticket counter (`studio-checks-2026-11-01.md`).

**Trend & benchmark.**
- *Trends that changed the design* (`docs/trends.md`):
  - **First-minute bounce is scored in two bands (H, 2026-06-15).** The dock must work on the first visit on a landscape phone, so HUD1 comes first, and every button answers in under 0.1 s with sight and sound.
  - **Chat needs an age check (H, 2026-01-07).** Dock buttons are icons; menu titles name themselves; empty states carry one button ("See prizes") instead of instructions; "+N", the spin bar and the tournament chips say everything without chat.
  - **Readable in 3 s on a screen recording (ui-designer guidance).** The payout reads in two places at once: the results card's big number, and "+6" popping out of the ticket counter.
- *Trend ignored on purpose:* daily-loop and streak HUD widgets (Test, no evidence). The HUD shows no streak, no timer and no "come back" badge; the quest pips already carry the day.
- *Benchmarks:*

| Pattern (mechanic) | Source and rating | What it does well | What ours does better or differently |
|---|---|---|---|
| A short icon rail of 3-7 top-level destinations, labels dropped only when every icon is unambiguous | Material navigation rail guidance ([M2](https://m2.material.io/components/navigation-rail), [M3 via SAP Fiori](https://www.sap.com/design-system/fiori-design-android/v25-4/components/m3-standard-components/navigation-rail/usage)) M | One tap to any destination; labels are kept where icons could be misread | Ours changes shape instead of shrinking: a 2x2 grid on short screens, a column on tall ones, and captions on tablets where there is room. Every menu opens with its own title, so an icon is never the only label for more than one tap. We measure whether icon-only works (`FirstEquip` share on phones) and fall back to a 2-tap Menu sheet if it doesn't |
| A currency counter that rolls up and throws a small "+N" when you earn, and changes silently when you spend | A common mobile-game HUD pattern; no published source found, so L (a hypothesis) | The gain feels earned and the source of the number is visible | Ours never celebrates a spend, a purchase gets the same plain receipt as earnings (no fanfare), and the "+N" stays inside the counter's own bounds so it never covers a button. Reduced motion gets the number and "+N" with no movement |
| A compact live-status strip that expands into a card and back, keeping the same layout in both | Apple HIG, Live Activities ([HIG](https://developer.apple.com/design/human-interface-guidelines/live-activities)) M | Glanceable, predictable expand and shrink | Ours also **yields**: when a toast needs the same space, the card steps down to the chip (and in portrait the chip steps aside), then comes back. Nothing ever overlaps |
| Empty states with one clear next action instead of a blank list | NN/g, "Designing Empty States" ([NN/g](https://www.nngroup.com/articles/empty-state-interface-design/)) M | Turns a dead end into a first step | Our "See prizes" goes to the odds-first wheel list, never to the shop, and the copy says "Play games" first |

Roblox safe-area reference: `ScreenInsets.CoreUISafeInsets` keeps interactive UI clear of cutouts and the top bar ([API mirror](https://robloxapi.github.io/ref/enum/ScreenInsets.html), H as a mirror of the engine enum). Over half of Roblox sessions are on mobile ([Creator Hub, Mobile input](https://create.roblox.com/docs/input/mobile)) H.

---

### HUD1: Menu dock

**Layout.** Picked from the `Hud` ScreenGui's `AbsoluteSize` (safe area), re-run on `AbsoluteSize` change. No `UIScale` anywhere under `MenuColumn`. Order comes from `HudRules.dock` (1 Spin!, 2 Customize, 3 Emotes, 4 How to Play).

| Device | Layout | Cells | Position | Notes |
|---|---|---|---|---|
| **PL** (safe height 323 < 500) | Compact 2x2, icon only | 46x46, gap 8 | Spin! (12,72) · Customize (66,72) / Emotes (12,126) · How to Play (66,126). Block x 12-112, y 72-172 | 12 px under the ticket counter (y 60); 151 px clear below (thumbstick zone y 173-323). Icon glyph 26 px |
| **PP** (width 401 < 600) | Column, icon only | 56x56, gap 8 | x 12-68; bottom 190 above the safe bottom: y 282-530 at 720 safe | Top 102 px below the tournament chip (y 180). Icon 30 px |
| **T** | Column, icon + caption | 148x52, gap 8 | x 12-160; bottom 190 above the safe bottom on touch (y 552-784), 12 with a mouse | Icon 24 px left, caption FredokaOne 18 (16 floor), left-aligned |

- Every cell is a new **`UI.dockButton`** (built on `UI.chunkyButton`, secondary role): outline, rim, gradient, kit press pop, `MinTap`. Caption hidden on compact and narrow; the instance `Name` stays `SpinButton`, `CustomizeButton`, `EmotesButton`, `HowtoPlayButton`.
- **Spin!** keeps the wheel's identity: its outer `UIStroke` is `UI.Colors.Pink` (the prize wheel's identity colour, the one neon allowed on chrome), background PanelLight, never Accent. It carries the HUD3 spin bar.
- No primary (Accent) button in the dock: the dock is navigation. Gold stays on the ticket counter.

**States.**

| State | Looks like |
|---|---|
| Default | Four secondary cells; Spin! with a pink stroke and its bar |
| Pressed | Kit pop to 0.94 (0.08 s), back (0.12 s) |
| Spin affordable | Bar full in Good; one stroke pulse for 2.5 s when it first becomes affordable, then still |
| Menu open | Dock hidden on PL and PP (see HUD2, conflict C3); on T the dock stays and the open menu's cell shows a 2 px Accent inner rim (selected) |
| Hidden | game, results, cutscene (HUD2) |
| Empty / loading / error / locked | n/a: the dock has no data; each menu owns its own states (HUD5, HUD6) |

**Feedback map.**

| Trigger | Visual | Sound (Sfx) | Motion and timing | Reduced motion |
|---|---|---|---|---|
| Tap a cell | Pop | `BrickPop` at `Config.Hud.TapVolume` (0.3) on `Activated` | 0.94 in 0.08 s, back 0.12 s; menu opens with `popIn` 0.15 s | No scale; panel appears at once; sound stays |
| Rotate or resize | Dock re-lays out | — | Same frame as the `AbsoluteSize` change, no tween | Same |
| Spin becomes affordable | Pink stroke pulses 2 → 4.4 px | — | One 2.5 s tween (sine, 3 cycles), then stroke 2 px; no `Heartbeat` loop | No pulse; bar turns Good |

**Copy.** No text on compact and narrow. Wide captions: `Spin!` · `Customize` · `Emotes` · `How to Play`.

**Quality.** Clarity 4 (icon-only on phones relies on recognisable glyphs and self-naming menus; the `FirstEquip` metric decides) · Feedback 5 · Reward n/a · Visual 4 · Motivation 5 · Mobile 5 · Polish 5 (the always-on `Heartbeat` pulse loop goes).

---

### HUD2: Visibility rules

**Layout.** No new surface. `HudRules.visible(mode, flags)` decides; the table below is the spec's table with the two changes this brief recommends (marked ★, see conflicts C1 and C3).

| Mode | Ticket | Dock | Goals | Mog | Tournament | FirstHint | Toasts |
|---|---|---|---|---|---|---|---|
| roam | yes | yes | if unlocked | yes | yes | yes | yes |
| menu, **wide** (T, desktop) | yes | yes | yes | yes | no | no | yes |
| menu, **compact or narrow** ★ | no | no | no | no | no | no | yes |
| waiting (seated, lobby) | yes | yes | yes | yes | chip only | no | yes |
| game | no | no | no | no | no | no | plain only |
| results | yes (gain shows) | no | no | no | no | no | plain only |
| cutscene (contestant) | no | no | no | no | no | no | yes; only `MogHud` otherwise |

- ★ **menu on phones:** a menu panel is 92% x 88% of the safe area, so on PL (x 30-720, y 19-303) and PP (x 16-385, from y 43) it covers the whole HUD row and dock. Hidden is cleaner than half-covered, and stops taps leaking to buttons under the panel (`UI.panel` frames are not `Active`). The Prize Wheels and Snack Bar menus show a ticket `UI.pill` in their title row instead, so the balance is never out of sight when spending.
- ★ **results on PL:** the results card is 400x290 centred (x 175-575), which covers the counter's right 5 px plus its 3 px stroke. On compact screens the card moves right by `Config.Hud.ResultsShiftCompact` (16) to x 191-591, 11 px clear of the counter.
- Cutscene: `MogHud` (Skip 96, Report 124, Leave 96, gap 8: top-right x 410-742, y 8-52 on PL) and the toast lane (y 70) don't touch.

**States.** One per mode (table). Transition: surfaces switch in the same frame, no fade (fades on 8 objects across 4 ScreenGuis read as flicker).

**Feedback map.** Mode changes are silent and instant (the event that caused them has its own sound). Reduced motion: same.

**Copy.** None.

**Quality.** Clarity 5 · Feedback 4 (silent by design) · Reward n/a · Visual 4 · Motivation 5 · Mobile 5 · Polish 5.

---

### HUD3: Tap and reward feedback, spin bar

**Layout.**
- **Ticket counter** (unchanged 168x48 at 12,12): ticket icon + number, FredokaOne 28 (16 floor); the "+" shop chip stays at the right (30x30). The `boostBadge` is deleted.
- **"+N" pill** (new, all devices): anchored to the counter's bottom-right, 56x22 at x 120-176, y 46-68 (it overlaps the counter's lower edge by 2 px, so it reads as coming out of it). Panel background, `Outline` stroke 2, text FredokaOne 18 in `Good`. Inside the spec's bounds (x < 188, y < 72) on every device.
- **Spin bar**, inside the Spin! cell, `UI.progressBar` (track Ink, fill Accent; Good when full; radius 999):
  - PL 46 cell: 34x6, 6 px from the left, right and bottom edges; glyph sits above it.
  - PP 56 cell: 40x6, 8 px from the edges.
  - T 148x52: 70x6 under the caption, with `38 / 50` (FredokaOne 16, Muted; Text when full) to its right.
- Fill = `min(State.spinnable(), Config.Wheels[1].cost) / cost`. Restricted profile with only bought tickets: empty bar.

**States.**

| State | Looks like |
|---|---|
| Gain (any positive delta: match, quest, gift, refund, purchase) | Count-up over 0.4 s, "+N" pill for 0.8 s, `Point` at 0.3 |
| Spend (snack, spin) | Number changes in place: no count, no pill, no sound |
| Spin bar empty / partial / full | Track only / Accent fill / Good fill (full also lifts the T label to Text colour) |
| Bar after results | When the dock comes back, the bar fills from the last shown value to the new one (0.4 s): the "next goal" beat |
| Restricted, bought tickets only | Empty bar, as `spinnable()` says |

**Feedback map.**

| Trigger | Visual | Sound (Sfx) | Motion and timing | Reduced motion |
|---|---|---|---|---|
| Ticket gain | Count-up; "+N" pill | `Point` 0.3, pitch 1.1 | Count 0.4 s (`Config.Hud.CountUpSeconds`), Quad Out; pill fades in 0.1 s at y 46, rises 6 px over 0.8 s (`GainFloatSeconds`), fades out last 0.2 s | Number jumps; pill shown still for 0.8 s, then removed; sound stays |
| Ticket spend | Number changes | — | Instant | Same |
| Goals or Mog tap | Pop | `BrickPop` 0.3 | Kit pop | No scale |
| Ticket counter tap | Pop, menu opens | `BrickPop` 0.3 | Kit pop (replaces `bouncy()`) | No scale |
| Bar change | Fill grows | — | 0.4 s Quad Out (only when the dock is visible) | Set directly |
| Bar fills to full | Fill turns Good; Spin! stroke pulses once | — (the "+N" already spoke) | 2.5 s pulse (HUD1) | Colour change only |

**Reward moment** (after a paid match; results mode).
1. *Anticipation, 0-0.35 s:* results card springs in (existing).
2. *Payoff, 0.35-1.2 s:* the card's "+6" counts up (existing) while the HUD counter counts up 0.4 s with its own "+6" pill and `Point`. The same number in two places tells the player where it went.
3. *Next goal, on close:* the dock returns and the Spin! bar fills from the old value to the new one (0.4 s). If it reaches full, the single pulse plays. No "almost there" copy; the results note "You can spin a prize wheel! Tap Spin!" stays as built.

**Copy.** `+6` (`"+%d"`, `UI.formatNumber` for 4 digits) · T label `38 / 50` (`"%d / %d"`). Deleted: `2×`.

**Quality.** Clarity 5 · Feedback 5 · Reward 4 (proportionate and honest; the bar's goal is a paid random item, fair only because it counts earned tickets, has no shop link and the wheel list shows odds first; see ethics) · Visual 4 · Motivation 4 (same reason; if Daniel says no, the bar points to the next cosmetic and this goes to 5) · Mobile 5 · Polish 5 (pill ≤ 3 instances, destroyed after 0.8 s).

---

### HUD4: Tournament chip in the HUD row

Builds `docs/ui/tournament-banner.md` as written, with the X2 numbers (`HudRowLeft` 360, `ChipWidth` 378) and the changes below. Everything not listed here (shapes, states, copy, feedback, reward moment) is that brief.

**Layout.**

| Device | Chip | Card | Reward card | Toast lane |
|---|---|---|---|---|
| **PL** | 378x52, x 360-738, y 12-64 (20 px right of Mog) | 378x**160**, y 12-172 (151 px clear below; C2) | 378x160, y 12-172 | centred, max 520: x 115-635, y 70-126 |
| **PP** | 377x52, x 12-389, y 128-180 | 301x214, x 88-389, y 128-342 (20 px right of the dock's x 68) | 301x214 stacked | 321 wide: x 40-361, y 70-110 (40) or 70-126 (56) |
| **T** | 378x52, x 985-1363, y 12-64 | 378x160, y 12-172 | same | x 427-947 (38 px clear of the chip) |

**Toast lane vs tournament (the open item assigned to ui-designer). Rule: the tournament yields to toasts, one size step at a time, and only when they would actually overlap.**
1. **Sign-up card open, a plain toast arrives (PL):** the card shrinks to the chip (the normal 0.15 s card-to-chip motion, no sound) and the toast shows in its usual lane. Chip y 12-64, toast from y 70: no overlap. The card does not re-open by itself; the chip still re-expands on tap. This also covers the join refusals: the chip shakes and flashes Bad (banner brief) right above the toast that explains why.
2. **Reward card open, a plain toast arrives (PL):** the toast waits until the reward's payoff is done (at most 1.1 s after the card opened), then the reward card closes as if Done and the toast shows. Quest toasts wait for the reward card as they already do for the sign-up card (`Tournament.cardOpen()` returns true for both).
3. **Chip vs tall toasts (PP):** quest goal-done toasts (64 px, y 70-134) and the "All done today" card (377x170, y 70-240) overlap the PP chip (y 128). While such a toast is up, the chip fades out (0.15 s) and fades back when it leaves (at most 6 s). Sign-up keeps running; nothing is lost.
4. **T:** never triggers (38 px clear).
5. Implementation note: the check is a rectangle intersection between the `Toasts` gui's current `Toast`/`QuestToast` and the tournament frame, run when either appears or resizes, so the rule holds for new toast sizes too.

Why not narrow the toast lane beside the card instead: on PL that leaves 232 px (x 120-352) between the dock and the card, which fits two 16 px lines; longer server notices would need a third rule (wait). The yield rule is one rule for every device, and the chip is the tournament's resting shape anyway.

**Feedback map additions.**

| Trigger | Visual | Sound | Motion | Reduced motion |
|---|---|---|---|---|
| Toast arrives over the card | Card becomes chip | — | 0.15 s size tween | Swap at once |
| Tall toast over the PP chip | Chip fades out, back after | — | 0.15 s each way | Hide and show |
| Toast during reward payoff | Reward card closes after payoff | — | 0.15 s fade | Removed |

**Copy.** As the banner brief. No new strings.

**Quality.** Clarity 4 · Feedback 5 · Reward 4 (Flex still has nowhere to be seen; carried from the banner brief) · Visual 4 · Motivation 5 · Mobile 5 (with the yield rule and C2) · Polish 4 (rect check runs only on toast or tournament change; no loop).

---

### HUD5: Menus on the kit, part A (frame, Prize Wheels, Prizes and odds, reveal, Shop)

Panel sizes from `UI.panel` (92% x 88%, capped). Inner = panel minus 12 px padding; body starts 52 px below the panel's inner top (title row 44 + gap 8; was 36 + 10).

| Device | Panel (Prize Wheels, cap 560x640) | Body |
|---|---|---|
| PL | 560x284 (x 95-655, y 20-304) | 536x208 |
| PP | 369x634 | 345x570 |
| T | 560x640 | 536x564 |

**`window()`** (every menu):
- Title row 44 tall: title FredokaOne 30 max, **16 min, wraps to 2 lines** (TextScaled; fixes "Super Epic Wheel: prizes & odds" at 211 px on PP, which scales to about 13 px today).
- **Close:** `UI.chunkyButton` quiet, `icon = "close"`, 44x44, top-right. 8 px gap to the title.
- Optional ticket `UI.pill` (36 tall) left of Close for Prize Wheels and Snack Bar (HUD2 ★).
- Opens with `popIn` (scale 0.96 to 1, 0.15 s); reduced motion: no `UIScale`.
- Panel frame `Active = true`, so taps on its empty areas never reach the world or the HUD.

**Prize Wheels** (one row per wheel; odds text is the existing `oddsText()`, unchanged, now **TextScaled off, TextSize 16, wrapped to 2 lines**: today it scales to about 15 px on PL and 7 px on PP):

| Device | Row | Arrangement |
|---|---|---|
| PL, T | 116 tall, PanelLight, radius 12, padding 10 | Left 62%: name (FredokaOne 26, 28 tall), odds (2 lines, 40 tall). Right 38%: **Spin · 50 🎟** primary 44 tall on top, **Prizes & odds** secondary 44 below, 8 apart. PL shows 1.7 rows; the list scrolls |
| PP | 148 tall | Stacked: name, odds (2 lines), then a row of **Prizes & odds** (secondary, left half) and **Spin** (primary, right half), 44 tall, 8 apart |

- "Coming soon": the Spin button in `setButtonState("disabled")` with that text.
- Spin pressed: `setButtonState("loading")` until the server answers (the reveal opens, or the refusal toast shows and the button returns to default).

**Prizes and odds:**
- Back: chunky quiet, `icon = "back"`, text `Back`, 96x44 at the title row's left (was 80x36).
- Spin pinned at the bottom: chunky **primary** 44 tall, full width (unchanged text and rules; disabled state via `setButtonState`).
- Rarity header 20, "Each prize" 16, tiles as today.
- Rounding note and refund line: TextSize 16, wrapped, `AutomaticSize = Y`. On PL **and PP** they move to the end of the list (the existing `short` path; PP today scales the rounding note to about 9 px in a fixed 18 px line). On T they stay in the footer. The strings are byte-identical.

**Reveal** (`playSpin`): unchanged layout (already kit). Only the reveal card's pop respects reduced motion as today. Buttons stay `Back to wheels` (primary) and `Done` (quiet), 44 tall.

**Shop:**
- Rows 64 tall, padding 8: name (FredokaOne 26), "+100 tickets" (Body 16). Buy: chunky **secondary**, full row inner height (48), 32% wide. Neither pack is primary or badged. "Coming soon" via `setButtonState("disabled")`; pending via `setButtonState("loading")` (replaces the "…" text).
- Footer: TextSize 16, wrapped, `AutomaticSize = Y` (PP needs about 80 px for 4 lines; the fixed 52 px scales it below 16 today). The string is byte-identical.
- Loading: spinner icon + `Loading…` (FredokaOne 20, Muted). Error and restricted: existing strings, Body 16.

**States.**

| Screen | Default | Empty | Loading | Error | Locked / disabled | Success |
|---|---|---|---|---|---|---|
| Prize Wheels | 3 rows | n/a (wheels always exist) | Spin loading | refusal toast, Spin back to default | `Coming soon` disabled | reveal opens |
| Prizes | rarity groups, Spin pinned | a rarity with 0 prizes shows `Coming soon` (existing) | — | — | `Need 12 more 🎟` disabled; `Coming soon` | reveal |
| Reveal | card + 2 buttons | — | wheel turning (3.2 s) | — | — | `New! Find it in Customize.` / duplicate refund line |
| Shop | 2 rows | — | `Loading…` | `The shop is unavailable right now. Your tickets are safe.` | restricted message; `Coming soon` | prompt closes, buttons return (existing); the counter shows "+100" (HUD3) |

**Feedback map.**

| Trigger | Visual | Sound | Motion | Reduced motion |
|---|---|---|---|---|
| Menu opens | Panel pop | `BrickPop` 0.3 (from the HUD tap) | 0.96 to 1, 0.15 s Quad Out | Appears |
| Close / Back / Done | Pop, panel goes | — | Kit pop; panel removed | No scale |
| Spin | Loading spinner | `BrickPop` 0.3 | Within 0.1 s | Same |
| Buy pack | Loading on that button, the other disabled | `BrickPop` 0.3 | Within 0.1 s | Same |

**Copy** (byte-identical unless marked new): `Prize Wheels` · `Spin · %d 🎟` · `Coming soon` · `Prizes & odds` (**changed** from `Prizes & odds ›`: the `›` glyph is on the rendering-gotcha list; not an odds string) · `%s: prizes & odds` · `Back` (**changed** from `‹ Back`, icon `back` added) · `%s · %s%% · %d prize(s)` · `Each prize: %s%%` · `Odds are rounded, so the odds shown may not add up to exactly 100%.` · `Duplicates refund tickets: …` · `Need %d more 🎟` · `Back to wheels` · `Done` · `New! Find it in Customize.` · `Duplicate: +%d tickets refunded` · `Shop` · `+%s tickets` · `R$ %d` · `Buy` · `Loading…` · shop footer, unavailable and restricted messages unchanged · `Wait for the wheel to stop.` · `Can't spin right now.` · `You can't buy this right now.`

**Quality.** Clarity 4 (PL shows 1.7 wheel rows; scrolling is needed for the Super Epic Wheel) · Feedback 5 · Reward 4 (reveal unchanged) · Visual 4 · Motivation 5 · Mobile 5 · Polish 4.

---

### HUD6: Menus on the kit, part B (Customize, Emotes, Snack Bar, How to Play)

| Menu | Cap | PL panel / body | PP | T |
|---|---|---|---|---|
| Customize | 620x640 | 620x284 / 596x208; 5 tile columns (tileColumns) | 3 columns | 4 columns |
| Emotes | 420x520 | 420x284 / 396x208; 2 columns, cells 52 tall | 2 columns, 56 tall | 2 columns, 60 tall |
| Snack Bar | 560x600 | 560x284 / 536x208 | 1 column | 1 column |
| How to Play | 520x560 | 520x284 / 496x208; 2 columns, 70 tall | **1 column**, 64 tall | 2 columns, 70 tall |

**Customize.**
- Tiles as today (`UI.itemTile`). The whole tile is a button with the kit pop (0.94) instead of the dim overlay.
- Equip: tap → pop + `BrickPop` 0.3 → the tile shows a 20 px spinner glyph in its corner until the profile push → the "Equipped ✓" pill pops in (1.3 to 1, 0.25 s Back Out) with `Point` 0.3. No push within `Config.Hud.EquipTimeoutSeconds` (3): spinner removed, `Denied`, tile shakes ±2 px x3. Build note: `render()` rebuilds on every `State.changed`, so remember the last equipped id to play the pill pop once.
- **Empty:** centred stack: `UI.icon("customize", 48)`, the line (Body 20, 16 floor, wraps), then **See prizes** (chunky secondary, `icon = "wheel"`, 180x44). Opens `Menus.openWheels()`.

**Emotes.**
- Cells: chunky secondary with the item's rarity colour on the outer stroke (replaces `Outline`), text FredokaOne 20 (16 floor). Tap: pop, play, close.
- **Seated** (`InGame`, or seated at a station): a 44 px PanelLight strip at the top of the body: `UI.icon("seat", 24)` + `Stand up to dance` (FredokaOne 18), and every emote cell in `setButtonState("disabled")`. The toast path stays as a fallback.
- **Empty:** as Customize, with icon `emote`.

**Snack Bar.**
- Header line Body **16** (was 15), wraps (2 lines on PP).
- Row 64, padding 8: icon 36, name FredokaOne 20, note Body **16** (was 15).
- Buy: chunky **secondary** (not Accent), **48 tall = the full inner height** (it measures 38 today: 0.8 of 48), 32% wide.
- Can't afford: `setButtonState("disabled")`; the note reads `Need %d more tickets` in **Muted** with the ticket icon (was `Bad` red: red reads as failure for a 9-year-old who did nothing wrong). Inline `Color3.fromRGB` at lines 978-979 go.
- Buy pressed: `loading` until the server answers; success toast unchanged.

**How to Play.**
- List cells: chunky secondary, outer stroke = the game's identity colour (`UI.GameColors[gameType]`, or `UI.Colors.WoodRim` for the board games, from `UI.tableBezel`). Two lines: name FredokaOne 20, `where` Body 16 (Muted). The longest `where` ("Arcade air hockey tables · sit at both ends · 2 players") wraps to 2 lines on PP's single column, so PP cells grow to 80 for that row via `AutomaticSize` in a list layout.
- Guide: text 16 minimum (the `where` line was 15). **Back** chunky quiet 44 tall, `icon = "back"`, pinned at the bottom-left; scroller ends 52 above the body's bottom.

**States.**

| Menu | Default | Empty | Loading | Error | Locked | Success |
|---|---|---|---|---|---|---|
| Customize | kind headers + tiles | icon, line, See prizes | equip spinner | `Denied`, shake | — | pill pops "Equipped ✓" |
| Emotes | 2-col grid | icon, line, See prizes | — | — | seated strip, cells disabled | menu closes, emote plays |
| Snack Bar | rows | — | Buy loading | server message toast | disabled + `Need N more tickets` | `Enjoy your %s!` toast; counter changes quietly (spend) |
| How to Play | game list | — | — | — | — | guide opens |

**Feedback map.**

| Trigger | Visual | Sound | Motion | Reduced motion |
|---|---|---|---|---|
| Tile or cell press | Pop | `BrickPop` 0.3 | Kit pop | No scale |
| Equipped | Pill pops | `Point` 0.3 | 0.25 s Back Out | Pill appears |
| Equip timeout | Shake | `Denied` | ±2 px x3, 0.24 s | No shake; sound stays |
| See prizes | Wheels menu | `BrickPop` 0.3 | `popIn` | Appears |
| Snack bought | Toast; number drops | — (the existing `SnackUsed` sounds play when eaten) | — | — |

**Copy.** Customize empty: `Nothing yet. Play games to win tickets, then spin a prize wheel.` · Emotes empty: `No emotes yet. Play games to win tickets, then spin a prize wheel.` (**new**, replaces `No emotes yet. Win them on the prize wheels.`) · `See prizes` · `Stand up to dance` · unchanged: `Pets`, `Hats`, `Back items`, `Animations`, `Emotes`, `Equipped ✓`, `Use in Emotes`, `Play emotes from the Emotes menu.`, `Emotes are off while you're seated at a game.`, `Snack Bar`, `Pay with tickets. Click or tap a snack in your hands to eat it.`, `Buy · %d 🎟`, `%s · %d uses`, `Need %d more tickets`, `Enjoy your %s!`, `How to Play`, guide headings, `Back` (**changed** from `← Back`).

**Quality.** Clarity 5 · Feedback 5 · Reward 4 (equip has a small payoff; the bigger "Wear it" from the reveal is the follow-up the metrics may call for) · Visual 4 · Motivation 5 · Mobile 5 · Polish 4 (Customize still rebuilds on every profile change; fine at ≤ 45 items).

---

**Accessibility & no-chat check.**

| Check | Result |
|---|---|
| Tap targets ≥ 44 px, ≥ 8 px apart: dock 46/56/148x52; HUD row 48; chip 52; Close 44; Back 96x44; Spin 44; Buy 48; See prizes 44; emote cells 52-60; game cells 64-80 | Pass |
| Text ≥ 16 px everywhere, including the odds lines, rounding note, shop footer, snack header and note, guide `where` (all fixed today) | Pass (after HUD5/HUD6 fixes) |
| Contrast ≥ 4.5:1 from the tokens: Text/PanelLight 12.5, Muted/PanelLight 6.0, Good/Panel 8.1 ("+N"), Accent/Panel 10.8, OnAccent/Accent 10.3, Muted/Panel 7.2 | Pass |
| Colour never the only signal: spin bar length, "+N" sign and number, disabled buttons are 50% and say why ("Need 12 more"), seated state has a strip with words, Equipped has a check | Pass |
| Reduced-motion version of every animation (all feedback maps) | Pass |
| No chat needed: every cue is icon, number, bar or chip; menus name themselves; empty states have a button | Pass |
| Little reading: the dock has no words on phones; "+N" is a number; the longest new line is 12 words (empty states), with a button that does the same thing | Pass |
| Thumb zones: nothing interactive in the bottom 150 px on PL; the PP and T dock bottoms stay 190 above the safe bottom on touch | Pass |
| Gamepad: dock cells are selectable in order; opening a menu selects its first action (Spin of the first wheel, first tile, first emote, first snack, first game); B is Close | Pass (build note) |

**Ethics check** (`player-motivation`).

| Line | Result |
|---|---|
| No loss-framed pressure: no timers on the HUD; the Spin! pulse plays once; "Need N more" is Muted, not red; the tournament timer stays calm | Pass |
| No grinding to exhaustion: nothing in the HUD asks for more play; caps and the quest "All done" stay as built | Pass |
| Purchases separate from play: the shop is reachable only from the ticket counter after the first spin; no Buy button is gold; nothing in the dock is a purchase; "See prizes" never opens the shop; purchased tickets get a plain "+N" receipt, no fanfare | Pass |
| No pay-to-win: no change to outcomes | Pass |
| Paid random items: odds stay first and byte-identical; every Spin sits beside its odds; the spin bar counts **earned** tickets only (`spinnable()`), has no shop link and leads to the odds-first list; restricted profiles see an empty bar, no "+" chip and no shop | Pass (needs Daniel's yes on the bar, as the spec says) |
| Social pressure is positive: tournament chips name only the champion, silently | Pass |
| Works for a 9-year-old with no Robux and no chat | Pass |
| Nothing reads as gambling: no near-miss, no spin-again on the reveal, no celebration of spends | Pass |

**Quality score (pack).** Clarity 4 · Feedback 5 · Reward moments 4 · Visual appeal 4 · Motivation without manipulation 5 · Mobile and access 5 · Polish and cost 4.
- *Clarity 4:* icon-only on phones is a bet on four glyphs; mitigated by self-naming menus and measured by `FirstEquip`. PL shows 1.7 wheel rows.
- *Reward 4:* the spin bar aims at a paid random item (honest, but not a 5), and Flex has no place to be seen.
- *Visual 4:* glyph icons until PNGs are uploaded; the pink Spin! stroke is the one neon on chrome, justified as the wheel's identity.
- *Polish 4:* Customize rebuilds on every profile push; the yield check must stay event-driven.

**New tokens/components** (the main session adds them; nothing inline).
- **`Icons.luau`:** `customize = "👕"`, `emote = "💃"`, `wheel = "🎡"`, `back = "◀"`, `seat = "🪑"`; plus, from the banner brief, `flex = "⚡"` (or reuse `zap`), `player = "👤"`, `medal = "🏅"`. Check each renders in Studio (gotchas list); `◀` mirrors the built `play` glyph.
- **`UI.luau`:**
  - `UI.dockButton(parent, { id, icon, caption, showCaption, strokeColor?, onClick })` on top of `chunkyButton`, returns `{ button, setCaption(bool), setSelected(bool), bar? }`.
  - `UI.progressBar(parent, height)` (promote `Quests.makeBar`: Panel/Ink track, Accent fill, Good when full, honours `UI.reducedMotion()`).
  - `UI.countUp(label, from, to, seconds, format?)` (shared with the X2 and banner briefs; add once).
  - `UI.gainPill(anchor, amount)`: the "+N" pill (3 instances, self-destroying).
  - `UI.panel` sets `Active = true` on the frame.
  - `window(title, maxSize, opts?)` in `Menus`: `opts.tickets` adds the ticket pill; the close becomes a chunky quiet button; title wraps with a 16 floor.
- **`Config.Hud`** (the spec's keys plus): `CountUpSeconds = 0.4`, `GainFloatSeconds = 0.8`, `TapVolume = 0.3`, `ResultsShiftCompact = 16`, `EquipTimeoutSeconds = 3`, `SpinPulseSeconds = 2.5`, `MenuTitleRow = 44`.
- **`Config.Tournament`:** `CardHeight = 160` (was 162 in the banner brief; C2).
- **`Sfx.luau`:** nothing new (`BrickPop`, `Point`, `Collect`, `Denied`).
- **`Tournament`:** `cardOpen()` also true while the reward card is up; `yieldTo(rect)` for the toast rule.

**Acceptance criteria** ([ui], to merge into the pack; measured with `measure-ui.luau` on PL 750x381, PP 401x778 and T 1375x1032).
- [ ] [ui] HUD1 PL: Spin! (12,72), Customize (66,72), Emotes (12,126), How to Play (66,126), each 46x46 ±1 px; icon glyph ≥ 24 px; no caption visible.
- [ ] [ui] HUD1 PP: four 56x56 cells, top to bottom Spin!, Customize, Emotes, How to Play; icon ≥ 28 px; no caption visible.
- [ ] [ui] HUD1 T: four 148x52 cells with icon and caption; `How to Play` renders in one line at ≥ 16 px.
- [ ] [ui] HUD1 all: a tap shows the pressed scale in the next frame and plays `BrickPop` (≤ 0.1 s); the menu is visible ≤ 0.15 s after `Activated`; with reduced motion no `UIScale` under `MenuColumn` changes.
- [ ] [ui] HUD1 all: Spin! outer stroke is `UI.Colors.Pink`, background is not Accent; no `Heartbeat` or `RenderStepped` connection from the HUD exists when no pulse is playing.
- [ ] [ui] HUD1 rotate PL → PP → PL during play: the layout matches the table within one frame of the `AbsoluteSize` change; instance count under `MenuColumn` is unchanged after 5 rotations.
- [ ] [ui] HUD2 PL and PP (if C3 approved): with any menu open, no HUD element (ticket, dock, Goals, Mog, chip) is visible; on T they stay visible and don't intersect the panel.
- [ ] [ui] HUD2 PL (if C1 approved): in results mode the results card's left edge (with stroke) is ≥ 8 px right of the ticket counter's right edge (counter 180, card ≥ 191).
- [ ] [ui] HUD2 cutscene: only `MogHud` and `Toasts` are enabled; `MogHud`'s row is inside x 400-750, y 0-60 on PL.
- [ ] [ui] HUD3 all: the "+N" pill sits inside x 12-188, y 40-72, text ≥ 18 px in Good on Panel, and is destroyed ≤ 0.9 s after it appears.
- [ ] [ui] HUD3 all: the counter reaches the new value 0.4 ±0.05 s after a gain; with reduced motion it shows the new value in the same frame and the pill does not move.
- [ ] [ui] HUD3: spin bar PL 34x6, PP 40x6, T 70x6 with `N / 50` at ≥ 16 px; each ≥ 6 px inside its button's edges; fill width = fraction x track ±1 px.
- [ ] [ui] HUD3: after a results card closes, the bar animates from its old value to the new one in 0.4 s (instant with reduced motion).
- [ ] [ui] HUD4 all: the tournament frame and any toast (40, 56 and 64 px toasts, and the "All done today" card) never intersect; measured with each toast up while the card, chip and reward card are shown.
- [ ] [ui] HUD4 PL: a plain toast during the sign-up card turns it into the chip within 0.15 s; the chip still re-expands on tap afterwards.
- [ ] [ui] HUD4 PP: a quest goal-done toast hides the chip while it is up; the chip is back ≤ 0.2 s after the toast leaves.
- [ ] [ui] HUD4 PL (if C2 approved): card and reward card bottom ≤ 172.
- [ ] [ui] HUD5 all: Close is 44x44, Back 96x44, every Spin and Buy ≥ 44 tall; the title renders ≥ 16 px (2 lines allowed) for "Super Epic Wheel: prizes & odds" on PP.
- [ ] [ui] HUD5 all: the odds line of each wheel, the rounding note, the refund line and the shop footer render at exactly 16 px (TextScaled off) with no clipping; text diff of these strings against `main` is empty.
- [ ] [ui] HUD5 PL: wheel rows 116 tall; Spin (primary) and Prizes & odds (secondary) both 44 tall; on Prizes the pinned Spin is fully inside the 323 px safe area.
- [ ] [ui] HUD5 PP: wheel rows stack (name, odds, then Prizes & odds + Spin side by side, 44 tall); the rounding note and refunds are at the end of the list.
- [ ] [ui] HUD5 Shop: no Accent-coloured element; Buy buttons 48 tall; pending shows the kit loading state.
- [ ] [ui] HUD6 all: empty Customize and Emotes show the icon, the line and `See prizes` (44 tall); tapping it opens the `Prize Wheels` panel.
- [ ] [ui] HUD6 Emotes seated: the `Stand up to dance` strip is visible and every emote cell has `Active = false` at 50% transparency.
- [ ] [ui] HUD6 Snack Bar: Buy buttons measure 48 tall, secondary role; header and notes render ≥ 16 px; the can't-afford note is Muted, not Bad.
- [ ] [ui] HUD6 How to Play: PP shows one column with no game name clipped; every cell's stroke is the game's identity colour (or WoodRim); guide Back 44 tall.
- [ ] [ui] All menus: the panel opens with a 0.15 s pop, or at once with reduced motion; no instance growth after 10 open/close cycles of each menu.

**Conflicts with the spec** (numbers that don't fit; nothing changed silently).
- **C1 (collision): results card vs ticket counter on PL.** The card is x 175-575 (spec) and the counter ends at x 180, so in results mode, where the counter must show the gain, the card covers its right 5 px and its stroke reaches x 172. Recommend `Config.Hud.ResultsShiftCompact = 16` (card x 191-591).
- **C2 (1 px): tournament card bottom.** The spec allows the card down to y 175 and also "nothing in the bottom 150 px", which starts at y 173 on PL; the banner brief's 162 px card ends at 174. Recommend a 160 px card (gaps 8/4/8: 8+28+8+32+4+20+8+44+8), bottom y 172, 151 clear. Alternative: change the criterion to "≥ 149 px clear".
- **C3 (HUD2 table): menu mode on phones.** The spec shows ticket, dock, Goals and Mog during a menu; on PL and PP the panel covers all of them, and taps can fall through the non-Active panel to them. Recommend hiding the HUD in menu mode on compact and narrow layouts, a ticket pill in the Prize Wheels and Snack Bar title rows, and `UI.panel` `Active = true`.
- **C4 (open item, resolved above): toast lane vs tournament card.** Also found: in PP the quest goal-done toast (64 px) and the "All done" card (170 px) overlap the chip at y 128, which the spec didn't list. Both handled by the yield rule.
- **C5 (minor gaps, recommend accept).** On PL a plain 520 px toast starts at x 115, 3 px from the dock's x 112 (it's not tappable), and a tappable quest toast at y 70 is 6 px below the chip's y 64. If Daniel wants 8 px everywhere: `Config.Hud.ToastMaxWidthCompact = 500` (x 125-625) and quest toasts at y 72 on compact.
- **C6 (pre-existing defects HUD5/HUD6 must fix, not in the spec's list):** odds lines scale under 16 px (PL about 15, PP about 7); the PP Prizes title, rounding note and shop footer scale under 16; Snack Buy buttons are 38 px tall. Layouts above.
- **C7 (doc note): `docs/mog-cutscene.md` contradicts itself.** Line 7 says only Leave and Report stay; line 68 adds a quiet Skip pill during the intro and winner beats. The built Skip matches line 68, so the spec's "Skip is not in the doc" is half right; the fix is line 7.
- **Dock order changes on PP and T:** `HudRules.dock` order puts Spin! at the top of the column (it's at the bottom today, nearest the thumb). That's a small win for "no pull toward the wheel"; noting it so it's not read as a regression.

**Mockup** — docs/ui/hud-overhaul.html
