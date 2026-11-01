## UI brief: Quest board (daily and weekly goals): panel, HUD entry, Lobby board, toasts and "All done today"
Card: X2, quest board re-spec (`docs/cards/x2-quest-board.md`, draft pack) · Trends brief: current (last run 2026-11-01, review by 2026-12-31)

**Player goal & moment.** A 9-15 player on a phone has just finished their first match, or has come back on a new day. In the next 10 seconds they want to know *what should I play now, how close am I, and what do I get?*, with no reading beyond a few words. During play they want to see each step land, without anything covering a game. At the end of a short visit (5-8 minutes) they want a clear finish: *I did all of today's goals, and that's it.* No timer, no "hurry", no shop.

Four surfaces, one component family:
1. **HUD entry:** a 48 px Goals button in the top HUD row, with three pips showing today's progress.
2. **Quest panel:** a modal built with `Menus`' `window()` (`UI.panel`): three daily rows, the weekly "goal days" card, and the free swap.
3. **Lobby board:** a SurfaceGui on the `QuestBoard` model, drawn per client from that player's own goals.
4. **Toasts and moments:** a progress toast, a goal-done toast, a weekly-done card and the "All done today" card, shown only when the player is free (not in a game and not on a results panel).

**Trend & benchmark.**
- *Trends that changed the design* (`docs/trends.md`):
  - **Chat needs an age check (H, 2026-01-07).** Every goal reads as an icon tile, a number and up to 4 words (a game name counts as one word). Progress is a bar and "1 / 2"; done is a check plus a colour plus a word. Nothing asks anyone to talk. This is why the copy below shortens most of the spec's goal lines.
  - **Ranking rewards 28-day play days (H, 2026-06-15).** The weekly card counts *goal days* as pips, never a calendar. Because unfinished days carry over, the card is titled "Goal days", not "This week", so it never reads as a deadline.
  - **Rejected: resets, countdowns, FOMO.** No timer anywhere. Copy says "New goals tomorrow". No missed-day grid, no streak number, no "expires".
  - **"Readable in 3 seconds on a phone-recorded screen" (ui-designer guidance).** The "All done today" card is a clip beat: three big checks, one line and one number.
- *Trend ignored on purpose:* the Creator Rewards 10-minute floor (H). The goals are a short, complete core of the visit; the UI doesn't stretch it or add "keep playing" nudges.
- *Benchmarks:*

| Pattern (mechanic) | Source and rating | What it does well | What ours does better or differently |
|---|---|---|---|
| Three short daily quests with progress bars, refreshed daily, with a reset timer on the quest screen | A language-learning app's daily quests: case study ([portfolio](https://jiwonvyoo.github.io/portfolio/case/duolingo/duo.html)) L; a staff post on a home-screen Quests button and user comments ([snapshot](https://reddit.sentinel-team.org/posts/1relp13/snapshots/2026-02-26T02%3A04%3A58.829521Z)) L, a hypothesis | Three varied tasks, readable at a glance. One user reported that a visible entry with "a couple of quests left" pulled them back to finish (goal gradient) | **No reset timer.** Unfinished goals wait, so there's nothing to lose. Goals **pay automatically**, with no claim step and no "unclaimed" badge. Our HUD entry shows the same goal gradient as three pips, without a number that nags |
| One stamp per day for finishing any daily task; 7 stamps unlock a big reward; **a missed day doesn't reset the stamps** | Fan guide to a location-based monster-catching game ([guide](https://pokemongohub.net/post/guide/quests-field-research-guide/)) M | Rewards coming back on separate days without punishing a gap. One stamp a day, however much you play, so no grinding | Ours needs **3** days, not 7 (a 9-year-old can see the end), shows pips and no week grid, pays with no claim button, and keeps counted days across the week boundary |
| A "close the set" visual that marks the day as complete | Activity rings ([Apple HIG](https://developer.apple.com/design/human-interface-guidelines/activity-rings)) H | Completion reads instantly, and finishing is the reward | The HIG says not to copy the rings for other data, so we use **three pips that stamp into checks**, not rings. The finish card ends on "New goals tomorrow", never "keep going" |

**Layout.** One `ScreenGui` each: the panel lives in `Menus` (DisplayOrder 5), the HUD entry in `Hud`, toasts in `Toasts` (DisplayOrder 20). Default `CoreUISafeInsets`. Coordinates below are in the safe area.

*HUD row (all devices; changes the ticket and Mog widths, see "New tokens"):*

| Part | Today | Proposed |
|---|---|---|
| Ticket counter | x 12-188 (176x48) | x 12-180 (**168**x48) |
| **Goals button (new)** | — | x 188-236 (48x48), `UI.chunkyButton` secondary, icon `quest` 22 px at top, `UI.pips` (3 × 8 px, 4 px gap) under it |
| Mog button | x 204-308 (104x48) | x 244-340 (**96**x48) |
| Tournament chip (planned, `docs/ui/tournament-banner.md`) | from x 338 (`HudRowLeft` 328), 400 wide | from x 360 (`HudRowLeft` **360**), landscape width **378**. The tournament brief's narrowest-content check (370) still passes, with 8 px to spare |

The Goals button is hidden with the rest of the HUD (`hudButtons`) during games, and doesn't exist before the unlock.

*Quest panel.* `window("Daily goals", Config.Quests.PanelMax)` (title row 36 px, Close 44x44 at the right, body from y 46). Two arrangements, picked from the panel's `AbsoluteSize` and re-run on `ViewportSize` change:
- **Compact (panel height < `Config.Quests.CompactBelow` = 360):** two columns.
- **Tall (otherwise):** one column. The panel's height is set to its content through `UISizeConstraint.MaxSize.Y`, so it never looks sparse.

| Device | Panel | Arrangement | Rows | Right / lower part |
|---|---|---|---|---|
| **Phone landscape 750x381 (323 usable), binding** | 690x284 (92% x 88%), inner 666x260 | Compact. Left column 458 wide, right column 196 wide, gap 12 | 3 × 64 px + 2 × 8 = 208 of the 214 px body | Goal-days card 196x140 · gap 8 · Swap button 196x44 · caption 16 px (fits the last 22 px) |
| **Phone portrait 401x778** | 369 wide, content height ≈ 518 (cap 600) | Tall | 3 × 72 px + 2 × 8 = 232 | Goal-days card full width x 120 · Swap 44 · caption 20 |
| **Tablet 1375x1032** | 640 wide (cap), content height ≈ 584 | Tall, large | 3 × 88 px | Goal-days card x 140 · Swap 52 · caption 20. Text one step up (goal line 26, reward 26) |

*Daily row* (`UI.questRow`, new; PanelLight, radius 8, padding 8, horizontal):
1. **Icon tile:** 48 px (64 on tablet), radius 8, Panel background, the goal's icon at 32 px. When the goal is done, a 20 px Good check badge sits on its top-right corner.
2. **Text block** (fills the row):
   - goal line: FredokaOne 20 (16 floor, wraps to 2 lines in portrait)
   - progress line: a 10 px `UI.progressBar` with "1 / 2" (FredokaOne 16) at its right
3. **Reward:** "🎟 3" (FredokaOne 20, Accent), 56 px wide.
4. **Action, 44x44:** `▶` **Show me** (secondary). Tapping it closes the panel and points the FirstHint beam at the nearest free station for the goal; this needs Daniel's approval (open question 1). In swap mode it becomes **Swap** (secondary, 72 wide). A done row has no action.

Landscape text width: 458 − 16 padding − 48 − 56 − 44 − 3 × 8 gaps = 270 px, enough for "Basket Toss: 15 points" at 20 px. Portrait: 161 px, so that line wraps to two lines at 18 px, inside the 72 px row.

*Goal-days card* (PanelLight, radius 12, padding 12):
- caption "GOAL DAYS" (16, Muted)
- line "Goals on 3 days" (FredokaOne 20)
- `UI.pips` 3 × 28 px, gap 12; a filled pip shows a check
- "🎟 30" (FredokaOne 26, Accent)
- second caption (16, Muted): "Any 3 days" while in progress, "New one next week" when done

*Swap* (footer of the right column or the bottom):
- `UI.chunkyButton` secondary "🔄 Swap a goal", with the caption "1 free swap a day" under it.
- Tapping it enters swap mode (see States). After a swap the button is disabled, reads "🔄 Swap used", and the caption becomes "New swap tomorrow".

*First-time line:* "Goals wait for you. No rush!" (Body 16, Muted). It takes the caption slot until the player finishes their first goal, then the swap caption returns.

*Primary action.* The panel has **no Accent button**. Accent is kept for the reward numbers and the "All done" heading. The row's ▶ is the action, and all three are secondary, so no row out-shouts the others. Close is the standard `window()` close.

*Lobby board (`QuestBoard`).* A client-side SurfaceGui, as `Boards.luau` does:
- `SizingMode = FixedSize`, `CanvasSize = 800x600` on the 8 x 6 stud face, 100 px per stud. The 48 px text is about 0.48 studs tall, the same as the score boards' 40 px at 81 px per stud.
- `LightInfluence = 0`, `MaxDistance = 80`.
- Layout, with padding 20:
  - **Header row, 72 px:** quest icon and "YOUR GOALS" (FredokaOne 60, Accent). "Your" tells each player the board is theirs.
  - **Three rows, 112 px each, 12 px gap:** icon tile 88, goal line 44, bar 20 px with "1 / 2" (40), reward "🎟 3" (48, Accent).
  - **Goal-days strip, 88 px:** "Goal days" (40, Muted), 3 pips at 48 px, "🎟 30" (48).
  - Total: 584 of 600.
- A ProximityPrompt opens the panel: `ObjectText` "Your goals", `ActionText` "Open", `HoldDuration` 0, `MaxActivationDistance` 12.
- The board has no buttons: it's for reading from where players stand. The panel is where they act.

*Toasts.* All quest toasts are centred at the top, in the toast lane (y 70), with width `min(80%, 440)`. They share the "Toast" name and a small queue in `Main` (`toastCard`), so FirstHint keeps waiting under them and a server notice never wipes a reward.
- **Waiting rule:** quest toasts wait while `InGame`, while the Seat gui shows a waiting or results panel, and while the tournament *card* (not the chip) is open. They then play in order.
- **Progress toast, 52 px tall:** icon tile 36 · goal line (FredokaOne 18) · bar 80x10 · "2 / 3" (16). Shows for 2 s. At most 2 per match (one per goal that moved); a third is dropped, because the panel has it.
- **Goal-done toast, 64 px, Accent stroke:** icon tile 44 with a check badge · "Goal done!" (FredokaOne 20) over the goal line (Body 16, Muted) · "+3" (FredokaOne 34, Accent) with the ticket icon · 3 small day pips beneath "+3". Shows for 3 s.
- **Goal-days card, 96 px:** pips 3 × 32 · "3 goal days!" (26) · "+30" (48, Accent). Shows for 4 s.
- **"All done today" card:**
  - Sizes: 440x150 on landscape (y 70-220, so 103 px stays clear below it and the bottom corners are untouched), 377x170 on portrait, 440x150 on tablet.
  - Contents: 3 pips at 40 px · "All done today!" (FredokaOne 34, Accent) · "🎟 +10 from goals" (FredokaOne 20) · the goal-days row (pips 20, "2 / 3", Muted) · "New goals tomorrow" (Body 16, Muted).
  - **Done** is quiet, 80x44, at the top right. It holds for 6 s.

*Kit parts used:* `UI.panel` (through `window`), `UI.chunkyButton` (secondary, quiet), `UI.setButtonState`, `UI.icon`, `UI.corner`, `UI.stroke`, `UI.padding`, `UI.label`, `UI.formatNumber`, plus the new `UI.pips`, `UI.progressBar`, `UI.questRow` and `UI.countUp` (shared with the tournament brief). No `UI.bezel`: neon is for game identities. Confetti appears only on the "All done" card.

**States.**

| State | When | Looks like | Says |
|---|---|---|---|
| Locked | `quests.unlocked` false (before the first finished match) | No HUD entry. The board shows three dashed empty rows and a lock tile. The board prompt opens a small panel with the same picture and a ▶ Show me to the nearest free solo cabinet | Board: "Play 1 game to unlock" · Panel: "Play 1 game to unlock goals" |
| Unlocked (first set) | `FirstMatchFinished` | The Goals button pops in with `Collect`. A goal-done-style toast says "Goals unlocked!" with the quest icon; tapping it opens the panel. The Play row shows the bar half filled, with a Good "Head start" tag | "Goals unlocked!" · row: "Play 2 different games" · "1 / 2" · tag "Head start" |
| Loading | The panel opens and `State.profile.quests` hasn't arrived | Three PanelLight skeleton rows with a static ⏳ (no shimmer, no idle motion); the swap button disabled | "Loading goals…" |
| Error | Still no quest data after `Config.Quests.LoadTimeoutSeconds` (5 s) | Skeleton rows stay; a secondary "Try again" re-requests the profile | "Couldn't load goals." · "Try again" |
| Default (in progress) | At least one unfinished slot | Three rows, bars, rewards, ▶; goal-days card; swap available | Goal lines, "x / y", "🎟 3" |
| Goal done (row) | `doneDay == today` | Good stroke on the row, check badge on the tile, full Good bar, goal line in Muted, the ▶ removed, and the reward "+3 ✓" in Good | "Done!" · "New goal tomorrow" |
| Swap mode | Swap tapped | The footer button becomes quiet "Cancel". Each unfinished row's ▶ becomes a secondary **Swap**; done rows dim to 50% | Caption: "Pick a goal to swap" |
| Swapping (loading) | A row's Swap tapped | That row's Swap goes to `setButtonState("loading")` and the other Swaps disable, within 0.1 s | "⏳" |
| Swap success | The server pushes the new slot | The row's content cross-fades to the new goal; the stroke flashes Good for 0.4 s; the footer becomes disabled "🔄 Swap used" | "New swap tomorrow" |
| Swap refused | A refusal notice, or no push within 3 s | The row shakes ±2 px ×3, the stroke flashes Bad, and `Denied` plays; the panel leaves swap mode | Toast: "Your swap is used for today." |
| Duels turned off with a mog goal held | The server auto-swaps | A progress-style toast with the new goal's icon; the daily swap isn't used | "New goal: Play 1 board game" |
| All done today (empty) | All three slots done today | The panel's rows sit inside a Good-stroked group with a header banner. The HUD pips are all filled. The board's header gets a Good ribbon | "All done today! ✓" · "New goals tomorrow" |
| Goal days done | Weekly paid this week | Card pips all checked, Good stroke | "Done ✓ · 🎟 30" · "New one next week" |
| Hidden | `InGame`, seated, a results panel up, or a mog cutscene | Toasts wait; the HUD entry hides with the HUD | — |

**Feedback map.**

| Trigger | Visual | Sound (Sfx) | Motion and timing | Reduced-motion fallback |
|---|---|---|---|---|
| Any button press | Button shrinks | — (the result brings the sound) | Kit pop 0.94 over 0.08 s, back over 0.12 s | No scale change |
| Goals button / board prompt | Panel opens | `BrickPop` 0.4 | Panel fades and scales from 0.96 in 0.15 s, Quad Out | Appears at once |
| New goals since the last open (first open of a UTC day) | A 12 px Accent dot on the Goals button; cleared on open | — | Static, no pulse | Same |
| ▶ Show me | Panel closes, beam and arrow appear on the target | `Point` 0.5 | Close 0.15 s | Instant |
| Swap a goal | Swap mode | `BrickPop` 0.3 | Row actions cross-fade 0.12 s | Swap instantly |
| Row Swap tapped | Spinner in the row | — | Within 0.1 s, before the server answers | Same |
| Swap success | New goal in the row, Good flash | `Collect` 0.4 | Old content slides out 8 px and fades, new content in, 0.2 s; stroke 0.4 s | Content replaced; Good stroke held 0.4 s |
| Swap refused | Bad flash, toast | `Denied` | Shake ±2 px ×3 over 0.24 s | Stroke flash only |
| Goal progress (after the match) | Progress toast; the bar fills from old to new | `Point` 0.4 | Slide 12 px down and fade in, 0.15 s; bar fill 0.4 s Quad Out | Final bar, no slide |
| Goal done | Goal-done toast; the ticket counter counts up | `Collect`, then up to 3 `Point` ticks, pitch 1.0 → 1.2 | See Reward moment | Final values, `Collect` only |
| Goal days done (3rd day) | Goal-days card | `LevelUp` | Pip stamp 0.25 s Back Out, "+30" counts up 0.4 s | Final values, `LevelUp` only |
| All done today | The "All done" card | 3 `Point` ticks (pitch 1.0, 1.1, 1.2), then `LevelUp` | See Reward moment; 16 confetti bits for 1 s inside the card | No confetti, final values, `LevelUp` only |
| Goals unlocked | The Goals button appears, toast | `Collect` | Button scale 1.3 → 1 in 0.25 s, Back Out | Appears |
| Board update (a goal moves while the board is in view) | That row's bar fills; done rows get the check | — (world UI stays silent; the toast already spoke) | Bar 0.4 s | Set directly |
| Toast or card tapped | Toast closes early (the done card's Done button too) | — | Fade 0.15 s | Removed |

**Reward moment.**
1. **Goal done (every goal, 3 s).**
   - *Anticipation, 0-0.15 s:* the toast slides in; the goal's icon tile is shown.
   - *Payoff, 0.15-0.8 s:* the check badge pops onto the tile (scale 1.4 → 1, 0.25 s, Back Out) with `Collect`; "+0" counts up to "+3" over 0.4 s with 3 `Point` ticks; the HUD ticket counter counts up at the same time (its existing pop).
   - *Next goal, 0.8-1.1 s:* the 3 small day pips under the number fill to today's count, and the HUD Goals pips match. It reads "2 of 3 done" through the pips, not a sentence.
   - *Hold:* until 3 s, then fade.
2. **All done today (once a day, 6 s or Done).**
   - *Anticipation, 0-0.4 s:* right after the third goal-done toast's payoff, the toast grows into the "All done" card (0.15 s). The three pips stamp into checks one by one, 0.1 s apart, with rising `Point` ticks.
   - *Payoff, 0.4-0.9 s:* "All done today!" pops (0.25 s Back Out) with `LevelUp`; "🎟 +10 from goals" fades in; confetti in the four game neons falls inside the card for 1 s.
   - *Next goal, 0.9-1.3 s:* the goal-days row fades in, with today's pip already lit ("2 / 3"), then "New goals tomorrow".
   - There is no "keep playing" prompt, no countdown and no shop link. Games still pay tickets as normal, and the card doesn't comment on it.
3. **Goal days (once a week, 4 s).** This usually comes with the first goal of a new day, so it plays right after that goal's toast: the 3rd pip stamps (0.25 s Back Out), then "+30" counts up 0.4 s with `LevelUp`. If the same goal also finishes the day, the order is goal toast → goal-days card → "All done" card. That's at most about 10 s, each one can be tapped away, and the most that can happen is once a week.
4. **Proportion:** +3 and +4 use the 34 px number, the weekly +30 uses 48 px, and the day's finish shows its total (+10), not a bigger fake number. Nothing is inflated.

**Copy** (exact strings; FredokaOne unless marked Body). A game name counts as one word.
- HUD: button `Name` "GoalsButton" (icon and pips, no text).
- Panel title: `Daily goals` · first-time line (Body): `Goals wait for you. No rush!`
- **Goal lines (proposed short copy; the spec's lines are 5-6 words):**

| Goal id | Spec text | Panel and board line | Unit / progress |
|---|---|---|---|
| playTwoGames | Play 2 different games | `Play 2 different games` | `1 / 2` |
| playArcade | Play 2 arcade games | `Play 2 arcade games` | `0 / 2` |
| scoreSnake | Eat 10 fruit in Snake | `Snake: 10 fruit` | `4 / 10` |
| scoreSnackDrop | Score 300 in Snack Drop | `Snack Drop: 300 points` | `120 / 300` |
| scoreBasketToss | Score 15 in Basket Toss | `Basket Toss: 15 points` | `6 / 15` |
| scoreRunEscape | Score 30 in Run and Escape | `Run and Escape: 30 points` | `12 / 30` |
| finishRace | Finish a Mountain Racers run | `Mountain Racers: 1 run` | `0 / 1` |
| finishMog | Finish a mog (regulars count) | `Finish 1 mog` + tag `Regulars count` (Body 16, Muted) | `0 / 1` |
| playWithPlayer | Play a game with another player | `Play 1 game together` | `0 / 1` |
| playBoardGame | Play a board game | `Play 1 board game` | `0 / 1` |
| brickBuddiesLevel | Clear a Brick Buddies level together | `Brick Buddies: 1 level` | `0 / 1` |
| weekly days | Finish a daily goal on 3 different days | `Goals on 3 days` | pips |

- Row tags: `Head start` (Good) · `Regulars count` · done: `Done!` · `New goal tomorrow`
- Reward: `🎟 3` · done: `+3 ✓`
- Swap: `🔄 Swap a goal` · `1 free swap a day` · `Pick a goal to swap` · `Cancel` · `Swap` · `🔄 Swap used` · `New swap tomorrow` · refused toast: `Your swap is used for today.`
- Goal-days card: `GOAL DAYS` · `Goals on 3 days` · `🎟 30` · `Any 3 days` · done: `Done ✓` · `New one next week`
- Toasts: `Goal done!` · `+3` · `3 goal days!` · `+30` · `Goals unlocked!` · `New goal: <goal line>`
- All done: `All done today!` · `🎟 +10 from goals` · `New goals tomorrow` · `Done`
- Locked: `Play 1 game to unlock` (board) · `Play 1 game to unlock goals` (panel)
- Loading and error: `Loading goals…` · `Couldn't load goals.` · `Try again`
- Board: `YOUR GOALS` · prompt `Your goals` / `Open` · all done ribbon: `All done today!`
- Never used: any timer or clock, "expires", "hurry", "last chance", "streak", "missed", "claim", "buy", "spin" or "earn N tickets".

**Accessibility & no-chat check.**

| Check | Result |
|---|---|
| Tap targets ≥ 44 px with ≥ 8 px gaps: Goals 48x48, ▶ 44x44, Swap 72x44, the swap footer 196x44, Close 44x44, Done 80x44, Try again 44 tall; row gaps 8; HUD row gaps 8 | Pass |
| Text ≥ 16 px: captions, tags, "x / y" and the Body lines floor at 16; goal lines 20 (16 when wrapped); numbers 34-48; board text 40-60 at 100 px per stud | Pass |
| Contrast ≥ 4.5:1, computed from the tokens: Text on PanelLight 12.5, Muted on PanelLight 6.0, Accent on PanelLight 9.0, Good on PanelLight 6.8, Text on Panel 15.1, Muted on Panel 7.2, Accent on Panel 10.8 | Pass |
| Colour is never the only signal: done = check badge, the word "Done!" and a full bar; pips are filled with a check or hollow rings; swap mode changes the button words; Bad flashes come with a shake and a toast | Pass |
| Every animation has a reduced-motion version (feedback map column) | Pass |
| No chat needed: goals read as icon + number + ≤ 4 words; unlock, progress, done, week and all-done are all on-screen cues with sound | Pass |
| Little reading: the board and the HUD read by icons, bars and pips; the longest goal line is 4 words | Pass |
| Thumb zones: nothing in the bottom-left or bottom-right corners; the HUD entry is top-left; the panel is a centred modal; toasts stay in the top lane | Pass |
| Gamepad: opening the panel selects the first row's ▶ (or Close when all are done); B closes the panel or cancels swap mode | Pass (build note) |
| Phone landscape density: the 3 rows use 208 of 214 px in the compact arrangement | Pass on paper; **must be measured** (6 px slack) |

**Ethics check** (`player-motivation`).

| Line | Result |
|---|---|
| No loss-framed pressure: no timers or countdowns anywhere; unfinished goals wait; counted days never reset; "Goal days", not "this week"; no missed-day grid; no streak; the HUD dot is static and appears once a day | Pass |
| No grinding to exhaustion: a fixed ceiling (10 a day, 30 a week) and a clear "All done today!" that ends on "New goals tomorrow", with no "keep playing" nudge | Pass |
| Purchases separate from play: no shop, Robux or wheel link on any quest surface; the "All done" card's only button is Done; swaps are free and never paid | Pass |
| No pay-to-win: goals pay fixed tickets; nothing paid speeds a goal; losses count | Pass |
| Paid random items: quests never ask anyone to spin; quest tickets are earned tickets on the existing policy path | Pass (n/a) |
| Social pressure is positive: Together goals are swappable, regulars count, no names of other players, no rankings | Pass |
| Works for a 9-year-old with no Robux and no chat: icons, numbers and ▶ Show me; Duels off never deals a mog goal and says so when it swaps one | Pass |
| Nothing reads as gambling: rewards are fixed and shown before play; no reveal or random roll; swaps show the new goal plainly | Pass |

**Quality score.**

| Line | Score | Note |
|---|---|---|
| 1. Clarity | 4 | One screen, three rows, one action per row; no Accent button, by choice (see Layout). Score goals still need the game name on the line; the ▶ Show me beam is what makes them clear to non-readers, so it's 5 only if open question 1 is approved |
| 2. Feedback | 5 | Every input answers within 0.1 s; pressed, loading, success, failure, disabled and locked all exist; nothing pays silently |
| 3. Reward moments | 5 | Anticipation → payoff → next goal on every goal, a real finish moment, and proportionate numbers |
| 4. Visual appeal | 4 | Arcade-at-night panel, chunky kit, gold only on rewards and "All done". Glyph icons until PNGs are uploaded; the board's marquee art waits for VR6 |
| 5. Motivation without manipulation | 5 | Goal gradient (pips), endowed progress (head start), autonomy (swap, Show me), no loss framing, a clear finish |
| 6. Mobile and access | 4 | The landscape compact arrangement has 6 px of slack and the HUD row needs re-measuring with the tournament chip. Both are measurable acceptance criteria below |
| 7. Polish and cost | 4 | Panel ≤ 120 instances, board ≤ 90, toast ≤ 20, "All done" card ≤ 45 including confetti (destroyed after 1 s). No idle motion; the board redraws only when quest data changes |

**New tokens/components** (the main session adds them; nothing inline).
- **`Icons.luau`** (glyphs until PNGs are uploaded; check each renders in Studio, per the gotchas):
  - `quest = "📋"`, `check = "✅"`, `lock = "🔒"`, `swap = "🔄"`, `days = "☀"`, `together = "🤝"`, `games = "🕹"`, `board = "🎲"`
  - per-game tiles: `snake = "🐍"`, `snackdrop = "🍩"`, `baskettoss = "🏀"`, `runescape = "🏃"`, `racers = "🏔"`, `brickbuddies = "🧱"`
  - `mog` is reused. Store the goal's icon name in `Config.Quests.Pool[i].icon`.
- **`UI.luau`:**
  - **`UI.pips(parent, total, size, gap)`** returns `{ frame, set(done) }`. A filled Good disc with a check, or a hollow Muted ring. Used by the HUD entry, the toasts, the goal-days card and the board.
  - **`UI.progressBar(parent, height)`** returns `{ frame, set(fraction, animate?) }`: a PanelLight track, Good fill and Outline stroke, honouring `UI.reducedMotion()`. The tournament reward card's bar can use it too.
  - **`UI.questRow(parent, goal, sizes)`** returns `{ frame, set(goal), setMode("default"|"swap"|"done"|"loading") }`. Updates in place, never rebuilds.
  - **`UI.countUp(label, from, to, seconds, onTick?)`**, shared with the tournament brief; add it once.
- **`Main.client` toasts:** `toastCard(kind, data)`, which shares the "Toast" name and token and adds a FIFO queue. Quest cards wait (see the waiting rule); a plain `toast()` shows at once and re-queues a quest card it interrupts.
- **`Config.Quests` (UI keys):**
  - `PanelMax = Vector2.new(640, 600)`
  - `CompactBelow = 360`
  - `RowHeight = { compact = 64, tall = 72, tablet = 88 }`
  - `ProgressToastSeconds = 2`
  - `DoneToastSeconds = 3`
  - `DaysCardSeconds = 4`
  - `AllDoneSeconds = 6`
  - `MaxProgressToasts = 2`
  - `SwapTimeoutSeconds = 3`
  - `LoadTimeoutSeconds = 5`
  - `Board = { Canvas = Vector2.new(800, 600), MaxDistance = 80, PromptDistance = 12 }`
- **`Config.UIKit`:** `CountUpSeconds = 0.4` and `RewardPopSeconds = 0.25` (shared with the tournament brief). New `HudRow = { Ticket = 168, Goals = 48, Mog = 96, Gap = 8 }`, so the HUD widths leave `Main.client` inline offsets.
- **`Config.Tournament` (proposed in the tournament brief, not built):** `HudRowLeft = 360` (was 328) and a landscape `ChipWidth = 378` (was 400).
- **`FirstHint`:** `FirstHint.pointAt(gameTypes)` for ▶ Show me (if approved), reusing the beam and arrow with "nearest free station of these types"; it is cleared on sit or after `Config.FirstSteps` give-up seconds. `wanted()` already waits under a "Toast".
- **`Sfx.luau`:** nothing new (`BrickPop`, `Point`, `Collect`, `LevelUp`, `Denied`).

**Acceptance criteria** (measured with `scripts/studio/measure-ui.luau` on phone landscape 750x381, phone portrait 401x778 and tablet 1375x1032).
- [ ] The Goals button, ▶, Swap, Close, Done and Try again measure ≥ 44 px on their shortest side, with ≥ 8 px between targets, on all three devices.
- [ ] No text renders below 16 px; goal lines reach 20 px on phones and 26 px on the tablet; the "All done" heading reaches 34 px.
- [ ] Phone landscape: the panel uses the compact two-column arrangement; all three rows and the goal-days card are fully visible without scrolling; nothing is clipped at 323 px usable height.
- [ ] HUD row: the ticket counter, Goals and Mog are inside y 12-60 and don't overlap; with the tournament chip up (landscape), the chip's left edge is ≥ 8 px right of Mog's right edge.
- [ ] Phone portrait: the panel's single column fits without scrolling; goal lines wrap to at most 2 lines.
- [ ] Tablet: the panel caps at 640 wide and is no more than 24 px taller than its content.
- [ ] The Lobby board is readable from 12 studs: rendered text ≥ 40 canvas px; it shows this player's own goals and differs between two test clients.
- [ ] A goal step shows its toast within 0.1 s of the player becoming free (results panel closed, out of the game); a quest toast never overlaps a game screen, a results panel or the tournament card.
- [ ] A goal pays and the done toast's "+N" equals the ticket counter's change; "All done today!" shows once per UTC day, after the third goal.
- [ ] Tapping Swap (row) shows the loading state in the next frame (≤ 0.1 s); success or refusal is visible within `SwapTimeoutSeconds`.
- [ ] Every state in the States table can be reached with DevCommands (`resetProfile`, `quests`, `questDay`, a match, `mog`, Duels off) and matches the mockup.
- [ ] Text search of the quest UI finds none of the strings in the "Never used" list, and no timer or clock appears on any quest surface.
- [ ] With `ReducedMotionEnabled` on, no tween, shake, count-up or confetti runs, and final values show at once.
- [ ] With the panel closed and no toast up, the quest UI has no running tween and no `Heartbeat` or `RenderStepped` connection; no instance growth after 10 open/close cycles and 3 simulated days.

**Mockup** — docs/ui/x2-quest-board.html
