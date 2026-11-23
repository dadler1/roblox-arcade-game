# Card pack: Art and clearer content for How to Play, the wheel list, Shop, Snack Bar, Aura Battles and Style chips
Slug: ui-art-and-content · Trends brief: current (review again by 2026-12-31) · Date: 2026-11-07
Requirements: R-0039
Lane: UI · Product lane: ui · Risk: normal

Ticket T6 of 8 from `docs/reviews/ui-review-2026-11-07.md` (findings UI-14, UI-19, UI-20, UI-21, UI-22, UI-28; UI-15 is noted only). Nothing here touches `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema`, `Net` remotes or payout paths: the Shop change is copy and button colour in `Menus.openShop`, the purchase code is untouched.

**Parallelism:** this ticket shares `src/client/Menus.luau` with `ui-fix-sizes-and-overflows` and `ui-window-family`. It cannot run in parallel with either: run after both (review order T1, T2, T3, then T5, T4, T6).

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0039 | "T6: art and clearer content for How to Play, the wheel list, Prizes, Shop and Snack Bar (UI-14, 15, 19, 20, 21, 22, 28) \| Daniel: I'd like you to do a thorough UI/UX review of each screen in the game and compile a report of the quality of the game's UI from an artistic perspective. Identify overlapping elements, objects that aren't centered, and anything other criteria used to judge UI/UX and anything that's wrong and document them thoroughly. Then, let me approve the report before you go and make appropriate fixes." (ledger `verbatim: false`; Daniel approved the whole report 2026-11-07: "Approve all, ticket fixes") | Ledger criterion 1: "Each How to Play tile has the cabinet's art or icon, and the wheel list uses the reveal wheel's art at small size". Check: "ui-reviewer R10 cover-the-words test passes on How to Play; contact sheet". |
| R-0039 | (same requirement) | Ledger criterion 2: "Lists snap to whole rows (Snack Bar, Aura Battles), the Style filter chips never scroll sideways (one row of six where it fits, else two rows of three; Daniel, 2026-11-08), the Shop footer is under 12 words and its primary button is coral". Check: "audit shows no clipped row label; word count by Grep; ui-reviewer R4, R10 on 401x778 and 750x381". |

## Preferences and lessons applied
Brief slice (`docs/product/preferences/ui.md`, lines 5 to 16, pasted):

- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Arcade game UI is retro (Daniel, 2026-11-04).** Study classic arcade games (Pac-Man, Galaga, Pong, Donkey Kong): simple, charming, chunky pixel-style shapes, a small fixed palette, a different silhouette per component role, and nothing flat: every element pops (depth, motion or feedback) so it is fun to engage with; no round buttons or pills, no rectangle nested in a rectangle as the default panel. Lay screens out the way classic arcade games do (balanced negative space; do not line everything up along the top; do not crowd one place or leave the screen sparse). No player name-and-portrait box in game HUDs, especially single-player; the turn ring carries no face. Keep it simple. A screen must look complete: group HUD elements into one or two clusters, and never leave a large region empty so it looks like something is missing (fill side and corner areas with purposeful art or panels, not by changing the play field). Keep the focus on the centre play field: calm sides (few bright modules, the rest low-contrast bezel art); a side panel that crowds the screen is as wrong as an empty one. The game screen is the biggest part of the UI (full-bleed stage, HUD over it, as in Snack Drop); one text size per element type; every element has a function (no duplicates or decoration for its own sake); controls match the other elements (no one-off shapes). The model is Club Penguin's Thin Ice (`docs/ui/references/thin-ice-arcade-ui.jpg`): the cabinet is visible around the game so the player feels inside a machine, the game screen is about 90 percent of the view, one thin status strip on top and one thin strip at the bottom, one consistent style, pixel graphics in the game. The frame matches the station: a cabinet bezel for cabinet games, an air hockey table rim for Bagel Tennis (Daniel, 2026-11-04). Replaces the glossy sticker look for arcade games only; the venue and menus keep `hangout-ui-style` until Daniel says otherwise. (Menus, not game screens, are in scope here: they keep `hangout-ui-style`.)
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail, games share one art system, battle screen one decision per state; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.

Lessons rows, by date and quote:
- 2026-11-01 "The arcade machines and assets still look like basic polygons, this doesn't look like a professional Roblox game": the wheel list's flat pie fails this; it takes the reveal wheel's finish (UI-14).
- 2026-11-02 "in a couple of the UI screens that the player has to click through, especially the prize spinning wheel ... a lot of the UI elements were overlapping each other in weird and unpredictable ways": the no-overlap table below and the audit on every state; rim and hub on a pie are one declared object.
- 2026-11-02 "The signs don't really look stylized ... They just feel like text on a rectangle": How to Play tiles get a big icon of the game, not text on a rectangle (UI-20).
- 2026-11-02 "Ask for approvals in the chat": the Verdict questions go to Daniel in chat before the build.
- 2026-11-04 "the arcade games feel bland and look unprofessional, and the art is not consistent": tile art comes from the same sprite sheets the game screens use (`GameAssets`), one art system.
- 2026-11-04 rule "Menu categories live in a vertical rail; no sideways scrolling": conflicted with "Style filter chips stay on one scrolling row". Daniel settled this on 2026-11-08: the chips never scroll. As built they are one row of six (no scroll) where six 84 px chips fit, else two rows of three.
- 2026-11-04 rule "A tooltip says something the label does not": the Shop footer is cut to what the player needs (UI-21).
- 2026-11-02 "no UI element may overlap another unless the design says so" and the negative-space pass: Numbers that must hold.

## Design update of 2026-11-08 (judge v2 and Daniel's decisions; supersedes the numbers below)
The mockup `docs/ui/ui-art-and-content.html` was rendered, fixed and judged with judge v2 on 2026-11-08 (`docs/reviews/ui-art-and-content-judge-v2.md`; protocol `docs/product/judge-v2.md`; earlier old-judge log `docs/reviews/ui-art-and-content-mockup-judge.md`). **Where this pack's numbers and the mockup differ, the mockup and the 'Pack changes needed' table at the end of the judge v2 log win** (16 px text, 44 px taps, the 9 px or 4/8/12/16/24 gap scale, labelled buttons). The measured audit (M1 to M8) passes on every frame; the judged lines and the questions that remain are listed in the log under 'gap to the anchor'. Questions in this pack's Verdict that Daniel has not answered are answered by the mockup's choice (the recommended option); he may change them when he looks at the mockup.
Decisions by Daniel, chat 2026-11-08:
- **Art is drawn in code** (same as the drawn icons: code shapes in the build ticket, no outside assets): the wheel list's pie with rim, hub and sheen, and any table prop or detail the mockup shows.
- **Wheel list on phone landscape: pie 96 px** (pack said 68, mockup 80); the rarity odds chips move behind the existing `Odds` button (odds stay one tap away, still shown before a spin).
- **Style menu category chips: two balanced rows of three**, no sideways scrolling (supersedes the one scrolling row and answers the conflict with the 2026-11-04 rule).
- **One window family** with the other windows (see ticket `ui-window-family`): same frame and gloss as the wheel reveal.
- Aura Battles wording is changed by `ui-window-family` (Watch the fight / Auto, Cinematic, Still shots, My camera); do not touch it here.
- Text is 16 px everywhere (the pack's 11 to 15 px minimums are void); tile names wrap to two lines where needed.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-07 (mockup not yet judged; see Hand-off steps below) |
| Judge step before Daniel sees the mockup (PO runs it; not run by this pack) | [ ] |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-08 (designs approved in chat: "Approve, start T4"; mockups judged with judge v2, Daniel's decisions in the Design update section) |
| Built (commit hash) | [x] c1dc4d7 (2026-11-08, builder `ui-art-and-content`; build note `docs/reviews/ui-art-and-content-build.md`; Studio rows are the verifier's) |
| Code review (docs/reviews/ui-art-and-content-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked, if Economy lane | n/a (no economy change) |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/client/HowToPlay.luau` (add an `art` key per guide: sheet, sprite name, tint), `src/client/Menus.luau` (How to Play tiles, Snack Bar list, Shop footer and buttons, Style chip row; **shared with `ui-fix-sizes-and-overflows` and `ui-window-family`: not parallel**).
- `src/client/WheelMenu.luau` and `src/client/VenueWheel.luau` (list cabinet uses the spin-wheel builder at small size; check `VenueWheel` for any copy of the same flat pie), `src/shared/WheelLayout.luau` (pie sizes and the rim/hub fractions, kept in `Sizes` and `Ring`), `src/shared/StyleMenuLayout.luau` (`chipLayout` puts the six Style chips in one row of six, with no scroll, when six 84 px chips fit the column, else in two rows of three; the chips never scroll).
- `src/client/Mog.luau` (the Aura Battles menu is built here, `buildMenu`, not in `Menus.luau`; two-column switches on short screens).
- `src/shared/Config.luau` (shared file: new `Config.UIKit.ListSnap` and `Config.HowToPlayUI` tunables: tile sizes, row gap, art size, chip height). Name the keys before editing; claim the file.
- New client module `src/client/ListSettle.luau` (release-settle for scrolling lists; added by the builder, used by Menus and Mog).
- New pure module `src/shared/ListSnap.luau` (viewport height for whole rows, snapped scroll offset). Run `git ls-files src | grep -i snap` first; none exists today.
- Art: `src/client/GameAssetData.luau` and `art/games/manifest.json`, `ids.json` only if the optional new sheet is approved (Question 1). Otherwise no art file changes.
- Specs (shared files, claim first): `tests/specs/wheellayout.spec.luau`, `tests/specs/stylemenulayout.spec.luau` (if present; else add), new `tests/specs/listsnap.spec.luau`, new `tests/specs/howtoplay.spec.luau`.
- Not touched: Prizes tiles (`Menus.openPrizes`, UI-15), `DataService`, `ShopService`, `ProcessReceipt`, `Net`.

## Acceptance criteria
Each tagged and mapped to R-0039 criterion 1 (C1) or 2 (C2).

1. [ui][C1] Every How to Play tile shows art: a sprite from the game's own sheet on a 56x56 plate (40x40 on `narrow`), by game: Checkers `boards.manRed`, Mancala `boards.stoneCoral`, Four in a Row `boards.discBlue`, Snake `snake.head`, Bagel Tennis `balls.bagel`, Brick Buddies `balls.brickCoral`, Snack Drop `snacks.donut`, Basket Toss `balls.hoop`, Run Escape `runner.stand`, Mountain Racers `racers.carCoral`. Cover-the-words test: with the words hidden each of the 10 tiles is still a different, recognisable game (ui-reviewer R10). A missing sheet id falls back to a drawn icon from `DrawnIcons`, never a blank plate.
2. [ui][C1] The wheel list draws each wheel with the reveal wheel's finish at small size: neon rim in the tier colour, ink inner ring, hub, gloss sheen; pegs and featured-prize discs only at 100 px and above (wide). The pie sizes in `WheelLayout.Sizes` (68 / 92 / 240) and the cabinet rects do not change, so the overlap audit rects stay valid.
3. [ui][C2] Snack Bar and Aura Battles lists never show a cut row at rest: the viewport is `n x step - gap` for whole `n`, and a released scroll settles on a row top. Snack Bar step 72 (row 64 + gap 8).
4. [ui][C2] Aura Battles on `short` screens (750x381): the "Battles off" and "Hide aura" switches sit in two columns, so "Battle camera" and its button show without scrolling; one column on `narrow` and `wide`.
5. [ui][C2] The Style filter chips (All, Common, Rare, Epic, Legendary, Perks) never scroll sideways: one non-scrolling row of six on a wide short column (750x381, where six 84 px chips fit), else two balanced rows of three (portrait and narrower columns); 44 high, `StyleMenuLayout.chipLayout` decides, the grid or empty message starts 8 px under the chips, and no gap larger than 24 px separates them from the first tile or the empty message block on 401x778. **Daniel accepted the one row of six on 750x381 in chat, 2026-11-08** (code review of c1dc4d7, Major resolved without a code change).
6. [ui][C2] The Shop footer is under 12 words ("Spend tickets on prize wheels. You can earn everything by playing." = 11), body size 14 or more, and both Buy buttons use `UI.Colors.Primary` coral (not purple). Purchase code, product ids and the `restricted` and unavailable messages are unchanged.
7. [spec][C1] Prizes tiles ("Pet", "Hat", "Emote" placeholders) are unchanged by this ticket; UI-15 stays an open item until the catalog items are final (logged as a Backlog card at close-out).
8. [ui] Overlap audit shows 0 undeclared overlaps on every changed screen on 750x381, 401x778, 1375x1032 and 1032x1375; no text below 11 px; tap targets 44 px or more.

## Design
**Devices and layout** (mockup: `docs/ui/ui-art-and-content.html`; open it in a browser).

| Screen | 750x381 (323 usable) | 401x778 | 1375x1032 | 1032x1375 |
|---|---|---|---|---|
| How to Play | panel 520 wide; 3 columns of 160x84; art 56x56 left, name 15, sub line 11; viewport 2 whole rows (176) | 2 columns of 160x84, art 40 over name; 5 whole rows | panel 520 (max); 3 columns, 4 whole rows | same as 1375, 3 columns, 5 rows |
| Wheel list | 3 cabinets side by side; pie 68 with rim, hub, sheen (no pegs); chips and buttons as built | stacked cabinets; pie 92, rim, hub, sheen, no pegs | pie 240: full reveal wheel (rim, pegs, hub, featured prize on each wide arc) | same as 1375 |
| Snack Bar | viewport 2 rows (136); caption 22 | 5 whole rows | 7 whole rows | 7 whole rows |
| Aura Battles | switches in 2 columns, camera row visible | one column, all rows visible | one column | one column |
| Style | n/a (rail and grid as built) | two rows of three, no scrolling (750x381: one non-scrolling row of six) | one line, no scroll needed | one line |
| Shop | footer 1 line of 14 px, coral buttons | same | same | same |

**No-overlap table** (region = parent; every region tiles its parent with a gap of 8 or more).

| Screen | Regions | Intended layers (declared) |
|---|---|---|
| How to Play | plate, grid; tile = art plate, text block | none |
| Wheel list | plate; cabinet = pie, name and cost, chip row, buttons | rim, hub and sheen on the pie (one object); pips badge on a chip |
| Snack Bar, Aura Battles | plate, caption, list viewport | none |
| Style | rail, chip rows, grid | none: the chips do not scroll (one row of six, or two rows of three), so there is no fade edge |
| Shop | plate, rows, footer | none |

**Numbers that must hold**
- Tap target 44 px or more (`Config.UIKit.MinTap`); text 11 px or more, body 14 or more, tile name 15.
- Gaps between regions 8 (`WheelLayout.Gap`); card padding 12.
- How to Play tile 160x84 on landscape and portrait phones; art plate 56 (40 on `narrow`); 6 px or more of padding inside the plate.
- List viewport = n x step - gap, n = floor((available + gap) / step), n at least 1; Snack Bar step 72, How to Play step 92, Aura row step 72.
- Footer under 12 words; measured by Grep on the string.
- Wheel list pie sizes unchanged: 68, 92, 240.

**Art list** (use existing assets first; Claude-made art follows the `roblox-asset-pipeline` skill and the project's own path: sprites drawn by `scripts/art` with `stickerlib.py`, 4.5 px Ink outline at 128 px, one palette, uploaded through the sheet pipeline in `docs/ui/games-asset-list.md`; `GameAssets.sprite(sheet, name)` is the only way screens reach them).
- A1 (no new art): the ten tile sprites listed in criterion 1, all already in the uploaded sheets `boards`, `snake`, `balls`, `snacks`, `runner`, `racers`.
- A2 (optional art request, Question 1): a 10-icon sheet `howto` (128 px each, 1024x384), one cabinet badge per game: the cabinet silhouette in the game's colour with the hero sprite on its screen. Style as above. Without it A1 is used.
- A3 (optional art request): `wheelRimSmall`, a 128 px rim, hub and gloss overlay (9-slice not needed) for the pie at 68 and 92 px so the drawn pie needs fewer instances. Without it the existing `oddsPie` rim options and a code hub are used.
- No new sound; existing button sounds stay.

**Feedback**: tiles use the existing button press pop (`PopScale` 0.94) and sound; list snap ends with a short settle (0.12 s); chip row fade fixed.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1 tile art for all guides | L1 | `lune run tests/run howtoplay`: every guide has an `art` key whose sheet and name exist in `GameAssets.names()` | `docs/evidence/ui-art-and-content/l1.txt` | todo |
| 1 cover-the-words, art visible | L4 | ui-reviewer R10 on How to Play, contact sheet of 3 devices | `docs/reviews/ui-art-and-content-ui.md` | todo |
| 2 wheel list uses reveal art | L4 | ui-reviewer compare against `docs/ui/ui-art-and-content.html` render; contact sheet of wheel list | `docs/reviews/ui-art-and-content-ui.md` | todo |
| 2 pie sizes and rects unchanged | L1 | `lune run tests/run wheellayout` (overlap audit and size asserts) | `docs/evidence/ui-art-and-content/l1.txt` | todo |
| 3 whole rows | L1 | `lune run tests/run listsnap` (viewport and snap offset for 72 and 92 steps over many heights) | `docs/evidence/ui-art-and-content/l1.txt` | todo |
| 3 no clipped row at rest | L4 | `scripts/studio/measure-ui.luau` on Snack Bar, Aura Battles, 750x381 and 401x778: bottom row inside viewport | `docs/evidence/ui-art-and-content/measure.json` | todo |
| 4 Aura two columns on short | L4 | measure-ui on Aura Battles 750x381: camera button inside the panel without scrolling | `docs/evidence/ui-art-and-content/measure.json` | todo |
| 5 chips never scroll | L1 | `lune run tests/run stylemenulayout` (`chipLayout`: one row of six when six 84 px chips fit, else two rows of three; cells 60 px or more) | `docs/evidence/ui-art-and-content/l1.txt` | todo |
| 5 chips gap | L4 | measure-ui on Style, Pets empty, 401x778: chip row height 44, gap to message at most 24 | `docs/evidence/ui-art-and-content/measure.json` | todo |
| 6 footer under 12 words, coral | L1 | `lune run tests/run shop` word-count assert on the footer string; Grep that Buy buttons use `UI.Colors.Primary` | `docs/evidence/ui-art-and-content/l1.txt` | todo |
| 6 coral on screen | L4 | ui-reviewer R4, R10 on Shop at 750x381 | `docs/reviews/ui-art-and-content-ui.md` | todo |
| 7 Prizes unchanged | L0/L1 | `git diff --stat` shows no change in `Menus.openPrizes`; reviewer note | `docs/reviews/ui-art-and-content-code.md` | todo |
| 8 overlap audit, text and tap sizes | L4 | measure-ui on all changed screens, four devices (750x381, 401x778, 1375x1032, 1032x1375) | `docs/evidence/ui-art-and-content/measure.json` | todo |
| Static gate | L0 | `scripts/check.sh` | commit hook | todo |
| Server integration | L2 | n/a: no server or data code changes (Risk normal) | n/a | n/a |

## Hand-off
Filled by the builder before it ends.
- Done: all criteria by code and specs (`howtoplay`, `listsnap`, `wheellayout`, `stylemenulayout`, `shop`; 18 mutations killed). Detail, deviations (Style chips one row of six on 750x381; odds chips kept as built on narrow and wide; Aura settle on row starts) in `docs/reviews/ui-art-and-content-build.md`.
- Unverified: everything on screen (measure-ui and overlap audit on the five screens x four devices, contact sheets, compare images, real-finger settle, tile text fit in 80 px, 240 px full wheel cost).
- Files held: released after the commit.
- Next session needs: the verifier lane in Studio; `ui-reviewer` contact sheets; the next ticket of the wave shares `Config.luau` and `Menus.luau`.
- Outstanding items: UI-15 (Prizes art) and the six items listed at the end of the build note go to Backlog as their own cards at close-out.

Steps around the build (for the PO): (1) PO judge step on `docs/ui/ui-art-and-content.html` before Daniel sees it (not run by this pack); (2) Daniel answers the questions below in chat; (3) build after `ui-fix-sizes-and-overflows` and `ui-window-family` are committed; (4) code review Sonnet; (5) ui-reviewer visual gate with contact sheet and mockup compare; (6) verifier lane.

Mockup note: written and opened in the browser pane, but the design agent that wrote it had no screenshot tool, so it has not been looked at as a render. The judge step or the first look in chat must check it.

## Verdict
Needs decisions: the design is ready, five questions for Daniel in chat before the build.

1. **Tile art source.** Recommended: use the existing game sprites (A1, no upload, one art system, ready now). Alternative: paint a new 10-icon cabinet-badge sheet (A2), nicer silhouettes but needs drawing and an upload. Which?
2. **Wheel list at small size.** Recommended: rim, hub and sheen only below 100 px, pegs and prize discs only on wide, so the chip row below keeps showing the prizes without crowding. Alternative: add the featured prize discs at every size (cluttered at 68 px). OK?
3. **Style chips.** Answered by Daniel on 2026-11-08: the chips never scroll. As built they are one row of six (no scroll) where six 84 px chips fit, else two rows of three. The earlier text "one scrolling row" is not valid. The 2026-11-04 rule "no sideways scrolling" holds.
4. **Aura Battles on landscape.** Recommended: two columns for the two switches on 750x381 only. Alternative: keep one column with shorter rows (52 high, below the 64 of the other lists). Which?
5. **Shop hero.** The report notes two near-identical rows with no hero. Recommended: leave as is (copy and colour only, as the ticket says). Alternative: mark the larger pack "Best value" with a ribbon (a small extra build). Which?

Also know: this ticket cannot run beside `ui-fix-sizes-and-overflows` or `ui-window-family` (shared `Menus.luau`); the Aura menu is in `Mog.luau`, not `Menus.luau`; no economy, data or purchase code changes.
