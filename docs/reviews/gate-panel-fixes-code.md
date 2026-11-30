## Code review: gate-panel-fixes, commit 12dc292, R-0061 (review)

Lane: UI · Risk: normal · Trends brief: current (review again by 2026-12-31)

**Verdict**: fix first. There are 0 Blockers, 5 Majors and 4 Minors.

**Checks**: `scripts/check.sh --summary` passes (231257 checks, 0 failed, 200 spec files). I did not use Studio. I computed the sizes below with a temporary Lune probe of the pure layout modules.

**Trends**: the guidance did not change a check. **Quality lesson applied**: 2026-11-09 (ZIndex layers in a Global gui) found finding 1. The 2026-11-25 eyes-on check needs captures. `ui-reviewer` must do it. I did not run the design review lens or `frontend-design`, because this review has no captures.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major 1 | `src/client/Results.luau:230` | The code raises only the root of the ticket icon to ZIndex 3. The root is transparent. The drawn bars keep ZIndex 1. The tag is opaque at ZIndex 2. The Seat gui uses Global ZIndex (`Main.client.luau:409`, the same `UI.make` default that `Door.luau:415` names). | Each "Earn N" tag shows an empty space and no ticket. | Set the ZIndex of each `GuiObject` descendant, as `Door.luau:412-416` does. Add a source pin to a spec. |
| Major 2 | `src/shared/WheelLayout.luau:72`, `:524`, `:563` | In wide mode, the 200 px art is now above the words. The only fallback is the 8 px card padding. The card with buttons needs 396 px (428 px with a perk). The wheel size does not limit this height. | The screen has width 600 or more and safe height 442 to about 503 (535 with a perk). At 640x442, Done and Wheels end 50 px (82 px with a perk) below the panel, which is off the screen. At 800x500 with a perk, they end 24 px below the panel. The old side-by-side card fitted at 640x442. | Make the art smaller to fit `body.h`, or use the side-by-side card when the block does not fit. Add 640x442 and 800x500 to `wheellayout.spec`. |
| Major 3 | `src/shared/GameLayout.luau:1076` | `fit` limits the card to `safe.h - 16` (307 px). On a scaled phone, the X and the buttons grow, so the content needs more than 307 px. The old card could go to 319 px and kept the lines. | At 667x317 (667x375 phone): "note + best" and "note + Mastery line" do not fit now. They fitted before. The client drops the best line or the pay note. The same occurs at 640x302. At 568x262, one note line gives `spacer = -1` after all fallbacks, so the note touches the buttons. | Permit a larger card when the content needs it (for example, a limit of `safe.h - m` with `y = m`). Add `scale` cases for 640x302 and 667x317 to the spec. The current spec uses scale 1 only. |
| Major 4 (conditional) | `src/client/Quests.luau:1145-1155`, `:1235` | `renderPanel` destroys the children, then changes `MaxSize`. This change resizes `body`, and the `AbsoluteSize` handler calls `renderPanel`. The repo does not set `SignalBehavior`. | If signals are Immediate, the inner call builds the panel, then the outer call builds it again. The body then has two sets of rows and buttons. This occurs when the data arrives in an open "Loading goals" panel, or after a screen resize. Deferred mode is safe. I did not confirm the mode in Studio. | Move the sizing block above the destroy loop. The inner build is then destroyed before the outer build. As an alternative, add a re-entry guard. |
| Major 5 | `src/client/Menus.luau:983`, `:1050` | The Shop computes `stacked`, `rowH` and the size cap one time at open. No code updates them after a rotation or a resize. | Open the Shop upright, then turn the phone. The panel is 291 px high and the content needs 324 px in a 215 px body. The footer and part of the second Buy button leave the screen. The reverse turn leaves a 125 px name box, so the name goes below Buy. The old rows stayed inside the panel on the first turn. | Build the rows again when `gui.AbsoluteSize` changes, or close the Shop on a rotation. Disconnect the connection when the panel is destroyed. |
| Minor 1 | `src/shared/WheelLayout.luau:249`, `:565-575` | In wide mode with width below about 720, the side column is narrower than the 200 px art plus padding. | At 700x600, the art area is 180 px, so the art goes 20 px out of the area. Narrower screens are worse (the old layout also failed there). | Limit the art to the card width. |
| Minor 2 | `src/shared/WindowLayout.luau:231` | Upright rows changed from 72 to 80 px. The Goals window now needs 542 px (before 518). | A safe height of about 550 to 573 now overflows by up to 24 px. | Use 72 px when the 80 px layout does not fit. |
| Minor 3 | `src/client/WheelMenu.luau:1313`, `:1444` | The window cap now comes from the spin-time screen. The reveal computes its rects from the new screen. | A rotation during the spin gives a window and contents of two different modes. The X still closes it. The old code had a similar mixed layout. | Keep the spin-time layout for the reveal, or update the cap at the reveal. |
| Minor 4 | `docs/cards/gate-panel-fixes.md` (Test plan, Status) | All rows are "open". Evidence paths and the build commit are empty. | The verifier cannot find the evidence. | Fill in the rows and the Status table. |

**Known deviations** (ring 48 px with radius 21, upright goal rows 80 px, Go text up to 26 px): accepted as intended. See Minor 2 for the row height.

**Other points checked, no finding**
- The commit has no change in `ShopService`, `ProcessReceipt`, `DataService`, `ProfileSchema`, a remote or a price.
- `bestValue` compares by cross multiplication. It returns nil on a tie, with fewer than two packs, and for a pack with no price.
- The Results tag uses `DoorLayout.spinTag` with the same inputs as the brief. A nil result hides the tag.
- The client makes the perk line before the spin. The spin and the reveal use one window size. At 640x302 and 667x317, the wheel reveal stays in the panel.
- The Shop fits at 640x302 (270 px) and 667x317 (284 px).
- Go calls `closePanel`, then points at a one-player cabinet. It does not seat the player.

**Acceptance criteria**

| Criterion | Result | Where |
|---|---|---|
| A1 Each panel fits its content on 3 devices | met in specs, captures need Studio | `windowlayout.spec`, `wheellayout.spec`, `menulayout.spec` |
| A2 The wheel does not touch the panel bottom | met on the 3 devices | `WheelLayout.spinPanel`, `wheellayout.spec` |
| A3 "Best value" only when true | met | `WindowLayout.bestValue`, `shop.spec` |
| A4 Buy on one line and full pack names on 401x778 | needs Studio | `Menus.luau`: stacked Buy, `TextWrapped = false` |
| A5 The empty Goals panel shows an action | needs Studio | `Quests.luau` `emptyBody`, `goPlay` |

**Missing or untestable criteria**: no criterion covers short phones (640x360, 667x375) or mid-size wide screens. No criterion covers a rotation, the new Results meter tag, or the Go beam. The design brief has some of these, but the card pack does not.

**Risk checks**: not applicable (Risk normal).

**Missing tests**: scaled Results cases, wide wheel cases with height below 540, the tag icon ZIndex, and one render per `renderPanel` change.

**Test plan**

| Row | Layer | Exists | Passes |
|---|---|---|---|
| A1 | L1 | yes (layout specs) | yes, captures open |
| A2 | L1 | yes (`wheellayout`) | yes, capture open |
| A3 | L1 | yes (`shop`) | yes |
| A4 | L4 | capture not filed | left to the Studio agents |
| A5 | L4 | capture not filed | left to the Studio agents |

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Unlocked Goals overflows by 14 px at 640x302 | The old code did the same | `docs/cards/gate-panel-fixes.md` | spec case at 640x302 |
| Shop at 568x262 and wheel reveal with a perk at 568x262 overflow | Very old phone size, the old code also overflowed | same | spec case at 568x262 |
| Confirm `SignalBehavior` of the place | Needs Studio | same | read `workspace.SignalBehavior`, open Goals during the load |
| Captures P1 to P9 and the locked Goals state | Needs Studio | same | `ui-reviewer` captures |

## Re-review of 3943c61 (re-review pass 1 of 2)

Lane: UI · Risk: normal · Trends brief: current (review again by 2026-12-31)

**Verdict**: ready. There are 0 Blockers, 0 Majors and 1 new Minor. The Studio checks stay open.

**Checks**: `scripts/check.sh --summary` passes (231353 checks, 0 failed, 200 spec files). I used a temporary Lune probe of the pure layout modules. I did not use Studio.

**Trends**: the guidance did not change a check. **Quality lessons applied**: 2026-11-09 (ZIndex layers) for Major 1. The 2026-11-25 eyes-on check needs captures from `ui-reviewer`. I did not run the design review lens or `frontend-design`, because this review has no captures.

| Previous finding | Result | file:line |
|---|---|---|
| Major 1: ticket icon under the tag | fixed. Each drawn part has ZIndex 3. `DrawnIcons` sets no ZIndex, so the part order does not change. | `src/client/Results.luau:231-235` |
| Major 2: wide reveal buttons off the screen | fixed. The probe found no button below the panel for widths 600 to 1490 and safe heights 442 to 1099. The art is 80 px or more. | `src/shared/WheelLayout.luau:562-567`, `src/client/WheelMenu.luau:1461` |
| Major 3: Results drops lines on scaled phones | fixed. At scales 0.8893 and 0.8533, one note with the best line fits. Two notes without the best line also fit. At 0.7573, one note fits. | `src/shared/GameLayout.luau:1077-1082` |
| Major 4: Goals rows built two times | fixed. The code resizes first and then clears the rows. An immediate inner render is cleared by the outer render. | `src/client/Quests.luau:1146-1153` |
| Major 5: Shop does not follow a resize | fixed. The Shop opens again when `stacked`, `rowH` or `h` changes. The panel disconnects the signal. A stale server answer stops at `loading.Parent`. | `src/client/Menus.luau:985-998` |
| Minor 1: wide art wider than the card | fixed | `src/shared/WheelLayout.luau:566` |
| Minor 2: upright Goals height | open, smaller. The window needs 534 px (542 before this commit, 518 before `12dc292`). | `src/shared/WindowLayout.luau:245-248` |
| Minor 3: rotation during a spin | open. This commit does not change it. | `src/client/WheelMenu.luau:1444` |
| Minor 4: empty Test plan | fixed in the part that I read: the A1 and A2 rows show evidence and the status "built". | `docs/cards/gate-panel-fixes.md:63-64` |
| UI Blocker: "Regulars count" overruns the row | fixed in the layout and its spec. The boxes end at 72 px in a 72 px row. A capture must confirm it. | `src/shared/WindowLayout.luau:205-216`, `src/client/Quests.luau:704-747` |
| UI Major: "Any 3 days" touches the circles | fixed. The line is removed. The stack is centred in the card. | `src/client/Quests.luau:824-857` |
| UI Major: more than 20 words in open Goals | fixed only if goal names do not count. My estimate is about 12 words without the goal texts and about 24 with them. The PO must record that exception, or `ui-reviewer` must accept the count. | `src/client/Quests.luau:834-882` |

| New severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor 5 | `src/client/Menus.luau:986-994` | The new Shop window starts from zero. It calls `GetShop` again and it loses the `pending` state. The server does not limit the rate of `GetShop`. | A desktop user drags the window height. The Shop shows "Loading" again and again, with one server call for each change of `rowH`. A rotation during a purchase prompt shows active Buy buttons. No value is at risk. | Keep the shop answer and draw only the rows again, or wait a short time before the new window opens. |

No other test, tool or source file in `src`, `tests`, `tools` or `scripts` uses the old Goals words. Old judge output in `scripts/mockjudge/out/` still has them.

**Still open for Studio**: the captures after this commit, the Go beam, and the overlap audit on 3 devices.
