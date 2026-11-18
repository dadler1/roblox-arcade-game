## UI brief: Bumper cars ride HUD (R-0044)
Card: bumper-cars (game-designer spec: free-roll rink, 6 cars, no tickets, aura or rewards) · Trends brief: not read (`docs/trends/ui-designer.md` was not in the task's read list; no trend changed this design; recommend `market-researcher` only if the PO wants it checked) · Mockup: `docs/ui/bumper-cars.html` (19 frames, `data-frame` marks for `scripts/mockjudge/run.mjs`) · Audit: NOT RUN (this session had no shell; every rule is checked by arithmetic below, the PO must run `node scripts/mockjudge/run.mjs docs/ui/bumper-cars.html`).

**Lessons applied (by date):** 2026-11-03 HUD "neighbours are one set" (sibling table, Exit is the same 112x44 quiet button as the battle Leave); 2026-11-02 "overlap audit on every state" (layout map, no-overlap table); 2026-11-02 negative space (spacing section); 2026-11-03 "every optional widget has an exit" (the Exit control is the ride's exit; hint and toast are exceptions with reasons); 2026-11-04 door/label wording ("Exit", "Drive a bumper car" say what they do); 2026-11-12 world-scene rule (light overlay on the live 3D view, no drawn stand-in figures, no arcade retro look: this is a venue ride, window-family sticker style).

**Player goal & moment** — A 9 to 15 year old walked up to a bay, pressed "Drive a bumper car" and is now seated. In the next 10 seconds they want to drive, bump friends and know how to get out. The world is the show; the UI must stay out of it: one small Exit, one picture on the first ride, nothing else. No counter, score, timer or bump count (a counter invites ramming).

**Trend & benchmark** — Patterns (the mechanic, not the game). Ratings: H = cited source, M = several consistent observations, L = hypothesis. No web search was run in this session, so all three are **L, a hypothesis for the PO to confirm**.
| Pattern best-in-class mobile and Roblox rides use | Rating | What it does well | What ours does better |
| --- | --- | --- | --- |
| A single always-visible "get out" button, same place whatever the ride, plus an engine key (jump) | L | Nobody is ever trapped; muscle memory | Ours also shows the key or the B glyph for the active input, and the label says "Exit" (not an icon-only door) |
| A one-time control picture that fades by itself | L | Teaches without a tutorial; no reading | Ours is wordless (stick, WASD, arrows, RT/LT shown as the real shapes), changes with the active input type, shows once per session and never nags |
| Vehicle HUDs that show speed, score, lap | L | Feels like a game | We deliberately do not: Daniel chose a free ride, and a bump counter makes players ram. Fun comes from the world (lamps, cars, other players) |
Reference patterns (`docs/ui/references/README.md`): window-family sticker button for Exit (candy button: lip, rim, gloss, outlined type, press pop); the compact top-slot banner rule for the hint and toast (about 60 to 96 px, below the doors row, never mid-screen); "information lives in the world first" for the lamps. (The README's eight patterns were not re-read this session; if the PO wants the numbers cited, map Exit to the candy-button pattern and the hint to the compact banner pattern.)

**Sibling table** — HUD surface during a ride (ticket stub, doors row, Roblox top bar and engine controls stay as they are; the mockup draws them as the real sticker doors, gold stub, thumbstick and jump button, as a layer).
| Element | Size WxH (phone / tablet at UI scale 1.25 / desktop) | Label and baseline | Icon | Corner and outline | Source |
| --- | --- | --- | --- | --- | --- |
| Ticket stub (existing) | 136x44 at (12,12) on a phone, 170x55 on a tablet (the built counter; this brief first assumed 168x48) | none | ticket | stub | `docs/ui/hud-doors.md` |
| Doors row (existing) | Spin! 68x78 / 96x112; others 56x64 / 80x92, right-aligned at y 8 (PP row 2 at y 94) | one word, one baseline | sticker | none | `docs/ui/hud-doors.md` |
| Battle Leave (sibling, not on screen with the ride) | 112x44 | "Leave" 20 | 24 | radius 16, 3 px outline | `docs/ui/aura-timing-clash-overlay.md` |
| **Exit (new)** | **112x44 on touch, keyboard and gamepad (112 everywhere: the earlier 128 for the keyboard is dropped, AC10 says 112) / 140x55 tablet touch / same as phone on desktop** | "Exit" 20, FredokaOne, outlined, centred in the box | `exit` 24 (touch), keycap "X" 34x34 (keyboard), B disc 28 (gamepad) | radius 16, 3 px outline, quiet face `#4A3A7A` | new |
| Hint card (new, first ride only) | 80 high (banner rule); on a phone held sideways 128 touch, 188 gamepad, 174 keyboard (WASD only); elsewhere 164 touch, 236 gamepad, 308 keyboard (WASD and arrows); x1.25 on a tablet with touch. Built numbers: `Config.BumperCars.HintLook`, summed by `BumperHudLayout.hint` | none (wordless; key letters only) | stick 72, caps 34, car 64 | radius 16, 3 px outline, Lime 28 percent inner line, 1 px Cyan glow | new |
| Set-down toast (new) | about 280x48 (x1.25 on tablet) | one line, 20 | car 32x28 | pill 999, same outline and glow as the hint | new |
Differences and why: Exit is the same height and role as Leave (44, quiet, radius 16) so the two never look like different families; it stays 112 wide on keyboard because the single-letter "X" keycap (34) fits beside the label like the 28 px B disc. It is quiet (violet) not red, because red is for closing a panel and coral is "go"; leaving a ride is a calm "other" action. Exit sits 8 below the ticket stub (the stub's bottom edge is Exit's top edge minus 8) in the same left column, so it reads as part of that cluster. The hint and toast use the same card family and the same slot, so they never appear together (hint is first ride only; toast only after a set-down).

**Numbers that must hold** (the reviewer turns these into checks; build them in a pure `BumperHudLayout` module in `src/shared` so a Lune spec can assert them)
1. Exit is at least 44 px high and wide on every device, exactly 44 high at UI scale 1 (55 at tablet scale 1.25); width 112 on every input; text 20 px; one word.
2. Exit left edge 12 px from the safe area; top = ticket stub bottom + 8 (y 64 on a phone held sideways, y 75 on a tablet; y 156 on a phone held upright, below the second door row's bottom 148 + 8); never within 24 px of the engine thumbstick (140 px circle, 24 px margin, bottom-left) or jump button (88 px circle, 24 px margin, bottom-right): on PL the gap is 47 px, on PP over 340 px.
3. Hint card: horizontally centred on the screen within 1 px on every device and input (Daniel, 2026-11-18: "Centre the hints"), top = doors-row bottom + 8 (y 84 on a phone held sideways, 216 held upright, 116 tablet), 80 high, 4.0 s on screen (`Config.BumperCars.HintSeconds`), shown once per session, never while a toast is up.
4. Toast: one line, at most 6 words, 48 high, same slot as the hint (top = doors-row bottom + 8; held upright y 156 because no Exit is up), 3 s, no X. On a phone held sideways it cannot be centred (300 wide, the Goals and Gift column stands at x 200 to 272 from y 131): it sits 8 px right of that column, x 280 to 580, its centre 55 px right of the screen's (Daniel allowed this, 2026-11-18).
5. All text 16 px or more (caps 16, "X" 16, B 16, RT/LT 16, Exit 20, toast 20); all gaps 4, 8, 12, 16 or 24; no element overlaps another.
6. Nothing in the HUD flashes; the only loop is the stick knob nudge (2 s cycle, 0.5 Hz) while the hint is up; nothing animates when idle.
7. Words visible while driving: 1 (Exit; 2 on keyboard counting the "X" keycap). Hint: 0 words (key letters only). Toast: 5 words.

**Layout** (design px; usable height = screen minus the 58 px Roblox top bar; `ScreenGui.IgnoreGuiInset = false`, `ScreenInsets = CoreUISafeInsets` so side notches are respected)
- Phone landscape 750x381 (323 usable, the binding layout): Exit at (12,64) under the ticket stub (the Earned-today bar and the Aura chip are hidden while riding and return on exit: Daniel, 2026-11-18); hint slot centred at y 84 (under the doors row, which ends at y 76); touch: engine thumbstick x 24..164, y 159..299, jump button x 638..726, y 211..299.
- Phone portrait 401x778 (720 usable): Exit at (12,156) below doors row 2 (ends y 148); hint at y 216; toast at y 156.
- Tablet 1375x1032 (974 usable, scale 1.25): Exit 140x55 at (12,75); hint at y 116 (doors end y 108).
- Desktop 1280x720: as phone landscape, doors shifted to the right edge.
- One primary action: Exit (the ride is otherwise driving, which uses the engine controls).

**Layout map** (every region by construction: a `UIListLayout` is not needed, the three regions are independent anchored frames)
| Region | Anchor | Size | Parent | Min gap | Built with |
| --- | --- | --- | --- | --- | --- |
| Exit button | top-left, position (12, stub bottom + 8) | 112x44 / 128x44 / 140x55 | `RideHud` ScreenGui | 8 to the stub | `UI.chunkyButton` (quiet) with a `UIListLayout` row (glyph, word) centred, `UIPadding` 12 |
| Hint card | top-centre `AnchorPoint (0.5,0)`, `Position (0.5, 0, 0, slotTop)` | auto width, 96 high | `RideHud` | 8 below the doors row | `UI.make` frame, `UIListLayout` horizontal centred, gap 16, `UIPadding` 12; key grid is a `UIGridLayout` 34 px cells, gap 4 |
| Toast | same slot | auto width, 48 high | `RideHud` | 8 | `UI.toast`-style pill, `UIListLayout` gap 8, padding 16 |
Intended overlaps: none among HUD elements. The HUD sits over the live 3D view and the engine's own controls are never covered (declared layer `IntendedOverlap = "live 3D view"` is not needed: the view is not a GuiObject). No-overlap check (state x device, arithmetic):
| State | PL | PP | Tablet | Desktop |
| --- | --- | --- | --- | --- |
| driving | Exit x 12..124, y 68..112; stub ends y 60 (gap 8); stick top y 159 (gap 47): pass | Exit y 166..210; doors row 2 ends 158 (gap 8); stick top y 556: pass | Exit y 68..123; stub ends 60; stick far below: pass | pass |
| first-ride hint | hint touch x 284..466, y 94..190; Help door x 286..342 ends y 72 (gap 22); stick x ends 164 (gap 120); Exit right 124 (gap 160): pass. keyboard hint x 202..548: stick gap 38, jump x 638 (gap 90): pass | hint y 226..322 vs Exit bottom 210 (gap 16): pass | hint y 132 vs doors end 124 (gap 8): pass | pass |
| exiting | same box as driving, dimmed: pass | pass | pass | pass |
| toast | slot y 94..142, Exit absent: pass | y 166..214: pass | y 132..192: pass | pass |

**Spacing and centring** — Margin 12 from the left safe edge; 8 between the stub and Exit; 8 between the doors row and the hint or toast; 16 between the items in the hint, 4 between key caps, 8 between glyph and word. Exit content (glyph + word) is centred in its box (touch 70 of 112 px content, keyboard 102 of 128, gamepad 74 of 112), hint content centred in the card (flex centre), the card centred on the screen (x centre equals W/2 within 1 px; keyboard hint on 750 is 202..548, centre 375). Nothing was cut for balance; the toast has no icon-only version.

**States**
| State | Looks like |
| --- | --- |
| hidden | Not seated: no ride HUD at all (the bay's world prompt reads "Drive a bumper car") |
| first-ride hint | Exit plus the hint card (stick or WASD and arrows or stick and RT/LT, then the car); gone after 4 s |
| driving | Exit only |
| exiting | Exit pressed: pop 0.94 over 0.08 s, then dimmed face `#3A2F5C` until the seat clears (at most 0.5 s), never disabled with no reason; the whole HUD is removed on unseat |
| set-down toast | Exit gone; one line toast 3 s: idle "Parked up. Hop back in!"; three strikes "Car back in its bay." |
| error | None to show: leaving a seat cannot fail; if the server rejects, Exit simply returns to default |
| locked, empty, loading | n/a (free ride, no shop, no list) |

**Dismissal** — Exit is the control that dismisses the ride, and it is its own labelled exit (not a corner X: a "close X" on a driving HUD would be mistaken for closing a menu). Exceptions with reasons: the hint card clears itself in 4 s and has no action; the toast clears itself in 3 s with no action (both per the 4-second-notice rule in `hangout-ui-style`). Jump (Space, touch jump, gamepad A), the X key and gamepad B also exit; Jump is the engine's, not extra UI.

**Feedback map**
| Trigger | Visual | Sound (`Sfx`) | Motion and timing | Reduced motion |
| --- | --- | --- | --- | --- |
| Press Exit | press pop 0.94, then dimmed busy face | `BrickPop` (existing) | 0.08 s down, 0.1 s back, within 0.1 s of the tap | no scale; face colour change only |
| Seated, first ride | hint card pops in | none (the world carries the sound) | pop 0.25 s `Back` `Out`, knob nudges 2 s loop, fade 0.2 s at 4 s | card appears and disappears, knob still |
| Set down | toast fades in | none (neutral, never `Denied`, nothing that sounds like blame) | fade 0.15 s, hold 3 s, fade 0.2 s | no fade |
| Unseated by Exit or Jump | HUD removed | none | instant | same |
Nothing flashes above 3 Hz (the knob cycle is 0.5 Hz); world lamps (not HUD) slow blink at 1 Hz at most.

**Reward moment** — none (free ride by design).

**Copy** (exact strings)
- Exit button: `Exit`; keycap `X` (keyboard), `B` (gamepad).
- Hint card: no words; key letters W A S D and RT LT on drawn caps; arrows are drawn triangles.
- Toast (idle release, 60 s without movement): `Parked up. Hop back in!` (5 words, neutral, tells them what to do next).
- Toast (three strikes, server put the car back): `Car back in its bay.` (5 words, states what happened, never says "you broke" or "too many").
- World prompt (not HUD): `Drive a bumper car`.
- Sound/ARIA names: Exit `aria-label="Exit"`.

**Text budget**
| Surface (state) | Words visible | Limit | Replaced by a picture |
| --- | --- | --- | --- |
| Driving, touch or gamepad | 1 (Exit) | 1 word per control | exit glyph, B disc |
| Driving, keyboard | 2 (Exit, X) | HUD at rest: one word | the keycap is the key's own picture |
| First-ride hint | 0 words, 2 to 10 key letters | no sentence | the whole control scheme as drawn stick, caps, car |
| Toast | 5 | 6 | car icon |

**Immersion** — Hero visual: the control picture on the first ride (a drawn thumbstick or real key shapes beside the Lime bumper car, in sticker outlines). The world carries everything else: bay lamp lit = free car, dark = taken, slow blink at 1 Hz at most = car coming home; those are world cues for the build, not HUD. The HUD moves only on an event (press pop, hint pop). Cover-the-words: you still see "drive with this, leave with this". Arcade materials: candy button lip and gloss, ink outline, Lime rink identity line, a 1 px Cyan glow only (never a fill), no Gold, no cream.

**Checks**
- Accessibility: tap 44 px or more (Exit 44, tablet 55); text 16 px or more; contrast: label white with a dark outline on `#4A3A7A` (more than 7:1), cap letters `#F4EFFF` on `#3A2D63` (about 9:1), RT `#0B0914` on Lime (15.1), B white on `#C92F48` (5.5); colour is never the only signal (words, letters and shapes); every animation has a reduced-motion version; no chat, no social cue lives in the HUD; nothing flashes above 3 Hz.
- Ethics (`player-motivation`): no rewards, no loss framing, no countdown, no counters; the toast never blames. Pass.
- Usability U1-U12: U1 pass (Exit says what it does, the picture shows the controls); U2 pass (Exit is the one action); U3 pass (labelled, B and X shown); U4 pass (44 px, 8 px or more apart, Exit is in the top-left corner clear of the thumbstick and jump zones); U5 pass (nothing under the safe area, nothing covers the engine controls); U6 pass (press pop within 0.1 s); U7 pass (all states above); U8 pass (Jump, X, B and Exit all leave); U9 pass (5 words max); U10 n/a; U11 pass (nothing costs anything); U12 n/a (leaving is free and instantly reversible by pressing the prompt again).
- Look and feel S1-S8: S1 tokens only (see New tokens); S2 `UI.chunkyButton` quiet; S3 matches `docs/ui/aura-timing-clash-overlay.md` Leave (112x44) and the HUD stub; S4 no default Roblox look, no emoji; S5 neon trim (Lime line, Cyan hairline); S6 shared language (`BrickPop`, press pop, reduced motion); S7 contrast above; S8 candy button polish.
- Mockup audit: not run (no shell). Self-check by arithmetic: M1 none overlap (table above); M2 content centred by flex; M3 nothing cut (widest hint 346 on 750); M4 smallest text 16; M5 smallest tap 44 (Exit); M6 contrast above; M7 gaps 4, 8, 16 only (and 12 padding); M8 world layer is 100 percent of the frame.

**Quality score** (1 to 5): 1 Clarity 5 · 2 Feedback 4 · 3 Reward moments 4 (none by design, justified) · 4 Visual appeal and consistency 4 · 5 Motivation without manipulation 5 · 6 Mobile and access 5 · 7 Polish and cost 5 (3 small frames, no idle motion) · 8 Immersion 4 (HUD is minimal, the world cues carry it) · 9 Text load 5 · 10 Fun and delight 4 (candy button, pictogram with a nudging stick and a cute Lime car). Nothing under 4. Why a 10-year-old taps it: it is a satisfying chunky button with a door symbol that gets them out of the car and straight back to the next one.

**New tokens/components** (the main session adds them; none inline)
- `DrawnIcons` kinds: `exit` (door with an arrow out, 20 grid, outlined), `car` (top-down bumper car: white bumper ring, Lime body, dark windscreen, rear pole), `stick` (thumbstick ring, four arrows, Lime knob); these three are drawn in the mockup.
- `Config.BumperCars`: `HintSeconds = 4`, `ToastSeconds = 3`, `ExitWidth = 112`, `ExitHeight = 44`, `HintHeight = 80`, `HintLook` (roomy and compact), `ToastHeight = 48`, `Margin = 12`, `SlotGap = 8`, `StickMargin = 24`.
- `src/shared/BumperHudLayout.luau` (pure): exit position, hint slot top per device, clearance to the engine controls, so `tests/specs/bumperhudlayout.spec.luau` asserts numbers 1 to 4.
- `UI` helpers: a keycap (`UI.keyCap(parent, text)`), and the hint/toast card reuse `UI.make`. `Sfx`: no new sound.

**Acceptance criteria**
- [ ] Exit is 44 px or more in both axes at 750x381, 401x778, 1375x1032 and shows the key (keyboard), the B disc (gamepad) or the exit icon (touch); one word; text 20 px.
- [ ] Exit never overlaps the stub, doors, thumbstick or jump button; PL gap to the thumbstick is 47 px or more.
- [ ] On the first ride of a session the hint for the active input type shows for 4 s (3.8 to 4.2) then disappears; it never shows again that session.
- [ ] Toast shows the exact copy for each set-down reason for 3 s; no counter, score, timer or bump count is ever on screen.
- [ ] Exit works the same on touch, keyboard and gamepad (press, release, Jump, X, B all unseat within 0.5 s).
- [ ] Reduced motion turns every tween off; nothing flashes above 3 Hz; nothing animates when idle.
- [ ] `node scripts/mockjudge/run.mjs docs/ui/bumper-cars.html` exits 0 (the PO runs it; not run here).

**Mockup** — `docs/ui/bumper-cars.html`. Frames (19, all 1:1): pl-touch-driving, pl-touch-hint, pl-keyboard-hint, pl-gamepad-hint, pl-keyboard-driving, pl-gamepad-driving, pl-touch-exiting, pl-toast-idle, pl-toast-strikes, pp-touch-hint, pp-touch-driving, pp-toast-idle, t-touch-hint, t-touch-driving, t-toast-strikes, d-keyboard-hint, d-keyboard-driving, d-gamepad-hint, d-toast-idle.

**Design review lens and token plan** — Colour: Ink `#0B0914`, Quiet violet `#4A3A7A`, Lime `#50FF8C` (rink identity), Red `#C92F48` (B disc), Cyan `#3CE6FF` as a 1 px glow only. Type: FredokaOne 20 with a dark outline for the word, 16 bold for key letters. Layout: one corner control, one centred slot. Principle: the world is the hero and the HUD is a quiet tool; the one memorable piece is the control picture. Critique against the plan: the mockup keeps Lime in one place (inner line, knob, car, RT) and Cyan only as the hairline; one change, the busy state dims the face rather than scaling it so it never drops under 44 px.

**Built-HUD notes (2026-11-18)** The numbers above were updated to the built HUD (counter 136x44, y 64 / 156 / 75 for Exit, hint 80 high and centred on every device, Exit 112 on every input). The Earned-today bar and the Aura chip wait while riding (decided). The mockup's hint pictures keep their drawn sizes; its frame positions were updated to the same numbers.

**Open questions for Daniel / the main session**
1. Does the ticket stub stay on screen during a ride? This design assumes yes (Exit sits under it). If the doors row is hidden while seated, Exit could move to the top-right.
2. Keyboard exit key: decided, X (Daniel, 2026-11-13: never Space, it is the jump key; Esc opens the Roblox menu). The mockup shows an "X" keycap.
3. The benchmark is L only; run `market-researcher` for H/M ratings if needed.
