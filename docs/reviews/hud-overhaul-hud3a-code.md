## Code review: HUD3a, HUD row and dock skin (review)
Lane: UI · Risk: normal (client only) · Trends brief: current (review again by 2026-12-31). No trend changed what I checked.

**Verdict** — ready for Studio checks. No Blocker, no Major. 4 Minors and a list of Studio checks. One acceptance line (Mog at 244) cannot be met as written and needs Daniel to amend it.

**Checks** — `scripts/check.sh`: all passed (13149 checks, 0 failed, 46 spec files). The working tree also holds unrelated changes (CosmeticService, PetMotion, PetAnimator, Config.PetMotion); I did not review those. Stage HUD3a by path.

### Findings
| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | `docs/ui/hud-overhaul.md:333` vs `src/shared/Config.luau:157` (`MogLeft = 300`), `Config.luau:937` (Gift `Entry` at 244) | The criterion says Mog is at (244,12), but the daily gift entry already sits there. | A reviewer measuring Mog at 244 fails a correct build. | Amend the criterion to 300 (or move the gift) and record Daniel's OK in the pack. |
| Minor | `src/client/Main.client.luau:244` | The ring uses `State.spinnable()`. Where `ShopRestricted == false` that is all tickets, so bought tickets light bulbs. D5 says "earned tickets only". Criterion line 335 only tests the restricted case. | In an unrestricted place a player with 50 bought tickets sees a full, Good ring. | Decide: either accept it (the ring means "you can spin") or say so in the D5 text. Needs Daniel. |
| Minor | `src/client/Main.client.luau:122-160` (wide plate) | The caption box (x 54 to cell.X-8, so 86 px) overlaps the `SpinCount` box (48 px, right at -12) on the 148 px plate. "Customize" at 16-18 px is about 76-85 px wide. | "Customize" could clip, and "Spin!" can touch "50/50" at the plate edge. | Measure on T. If tight, set the count only when there is room, or shrink the caption's left offset. |
| Minor | `src/client/UIArcade.luau:278-312` with `Main.client.luau` `layoutDock` | `pop` caches `restSize`/`restPosition` on press. `layoutDock` can resize or reparent the button while it is pressed (screen rotates mid-press). | On release the button springs back to the stale size and position until the next layout. | Rare. Optionally have `setArcadeSize` clear the cache, or ignore. |

Also noted, not findings:
- The stub number shrinks to 19 px at 7 or more characters (`UIArcade.luau:446`, from KIT2). The "OnAccent number ≥ 26 px" criterion holds below 1,000,000.
- Hover grow on desktop is gone with `bouncy`. Press feedback remains. Intended.

### Checks you asked for
- **Run order:** `layoutDock()` at top level (`Main.client.luau:~212`) builds `spinRing` via `rebuildSpinRing` before `State.changed` connects (~line 262), so `refreshSpin` never sees a nil ring. `spinCount` is declared before the loop (line 113) and assigned in the Spin iteration. OK.
- **Ring rebuild:** it returns early when the radius is unchanged (`AbsoluteSize` fires often). Otherwise it destroys the old frame, and the bulbs' `Destroying` handler cancels the chase tween and the NumberValue (`UIArcade.luau:212`). No leak. The new ring is repainted from `spinLit`.
- **Chase rule:** it runs only when `lit == 10 and not wasFull and announce`. `announce` is `lastTickets ~= nil`, so the first profile sync never chases. The `ShopRestricted` handler calls `refreshSpin(false)`, so it never chases. Later changes while already full don't chase again. OK.
- **Reduced motion:** `bulbs.chase` returns early (`UIArcade.luau:182`), and `stub.pop` and the arcade `pop` check `UI.reducedMotion()`. The old `GuiService` use is gone. The Goals unlock pop is gated in `Quests.luau:1150`.
- **Nothing tweens at rest:** no Heartbeat. All tweens are event-driven (pop, chase, arcade press, unlock pop). Studio to confirm.
- **Bulb geometry** (radius, bulb, icon, cap):
  - compact: 17, 5, 20 in a 46 cap. Edge is 19.5 < 23; gap to icon is 4.5.
  - narrow: 21, 6, 26 in a 56 cap. Edge is 24 < 28; gap is 5.
  - wide: 16, 5, 18 in a 44 cap. Edge is 18.5 < 22; gap is 4.5.
  All meet "≥ 4 px from the icon". The rim inset is 3 px, so the compact and wide rim stroke is close to the bulbs: Studio.
- **Positions:** TicketButton is the 168x48 stub at (12,12) with `Name = "TicketButton"`. Goals is 48 at (188,12). Mog is 48 (`Config.Hud.MogSize`) at 300. Dock positions still come from `HudLayout.dock` (unchanged). Captions are on the wide plate only.
- **Ticket stub / shop:** `setTearOff(shopOffered())` runs on every `State.changed` and on the `ShopRestricted` change. `shopOffered` is not cached anywhere else. OK. `boostBadge` is parented to the stub with `ZIndex 3`. Studio checks it isn't clipped.
- **Removed names:** grep over `src`, `scripts` and `tests` for `ticketLabel`, `ticketScale`, `spinStroke`, `CanSpin`, `SpinPulse`, `bouncy`, `plus` finds no remaining use. The type check and lint pass.
- **Goals touchers:** `Quests.luau:1152` `FindFirstChildOfClass("UIScale")` still finds a scale, because the new code adds one (line 1214). `TextYAlignment` is gone from Goals. `goalsPips` is now the bulbs API, and it only uses `.set` (lines 129, 1233). `makePips` stays for the panels and Gift. Gift and FirstHint do not touch the Goals or Mog buttons (the only hit is FirstHint's `MogPrompt`, a world prompt).
- **Plate vs cap input:** the cap is a child `TextButton`, so a tap on it fires only the cap's `Activated`, and a tap elsewhere on the plate fires the plate's. One menu open per tap.
- **Conventions:** `--!nonstrict` is intact; tabs; colours come from `UI.Colors` and `UI.PlaceColors`; the new numbers are in `Config.Hud`. The ring radius table `DOCK_ART` is a local in `Main.client` (small layout constants; could move to `Config.Hud`, a nit). `UIArcade.setArcadeSize` and `setArcadeIcon` are exported in `UI.luau`. No new pure logic, so no new spec (`ArcadeKit.litBulbs` is already covered).

### Acceptance criteria (HUD3a)
| Criterion | Status | Where |
| --- | --- | --- |
| Text census PL 0, PP 0 (1 until ICON1), T ≤ 4 | needs Studio | Code: no words on phone. T has 4 letter-bearing words (`Spin!`, `Customize`, `Emotes`, `Help`). `N/50`, the ticket number and `2×` have no letters. |
| TicketButton 168x48 at (12,12) from `ticketStub`, number ≥ 26 px | met (code); size needs Studio | `Main.client.luau:73-80`; stub font 28 (`Config.UIKit.Stubs.hud`). |
| GoalsButton 48 at (188,12); no word on Goals or Mog | met | `Quests.luau:1207-1215`; Mog `Main.client.luau:219-227`. |
| MogButton 48x48 at (244,12) | **not met as written** | At 300, because the gift entry holds 244 (Minor 1). 48x48 is met. |
| Dock positions and sizes as HUD1; each cell an `arcadeButton` | met (code) | `layoutDock` uses `HudLayout.dock`; cap size is the cell on phones and `MinTap` on the wide plate. Measure in Studio. |
| Spin! Pink ring, 10 `SpinBulb` inside `SpinBulbs`, inside the cap, ≥ 4 px from icon | met (code); needs Studio | `ring = PlaceColors.Wheel` (Pink); `UI.bulbs name="SpinBulb"`; geometry above. |
| Tickets 30 lights 6; +20 lights 10, Good, one 0.6 s chase; restricted with only bought tickets shows 0 | met (code); needs Studio | `ArcadeKit.litBulbs` with `State.spinnable()`; transition-only chase; `Config.UIKit.ChaseSeconds` 0.6. Floor(30*10/50)=6. |
| T captions at ≥ 16 px, none clipped; Spin! shows `N/50` | needs Studio | `MinTextSize = MinText (16)`; count text at `Config.Hud`/`spinCount` (Minor 3). |
| Nothing in the HUD tweens at rest | met (code); needs Studio | Event-driven only; no Heartbeat. |

**Missing or untestable criteria** — nothing covers: the restricted-versus-unrestricted difference in what the ring counts (Minor 2); the "+" tear-off end on the stub when the shop is offered; the Goals unlock pop; the plate caption and count overlap on T (Minor 3); a press while the layout changes. "Inside the cap edge" has no stated measure for the rim stroke.

**Risk checks** — Risk normal. Client only: no remotes, saves, receipts or tickets are touched.

**Missing tests** — none. `litBulbs` and `HudLayout.dock` already have specs. Hud building is UI code and needs Studio.

### Needs Studio (yours)
1. `measure-ui.luau` on PL 750x381, PP 401x778 and T 1375x1032: positions and sizes of TicketButton, GoalsButton, MogButton and the dock; no overlap of Mog (300-348) with the gift (244-292) or with anything at the PL or PP safe-area edge.
2. Spin! ring: bulb distances to the cap edge and the icon on all three layouts; the rim stroke against the bulbs; the Goals star against its three bulbs (corner bulbs sit near the rim).
3. `("tickets", 30)` shows 6, then 20 more shows 10, Good, one 0.6 s chase, and no chase on a fresh join that already holds 50. Restricted profile with only bought tickets shows 0. Flip `ShopRestricted` and check the tear-off "+" and the ring follow.
4. T: captions at ≥ 16 px and unclipped; `N/50` not overlapping `Spin!` or `Customize` (Minor 3); the plate only on T.
5. Resting check: 2 s after the last change, no playing tweens; reduced motion on, so no chase, no pop, no press sink.
6. Goals unlock pop and the `newDot`; the `2×` boost badge not clipped on the stub; the Mog and gift menus open once per tap.
