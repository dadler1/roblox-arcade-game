## UI review: aura private arena (Part 1, code and brief only; no Studio)
Trends: `docs/trends/ui-reviewer.md` is current (review by 2026-12-31). Its "works with no chat text" and "no loss framing" checks were applied (copy has no chat dependence, no countdown on the new lines). Lessons applied: 2026-11-02 no-overlap row, usability/style-match row, "Space is designed" row, 2026-11-01 top-game bar; the 2026-11-03 mesh/material row does not touch this UI. `frontend-design` lens: copy rows only (see Brief).

**Verdict** — fix first (0 Blocker, 3 Major, 3 Minor). Part 2 still pending.

| Severity | Type | Issue | Where | Rule broken | Suggested fix |
| --- | --- | --- | --- | --- | --- |
| Major | usability | Beat toast "Aura battle!" (brief UI-2, feedback map, Point 0.5 sfx, Back pop) is not in the diff: no string "Aura battle!" exists in `src/` (only the regular prompt `ActionText`). Warp-in has fade but no banner line. | brief Copy/Feedback map vs `src/client/MogCutscene.luau`, `src/shared/MogScript.luau` | brief UI-2, U6 | Add the line (Config string) with the Point sfx at fade-in start, or have the brief drop it. |
| Major | usability | Quests fallback copy disagrees with the brief: code says "Nothing free to show right now" (6 words), brief says "Try an aura battle". | `src/client/Quests.luau:567` | brief Copy, UI-6; U9 | Use the brief's line, or update the brief; keep it 4 words. |
| Major | usability | Hint with a free regular reads "<Name> <habit>. Tap for an aura battle!" e.g. "Eve always opens with Disrespect. Tap for an aura battle!" = 10 to 12 words, two sentences; budget for a hint/toast is 6 (brief: 4 to 6) and no sentence over 8 words. Over by more than 25%. | `src/shared/FirstSteps.luau:123` (tells in `Regulars.luau:63-122` already carry a full stop, so "Name tell. Tap..." reads as two sentences) | text budget | Drop the habit from the line or the "Tap for..." tail (the regular's prompt already says "Aura battle"). Needs a product call: the habit tell was the tutorial's teaching moment. |
| Minor | style | Copy in changed files still says mog: card title `msg.name .. " wants to mog"` (`Mog.luau:176`), menu title "Mog" (`Mog.luau:572`), section header "Challenge a friend" fine. These sit next to the two new aura lines, so the card now reads "X wants to mog / You'll battle in a private aura ring." | `src/client/Mog.luau:176, 572` | the sibling rename (aura only) | Rename to "wants an aura battle" / "Aura"; left to the sibling session if it owns these lines. |
| Minor | style | Challenge-card note: 36 chars, 7 words, at 18 px max in a 24 px row (`Mog.luau:185-188`), width 100% of the card; on a 401 px portrait phone it may wrap and the row is a fixed 24 px high. Menu note (`Mog.luau:648-652`) the same: 16 px, fixed 24 px row. Fixed height under wrappable text. | `Mog.luau:183-189`, `646-655` | no-overlap: "never a fixed height for text that can wrap" | Part 2 must measure `TextBounds`; if it wraps, use TextWrapped with a 2-line height (card height 164 has room only if buttonRow sits below 84 px; check). |
| Minor | style | Fade back uses `ExitFadeSeconds = 0.25` (Config 1153: "Full mode only" in the comment) but the brief says 0.3 out + 0.3 in. Warp-in uses `WarpFadeSeconds = 0.3` each way. Mismatch is small but UI-1 measures 0.3. Comment on line 1153 is also stale now the dissolve covers "room". | `src/shared/Config.lua:1120, 1153`; `MogCutscene.luau:686-690` | UI-1 | Align to 0.3 or amend the brief to 0.25. |

**What is fine**
- Fade: reuses the existing `MogFade` ScreenGui (Ink frame, DisplayOrder 40, `Active=false`, full screen). Fine for no-overlap if it is declared as the "warp fade" layer: I did not find `SetAttribute("IntendedOverlap", ...)` on it (ensureFade, `MogCutscene.luau:73-87`). Minor: add it so the audit lists it as intended.
- Reduced motion: warp-in fade uses `r.comfort.tweens` (line 318-320); exit dissolve only when `comfort.tweens` (line 686), else abrupt cut. Matches UI-5 for the fade. The beat-line "no pop" cannot be judged: the line does not exist.
- Exit dissolve cannot strand a dark screen: `task.delay(ExitFadeSeconds + 0.5)` clears it. Abrupt reasons (death, respawn, watchdog) cut. No dead end (U8).
- "All aura rings busy. Try again soon!" = 6 words, 36 chars, no red, no blame, matches the brief; it goes through the existing `Notice` toast (soft, retry cue). Sent before the other player is asked (`MogService.luau:1346`) and to both on race (`1400-1403`). Good.
- Hint with no free regular: "Find someone to battle" (4 words) and `regularTarget` returns nil (no arrow): meets UI-6 for arrow; no "arena" or "pad" in any player-facing string in the changed lines. Remaining "arena" hits are code comments only.
- Mog.luau new note is Muted/BodyFont/`UI.label` (tokens only, no new colours). Not an S1 issue.

**Text census (from code)**
| Surface and device | words seen | budget | verdict |
| --- | --- | --- | --- |
| Challenge card note (all devices) | 7 new (card total: title 4, countdown 3, note 7, 2 buttons 3 = 17) | panel 20 | ok, but 7-word sentence near the 8 cap |
| Mog menu note | 7 new (menu has other paragraphs, e.g. 17-word camera help at `Mog.luau:633`) | 20 | menu total over budget (pre-existing); the new line adds to it |
| Rings busy toast | 6 | 6 | ok |
| Hint, regular free | 10 to 12 | 6 | Major (above) |
| Hint, none free | 4 | 6 | ok |
| Quests note | 6 | 6 | ok (but brief wants 4) |
| Beat toast | 0 (missing) | 2 | not built |

**Immersion** — Part 1 cannot judge screenshots. Hero visual is the ring itself (world, other card); the UI contributes only copy and a fade, so there is nothing flat to build. Cover-the-words: the fade and ring read without words; the busy toast does not (no icon). Nothing moves with the beat line since it is missing.

**Brief and criteria**
| Item | Status |
| --- | --- |
| UI-1 warp in/back within 1.2 s, 0.3+0.3 | needs Studio; back is 0.25 not 0.3 in code |
| UI-2 beat toast once, busy toast 5 words at most 40 chars | beat toast not met (absent); busy toast is 6 words (brief says 5 in text budget but 6 in copy and "5" in UI-2): brief inconsistent, 36 chars ok; 16 px / 4.5:1 needs Studio (toast kit size unverified) |
| UI-3 no overlap on three devices | needs Studio; fade needs `IntendedOverlap` attribute |
| UI-4 busy toast within 0.1 s, player unlocked, existing Sfx | server notice sent synchronously before the accept prompt (met in code); Denied sfx on busy not verified (Notice handler not read) ; needs Studio |
| UI-5 reduced motion | fade: met in code; pop: n/a until the beat line exists |
| UI-6 no "arena"/arrow, all new text says "aura" | arrow gone: met. Copy: met in changed lines except Quests fallback differs from brief and card title/menu title still say mog (Minor above) |
| UI-7 stand-in at 15 studs: name tag only | needs Studio (`AuraStandIn.luau`, world) |

**Overlap audit** — not run (Studio busy). Part 2 must run `scripts/studio/overlap-audit.luau` on 750x381, 401x778, 1375x1032 for: (1) incoming challenge card with the new note; (2) Mog menu with the note; (3) rings-busy toast alone and stacked under another toast (8 px gap, 44 px tall, 60% width cap); (4) fade up with the beat toast above/below; (5) First hint with a long habit line (name + tell + tail) and with the fallback; (6) Quests "show me" note. Expected zero unintended overlaps; each finding is a Blocker.

**Rubric** — Part 1 only. U3/U9 ok, U7 busy designed, U8 ok. U6 unverified. S1 ok (tokens). S3 reference screens (shop, HUD, results) not compared: Part 2.

**Centring / Space / Fun** — Centring: n/a, no new containers; the toast text centring should be measured in Part 2. Space: the 24 px fixed note row on the card at offset y 60 needs the gap to the button row (≥12) measured. Fun: no new visuals; the fade is the whole moment.

**Part 2 must measure** (on 750x381, 401x778, 1375x1032)
1. Toast: size (height 44, width at most 60%), font at least 16 px, text contrast at least 4.5:1, no overlap with the Roblox bar or the Leave pill; stack gap 8 px.
2. Fade: time to full Ink (0.3 s warp in, 0.25 or 0.3 s back) and total inside the 1.2 s beat; reduced motion on gives an instant cut with no tween; screen never left dark after Leave/death.
3. Challenge card (height 164) and Mog menu: `TextBounds` of the new note against its 24 px row (wrap on portrait?), gap to buttons.
4. Hint line: word count and wrap at `MaxWidth` 52 px height on portrait with a long habit.
5. Busy toast timing (within 0.1 s of request) and that the player stays unlocked; Sfx name used.
6. Stand-in at 15 studs: name tag only, no badge or opponent name (UI-7).
7. Screenshots for each surface and a side-by-side with the shop/HUD toast for S3.

**Screens not opened** — all (offline run): challenge card, Mog menu, busy toast, fade (both ways), First hint (both variants), Quests "show me" note, stand-in tag, ring wide shot.

**Checked on** — Part 1 only: diff-equivalent reading of the six changed files (git tooling was unavailable to this agent, so I read the changed regions by line, not `git diff`) and the brief. No devices tested.

## Part 2: measured in Studio (2026-11-03, Daniel: "go ahead")

Three playtests, each: the busy notice fired from the server, then a casual battle against the practice bot, sampled on the client every 30 ms (toast text, size, rectangle, fade frame). The device simulator was iPhone 17 Pro landscape, the same portrait and an iPad Pro M5 (13in). Note: the iPad stayed in portrait (1032x1375), so the tablet landscape 1375x1032 was not measured.

| Check | Phone landscape 750x381 | Phone portrait 401x778 | Tablet 1032x1375 |
|---|---|---|---|
| Busy notice text (36 chars, limit 40) | one line, 305x20 in a 520x40 pill, inside the screen | two lines, 252x40 in a 320x40 pill, inside the screen (tight: the text fills the pill) | one line, 305x20 in a 520x40 pill, inside |
| "Aura battle!" line (12 chars) | 102x20, same pill, inside | 102x20, inside | 102x20, inside |
| Notice shown after the server fired it | not timed (the sampler started earlier) | within 0.13 s | within 0.13 s |
| Fade in at the warp to the ring | 0.24 s to full, clear 0.30 s later (0.54 s in all) | 0.24 s to full, clear 0.28 s later (0.52 s) | begins 4.13 s, clear 4.65 s (0.52 s in all; the full frame was not sampled) |
| Fade on the way home | black at once, clear in 0.3 s | black at once, clear in 0.32 s | black at once, clear in 0.28 s |
| FirstHint line ("Play, win, aura up!") | 16 px, contrast 15.8, inside | same | same |

Findings:
1. **Ring wall left a gap to the roof (Major, fixed).** The screenshot in the ring showed a pale sky stripe between the low wall (9 studs) and the roof (24). The wall now runs up to the roof (`Config.AuraRooms.WallRoofOverlap`); the neon rim stays at 9 studs. A second screenshot shows a closed dark room with the magenta rim and no sky. Same 62 parts. Spec: the wall reaches the roof.
2. **Stand-in shows no name tag at 15 studs (open, needs a decision).** In both screenshots (with the test profile's Aura unset, and with `Aura` 120) the still copy stands where the player was, but no name or aura appears above it. The Humanoid has `DisplayName` and `DisplayDistanceType` Viewer, but nothing drew it, and the client module `AuraTags` that is meant to draw the aura tag does not exist yet (sibling card `aura-battles`). UI-7 ("name tag only") can only be re-checked once `AuraTags` ships. If the stand-in has to show a name sooner, it needs a tag of our own (the pack said none).
3. **Portrait: the busy notice wraps to two lines in a 40 px pill (Minor, not changed).** Legible (about 17 px) but cramped; the shared toast is the cause. A shorter text ("Aura rings busy. Try again!", 27 chars) would fit one line on every device.
4. **The warp back fade-in is 0.3 s, not the 0.6 s UI-1 says.** `Config.MogCutscene.ExitFadeSeconds` is 0.3; the pack line is out of date (the measured 0.3 s is the intended value).
5. Reduced motion (UI-5) was not measured.
