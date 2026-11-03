# Card pack: Bring the menus up to the arcade kit (menus-kit-pass)
Slug: menus-kit-pass · Trends brief: current (review by 2026-12-31) · Date: 2026-11-02
Lane: UI
Risk: normal

Why normal: client-only UI. No payouts, prices (snack prices stay as in `Snacks.luau`), caps, wheel odds or Robux products change; nothing changes in `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema` or `Net`. The Shop keeps the same `BuyProduct` call. `economy-analyst` not needed. **If the build finds the Shop purchase path or a remote must change, stop: the card becomes Risk high.**

Quality lessons applied (`docs/quality-lessons.md`): the overlap row (layout map, no-overlap table, every state at three sizes, declared `IntendedOverlap`); the usability/consistency row (`hangout-ui-style` rubric, real kit parts); the bar-of-top-Roblox-games row; the prize-wheel visibility row (odds stay shown); ask-for-approvals-in-chat. Design review lens (`docs/design-review-lens.md`) run on the current windows as a baseline by `game-designer` (Q1, Q2, Q3, Q8, Q9 fail today) and by hand on the mockup by `ui-designer` (passes Q1-Q8, Q9 a watch item). The `frontend-design` skill could not be loaded by either agent (see UI brief).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] in part, 2026-11-02, in chat: D1 one pack with six slices (K0 to K5, each its own card and commit), D2 wait for the icon art (no emoji ships), C2 and C3 allowed; D3 to D12 and C5 to C10 still to be put to Daniel before the build |
| Built | [ ] |
| Code review (docs/reviews/menus-kit-pass-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked after build, if Economy lane | n/a (no economy change) |
| Playtested, if player-facing | [ ] |

## Acceptance criteria
[spec] from `game-designer`; [ui] from the brief (listed under "UI brief" and in `docs/ui/menus-kit-pass.md`). G applies to every window a slice touches. Devices: phone landscape 750x381 (safe 750x323), phone portrait 401x778 (401x720), tablet 1375x1032 (1375x974). Where the UI brief changes a number below, see Conflicts for Daniel; the brief's number wins only if Daniel agrees.

**G, every window (checked per slice)**
- [ ] G-a [spec] Every tap target in the touched windows is at least 44x44 px on all three devices, in every state.
- [ ] G-b [spec] Every rendered text is at least 16 px (`Config.UIKit.MinText`). Every scaled label has `MinTextSize` >= 16, nothing shrinks below 16, no label reports `TextFits = false`.
- [ ] G-c [spec] No unintended overlap, off-screen or clipped element in any state on any device, on the window's own gui and with every enabled gui together. Only the pairs in the no-overlap table are allowed.
- [ ] G-d [spec] At most 3 distinct text sizes per window (needs kit changes, see C3).
- [ ] G-e [spec] Text budget (`ArcadeKit.wordCount`, not counting item, snack, game and product names or numbers): title <= 3 words; a button is 1 word or an icon (plus a number); no sentence over 8 words; words visible at once <= 20; exemptions as in D6.
- [ ] G-f [spec] `Menus.luau` contains no emoji and no arrow glyphs ("🎟", "✓", "‹", "←", or any codepoint at U+2190 or above other than "·" and "…"). It does not use `snack.icon` as text. Every pictogram is drawn through `UI.icon(<Icons key>)`.
- [ ] G-g [spec] **Blocked on art (D2):** every `Icons` entry used by these windows has an uploaded `id`, so no emoji renders as final art. Pending: `ticket`, `check`, `list`, `spinner`, `paw`, `hat`, `wings`, `footprints`, `swap`, `pin`, `emote`, `hanger`, `bolt`, `frame`, `shield`, `note`, `gift`, and the new snack entries. Also needs `UI.chunkyButton` to draw an image icon when the entry has an id (today it always draws text).
- [ ] G-h [spec] `Menus.luau` has no `UI.button(` and no `UI.panel(`. Every button is a `UI.chunkyButton`, a `UI.arcadeButton` or a kit tile with press feedback.
- [ ] G-i [spec] Each window is a `UI.cabinetPanel`: plate with marquee and icon Close (`arcadeButton`, icon `close`); icon Back where there is a parent screen; trim pink for Prizes, orange for the Snack Bar, Chrome for the others.
- [ ] G-j [spec] Each window has one hero, a descendant named `Hero` that is art (not text), covering >= `Config.UIKit.HeroMinShare` (0.2) of the panel area on all three devices (unless D5 is decided (b) for phone landscape).
- [ ] G-k [spec] Regression: wheel list, spin, reveal, Quests and Results still show 0 unintended overlaps on all three devices after the kit changes in `UI.luau`, `UIArcade.luau`, `Perks.luau`.

**K0 Overlaps first (audit 5, 6, 9, 10, 11, 12)**
- [ ] K0-a [spec] `Perks.token` root carries `IntendedOverlap` ("perk badge on the item art corner"). Prizes and Customize audit: token-over-art and glyph-over-tile pairs listed as intended, 0 unintended.
- [ ] K0-b [spec] Every perk token >= `Config.UIKit.PerkTokenMin` (28 px): legend, tiles, rack. Glyph text bounds fit the icon box (box >= 16 px); no glyph-wider-than-label finding.
- [ ] K0-c [spec] `Door.luau` `Badge` frame carries `IntendedOverlap` ("badge on the door sticker"). HUD idle: 0 unintended pairs.
- [ ] K0-d [spec] `UI.wheelArt` root carries `IntendedOverlap` with `IntendedScope = "inside"`. Gallery wheel: 0 unintended pairs.
- [ ] K0-e [spec] `Hud/ShopPlus` renders the uploaded "+" image inside its 30x30 box; a glyph fallback's text bounds fit the box.
- [ ] K0-f [spec] A ticket stub's value fits its label box at >= 16 px, >= 2 px clear of the perforation, for `big` ("+1,234", "+12,345", "+123,456", "+1,234,567"), `hud` (1,234,567), `title` (99,999). (Today the big stub box is 109 px and the title stub 58 px; "2,120" already overflows the title stub; the brief adds `ArcadeKit.formatShort`.)
- [ ] K0-g [spec] Results card with gains 0, 1,234, 12,345, 1,234,567: 0 unintended overlaps on all three devices; stub notches declared art of the stub (scope "inside"), next element clear of them. Needs a layout-only change to Results (see C2).

**K1 Shared shell**
- [ ] K1-a [spec] `window(title, maxSize, opts)` builds `UI.cabinetPanel`; every Menus window opens through it.
- [ ] K1-b [spec] Close is the plate's 44 px icon button. Back is the plate's 44 px icon button on Prizes (to the wheel list) and on guide pages (to the How to Play list).
- [ ] K1-c [spec] `MenuLayout.compute(safe, view, opts)` is pure. For views `prizes`, `customize`, `emotes`, `shop`, `snack`, `help`, `guide`, in modes short, narrow, wide, it returns named rects incl. `Hero`, `List`, `Footer`, `Action`. Menus sizes its frames from it.
- [ ] K1-d [spec] Errors and notices inside a window show as a plate message for `Config.WheelSpin.MessageSeconds`, then restore the title. No toast over an open window. (UI brief: with a tone badge icon, see D12.)
- [ ] K1-e [spec] `DevCommands("menu", "prizes")`, `("menu","prizes:Epic")`, `("menu","guide")`, `("menu","guide:Snake")` open those screens through the real Menus (Studio only).
- [ ] K1-f [spec] `tests/specs/menulayout.spec.luau` no longer pins source strings from `Menus.luau`; it checks `MenuLayout` rects or is replaced by `menuwindows.spec.luau`.

**K2 Prizes & odds**
- [ ] K2-a [spec] Title is the wheel name (<= 3 words) at >= 16 px. Back and Close are 44 px.
- [ ] K2-b [spec] Policy screen intact: before any spin, every prize, each rarity's odds, each prize's odds, "Coming soon" for an empty rarity and the rounding note (wording unchanged).
- [ ] K2-c [spec] Action states are a chunky button with a ticket-stub cost, matching the wheel list: can afford = primary "Spin"; can't afford = goal bar with ticket icon and "N more"; no prizes = "Coming soon" disabled; spinning = loading then disabled; failed spin = plate message.
- [ ] K2-d [spec] Every Catalog item name fits a prize tile at 16 px on at most 2 lines on all three devices.
- [ ] K2-e [spec] Tiles draw the item on a neutral disc with a rarity ring (D11). Owned shows the `check` icon.
- [ ] K2-f [spec] Opening Prizes from a rarity chip shows that rarity's section at the top (D8); the Prizes hero also has four rarity keys that jump the list.

**K3 Customize + Emotes**
- [ ] K3-a [spec] A Customize tile is itself the Equip button (D7): press pop, tap equips, hold 0.5 s shows the perk line without equipping. Equipped and "use in Emotes" states use icons, not "✓" or a sentence. (Brief C5: an emote tile opens Emotes instead of a toast.)
- [ ] K3-b [spec] Customize hero shows overall owned/total (n/N) and updates when an item is won.
- [ ] K3-c [spec] Empty and filtered-empty states each show one action ("Spin" opens the Prize Wheels; clear filters). Neither is a dead end.
- [ ] K3-d [spec] Emote tiles are kit tiles (emote icon, rarity ring, name >= 16 px). Tap plays the emote and closes. While seated, a plate message shows and the window stays open.
- [ ] K3-e [spec] Emotes empty state shows one action to the Prize Wheels.

**K4 Shop + Snack Bar**
- [ ] K4-a [spec] Shop states lay out with no overlap: loading, unavailable, restricted, both packs, a "Coming soon" disabled pack, a pending purchase.
- [ ] K4-b [spec] Both pack buttons are `chunkyButton`, role secondary, same size, showing the server's Robux price. No gold/primary button, no mascot on the Shop.
- [ ] K4-c [spec] Purchase path unchanged: same `BuyProduct(key)` call, pending lock, settle on `PromptProductPurchaseFinished` or `Config.Shop.PromptTimeoutSeconds`; a refused purchase gives a plate message.
- [ ] K4-d [spec] Shop footer keeps both facts (tickets spin wheels with random prizes and odds shown; everything can be earned by playing) in at most 2 sentences of <= 8 words, with an icon (D10).
- [ ] K4-e [spec] Every Snack Bar Buy button >= 44 px tall, price as ticket stub or icon, not emoji.
- [ ] K4-f [spec] Snack Bar hint <= 8 words (brief C7: 6-word plate message once per session); every snack note >= 16 px.
- [ ] K4-g [spec] Can't-afford reads without colour alone: disabled button plus icon and the missing number. Holds with 0 tickets, some affordable, and 1,234,567 tickets.
- [ ] K4-h [spec] Each snack in `Snacks.luau` names an `Icons` entry (D3). Prices unchanged. Rendering is G-g (blocked).

**K5 How to Play**
- [ ] K5-a [spec] Each row is a kit tile with the game's visual (D9) and name >= 16 px. Every game in `HowToPlay` fits on all three devices.
- [ ] K5-b [spec] Guide pages use <= 3 text sizes, all >= 16 px; scroll with nothing clipped; Back on the plate; hero shown (Tix, "point").

**[ui] criteria** are in `docs/ui/menus-kit-pass.md` (measurable, per window and device, layout arithmetic, rubric U1-U12 and S1-S8 answered). Each [ui] row maps to the G/K rows above; the L4 device matrix covers them.

## Test plan
New code and specs: pure `src/shared/MenuLayout.luau` run through `tools/rbxtest/studio/overlap.luau` like `wheellayout.spec`; `tests/specs/menuwindows.spec.luau` (view x mode x state on 750x323, 401x720, 1375x974); `ArcadeKit.stubFontSize` tested in `tests/specs/arcadekit.spec.luau`; `tests/specs/menukit.spec.luau` (source and data scans). L0 `scripts/check.sh` runs for all rows. L4 states per screen: Prizes (can afford, can't, coming soon, spinning, error, perk legend on/off, long names, owned); Customize (0, filtered empty, 1, 150 items, equipped, perk rack worn/paused, pressed, held); Emotes (empty, 1, 12, long name, seated); Shop (loading, error, restricted, both, disabled, pending); Snack Bar (0 tickets, some affordable, 1,234,567, pressed, pending, refused); How to Play (list, long guide); Results (gains 0, 1,234, 12,345, 1,234,567).
L4 procedure: take the Studio lock; per device run `DevCommands("menu", "<wheels|shop|customize|emotes|help|snack|prizes|guide>")`, set state with `("tickets", n)` and `("resetProfile")`, run `scripts/studio/overlap-audit.luau` (own gui, then all guis) and `scripts/studio/measure-ui.luau`. Lane UI adds the L4 device matrix; Risk normal, so one `code-reviewer` pass plus re-review of fixes. No L3 (no world change), no L2 (no server change).

| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| G-a taps >= 44 | L1 + L4 | `lune run tests/run menuwindows`; uicheck tap size | check output; `reports/<date>-menus-kit-pass/uicheck.json` | todo |
| G-b text >= 16, no shrink | L1 + L4 | `menukit` MinTextSize scan; uicheck text size, TextFits | same | todo |
| G-c no unintended overlap | L1 + L4 | `menuwindows`; `overlap-audit.luau` own and all guis | `.../overlap-<screen>-<device>.json` | todo |
| G-d <= 3 text sizes | L4 | `measure-ui.luau` size histogram | `.../measure.json` | todo |
| G-e text budget | L1 + L4 | `menukit` wordCount; reviewer visible word count | check output; ui review | todo |
| G-f no emoji or arrows in source | L1 | `menukit` source scan | check output | todo |
| G-g no emoji rendered | L1 | `menukit` Icons id list (pending ids reported) | check output | blocked (art) |
| G-h no UI.button / UI.panel | L1 | `menukit` source scan | check output | todo |
| G-i cabinet panel and trim | L4 | instance check (Plate, Close, Back, NeonTrim colour) | `.../kit.json` | todo |
| G-j hero >= 0.2 | L1 + L4 | `menuwindows` Hero share; measured `Hero` area | check output; `.../measure.json` | todo |
| G-k regression of shared screens | L4 | `overlap-audit` wheels list, spin, reveal, Quests, Results | `.../regression.json` | todo |
| K0-a perk token declared | L4 | `overlap-audit` Prizes, Customize | `.../overlap-*.json` | todo |
| K0-b token >= 28, glyph fits | L1 + L4 | `menukit` Config key use; TextBounds <= icon size | check output; json | todo |
| K0-c door badge declared | L4 | `overlap-audit` HUD idle x3 | json | todo |
| K0-d wheelArt declared | L4 | `overlap-audit` UIKitGallery wheel | json | todo |
| K0-e ShopPlus fits | L4 | measure `Hud/ShopPlus` | json | todo |
| K0-f stub value fits | L1 + L4 | `arcadekit` stubFontSize cases; measured TextBounds | check output; json | todo |
| K0-g Results no overlap | L4 | `overlap-audit` Results x 4 gains x 3 devices | json | todo |
| K1-a window is cabinetPanel | L1 | `menukit` source scan | check output | todo |
| K1-b Close/Back 44 on plate | L1 + L4 | `menuwindows` plate rects; instance check | check output; json | todo |
| K1-c MenuLayout pure, used | L1 | `menuwindows` | check output | todo |
| K1-d plate messages | L4 | trigger 0-ticket spin, refused snack, seated emote | screenshots, json | todo |
| K1-e dev menu names | L4 | `DevCommands("menu","prizes:Epic")` etc. | console log | todo |
| K1-f no source pins | L1 | `menulayout`/`menuwindows` | check output | todo |
| K2-a title, Back | L1 + L4 | `menuwindows` prizes; measure | check output; json | todo |
| K2-b odds intact | L1 + L4 | `lune run tests/run wheel`; open each wheel | check output; screenshot | todo |
| K2-c action states | L4 | `("tickets", 0/49/500)` on Prizes | json, screenshots | todo |
| K2-d names fit tiles | L1 + L4 | `menukit` Catalog name widths; TextFits | check output; json | todo |
| K2-e neutral disc, check icon | L4 | instance check on tiles | json | todo |
| K2-f scroll to rarity | L4 | tap Epic chip or key, read CanvasPosition | json | todo |
| K3-a tile is the button | L4 | tap, hold 0.5 s, read Equip state | console, json | todo |
| K3-b n/N hero | L4 | `("resetProfile")`, grant item, read hero text | json | todo |
| K3-c empty states with action | L4 | `("resetProfile")`; filter to nothing | screenshots | todo |
| K3-d emote tiles | L4 | play emote; seat and retry | console | todo |
| K3-e Emotes empty action | L4 | `("resetProfile")` | screenshot | todo |
| K4-a Shop states | L4 | stub GetShop fail/restricted via plugin copy; pending | json | todo |
| K4-b same role, no mascot | L1 + L4 | `menukit` scan; instance check | check output | todo |
| K4-c purchase path unchanged | L1 | `menukit` scan for `BuyProduct`, `PromptProductPurchaseFinished`, `PromptTimeoutSeconds`; code review | check output; `docs/reviews/menus-kit-pass-code.md` | todo |
| K4-d footer facts and budget | L1 | `menukit` wordCount on footer | check output | todo |
| K4-e Buy >= 44, no emoji | L1 + L4 | `menuwindows` snack rects; uicheck | check output | todo |
| K4-f hint and notes | L1 + L4 | `menukit`; measure | same | todo |
| K4-g can't afford | L4 | `("tickets", 0 / 6 / 1234567)` | json, screenshots | todo |
| K4-h snack icon keys, prices | L1 | `menukit` (Icons key per snack; prices equal current table) | check output | todo |
| K5-a rows | L1 + L4 | `menuwindows` help; measure | check output; json | todo |
| K5-b guide pages | L4 | `("menu","guide:<each>")`, measure | json | todo |

## Verdict
Needs decisions: the design is complete and consistent (spec and brief agree on every window; both agents scored Immersion and Text load 4), but Daniel must settle the split, the pending-icon fallback and four places where the UI brief changes the spec (C2, C3, C5-C10).
1. Ship as one pack with six slices (K0 overlaps first, K1 shell, K2-K5 per screen), each its own card and commit.
2. Most icons are still emoji until art is uploaded: the source gets clean now, G-g stays blocked on a "Daniel: upload UI icons" card.
3. K0-g (Results) cannot pass on portrait without a small layout-only change to the Results card, which the request called out of scope (C2).

## Daniel to approve
- [ ] D1 One pack or several. Options: (a) one pack, slices K0-K5, each its own card and commit; (b) six packs; (c) one card. **Recommend (a)**: one layout module and mockup are shared; each slice fits one sitting. Build order K0, K1, then K2-K5 in any order, `ui-reviewer` Part 2 after each.
- [ ] D2 Icons still drawn as emoji until art exists. (a) ship with glyph fallback, G-g blocked, add a "Daniel: upload UI icons" Backlog card; (b) wait. **Recommend (a)** (ticket icon matters most).
- [ ] D3 Snack pictures. (a) 7 per-snack `Icons` entries (white PNG), glyph fallback meanwhile; (b) 2 generic; (c) item art captured from 3D models. **Recommend (a)**, (b) for snacks with no free icon; (c) later.
- [ ] D4 Hero per window: Prizes odds pie; Customize `door_style` sticker + n/N; Emotes `door_emotes` sticker; Shop ticket stub/dispenser (no mascot); Snack Bar snack/sticker with orange trim (sticker needs upload); How to Play Tix "point". **Recommend as listed.** Avatar viewport for Customize is a later card.
- [ ] D5 Hero size on phone landscape: (a) keep 0.2 share with a ~200 px left column; (b) waive. **Recommend (a)**; `ui-designer` confirmed no list under 3 visible rows (Snack 3.5, Help 3.2); grids show ~1.3 rows either way, hero costs columns (4 per row, not 6).
- [ ] D6 Text budget exemptions: Prizes policy note and refund line; How to Play guide pages. **Recommend exempt both**; guide copy rewrite is a later card.
- [ ] D7 Customize tiles' invisible Equip overlay: (a) keep and declare; (b) tile root is the button. **Recommend (b).**
- [ ] D8 Rarity chip on the wheel list: scroll Prizes to that rarity. **Recommend yes**, plus (brief) four rarity keys beside the odds pie that jump the list.
- [ ] D9 How to Play row visual: (a) game identity colour bezel + seat pips in code; (b) per-game icons (upload). **Recommend (a) now.**
- [ ] D10 Shop footer: two short lines (<= 8 words each) with both facts and an icon, wording "odds shown"; needs a `roblox-policy-compliance` check before ship. **Recommend yes.**
- [ ] D11 Neutral tile discs with rarity ring on Prizes and Customize (trends guidance). **Recommend apply.**
- [ ] D12 Errors inside a window as plate message (not toast). **Recommend yes, with the brief's change**: a tone badge (close/check/help icon), text in the normal colour (red on the plate is 3.9:1).
- [ ] C2 Allow a layout-only change to the Results card (content in a list, drop aspect constraint, clip stub notches inside the stub) so K0-g passes on portrait. **Recommend yes.**
- [ ] C3 Allow kit changes needed for "3 text sizes": fixed plate title/button text, title stub font 22 to 20, mini stub 18 to 16 (also changes the wheel list, so it is in the G-k regression), icon glyph labels excluded from the size count. **Recommend yes.**
- [ ] C5-C10 behaviour changes in the brief: Customize emote tile opens Emotes (C5); Snack Bar hint becomes a 6-word plate message once per session (C7); Shop rows drop the product name, the "+100" and pack picture say it (C8); panel max sizes up to 960x640 for Prizes and Customize (C9); shorter Shop unavailable/restricted messages (C10). **Recommend yes to all.**

## Conflicts for Daniel
Agents disagreed on nothing that stayed unresolved; the UI brief departs from the spec in the following places (all listed above for approval, none is a pillar or ethics break):
- C2 Results: K0-g needs a layout-only change to a card the request called out of scope.
- C3 3 text sizes: needs the stub-font and plate-text kit changes above, touching the wheel list (regression).
- C5, C7, C8, C9, C10: behaviour/copy/size changes listed in D-C above. Minor: C1 (Modal already covers HUD/touch overlaps), C4 (numbers allowed inside a hero), C6 (Snack Buy shows ticket and price, no word "Buy"), C11 (no change).
- Spec corrections from `src/`: `UI.chunkyButton` always draws its icon as text, so uploaded icon art would never show on a button (must be fixed in the kit for G-g); `UI.formatShort` does not exist (the brief adds `ArcadeKit.formatShort`).
- Known nits in the brief and mockup (the ui-designer had no edit tool): the mockup adds an "equipped" check badge when a Prizes tile is tapped (Customize only is right); one no-overlap table cell has messy arithmetic, the real numbers are Back 4..48, Title 56..486, Stub 498..610, Close 618..662. Fix before build.
- Shared files `UI.luau`, `Main.client.luau`, `WheelMenu.luau` are modified in the working tree by another session: the builder must `agent-claims check` them first.

## Card spec
(From `game-designer`; acceptance criteria and test plan are consolidated above.)

**Summary.** The Prizes & odds, Customize, Emotes, Shop, Snack Bar and How to Play windows (`src/client/Menus.luau`) get the same arcade kit the wheel menu already uses: a cabinet panel with a marquee plate and an icon Close/Back; chunky buttons and one hero picture per window; 44 px tap targets and text of at least 16 px; copy that fits the text budget; pictograms from `Icons` instead of emoji. As Daniel decided, the overlaps come first: the badge and art layers (perk token, door badge, wheel art) are declared as intended overlaps, the perk token glyph gets a size that fits, and the Results ticket stub fits 4 to 7 digit gains.

**Player goal & MDA.** Mechanic: every window has the same frame, the same Close/Back place, one obvious primary action, a picture to recognise it by and pictograms where words were. Dynamic: players find the action without reading, tap it first time on a phone, and move between windows without re-learning. Aesthetic: a polished arcade, competence and being "in" the venue. Needs: competence strong (readable states such as "can't afford: 12 more", owned/equipped, n/N count); autonomy OK (filters stay, nothing pushed); relatedness not touched.

**Trend fit.** `docs/trends.md` (last run 2026-11-01, review by 2026-12-31, not passed). Follows the ui-designer guidance: phones first, readable without chat, "silhouette and rarity colour first, a Pets n/N shelf count, no new/limited tags". Pet tile backgrounds stay neutral: `UI.itemArt` today tints the art box in the rarity colour (`BackgroundTransparency 0.7`); it becomes a neutral Ink disc with a rarity ring like the wheel menu's `itemDisc`. Follows the game-designer guidance: no limited labels; Emotes stays one tap per emote. No other trend applies.

**Verified against the working tree (2026-11-02).** Still present in `Menus.luau`: 8 `UI.button` sites (Close in `window()`, Back and Spin in Prizes, Emote tiles, Shop Buy, Snack Buy, guide Back, How to Play rows); Prizes Back 80x36 "‹ Back"; Snack Buy buttons 0.8 of a 48 px inner row, about 38 px; Snack Bar text at 15 px (hint, notes); guide 15 and 17 px; emoji/arrows `"Spin · %d 🎟"`, `"Need %d more 🎟"`, `"Buy · %d 🎟"`, `snack.icon` (🍟🌽🍕🥯🍧🥨🥤), `"Owned ✓"`, `"Equipped ✓"`, "‹ Back", "← Back"; Shop footer 28 words; Snack hint 13 words. The Prizes title is already the wheel name (3 words max) but has no `MinTextSize`, so on portrait it can scale below 16. Finding 5 mostly done: `WheelMenu` declares the spin wheel and pies; static `UI.wheelArt` in `UIArcade.luau` is undeclared (only `UIKitGallery` uses it). Finding 9 open (`Door.luau` `Badge`). Finding 11 open (`Perks.token(kind, 20)` gives a 12 px icon box; `UI.icon` draws the glyph at min 16). Finding 12 may be fixed (`Icons.plus` has an image id): verify. Finding 10 open. Most icons are still emoji: only `door_*` and `plus` have uploaded ids; snacks have no `Icons` entries.

**Split and order.** One pack, six slices: K0 Overlaps (independent, small); K1 Shared shell (`window()` becomes a cabinet panel, pure `MenuLayout`, plate messages, dev-command names); K2 Prizes & odds; K3 Customize + Emotes; K4 Shop + Snack Bar; K5 How to Play. K0 ships before or with K1; K2-K5 each need K1.

**Design choices.** Sizes live in pure `src/shared/MenuLayout.luau` like `WheelLayout` (not Config; the one tunable is `Config.UIKit.PerkTokenMin = 28`). Errors show on the plate (the wheel menu's `plateMessage`), not as a toast over the panel. Prizes uses the wheel list's affordability pattern (primary Spin with cost as mini ticket stub, or the goal bar; `goalBar` exported from `WheelMenu`). Neon trim only where the player can walk: Prizes pink, Snack Bar orange, the rest neutral Chrome; menus are not venue zones so `docs/venue-aesthetic-map.md` does not apply; no cream. Shop: both packs same secondary role and size; no Tix mascot; hero is a plain ticket stub/dispenser, no idle animation; purchase path unchanged. Dev commands: `DevCommands("menu", …)` gains `"prizes"` (`"prizes:Epic"`) and `"guide"` (`"guide:<GameType>"`), Studio only.

**Out of scope.** The wheel menu (except exporting `oddsPie` and `goalBar`); `Modal.luau`; the overlap finder; touch controls; the Results fly-in and the rest of the Results card (only the stub value, plus C2 layout change if approved); Quests, Mog, Gift panels; finding 19; rewriting guide copy (D6); the Customize avatar viewport (D4).

**Art requests.** White PNG UI icons (Lucide or Tabler MIT, Kenney CC0), uploaded to the group: `ticket`, `check`, `list`, `spinner`, `gift`, `paw`, `hat`, `wings`, and the perk kinds (`footprints`, `swap`, `pin`, `emote`, `hanger`, `bolt`, `frame`, `shield`, `note`). 7 snack icons (fries, nachos, pizza slice, bagel, slush cup, pretzel, soda cup). One full-colour Snack Bar sticker in the door-sticker style. Optional later: per-game icons.

**Config.** New: `Config.UIKit.PerkTokenMin = 28`. `Snacks.luau` gains an icon key per snack, prices unchanged.

**Metrics.** Time from open to first action on a phone (Prizes to Spin, Snack Bar to Buy, Customize to Equip) <= 5 s, no missed taps. `CosmeticEquipped` per session holds or rises. Snack purchases per session hold or rise. Share of IAP in first 10 minutes unchanged (ethics guard).

**Ethics check.** All pass: no loss framing, timers or limited/new tags; caps untouched; Shop only opens from the ticket counter, both packs secondary and same size, no mascot or gold, no shop link on Prizes or the reveal; no pay-to-win; Prizes & odds still lists every outcome with odds and the rounding note before a spin; `ArePaidRandomItemsRestricted` handling unchanged; shortened Shop footer gets a `roblox-policy-compliance` check; a 9-year-old with no Robux can use every window.

**How to test.** Offline: `lune run tests/run menuwindows`, `menukit`, `arcadekit`, `wheel`, then `scripts/check.sh`. Studio: lock, sync check, playtest per device; open each window with `DevCommands("menu", …)`; set states with `("tickets", n)` and `("resetProfile")`; `overlap-audit.luau` (own gui and all guis) and `measure-ui.luau`; regression on wheel list, spin, reveal, Quests, Results; screenshots for the design-review lens.

*Original request:* quoted in full in the task from the main session (menus-kit-pass, 2026-11-02).

## UI brief
Files: `docs/ui/menus-kit-pass.md` and `docs/ui/menus-kit-pass.html` (mockup of all six windows plus the Results stub, at the three sizes).
- Every window is a cabinet panel with a marquee plate (icon Close, icon Back where there is a parent), one named `Hero` art, chunky buttons, errors on the plate with a tone badge icon.
- Layout map, arithmetic, states table and no-overlap table per window and device (phone landscape 750x323 with a ~200 px hero column; portrait 401x720; tablet 1375x974). Allowed overlaps: marquee bulbs on the plate, perk token on item art, odds pie internals, stub notches, door badge.
- Heroes: odds pie (Prizes, with four rarity keys), style sticker + n/N (Customize), emotes sticker, ticket dispenser (Shop), snack counter (Snack Bar), Tix "point" (How to Play).
- Quality score: Clarity 4, Feedback 4, Reward moments 4, Visual appeal 4 (3 until the pending icons are uploaded), Motivation 5, Mobile and access 4, Polish and cost 4, **Immersion 4, Text load 4**.
- Design lens: passes Q1-Q8; Q9 (generic defaults) a watch item.
- **frontend-design skill: could not be loaded by `ui-designer`.** `.claude/agents/ui-designer.md` lists `frontend-design:frontend-design` under `skills:` and `Skill` under `tools:`, but in the run there was no Skill tool among its functions, and only the other six skills were preloaded (hangout-ui-style, roblox-ui, game-ui-ux, roblox-game-ux, game-feel, player-motivation). It ran `docs/design-review-lens.md` by hand. `game-designer` could not load it either. The `skills:` entry did not work for this plugin skill in a subagent.

## Economy check
No economy change (no payouts, caps, prices, boosts, wheels, refunds, snack prices, Robux products or round length). `economy-analyst` not run.

## Proposed docs/design.md changes
1. UI/UX section: add "Menu windows are cabinet panels (`UI.cabinetPanel`): a marquee plate with an icon Close and, where there is a parent screen, an icon Back; chunky buttons; one hero picture; laid out from the pure `MenuLayout` and checked at the three project sizes. Errors show on the plate."
2. Shop access section: amend the footer line to "...and that everything can be earned by playing, in at most two short lines (8 words each)".
3. Cosmetics, item icons: add "Tiles and reveals draw the icon on a neutral disc with a rarity ring (trends brief: neutral tile backgrounds)", in place of the rarity-tinted glow.
4. Paid random items: add "Prizes & odds keeps its policy wording outside the text budget."

## Trello description (paste-ready, under 15 lines)
Menus kit pass (UI lane, Risk normal): bring Prizes & odds, Customize, Emotes, Shop, Snack Bar, How to Play and the Results stub up to the arcade kit.
Slices (own card each): K0 overlaps (declare perk token, door badge, wheelArt; glyph size; stub fits 4-7 digits), K1 shared shell (cabinet panel, icon Close/Back, pure MenuLayout, plate messages), K2 Prizes, K3 Customize+Emotes, K4 Shop+Snack Bar, K5 How to Play.
Criteria: all taps >= 44 px; text >= 16 px, <= 3 sizes; text budget; no emoji/arrows in source (rendered emoji blocked on icon art); no UI.button; one Hero per window >= 0.2 share; 0 unintended overlaps at 750x323, 401x720, 1375x974.
Blocked: icon art upload (see "Daniel: upload UI icons").
No economy, save data or Robux change; Shop purchase path unchanged.
Pack: docs/cards/menus-kit-pass.md · UI: docs/ui/menus-kit-pass.md and .html
