## UI brief: Mog tournament sign-up and status banner (redesign)
Card: TN1 follow-up, tournament banner redesign (client `src/client/Tournament.luau`) · Trends brief: current (last run 2026-11-01, review by 2026-12-31)

**Player goal & moment.** A 9-15 player is walking the arcade or standing near a cabinet. A bell sounds and something appears at the top of the screen. In the next 10 seconds they want to know three things: *what is this, can I get in, and what do I get?* Then they want one tap to join or to dismiss it. Once they've joined, the banner answers *where am I in it?* at a glance ("up next", "on stage", "in the final"), and at the end *what did I win, and what's next?* Players who don't join should see it once, then a quiet chip, and nothing while they play a game.

What's wrong with the build today, measured from the code:
- **Phone landscape:** the 160 px card sits at y=128 in a 323 px usable height, so it covers rows 128-288, the middle of the 3D view. The card can't be reopened after its 12 s.
- **Reading:** the state lives in body-font sentences ("Mog Tournament · 1:42 · 2/4 in"), and the pitch is a 16 px muted paragraph. That fails "readable with little reading".
- **Hidden in chat:** "sign-up cancelled" and "champion" exist only as chat announcements. The players who need them most can't see them, because chat needs an age check.
- **Reward:** "+25 Flex (total 125)" is appended to a sentence: no payoff moment and no next goal. The daily-cap case reads as a refusal ("Daily Flex limit reached").
- **Join:** there's no loading or failure state. Refusals arrive as a toast that lands on top of the banner.
- **Timer loop:** the 0.5 s loop runs for the whole session, not only during sign-up.

**Trend & benchmark.**
- *Trends that changed the design* (`docs/trends.md`):
  - **Chat needs an age check (H, 2026-01-07).** Every tournament cue that today lives only in a chat announcement (opened, cancelled, champion) moves into the banner as icon, colour, motion and sound.
  - **Readable in 3 s on a screen recording (ui-designer guidance).** The champion reward card is built as a clip beat: a big crown, a big number, one line.
  - **Play days and no loss framing (H, 2026-06-15).** The reward card ends on today's Flex bar and a calm "done for today" moment. No streaks and no countdown pressure.
- *Trend ignored on purpose:* the mog theme's looks-rating loops (L, rejected). Nothing in the banner rates players; placings read as positive only.
- *Benchmarks:*

| Pattern (mechanic) | Source and rating | What it does well | What ours does better or differently |
|---|---|---|---|
| A live status shown as a compact strip that expands into a larger view, keeping the same layout in both | Apple HIG, Live Activities: "create consistent layouts between compact and expanded presentations" ([HIG](https://developer.apple.com/design/human-interface-guidelines/live-activities.md)) M | Glanceable, persistent, and the expand/shrink is predictable | Our card and chip share the same seat row and timer pill, so the shrink reads as the same object getting smaller. The chip **re-expands on tap** (today's build can't). It **hides itself during games, menus and cutscenes** |
| Lobby seats that fill up as people join, with bots quietly filling the rest | General pattern in mobile party lobbies; one engine write-up of a `fillWithAI` slot model ([blog](https://sayandeep.bearblog.dev/code-and-logic-for-tournaments-in-the-mankala-engine/)) L, a hypothesis | Shows the gather happening, so joining feels like joining *people* | Many games dress bots up as players. Ours shows empty seats as dashed outlines and says "Free seats get a regular". That is honest, and it follows the arcade-plan rule "label NPCs as named regulars, never as players" |
| Showing a player their next match without making them look at the full bracket | Bracket tool report: players kept refreshing to find their opponent, so previews were added ([Battlefy](https://blog.battlefy.com/introducing-bracket-previews-simplifying-the-tournament-running-experience-7277d223f267)) L | Answers "when do I play?" | Ours puts a 3-step track (Semi, Final, Crown) in the chip all the time, with your node lit and a two-to-four-word status. The full bracket stays on the arena's big screen |

**Layout.** One `ScreenGui` "Tournament" (DisplayOrder 11, default `CoreUISafeInsets`). There are three shapes: **Card**, **Chip** (52 px) and **Reward card**. Each has one primary action at most. All shapes anchor top-right (AnchorPoint (1,0), right edge at -12), so card and chip grow and shrink from the same corner.

*Placement per device* (y is in safe-area coordinates, the same space as the HUD):

| Device | Top | Chip | Card | Reward card | Clearances |
|---|---|---|---|---|---|
| **Phone landscape 750x381 (323 usable), binding** | 12 (HUD row) | 400x52, x 338-738, y 12-64 | 400x162, y 12-174 | 400x162 (side by side) | 30 px right of the Mog button (ends x 308). The centre and left of the 3D view stay clear, and 149 px stays clear below the card. Bottom corners untouched |
| **Phone portrait 401x778** | 128 (`BannerTop`, under the toast and FirstHint lane at y 70-126) | 377x52 (1,-24), x 12-389, y 128-180 | 301x214 (1,-100), x 88-389, y 128-342 | 301x214 (stacked) | The touch menu column is x 12-76 and starts at about y 250, so the card keeps 12 px to its right. The chip ends 70 px above the column |
| **Tablet 1375x1032** | 12 | 400x52, x 963-1363 | 400x162 | 400x162 | 16 px clear of a centred 520 px toast (x 427-947). Same size as the phone, so it reads as a HUD element, not a sparse panel |

*Mode switch:* "wide" when `viewport.X - Config.Tournament.HudRowLeft >= Config.Tournament.ChipWidth` (750 and 1375 pass, 401 doesn't). It's re-evaluated on `ViewportSize` change by repositioning, not by rebuilding.

*Card (sign-up opens, not joined).* Panel background, radius 16, `UI.stroke(Accent, 2)`, `UI.padding(8)`.
- **Wide, 162 tall:**
  1. **Heading row, 28 px:** `UI.icon("trophy", 28)` and "MOG TOURNAMENT" (FredokaOne, MaxTextSize 26, Accent).
  2. **Seat row, 32 px:** a new `UI.seatRow`: four 32 px seat tokens, 8 px apart. The caption "Free seats get a regular" sits to the right (BodyFont 16, Muted).
  3. **Prize line, 20 px:** "Win ⚡25 · Final ⚡15 · Play ⚡10" (FredokaOne 16, Text; the ⚡ is `UI.icon("flex")` in Accent; the numbers come from `Config.Tournament.Flex`). If today's Flex is already at the cap, it reads "Flex done today · play for fun".
  4. **Action row, 44 px:** `UI.pill(card, "timer", "1:42")` · **Join** (`UI.chunkyButton` primary, fills the rest) · **Not now** (quiet, 100 px). Gaps of 8.
- **Portrait, 214 tall:** rows 1-3 are the same. Row 4 is the timer pill on the left and **Later** (quiet, 84 px) on the right. Row 5 is **Join**, full width, at the bottom where the thumb is.

*Chip* (horizontal `UIListLayout`, padding 8, vertical centre; during sign-up the whole body is a button that re-expands the card).
- **Sign-up, not joined:** trophy 28 · seatRow at 24 px tokens with 4 px gaps · timer pill · **Join** primary 96x44.
- **Joined:** the same, with your seat gold with a star, and **Leave** quiet 80x44 in place of Join.
- **Bracket:** new `UI.stepTrack`, 3 nodes at 24 px (the current one 28) with 20 px connectors (Semi, Final, crown) · status word (FredokaOne 18, 16 floor, wraps to 2 lines, fills the rest) · **Leave** quiet 80x44 while `canLeave`.
- **Out, before results:** stepTrack (your node ringed in Muted, later nodes dim) · "Nice run!" · a quiet close 44x44 that hides the chip.
- **Width check** at the narrowest (377): 8+28+8+108+8+98+8+96+8 = 370, so it fits. Bracket at 377: the status gets 149 px, which fits "You made the final!" at 16 px.

*Reward card (results, you placed).*
- **Wide, 162 tall:**
  - **Left column, 104 px:** a 56 px badge circle (crown for the champion, medal otherwise) over the place word (FredokaOne 20, Accent).
  - **Right column:**
    1. A 52 px row: `UI.icon("flex", 40)`, the big number "+25" (FredokaOne 48, Accent), and **Done** (quiet, 80x44) at the right.
    2. "Total ⚡125" (Body 16, Muted).
    3. "Today" with "45 / 100" (FredokaOne 16).
    4. A 12 px bar (PanelLight track, Good fill, Outline stroke).
- **Portrait, 214 tall:** the same parts stacked: the badge row (56 px, place word at 26), then the right column.
- Done is the only action and is quiet; the card has no primary.

*Kit parts used:* `UI.chunkyButton` (primary, secondary, quiet, destructive), `UI.setButtonState`, `UI.pill`, `UI.icon`, `UI.stroke`, `UI.corner`, `UI.padding`, `UI.label`, plus the new `UI.seatRow`, `UI.stepTrack` and `UI.countUp`. No `UI.panel` (this isn't a modal) and no `UI.bezel` (neon is for game identities; confetti is the only neon here).

*Visibility rules:*
- **Hidden** while `player:GetAttribute("InGame")`, while a Menus panel is open, while seated, and for contestants during the mog cutscene (as `docs/mog-cutscene.md` already requires).
- **Comes back** when those end. If the card hasn't been seen yet for this sign-up, the card shows once; otherwise the chip.
- **FirstHint** waits while the card or reward card is up. Add that check to `FirstHint.wanted`.

*Update in place:* state pushes update the existing frame's labels, seats and track rather than calling `clearBanner()` and rebuilding. That stops flicker, lets the pops and count-up play, and keeps instance churn at zero between pushes.

**States.**

| State | Trigger (TournamentState) | Looks like | Says |
|---|---|---|---|
| Empty (idle) | `phase == "idle"`, nothing pending | Nothing on screen | — |
| Sign-up opens | `phase == "signup"`, `fresh`, not joined | The card drops in from the top, with a bell | "MOG TOURNAMENT" · seats · prizes · timer · Join / Not now |
| Sign-up chip | 12 s later (`CardSeconds`), or Not now/Later | The card shrinks into the chip; tapping the chip reopens it | Seats, timer, Join |
| Loading (joining) | Join tapped, no push yet | Join in `setButtonState("loading")`. Your seat shows a ghost token (50% gold star) within 0.1 s | "⏳" |
| Success (joined) | push with `joined` | Your seat pops gold with a star, the stroke flashes Good for 0.4 s, Join becomes Leave. If the card was open it shrinks to the chip | Seat says it; no sentence needed |
| Full | `count >= spots`, not joined | Four filled seats, Join disabled; the timer keeps counting calmly (≤ 0:10) | Join reads "Full" |
| Locked (Duels off) | `State.profile.duelsOff` | Join becomes **secondary** "Duels off" with the `mog` icon. Tapping it opens the Mog menu (`Mog.openMenu`), where the toggle lives | "Duels off" · the card caption becomes "Turn Duels on to join" |
| Error (refused) | no `joined` push within `JoinTimeoutSeconds` (3 s), or a refusal notice | Join returns to default, the chip shakes ±2 px ×3, and the stroke flashes Bad for 0.4 s; the server's toast explains | Unchanged server toasts: "Finish what you're doing first." / "Can't join this round." / "Sign-up has closed." / "This tournament is full." |
| Bracket: up next | `phase == "bracket"`, `me.next` | The current node is gold and ringed | "You're up next" |
| Bracket: on stage | `me.live` | Hidden for contestants during the cutscene; shown otherwise | "On stage!" |
| Bracket: made the final | won the semi, final waiting | Semi node checked, Final node gold | "You made the final!" |
| Leave? (bracket only) | Leave tapped once in the bracket | Leave turns **destructive** "Leave?" for `LeaveConfirmSeconds` (3 s), then reverts. In sign-up, Leave is one tap (it costs nothing) | "Leave?" |
| Out | lost the semi | Semi node ringed Muted, later nodes dim, quiet close | "Nice run!" |
| Success (results) | `phase == "results"`, `reward.flex > 0` | Reward card (see Reward moment) | "Champion!" / "Finalist!" / "Top 4!" · "+25" · "Total ⚡125" · "Today 45 / 100" |
| Daily cap reached | `reward.flex == 0` (or `capped`) | Reward card with the badge, no big number, a full bar with a check | "Flex done for today. GG!" |
| Didn't start | was joined in sign-up and the next push is `idle` (the client infers it; no server change) | Chip with the flag icon and the default (non-gold) stroke, 4 s, then gone | "No tournament this time. Next one soon!" |
| Champion (not entered) | `phase == "results"`, not an entrant, `champion` set | Chip with the crown, default stroke, no button, no sound, 5 s | "<name> is champion!" |

**Feedback map.**

| Trigger | Visual | Sound (Sfx) | Motion and timing | Reduced-motion fallback |
|---|---|---|---|---|
| Sign-up opens (`fresh`) | Card appears | `Bell` (new); until it's added, `Collect` at 0.6, pitch 1.2 (as built) | Slides 12 px down and fades in, 0.15 s Quad Out | Appears in place |
| Any press | Button shrinks | — (the result brings the sound) | Kit pop 0.94 over 0.08 s, back over 0.12 s | No scale change |
| Join tapped | Spinner; ghost seat | `BrickPop` 0.4 | Local, within 0.1 s, before the server answers | Same, no motion |
| Joined (push) | Your seat turns gold with a star, stroke flashes Good | `Point` | Token 1.3 → 1 in 0.25 s, Back Out; stroke 0.4 s | Set gold; Good stroke held 0.4 s, no tween |
| Join refused or timeout | Button back to Join, stroke Bad | `Denied` | Shake ±2 px ×3 over 0.24 s | Stroke flash only |
| Another player takes a seat | That seat fills | — (silent, so joins don't stack noise) | Fade-in 0.15 s | Set directly |
| Card → chip (12 s, Not now) | One frame shrinks from the corner | — | Size tween 0.15 s Quad Out; content cross-fades | Swap instantly |
| Chip tapped (sign-up) | Chip grows into the card | `BrickPop` 0.3 | Reverse, 0.15 s | Swap instantly |
| Timer tick | Timer text | — | Text only, every 0.5 s; never red, never pulsing (arcade-plan: calm timer) | Same |
| You advance in the bracket | Node checks, connector fills, next node lights | `Collect` 0.5 | Node pop 0.25 s Back Out | Set directly |
| Leave tapped (bracket) | Leave → destructive "Leave?" | `BrickPop` | Colour change; 3 s window | Same |
| Leave confirmed | Chip fades out | `BrickPop` pitch 0.8 | Fade 0.15 s | Removed |
| Results (placed) | Reward card | `LevelUp` (champion) / `Collect` (others); then up to 5 `Point` ticks, pitch 1.0 → 1.2 | See Reward moment | Final values at once; the one opening sound only |
| Didn't start / champion chip | Chip | — | Fade in 0.15 s; out after 4 s / 5 s | Shown and removed |

**Reward moment** (placed players only).
1. **Anticipation, 0-0.3 s:** the chip grows into the reward card (0.15 s). The badge drops in from scale 1.4 to 1 (0.25 s, Back Out) with `LevelUp` for the champion or `Collect` for the others.
2. **Payoff, 0.3-0.7 s:** "+0" counts up to "+25" over 0.4 s (`Config.UIKit.CountUpSeconds`) with up to 5 `Point` ticks. Champion only: 12 confetti bits in the identity neons fall for 1 s inside the card's area and are destroyed.
3. **Next goal, 0.7-1.1 s:** "Total ⚡125" and "Today 45 / 100" fade in, and the today bar fills from the old value to the new one over 0.4 s.
   - At 100 the line becomes "Flex done for today. GG!" with a check.
   - There is no "play more" nudge and no countdown to the next tournament (the arena's big screen shows "NEXT MOG").
4. **Hold:** `RewardHoldSeconds` (6 s), or until Done is tapped, then a 0.15 s fade. The reward is proportionate: every placing gets the same card, and only the badge and number change.

**Copy** (exact strings; FredokaOne unless marked Body).
- Card heading: `MOG TOURNAMENT`
- Seat caption (Body): `Free seats get a regular` · locked: `Turn Duels on to join`
- Prize line: `Win ⚡25 · Final ⚡15 · Play ⚡10` (numbers from `Config.Tournament.Flex`) · capped: `Flex done today · play for fun`
- Buttons: `Join` · `Not now` (wide) / `Later` (portrait card) · `Leave` · `Leave?` · `Full` · `Duels off` · `Done`
- Bracket status: `You're up next` · `On stage!` · `You made the final!` · `Nice run!`
- Reward badges: `Champion!` · `Finalist!` · `Top 4!`
- Reward lines: `+25` · `Total ⚡125` · `Today` `45 / 100` · `Flex done for today. GG!`
- Didn't start: `No tournament this time. Next one soon!`
- Champion, not entered: `<name> is champion!`
- Seat token names (instance `Name`, for `measure-ui`): `YourSeat`, `PlayerSeat`, `FreeSeat`
- Retired: the pitch on the card (FirstHint and How to Play carry it), `Mog Tournament · 1:42 · 2/4 in`, `Sign-up closes in …`, `Daily Flex limit reached`.

**Accessibility & no-chat check.**

| Check | Result |
|---|---|
| Tap targets ≥ 44 px (Join 96-300x44, Leave 80x44, Not now 100x44, Later 84x44, Done 80x44, close 44x44, chip body 52 tall) with ≥ 8 px between them | Pass |
| Text ≥ 16 px: caption, prize line, total and status floor at 16; heading 26; number 48 | Pass |
| Contrast ≥ 4.5:1 (computed from the tokens): Text on Panel 15.1, Muted on Panel 7.2, Accent on Panel 10.8, OnAccent on Accent 10.3, Muted on PanelLight 6.0, Good on Panel 8.1 | Pass |
| Colour never the only signal: your seat has a star, players have the person glyph, free seats are dashed, step nodes show a check, dot or crown, and Leave? changes its word as well as its colour | Pass |
| Every animation has a reduced-motion version (feedback map column) | Pass |
| No chat needed: opened (bell and card), cancelled (chip), champion (chip), your place (track), reward (card). The chat announcements stay as a duplicate | Pass |
| Little reading: the card reads through trophy, seats, ⚡ numbers, timer and a gold Join; no chip text is longer than 4 words except the 7-word "didn't start" line | Pass |
| Thumb zones: nothing in the bottom corners; on landscape the controls sit top-right; in portrait Join is the card's bottom row | Pass |
| Gamepad: Join is `SelectedObject` when the card opens; the chip is selectable; B maps to Not now | Pass (build note) |

**Ethics check** (`player-motivation`).

| Line | Result |
|---|---|
| No loss-framed pressure: calm timer (no red, no pulse, no "hurry"); missing a tournament costs nothing and the next comes in 10-15 min; the cap reads "done for today. GG!", not "limit reached" | Pass |
| No grinding to exhaustion: the daily Flex cap is visible as a bar with a clear done moment | Pass |
| Purchases separate from play: no buy prompt, no Robux, no shop link anywhere in the banner | Pass |
| No pay-to-win: Flex is fixed by placing; nothing paid affects a placing | Pass |
| Paid random items: none. Flex is fixed, not random; no cosmetic drop is shown until one exists | Pass (n/a) |
| Social pressure is positive: losers are never named ("Nice run!", "Top 4!"); a non-entrant sees the champion silently for 5 s; no win or loss counts | Pass |
| Works for a 9-year-old with no Robux: free, always runs (regulars fill seats), and Duels off is a clear locked state with a way to change it | Pass |
| NPCs are honest: free seats say a regular fills them; regulars are never drawn as players | Pass |

**Quality score.**

| Line | Score | Note |
|---|---|---|
| 1. Clarity | 4 | One primary per shape; the bracket status still leans on 2-4 words, with the track carrying most of it |
| 2. Feedback | 5 | Join answers locally within 0.1 s; pressed, loading, success, failure, disabled and locked all exist |
| 3. Reward moments | 4 | Proportionate, honest, with a near goal and a done moment. Capped at 4 because a tournament still has no cosmetic drop (deferred in TN1), so Flex has no visible use beyond its total. The fix is outside this card: give Flex a place to be seen (profile card or arena screen) |
| 4. Visual appeal | 4 | Arcade-at-night panel, chunky kit, gold kept for Join, your seat and the number. Glyph icons until PNGs are uploaded |
| 5. Motivation without manipulation | 5 | Goal gradient on today's bar, endowed "Play ⚡10", no loss framing, honest NPC seats |
| 6. Mobile and access | 4 | Landscape now leaves the centre clear and uses the HUD row. The portrait card shares the left edge with the menu column at 12 px, so this must be measured, not assumed |
| 7. Polish and cost | 4 | Chip ≤ 30 instances, card ≤ 50. Updates in place; the timer loop runs only during sign-up |

**New tokens/components** (the main session adds them; nothing inline).
- **`Icons.luau`:**
  - `flex = { glyph = "⚡" }`
  - `player = { glyph = "👤" }`
  - `medal = { glyph = "🏅" }`

  Check each renders in Studio, per the rendering gotchas; the step track's "✓", "●" and "○" glyphs need the same check, or move them into `Icons` as `check`, `dot` and `ring`.
- **`UI.luau`:**
  - **`UI.seatRow(parent, spots, size, gap)`** returns `{ frame, set(count, mine: boolean, ghost: boolean?) }`.
  - **`UI.stepTrack(parent, steps, size)`** returns `{ frame, set(current, doneUpTo, out: boolean?) }`. It's reusable for quest ladders.
  - **`UI.countUp(label, from, to, seconds, onTick?)`**, which honours `UI.reducedMotion()`.
- **`Config.UIKit`:**
  - `CountUpSeconds = 0.4`
  - `RewardPopSeconds = 0.25`
  - `ChipHeight = 52`
- **`Config.Tournament`:**
  - `ChipWidth = 400`
  - `HudRowLeft = 328`, the x where the HUD row ends: the Mog button's right edge plus 20
  - `CardHeight = 162`
  - `CardHeightNarrow = 214`
  - `NarrowCardInset = 100`, the portrait card width offset that clears the menu column
  - `JoinTimeoutSeconds = 3`
  - `RewardHoldSeconds = 6`
  - `CancelChipSeconds = 4`
  - `ChampionChipSeconds = 5`
  - `LeaveConfirmSeconds = 3`
  - `BannerTop` stays at 128 (portrait only)
- **`Sfx.luau`:** `Bell`, a short bright bell from Pro Sound Effects (no user uploads).
- **TournamentState changes (additive; the existing shape stays):**
  - `me = { round = "semi" | "final", next = boolean, live = boolean }`, so the client doesn't parse `status` strings. `status` stays as the fallback text.
  - `reward.today`: Flex earned today after this award. The cap comes from shared `Config.Tournament.FlexDailyCap`.
- **TournamentService:** drop the two success notices ("You're in! Regulars fill any empty seats." and "You left the tournament."), because the banner shows both and the toast would land on it. Keep every refusal notice.
- **FirstHint:** `wanted()` also returns false while the Tournament card or reward card is open.
- **Check:** the client must see `State.profile.flexToday` (capped prize line) and `duelsOff` (locked state). If they aren't pushed, the prize line falls back to the full line and Duels off falls back to the error path.

**Acceptance criteria** (measured with `scripts/studio/measure-ui.luau` on phone landscape 750x381, phone portrait 401x778 and tablet 1375x1032).
- [ ] Every button and the chip body measure ≥ 44 px on their shortest side, with ≥ 8 px between targets, on all three devices.
- [ ] No text renders below 16 px; the card heading reaches 26 and the reward number 48 where there is room.
- [ ] Phone landscape: the chip is inside x 338-738, y 12-64; the card's bottom edge is ≤ 175 px down the 323 px safe area; nothing overlaps the ticket or Mog buttons; nothing enters the bottom 150 px.
- [ ] Phone portrait: the chip spans y 128-180 and the card y 128-342; the card's left edge is ≥ 8 px right of the menu column; nothing overlaps the toast lane (y 70-126).
- [ ] Tablet: the chip and card are ≥ 8 px clear of a 520 px centred toast.
- [ ] Tapping Join shows the loading state and ghost seat in the next frame after `Activated` (≤ 0.1 s); success or failure is visible within `JoinTimeoutSeconds`.
- [ ] Every state in the States table can be reached with DevCommands (`tournament open|join|close|go`, `resetProfile`, Duels off), and each matches the mockup.
- [ ] The banner is hidden while `InGame`, while a Menus panel is open and during a contestant's cutscene, and comes back afterwards (card once if unseen, else chip).
- [ ] The "didn't start" and champion chips appear with chat disabled.
- [ ] With `ReducedMotionEnabled` on, no tween, shake, count-up or confetti runs, and final values show at once.
- [ ] With the tournament idle there is no running tween, no `Heartbeat` connection and no timer loop.
- [ ] The chip has ≤ 30 instances and the card ≤ 50; no instance growth after 5 card ↔ chip cycles and 3 full tournaments.

**Mockup** — docs/ui/tournament-banner.html

**Decisions (Daniel, 2026-11-01):** (1) Leave takes two taps once the bracket has started (a red "Leave?" for 3 s); sign-up and the mog's own Leave pill stay one tap. (2) Yes: add `me` and `reward.today` to `TournamentState` and drop the server's two success toasts. (3) Yes: a silent 5 s "<name> is champion!" chip for players who did not enter. (4) The Flex icon is the lightning bolt (`zap`). (5) The dismiss label is "Not now" everywhere. **Copy changes approved 2026-11-01 (D9, from the HUD overhaul):** podium icons instead of words, the seat caption shown only once, the Duels-off caption dropped, "Next one soon!" between tournaments; the card is restyled with the arcade kit (docs/ui/hud-overhaul.md). **Also decided:** Flex is paid only to players who finish their matches; a player who walks out of a played match or lets it time out gets none (built, `TournamentRules` `quit`).
