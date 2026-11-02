## Code review: HUD3a-v2 doors (review, pass 1)
Lane: UI · Risk: normal (client only) · Trends brief: current (next review 2026-12-31). No trend changed what I checked.

**Verdict** — fix first (1 Major, several Minors). Nothing touches the server, saves, purchases or remotes, so none of the Risk-high checks apply.

**Checks** — `scripts/check.sh`: all passed (13511 checks, 0 failed, 47 spec files, includes doorlayout.spec).

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | `src/shared/DoorLayout.luau:28-62`, `tests/specs/doorlayout.spec.luau:39,98-117` | The row has no left bound. In "compact" mode all 7 doors go in one row, right to left. Together they are 452 px wide, so the row needs about 704 px of safe-area width to clear the readout and "+" (which end at x 232). | Phone landscape 667 wide (SE-class) with Gift and Goals unlocked: Help starts at x 203 and overlaps the shop "+" (188-232, y 12-60) and the door's art (y 8-72). At 640 wide Help starts at 176 and covers the readout too (12-180). Portrait 360 wide: Style starts at 216 and overlaps the "+". The spec only asserts "clears the readout" at 750 and "inside the screen" at 640x300 and 360x640, so it passes. The eventual 7 doors are the normal state after the first game. | In `slots`, wrap to row 2 when `x - w < Config.Doors.LeftClear` (about 240), as narrow mode does. Add specs at 667x375, 640x300 and 360x640 that no door overlaps the readout (12-180) or "+" (188-232) rectangles. |
| Minor | `src/client/Door.luau:334-360,387-391` | The press-and-hold is not limited to touch. A mouse press held for 0.45 s also sets `held`, shows the pill, and the release is swallowed by `Activated`. | A desktop player who hesitates on a click (a slow click, or a click-drag) gets the name pill and nothing opens. The spec says a held *touch* cancels the tap. | Record `input.UserInputType == Touch` in `InputBegan` and only arm the hold for touch. |
| Minor | `src/client/Door.luau:334-360` | `pressed` is cleared only by `InputEnded`. If the HUD is hidden mid-press (`Doors.setVisible(false)`, a menu opening on a phone), `InputEnded` may never arrive. `pressed` stays true, so the next `InputBegan` returns at once, the art stays squashed (Scale 0.88, dropped 2 px) when the doors drop back in, and no hold label can show. | Tap, then the HUD hides, then it returns with a squashed Spin! door that ignores holds until a full press-release resets it. Needs Studio to confirm the event order. | In `Doors.setVisible`, or on `hit:GetPropertyChangedSignal("Visible")`, reset `pressed`/`held` and un-squash. |
| Minor | `src/client/FirstHint.luau:107-110` | The line's Y is read once, from `Doors.below()` when it is built (`FirstHint.start`). It does not follow a resize or rotation. | The line is built on a phone in landscape (94), then the player rotates to portrait (166 needed). The line sits across row 2 of the doors. The same applies if `hud.AbsoluteSize` is still 0 at build time (it falls back to compact and 94). Toasts and quest cards are built per use, so they are fine. | Re-apply the Y when the Hud's `AbsoluteSize` changes, or read `Doors.below()` each time the line is shown. |
| Minor | `src/client/Doors.lua:111-121` | `Doors.attention` has one shared 120 s cooldown for Gift and Goals together. | Gift is ready at join and hops. Goals unlocks 60 s later and its unlock pop is skipped (the "!" badge still shows). The old build always popped on unlock. | Per-door cooldown, or let the unlock call pass `force`. |
| Minor | `src/client/Doors.lua:36-40` vs `:92-106` | `layout()` writes `frame.Position` and the drop-in tween also writes it. A `setPresent` or resize during the 0.18 s + stagger window leaves a door at its old position, because the tween's end value `home` is stale. | Gift appears (`setPresent`) in the same moment as the HUD returns after a game. A door lands where the layout was before the change. | Skip the tween's `Position` if `layout` ran after it started, or tween an inner holder instead of the hit box. |
| Minor | `src/client/Door.luau:306-316`, `:94-113`, `:121-147`, `:229-250` | Many values are inline instead of `Config`: hop 6 px, 0.15 s and 3 repeats, pill height 26 and padding, badge text 14/16, tick placement 0.41/0.42/0.145, 0.55 disabled alpha. The UI brief lists `Hops`, `HopPixels` and `HopSeconds` as Config keys. | Convention (tunables in `Config`). | Move the hop and press timings to `Config.Doors`. |
| Minor | `src/client/Door.luau:212`, `src/client/Icons.luau:38` | The lock badge uses a literal "🔒" in the text. The new `Icons.lock` key is never used. `setBadge("lock")` is never called. | Dead key and an emoji outside `Icons`. | Use `Icons.lock` or drop the key until it is needed. |
| Minor | Dead code left behind: `Config.luau:159-160` (`MogSize`, `MogLeft`), `Config.luau:1037-1041` (`DailyGift.Entry`), `src/shared/HudLayout.luau:30` (`dock`) with `tests/specs/hudlayout.spec.luau`, `Gift.luau:12-14` (header still describes `Gift.placeEntry`), `UI.setArcadeSize`/`UI.setArcadeIcon` (`UIArcade.luau`, `UI.luau`, no callers) | The brief says `DailyGift.Entry`, `MogSize` and `MogLeft` are removed. Nothing in `src` reads them. `HudLayout.mode` is still used by `DoorLayout`, but `dock` is not. | Misleads the next reader. The Config comment on `MogLeft` still describes the old row. | Remove them and their spec cases, and fix the Gift header. Docs that name `placeEntry` (`docs/cards/daily-gift.md`, `docs/ui/daily-gift.md`) are history. Leave them. |
| Minor | `src/client/Doors.lua:83-93` | `Doors.setVisible(true)` after a `false` and before `Doors.start` would index nil `hud` in `size()`. `Doors.below()` itself is safe (returns 70 when `hud` is nil). | Not reachable today: Main starts Doors at line 109, before any `setHudVisible`. | Guard with `if not hud then return end` after setting `groupVisible`. |

### Things I checked that are fine
- **Removed names:** no remaining reference in `src`, `scripts` or `tests` to `ticketLabel`, `plus`, `menuColumn`, `mogButton`, `spinButton`, `CanSpin`, `goalsPips`, `newDot`, `readyDot`, `doneBadge`, `Gift.placeEntry` or `SpinPulse*`. The only hits are the unrelated local `spinButton` in `Menus.luau:467-487` (the wheel panel's own button) and historic docs.
- **Instance names:** the Gift (`GiftButton`), Goals, Spin, Style, Emotes, Mog and Help doors keep the old instance names. `scripts/` has no reference to them. `Pointer` has no HUD targets (only world parts). `FirstHint` only waits on `Quests.pending()`, never on a button's `Visible`.
- **Gift/Quests behaviour that depended on old buttons:**
  - Gift `view.seen` is now `Doors.setPresent("gift", ...)`.
  - Ready, claimed and unlock now go through `setBadge` and `hop`.
  - The panel closes on HUD hide (`Gift.setHudVisible`).
  - Goals appears via `setPresent` on unlock.
  - The unlock pop is `setBadge("bang")` plus `hop` (subject to the cooldown above).
- **Spin! ring:** uses `p.tickets - (p.paidTickets or 0)`, which is the same rule as `State.spinnable` (`State.luau:23`). Full state turns Good with a tick badge, runs one lap only when it newly fills and `announce` is true (not on the first state), and `chase` is a no-op under reduced motion. The ring pulse and `GuiService` use are gone.
- **Reduced motion:** squash, hover scale and tilt, hop, badge pop, drop-in and the disabled shake all check `UI.reducedMotion()`. The only thing that still plays is the hover sound.
- **Leaks:** the doors are permanent HUD children. Every connection is on an instance that lives for the session. `Hud.AbsoluteSize` is connected once. The pill is created once and reused. The delayed callbacks (hold, hover pill, label hide) check a token and never touch a destroyed instance. `hop` checks `IsDescendantOf(game)`. No `task.delay` outlives a screen.
- **Place the doors:** every position comes from `DoorLayout.slots`. `Door.layout` only applies it. Names match spec for the 5 persistent words (`Config.Doors.Words`), and there is no Help word.
- **No cycles in requires:** Door -> Sfx/UI; Doors -> Door/DoorLayout; Quests and Gift -> Doors.

### Acceptance criteria (from the brief, by reading)

| Criterion | Status | Where |
| --- | --- | --- |
| Door positions come from DoorLayout (PL 750, PP 401, tablet) | met | `DoorLayout.slots`, spec `doorlayout.spec.luau:19-83`; you also checked in Studio |
| Narrow phones (under ~704 px landscape, 360 px portrait) do not collide with the readout or "+" | not met | Major above |
| 5 persistent words: Spin!, Style, Emotes, Mog, Goals; Gift and Help icon-only | met | `Config.lua` `Doors.Words`, `Door.luau:78-91` |
| Order from the corner: Spin!, Style, Emotes, Gift, Goals, Mog, Help | met | `Config.Doors.Order` |
| Spin! ring counts earned tickets only, Good + tick at full, one lap, never pulses | met (logic inline in Main, no spec) | `Main.client.luau:127-142` |
| Press squashes the art; hold shows the name and cancels the tap (touch) | met for touch; also fires for mouse | `Door.luau:334-391` (Minor) |
| Hover shows the name after 0.3 s | met | `Door.luau:363-386` |
| Ticket readout is a plain stub; separate "+" shop sticker, only when shop is offered | met | `Main.client.luau:66-96,126-148` |
| Goals ticks and "!" badge; Gift "!" and tick badges | met (ticks need the sticker PNG; a count badge stands in) | `Door.luau:232-280`, `Quests.luau:122-130`, `Gift.luau:53-67` |
| Doors hide with the HUD and drop back in staggered; not with reduced motion | met | `Doors.luau:83-108` |
| Toasts, FirstHint and Tournament banner start under the doors | met (FirstHint is static, Minor) | `Main.client.luau:176`, `Quests.luau:198`, `FirstHint.luau:110`, `Tournament.luau:31-33` |
| Hop at most once per 120 s | met, but shared by Gift and Goals | `Doors.luau:111-121` |
| Needs Studio: sticker art on the PNGs, ring look, drop-in feel, pressed-then-hidden state | needs Studio | |

**Gaps, not defects (as you said):** first-session Help word, gamepad selection, the Tix arrow, Style/Emotes count badges, the "+" hold label (the `Labels.plus` text is in Config only), and the door loading and error states. The door sticker PNGs are still glyph placeholders (`Icons.luau` `id = nil`).

**Missing or untestable criteria** — The brief's "Spin! ring counts earned only" has no Lune spec: the math is inline in `Main.client.luau:127-142`. The pack does not say what happens to the row on screens narrower than about 704 px (the Major). "Doors hide while a press is in flight" is not covered.

**Risk checks** — not applicable (Risk normal, client only; no remote, save, purchase or ticket-write path changed).

**Missing tests**
- DoorLayout: a no-overlap-with-readout/"+" assertion at 667x375, 640x300 and 360x640 (will fail until the Major is fixed).
- A pure helper (e.g. in `ArcadeKit`) for the earned-ticket Spin! ring lit count, with a spec for tickets, paid tickets and cost.
- `ArcadeKit.ringPositions` with `startDegrees` (the existing spec at `arcadekit.spec.luau:14` only covers the default).
