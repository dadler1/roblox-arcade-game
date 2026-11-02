## UI brief: Daily gift (7 stamps): entry button, gift panel, "Gift ready!" and claimed cards
Card: B1b, the 7-stamp daily gift (`docs/cards/daily-gift.md`, draft pack) · Trends brief: current (last run 2026-11-01, review by 2026-12-31)

**Player goal & moment.** A 9-15 player on a phone has just closed a results panel, often their very first one. In the next 10 seconds they should see that a gift is waiting, open it with one tap, press one big button and watch a stamp land on a 7-stamp card, with the big stamp 7 in view. On later visits the entry tells them at a glance which of three things is true: nothing yet ("finish a game"), ready (gold dot), or done for today (green check). No reading, no timer, nothing to lose.

Three surfaces, built from the Quests kit (`card`, `iconTile`, `makePips`, `closeOnTap`, `tween`, `enqueue`) and `UI.panel`, so nothing new in look:
1. **Entry:** a self-contained 48x48 `UI.chunkyButton` (secondary) with the `gift` icon. `Gift.placeEntry` positions it from `Config.DailyGift.Entry`. This brief does not lay out the HUD row (another session owns it).
2. **Gift panel:** `UI.panel` in the `Quests` gui: title row, the strip of 7 stamps, one footer (Claim, or a status line), Close.
3. **Cards:** "Gift ready!" and the claimed "+N" card, in the Quests toast queue.

**Trend & benchmark.**
- *Trends that changed the design* (`docs/trends.md`):
  - **Ranking rewards 28-day play days (H).** One stamp per day number. The UI counts *stamps*, never days: no calendar, no weekday labels, no gaps in the strip.
  - **Chat needs an age check (H).** Every state reads as icon, colour, shape and one short line: the dot is a gold *disc* at top right, the done mark is a green *check* at bottom right, so colour is never the only signal.
  - **Rejected patterns: resets, countdowns, FOMO.** No timer, no "missed", no "yesterday", no streak count, no "double it", no shop or wheel link. A gift not opened today is simply not offered tomorrow until a game is finished, and nothing says so.
  - **ui-designer guidance: phones first, clip beats.** Stamp 7 is a 3-second clip beat: a big stamp slams, confetti, "Full card!".
- *Trend ignored on purpose:* the Creator Rewards 10-minute floor. The gift adds no minutes.
- *Benchmarks:*

| Pattern (mechanic) | Source and rating | What it does well | What ours does better or differently |
|---|---|---|---|
| 7-day login calendar with escalating rewards that **resets to day 1** on a missed day | Developer forum thread on daily-bonus logic ([gamedev.net](https://gamedev.net/forums/topic/699182-daily-bonus-logic/5405685/)) L; ad-network blog on top studios' login strategies ([ironSource LevelUp](https://medium.com/ironsource-levelup/keeping-players-engaged-common-strategies-for-daily-login-by-top-studios-b20d9b595035)) M | A clear 7-step goal and a big day-7 prize; the strip is the motivation | **No reset and no escalation pressure.** Steps 1-6 pay the same, so a skipped day costs nothing. It needs a *finished game*, not a login, so the gift rewards play. The strip never shows gaps |
| Non-resetting streak with a **"freeze" or a paid restore** | ironSource LevelUp (above) M; a large vehicle game's streak-freeze forum post ([forum](https://forum.warthunder.com/t/work-in-progress-freezing-daily-login-streaks/360836)) L, a hypothesis | Removes the worst frustration of resets | Ours needs nothing to protect, so there is **nothing to buy or spend**: no freeze, no restore, no Robux catch-up. The first-time line says it in 8 words |
| Paper **loyalty stamp card**: a stamp per visit, the last box is the prize; partly filled cards get finished more | Nunes & Drèze 2006, *The Endowed Progress Effect* (J. Consumer Research) H | Progress you can see and touch; the final box is anticipation by itself | We keep the physical feel (a rotated ink mark that *slams* down, a bigger last box) but **don't fake-endow** a free stamp, which would inflate the reward. Goal gradient comes from "4 more to 🎁 +15" instead |

**Layout.** The panel is `UI.panel(panelGui, "GiftPanel", Config.DailyGift.PanelMax)` in the `Quests` ScreenGui (DisplayOrder 5); cards are in `Toasts` (DisplayOrder 20). Default `CoreUISafeInsets`; coordinates below are in the safe area. **Proposed `PanelMax = Vector2.new(640, 380)`** (spec: 560x360; see "Changes to the spec").

*Panel structure (all devices):* padding 12 · title row 36 px ("Daily gift", FredokaOne 34 max, Accent, left) with Close (quiet ✕, 44x44, top right) · 10 px gap · body: **strip**, 12 px gap, **footer** (56 px; 60 on tablet), 8 px gap, **caption** (Body 16, Muted, centred). The panel's height is set to its content through `UISizeConstraint.MaxSize.Y` on portrait and tablet, as the quest panel does.

| Device | Panel | Strip | Stamp 1-6 | Stamp 7 | Footer · caption | Height used |
|---|---|---|---|---|---|---|
| **Phone landscape 750x381 (323 usable), binding** | 640x284 (cap 640; 88% of 323), inner 616x260, body 214 | one row of 7, gap 8, bottoms aligned; 6×76 + 106 + 6×8 = 610 of 616 | 76x84 | **106x100** (1.39× wider, 1.19× taller) | Claim 260x56 centred · caption 20 (one line) | 100 + 12 + 56 + 8 + 20 = **196 of 214** (18 px slack) |
| **Phone portrait 401x778** | 369 wide, inner 345, height to content ≈ 356 (cap 380) | two rows, 4 columns, gap 8; stamp 7 spans 2 columns | 80x80 | **168x80** (2.1× wider; icon 40 vs 28, number 26 vs 20) | Claim full width 345x56 · caption up to 2 lines (40) | 80+8+80 + 12 + 56 + 8 + 40 = 284 body, ≈ 356 panel |
| **Tablet 1375x1032** | 640 wide (cap), height to content ≈ 318 | one row, as landscape, one step taller | 76x96 | **106x116** | Claim 300x60, text one step up (30) · caption 20 | 116 + 16 + 60 + 12 + 20 = 224 body |

The arrangement switches on the panel body's `AbsoluteSize.X < Config.DailyGift.NarrowBelow` (480, the draft's inline number), re-run on `AbsoluteSize` change.

*Stamp tile* (local `stampTile` in `Gift.luau`; radius 12, padding 4, vertical: number · icon · reward):

| Tile | Background | Stroke | Number (top, 16; 20 on stamp 7) | Centre (28 px; 40 on stamp 7) | Reward (bottom, FredokaOne 20; 26 on stamp 7) |
|---|---|---|---|---|---|
| Stamped | Good | none | OnGood | the **stamp mark**: a 36 px (52 on 7) ring of OnGood 3 px with a ✓, rotated −8° (a plain TextLabel rotates fine; no rotated CanvasGroup) | `+5` OnGood |
| Next, ready | PanelLight | **Accent 3 px** (the same gold as Claim, so the eye links them) | Text | `ticket` icon (stamp 7: `gift`) | `+5` Accent |
| Next, not ready or done today | PanelLight | Muted 2 px | Text | `ticket` / `gift` icon | `+5` Text |
| Still to come | PanelLight | none (stamp 7: Muted 2 px, so the big box always reads as special) | Muted | `ticket` / `gift` icon | `+5` Text; stamp 7 `+15` Accent |
| Loading skeleton | PanelLight at 50% | none | — | — | — |

*Footer* (one slot, one thing in it):
- **Ready:** `UI.chunkyButton` **primary**, icon `ticket`, text `Claim +5` (`+15` on stamp 7), `Name = "Claim"`. The only Accent button on the panel.
- **Every other state:** a status line (FredokaOne 26, centred) and at most one secondary button beside it (Try again, or the optional ▶ Show me). No disabled Claim: a greyed button reads as "broken", a sentence reads as "not yet".
- **Portrait (narrow) with a Try again:** "Couldn't load your gift" or "Saving is paused" plus a button doesn't fit 345 px at 26 px, so the button (160x44) takes the footer alone and the status moves to the caption's first line (FredokaOne 20, Muted), with the Body line under it.

*Primary action:* Claim, when ready. Close is quiet. Nothing in the footer or caption links to the shop, wheels or packs.

*Entry (48x48, self-contained; the HUD session places it):*

| State | When | Looks like |
|---|---|---|
| Hidden | Before the player's first counted match ever (`view.seen` false), and while the HUD is hidden (games, results) | `Visible = false` |
| Not ready | Seen, no counted match today | secondary button, `gift` icon 26 px, nothing else |
| Ready | `view.ready and view.canSave` | + a 12 px **Accent disc** at top right (Outline 2 px ring), static. **One bounce** (scale 1 → 1.15 → 1, 0.3 s, Back Out) when the "Gift ready!" card plays, once per day; never loops |
| Stamped today | `view.claimedToday` | + an 18 px **Good disc with ✓** (OnGood) at bottom right; no dot |
| Pressed | tap | kit pop 0.94 |

The badges are children of the button, so they move with it wherever `placeEntry` puts it.

*Cards (Quests queue, toast lane y 70, width min(80%, 440)):*
- **"Gift ready!", 60 px, default stroke:** `iconTile("gift", 44)` · "Gift ready!" (FredokaOne 20) over "Tap to open" (Body 16, Muted) · right: ticket icon + `+5` (FredokaOne 26, Accent; `+15` on stamp 7). The whole card is a button that **opens the panel** and removes the card. Holds `ReadyToastSeconds` (3). **Not soft:** never dropped.
- **Claimed, 72 px, Accent stroke:** left: `makePips(7, 12, 4)` filled to the new step, with stamp 7 drawn as a 16 px pip · under it `Stamp 3!` (FredokaOne 20) · right: `+5` (FredokaOne 34, Accent) with the ticket icon · under the number, the next goal (Body 16, Muted): `4 more to 🎁 +15`. Stamp 7: 96 px, heading `Full card!` (26, Accent), `+15` at 48 px, line `New card tomorrow`. Holds `ClaimedToastSeconds` (4). It queues **when the panel closes** (or at once if the claim answer arrives with the panel already closed), never over the open panel.

*Toast order on the first match (Decision 10):* results panel closes → the queue plays `Goals unlocked!` (Quests `showNote`, star icon, `Collect`, 2 s; the Goals button pops) → 0.2 s → `Gift ready!` (`Point` 0.4; the gift entry appears and bounces once) → 3 s → the ONB1 arena hint may show. Both arrive in one server call (`QuestState` before `GiftState`), so both are queued before the first plays.

*Kit parts used:* `UI.panel`, `UI.chunkyButton` (primary, secondary, quiet), `UI.setButtonState`, `UI.icon`, `UI.label`, `UI.corner`, `UI.stroke`, `UI.padding`; from the Quests kit `card`, `iconTile`, `makePips`, `closeOnTap`, `tween`, `enqueue`. No `UI.bezel` (no neon on chrome); the four game neons appear only as stamp-7 confetti.

**States.**

| State | When | Looks like | Says |
|---|---|---|---|
| Hidden / locked | Never finished a counted match | No entry; no way to open the panel | — |
| Loading | Panel open, no `GiftState` yet | 7 static skeleton tiles (stamp 7 still bigger), no shimmer; footer status in Muted | `⏳ Loading your gift…` |
| Error | No view after `LoadTimeoutSeconds` (5) | Skeleton stays; secondary `Try again` (160x44) beside the status (portrait: see Footer) | `Couldn't load your gift` |
| Saving paused | `view.canSave == false` (temporary profile or lost lock) | Strip drawn normally; no Claim; status in Muted with secondary `Try again` (re-requests); entry shows no dot | `Saving is paused` · caption `Your stamps are safe.` |
| Not ready | Seen, no counted match today | Strip; next tile Muted ring; status line; optional secondary `▶ Show me` 120x44 (needs Daniel's OK, see questions) | `Finish 1 game` · caption `to open today's gift.` |
| Ready (first time) | Ready and `step == 0` | Next tile (1) gold ring; Claim | `Claim +5` · caption `Stamps never go away.` `Come back any day.` (one line on landscape and tablet, two on portrait) |
| Ready | Ready, `step` 1-5 | Stamped tiles green with marks; next gold ring; Claim | `Claim +5` · caption `4 more to 🎁 +15` |
| Ready, big stamp | Ready, next is 7 | Stamp 7 gets the gold ring | `Claim +15` · caption `Today: the big stamp!` |
| Claiming | Claim tapped | Claim → `setButtonState("loading")` in the same frame; Close stays active | `⏳ …` |
| Claim refused | `refused` = `error` | Claim comes back; it shakes ±2 px ×3; `Denied`; caption swaps to a Text line with a Bad ✕ icon (Bad text on Panel is only 4.6:1, so the words stay Text) | `Couldn't save. Try again.` |
| Refused, saving | `refused` = `saving` | Goes to the Saving paused state, with `Denied` | as Saving paused |
| Refused, stale view | `refused` = `played` or `claimed` | The panel redraws from the fresh view (Not ready, or Stamped today); no toast | — |
| Stamped today | `claimedToday`, step 1-6 | All stamped tiles green; the next tile Muted ring; footer status in Good with ✓ | `✓ Stamped today.` · caption `Next stamp tomorrow.` then `3 more to 🎁 +15` (one line on landscape and tablet, two on portrait) |
| Full card (step 7 claimed today) | `claimedToday and step == 7` | All 7 green, stamp 7's mark 52 px; confetti once, at the claim | `Full card!` (Accent) · caption `New card tomorrow.` |
| Wrap (new card) | The next day after a full card (`filled == 0`, `step == 7`) | Empty strip; tile 1 ring (gold when ready) | Ready: `Claim +5` · caption `New card! 7 more to 🎁 +15` · not ready: as Not ready |
| Hidden during play | `InGame`, seated, results, tournament card | Entry hides with the HUD; the panel closes; cards wait in the queue | — |

**Feedback map.**

| Trigger | Visual | Sound (Sfx) | Motion and timing | Reduced-motion fallback |
|---|---|---|---|---|
| Any button press | Button shrinks | — | Kit pop 0.94 over 0.08 s, back over 0.12 s | No scale |
| Entry or "Gift ready!" card tapped | Panel opens | `BrickPop` 0.4 | Panel fades and scales from 0.96, 0.15 s Quad Out | Appears at once |
| Claim tapped | Spinner on Claim within 0.1 s | `BrickPop` 0.25 (the stamp lifts) | Pop as above | Same, no scale |
| Stamp lands (steps 1-6) | Mark lifts over the tile, slams, tile turns Good; `+5` rises from the tile | `Collect` 0.6 at the slam | Lift 1.6× at 50% transparency 0-0.12 s; slam to 1× 0.18 s Quad In; tile squash 0.94 → 1, 0.12 s Back Out; `+5` rises 16 px and fades 0.4 s; footer cross-fades to "Stamped today." 0.15 s at 0.7 s | Tile set to stamped, footer swapped, `Collect` only |
| Stamp 7 lands | As above with the 52 px mark; confetti in the panel; "Full card!" pops | `Collect` 0.6, then `LevelUp` 0.7 at +0.25 s | Confetti: 16 bits, four neons, 1 s, clipped to the panel, destroyed after; heading pop 1.3 → 1, 0.25 s Back Out | No confetti, no pop; `Collect` + `LevelUp` |
| Claim refused | Claim shakes; Bad ✕ caption | `Denied` 0.5 | ±2 px ×3 over 0.24 s | Caption only |
| Gift becomes ready (after the queue frees) | "Gift ready!" card; entry dot; entry bounce | `Point` 0.4 | Card: kit `card` scale 0.94 → 1, 0.15 s; entry 1 → 1.15 → 1, 0.3 s Back Out, **once** | Card appears; dot only |
| Panel closes after a claim | Claimed card in the queue; `+0` counts to `+5` | `Point` 0.4 at the end of the count | Count 0.4 s; pips set | Final number at once |
| Card tapped | Ready card opens the panel; claimed card closes | — | Fade 0.15 s | Removed |
| Try again | Spinner on the button, then the state redraws | — | Within 0.1 s | Same |
| Idle | Nothing moves | — | No idle tween, pulse or shimmer anywhere | — |

**Reward moment.**
1. **Steps 1-6, in the panel (≈ 1 s after the server answers):**
   - *Anticipation (0-0.12 s):* the ink mark appears above the gold-ringed tile, big and see-through, as if a stamp is being lifted.
   - *Payoff (0.12-0.7 s):* it slams down (`Collect`), the tile goes green, the tile squashes and settles, and `+5 🎟` rises out of it while the HUD ticket counter counts up.
   - *Next goal (0.7-0.9 s):* the footer becomes `✓ Stamped today.` and the caption `Next stamp tomorrow. 3 more to 🎁 +15`; the next tile gets a soft Muted ring (not gold: it isn't ready).
   - *Echo on close:* the claimed card (`Stamp 4!`, `+5`, `3 more to 🎁 +15`) plays in the queue, 4 s, and can be tapped away.
2. **Stamp 7 (once per 7 claims, ≈ 1.5 s):** the same slam with the bigger mark, then `LevelUp`, confetti inside the panel for 1 s and `Full card!`. The caption says `New card tomorrow.` There is no "keep going" prompt and no link anywhere.
3. **Proportion:** `+5` is drawn at 34 px in cards and rises from a small tile; `+15` at 48 px from the big tile. No multiplier, no "double", no fake bigger number. Confetti is used here and on the quest "All done" card only.

**Copy** (exact strings; FredokaOne unless marked Body; at most 4 words per line, numbers and icons count as words).
- Entry: no text; `Name` "GiftButton".
- Panel title: `Daily gift`
- Claim: `Claim +5` / `Claim +15` (with the `ticket` icon) · loading: kit `⏳ …`
- Captions (Body): `Stamps never go away.` + `Come back any day.` (first time) · `4 more to 🎁 +15` (the number is `Steps − filled`: it counts today's stamp before a claim and drops by one after it; `Today: the big stamp!` when next is 7; nothing after stamp 7) · `New card! 7 more to 🎁 +15`
- Stamped today: `✓ Stamped today.` + Body `Next stamp tomorrow.`
- Full card: `Full card!` + Body `New card tomorrow.`
- Not ready: `Finish 1 game` + Body `to open today's gift.`
- Show me (optional): `▶ Show me`
- Loading and error: `⏳ Loading your gift…` · `Couldn't load your gift` · `Try again`
- Saving paused: `Saving is paused` · Body `Your stamps are safe.` · `Try again`
- Refused: Body `Couldn't save. Try again.`
- Cards: `Gift ready!` · Body `Tap to open` · `+5` · `Stamp 4!` · `3 more to 🎁 +15` · `Full card!` · `+15` · `New card tomorrow`
- Toast queue texts that replace the draft's `REFUSALS` (only shown with the panel closed): `played` → `Finish 1 game first.` · `claimed` → `Stamped today already.` · `error`/`profile` → `Couldn't save. Try again.` · `saving` → `Saving is paused.`
- **Never used** on any gift surface: a timer, clock or hours, `yesterday`, `missed`, `skip`, `streak`, `reset`, `lose`, `expires`, `hurry`, `last chance`, `double`, `buy`, `spin`, `shop`, `Robux`, weekday names.

**Accessibility & no-chat check.**

| Check | Result |
|---|---|
| Tap targets ≥ 44 px, ≥ 8 px apart: entry 48x48; Claim 260x56 (345x56 portrait, 300x60 tablet); Close 44x44; Try again 160x44 (140 for saving on wide); Show me 120x44; the ready card 60 tall and ≥ 300 wide. Stamp tiles are not buttons | Pass |
| Text ≥ 16 px: tile numbers 16 (20 on 7), rewards 20 (26), captions Body 16, status 26 (20 in the portrait caption), Claim 26 (30 tablet), card numbers 26-48 | Pass |
| Contrast ≥ 4.5:1 (computed from the tokens): OnAccent on Accent 10.3; OnGood on Good 7.5; Text on PanelLight 12.5; Muted on PanelLight 6.0; Accent on PanelLight 9.0; Good on Panel 8.2; Muted on Panel 7.2. Bad on Panel is 4.6, so Bad is used only for the ✕ icon, never for words | Pass |
| Colour is never the only signal: stamped = green **and** a ✓ mark; next = gold ring **and** it is the one with the Claim beside it; ready = a dot shape; done = a check shape in a different corner; refused = shake + sound + words | Pass |
| Every animation has a reduced-motion version (feedback map) | Pass |
| No chat needed: the whole loop is entry dot → tap → one gold button → stamp | Pass |
| Little reading: one status line and one caption, each ≤ 4 words per sentence; the strip and numbers carry the meaning | Pass |
| Thumb zones: the panel is a centred modal; on landscape Claim sits at x 245-505, y 189-245, clear of the thumbstick (bottom-left) and jump (bottom-right) zones; cards use the top lane | Pass |
| Gamepad: opening selects Claim when ready, else Close; B closes | Pass (build note) |
| Phone landscape density: 196 of 214 px body | Pass on paper; **must be measured** |

**Ethics check** (`player-motivation`).

| Line | Result |
|---|---|
| No loss-framed pressure: no timer, no streak, no reset, no missed-day grid, no "yesterday"; stamps never go away; the dot is static and bounces once a day at most; "tomorrow" is a day, not a clock | Pass |
| No grinding: one claim a day, one finished game is enough, losses count; "Stamped today." is a clear done moment with no "keep playing" | Pass |
| Purchases separate from play: no shop, pack, wheel, Robux, "double" or catch-up offer anywhere near Claim, on the cards or on the entry | Pass |
| No pay-to-win: fixed earned tickets; nothing paid speeds a stamp | Pass |
| Paid random items: no randomness at all; every stamp's reward is printed on the tile before it's claimed; earned Gameplay tickets on the existing policy path | Pass (n/a) |
| Social pressure positive: personal and private, nothing announced, no comparisons | Pass |
| Works for a 9-year-old with no Robux and no chat: one game (any game, win or lose), one gold button, icons and numbers | Pass |
| Nothing reads as gambling: no mystery box, no reveal, no roll; the gift icon is a label, the amount is always shown | Pass |

**Quality score.**

| Line | Score | Note |
|---|---|---|
| 1. Clarity | 5 | One strip, one gold button, one line of status; the gold ring links the tile to the button |
| 2. Feedback | 5 | Every tap answers in ≤ 0.1 s with sight and sound; loading, refused, saving, error and done all exist; nothing pays silently |
| 3. Reward moments | 5 | Lift → slam → `+5` → next goal; stamp 7 is a real but proportionate peak; the claimed card echoes the number and the next goal |
| 4. Visual appeal | 4 | Arcade-at-night panel, chunky kit, a physical stamp mark; gold only on Claim, the next ring and `+15`. Glyph icons until the `gift`/`stamp` PNGs are uploaded |
| 5. Motivation without manipulation | 5 | Goal gradient ("4 more to 🎁 +15"), a visible big box, no loss framing, a clear done moment |
| 6. Mobile and access | 4 | Landscape fits with 18 px slack and portrait needs the proposed `PanelMax` height; both are acceptance criteria to measure |
| 7. Polish and cost | 4 | Panel ≤ 90 instances, ready card ≤ 15, claimed card ≤ 25, stamp-7 confetti 16 bits destroyed after 1 s; no idle motion. The draft rebuilds the body on every render; fine at this size, but the slam must run after the rebuild (draft note 10) |

**Changes to the spec, and problems in the draft code** (said plainly; the main session decides).
- *Spec, changed:*
  1. **First-time line.** The spec's `Stamps never go away. Skip a day, keep your place.` names skipping a day, which the spec's own summary rules out ("nothing on screen mentions missed days"), and it puts the idea of missing into a child's head. Proposed: `Stamps never go away.` / `Come back any day.` If Daniel prefers the explicit reassurance, keep the spec's line; it is not loss-framed, only off-rule.
  2. **Not-ready copy** is 7 words; shortened to `Finish 1 game` / `to open today's gift.` ("Finish", not "Play": a forfeit doesn't count).
  3. **`PanelMax` 560x360 → 640x380.** At 360 the portrait two-row strip plus a two-line caption doesn't fit (needs ≈ 356 plus margin); at 560 wide the tablet stamps are 64 px and look sparse. Landscape is unaffected (its height comes from the 88% rule).
  4. **The claimed card plays after the panel closes**, not while it's open: the toast lane (y 70) draws over the open panel on every device (Toasts DisplayOrder 20 > Quests 5). In the panel, the stamp slam is the payoff.
  5. **FirstHint.** The spec's "add the gift card's name" is not needed: gift cards are built by `card()`, named `QuestToast`, which FirstHint already waits for. The real gap: between two queued cards there is ≈ 0.05 s with no `QuestToast`, and FirstHint polls every 0.25 s, so the arena hint can flash between "Goals unlocked!" and "Gift ready!". Proposed: export `Quests.pending()` (queue not empty or playing) and have FirstHint's `wanted()` also wait on it.
  6. **The entry's default position** `(244, 12)` is exactly the Mog button's spot (`Main.client.luau:189`, 244-340). Until the HUD session moves things, the default needs a free spot (e.g. 348, 12; but the planned tournament chip starts at 360). Flagged for the HUD session; this brief doesn't change the HUD.
  7. **Stamp-7 sound:** reuse `LevelUp` after `Collect`; no new sound asset.
- *Draft `Gift.luau` / `GiftService.luau` vs this brief and the spec:*
  1. `showReady` is enqueued **soft**, so it can be dropped after 20 s; the spec says gift cards are never dropped.
  2. The ready card has no `+5` and **doesn't open the panel** when tapped (it uses `closeOnTap`).
  3. The entry shows as soon as any view arrives, so brand-new players see it; it must stay hidden until the first counted match (needs `view.seen`).
  4. No stamped-today check on the entry; the bounce fires on the server event (while the HUD is still hidden after a match) at 1.3×; it should fire when the card plays, at 1.15×.
  5. `✓ Claimed` (a disabled-looking quiet button) / `Come back tomorrow` and `Play 1 game to unlock` (a disabled button) differ from the spec copy; use status lines, not dead buttons.
  6. `LevelUp` plays on every claim; keep it for stamp 7.
  7. Stamp tiles use literal `🎟`/`🎁`/`✓`; use `UI.icon("ticket"|"gift")` and the new `check`/`stamp` entries.
  8. `GiftService.onMog` makes the gift ready; Decision 2 says mogs don't count. The analytics event is `GiftClaimed` with `gift()` (no kind), not `DailyGift` / `gift("Daily")`. `Config.DailyGift` still has `Reward`/`LastReward` and no `Entry.AnchorPoint`, and `placeEntry` ignores the anchor.
  9. No `saving` path: the view has no `canSave`, so the panel can't show Saving paused before the tap.
  10. `stampedStep` pops the icon only; the slam needs the mark, tile squash and the `+5` rise, and must start after `renderPanel()` rebuilds the strip (otherwise the AbsoluteSize re-render kills it).

**New tokens/components** (the main session adds them; nothing inline).
- **`Icons.luau`:** `check = { glyph = "✓" }` (already used literally across Quests; now named) and `stamp = { glyph = "✓", id = nil }` (Lucide "stamp", MIT, white PNG, when uploaded). `gift`, `ticket`, `play`, `spinner`, `star` exist.
- **`Config.DailyGift`:** `Rewards = {5,5,5,5,5,5,15}` (per the spec) · `PanelMax = Vector2.new(640, 380)` · `NarrowBelow = 480` · `Entry.AnchorPoint = Vector2.new(0, 0)` · `Tile = { landscape = Vector2.new(76, 84), landscapeBig = Vector2.new(106, 100), portrait = Vector2.new(80, 80), tablet = Vector2.new(76, 96), tabletBig = Vector2.new(106, 116) }` · `Motion = { LiftScale = 1.6, LiftSeconds = 0.12, SlamSeconds = 0.18, RiseSeconds = 0.4, RisePixels = 16, BounceScale = 1.15, BounceSeconds = 0.3, ConfettiBits = 16, ConfettiSeconds = 1 }`.
- **`GiftState.view` (server):** add `seen` (step > 0, playedDay > 0 or `quests.unlocked`) and `canSave` (`DataService.canSave`). `GiftRules.view` stays pure; `GiftService` adds both.
- **`Quests.luau`:** export `Quests.pending()` for FirstHint; let `card()` accept an `onTap` so the ready card opens the panel (or Gift builds its own hit button inside the card).
- **`Sfx.luau`:** nothing new (`BrickPop`, `Collect`, `LevelUp`, `Point`, `Denied`).

**Acceptance criteria** (measured with `scripts/studio/measure-ui.luau` at 750x381, 401x778 and 1375x1032).
- [ ] Entry, Claim, Close, Try again and Show me measure ≥ 44 px on the shortest side with ≥ 8 px between targets on all three devices.
- [ ] No gift text renders below 16 px; Claim text ≥ 26 px on phones and 30 on the tablet; stamp-7 number ≥ 26.
- [ ] Phone landscape: the whole panel (strip, footer, caption) is visible with no scrolling or clipping at 323 px usable height; all 7 stamps are in one row.
- [ ] Stamp 7 measures ≥ 1.3× the width of stamp 1 on every device.
- [ ] Phone portrait: two rows (4 + 3, stamp 7 two columns wide), the panel ≤ 380 tall, captions ≤ 2 lines, and no footer content wider than 345.
- [ ] Tablet: the panel caps at 640 wide and is ≤ 24 px taller than its content.
- [ ] The entry is hidden for a fresh profile until the first counted match finishes; it shows the dot only when ready and saving works, the check after a claim, and bounces once (never loops).
- [ ] Tapping Claim shows the loading state in the next frame (≤ 0.1 s); the stamp lands within 0.1 s of `GiftState` arriving; double-tapping pays once.
- [ ] On a fresh profile's first match, `Goals unlocked!` plays before `Gift ready!`, neither overlaps the results panel, and the FirstHint line doesn't appear between them.
- [ ] Tapping the "Gift ready!" card opens the panel; the card is never dropped from the queue, even after a long game.
- [ ] The claimed card's `+N` equals the ticket counter's change; it never appears over the open panel.
- [ ] Every state in the States table can be reached with `("gift", ...)` dev commands (`ready`, `claim`, `day`, `step 6`, `step 7`, `reset`) and a temporary profile, and matches the mockup.
- [ ] Text search of `Gift.luau` finds none of the "Never used" strings; no timer appears on any gift surface; nothing in the gift UI references the shop, wheels or products.
- [ ] With `ReducedMotionEnabled`, no lift, slam, rise, bounce, count-up or confetti runs, and final states show at once.
- [ ] With the panel closed and no card up, the gift UI has no running tween and no per-frame connection; no instance growth after 10 open/close cycles and 3 simulated days.

**Mockup** — docs/ui/daily-gift.html
