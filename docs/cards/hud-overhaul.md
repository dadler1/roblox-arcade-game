# Card pack: HUD and menu overhaul (HUD1-HUD6)
Slug: hud-overhaul · Trends brief: current (review by 2026-12-31) · Date: 2026-11-01
Lane: UI
Risk: normal (HUD1, HUD2, HUD3, HUD5, HUD6 are client-only). HUD4 becomes **high** if Daniel chooses the additive `today` field on the `TournamentState` reward payload (server, reward path).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [ ] HUD1 approved 2026-11-01 ("sounds good" to building the menu column fix first); HUD2-HUD6 and the open questions below are not answered yet |
| Built | [ ] HUD1 built 2026-11-01 (HudLayout, Config.Hud, the dock in Main.client). **KIT2 built 2026-11-02** (`UIArcade.luau`, `ArcadeKit.luau`, `UIKitGallery.luau`, `DevCommands("uikit")`, `arcadekit.spec`; `Menus.playSpin` draws its wheel with `UI.wheelArt`; `Menus.window` is unchanged until HUD5/HUD6 restyle each menu). Measured in the gallery in Studio: `arcadeButton` 8 instances, `ticketStub` 14, `mascot` 12, `wheelArt` basic/epic/super at 88/116/160 px 25/29/36, a cabinet panel without a title 12 and a titled panel with marquee, Close and body 51 (67 with the ticket stub). **Criterion change:** the empty-`cabinetPanel` budget of 40 becomes 60 for a titled panel without a ticket stub, to match the design's "60 per panel" row; the 12 marquee bulbs cost 25 instances alone. HUD2-HUD7 not built. **HUD3a-v2 (sticker doors) built 2026-11-02**, code and UI reviews done (`docs/reviews/hud-overhaul-doors-code.md`, `-doors-ui.md`); sticker PNGs not uploaded yet. **HUD3b (results card, ticket fly) built 2026-11-02**, checked in Studio on desktop and phone landscape (stubs fly at 0.6 s, counter lands 1.0 s, card 194-587 wide, 7 words, hero 26%), code review fixes applied; portrait, loss, reduced motion and a real two-player result not checked |
| Code review (docs/reviews/hud-overhaul-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] HUD1 checked in Studio 2026-11-01 at phone landscape (2x2 grid of 46 px cells at 12/66 x 72/126, no scale, gaps 8, Spin! pink), phone portrait (56 px column, bottom edge 190 above the bottom) and tablet (148x52 captioned, 18 px text), and each of the four buttons opened its menu on a click; icons not yet checked on a real phone |
| Economy checked after build, if Economy lane | n/a (no reward, price or payout change) |
| Playtested, if player-facing | [ ] |

Build order = stage number. Each stage is its own card and its own commit. **Build HUD1 first.** UI files: `docs/ui/hud-overhaul.md` and `docs/ui/hud-overhaul.html`.

## Decisions (Daniel, 2026-11-01, asked in chat)
Pass 1 (HUD1-HUD6) was rejected as too text-heavy and not immersive; the stricter `ui-designer` bar (Immersion and Text load must reach 4) and the second pass in `docs/ui/hud-overhaul.md` replace it. Approved: **the revised build order** KIT2, HUD3a, HUD3b, HUD4, HUD5, HUD6a, HUD6b, HUD7, with ICON1 and COPY1 alongside; **C1** (results card 16 px right on phone landscape), **C2** (tournament card 160 px tall), **C3** (hide the HUD in menu mode on phones, ticket pill in menu titles, panels block taps); **D1** neon trim is allowed for walkable places as well as game identities (the style guide is updated); **D2** policy fine print is exempt from the 20-word budget; **D3** odds as a coloured bar plus a legend with the same names and exact numbers; **D4** the reveal's main button is "Wear"; **D5** the Spin! meter is a 10-bulb ring that fills with earned tickets only; **D6** the Customize mirror camera; **D7** Claude makes the ~50 white PNG icons and Daniel uploads them to the group (emoji fallbacks stay until then); **D8** adopt Tix, the ticket mascot (never on a purchase); **D9** the tournament copy changes (podium icons, the seat caption once, the Duels-off caption dropped, "Next one soon!"); **D10** the tablet caption for How to Play is "Help". Earlier answers stand: HUD1 approved and built (432e9a1); the Spin! bar counts earned tickets only.

## Decisions (Daniel, 2026-11-02, asked in chat): the HUD doors
After the `ui-reviewer` found HUD3a's icon-only discs unimpressive and unlabelled (`docs/reviews/hud-overhaul-kit-hud3a-ui.md`) and Daniel set the bar "top Roblox games, never a prototype", the `ui-designer` wrote `docs/ui/hud-doors.md` and `.html`. Approved: **Direction A, prize-counter stickers** (no tiles, plates or discs; each door is a filled, outlined sticker of the thing with one outlined word under it); **5 persistent words** (Spin!, Style, Emotes, Goals, Mog), Gift and Help icon-only with Help's word for a player's first 2 sessions, every door naming itself on hover or a press-and-hold that cancels the tap; the HUD text rule becomes "no sentences, one word per door, at most 6 words"; **ICON1 makes the 7 doors and the "+" as full-colour sticker PNGs plus a white silhouette each**, with the new sticker-only colours Violet #9A7BFF (Gift), Sky #4DB8FF (Style) and Coral #FF7A59 (Emotes); **Spin! celebrates once when a spin is ready and never pulses**, Gift and Goals may hop 3 times at most once per 120 s; phone portrait uses **two right-aligned rows**; the tournament chip moves under the doors (y 94 on PL) and toasts move under the ticket readout (the C2 check is re-measured); the Spin! meter counts **earned tickets only** (a Lune spec and the code change from "spendable"); door order from the corner: Spin!, Style, Emotes, Gift, Goals, Mog, Help; the ticket stub is a plain readout with a separate "+" for the shop; "Customize" is "Style" on the HUD; the guide gains the 6-word rule, hops only on an event and no plates on the HUD, and the new `Badge` red #C8323C. **HUD3a as first built (ticket stub with tear-off, round dock, ring of 5 px bulbs) is superseded and was not committed;** the rebuild is card HUD3a-v2. Daniel's wider instruction: move away from tile-based buttons in general, in the HUD and wherever else it is appropriate (HUD5 to HUD7 apply it to menus and panels).

## Acceptance criteria
Devices: PL = phone landscape 750x381 (323 usable), PP = phone portrait 401x778, T = tablet 1375x1032. Measure with `scripts/studio/measure-ui.luau`. [spec] from game-designer, [ui] from ui-designer.

**HUD1 menu dock (build first)**
- [spec] PL: four buttons >=44 px each side (46x46), >=8 px apart, inside x 12-112, y 72-172; none above y 0 or below y 173; no overlap with ticket counter (y 12-60), Goals, Mog, FirstHint (x 135-615, y 70-122) or toast lane (x 115-635); `MenuColumn` has no UIScale (or scale 1).
- [spec] PL: each button opens its menu in one tap and does not start the thumbstick.
- [spec] PP: four 56 px icon buttons in one column x 12-68, bottom edge 190 above the safe-area bottom; top edge >=8 px below y 180; tournament card left edge (x 88) >=8 px right of the column.
- [spec] T: four 148x52 buttons, captions 16-18 px, none clipped, bottom edge 190 above the safe-area bottom.
- [spec] All: reduced motion means no scale on hover/press; rotating re-lays out with no stale positions; Spin! pulse still plays once for 2.5 s when a spin becomes affordable; no inline `Color3.fromRGB` in dock code.
- [ui] PL: Spin! (12,72), Customize (66,72), Emotes (12,126), How to Play (66,126), each 46x46 +-1 px; icon >=24 px; no caption.
- [ui] PP: four 56x56 cells top to bottom Spin!, Customize, Emotes, How to Play; icon >=28 px; no caption.
- [ui] T: four 148x52 cells with icon and caption; "How to Play" on one line at >=16 px.
- [ui] All: pressed scale shows next frame and `BrickPop` plays (<=0.1 s); menu visible <=0.15 s after `Activated`; with reduced motion no UIScale under `MenuColumn` changes.
- [ui] All: Spin! stroke is `UI.Colors.Pink`, background not Accent; no `Heartbeat`/`RenderStepped` connection when no pulse is playing.
- [ui] Rotating PL -> PP -> PL re-lays out within one frame; no instance growth after 5 rotations.

**HUD2 visibility rules**
- [spec] Lune `hud-rules.spec` covers every mode x flag combination and that `HudRules.dock` has 4 entries with unique ids and orders.
- [spec] PL: while a results card is up, only the ticket counter of the HUD row is visible; all return when it closes.
- [spec] PL/PP/T: Goals panel open then mog accepted: panel hidden during the cutscene, only `MogHud` and toasts enabled; after Leave the previous surfaces return.
- [spec] All: sitting at a game hides every surface in the game row, standing restores them, no flicker over 5 sit-stand cycles; tournament banner hidden while any menu is open and back after.
- [ui] Cutscene: only `MogHud` and `Toasts` enabled; on PL the MogHud row is inside x 400-750, y 0-60.
- [ui] PL/PP (if C3 approved): with a menu open no HUD element is visible; on T they stay and do not intersect the panel.
- [ui] PL (if C1 approved): results card left edge incl. stroke >=8 px right of the counter (card left >=191).

**HUD3 tap and reward feedback**
- [spec] All: after a paid match the counter counts up over 0.4 s and "+N" shows under 1 s; with reduced motion the number jumps and "+N" shows with no movement.
- [spec] All: snack buy or spin changes the number with no pop, no "+N", no sound.
- [spec] Spin bar fills to spinnable/cost; restricted test profile with only bought tickets shows an empty bar.
- [spec] No `boostBadge` remains; `scripts/check.sh` passes.
- [ui] All: "+N" pill inside x 12-188, y 40-72, text >=18 px in Good on Panel, destroyed <=0.9 s after it appears.
- [ui] All: counter reaches the new value 0.4 +-0.05 s after a gain; reduced motion: same frame, pill does not move.
- [ui] Spin bar 34x6 on PL, 40x6 on PP, 70x6 plus "N / 50" at >=16 px on T; >=6 px inside the button edges; fill = fraction x track +-1 px.
- [ui] After a results card closes the bar animates old to new over 0.4 s (instant with reduced motion).

**HUD4 tournament chip**
- [spec] All: every button and the chip body >=44 px on the short side, >=8 px between targets.
- [spec] PL: chip inside x 360-738, y 12-64; card bottom at y 175 or above (see C2); no overlap with ticket counter, Goals, Mog or dock; nothing in the bottom 150 px.
- [spec] PP: chip y 128-180, card y 128-342; card left edge >=8 px right of the dock column (x 68).
- [spec] T: chip and card >=8 px clear of a centred 520 px toast.
- [spec] All: hidden per HUD2 table and back afterwards; "didn't start" and champion chips work with chat disabled; chip <=30 instances, card <=50; no instance growth over 5 card/chip cycles and 3 tournaments; timer loop runs only during sign-up.
- [ui] All: no toast (40, 56, 64 px or the "All done" card) ever intersects the card, chip or reward card.
- [ui] PL: a plain toast during sign-up turns the card into the chip within 0.15 s; chip still re-expands on tap.
- [ui] PP: a quest goal-done toast hides the chip while up; chip back <=0.2 s after it leaves.
- [ui] PL (if C2 approved): card and reward card end at y 172 or above.

**HUD5 menus on the kit, part A (frame, wheels, prizes, reveal, shop)**
- [spec] PL: each of the five screens fits 323 px; every button >=44 px, every text >=16 px; Spin on Prizes stays pinned and visible.
- [spec] PP: one column, no clipped labels. T: panels capped and centred.
- [spec] All: odds strings, rounding note, "Coming soon" behaviour and shop footer byte-identical; no link from a wheel to the shop; restricted profiles still see no "+" chip and no shop.
- [spec] Code: `window`, `openWheels`, `openPrizes`, `playSpin`, `openShop` contain no `UI.button(` and no `Color3.fromRGB`; no pop with reduced motion.
- [ui] All: Close 44x44, Back 96x44, every Spin and Buy >=44 tall; PP title "Super Epic Wheel: prizes & odds" >=16 px (2 lines allowed).
- [ui] All: odds lines, rounding note, refund line and shop footer render at exactly 16 px (TextScaled off), no clipping; text diff vs `main` empty.
- [ui] PL: wheel rows 116 tall with Spin (primary) and Prizes & odds (secondary) 44 each; pinned Spin on Prizes fully inside the 323 px safe area.
- [ui] PP: wheel rows stack (name, odds, then Prizes & odds and Spin side by side, 44 tall); rounding note and refunds at the end.
- [ui] Shop: no Accent element; Buy buttons 48 tall; pending purchase shows the kit loading state.
- [ui] All menus open with a 0.15 s pop (instant with reduced motion); no instance growth after 10 open/close cycles.

**HUD6 menus on the kit, part B (customize, emotes, snack bar, how to play)**
- [spec] PL: each of the four menus fits 323 px, every button >=44 px, text >=16 px, emote grid >=2 columns.
- [spec] PP: one-column lists, no clipped game names. T: panels capped and centred.
- [spec] All: fresh profile sees empty states and "See prizes" opens the Prize Wheels list; seated at a game, Emotes shows the disabled state; snack prices and buy flow unchanged.
- [spec] Code: the four functions have no `UI.button(` and no `Color3.fromRGB`; no pops with reduced motion.
- [ui] Empty Customize and Emotes show an icon, the line and "See prizes" (44 tall).
- [ui] Emotes seated: "Stand up to dance" strip visible; every cell `Active = false` at 50% transparency.
- [ui] Snack Bar: Buy buttons 48 tall, secondary role; text >=16 px; can't-afford note Muted, not Bad.
- [ui] How to Play: one column on PP, no clipped name; each cell rim is the game's identity colour (WoodRim for board games); guide Back 44 tall.

## Verdict
Needs decisions: the six-card plan is ready to approve once Daniel answers the questions below; HUD1 can be approved and built on its own now.
1. HUD1 is a blocker fix: on phone landscape Customize can't be reached today. It is small and client-only, so build it first.
2. The agents found layout collisions the spec had missed (C1-C3 below, plus the tournament chip x conflict); none block HUD1.
3. No reward, price or payout changes anywhere, so no economy run. The only server touch is the optional `today` field in HUD4.

## Daniel to approve
- [ ] Six cards HUD1-HUD6 in this order (recommended: yes).
- [ ] Icon-only dock on touch phones, not a 2-tap Menu sheet (recommended: icon-only).
- [ ] Tournament chip uses X2 numbers x 360-738, 378 wide, not 338/400 (recommended: yes).
- [ ] C1: results card on PL shifts right 16 px (`Config.Hud.ResultsShiftCompact = 16`, card x 191-591) so it does not cover the ticket counter (recommended: yes).
- [ ] C2: tournament card on PL is 160 px tall (ends y 172) so it stays out of the bottom 150 px (recommended: yes; alternative: relax criterion to ">=149 px clear").
- [ ] C3: hide the HUD in menu mode on compact/narrow screens, add a ticket pill to the Prize Wheels and Snack Bar title rows, make `UI.panel` `Active = true` (recommended: yes; this changes HUD2's table row "menu").
- [ ] HUD3 progress bar toward the Basic Wheel spin, earned tickets only, no shop link (recommended: approve; if not, it shows progress to the next cosmetic).
- [ ] HUD4 "Today 45 / 100" Flex line: add additive server field `today` (makes HUD4 Risk high) or hide the line for now (no agent recommendation; hiding is lower risk).
- [ ] C5: accept toasts starting 3 px from the dock on PL (recommended: accept; strict 8 px option: `ToastMaxWidthCompact = 500`, quest toasts at y 72 on compact).
- [ ] Mog session: cutscene toasts stay (as code) and the doc is fixed; docs/mog-cutscene.md line 7 contradicts line 68 about the Skip pill, so fix line 7.
- [ ] design.md changes below, once approved.

## Conflicts for Daniel
1. **Tournament chip x:** docs/ui/tournament-banner.md says 338-738 (assumes Mog ends x 308); code has Mog ending x 340; approved X2 card line 41 says 360, 378 wide. Proposal: X2 numbers.
2. **C1 (ui-designer):** PL results card (spec x 175-575) covers the counter's right 5 px and its stroke reaches x 172, just when the counter must show the gain. Proposal: shift 16 px.
3. **C2:** the 162 px PL tournament card ends y 174 but the bottom 150 px starts y 173. Proposal: 160 px card.
4. **C3:** HUD2's "menu: HUD visible" puts the HUD under the panel on phones, and taps pass through (panel not Active). Proposal above. This is a change to the game-designer's table.
5. **C4 (found):** on PP, the 64 px quest toast and 170 px "All done" card overlap the chip at y 128. Covered by the toast-yield rule (the tournament gives way to toasts); the spec did not list it.
6. **C6 (pre-existing defects, folded into HUD5/HUD6):** odds text scales to about 15 px (PL) and about 7 px (PP); PP Prizes title, rounding note and shop footer under 16 px; snack-bar Buy buttons 38 px tall.
7. **Toast lane rule (ui-designer, resolves the spec's open item):** the tournament gives way to toasts. PL: a plain toast turns the card into the chip; during the reward card the toast waits up to 1.1 s then the card closes; PP: tall quest toasts hide the chip until they leave; T: never triggers.
8. **Cutscene doc vs code:** docs/mog-cutscene.md line 141 says toasts hide, Config and code keep them (report receipts); line 7 vs line 68 on Skip. Left to the mog session.
9. Sprint-3 plan left HUD captions to R5; HUD1 settles them now (icon-only on touch).
10. Dock column order from `HudRules.dock` moves Spin! to the top on PP and T (it was at the bottom). Minor; confirm.

## Card spec
Verbatim from game-designer (it edited no files; the spec body below is as returned, formatting condensed only where tables were flattened).

### What is already built and what isn't (checked against `src/` and the git log)
| Item | Status |
|---|---|
| G1 kit (`chunkyButton`, `pill`, `icon`, `bezel`, `countdown`, `Config.UIKit`) | Built (`src/client/UI.luau`) |
| HUD row: ticket 12-180, Goals 188-236, Mog 244-340 | Built (`Main.client.luau` lines 128-194, `Quests.luau` line 1208) |
| Left menu column (`hudButton`, `fitColumn`) | Built but broken on phone landscape. Lines 59-122 use the old `UI.button` plus `bouncy()`, which ignores reduced motion. Captions are 12 px |
| Mog cutscene screen hiding (MC2-MC4) | Built. `MogCutscene.hideGuis` uses `Config.MogCutscene.HideGuis = {Hud, Tournament, FirstHint, Seat, Menus}`. `MogHud` shows Skip, Report and Leave |
| Tournament banner | Old version only. `Tournament.luau` is a centred card or pill at `BannerTop` 128. The redesign in `docs/ui/tournament-banner.md` (top-right chip, `ChipWidth`, `HudRowLeft`) is not built: those Config keys don't exist |
| G1-G4 | Cover game screens, not the `Menus.luau` menus. Menus still mostly on old `UI.button`: an "X" close button, a Back button 36 px tall, 15 px snack-bar text, inline `Color3.fromRGB` at lines 978-979 |
| Leftover "2x" boost badge on the ticket counter | Still in code (lines 164-176), although the boost was removed for launch |

### HUD1: Fix the menu dock on phone landscape (Label: UI)
**Summary.** On a phone in landscape, the four menu buttons become a 2x2 grid of 46 px icon buttons under the ticket counter. Today the column is scaled to 0.6 (38 px buttons): its top starts at y -35 and the next button overlaps the ticket counter. Phone portrait and tablet keep a column, rebuilt on the kit, so every touch target is 44 px or more and nothing scales.

**MDA.** Mechanic: four always-reachable buttons sized to the screen. Dynamic: phone players open Customize and Emotes and show off what they won. Aesthetic: expression, fellowship. Needs: autonomy, competence.

**Trend fit.** First-minute bounce (H); chat needs an age check: icon-only buttons and menu titles that name themselves.

**Decisions**
- Three layouts, chosen by the Hud ScreenGui's safe-area size (re-run on `ViewportSize` and `AbsoluteSize` change):
  - Compact (safe height < `Config.UIKit.CompactHeight` 500): 2x2 icon-only grid, 46 px cells, gap 8, top-left (12, 72): x 12-112, y 72-172. Row 1: Spin!, Customize. Row 2: Emotes, How to Play.
  - Narrow (width < `Config.Hud.NarrowWidth` 600, not compact; phone portrait): icon-only column, 56 px, gap 8, 248 tall, x 12-68, bottom edge 190 above the safe-area bottom (touch reserve, unchanged).
  - Wide (tablet and desktop): column of chunky buttons 148x52, icon plus caption (max 18, min 16). Bottom 190 above the safe-area bottom on touch, 12 with a mouse.
- Remove the `UIScale` from `fitColumn`: the layout changes, it never shrinks. Keep names `MenuColumn`, `CustomizeButton`, `EmotesButton`, `HowtoPlayButton`, `SpinButton`.
- Buttons move to `UI.chunkyButton` (secondary role): press pop, reduced motion, `MinTap`. Delete `bouncy()` from the dock.
- Spin! keeps its pink identity (`UI.Colors.Pink` outline, no inline RGB), never gold primary.
- Icons: add `customize`, `emote`, `wheel` glyphs to `Icons.luau`.
- Compact grid stays above the bottom 150 px (thumb zone).
- Open (Daniel): icon-only on touch OK, or one "Menu" button opening a 2x2 sheet (2 taps, closer to R5)? Recommend icon-only.

**Config.** New `Config.Hud`: `NarrowWidth = 600`, `CompactCell = 46`, `CompactTop = 72`, `CompactLeft = 12`, `NarrowCell = 56`, `WideSize = Vector2.new(148, 52)`, `Gap = 8`, `TouchBottomReserve = 190`, `MouseBottom = 12`. Reuses `UIKit.CompactHeight`. No reward or payout change.

**Metrics.** Share of new players reaching `FirstEquip` by platform, before vs after (if phone share stays low, try the 2-tap sheet). Time `FirstSpin` to `FirstEquip` (over 2 min on phones: add a one-time "Wear it" button on the reveal).

**Ethics check.** Touches the Spin! entry point. All seven pass: Spin! never gold primary or in a play-button spot, no shop link, opens the odds-first wheel list unchanged.

**Risk.** Client only: `Main.client.luau` (lines 59-122 and 178-181), `Icons.luau`, `Config.luau`. No Net remotes. `Tournament.luau`'s narrow offset (x 94) still clears the new 68 px column.

**How to test.** `scripts/check.sh`. No Lune spec unless the layout picker is extracted as pure `Hud.layoutFor(size)` (then spec three sizes). Studio: simulator at 750x381, 401x778, 1375x1032; `measure-ui.luau`; tap each button; reduced motion; rotate during play.

*Original request:* "(2) the left menu column ... the phone-landscape menu column fix first"

### HUD2: Decide HUD visibility in one rule table (Label: UI)
**Summary.** Four places decide what shows: `setHudVisible`, Quests' `busy()`, `Tournament`'s own checks and `MogCutscene.HideGuis`. Add one pure `HudRules` table (modes roam, menu, waiting, game, results, cutscene) that Main applies. Fixes two leaks: on phone landscape the results card (x 175-575, y 16-306) covers the Mog button; an open Goals panel survives a mog cutscene.

**MDA.** Mechanic: the HUD steps aside predictably. Dynamic: players know where the HUD is and that it comes back. Aesthetic: calm focus. Need: competence.

**Trend fit.** "Readable in 3 s on a screen recording"; prepares R5 without building it.

**Decisions**
- New `src/shared/HudRules.luau` (pure): `HudRules.visible(mode, flags)` returns `{ ticket, dock, goals, mog, tournament, firstHint, questPanel }`. Flags: `goalsUnlocked`, `tournamentActive`, `isContestant`. `HudRules.dock` lists dock entries as data (`id`, `icon`, `label`, `order`); R5 swaps the renderer and keeps the rules.
- Table (ticket / dock / goals / mog / tournament / firstHint):
  - roam: yes / yes / yes if unlocked / yes / yes / yes
  - menu: yes / yes / yes / yes / no / no (see C3: the ui-designer recommends hiding the HUD on compact and narrow screens)
  - waiting: yes / yes / yes / yes / chip only / no
  - game: all no
  - results: ticket yes (gain shows), rest no
  - cutscene (contestant): all no
- Quest toasts keep waiting as today. During a contestant's cutscene only `MogHud` and toasts stay and the quest panel closes. Spectators keep the roam HUD.
- Add "Quests" to `Config.MogCutscene.HideGuis`. Cutscene itself unchanged.

**Config.** `Config.MogCutscene.HideGuis` gains `"Quests"` (plus `Config.Hud.ResultsShiftCompact = 16` if C1 approved). No reward change.

**Metrics.** `MatchStarted` per session before vs after.

**Ethics check.** Not applicable.

**Risk.** Mostly client wiring (`Main.client.luau`, `Quests.luau`, `Tournament.luau`), one pure shared module, a Config list. No remotes. Regression risk: hide/restore order (hence the 5-cycle check).

**How to test.** `lune run tests/run hud`. Studio: `("seat","Snake_1")` then forfeit; `("mog","win")` with Goals open; `("tournament","go")` with a menu open; three devices.

*Original request:* "(5) how the HUD behaves around the mog cutscene ... and around the planned Hangout Phone ... without building the phone."

### HUD3: Make taps and ticket gains feel good (Label: UI)
**Summary.** Every HUD tap gets a press pop and a soft sound. Ticket gains count up with a short "+N"; spends change the number quietly. Spin! gets a fill bar showing progress toward the Basic Wheel. Reduced motion respected everywhere.

**MDA.** Mechanic: count-up, "+N", goal bar. Dynamic: see each match pay off and how close the next spin is. Aesthetic: reward plus competence.

**Trend fit.** First-minute bounce; chat age check (reward reads through number, colour, sound). No streak/daily-loop UI on purpose.

**Decisions**
- Count-up 0.4 s on gains (`Config.Hud.CountUpSeconds`). "+N" in `UI.Colors.Good`, under 1 s, never on spends, `Sfx Point` at low volume.
- Spends change the number with no pop and no sound.
- Tap sound `Sfx BrickPop` at `Config.Hud.TapVolume` on dock, Goals and Mog taps.
- Spin bar: fill = `min(State.spinnable(), Config.Wheels[1].cost) / cost` (`spinnable()` already counts only earned tickets for restricted players). "38 / 50" only in the wide layout (16 px). When full, the existing single 2.5 s pulse; no repeated pulse, no "almost there!" copy.
- Remove the dead "2x" boost badge.
- Open (Daniel): approve the goal-gradient bar toward a wheel spin (paid random item; fair because earned tickets only, no shop link, odds first)? If no, bar shows progress to the next cosmetic.

**Config.** `Config.Hud.CountUpSeconds = 0.4`, `GainFloatSeconds = 0.8`, `TapVolume = 0.3`. No payout, price or cap change.

**Metrics.** Time to `FirstSpin` and share reaching it; spins per player per day (over ~30% rise with no rise in matches: tone down); `CanAffordSpin` to `FirstSpin` gap.

**Ethics check.** All seven pass (no shop link, spends not celebrated, earned tickets where restricted, odds screen unchanged).

**Risk.** Client only: `Main.client.luau`, Config UI keys. Reads existing `State.spinnable()`.

**How to test.** `scripts/check.sh`. Studio: `("tickets", 30)` bar 60%; `("tickets", 20)` pulse once; buy a snack; reduced motion; measure "+N" on three devices.

*Original request:* "(4) engagement and feedback: tap feedback, reward moments, onboarding clarity, everything readable without chat"

### HUD4: Put the tournament chip in the HUD row (Label: UI)
**Summary.** Build the approved tournament banner redesign (`docs/ui/tournament-banner.md`): card at the top right, a 52 px chip that re-expands, and a reward card. On phone landscape it moves out of the middle of the 3D view (today y 128-288). Uses the X2 numbers so it does not collide with the Mog button.

**MDA.** Mechanic: sign-up card that shrinks to a chip plus step track. Dynamic: join with one tap, always know your bracket position. Aesthetic: challenge, fellowship. Needs: relatedness, competence.

**Trend fit.** Chat age check: cancelled and champion cues are chips, not chat lines. Mog theme with no looks-rating: placings positive only.

**Decisions**
- Build the brief as written with one fix: PL chip is x 360-738 (378 wide), not 338-738 (400). `HudRowLeft = 360`, `ChipWidth = 378`. Wide mode when `viewport.X - HudRowLeft >= ChipWidth`: 750 and 1375 pass, 401 doesn't.
- "Today 45 / 100" Flex line: server reward is only `{ place, flex, total, capped }` (`TournamentService.luau` line 389). Add one additive field `today` (no new remote, no reward change), or hide the line until a follow-up. Open (Daniel).
- Open (ui-designer): PL card (x 360-738, y 12-174) overlaps the toast lane (x 115-635, y 70-126). Resolved in the UI brief by the toast-yield rule.
- Out of scope, carried forward: whether a player who leaves mid-match should still earn semi-final Flex (`studio-checks-2026-11-01.md`).
- Split at the reward card (HUD4a chip and card, HUD4b reward card) if the build runs long.

**Config.** `Config.Tournament`: new `ChipHeight = 52`, `ChipWidth = 378`, `HudRowLeft = 360`, `NarrowCardInset = 100`, `CancelChipSeconds = 4`, `ChampionChipSeconds = 5`, `JoinTimeoutSeconds = 3`. `BannerTop = 128` stays (portrait only). Flex amounts unchanged.

**Metrics.** Share who see a sign-up card and join (under ~10%: test the pitch line); chip re-expand taps; join refusals per sign-up.

**Ethics check.** All seven pass (timer is for a free activity; losers never named; no tallies; champion chip silent).

**Risk.** Mostly client (`Tournament.luau`). Optional `today` field touches `TournamentService.luau` (additive payload on the existing `TournamentState` remote; code-reviewer checks it). No new remotes.

**How to test.** `lune run tests/run tournament` (extend if `today` added). Studio: `("tournament","go")` on three devices; join, leave, let a sign-up close empty; champion chip from a non-entrant; 5 card/chip cycles comparing instance counts.

*Original request:* "(1) the HUD row at the top ... and the planned tournament chip"

### HUD5: Move the wheel and shop menus onto the kit (Label: UI)
**Summary.** Shared menu frame, Prize Wheels, Prizes and odds, the spin reveal and the Shop move from old `UI.button` to the kit: chunky close button, Back at 44 px, role colours, no inline RGB, text 16 px or more. All odds, costs and shop footer text stay word for word (paid-random-item and purchase screens).

**MDA.** Same buttons and frames everywhere; learn controls once; a polished place they trust. Need: competence.

**Trend fit.** "Keep rewards honest; no countdown or loss framing around paid items".

**Decisions**
- `window()` (`Menus.luau` line 49): close button becomes `UI.chunkyButton` (quiet role, `Icons.close`, 44x44) instead of "X"; title `UI.Font`, 30 px max; every menu opens with `popIn` (instant with reduced motion).
- Wheels: Spin is primary only inside the wheel list, beside odds and cost. "Prizes and odds" secondary. "Coming soon" uses `UI.setButtonState("disabled")`.
- Prizes: Back becomes a 44 px chunky quiet button (80x36 today).
- Shop: both packs secondary, no badge, no primary. Footer text unchanged.
- Untouched: shop entry (only the ticket counter opens it); reveal's "Back to wheels" and "Done" stay, no respin.
- No new behaviour; layout changes for 44 px on landscape are in the UI brief.

**Config.** None. No reward, price or odds change.

**Metrics.** Prizes and odds opens per spin should not drop; shop opens per session before/after (a rise means the restyle made the shop louder: revert emphasis).

**Ethics check.** All seven pass (odds shown before every spin, empty rarity can't spin, `ArePaidRandomItemsRestricted` path untouched, buy buttons never in a Spin position). Run `roblox-policy-compliance` on the diff.

**Risk.** Client only (`Menus.luau`). `MarketplaceService` prompts and `GetShop`/`SpinWheel` unchanged. Policy screens, so code-reviewer diffs the copy strings.

**How to test.** `scripts/check.sh` (wheel odds specs). Studio: `("tickets", 500)` each wheel, Prizes, a spin; `("resetProfile")` shop hidden before first spin; three devices.

*Original request:* "(3) consistency of the menus in src/client/Menus.luau ..."

### HUD6: Move Customize, Emotes, Snack Bar and How to Play onto the kit (Label: UI)
**Summary.** The other four menus get the same kit treatment: chunky buttons, text 16 px or more, no inline RGB. Empty and blocked states get helpful buttons so a new player learns the next step without chat.

**MDA.** Clear empty states, one action each; a new player goes from an empty menu to the wheel list or a game. Aesthetic: expression, discovery. Needs: autonomy, competence.

**Trend fit.** Chat age check: emotes are the main no-chat social channel so Emotes must be obvious. First-minute bounce.

**Decisions**
- Customize: equip tile press uses the kit pop; empty state "Nothing yet. Play games to win tickets, then spin a prize wheel." with one secondary button "See prizes" opening the Prize Wheels list (odds first; never the shop, never a beam).
- Emotes: chunky buttons with rarity outline; empty state same "See prizes"; seated state shows "Stand up to dance" with buttons disabled (today only a toast).
- Snack bar: text 15 to 16 px or more; lines 978-979 inline RGB become `UI.Colors` tokens; affordable snacks secondary (not gold). Prices unchanged.
- How to Play: game list uses chunky buttons with each game's `UI.GameColors` rim; guide Back 44 px.

**Config.** None. No price or reward change.

**Metrics.** Time to `FirstEquip` should fall; emote plays per session among owners (under 1: revisit dock icon).

**Ethics check.** All seven pass ("See prizes" goes to the odds-first list, never the shop; snack buttons not gold).

**Risk.** Client only (`Menus.luau`). `Equip` and snack purchase remotes unchanged.

**How to test.** `scripts/check.sh`. Studio: `("resetProfile")` empty states; `("tickets", 500)` spin and equip; `("seat","Snake_1")` open Emotes; buy a snack; three devices.

*Original request:* "(3) ... (4) engagement and feedback ..."

## UI brief
Full brief: `docs/ui/hud-overhaul.md`; mockup `docs/ui/hud-overhaul.html` (HUD states on all three devices, menus on landscape and portrait).
- HUD1: dock on a new `UI.dockButton` (chunky secondary, no UIScale); Spin! keeps its pink stroke, never gold; the always-on Heartbeat pulse loop becomes one 2.5 s tween.
- HUD3: "+N" is a 56x22 pill at x 120-176, y 46-68, half out of the counter's lower edge. Spin bar inside the Spin! cell (34x6 PL, 40x6 PP, 70x6 plus "N / 50" on T); refills from its old value when the dock returns after results.
- HUD4 toast lane: the tournament gives way to toasts (rule in Conflicts item 7).
- HUD5/6 at 44 px on landscape: title row 44 tall with 44x44 Close and 96x44 Back; wheel rows 116 tall on PL (Spin 44 over "Prizes & odds" 44), stacked on PP (148); snack Buy buttons 48 tall; odds, rounding note and shop footer fixed at 16 px and wrapping (strings byte-identical); empty states get one "See prizes" button; seated Emotes get a "Stand up to dance" strip.
- Assumption: the mockup assumes a 58 px top inset on portrait (720 safe on PP, 974 on T) because no portrait safe height was measured.
- Quality score: Clarity 4 · Feedback 5 · Reward moments 4 · Visual appeal 4 · Motivation 5 · Mobile and access 5 · Polish and cost 4. Weak points: icon-only is a bet on four glyphs (the `FirstEquip` metric decides); glyph icons until PNGs are uploaded; Customize still rebuilds on every profile push.
- Sources cited by the designer: Material navigation rail, Roblox Mobile input docs, NN/g empty states, Apple HIG (the last two cited from known URLs, not opened).

## Economy check
No economy change. No reward, payout, price, cap or odds changes in any card; economy-analyst not run. (HUD3's bar reads existing `State.spinnable()` and `Config.Wheels[1].cost`.)

## Proposed docs/design.md changes
1. UI/UX, HUD paragraph, replace with: "Top row: ticket counter (opens Prize Wheels; the shop after the first spin where allowed), Goals, Mog, and the tournament chip on the right. Menu dock at the left: a 2x2 icon grid under the ticket counter on short screens, otherwise a column at the bottom left (icons on touch phones, icon plus caption on tablet and desktop). The R5 phone later replaces the dock. What shows in each moment is one table (`HudRules`); a contestant's mog cutscene keeps only Skip, Report and Leave. The tournament gives way to toasts."
2. Open questions: sprint-3 "captions left to R5" is superseded by HUD1; R5 renders `HudRules.dock`.
3. Tournament: the chip sits at x 360-738 on phone landscape (X2 numbers win over the banner brief's 338/400).
4. Also fix docs/ui/tournament-banner.md (PL row) and docs/mog-cutscene.md line 7 (Skip pill) at approval time.

## Trello description (paste-ready, under 15 lines)
HUD overhaul, phone landscape first. Six cards, build in order:
HUD1 menu dock fix (2x2 icon grid, 46 px, x12-112 y72-172; fixes 0.6 scale / 38 px / y -35).
HUD2 HudRules visibility table. HUD3 tap + ticket gain feedback and Spin progress bar.
HUD4 tournament chip in HUD row (x360-738). HUD5 wheel/shop menus on kit. HUD6 customize/emotes/snack/how-to-play on kit.
Acceptance: all targets >=44 px, text >=16 px, no overlaps at 750x381, 401x778, 1375x1032; odds and shop copy unchanged.
No economy change. HUD4 is Risk high only if the server `today` field is added.
Pack: docs/cards/hud-overhaul.md · UI: docs/ui/hud-overhaul.md and .html
