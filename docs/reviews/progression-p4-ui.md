## UI review: R-0048 P4 (commit 47b69a1): earned-today bar, Earned today card, Mastery window, results-card Mastery line

**Verdict: fix first. The visual gate is NOT VERIFIED.** This was a code-only review (Part 1) on an unattended Linux run with no Studio, no shell and no browser. I could not run `git show` or `lune run tests/run`, so I read the files at HEAD directly. Every on-device check (contact sheet, mockup compare, overlap audit, measure-ui) is NOT VERIFIED. 7 Blockers and 13 Majors are found from the code. The trends brief is current (review again by 2026-12-31).

Counts: **Blocker 7 · Major 13 · Minor 11**

| Severity | Type | Issue | Where | Rule | Suggested fix |
| --- | --- | --- | --- | --- | --- |
| Blocker | overlap | The Mastery game pane is taller than its body at 750x381. Rows are 62 (head) + 28 (bar) + **64** (sockets, `Socket + 20`) + 44 (chips) + 3x8 = 222, and the body is 208: the window is 284, less 24 for the content inset on both sides, less 52 for the title row. The title chips spill 14 px onto the panel rim. The Trophies pane is 62 + 64 + 44 + 44 + 24 = 238, which is 30 px over. `MasteryLayout.window` computes `bodyH` as 220 (it subtracts the margin once) and `paneNeeds` leaves out the 20 px socket-word row. | Progress.luau:434, :498; MasteryLayout.luau:50-61 | no overlap / clipped (Blocker) | Make `bodyH = h - TitleBody - 2*Margin`. Count the word row in `paneNeeds`. Either put the pane in a ScrollingFrame or put the socket words inside the socket. |
| Blocker | overlap | Each `socket()` adds **two** children to the horizontal row: the socket and its number label, side by side. Five badges therefore take 10x44 + 9x8 = 512 px. The pane is 478 wide in landscape and 222 in portrait, so the row runs 34 px past the pane (about 22 px past the panel edge). The level numbers also sit beside the medals instead of under them. | Progress.luau:345-369 | no overlap / off-panel | Make each socket one 44x64 frame with a vertical list (medal, then number), then add it to the row. |
| Blocker | overlap | Mastery has no narrow layout. At 401x778 `railW` is 110, so rail buttons are 100 px wide and "Mountain Racers" (about 125 px at 16) is clipped. The pane is 222 px: the head Name gets 72 px ("Basket Toss" is clipped), the two title chips need 388 px, and the Trophies bar gets 26 px with "14 / 25" inside it. | MasteryLayout.luau:48-57; Progress.luau:432, 461, 485, 502 | clipped / off-screen | Add a portrait layout: rail as a top row or a full-width list that pushes to the pane; chips that wrap; a spec for pane widths on all three devices. |
| Blocker | overflow | Title chips are 190 px wide with 10 px padding on each side, which leaves 170 px for words. "Mountain Racers Master", "Brick Buddies Master" and "Bagel Tennis Master" are about 185 to 195 px at the 16 px floor, so `TextScaled` cannot shrink them further and they clip. The brief says long names wrap and are never cut. | Progress.luau:378-382 | clipped text | Use `TextWrapped` with a 2-line chip, or size the chip from the text. Add a spec over every `MasteryRules.titleName`. |
| Blocker | overflow | In the spent state, "Done today" is written into the big stub's `Value` label. That label is a fixed 48 px `TextSize`, and its box was sized by `GameLayout.results` for `"+0"` (stub clamped to 200 wide). At 48 px the 10 characters are about 240 px, so the text spills over the meter. This is the AC4 state itself. | Results.luau:181-185; GameLayout.luau:1052-1059 | clipped / overlap | Pass the done text to `GameLayout.results` for the stub width (and `stubSmall`), or draw a dedicated "Done today" chip in the stub's place. |
| Blocker | overlap | The results note now joins `note .. "\n" .. xpLine`, so `noteLines` is 2. With a best line as well, the content runs past `buttonsY`: about 250 against 235 at 750x381 (15 px), 4 px in portrait and 2 px on the tablet. The second note line overlaps Again and Leave. `Results.show` never reads `layout.fits`, and no gamelayout spec covers `header + best + noteLines 2`. | Results.luau:50-60; GameLayout.luau:1070-1076 | no overlap | Grow the card when `fits` is false, or drop the short note when best and XP are both present. Add that case to `gamelayout.spec`. |
| Blocker | criterion | AC12 says "when full it points at Mastery **and the rides**". The full state has only Mastery: no Rides button. The done banner (336x64, 5 words, its own X, y 140) is not built. The pack (line 232) and the brief both list both of them. | Progress.luau:258-291 | AC unmet | Build the banner, and the Rides button (or get Daniel's written deferral; brief "fights" item 2), then re-review. |
| Major | rubric R3 | The done tick badge is the plain `check` drawn tick, without the outline the 2026-11-04 lesson requires on every tick. | Progress.luau:97 | quality lesson 2026-11-04, R3 | Call `DrawnIcons.draw(..., "tick", 22, C.Good, { outline = C.Outline })`, or add an Icons entry with that style. |
| Major | R10 | Earned today tiles are text-only rows: a name plus "Full rate" or "Half rate". The brief's 40 px game art and ticket / half-ticket icon are missing. The partial card shows about 16 words before game names (brief budget 6, limit 13). The legend repeats the same words. | Progress.luau:207-230 | text budget, "every row has a visual" | Replace the rate words on tiles with the ticket / half-ticket icon and add game art. Keep the words in the legend only. |
| Major | usability | No half-ticket shape: both legend entries use `ticket`, and half rate is shown only by the Muted tint. The brief says half is a different shape. There is no `half` (or `roll`) icon in Icons.luau. | Progress.luau:238; Icons.luau | brief Checks, S7 | Add the `half` and `roll` drawn icons (iconweight.spec) and use them. |
| Major | style | More than 3 text sizes on a surface. The done card uses 26 (tab and message), 20 (count), 32 (the Mastery button, which keeps chunkyButton's default `maxTextSize` of 32) and 16. The Trophies pane uses 26, 34 (Total), 20 and 16. | Progress.luau:272, :420 | 3 sizes per surface | Set `maxTextSize = 26` on the button. Use 26 for Total. |
| Major | U2 | Coral is used for selection: the selected rail row **and** the shown title chip are both `primary`, so Mastery has two or more coral buttons. The brief marks the shown title with a tick, not a role. | Progress.luau:379, :519 | one primary per screen | Show selection with a lit outline (rail) and a tick badge (chip). Keep all of them secondary. |
| Major | U7 | A locked title chip is only greyed out by `setButtonState("disabled")`. There is no padlock or reason, although the brief says "chip locked with a padlock". | Progress.luau:392-394 | U7, mockup | Add the padlock icon and dim the chip. |
| Major | R10 | The Mastery rail is a column of text-only buttons with no game icons. The pane header has no game tile, although the brief lists rail icons and a header tile. | Progress.luau:516-531, :482-496 | no column of text-only rows | Add the game icons (`chunkyButton` `icon`) and the header tile. |
| Major | state | Trophies lists only the first two earned titles (`shownCount < 2`), so a player with a third title cannot choose it. | Progress.luau:442-448 | U7/U8 | Wrap the chips, or show the shown title plus a "more" list. |
| Major | state | Loading and error: the pane stays blank until `MasteryState` arrives, and blank for good if the reply never comes or the selected track is not in `rows`. The brief says rows show 0 until data arrives. | Progress.luau:398-401, :479-481 | U7 | Render a zero view at once and replace it when the data comes. |
| Major | feedback | Feedback-map items are missing: the bar's leading-edge pulse on a payout, the tick-badge pop and `LevelUp` sound at 90/90, and the banner drop. Today the badge just appears. | Progress.luau:112-128 | U6, feedback map | Add the 0.18 s pulse, the 0.25 s Back Out badge pop and `Sfx.play("LevelUp")` once per day. Skip them under reduced motion. |
| Major | mockup | The results card in the brief is not built: the pixel card, the XP block and level bar ("LV n", "40 TO GO"), "LEVEL UP!" and the HALF tag. A half-rate result shows no "HALF" (number 4 in the brief); `PoolLayout.Copy.half` is defined but never used. AC4 progress is met only as text ("80 to go"). | Results.luau:50-55 | R8, numbers 3 and 4 | Build the XP block with its bar and the HALF tag, or get Daniel's written acceptance of the one-line version. |
| Major | overlap (undeclared) | Text sits on bars without the `IntendedOverlap` attribute: the hero "50 / 90" (a sibling of `Track`) and the `bigBar` words over `Fill`. `overlap-audit` will report both. | Progress.luau:197, :339 | intended overlaps must be named | Add `SetAttribute("IntendedOverlap", "count on the bar")` and list it in the brief. |
| Major | tests | The specs do not hold the real numbers. masterylayout.spec:24 allows `paneNeeds <= bodyH + 20` against a `bodyH` that is 12 px too big. It has no width or portrait check and does not count the socket word row. No spec covers "Done today" fitting the stub or `header + best + 2 note lines`. | tests/specs/masterylayout.spec.luau:21-24 | layout spec per screen | Assert the true body (208 at L) with no slack, the pane widths on three devices, and the results cases above. |
| Minor | sibling | The bar's padding is 8, not 6, so the track is 84 px against the brief's 88. A 6-ticket payout is still 6 px (at least 5 required). | Config.luau:371 | brief layout map | Accept in the brief or set `pad = 6`. |
| Minor | mockup | The bar and the card tab use `ticket`, not the `roll` icon. The window title tab has no roll icon. | Progress.luau:76, :169 | R8 | Add `roll` and an icon option on `UI.window`. |
| Minor | mockup | The card shows 5 tiles against the brief's 6. Fizz Float is in `ArcadePool.Share` but not in `PoolLayout.Games`. | PoolLayout.luau:15 | R8 | Derive the tiles from `Share` and the shipped games. |
| Minor | layout | The legend items have no `LayoutOrder`, so their order is undefined. | Progress.luau:239 | list order | Set 1 and 2. |
| Minor | state | The UTC day comes from the client clock (`os.time`). A skewed clock shows an empty or yesterday's bar. | Progress.luau:40-42 | correctness | Use `workspace:GetServerTimeNow()`. |
| Minor | U6/S4 | The bar is a raw `TextButton` with no press pop (the brief says 0.94). The default font on an empty button may trip the S4 check. | Progress.luau:63-75 | kit parts | Add a UIScale pop and set `Font = UI.Font`. |
| Minor | copy | `xpLine` joins its parts with middle dots, a templated tell. A level-up drops the "to go". | PoolLayout.luau:100-106 | design lens Q6 | "+15 XP, Level 3, 80 to go", or two parts in the XP block. |
| Minor | device | The Progress gui has no tablet UI scale. The brief draws the card at 580 design px x 1.25 on 1375x1032; the build draws it at 1x. | Main.client.luau:162 | brief layout | Match whatever scale Menus uses on a tablet. |
| Minor | spacing | The badge top is at y 57, 1 px under the readout bottom (56). It is legal (tolerance 1) but tight. | Progress.luau:99 | R4 | Use `UDim2.new(1, -6, 0, 8)`. |
| Minor | mockup | The rail has no "Moves" row (the brief lists it). | MasteryLayout.luau:37-44 | R8 | Fine while R-0046 has not shipped; note it in the brief. |
| Minor | hygiene | `local _ = Players` is a dead import. The bar's fill tween is not cancelled when `buildBar` rebuilds. | Progress.luau:622, :123 | cleanup | Remove the import and keep and cancel the tween. |

**Checked fine from the code:** colours are tokens only (`UI.Colors` names that exist: PanelLight, Accent, Ink, Outline, Muted, Text, OnAccent, Border; `windowColor("Quests"/"Mastery")` resolve), and fonts and sizes come from the kit. Both windows use `UI.window`, so the red `UI.closeButton` X and the title tab come with it, and Close calls `closeCard` / `closeMastery`. Windows are named `EarnedTodayCard` / `MasteryWindow` at creation, in the `Progress` gui that `Modal.watch` filters. The HudStepAside `pool` element is wired (`Progress.setBarVisible`), and `Progress.close` runs when a game starts. `UI.make`, `UI.icon`, `UI.tintIcon`, `UI.setButtonState` and `UI.window` (3 returns) are called with their real signatures; I found no nil indexing (`view()` handles a nil pool). The bar's size equals the readout's (136x44 / 170x55), it sits 8 px under it, its left edge matches, and it is clear of the plus. The aura slot sits under the bar (`chipPos`) on both classes; doors keep clear (`readoutBottom` is 116). Taps are 44 px with 8 px gaps where they fit. No text is under 16. A reduced-motion player gets no bar tween. There is no shop link or buy control, and progressui.spec scans for them. The copy has none of the brief's banned words.

**Contact sheet:** NOT VERIFIED (no Studio). Missing: the HUD at rest (bar empty, partial and full plus badge), the card (partial, done, portrait), Mastery (game, Trophies, Aura, empty, portrait) and results (normal, spent, half, level-up, best + note + XP) on 750x381, 401x778 and 1375x1032.

**Mockup against build** (from code against the brief's text; the renders were not opened):
| Device | Difference | Accepted? |
| --- | --- | --- |
| all | Done banner missing | no |
| all | Rides button missing | no |
| all | Tiles have no game art and no ticket / half-ticket icon | no |
| all | Legend uses one ticket shape | no |
| all | No roll icon on the bar or the tab | no |
| all | 5 tiles, not 6 | no |
| all | Results: no pixel card, XP block, level bar, HALF tag or LEVEL UP | no |
| all | Mastery: no rail icons, header tile, tick on the shown title or padlock on locked titles; no Moves row | no |
| L | Bar track 84 px, not 88 | no |
| P | Card 385x348, not 369x354 | no |
| T | Card at 1x, not 1.25 | no |

**Rubric (code-derived; on-device measures NOT VERIFIED):**
| Line | Result | Measured | Evidence |
| --- | --- | --- | --- |
| R1 | pass (code) | bar 136x44 = readout | DoorLayout.readout `poolSize` |
| R2 | n/a | the bar has no word, as the brief says | |
| R3 | fail | tick without outline; no half-ticket shape | Progress.luau:97, :238 |
| R4 | fail | Mastery pane 222/238 against a 208 body; socket row 512 against 478 | above |
| R5 | pass (code) | bar under the readout, clear of the plus and the doors | DoorLayout:84 |
| R6 | pass (code) / fail (banner missing) | `UI.window` X on both windows | |
| R7 | NOT VERIFIED | | |
| R8 | fail | 11 differences | table above |
| R9 | fail | numbers 2 (pulse), 3 and 4 (results), 6 (pane fit), 7 (3 sizes) | |
| R10 | fail | text-only tiles and rail; card about 16 words against a limit of 13 | |
| R11, R12 | n/a | not arcade game screens | |

**U/S lines:** U2 Major (coral selection), U5 Blocker (pane overflow, notes over buttons), U6 Major (missing pulse and pop), U7 Major (locked chip with no reason, blank pane while loading), S1 pass, S2 pass with the bar hand-built (not a `UI.poolBar` kit part, Minor), S7 NOT VERIFIED. I could not compare reference screens side by side (no Studio).

**Overlap audit:** NOT VERIFIED for every screen, state and device (idle, loading, done, empty, long names, large numbers, portrait). The predicted audit hits are the six overlap Blockers and the undeclared bar labels above.

**Text census (code):** HUD 0 new words, pass. Card partial about 16 words plus game names, against a limit of 13: fail. Card done 13 words, pass. Mastery game pane about 10 words plus title names, pass.

**Brief and criteria:** AC4: partly met (an XP text line, no level bar; the spent stub overflows). AC12: not met (no Rides, no banner); the fill and the "no shop" part are met in code. AC20: not met (Mastery overflow, results note over buttons); needs Studio.

**Design review lens (frontend-design):** Q1 grounded: the HUD passes, the card and Mastery read as generic grey rows (finding). Q2 one hero: the card's hero bar passes; Mastery has no art hero (finding). Q4 structure: the done-tick shape passes, locked and half are shown by colour or dimming only (finding). Q6 copy: passes, apart from the middle-dot meta string (Minor). Q12 says what it does: the bar has no word, accepted by the brief.

**Outstanding items (one Backlog card each):**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| P4 visual gate NOT VERIFIED | no Studio in this run | docs/cards/progression-without-a-wall.md (AC12, AC16, AC20 rows) | contact sheet, mockup compare and overlap-audit on 3 devices |
| Blockers B1 to B7 and Majors above | fix first | same | re-review pass 1 on the fix diff |
| `lune run tests/run poollayout masterylayout progressui doorlayout` not run | no shell | same | the specs green, plus the new specs above |

**Screens not opened:** all (HUD, Earned today card, Mastery window, Results card); kit regression pass (wheel, shop, results, quests, HUD) not run.
**Checked on:** Part 1 only (code read at HEAD, not the diff; Studio, specs and renders unavailable). I could not claim this report file through `agent-claims.py` (no shell).
**Lessons applied:** 2026-11-02 no overlap (computed rects), 2026-11-03 sibling parity and contact sheet (R1, NOT VERIFIED), 2026-11-03 mockup compare (R8 from the brief text), 2026-11-04 cartoon tick (R3 finding), 2026-11-04 big numbers and readout (bar parity), 2026-11-04 Style-menu rail (vertical rail present, portrait failure), 2026-11-03 X on every surface (both windows; the banner is missing).

## Re-review of the P4 fixes (pass 1, code only)

**Verdict: fix first. The visual gate stays NOT VERIFIED.** This run again had no shell and no Studio: I could not run `git show HEAD` or `lune run tests/run masterylayout` / `poollayout`. I read the fixed code at HEAD (MasteryLayout.luau, Progress.luau:320-593, Results.luau:41-203, UI.chunkyButton, UI.window, UIArcade.ticketStub, masterylayout.spec, the poollayout.spec fallback test) and worked the specs through by hand. The re-review rule says the builder's green run is not the last word, so the two specs need a real run before the card moves.

Counts after the fix: **Blocker 3 open** (B3 partly, B4 partly, 1 new; B7 deferred by the owner) · **Major 13 open** (not in this diff) · Minor 11 + 1 new.

**The fixed Blockers, line by line**
| # | Status | Measured (from code) | Evidence |
| --- | --- | --- | --- |
| B1 pane height | closed (code) | `bodyH = h - 52 - 2x12`: 208 at L (h 284), 284 at P (h 360, pane 226 under a 50 px rail strip), 411 at T. Game pane 44 + 28 + 44 + 44 + 3x8 = 184. Trophies pane 44 + 44 + 44 + 44 + 24 = 200 = `paneNeeds()`. Both are at most 208. The word row is gone (the number is inside the socket). | MasteryLayout.luau:53-95; Progress.luau:428-519; spec:19-20 |
| B2 medal row | closed (code) | Each socket is now one 60x44 frame, so `socketRowW(5)` = 5x60 + 4x8 = 332 against panes of 478 (L/T) and 344 (P); trails 196. | Progress.luau:345-369; MasteryLayout.luau:98 |
| B3 portrait | partly open (Blocker) | The narrow mode is real: the rail is a 50 px horizontal strip (`ScrollingDirection.X`, `AutomaticCanvasSize.X`, a 6 px bar under 44 px rows, so no overlap) and the pane is 344 wide. The head fits (Name 194 + 8 + 140 = 342; Total 180 + 8 + bar 148). **But a narrow rail row is a fixed 132 px button with 10 + 10 padding, so 112 px for words**, and `chunkyButton` sets `TextScaled` without `TextWrapped` (one line, 16 px floor). "Mountain Racers" (about 135 px at 16, using the spec's own 9 px a character) and "Brick Buddies" (about 117) clip. The spec's rail-name check runs only in wide mode. | Progress.luau:533; UI.luau:463-469; spec:27 |
| B4 long title chips | partly open (Blocker) | Chips are now half the pane (235 at L/T, 168 at P), 44 tall, `TextWrapped = true` on a TextButton (valid). Unshown chips fit in two lines everywhere. **The shown chip carries the `check` icon**: `iconPx` 22 + IconGap 8 makes the left padding 40, so at P the words get 168 - 40 - 10 = 118 px. "Mountain Racers" (about 135) cannot fit one line, so "Mountain Racers Master" wraps to three lines, about 57 px tall in a 38 px box, and clips at the 16 px floor. At L/T it is two lines in 185 px (fits, but tight: 2 x about 19 = 38). No spec runs over every `MasteryRules.titleName` as asked. | Progress.luau:376-392; UI.luau:448-469 |
| B5 Done stub | closed (code) | The early-return path writes `PoolLayout.Copy.doneStub` ("Done", 4 characters) into `Value`, turns on `TextScaled` and adds a `UITextSizeConstraint` (max = the stub's 48, min 16). `Value` had no constraint before, so there is only one. "Done" now shrinks inside the box sized for "+0" and cannot reach the meter. `UI.make` with `Parent` in props is the normal signature. | Results.luau:194-202; UIArcade.luau:397-407 |
| B6 note over buttons | closed (code) | `Results.show` now reads `layout.fits` (`spacer >= 4`) and falls back: note + XP, then XP alone, then XP without the best line. poollayout.spec:114-116 holds that the last variant always fits on the three devices. gamelayout.spec:1027 already holds that header + best + 2 lines does not fit at L, which is why the fallback is needed. | Results.luau:52-73; GameLayout.luau:1098 |
| B7 AC12 banner + Rides | deferred, still open | Not built on purpose (Rides has no destination in the spec; the owner decides). It stays a Blocker on AC12 until Daniel writes the deferral into the pack. | |

**New findings from the fix**
| Severity | Type | Issue | Where | Rule | Suggested fix |
| --- | --- | --- | --- | --- | --- |
| Blocker | clipped text | The level number now sits inside the socket in a 22 px box (`Size = UDim2.new(1, -38, 1, 0)` on a 60 px socket, x 34). Two digits fit at 16 (about 18 px). **The Trophies trail "120"** (`Config.Mastery.Trails`) is about 27 px at the 16 px floor and clips on every device. A future badge level of 100 or more would clip the same way. | Progress.luau:360-367 (socket), :448 (trails) | clipped text (Blocker) | Make `SocketW` 68 (5 x 68 + 32 = 372, which no longer fits the 344 portrait pane, so drop the icon to 20 px instead), or drop the medal to 20 px and start the number at x 30 with a 30 px box. Add a spec: every `Badges` and `Trails` number fits `SocketW - 38` at 9 px a character. |
| Minor | spacing | Inside a socket the medal's right edge is at x 32 and the number starts at x 34: a 2 px gap, which is not on the 4/8/12 scale. | Progress.luau:355, :362 | R4 spacing scale | 4 px gap (number at x 36) once the box is widened. |

**Runtime check of the changed calls (asked for):** no new runtime error found. `UI.chunkyButton` takes `icon` (a name for `UI.icon`; `Icons.check` exists, drawn `tick`), `text`, `size`, `maxTextSize`, `role` and `onClick`, and returns a TextButton, so `chip.TextWrapped`, `chip.LayoutOrder` and `chip.Name` are valid. The ScrollingFrame properties (`ScrollBarThickness`, `ScrollBarImageColor3`, `ScrollingDirection`, `AutomaticCanvasSize`, `CanvasSize`) are real and take the enums given. `UI.window` returns (panel, body, title) and its body is `content - 52` inside the 12 px content padding, which matches `MasteryLayout.window`. The panel is `screen - 2x16` tall, capped at `h` by the cabinet panel, so the window is 284 at L as the layout assumes.

**Specs (worked by hand; not run):** masterylayout.spec should pass: L w 690, h 284, body 208, needs 200, 4 visible rows, 176 + 478 + 12 = 666; P narrow, body 284 = 50 + 8 + 226; T body 411. The rail-name check (`railW >= 108`) still tests the wide rail only, so it misses the narrow 132 px rows. poollayout.spec: line 116 depends on `GameLayout.results` numbers I did not recompute. **`lune run tests/run masterylayout` and `lune run tests/run poollayout` were NOT RUN (no shell in this run).**

**Rubric lines re-run:** R4 fail (the "120" socket, the 2 px medal gap); R9 number 6 (pane fit) pass from code; U5 Blocker still open in portrait (rail names and the shown long title clip). R8, R10 and the Majors are not in this diff and are unchanged.

**Outstanding items (one Backlog card each):**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| B3 narrow rail rows clip "Mountain Racers" / "Brick Buddies" | 132 px rows, no wrap | docs/cards/progression-without-a-wall.md | rows sized from the longest name (or wrapped), plus a narrow-mode spec |
| B4 shown long title chip clips at 401x778 | the tick takes 30 px | same | a spec over every `titleName`, shown and unshown, on 3 devices |
| New: trail "120" clips in its socket | 22 px number box | same | a socket-number spec |
| B7 AC12 banner and Rides | deferred by the owner | same | Daniel's written deferral in the pack, or the build |
| masterylayout and poollayout specs not run | no shell | same | both green in a real run |
| P4 visual gate NOT VERIFIED | no Studio | same | contact sheet, mockup compare, overlap-audit on 3 devices (Mastery narrow, the shown chip, Trophies, the spent results stub) |

**Screens not opened:** all (no Studio). **Checked on:** Part 1 only, by reading the code at HEAD (not the diff, since there is no git shell). **Lessons applied:** 2026-11-02 no overlap (computed rects), 2026-11-03 sibling parity (socket and chip widths), the 16 px floor on every clip estimate.
