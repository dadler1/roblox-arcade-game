# Card pack: Pet Book (the Style menu becomes a pokedex for pets)
Slug: pet-book · Trends brief: current (review by 2026-12-31) · Date: 2026-11-30
Requirement: R-0070 (second half; first half is T3 `pets-only`). Ticket T4.
Lane: UI
Risk: normal (no DataService, ShopService, ProcessReceipt, ProfileSchema, Net remote or payout change; the existing `Equip` remote is reused)
Builder: Sonnet. Reviews: one UI review. Depends on: T3 `pets-only` (docs/cards/pets-only.md) committing first.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (plan, 2026-11-30; open questions go to the PO) | [ ] |
| Built | [x] |
| Code review (docs/reviews/pet-book-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (docs/reviews/pet-book-ui.md) | [x] code-only review; Studio captures not verified |
| Economy checked after build | n/a (no economy change) |
| Phone-landscape fix (fx1): 750x323 shows 2 whole rows of 112 px compact cards; rail buttons 56 px; spec-proven, Studio measure not run | [x] |
| Playtested | [ ] |
| Close-out: every outstanding item is its own Backlog card (`docs/workflow.md`) | [ ] |

## Acceptance criteria
Tags: [spec] from the game-designer. [ui] from the UI brief.

- [ ] AC1 [spec]. The HUD door word is "Pets" and the door opens the window titled "Pet Book".
- [ ] AC2 [spec]. `PetBook.entries` for the 4 rarity sections together returns each pet that is not retired exactly once, in Catalog order in a section, and no non-pet item.
- [ ] AC3 [spec]. The header shows "N of T". T equals the count of pets that are not retired in `Catalog.Items`. A source scan finds no literal 58 or 148 in the Pet Book code.
- [ ] AC4 [spec]. The rail has 5 vertical buttons (Mine, Common, Rare, Epic, Legendary), each with owned/total. The book reopens on the last section in the session. Nothing scrolls sideways.
- [ ] AC5 [spec]. An owned card shows the pet in colour with its name. An unowned card shows a dark shape, its rarity and its source mark, and no name.
- [ ] AC6 [spec]. `sourceOf` returns `starter`, `season`, `wheels` or `unknown` by the rules in Decision 4, for every Catalog pet and for fixtures (a closed-season pet, a new pet that is in no pool, a test pet). Every word comes from Config.
- [ ] AC7 [spec]. `tapAction` returns `equip` for an owned pet that is not worn, `unequip` for the worn pet, `none` for an unowned pet and `wait` while pending. In Studio, one tap on an owned pet fires `Equip` once, and the worn mark moves after the push.
- [ ] AC8 [spec]. The number on each owned card equals `AuraRules.petRate(item.rarity)`, which a spec derives from `Config.Aura.Passive` for every pet. Only the worn card lights its flame.
- [ ] AC9 [spec]. The Hide aura chip is in the title row, at least 44 px, and flips `auraHidden` as before.
- [ ] AC10 [spec]. At 750x381, at least 2 full rows of 5 cards are visible. At 401x778 and at tablet size, every card is at least 96 px wide and every tap target at least 44 px.
- [ ] AC11 [spec]. `visibleRange` and `canvasHeight` pass their specs (edges: 0 cards, 1 card, a partial last row, scrolled to the bottom). At 750x381, at most 25 icon ids are set on open. Each card has at most 12 instances.
- [ ] AC12 [spec]. A profile push that changes neither inventory nor equipped creates 0 new instances in the grid. Opening the book with 148 pets (or 148 fixture pets) has no frame over 33 ms.
- [ ] AC13 [spec]. Before the first profile push, the book shows placeholder cards and no count. A card whose icon has not loaded shows the rarity placeholder, never a blank box.
- [ ] AC14 [spec]. When Mine is empty, the book shows one line and a button that opens the wheel menu (never the shop).
- [ ] AC15 [spec]. `newIds` returns only ids added after the first push. A pet won in the session is highlighted and in view on the next open, and the highlight goes when the book closes.
- [ ] AC16 [spec]. A source scan of the Pet Book finds no Robux, shop or purchase prompt, and no "limited", countdown or timer text.
- [ ] UI1 [ui]. 750x381: grid 564x289 at (132,52); cards 104x136, gap 8; at least 10 cards visible.
- [ ] UI2 [ui]. 401x778 and 1375x1032: cards at least 96 wide (design 102), every card 136 high.
- [ ] UI3 [ui]. X, Hide aura chip and count pill are 44 high with the same centre y. "148 of 148" fits.
- [ ] UI4 [ui]. Rail of 5 equal labelled buttons (56 high on phone landscape, 103 on the other two), glyph and label groups centred.
- [ ] UI5 [ui]. Every tap target is at least 44 px, with at least 8 px between targets.
- [ ] UI6 [ui]. Owned card: 2 lines of 16 px name, 20 px aura row ("1.2/min"), 76 px art, at most 12 instances.
- [ ] UI7 [ui]. Unowned card: no name, no number, Ink shape, rarity gem, 28 px source mark centred, 3:1 contrast.
- [ ] UI8 [ui]. Only the four declared overlaps exist. The tablet 4th row is not clipped.
- [ ] UI9 [ui]. At most 20 words on screen (10 at idle). No text under 16 px. 3 text sizes.
- [ ] UI10 [ui]. All states (owned, worn, pending, new, unowned, loading, empty) show on all 3 devices.
- [ ] UI11 [ui]. Press pop 0.08 s. Sounds BrickPop, Point, Collect, WallBounce. Reduced motion removes shake, ring, flame pop and shimmer.
- [ ] UI12 [ui]. Text contrast at least 4.5:1. Rarity also shows by gem shape (circle, diamond, hexagon, star).
- [ ] UI13 [ui]. The build matches the mockup PNGs (visual gate compare images).
- [ ] ECON [economy]. n/a: no economy change.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1 door word and title | L1 + L4 | `lune run tests/run doorlayout`; capture | `reports/<date>-pet-book/` | todo |
| AC2 entries | L1 | `lune run tests/run petbook` | check output | todo |
| AC3 count from Catalog | L1 | `petbook` (count, source scan) | check output | todo |
| AC4 rail | L1 + L4 | `lune run tests/run stylemenulayout`; `petbook` (`clean`) | captures at 3 sizes | todo |
| AC5 owned and unowned cards | L4 | captures of each section at 750x381 | `reports/<date>-pet-book/` | todo |
| AC6 sourceOf | L1 | `petbook` | check output | todo |
| AC7 tap and equip | L1 + L4 | `petbook` (`tapAction`); Studio tap on a fixture profile | check output; capture | todo |
| AC8 aura number | L1 | `lune run tests/run aurarules` (`petRate`) | check output | todo |
| AC9 Hide aura chip | L4 | `measure-ui.luau` rect; one tap | measure json | todo |
| AC10 sizes | L1 + L4 | `stylemenulayout` (resolve at 3 sizes); `measure-ui.luau` | measure json | todo |
| AC11 lazy icons and canvas | L1 + L4 | `petbook`; Studio count of set `Image` ids and instances a card | measure json | todo |
| AC12 patch, frame time | L4 | Studio script: descendants before and after a push; `os.clock` per batch | `reports/<date>-pet-book/perf.json` | todo |
| AC13 loading | L1 + L4 | `petbook` (`phase`); capture before the push | capture | todo |
| AC14 empty | L1 + L4 | `petbook` (`emptyCopy`); fixture profile with no pets | capture | todo |
| AC15 new pet | L1 + L4 | `petbook` (`newIds`); dev `wheelresult` then open | capture | todo |
| AC16 no buy or limited copy | L1 | `petbook` source scan | check output | todo |
| UI1 grid and cards | L4 | `measure-ui.luau` at 750x381 | `reports/<date>-pet-book/measure.json` | todo |
| UI2 widths and heights | L1 + L4 | `stylemenulayout`; `measure-ui.luau` at 401x778 and tablet | measure json | todo |
| UI3 title row | L4 | `measure-ui.luau` (centre y of X, chip, pill) | measure json | todo |
| UI4 rail | L4 | `measure-ui.luau` rail rects and centres | measure json | todo |
| UI5 tap targets | L4 | `measure-ui.luau` (min size and gaps) | measure json | todo |
| UI6, UI7 card anatomy | L4 | instance count and rects of one owned and one unowned card | measure json | todo |
| UI8 overlaps, tablet row | L4 | `measure-ui.luau` overlap scan | measure json | todo |
| UI9 text load | L4 | text node scan (count, size) | measure json | todo |
| UI10 states on 3 devices | L4 | one capture per state per device (contact sheet) | `reports/<date>-pet-book/` | todo |
| UI11 motion and sound | L4 | Studio: press, tap dark card; reduced motion on | capture notes | todo |
| UI12 contrast | L4 | contrast calc on tokens (script) | check output | todo |
| UI13 mockup compare | L4 | build vs mockup compare images (`docs/workflow.md`, Visual gate) | `reports/<date>-pet-book/compare/` | todo |

Lane layers: UI adds L4 (device matrix 750x381, 401x778, tablet). No economy simulator (no economy change). Risk normal, so no receipt tests.

## Verdict
Ready to approve; three product questions (Q1 to Q3) go to the PO, and each has a recommendation.
1. The book is 5 rarity sections with no chips. Lazy icons (at most 25 set on open at 750x381) and a fixed canvas make 148 cards scroll well. Cards are patched, never rebuilt.
2. The total comes from the Catalog (58 now, 148 after T5). The card builds on T3 `pets-only`, so T3 must commit first.
3. The UI designer could not render the mockup (no browser tool). The main session must render the PNGs and check the "Design review" open points in `docs/ui/pet-book.md` before the builder starts.

## Daniel to approve
- [x] Q1 (PO): aura number on unowned cards? Recommendation: owned cards only (policy PA-3.4: no extra nudge toward a paid-random spin).
- [x] Q2 (PO): the source mark names the wheel family ("Prize wheels") or the wheel with the best odds? Recommendation: the family.
- [x] Q3 (PO): a "new pet" dot on the Pets door: later card or never? Recommendation: a later card, with an opt-out.
- [x] Decision 1: rail of 5 rarity sections (Mine, Common, Rare, Epic, Legendary), no chip row. Recommended.
- [x] Decision 13: apply the three `docs/design.md` proposals below after approval.
- [x] Tablet `MaxPanel.h` 640 to 660 for this window (UI brief recommends it; see Conflicts).

PO 5 answers (2026-11-30, PO decisions under the standing rule on cosmetics, card 105): Q1 owned cards only. Q2 the family ("Prize wheels" now; T8 changes it to the claw word by one Config key). Q3 a later Backlog card with an opt-out. Decision 1 and Decision 13 approved. Tablet `MaxPanel.h` 660 for this window. The builder checks `CompactHeight` against `Config.UIKit` and renders the mockup frames (750x381, 401x778, tablet) before the build, then compares the build to them (visual gate).

## Conflicts for Daniel
No unresolved conflict. The UI brief changes the spec in these places, and the UI brief wins (the build follows the UI brief):
1. Source mark: icon only on the card. The word shows as a tilted tag for 2 s on tap (ten repeated words break the text budget).
2. The unowned "no" sound is `WallBounce` at 0.4 volume, not `Denied` (harsh for a child).
3. The new-pet highlight is a white ring and a spark with no word (`Config.Perks.BannedWords` bans "new").
4. The count pill grows from 36 to 44 high. In portrait (title row 345 px wide) it moves to its own 44 px row over the grid.
5. The selected rail button uses Ink text on pink (white on pink is 2.3:1).
6. Aura numbers read "1.2/min" with one decimal ("/min" is a unit, not a word).
7. Card instances: 12 holds only with one-image sprites for gems and source marks. `DrawnIcons` frames would exceed it.

Open for the PO or builder: the tablet `MaxPanel.h` 640 clips the 4th row by 4 px, and the UI brief recommends 660 for this window. Also check the mockup assumption `CompactHeight 400` against `Config.UIKit`. A real profile always owns the starter pet, so the empty Mine state shows only for a fixture (AC14 still needs the state built).

## Card spec (game-designer, verbatim)

**Turn the Style menu into the Pet Book. Label: UI**

**Summary.** The Style menu becomes the "Pet Book", and the HUD button word becomes "Pets". The book shows every pet in the game: owned pets in colour, unowned pets as dark shapes with their rarity and source. A header count shows "N of T", and the player wears a pet with one tap. The player sees what there is to collect, so the collection becomes the goal (R-0070, ticket T4; builds on T3 `pets-only`).

**Player goal and MDA.**
- Mechanic: browse the book by rarity section, tap an owned pet to wear or remove it, see the gaps as dark shapes.
- Dynamic: players fill the book over many visits and swap their worn pet to show off. The gaps give a self-chosen goal.
- Aesthetic: discovery and expression. Fellowship comes from the worn pet in the venue.
- Needs: competence (strong), autonomy (strong), relatedness (weak in this card).

**Trend fit.** Follows the "Cosmetics and pets" guidance: no "limited" labels, no trading, no variants. A pet with no current source shows a "?" mark, never "Limited", "Soon" or a timer. The book adds no daily hook.

**Code facts checked.** T3 is not built yet (its pack "Built [ ]"). Today `Menus.openCustomize` has 5 categories and 6 chips, the Catalog has 58 pets, T5 and T8 have no code, no `src/shared/PetBook*.luau` exists. Every non-season pet drops from all three ticket wheels (`Catalog.pool(nil)` is one shared pool, only rarity odds differ), so each pet has one honest source: "the prize wheels". `render()` (Menus.luau:816) rebuilds every tile on each `State.changed`: with 148 cards this is the main performance risk.

**Decisions**
1. Rail = sections, no chips. 5 buttons: Mine, Common, Rare, Epic, Legendary, each with owned/total. The chip row goes away (`StyleMenuLayout` chip height 0) and the grid gets that height back. Each rarity section has at most about 50 cards. The rail stays vertical and keeps the last section (lesson 2026-11-04). Mine shows owned pets only: worn pet first, then rarest first, then by name.
2. Book order: rarity sections Common to Legendary, Catalog order in a section. Owned cards and dark shapes keep their place, so a won pet "fills its slot". No "#001" numbers.
3. Unowned card: the same icon tinted to a dark token, the rarity frame and mark, the source mark, no name. A tap does not equip and does not open a wheel. The card plays a short "no" shake and lights its source mark. No spin or shop button on a card.
4. Source: pure `PetBook.sourceOf(item)` returns one key. `starter`: `item.starter`. `season`: the item has a season, equal to `Config.Season.id`, and `Config.Season.Open` is true. `wheels`: no season, not the starter, and some `Config.Wheels` entry has odds above 0 for its rarity. `unknown`: any other item (a T5 pet not yet in a pool, a closed-season pet, a `test` item). Words come from `Config.PetBook.SourceWords`; the season word reads `Config.Season.name`. T8 renames "wheels" to "claw" by one Config key.
5. Total: `T` = Catalog pets that are not retired (`kind == "Pet"` and not `Catalog.isRetired`, the T3 helper). 58 today, 148 after T5. No literal 58 or 148 in `src/`.
6. Aura on a card: `AuraRules.petRate(rarity)` (new) returns aura a minute while worn, from `Config.Aura.Passive.Pet`: Pet[rarity] x 60 / TickSeconds, which gives 0.8, 1.0, 1.2 and 1.4. The worn card lights its flame. The number shows on owned cards only (Q1). The "Adds a little" words go away.
7. Equip: a tap on an owned card fires the existing `Net.event("Equip")` with the id. The server toggles it (`EquipRules.toggle`), so a tap on the worn pet removes it. The card shows a pending state until the next profile push or `Config.PetBook.EquipTimeout`. A second tap during that time does nothing.
8. Hide aura chip stays in the title row with the same code and place (Menus.luau:474-517).
9. HUD door: `Config.Doors.Words.style = "Pets"`. The door id stays `style`, so `DoorLayout` specs keep working. Window title "Pet Book". Door art changes from the shirt to a pet sticker (art request).
10. New pet: the client compares inventories on each `State.set` after the first push. `PetBook.newIds(prev, next)` gives the ids that came in this session. The next book open goes to that pet's section, scrolls it into view and highlights it until the book closes. Reduced motion gives a static highlight. Nothing is saved, no HUD dot (Q3).
11. Performance (148 cards on a phone):
    - The grid uses a fixed `CanvasSize` from pure `PetBook.canvasHeight` (no AutomaticSize).
    - Icons load lazily: an `ImageLabel.Image` gets its id only for rows in `PetBook.visibleRange` (the view plus `Overscan` rows), checked on a `CanvasPosition` change.
    - Cards are built in batches of `BuildBatch` per frame, visible rows first.
    - A profile push patches only the cards whose owned or worn state changed. The book is never rebuilt.
    - Budget: at most 12 instances a card. At most 25 icon ids set on open at 750x381. No frame over 33 ms while the book opens.
    - Rows are not recycled (about 50 cards a section and lazy icons are enough). Recycling is the fallback if L4 fails the budget.
12. Code: new pure module `src/shared/PetBook.luau` with `entries`, `counts`, `sourceOf`, `newIds`, `visibleRange`, `canvasHeight`, `tapAction`, `clean`, `emptyCopy`, `phase`. `Menus` stops using `CustomizeFilter`. Delete `CustomizeFilter.luau` and its spec (only `Menus` requires it). `StyleMenuLayout` keeps its name and gets the card height and a "no chips" path.
13. Proposed `docs/design.md` changes: see the section below.

**Art requests.** `door_pets`: HUD door sticker, a pet peeking over an open book, with the white silhouette variant like the other doors (replaces `door_style`). Pet icons must have a transparent background so the dark tint reads as a shape; any icon that shows as a dark square in the AC5 capture gets a re-export (T5 icons follow the same rule).

**Config.** `Config.Doors.Words.style = "Pets"`. New `Config.PetBook = { CardHeight = 136, Overscan = 1, BuildBatch = 30, EquipTimeout = 3, IconBudgetPhone = 25, InstancesPerCard = 12, SourceWords = { wheels = "Prize wheels", starter = "Free pet", unknown = "?" } }` (words from the UI brief). CardHeight 136 fits 2 rows in the 290 px grid at 750x381. `StyleMenuLayout.ChipCount = 0`. `Categories` stays 5 (Mine plus 4 rarities).

**Metrics.** Book opens per session and share of players who open it in their first session (under 30%: door word or art unclear). Share who wear a non-starter pet within 5 minutes of winning it. Wheel spins within 60 s after closing the book versus without (much higher: the source mark nudges too hard, remove or quiet it). Sections visited per open (almost all on Mine: merge sections).

**Ethics check** (all pass): no loss-framed pressure (no timers, no "limited", gaps are neutral dark shapes); no grinding (no new source of tickets or aura); purchases separate from play (no shop, Robux or spin button on cards; the empty state links only to the wheel menu where odds show); no pay-to-win (aura rate is a disclosed status number, aura never sold, PA-3.5, provided Q1 keeps it owned only); paid random items unchanged (the book is not a spin surface); social pressure positive (private book, no comparison); a 9-year-old with no Robux sees "1 of T" and can win every pet with earned tickets.

**How to test.** Offline: `lune run tests/run petbook`, `stylemenulayout`, `aurarules`, `doorlayout`. Studio, one stretch with the lock: `measure-ui.luau` at 750x381, 401x778 and tablet; dev command `menu customize` on a fresh profile ("1 of T") and on a fixture profile with 148 owned pets; count icon ids and instances, time batches; tap equip and unequip; `wheelresult` then open for the new-pet highlight; one capture per section at 750x381. The UI review runs the design-review lens and the 2026-11-25 eyes-on checklist.

**Expected files.** `src/shared/PetBook.luau` (new), `src/shared/StyleMenuLayout.luau`, `src/shared/AuraRules.luau` (`petRate`, after T3 commits), `src/client/Menus.luau`, `src/client/State.luau` (loaded flag, previous inventory), `src/client/Icons.luau` (`door_pets`), `src/shared/Config.luau`, delete `src/shared/CustomizeFilter.luau` and `tests/specs/customizefilter.spec.luau`; specs `petbook` (new), `stylemenulayout`, `aurarules`.

**Risk outside this card.** The dark-tint shapes depend on pet icons with transparent backgrounds. The 58 current icons are not checked; the AC5 capture will show it.

## UI brief
Files: `docs/ui/pet-book.md` (brief) and `docs/ui/pet-book.html` (mockup; `#only=<frame id>` shows one frame; frame ids are in the brief). Not rendered yet.
- Phone landscape 750x381 first: title row (X, "Pet Book", count pill "N of T", Hide aura chip), a 5-button vertical rail, a 564x289 grid of 104x136 cards, at least 10 cards visible.
- Cards: owned (colour, 2-line name, aura "1.2/min", gem by rarity), worn (flame), pending, new (white ring and spark), unowned (dark shape, gem, source mark, no name), loading, empty Mine.
- Copy: `SourceWords` wheels = "Prize wheels", starter = "Free pet", unknown = "?". Sounds: BrickPop, Point, Collect, WallBounce.
- Quality score: Clarity 4, Feedback 4, Reward 4, Visual 4, Motivation 5, Mobile 4, Polish 4, Immersion 4, Text load 5, Fun 4. Nothing under 4.
- Design review lens and `frontend-design` skill: the designer lists open points under "Design review" in the brief; a render check is still needed.

## Economy check
No economy change: no payout, cap, boost, wheel price or odds, refund, snack price, Robux product or round length changes. `economy-analyst` was not run.

## Proposed docs/design.md changes
Apply only after approval.
- (a) The cosmetics section names the Pet Book as the collection screen and "Pets" as its HUD door.
- (b) New rule: a pet with no current source shows "?", never "limited" or a date.
- (c) New rule: aura numbers show on owned pets only, never next to a spin or a purchase.

## Trello description (paste-ready, under 15 lines)
T4 pet-book (R-0070): the Style menu becomes the "Pet Book". HUD button "Pets". Lane UI, Sonnet builder. Needs T3 pets-only first.
- All pets in 5 rarity sections (Mine, Common, Rare, Epic, Legendary). Count "N of T" from the Catalog.
- Owned pets in colour with aura per minute. Unowned pets are dark shapes with rarity and source. Tap to wear or remove.
- 148 cards scroll well: fixed canvas, lazy icons (at most 25 set on open), patch not rebuild.
- Keep the Hide aura chip. No Robux, no "limited" text.
- AC1 to AC16 and UI1 to UI13 in the pack. Pack: docs/cards/pet-book.md
- UI: docs/ui/pet-book.md and docs/ui/pet-book.html
- Open: Q1 aura number on unowned cards (no), Q2 source word (wheel family), Q3 new-pet dot (later).

## Fix notes (fx1, 2026-11-30)

- AC10 and UI1 failed at the Menus gui size 750x323 (the top bar takes part of the screen). The fix: on a short screen the card is `Config.PetBook.CompactCardHeight` (112 px, art 52 px) and the compact panel is 98 percent of the height. 750x323 now shows 2 whole rows (grid 240 px). 750x381 shows 2 whole rows (grid 297 px). Rail buttons are 56 px, with 3 px gaps at 750x323.
- Tablet and desktop keep 136 px cards. Not verified in Studio (the 3D view is blank): measure with `scripts/studio/measure-ui.luau`.
