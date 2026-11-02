## UI review: HUD sticker doors (Door, Doors, DoorLayout, Main.client, Quests, Gift), uncommitted

Reviewer: ui-reviewer, 2026-11-01. Trends: `docs/trends.md` review-by 2026-12-31, not stale. The "readable in 3 s on a phone-recorded screen" row made me look at the screenshots for figure/ground and outline, not only geometry. No conflict with `hangout-ui-style` (its HUD rule was already updated to the 6-word rule).
Yardstick (Daniel): top Roblox games, never prototype-feeling, every control says what it does before a press. The sticker PNGs are not uploaded, so every door shows an emoji. I judge layout, words, badges, depth, hierarchy, motion and text budget, and say what the art must carry.

**Verdict: FIX FIRST (small code fixes), and the bar is NOT met until the sticker art lands.**
The structure is now right and most of the earlier report is closed. Remaining code problems: one Major (the first-steps hint covers the second door row on phone portrait), one cluster of unbuilt states, and a few Minors. Against Daniel's bar, the emoji build still looks like a prototype (flat emoji, no outline, no gloss, no foot shadow). That is an art gate, not a code gate.

### Issues

| # | Sev | Issue | Where | Rule broken | Suggested fix |
|---|---|---|---|---|---|
| 1 | **Major** | The first-steps hint line covers row 2 of the doors on phone portrait. Measured PP 401x720: doors' lowest edge y=158, `FirstHint.Line` y=136-188, so it hides the words under Emotes, Gift, Goals and Mog (seen in the screenshot: "otes" clipped by the hint). Cause: `FirstHint.buildLine` sets `Position` once from `Doors.below()` (FirstHint.luau:110) when the door set is still small; nothing re-places it when doors appear (Goals unlock, Gift) or the screen rotates. Toasts are fine because they read `Doors.below()` on every call. | `src/client/FirstHint.luau:110`, `Doors.below` | acceptance "toasts and chip never overlap a door" | Add `Doors.changed` (a Signal fired from `layout()`); FirstHint and Tournament re-set `Position` from it. Or set position each time the line is shown. |
| 2 | **Major** | States in the brief that the code defines but nothing drives: `setBadge("lock")` for Mog with Duels off, `setEnabled(false)` (Emotes while seated, Spin! when wheels are "Coming soon"), the loading spinner for Goals and Gift, and count badges on Style and Emotes (all four are in the brief's State table). `setEnabled`, "lock" and "count" have no callers in `src/client`. Door behaviours that exist but cannot be seen are not built. | Main.client.luau:110-114, Door.luau:198-224 | brief States table | Wire Mog lock, Emotes seated, count badges (needs `seenItems`), loading; or mark them cut in the pack. |
| 3 | Major | Tablet Spin! count tag `38/50` is not built (checked at 1032x1317: no `%d/%d` label under Spin!). It is in the brief's layout table and instance budget, and is not on Daniel's known-gap list. | `Door.luau` primary branch | brief layout | Add the tag for the tablet spec or cut it in the brief. |
| 4 | Major | Text over budget in play: on first load the welcome toast reads "Play arcade games, win style, mog your friends in the arena." (11 words), and the persistent hint line says "Try Snake! Follow the arrow." (5 words) under the doors. Not caused by the doors, but together with the 6 door words the player sees up to 11 on a phone at rest in the first minute. Style guide: no sentence over 8 words in play. | welcome toast in `Main.client` (existing), `FirstHint` | text budget, sentence limit | Cut the welcome toast to at most 6 words ("Play, win tickets, spin!"), or drop it now that doors carry names. |
| 5 | Minor | Spin! at 0 lit: the 10 empty dashes are Ink (12,10,22) on a dark scene, and in the screenshot the ring is almost invisible. The brief's reward moment says the next goal is "visible as dark dashes"; at 0 it is not. | `UI.bulbs` unlit colour, `Door.luau:65` | brief reward moment, 4.5:1 non-text | Unlit dash = PanelLight with a Muted 1 px edge, or a 55% white-ish. |
| 6 | Minor | Doors group has 108 descendants at rest on PL (emoji TextLabels, strokes, 10+ dash frames, badges). Brief acceptance: at most 60. | Door.luau (every door builds a hidden Badge frame + UIScale + text) | instance budget | Build the badge lazily on first `setBadge` (brief says "lazily"). Count falls to about 70 and then lower with image stickers. |
| 7 | Minor | The Goals "count" fallback (green circle bottom-left, 14 px text) covers the first letters of "Goals" on phones (screenshot: "als"), and its text is under the 16 px floor. Only exists while the sticker is an emoji. | Door.luau:256-279 | 16 px floor | It disappears with the PNG (ticks are over the clipboard boxes). Until then move it to the top-left or drop it. |
| 8 | Minor | Toast, hint and banner are placed under the doors but not where the brief says: toast is centred (PL x 115-635, y 94-134), not left-aligned under the stub at x 12-278. The tournament banner on PL is at y=152, a 66 px gap under the doors (brief: 8 px). It clears every door on all devices tested. | `Main.client:176`, `Tournament.luau:32` (`Config.Tournament.BannerTop - 70`) | brief chip/toast geometry | Decide: update the brief to "centred, under the doors", or move. A 66 px gap wastes phone landscape height. |
| 9 | Minor | Door instance names (`CustomizeButton`, `HowtoPlayButton`) do not equal the hold labels (`Style`, `How to play`); the brief says accessible names equal hold labels. | Main.client:111,114 | brief Copy | Rename or set `Name = label` and keep `DoorId` attribute for lookups. |
| 10 | Minor | The 3D world signs ("WHERE TO?" board, the huge "Snack Bar · Lounge · Sky Climb" billboard) sit in the same screen band as the door row at the spawn camera on every device. Sticker words (cream, 2 px Outline stroke) stay readable, but door art over a busy lit sign will lose its silhouette unless the real stickers carry their baked outline. | world, not the HUD | trends: readable on a phone-recorded screen | Art must carry the outline; consider moving the billboard or the spawn camera. |

### Earlier report (hud-overhaul-kit-hud3a-ui.md): are the Blockers and Majors closed?

| Earlier # | Was | Now |
|---|---|---|
| 1 Blocker: phones had zero words | Closed. PL, PP and tablet all show Spin!, Style, Emotes, Goals, Mog (Gift and Help icon-only, by decision). Measured `TextFits` true for every word, 16 px (20 px Spin! and all on tablet). |
| 2 Blocker: no hover, no sound | Closed in code (`Door.luau:334-386`: BrickPop on press, hover scale and tilt, hover name pill after 0.3 s, hold pill after 0.45 s). Hover and sound not exercised by me (simulator blocks input). Daniel verified hold and click. |
| 3 Major: four identical dark discs | Closed in structure (no plates, per-door silhouettes). Visual proof waits for the art; emoji are not distinct enough in material. |
| 4 Major: gradient no-op | Closed by deletion (no plate, no gradient). |
| 5 Major: press invisible | Closed in code: art squashes to 0.88 and drops 2 px, hit box never changes (Minor 16 also closed). Not observed on screen. |
| 6 Major: small low-contrast icons | **Open, depends on art.** Sticker 40 px (phone), 36 px on Spin!. Emoji at that size read clearly on a dark scene; real PNGs need a 3 px baked outline and full colour. |
| 7 Major: unreadable Spin! meter | **Mostly closed.** 10 dashes 4x8 at r23 read as a ring around the wheel; lit count measured correct (4 lit at 20, 6 at 30, 7 at 38, all 10 Good with a tick badge at 50). Open: empty ring nearly invisible (#5); tablet `38/50` missing (#3); no "first Spin! ready" grow or Tix teach yet (known). |
| 8 Major: Mog, Goals and gift captions | Mog and Goals fixed. Gift stays icon-only by decision; its "!" badge and hop carry it. |
| 9 Major: stub looked like a readout but opened a door | Closed. `TicketButton` is a `Frame`, `Active = false`; the "+" is a separate 44x48 button at (188,12). The "+" is hidden whenever the inventory is empty or the shop is restricted (I saw it hidden after resetProfile), so new players see no "+"; that matches the brief's `shopOffered()` rule. |
| 10 Major: no attention language | **Partly closed.** "!" badges on Gift and Goals appear (seen), a Good tick on a full Spin!, hops with a 120 s cooldown (code). Count badges for Style and Emotes and the Mog lock are not built (#2). |
| 11 Major: no hierarchy | Closed. Spin! is the biggest door (68x78 phone, 96x112 tablet) in the corner, with the only meter. |

### Measurements (Studio, playtest, Rojo live)

| Device | Viewport (safe) | Door positions | Result |
|---|---|---|---|
| PL iPhone 17 Pro landscape | 750x323 | Spin 670,8 68x78; Style 606; Emotes 542; Gift 478; Goals 414; Mog 350; Help 286 (all y8, 56x64) | Matches the brief's slots exactly. Gaps 8. |
| PP portrait | 401x720 | Row 1: Spin 321,8; Style 257,8. Row 2 (y94): Emotes 333, Gift 269, Goals 205, Mog 141, Help 77 | Matches. Hint line overlaps row 2 (#1). |
| Tablet (iPad Pro M5 13in, **portrait** 1032x1317, not the 1375x1032 landscape) | 1032x1317 | Spin 924,12 96x112; others 80x92 at 832, 740, 648, 556, 464, 372 | Wide layout, gap 12. 1375x1032 landscape not run; Daniel verified a wide desktop. |

All door hit boxes and art holders have `BackgroundTransparency = 1` (no plates). Press and hold not re-tested. **Nothing animates at rest:** sampled every GuiObject and UIScale under `Doors` twice, 1 s apart, after 2 s of rest: 0 changes. Stub: `Frame`, `Active = false`. Text sizes under `Doors`: 16, 20, 32/36 (emoji), and the 14 px Goals fallback (#7).

### Text census

| Surface and device | Words seen | Budget | Verdict |
|---|---|---|---|
| HUD at rest PL, all 7 doors | Spin!, Style, Emotes, Goals, Mog + Sprint = 6 | 6 | Pass |
| HUD at rest PP | same 6 | 6 | Pass |
| HUD at rest tablet | same 6 (Sprint shows on touch tablets) | 6 | Pass |
| HUD first session (no Goals or Gift) | 4 + Sprint = 5 (no Help word yet, known gap) | 6 | Pass, but Help has no word |
| First 20 s, with first-hint line | 6 + "Try Snake! Follow the arrow." (5) = 11 | 6 on HUD, 6 per banner | Over, see #4 |
| Welcome toast | 11 | 6 | Major, #4 |
| Hold or hover label | 2 ("Prize wheels", "Daily gift") | 3 | Pass (not shown live; clicks blocked) |

### Immersion (screenshots taken with emoji placeholders)

- **PL, 0 tickets:** doors in a row top-right under the world billboard; every door is a glyph with a cream outlined word; Spin! is the largest with an almost invisible ring; gold stub top-left with 0. Clear of the toast and first-hint line.
- **PL, 50 tickets:** ring all Good and a green tick on the wheel; clearly different from the empty state, readable at a glance. This is the best moment on the HUD.
- **PL with tournament card:** the banner sits well below the doors and covers the middle of the scene; no overlap.
- **PP, gift ready and Goals unlocked:** two rows; red "!" on Goals and Gift stand out and sit on the art's top-right as intended; the hint line cuts across the second row (#1).
- **Tablet portrait:** doors read as a tidy row with larger words; the huge 3D "Snack Bar · Lounge · Sky Climb" sign sits right beneath and fights for attention; emoji at 56 px look like clip-art.
- **Cover-the-words:** wheel, shirt, dancer, gift, clipboard, crown and "?" are recognisable even as emoji, so 6 of 7 pass; the crown only suggests "Mog" with the word.
- **Hero visual:** the Spin! wheel with its ring. What moves: only the badge pop and chase on an event, plus the hop. Nothing at rest (measured).
- **Does it look like a top Roblox game?** No, not with emoji. Layout, spacing, words, hierarchy and badges are now at that level. Material is not: no baked outline, no gloss, no foot shadow, three different emoji styles side by side.

**What the real art must carry** (so the bar is met when the PNGs land):
1. One illustration style and one lighting direction across all eight stickers; a thick dark Outline edge (about 10 px at 128, so 3 px at 40) so the shape survives over the lit world signs.
2. Full colour that tells doors apart at a glance: Pink wheel, Sky shirt, Coral dancer, Violet gift, Good clipboard with empty cream boxes (ticks align to x 0.41, y 0.42/0.57/0.71), Cyan crown, cream "?" coin. No gold.
3. A visible foot shadow and a top highlight baked in, since there is no plate to give depth.
4. The "?" and gift must be unmistakable at 40 px, as they carry no word (Help has none on a phone yet).
5. The `plus` as a chunky cream sticker, and white silhouettes for disabled and press states.
Until then the Visual-appeal score in the brief (2 with placeholders) is the honest number.

### Brief and criteria

| Item | Status |
|---|---|
| `DoorLayout` slots (PL, PP, wide); hit box sizes; 8 / 12 gaps | Met (measured) |
| Door words exactly Spin!, Style, Emotes, Goals, Mog; none under 16; `TextFits` | Met. "Emotes" fits, so the 60-wide fallback is not needed |
| No plates (hit box and art holder transparent) | Met |
| Stub not a button, `Active = false`; "+" only if `shopOffered()` | Met |
| "+" 44x48 at (188,12) | Met (seen at 188,12 44x48 on PP; hidden without inventory) |
| Press 0.88, BrickPop, hit box fixed | Met in code, not observed |
| Hold 0.5 s shows the name and does not open | Daniel verified |
| Spin! ring 6 lit at 30, all Good plus tick at 50, chase once | Met (6 at 30; Good plus tick at 50). Chase seen only in code |
| Gift "!" and hop; cooldown | "!" seen; hop and cooldown in code (`Doors.attention`) |
| Style count badge, clears on open | Not met (no count badges) |
| Hidden in game and with a menu open; drop-in; reduced motion | Met in code (`Doors.setVisible`); not run live |
| Chip and toasts do not overlap doors | Met for toast and banner; **not met for the first-hint line on PP** (#1) |
| Instance count under `Doors` at rest at most 60 | Not met, 108 (#6) |
| Mog lock, Emotes seated disabled, loading spinner | Not met (#2) |
| Tablet `38/50` count tag | Not met (#3) |
| Cover-the-words, 6 of 7 | Met (6 of 7, with emoji) |
| First-session Help word, gamepad group, Tix arrow and toast, count badges, "+" hold label | Known gaps, not built |

### Ranked fixes

1. **Upload the sticker PNGs (ICON1).** Biggest single gain, and the gate for Daniel's bar.
2. **Fix #1:** re-place FirstHint (and the banner) when doors change. Also a good moment to add `Doors.changed`.
3. **Cut the welcome toast and keep the hint at most 6 words (#4).**
4. **Build the missing states (#2, #3):** Mog lock, Emotes seated disabled, Style and Emotes count badges, loading spinner, tablet count tag. Or cut them from the brief.
5. **Make the empty ring visible (#5).**
6. **Make badges lazy to reach the 60-instance budget (#6).**
7. **First-session Help word, gamepad selection, Tix arrow** (known gaps).
8. **Decide toast and banner geometry (#8) and rename the instances (#9).**

### Checked on
Part 1: `Door.luau`, `Doors.luau`, `DoorLayout.luau`, the Doors block of `Config.luau`, door code in `Main.client`, `Quests` and `Gift`, `FirstHint`, `Tournament`, against `hud-doors.md`. Part 2 (Studio, Edit and playtest, Rojo live): PL 750x381 and PP 401x778 on iPhone 17 Pro, tablet iPad Pro M5 13in in portrait (1032x1317), with screenshots of each. DevCommands used: `resetProfile`, `tickets` (+30, -50), `quest`, `gift ready`, `tournament open`, and a `Notice` remote fire. Not tested: tablet 1375x1032 landscape, real hover, press, hold and drop-in (the simulator blocks input), reduced motion, gamepad, the first Spin!-ready teach, Gift hop timing. Studio left stopped, simulator reset with `StopSimulationAsync()` and orientation LandscapeLeft. The Studio lock was not touched.
