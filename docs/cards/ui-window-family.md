# Card pack: One window family and drawn icons
Slug: ui-window-family · Trends brief: not checked (UI polish ticket, no trend dependency) · Date: 2026-11-07
Requirements: R-0037
Lane: UI · Product lane: ui · Risk: normal

Ticket T4 of 8 from `docs/reviews/ui-review-2026-11-07.md` (findings UI-13, UI-18, UI-24, UI-25, UI-27, UI-41). Nothing here touches `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema`, `Net` or payouts, so Risk is normal. Recommended order in the report: T1, T2, T3, then T5, T4, T6.

## Requirements covered
Copied from `docs/product/ledger.json` (the ledger entry, status `clarified`, `verbatim: false`; `python scripts/ledger.py show R-0037` could not be run here, so the JSON was read directly).

| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0037 | "T4: one window family and drawn icons (UI-13, 18, 24, 25, 27, 41) \| Daniel: I'd like you to do a thorough UI/UX review of each screen in the game and compile a report of the quality of the game's UI from an artistic perspective. Identify overlapping elements, objects that aren't centered, and anything other criteria used to judge UI/UX and anything that's wrong and document them thoroughly. Then, let me approve the report before you go and make appropriate fixes." Source: chat 2026-11-07; Daniel approved the whole report ("Approve all, ticket fixes"). | **C1** "Menus, Quests, Gift and Aura Battles use one window title and frame style, and Done, Leave, Back and Again buttons are one chunky button family (including the venue Results card) with a lit face centred on the button". Check: "ui-reviewer R1, R2, R7 on the contact sheet of all four windows plus Results; a mockup approved by Daniel first". **C2** "Snack item art, Quests goal icons, the 'Wheels' arrow and the ticket glyph in Buy buttons are drawn icons, not emoji or text glyphs". Check: "Grep of src/client for the emoji and glyph strings returns none; ui-reviewer R3". |

## Preferences and lessons applied
Brief slice from `docs/product/preferences/ui.md` (lines 5 to 16, pasted):

- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Arcade game UI is retro (Daniel, 2026-11-04).** Applies to the arcade shell only. This ticket is the venue and menus (`hangout-ui-style`), which "keep `hangout-ui-style` until Daniel says otherwise". The Results card is the venue card, not the shell; it joins the venue button family and is not restyled to pixel art (see Decision 3).
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail, games share one art system, battle screen one decision per state; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.

Lessons (by date and quote; `docs/quality-lessons.md`): 2026-11-02 "elements overlapping in weird and unpredictable ways" (the no-overlap table below and `overlap-audit.luau` on every state); 2026-11-02 "buttons must meet the polish of top Roblox games" (one chunky family, pop and sound); 2026-11-02 negative-space pass and "frame contrasts with its fill" (neon trim in the window colour against the dark fill); 2026-11-04 "tick, plus and cross are stickers" (drawn icons carry a chunky dark outline); 2026-11-03 "every optional widget needs an exit button" (the one `UI.closeButton`). Design lens (`docs/design-review-lens.md`): see the Design section, "Design review lens".

## Design update of 2026-11-08 (judge v2 and Daniel's decisions; supersedes the numbers below)
The mockup `docs/ui/ui-window-family.html` was rendered, fixed and judged with judge v2 on 2026-11-08 (`docs/reviews/ui-window-family-judge-v2.md`; protocol `docs/product/judge-v2.md`; earlier old-judge log `docs/reviews/ui-window-family-mockup-judge.md`). **Where this pack's numbers and the mockup differ, the mockup and the 'Pack changes needed' table at the end of the judge v2 log win** (16 px text, 44 px taps, the 9 px or 4/8/12/16/24 gap scale, labelled buttons). The measured audit (M1 to M8) passes on every frame; the judged lines and the questions that remain are listed in the log under 'gap to the anchor'. Questions in this pack's Verdict that Daniel has not answered are answered by the mockup's choice (the recommended option); he may change them when he looks at the mockup.
Decisions by Daniel, chat 2026-11-08:
- **One window family (judge line H11).** Every window (Menus, Quests, Gift, Aura Battles, Shop, Snack Bar, How to Play, Results) uses the same frame, outline weight and gloss as the wheel reveal; the window's identity colour appears only on its title tab and one key button.
- **Aura Battles wording (replaces the old copy):** section `Watch the fight` (was `Battle camera`); the camera button cycles `Auto` / `Cinematic` / `Still shots` / `My camera` (was `Auto (Full)`, Full, Calm, Off; the modes keep their meaning: Cinematic is Full, Still shots is Calm, My camera is Off, Auto follows Reduced Motion); hint `Cinematic swoops the camera. Still shots cut between pictures. My camera: you stay in control.` (the code is in `src/client/Mog.luau` around the `Battle camera` section).
- **Results card:** match the windows: lime title tab with the game name and the red X, in the window family (supersedes the pack's decision 3).
- Copy the mockup added for labelled buttons stays unless Daniel drops it: `Go`, `Done`, `ON`/`OFF`, `Need 6 tickets`, `Claimed`, the Results win state.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-07 (mockup written but NOT rendered or looked at by the designer, see Verdict 6) |
| Mockup scored by a judge, then approved by Daniel in chat (record date and decisions) | [ ] PO step: `docs/product/preferences/process.md` says a judge scores mockups before Daniel sees them; not run here |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-08 (designs approved in chat: "Approve, start T4"; mockups judged with judge v2, Daniel's decisions in the Design update section) |
| Built (commit hash) | [x] ad47b2e (2026-11-08, builder `ui-window-family`; build note `docs/reviews/ui-window-family-build.md`) |
| Code review (docs/reviews/ui-window-family-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (docs/reviews/ui-window-family-ui.md) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/client/UI.luau`: new `UI.window(parent, name, maxSize, opts)` (moved out of `Menus.window`); `UI.chunkyButton` rim and shine fix; `UI.icon` returns a drawn icon for `ticket`, `star`, `trophy`, `play`.
- `src/client/Menus.luau` (`window` becomes a thin call to `UI.window`; Back and Wheels buttons; Buy buttons; spin cost text), `Quests.luau`, `Gift.luau`, `Mog.luau` (Aura Battles `MogMenu` panel), `Results.luau`.
- `src/client/DrawnIcons.luau`: new kinds `play`, `trophy`, `fries`, `corn`, `pizza`, `pretzel`, `cup` (`star`, `ticket`, `left`, `back` exist); add them to `DrawnIcons.Kinds`.
- `src/client/Icons.luau`: the `ticket`, `star`, `trophy`, `play` glyph entries point at the drawn kinds.
- `src/shared/Snacks.luau`: `icon` field changes from an emoji to a drawn-kind name.
- `src/shared/WindowLayout.luau` (new, pure numbers like `CloseLayout`; check `git ls-files` for the name first) and `src/shared/Config.luau` (`Config.UIKit.Window`, results button rects if they live there; shared file, claim it).
- Specs: new `tests/specs/windowlayout.spec.luau`; edit `menulayout.spec.luau`, `quests.spec.luau`, `gift.spec.luau`, `drawnicons.spec.luau`, and the Results layout spec if one asserts the old rects.
- Claims needed: all of the above; `Config.luau`, `Icons.luau` and spec files are shared with other cards (T1 to T8), so claim narrowly and commit once.

## Findings and root causes (from the screenshots and the code)
| Finding | What the screenshot shows | Cause in code |
|---|---|---|
| UI-24 | Menus: coloured tilted title tab and neon trim. Quests ("Daily goals"), Gift ("Daily gift"), Aura Battles: plain gold or white left title, thin dark frame (`750x381-quests`, `-gift`, `-aura-menu`) | `Menus.window` (line 56) builds the tab and uses `UI.cabinetPanel`; `Quests` and `Gift` use `UI.panel` and `Mog` uses `UI.panel(gui, "MogMenu", ...)` with their own title labels |
| UI-27 | "Claim +5" and "Wheels": the lit face starts mid-button, the left part is a darker band (`750x381-gift`, `-reveal`) | `UI.chunkyButton` puts the inner rim at `Position -6,-2` and size `1,12` inside the button's `UIPadding`. With an icon the left padding grows by `iconPx + 6` (about 32 px), so the rim and the Shine strip shift right by that amount and the face looks offset. Centre them on the button, not the padded box |
| UI-13 | "Done" is bare grey text; "← Wheels" is a text arrow on a misaligned face (`750x381-reveal`) | Done is role `quiet` (flat, no face); Back in How to Play (`Menus.luau:1279`) and Wheels use a typed `←` |
| UI-41 | Results card: coral pill "Again", ghost text "Leave" (`750x381-results-card`) | `Results.luau:243`: Leave is `quiet` |
| UI-18 | Emoji snack art and a `🎟` glyph inside Buy buttons (`750x381-snack`) | `Snacks.luau` `icon = "🍟"` and so on; `Menus.luau:1192` `Buy · %d 🎟`; spin button lines 402 and 404 |
| UI-25 | Goal icons are a text play triangle, a star glyph and a trophy emoji (`750x381-quests`) | `Icons.luau` glyph entries `play`, `star`, `trophy`; `Quests.luau:654` `text = "▶"` |

## Design

### The window spec (one family, five surfaces)
Built once as `UI.window` and used by Menus (all windows: Wheels, Shop, Emotes, Style, Snack Bar, How to Play), Quests, Gift and Aura Battles. Tokens already exist; nothing new is invented except the per-window title colour.

| Part | Spec |
|---|---|
| Panel | `UI.cabinetPanel` as today: Ink to Panel gradient, 3 px `Outline` stroke, radius 16, neon trim 2 px in the window colour. Content inset 12 px. Blocks taps behind it |
| Title | Tilted tab (-2 degrees), 38 px high, 16 px side padding, radius 12, 3 px `Outline` stroke, gradient of the window colour, title 26 px white with a 3 px dark outline (FredokaOne). Tab at `x = 2, y = 4` of the content box. One line, never wraps; if the tab would end less than 8 px before the right cluster the title shrinks to 22, never below |
| Close | The one `UI.closeButton`: red cap, 44 px, drawn X, at the content's top-right corner (`inset = 0`). Same position in all four windows |
| Body | Starts 52 px under the content top. Window width is `min(maxW, screenW - 16)`; height is `min(maxH, usableH - 16)`; centred in the usable area (usable height is screen height minus the 58 px top bar; 323 px on 750x381) |
| Right header cluster | Close only. The Wheels window also shows the ticket pill left of Close (8 px gap) and keeps it only when tab, 8 px, pill and Close fit the content width; otherwise the pill moves to the first line of the body (decision in the 401x778 row below) |
| Window colours | Menus keep their place colours (`UI.PlaceColors`, Shop `Primary`, Emotes `Orange`, help `Purple`). New: Quests `Accent` (gold), Gift `Pink` (the palette's Magenta), Aura Battles `Purple` (Decision 2) |

### The button spec (one chunky family)
`UI.chunkyButton` is the family. Done, Leave, Back, Again, Claim, Wheels, Buy, Swap and every other window button use it; no ghost text buttons remain in the venue.

| Role | Used for | Face | Notes |
|---|---|---|---|
| primary (coral) | Again, Done, Claim, Buy, Spin. One per screen or one per row group | `UI.Colors.Primary` | Buy buttons repeat per row (a list of equal actions, as today) |
| secondary (violet) | Leave, Back, Wheels, Swap a goal, camera mode | `UI.Colors.Secondary` | Leave and Back are real buttons with a face, never `quiet` |
| destructive | unchanged | Badge | asks first |
| quiet | removed for Done, Leave and Back. Stays only for dismiss links inside long lists | none | decision 4 |

| State | Look |
|---|---|
| default | dark 3 px outline, 2 px inner rim 4 px inside it, top-light gradient with a lip band on the bottom 26 percent, 4 px shine along the top edge |
| pressed | scale 0.94 over 0.08 s, gradient lip band grows (existing `candyBand(true)`), `BrickPop` sound |
| disabled | face and words at 50 percent transparency, taps ignored (`UI.setButtonState`) |
| loading | spinner glyph replaced by a drawn spinner (Icons.spinner is also a text glyph: list under Outstanding items if left) |

The lit face is the whole button. Icon plus words are one group, centred together. The fix: the rim frame and the Shine strip are placed from the button's real padding (`rim.Position = -padLeft + 4`, width `1, padLeft + padRight - 8`; shine centred on the button, not the padded box), so the face has the same centre as the button for every combination of icon and text. Number that must hold: face centre minus button centre is 1 px or less on both axes for every chunky button.

### Drawn icons (all `DrawnIcons.draw`, chunky dark outline, no emoji, no glyph)
| Where | Icon kind | Size |
|---|---|---|
| Snack Bar item art (fries, nachos, pizza, pretzel, cola) | `fries`, `corn`, `pizza`, `pretzel`, `cup` (new) | 34 px in a 44 px tile |
| Quests goal icons: play 2 different games, run points, aura battle | `play`, `star`, `trophy` | 26 px in a 40 px tile |
| Quests Go button | `play` | 22 px in a 44 px button |
| Wheels and Back arrow | `left` | 26 px (22 px in a 44 px button) |
| Ticket in Buy, Spin cost, Claim, reward chips ("3", "+5", "30") | `ticket` | 22 px in 44 px buttons, 18 px in chips, 26 px in 52 px buttons |

### Per-device layout
The Results card is the existing venue card and keeps its own frame (neon trim in the result colour); only its buttons join the family.

| Device (usable) | Window width x height | What changes |
|---|---|---|
| 750x381 (750x323) | Quests 640x307, Gift 640x307, Aura 480x307, Wheels 560x307, Snack 560x307, Results 500x250 | Quests two columns (rows left, goal-days card 190 px right). Gift one row of seven tiles. Wheels: disc left (about 231 px), card and buttons right. Snack shows three rows and scrolls |
| 401x778 (401x720) | width 385 for all; Quests 385x600, Gift 385x380, Aura 385x560, Wheels 385x640 | Quests stacks (rows, then goal-days card, Swap, note). Gift grid 4 plus 3 (day 7 spans two columns). Wheels stacked: disc 240, card, buttons. Buttons in the Results card are 2 x 170 + 12 |
| 1375x1032 | Quests 640x600, Gift 640x380, Aura 480x560, Wheels 560x640, Snack 560x600, Results 500x250 | Same layouts as phone, centred, with more negative space; window sizes are the existing maxima (the tablet scale-up is ticket T5 / R-0038, out of scope) |
| 1032x1375 | as 1375x1032 | as above |

### The numbers that must hold (checked in Studio by `measure-ui.luau` and in the mockup by its own check line)
| Number | Value |
|---|---|
| Tap targets (buttons, close, toggles, Go) | 44 x 44 px or larger on every device; 8 px or more between neighbours |
| Text | 16 px or larger everywhere; titles 26 px (22 when shrunk); buttons 20 to 26 px |
| Close X | 44 px, top-right of the content box, same offset in all windows |
| Face centre versus button centre | 1 px or less (x and y) |
| Icon centre versus its tile centre | 1 px or less |
| Gap between title tab and the right cluster | 8 px or more |
| Window margin to screen edge | 8 px or more (width) and the window inside the usable area (height) |
| Body content versus panel padding | 12 px or more on all sides, nothing clipped |

### No-overlap table (each pair: no rectangle intersection, 8 px gap or more unless "contained")
| Surface | Pairs that must not intersect |
|---|---|
| All five windows | title tab / Close; Close / body content; body content / panel edge |
| Wheels | tab / ticket pill / Close (401x778: pill moves to the body when tab + 8 + pill 112 + 8 + Close 44 exceeds the 361 px content width); wheel disc / pet card; Done / Wheels buttons (12 px gap); buttons / panel bottom |
| Quests | goal row / goal row (8 px); icon tile / title text; progress bar / count; reward chip / Go button; right column / left column (12 px); Swap / note |
| Gift | day tile / day tile (8 px); Claim / tiles (12 px); note / Claim |
| Aura Battles | toggle row / toggle row; toggle / row text; heading / camera button; scrollbar / row (rows end 8 px before it) |
| Snack Bar | item tile / name; name / Buy; Buy / scrollbar; intro line / first row |
| How to Play | text block / Back; Back / panel bottom |
| Results | card title lines / ticket stub; stub / 50/50 chip; stub row / buttons; Again / Leave (12 px gap); buttons / card bottom (12 px); card / the ticket pill and joystick in the HUD (card inside the usable area) |

Every state is covered (empty, loading, claimed, disabled), not just the default one: Quests all done (tick state), Gift claimed (tile ticked, Claim disabled), Aura with battles on, Snack with a disabled Buy (not enough tickets), Results win and loss (Again plus Leave) and Done-only.

### Design review lens (`docs/design-review-lens.md`)
Purpose: tell the player in one glance which window they are in and which button does what. Tone: cartoon arcade, one chunky vocabulary. Differentiator: the tilted outlined title tab in each window's own colour, with the same red X. Composition: title top-left, close top-right, body centred with 12 px padding, the one coral button where the thumb lands. Execution risks: the neon trim in Gold on Quests reads close to the coin gold (decision 2); the rendered mockup has not been looked at (Verdict 6).

## Mockup
`docs/ui/ui-window-family.html`: pick a surface (Wheels, Quests, Gift, Aura Battles, Snack Bar, How to Play, Results) and a device (the four above). It draws the window family, the button family and every icon as inline SVG (drawn, no glyphs), and runs the same checks as the table on the rendered boxes (overlap, taps under 44 px, outside the window), printed under the buttons. Colours were read from the review screenshots, not from the palette file, and the font is a stand-in for FredokaOne. NOT RENDERED OR VIEWED by its author: this session had no browser or screenshot tool, only file tools. The PO must open it (the Browser pane opened it when written), fix anything that shows a red check line, then run the judge step.

## Acceptance criteria
Each is tagged and mapped to R-0037. C1 covers A1 to A6; C2 covers A7 to A11; A12 and A13 cover the gates.
- [ ] **A1** [ui] [C1] Menus (Wheels, Shop, Emotes, Style, Snack Bar, How to Play), Quests, Gift and Aura Battles all come from `UI.window`: same tilted title tab (38 px, 26 px type), same neon-trim frame, same 44 px red Close at the same offset. No window builds its own title label or frame.
- [ ] **A2** [ui] [C1] Window colours: Quests gold, Gift magenta, Aura Battles purple (or the choice in Decision 2); each contrasts with its fill.
- [ ] **A3** [ui] [C1] Done, Leave, Back, Again, Wheels and Claim are `UI.chunkyButton` with a face (roles per the button table); none is a flat ghost text, and no venue button uses role `quiet` for these four.
- [ ] **A4** [ui] [C1] The venue Results card shows Again (primary) beside Leave (secondary), or Done (primary) alone, same size and gap, centred under the content, bottom margin 12 px; the card's pop-in and 2 s settle behaviour is unchanged.
- [ ] **A5** [ui] [C1] On every chunky button, with or without icon, the lit face (rim, shine, gradient) is centred on the button: centre offset 1 px or less on both axes, measured per device. Regression guard: a spec that fails on the old `-6,-2` rim.
- [ ] **A6** [ui] [C1] No overlap, clipping or off-screen element in any of the five surfaces on 750x381, 401x778, 1375x1032 and 1032x1375, in every state listed above (`overlap-audit.luau`, 0 findings); all taps 44 px or larger; all text 16 px or larger.
- [ ] **A7** [spec] [C2] Snack item art in the Snack Bar is drawn by `DrawnIcons` (`fries`, `corn`, `pizza`, `pretzel`, `cup`); `Snacks.luau` holds no emoji.
- [ ] **A8** [ui] [C2] Quests goal icons (play, star, trophy) and the Go button are drawn icons.
- [ ] **A9** [ui] [C2] The "Wheels" and "Back" arrows are the drawn `left` icon, inside the button's centred icon-plus-words group.
- [ ] **A10** [ui] [C2] The ticket in every Buy button, the Spin cost, Claim, reward chips and the "from goals" line is the drawn `ticket` icon; the text is the number only.
- [ ] **A11** [spec] [C2] `grep` of `src/client` and `src/shared/Snacks.luau` for the emoji and glyph strings below returns no match: 🎟 ⭐ 🏆 ▶ ← → ✓ 🍟 🌽 🍕 🥨 🥤 (✓ in "+3 ✓" becomes the drawn `tick`; see Decision 5 for toasts and the server `Announce`).
- [ ] **A12** [ui] [C1] A mockup was scored by a judge and approved by Daniel in chat before the build (PO step); the built windows match it on the compare images (R1 and R2).
- [ ] **A13** [spec] [C1] No regression: `scripts/check.sh` green; existing menu, quests, gift, results, drawn-icons and close-button specs pass; reduced-motion and the press pop still work.

## Test plan
Layers per `docs/testing.md` for Lane UI and Risk normal: L0, L1, L2 where a service changes (none does), L4 on the device matrix. No Studio use by this pack; the verifier lane takes the Studio lock for the L4 rows.

| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 one window family | L1 | `lune run tests/run windowlayout` (new: every window opens through `UI.window`; title 38 px, Close 44 px, same offset; table of window names) | `docs/reviews/ui-window-family-ui.md` | todo |
| A1, A2 on screen | L4 | `ui-reviewer` R1, R2, R7 on the contact sheet of the four windows plus Results on three devices | `docs/reviews/ui-window-family-ui.md` and `docs/reviews/ui-window-family/` | todo |
| A3 button family | L1 | `lune run tests/run menulayout`, `quests`, `gift` (new asserts: Done, Leave, Back, Again, Wheels, Claim use `chunkyButton` and no role `quiet`) | `docs/reviews/ui-window-family-code.md` | todo |
| A4 Results buttons | L1 | `lune run tests/run results` (or the spec that holds the Results rects): equal size, 12 px gap, centred, 12 px bottom margin | `docs/reviews/ui-window-family-code.md` | todo |
| A4 on screen | L4 | `ui-reviewer` R1, R2, R7 on `750x381-results-card` and `401x778-results-card` | `docs/reviews/ui-window-family-ui.md` | todo |
| A5 centred lit face | L1 | `lune run tests/run uikit` (new case: rim and shine geometry for padding with and without icon; mutation guard against the `-6,-2` rim) | `docs/reviews/ui-window-family-code.md` | todo |
| A5 measured | L4 | `scripts/studio/measure-ui.luau` per device: face centre minus button centre, 1 px or less | `docs/reviews/ui-window-family/measure-*.json` | todo |
| A6 no overlap, taps, text | L4 | `scripts/studio/overlap-audit.luau` per surface, per state, on 750x381, 401x778, 1375x1032, 1032x1375 (0 findings); `measure-ui.luau` for taps and text | `docs/reviews/ui-window-family/overlap-*.json` | todo |
| A6 no overlap, pure part | L1 | `lune run tests/run windowlayout` (title tab plus cluster fit, window sizes inside usable area per device, pill moves under 420 px) | `docs/reviews/ui-window-family-code.md` | todo |
| A7 snack art drawn | L1 | `lune run tests/run drawnicons` (every `Snacks` icon is in `DrawnIcons.Kinds`; each kind draws a non-empty frame) | `docs/reviews/ui-window-family-code.md` | todo |
| A8 Quests icons | L1 | `lune run tests/run quests` (goal icon kinds are drawn kinds) | `docs/reviews/ui-window-family-code.md` | todo |
| A8 to A10 on screen | L4 | `ui-reviewer` R3 on `750x381-quests`, `-snack`, `-reveal`, `-gift` and the tablet shots | `docs/reviews/ui-window-family-ui.md` | todo |
| A9, A10 centring of icon plus words | L4 | `measure-ui.luau`: icon-plus-words group centre minus button centre, 1 px or less | `docs/reviews/ui-window-family/measure-*.json` | todo |
| A11 no glyphs left | L0 | `Grep` of `src/client` and `src/shared/Snacks.luau` for the strings in A11; also a spec `drawnicons` case "no emoji in client text" | `docs/reviews/ui-window-family-code.md` | todo |
| A12 mockup approved and matched | process | judge score file and Daniel's chat approval recorded in Status; mockup render compared with the build by `ui-reviewer` | `docs/ui/ui-window-family.html`, `docs/reviews/ui-window-family-ui.md` | todo |
| A13 no regression | L0 | `scripts/check.sh` (in the commit hook) | commit hook output | todo |

## Hand-off
- Done: ad47b2e: `UI.window` + `UI.titleTab` (one frame, tilted tab in the window colour, red Close) for Menus, Quests, Gift and Aura Battles; Results header row (lime tab, red X) and equal Again/Leave; chunky face centred (`WindowLayout.rim`/`shine`/`iconLeft`); drawn icons for snack art, goal icons, arrows, ticket and tick; Aura camera wording; 21 mutations killed (build note).
- Unverified: all Studio rows (A5 measured, A6 overlap audit on instances, A12 compare against the mockup); real `TextBounds` behaviour of the title shrink and the icon-plus-words group; Buy/Go on a 401 px phone. Deviations from the mockup are listed in the build note (Wheels plate kept, Quests/Aura layouts not re-flowed to the mockup).
- Files held: none, released
- Next session needs: `docs/cards/ui-window-family.md`, `docs/ui/ui-window-family.html`, `docs/reviews/ui-review-2026-11-07.md`
- Outstanding items: see the build note's list (Wheels plate on `UI.window`, Quests and Aura mockup layouts, drawn flame/gift/lock, spinner glyph, Mog cards). Earlier candidates:  ( candidates: the text spinner glyph in `UI.setButtonState`, toast `🏆` from `TournamentService` Announce, the venue text signs with `←`/`→` arrows in `Venue.luau:649` (world signs, not UI, out of scope))

## Verdict
**Needs decisions.** The design is complete and consistent with the review, but a judge and Daniel have not seen the mockup, and the author could not render it.

The 3 things Daniel most needs to know:
1. The "lit face starts mid-button" look has one root cause: the button's inner rim and shine are placed inside the button's padding, so any icon (a typed arrow, a ticket) pushes them right. One fix in `UI.chunkyButton` repairs Claim, Wheels, Back and every Buy button at once.
2. The window family is not a new style: it is the Menus title tab and neon frame (the one Daniel saw and did not flag) applied to Quests, Gift and Aura Battles, so those three change most.
3. Snack art needs five new drawn icons (fries, nachos, pizza, pretzel, cup) and goal icons need two (play, trophy). That is the bulk of the work after the window; they are drawn in code and can be swapped for uploaded art later.

Open decisions for Daniel (numbered):
1. Reveal screen buttons: Done as the primary (coral) and Wheels as a secondary (violet, drawn left arrow)? Recommended: yes, the player is finishing, and Spin stays the one coral action on the doors. The alternative keeps Wheels coral and makes Done violet.
2. Window colours: Quests gold, Gift magenta, Aura Battles purple? Recommended: yes; gold on Quests may read close to the ticket gold, so the tab uses a deeper gold and the trim stays thin.
3. The Results card: keep the neon-green rounded frame and change only its buttons (recommended, as it is a venue card), or restyle it to the arcade stepped-corner pixel shell (finding UI-41 mentions that shell)? Restyling would be a larger ticket.
4. Retire the `quiet` (ghost) role for Done, Leave and Back, and keep it only for in-list dismiss links? Recommended: yes.
5. Scope of "no glyphs": include the reward numbers on Quests chips (`🎟 3`), Gift tiles, the `✓` in "+3 ✓", and `⭐ YOUR GOALS` (recommended, so the grep in A11 is clean), and leave toast glyphs from the server `Announce` (`🏆`) and the signs in the world for a follow-up card?
6. The mockup was written without a browser or screenshot tool. Process step for the PO before Daniel looks: open `docs/ui/ui-window-family.html` (all seven surfaces on four devices; a red line under the buttons means a geometry fault), fix it, then run the judge per `docs/product/preferences/process.md`. Do not take the numbers in this pack as measured until the rendered check line is green.
