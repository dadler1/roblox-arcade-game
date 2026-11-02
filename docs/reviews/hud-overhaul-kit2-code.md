## Code review: hud-overhaul KIT2, the arcade kit (review)
Lane: UI · Risk: normal · Trends brief: current (last run 2026-11-01, review again by 2026-12-31). No trend changed what I checked.

**Verdict:** fix first. One Major (a quick double tap leaves an arcade button shrunk). No Blockers. Everything else is Minor.

**Checks:** `scripts/check.sh` passes. 13060 checks, 0 failed, 45 spec files; `arcadekit.spec` is among them.

Note: the card pack `docs/cards/hud-overhaul.md` has no KIT2 acceptance section. The criteria are in `docs/ui/hud-overhaul.md` ("KIT2 (new: the arcade kit, before any restyle)"), and I used those.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | src/client/UIArcade.luau:278-303 | `restPosition` and `restSize` are read from the button's current values on every press-down. `pop(false)` sets `restPosition = nil`, so the next down reads a button that is still tweening back. | A player taps Close or Spin! twice within about 0.12 s (PopUpSeconds). The second down stores a nearly shrunk size and position as "rest". The second release then tweens to that, so the button stays about 6% small and offset until the panel is rebuilt. Each tap-tap repeats it. Any button with a UDim2 `Position` (for example Close at `1, -48`) ends up visibly off its place. | Capture rest size and position once, when the button is built. Alternatively tween a `UIScale` child, which also removes the anchor-shift maths. |
| Minor | src/client/UIArcade.luau:179-211 | A second `chase()` while one is running calls `stopChase()`. `Cancel()` fires the old tween's `Completed` later. That handler skips the `running == tween` branch, but still calls `paintAll()`. | `parts.bulbs.chase` runs on panel open, and a reward chase can land within 0.6 s. The old handler repaints all bulbs and wipes the new chase's bright bulb until the index changes. This is a visual glitch for one frame at most, with no leak. | In the `Completed` handler, return early when `running ~= tween`. |
| Minor | src/client/UIArcade.luau:279-282 | `pop` returns early when `not button.Active` or reduced motion is on, including on release. | If a button is disabled with `setArcadeEnabled` (or reduced motion is toggled) while it is held, the release is ignored and the button stays shrunk. | Always restore on release, and skip only the tween when reduced motion is on. |
| Minor | src/client/UIArcade.luau:414-419 | `set()` uses a fixed `TextSize` with no `TextScaled` or truncate. The 7+ character text shrinks to `0.8 * font`. | `hud` stub with tear-off: the number area is 82 px wide (`perfX 128 - numberX 42 - 4`). "999,999" at 22 px is about 85 px, so it overflows into the perforation. Tickets can pass 100k, so this is reachable. | Use `TextScaled` with a `UITextSizeConstraint` (min `MinText`), or add a third step for 9+ characters. Check "1,234,567" in the gallery. |
| Minor | src/client/UIArcade.luau:612-617 and src/client/UIKitGallery.luau:87 | The `TicketFly` ScreenGui has DisplayOrder 60 and the gallery has 90. | The gallery's "Fly 12" stubs fly underneath the gallery, so that dev demo shows nothing. In production it depends on the results card's DisplayOrder, which I did not check. | Make the fly gui's DisplayOrder a Config value above every menu and results gui, or raise it for the demo. |
| Minor | src/client/UIArcade.luau:22-24 and throughout | Inline tunables: stub width 112 and its offsets, pop 1.12 and 0.18 s, fly stub 24x14 and 18x10, rays count 8, 1.2 s and 6 px, bulb strokes 3/2/1, `PlateHeight` offsets, `rightEdge` values. | Convention break ("tunables in Config"); retuning needs a code edit. | Move the ones HUD3a/HUD3b will tune (fly stub size, rays duration, pop) into `Config.UIKit`. |
| Minor | src/client/UIArcade.luau:108-132 and docs/ui/hud-overhaul.md | The bulb frame is named `SpinBulbs`/`MarqueeBulbs` and the bulbs `SpinBulb`/`MarqueeBulb`. HUD3a requires "10 `SpinBulb` children" of the cap. | The bulbs are grandchildren of the cap, because they sit under the `SpinBulbs` frame. A check written as `cap:GetChildren()` would find zero. | Say in the HUD3a check that they are descendants. |
| Minor | src/client/UIArcade.luau:438 and 441-538 (instance count) | A titled cabinet panel costs 51 instances, or 67 with the ticket stub. The raised budget of 60 covers the first and not the second. | The panel with a stub is over the 60 you wrote. 12 marquee bulbs (2 instances each, 25 with the frame) are the main cost. Not a mobile problem for one open panel. | Either state "60 without a stub, 70 with" in the card, or build the marquee from fewer bulbs. |

### Items you asked about

- **Cabinet panel budget 40 to 60.** I don't object, but it isn't needed for the criterion as written. The "empty cabinetPanel" (no title) is 12 instances, which meets 40. The 60 is only needed for the titled panel. It is also a change to a criterion Daniel approved, so he should confirm it, not just the card note. See the last row above for the stub case.
- **Reduced motion.**
  - `bulbs.chase` returns first (UIArcade.luau:182).
  - `flyTickets` returns 0 and creates nothing (:635).
  - `rays` creates no tween and removes itself after 1 s (:705).
  - `ticketStub.pop` returns early (:422).
  - `arcadeButton` `pop` returns early (:280).
  - neonTrim, mascot and wheelArt never tween.
  - Met, except for the release case in the Minor above.
- **Leaks.**
  - `flyTickets`: each stub is destroyed in `Completed` (:663). The delayed callbacks check `target:IsDescendantOf(game)` (:644). `from` is read once up front. The `TicketFly` gui is created once and recreated if its parent is lost (:609). No leak.
  - `chase`: the `NumberValue` and its `Changed` connection are destroyed in `Completed` (:206) or `stopChase`. `frame.Destroying` calls `stopChase` (:212). The tween ends at `ChaseSeconds`, so none is left running. No leak beyond the repaint above. A `task.defer(chase)` on a panel destroyed first still cleans up on its own.
  - Your coordinate check (inset added, marker on the centre of the target) matches `centreOf` (:624-628).
- **`Menus.playSpin` still behaves as before.**
  - Hub label: the same 0.8x0.5 label at 0.1/0.25, `MinTextSize` 16, now from `kit.MinText` (also 16). `fitHub` hides it under 260 px as before.
  - Rotation: it still tweens `wheel.spinner` to `WheelArt.landing`. The spinner is the same 0.9 centred frame.
  - Sizing: `UDim2.fromScale(0.62, 0.62)` gets the aspect-1 constraint, then AnchorPoint and Position are set to the old values (Menus.luau:122-126).
  - The wedge drawing changed from 24 holder-plus-bar pairs to 24 diameter bars. With 8 segments, half is 4 (even), so odd wedges 1 and 3 each draw one bar covering their opposite wedge too. The coverage is the same. For an odd `half` it falls back to half-length bars. I checked this by reading it, not in the engine; the visual is yours to compare.
- **Colours.** No `Color3.fromRGB` in the three new kit files; the spec enforces it too (arcadekit.spec:54-57). The one in `UI.luau` is the `AccentDeep` token, which is allowed.
- **Conventions.** Headers are `--!nonstrict` and files use tabs. Inline numbers are the Minor above.
- **Security and data.** The change is client-only. The `uikit` DevCommand only sets a player attribute on the caller, and the gallery's `start()` returns outside Studio. Nothing here touches remotes, tickets or saves.

### Acceptance criteria (KIT2, from docs/ui/hud-overhaul.md)

| Criterion | Status | Where |
|---|---|---|
| `DevCommands("uikit")` opens a gallery of every component in every state and size | met in code; screenshots on three devices needs Studio (ui-reviewer) | DevCommands.luau:176-184, UIKitGallery.luau:85-290 |
| `arcadeButton` at least 44 on every side | met | UIArcade.luau:232 (`math.max(size, MinTap)`) |
| `arcadeButton` pressed scale in the next frame | needs Studio (the Major above affects it) | UIArcade.luau:279-313, tween 0.08 s |
| `arcadeButton` at most 8 instances | met (button, corner, stroke, gradient, Rim + corner + stroke, icon = 8); 10 with a caption | UIArcade.luau:234-262; your measure: 8 |
| `ticketStub` at most 14 | met (13, or 14 with the tear-off) | UIArcade.luau:341-430; your measure: 14 |
| `mascot` at most 12 | met | UIArcade.luau:552-603; your measure: 12 |
| Empty `cabinetPanel` at most 40 | met (12 without a title); a titled one is 51, so see the budget note | UIArcade.luau:441-538 |
| `wheelArt` at most 40 under 200 px | met by your measure (25/29/36 at 88/116/160) | UIArcade.luau:731-857 |
| `bulbs.chase()` ends within `ChaseSeconds` + 0.05 s and leaves no running tween | met by reading (`Completed` at 0.6 s clears `running`); the timing needs Studio | UIArcade.luau:181-211 |
| With reduced motion no tween is created by any kit part | met by reading; one release case is a Minor | see above |
| `arcadekit.spec`: ringPositions, litBulbs, flyCount, wordCount | met | arcadekit.spec:11-51 |
| No `Color3.fromRGB` outside the token tables | met | grep, and spec:54-57 |

### Missing or untestable criteria

- The 200 px wheel limit is not tested at 200 px or above. The spec only has sizes up to 160 on the measured side, and the gallery shows 220 with no limit. State the cap for a full-size wheel (it is about 56 instances with the large bars).
- Instance budgets live only as measurements you took in Studio. A Lune test can't build GUI, so nothing stops a later edit pushing `arcadeButton` over 8. A gallery assert (`count(part) <= budget`, printed red) would make it a standing check.
- "Pressed scale in the next frame" and "chase ends within 0.05 s" can only be verified in Studio. Add rapid double-tap to the manual list.
- No criterion covers a held press when the button is disabled, or rapid taps. The Major came from there.
- No criterion covers large ticket numbers on the stub (7+ digits).

### Missing tests

- The diameter-bar selection in `wheelArt` (which wedges draw a bar, for even and odd `half`) is pure arithmetic. Move it into `WheelArt` and add a Lune spec: every wedge covered exactly once, for 8 and 6 segments and an odd count.
- `litBulbs` has the pack's six cases plus negative values; it's covered.
