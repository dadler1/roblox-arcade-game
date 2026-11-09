# Build note: ui-window-family (T4, R-0037)

Builder `ui-window-family`, 2026-11-08. Pack `docs/cards/ui-window-family.md`, mockup `docs/ui/ui-window-family.html`, judge v2 log `docs/reviews/ui-window-family-judge-v2.md`. No Studio use; every check below is Lune (L0/L1) or source search. The Studio rows (A5 measured, A6 overlap audit, A12 compare images) are the verifier's.

## What was built

| Part | Where |
| --- | --- |
| Pure numbers: window size, title size rule, tab/Close/body parts, the lit face (`rim`, `shine`, `iconLeft`, `faceOffset`), identity colours | `src/shared/WindowLayout.luau` (new) |
| `UI.window`, `UI.titleTab`, `UI.windowColor` (the one window); `UI.tintIcon`, `UI.fadeIcon`; `UI.icon` returns a drawn Frame for entries with `drawn` | `src/client/UI.luau` |
| Chunky button: rim and gloss placed from the real padding (centred), icon and words one centred group (gap 8), icon fades with the disabled state | `UI.chunkyButton`, `UI.candy`, `UI.setButtonState` |
| New drawn kinds `play`, `trophy`, `fries`, `corn`, `pizza`, `pretzel`, `cup`, `swap` | `src/client/DrawnIcons.luau` |
| `ticket`, `star`, `trophy`, `play`, `check`, `stamp`, `back`, `left`, `cross`, `swap` are drawn kinds (no glyph) | `src/client/Icons.luau` |
| Snack icons are kind names; snack art is a round 44 px tile with a 34 px drawn icon | `src/shared/Snacks.luau`, `Menus.snackArt` |
| Menus: every window goes through `UI.window`; Back (Prizes, How to Play) is a chunky secondary with the drawn arrow; Spin and Buy carry the drawn ticket and numbers only; Buy disabled state uses `UI.setButtonState` | `src/client/Menus.luau` |
| Quests, Gift, Aura Battles open through `UI.window` (gold, magenta, purple tabs); reward readouts, pips, badges and the lobby board use drawn ticket/tick/star; Go is a labelled `play` button; "All done" Done is primary; Swap has the drawn arrows | `Quests.luau`, `Gift.luau`, `Mog.luau` |
| Aura Battles wording: `Watch the fight`, `Auto / Cinematic / Still shots / My camera`, Daniel's hint (modes unchanged) | `src/shared/CameraModeCopy.luau` (new), `Mog.luau` |
| Results card: header row with the lime title tab (game name) and the red X; Again and Leave are one size (170x48); Leave is secondary; Done primary | `Results.luau`, `GameLayout.results` (`header` option, `Config` keys in `C.Results`) |
| No `quiet` button for Done, Leave, Back, Again, Wheels: Wheels reveal Done primary, Wheels secondary with the drawn left arrow; Tournament Leave and the Mog cards' buttons are secondary | `WheelMenu.luau`, `Tournament.luau`, `Mog.luau` |
| `Perks.luau`, `MogStage.luau`, `UIArcade.luau` call `UI.tintIcon` / `UI.fadeIcon` so a drawn icon works where a glyph or image did | those files |

## Criteria covered by my own checks

| Criterion | Check | Result |
| --- | --- | --- |
| A1 one window family | `windowlayout` spec: Menus/Quests/Gift/Aura call `UI.window`, none builds `UI.panel`; tab 38 px, Close 44 px at the content's top-right on 4 devices | pass |
| A2 identity colours | `windowlayout`: Quests Accent (gold), Gift Pink, Aura Purple, Results Green, each a real token | pass (contrast is the verifier's, on screen) |
| A3 button family | `windowlayout`: no `"quiet"` in Quests, Gift, Mog, Menus, Results, WheelMenu, Tournament, GameLayout; Wheels/Done/Back/Claim roles | pass |
| A4 Results buttons | `windowlayout` over 3 devices x gains x note/best/replay: fits, Again = Leave size, pair and Done centred, 12 px above the card's bottom, 44 px taps | pass; pop-in and 2 s settle code untouched |
| A5 centred face | `windowlayout`: face centre minus button centre is 0 for 5 paddings x 5 sizes; the old `-6,-2` rim is off centre (spec proves it can fail) | pass; the measured Studio row is the verifier's |
| A6 pure part | `windowlayout`: sizes inside the usable area with 8/16 px margins, tab never touches Close, title 26 or 22 | pass; overlap audit on instances not run (Studio) |
| A7 snack art drawn | `drawnicons`: every `Snacks.list` icon is a `DrawnIcons.Kinds` name; no emoji in `Snacks.luau` | pass |
| A8 Quests icons | `drawnicons`: goal icons `play`, `star`, `trophy` are drawn entries | pass (`flame` is still a glyph, see below) |
| A9 Wheels / Back arrow | `windowlayout`: `icon = "left"` in the Wheels reveal button and both Back buttons | pass |
| A10 ticket in Buy, Spin, Claim, chips | source search (`windowlayout`): no ticket glyph left; Buy/Spin use `icon = "ticket"` and number-only text | pass |
| A11 no glyphs | `windowlayout` scans `src/client/**` and `Snacks.luau` (comments excluded) for the 12 strings plus 🥯 🍧 🔄 | pass |
| A13 no regression | whole suite `115070 checks, 0 failed`; `closelayout`, `gamelayout`, `menulayout`, `quests` specs edited where they asserted the old structure (see below) | pass |
| A12 mockup compare | not mine (needs Studio) | unverified |

Specs that changed because the structure they pinned changed: `closelayout` (Quests and Menus no longer call `closeButton` directly; they call `UI.window`, which does), `menulayout` (window is `1,-16 / 1,-32`; Back and Buy pins), `quests` (the badge is a Frame now), `gamelayout` ("Again is the bigger" is now "same size").

## Mutation checks (one per fix, on the working copy, restored after; 21 of 21 killed)

Each mutation was applied, the named spec run, the file restored. `FAIL` appeared every time (script: `scratchpad/mutate.py`, not committed).
rim back to `-6,-2` (in WindowLayout and in UI) · gloss uncentred · icon not grouped · window margin y 0 · title never shrinks · title shrinks below 22 · Quests / Gift / Aura back to `UI.panel` · Results Leave quiet · Results Leave 140 wide · camera label `Full` · camera hint changed · snack emoji back · ticket glyph back in Icons · play glyph back in Icons · Go as `▶` · Buy with `🎟` · Wheels Done quiet · Back with `←`.

## Deviations from the mockup (the verifier and PO should look)

1. **Wheels list and reveal keep their plate** (`WheelMenu.openPanel` uses `UI.cabinetPanel` with its own title plate, ticket stub, plus and back parts). Only its buttons joined the family (Done primary, Wheels secondary with the drawn arrow). Moving it to `UI.window` needs the plate's message line, stub and plus rebuilt: its own ticket.
2. **Quests layout is not re-flowed to the mockup**: rewards stay in their own column (now drawn ticket + number), the goal-days block stays a card; Go is 80x44 labelled (`Config.MenuLayout.QuestGoWidth`), not the mockup's 100 px with the chip in the progress row.
3. **Aura Battles** has the window, the purple tab and Daniel's wording; the mockup's shield hero, ON/OFF words in the toggles and sub-lines ("Duel other players", "Hide the glow on you") are not built (copy the judge listed as optional).
4. **Results**: the header row adds 26 px over the old game line (44 px for the X); real cases (one note line at most) still fit with `spacerMin` 4 (the spec covers all of them). A two-note-line card does not fit with a header; `Results.show` never passes two. Gap between Again and Leave stays 16 px (the scale), the mockup shows 12.
5. **Menus windows** are now the screen less 8 px at the sides and 16 above and below (291 px high on 750x381), a little taller and wider than before on phones.
6. Title colour no longer changes on "All done" / "Stamped today" (white on the tab); the text still changes. The `✓` is gone from "All done today!".

## Not verified here (Studio)

Everything on screen: centre offsets (`measure-ui.luau`), `overlap-audit.luau` on the 5 surfaces x 4 devices x states, text and tap sizes of the real instances, how the tilted tab shrinks with real `TextBounds`, the icon-plus-words group (`TextBounds` handler) and the Go/Buy buttons on a 401 px phone, the Snack Bar tile art, the compare images against the mockup.

## Outstanding items (names for Backlog cards)

1. Wheels list and reveal on `UI.window` (plate message line, ticket stub and plus rebuilt as the window's right cluster).
2. Quests mockup layout: reward chip in the progress row, un-boxed goal-days block, 100 px Go.
3. Aura Battles mockup: shield hero, ON/OFF toggle words, row sub-lines (needs Daniel's copy approval) and the tablet/portrait layout.
4. Drawn `flame` (Quests "Play 2 arcade games", AuraChip) and drawn `gift`, `lock` (🔒 on the lobby board and Door), 🎁 in Gift captions: still emoji outside the A11 list.
5. `Icons.spinner` text glyph in `UI.setButtonState("loading")` (drawn spinner).
6. Toast `🏆` from `TournamentService` Announce and the world signs with arrows (`Venue.luau`), out of scope.
7. Mog challenge cards (`makeCard`) and the Report card use their own frames, not `UI.window`.
8. `Menus.openGuide` / How to Play body rows are still `UI.button`s (not chunky) and the perk legend tiles; check at the next UI sweep.
