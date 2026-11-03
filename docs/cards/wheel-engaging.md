# Card pack: Show what the prize wheels can give
Slug: wheel-engaging · Trends brief: current (review by 2026-12-31) · Date: 2026-11-02
Lane: Risk normal, UI + art (strictest that applies: UI, with world art so L3 as well)
Risk: normal

Why normal: the card changes wheel visuals, layout, sounds and venue decor only. It does not touch `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema`, `Net` remotes, payout or ticket paths, or Robux products, and it changes no odds, cost or pool. The rarity for the landing comes from the existing `WheelResult` fields (`Catalog.get(result.itemId).rarity`). **If the build finds it needs a new remote or a new `WheelResult` field, stop: the card becomes Risk high** (code-reviewer on Opus plus a re-review). `economy-analyst` was not run: nothing in its scope changes (the spin animation grows by 0.15 s; the server cooldown stays 3 s).

Quality lessons applied (docs/quality-lessons.md): wheel row (show what can be won, odds before the spin, a reason to spin, both surfaces); "bar of top Roblox games"; sign-fits-mesh (decal and pedestal pips must fit their faces; the existing Sign part stays and is not re-skinned with a flat plate); flaw-review before approving any generated/new art (front/back/side/3-4 view, in the acceptance criteria below); dense, real arcade (the hall gets life from turning pedestals, not decoys); ask-for-approvals-in-chat; and Daniel's 2026-11-02 overlap feedback (layout map, no free offsets, overlap audit).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-11-02, in chat (A, B, C below; B's palette changed the same day, see Decisions) |
| Built | [x] cards A and B, 2026-11-02 and 03 (commits f7694fc to 18eb9f3); rehearsal 54/54 |
| Code review (docs/reviews/wheel-engaging-code.md) | [x] pass 1: 3 Major, 11 Minor, no Blocker |
| Fixes re-reviewed | [ ] pass 2 pending |
| UI checked, if UI lane | [x] Part 1 offline (2 Blocker, 14 Major, fixed or listed in `docs/reviews/wheel-engaging-ui.md`), Part 2 measured by the main session: 0 unintended overlaps on phone landscape, portrait and the real 1375x1032 tablet |
| Economy checked after build, if Economy lane | n/a (no economy change) |
| Playtested, if player-facing | [ ] |

## Acceptance criteria
Card A (menu wheel), tagged:
- [ ] A1 [spec] Each wheels-list row shows a mini pie whose arcs match that wheel's `Config.Wheels` odds within 1 degree (Basic Legendary 1.8, Super Epic Legendary 43.2), in the order the pointer meets them, one arc per rarity.
- [ ] A2 [spec] Each row shows one prize chip per rarity with odds above 0, all the same size, each with that wheel's percentage. A chip shows the item's real icon; the kind glyph (paw, hat, wings, `footprints`, `emote`) is the loading/failure fallback and for the 5 animations/emotes that have no icon. No kind word. Icon ids must be verified to load in a live server.
- [ ] A3 [spec] The spin screen draws the spun wheel's arcs. For each wheel and forced rarity, the pointer stops inside that rarity's arc.
- [ ] A4 [spec] Over 10,000 seeded landings per wheel and rarity: the last `QuietDegrees` of travel lie in the result's arc or lower ones; the stop is at least `EdgeDegrees` from a higher arc; never on an arc edge. (Super Epic's Common arc is 36 degrees; with the margin at 20 degrees its landing window is about 12 degrees wide, 328 to 340; the spec proves it.)
- [ ] A5 [spec] After the wind-up the rotation only increases and slows: no pause over 0.1 s before the stop, no reversal, nothing (no particles, no sound change) on slow-down.
- [ ] A6 [spec] One tick per peg crossed, capped at one per 0.05 s (`Sfx` `MIN_GAP`), none after the stop.
- [ ] A7 [spec] The reveal plays one reveal sound and a burst sized by rarity, shown to the winner only. Reduced motion: no wind-up, tween, ticks or burst; the final rotation is set directly, still inside the right arc.
- [ ] A8 [spec] The reveal offers only "Wheels" (back; see decision C) and "Done": no spin-again, no shop link, no Robux icon.
- [ ] A9 [spec] "Prizes & odds" still lists every prize with odds and the rounding note before any spin.
- [ ] A10 [spec][ui] On 750x381, 401x778 and 1375x1032: buttons at least 44 px, text at least 16 px, nothing spills, each mini wheel 40 instances or fewer, the wheels list 20 words or fewer (not counting item names and numbers; Prizes & odds keeps its policy wording).
- [ ] A11 [ui] Error and loading: an unknown item id shows an error card (today `playSpin` returns silently and leaves an empty window); `spin()` shows a loading state while it waits on the server.
- [ ] A12 [ui] Layout by construction: every region in the layout map is a child of a `UIListLayout`, `UIGridLayout` or `UIFlexItem` with `UIPadding` and size constraints and carries `LayoutRegion = "<Name>"`. No child of a layout sets `Position`; free offsets appear only inside `WheelLayer`, `Pie`, a chip's pips, the plate's marquee and `FxLayer` (code review).
- [ ] A13 [ui] Overlap audit: `scripts/studio/overlap-audit.luau` (`ONLY = "Menus"`, plus one full run with `ONLY = nil` in states A6, A7 and A14 to catch toasts and the flying stub) reports 0 unintended overlaps, 0 clipped, 0 off-screen and 0 text overflow in each of the 20 states A1 to A20 on phone landscape 750x381, phone portrait 401x778 and tablet 1375x1032 (60 labelled runs, output in `docs/reviews/wheel-engaging-ui.md`).
- [ ] A14 [ui] Every intended overlap the audit lists has a reason that matches the brief's "Intended overlaps" table word for word and lies inside that reason's scope. The burst appears only in A12 (reveal state) and the flying refund stub only during its 0.5 s flight.
- [ ] A15 [ui] Pure layout spec `tests/specs/wheellayout.spec.luau` runs `WheelLayout.compute` for the three safe areas (750x323, 401x720, 1375x974) and all states A1 to A20; via `Overlap.find` it asserts zero unintended overlaps, zero off-screen, zero clipped; asserts every pair in the no-overlap table at its minimum gap; every rect inside the safe area; taps at least 44 px, text at least 16 px, at most 3 text sizes per surface.
- [ ] A16 [ui] The spec asserts worst-case content fits: the longest Catalog name in at most 2 lines on the card and tiles (found by scanning `Catalog`), "99,999", "100K", "1.2M", "250 more", "+100", "Coming soon" and each PlateMessage string; reduced-motion (A18) and loading (A5) rects equal their default states; each size-changing motion fits its gap; wheel art fits its box; burst and rays stay inside the Body on all three devices.
- [ ] A17 [ui] `tests/specs/menulayout.spec.luau` has no wheel entries left in `KNOWN`; `Menus.luau` calls `WheelLayout.compute` and the spec pins it.
- [ ] A18 [ui] No toast or banner is laid over the open wheel panel: wheel messages appear in the PlateMessage and other toasts queue until the panel closes (checked in A6 and A7 with a Perks toast fired while open).

Card B (floor wheel, Prize Hall):
- [ ] B1 [spec] Keeps the `VenueWheel` tag, the `Wheel` model (PrimaryPart Hub), Rim, Pointer, Glow, WheelPromptPart with WheelPrompt "Open" / "Prize Wheels", and Sign. `WHEEL_VERSION` goes up by one so a saved venue rebuilds.
- [ ] B2 [spec] The face is one part with one Decal: 8 equal wedges, no rarity colours, no item art, no letters. The wheel's parts go from 23 to 8 including the Sign.
- [ ] B3 [spec] Four pedestals of equal size, ordered Common to Legendary, each holding the model of a ticket-pool item of that rarity with a model, at `MaxModelParts` parts or fewer. The pick is deterministic per round and changes every `RotateSeconds`; no timer shows anywhere.
- [ ] B4 [spec] Budgets hold: Arcade at 1,900 parts or fewer (expected about 1,774), no new lights (14/18), no new SurfaceGuis (76/90), `PrizeHallPlan` inside `PartBudget`.
- [ ] B5 [spec] Showcase footprints clear the claw slots, posts and plinth; the wheel prompt and all walk targets stay reachable.
- [ ] B6 [spec] The client turns pedestals only within `TurnRange`, they are still under reduced motion, and every connection drops when the hall streams out.
- [ ] B7 [spec] A Legendary win still flashes the rim gold and shows the winner on the Sign. An ordinary spin turns the wheel and shows no player or prize. No sound comes from the floor wheel. The at-rest rim must contrast with the Legendary flash (ui-designer proposal: cream-chrome rim, teal pointer; the current red pointer on a gold rim breaks the "no casino red and gold" rule).
- [ ] B8 [spec] Phone frame rate in the Prize Hall drops by no more than 5 fps.
- [ ] B9 [ui] Art flaw review (quality lesson, required before approval): the face decal, each of the 4 pedestals and each showcased model are inspected from front, back, side and 3/4 view with a flaw table (floating parts, smeared/peeling texture, holes, wrong facing, bad proportions, z-fighting). Pedestal pip decals fit their faces exactly. Evidence: `docs/reviews/wheel-engaging-ui.md` flaw table, screenshots at 30 studs.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 arcs match odds within 1 degree, ordered | L1 | `lune run tests/run wheelart` (`WheelArt.arcs`) | `scripts/check.sh` output | todo |
| A2 equal chip per rarity with %, icon or fallback glyph; live icon load | L1 + L4 | `wheelart` (featured pick); `measure-ui.luau` on the list; one live-server icon load check | `reports/<date>-wheel-engaging/ui.json` | todo |
| A3 stops inside rolled arc, 3 wheels x 4 rarities | L1 + L3 | `wheelart` (landing); rehearsal spins Basic, Epic, SuperEpic after `forceRarity`, reads `Spinner.Rotation` | rehearsal JSON | todo |
| A4 no near miss over 10,000 seeded landings | L1 | `wheelart` (quiet zone, edge rule, Super Epic Common window) | check output | todo |
| A5 monotonic slow-down, nothing on slow-down | L1 + L4 | easing sampled in `wheelart`; rotation sampled in play | check output; ui.json | todo |
| A6 one tick per peg, capped, none after stop | L1 | `wheelart` (`ticksBetween`) | check output | todo |
| A7 reveal sound, rarity burst, reduced motion | L4 | device simulator, reduced motion toggled | screenshots + notes | todo |
| A8 reveal has only Wheels and Done | L4 | rehearsal reads reveal buttons | rehearsal JSON | todo |
| A9 Prizes & odds intact | L1 + L4 | `wheel` spec (odds formatting); open each wheel | check output; ui.json | todo |
| A10 three devices, sizes, instances, words | L4 | `measure-ui.luau` at 750x381, 401x778, 1375x1032 | ui.json | todo |
| A11 error and loading states | L4 | rehearsal with unknown item id and delayed server | rehearsal JSON | todo |
| A12 layout by construction | code review | code-reviewer checks against brief | `docs/reviews/wheel-engaging-code.md` | todo |
| A13 overlap audit, 20 states x 3 devices | L4 | `scripts/studio/overlap-audit.luau` | `docs/reviews/wheel-engaging-ui.md` | todo |
| A14 intended overlaps match the table | L4 | overlap audit intended list vs brief | `docs/reviews/wheel-engaging-ui.md` | todo |
| A15, A16 pure layout spec and worst-case content | L1 | `lune run tests/run wheellayout` | check output | todo |
| A17 menulayout KNOWN cleared, pinned | L1 | `lune run tests/run menulayout` | check output | todo |
| A18 no toast over open panel | L4 | overlap audit with Perks toast in A6, A7 | `docs/reviews/wheel-engaging-ui.md` | todo |
| B1 tag, names, prompt, Sign, version | L1 + L3 | `venuewheel` and `prizehall` specs; rehearsal contract | rehearsal JSON | todo |
| B2 one face with a Decal, 8 parts | L1 + L3 | `prizehall` (`WheelParts`); audit | rehearsal JSON | todo |
| B3 four pedestals, deterministic pick, no timer | L1 + L3 | showcase picker spec; audit reads pedestal contents | rehearsal JSON | todo |
| B4 budgets | L1 + L3 | `prizehall` budget checks; `budgets.json` | rehearsal JSON | todo |
| B5 footprints and reachability | L1 + L3 | `prizehall` footprints; `nav.luau` walk targets | rehearsal JSON | todo |
| B6 turning range, reduced motion, cleanup | L4 | in play: walk out of range, stream out, count connections | notes | todo |
| B7 Legendary flash, Sign, anonymous ordinary spin, rim contrast | L3 | rehearsal with `forceRarity("Legendary")` | rehearsal JSON | todo |
| B8 phone frame rate | L3 | rehearsal `perf` at the wheel, before and after | perf JSON | todo |
| B9 art flaw review | L4 (visual) | screenshots front/back/side/3-4 at 30 studs | `docs/reviews/wheel-engaging-ui.md` | todo |
| Whole card | gate | `scripts/check.sh` clean; playtester feature pass | `docs/reviews/wheel-engaging-playtest.md` | todo |

## Verdict
Ready to approve once Daniel answers three decisions; the design is coherent and policy-safe, and no economy run is needed.
1. Each menu wheel's face becomes its own odds as a pie (this replaces a written design.md rule, decision A), so the three wheels finally look different and show what can drop.
2. The floor wheel stays decorative (no rarity colours); real prizes appear as 4 turning model pedestals beside it. Jackpot displays, chase bulbs, casino red and gold and slow-down particles were rejected on existing repo rules.
3. The overlap problem Daniel saw is fixed by construction (new `WheelLayout`, layout map, audit gates) which makes this a bigger UI build than a reskin; splitting into two cards is recommended.

## Decisions (Daniel, in chat, 2026-11-02, recorded by `ui-stream`)
- **Interleaved wedges, quiet margin retired** (Daniel, 2026-11-02, later the same day: "the ticks are all clumped up in similar regions… overlap with each other… so players can feel like they almost got different"): the spin wheel no longer has one block per rarity. `WheelArt.layout` cuts every rarity into wedges of about `WedgeDegrees` and mixes them round the circle (smooth weighted round robin), so a rarity's wedges are spread out and each has different neighbours; the shares are still exact (each rarity covers 3.6 degrees per percent). The stop is chosen by wedge size inside a wedge of the rolled rarity, at least `EdgeDegrees` (capped at a quarter of the wedge) from its edges: `WheelArt.pickWedgeLanding`. **The "no near miss" rule (A4, the quiet margin and the 20 degree decision below) is dropped at Daniel's request**; the pointer can now stop beside a wedge of another rarity, as on any wheel. The result is still decided by the server before the wheel turns and the odds stay on screen before every spin. Flagged for `roblox-policy-compliance` before ship: the near-miss feel is inherent to the layout, not an effect added on the slowdown (no extra particles, slowdown or sound change).
- **Rim contrast** (Daniel, 2026-11-02: "the outer rim… looks very similarly colored to the inside of the wheel and contrasts strangely with the black ticks"): the rim is its own dark band with a thin neon edge in the tier colour, pegs sit in the middle of the band, dividers stop at the band, and the list's mini pies get the same rim.
- **A plus beside every ticket balance** (Daniel, 2026-11-02: "there should always be a plus button that takes that player to the Robux purchase"): the HUD counter always has it (for players who may buy), the wheel list's plate has it, and it is hidden for restricted players (`ShopRestricted`), during a spin and on the reveal card (design rule S2: no shop link at the moment of a paid-random win). Decision in chat: "Everywhere except restricted players and the reveal (Recommended)".
- **(Retired by the interleave decision above.) Quiet margin: 20 degrees** (Daniel, 2026-11-02, after the build showed a 30 degree margin leaves Common on Super Epic a 2 degree window): the last 20 degrees of travel never cross a higher rarity (`Config.WheelSpin.QuietDegrees`). Every "30 degrees" below and in the brief now reads 20.
- **A: yes**, the menu wheel face is its own odds pie (replaces the design.md rule on equal slices).
- **B: yes**, build the floor wheel face and the four prize pedestals. **Palette changed the same day:** the Prize Hall is now a dark neon room (`docs/venue-aesthetic-map.md`: no cream plates, `prizeHall` is `darkWarm` with coral, peach and honey neon). Daniel chose a **dark neon wheel face**: deep navy face, 8 wedges in glowing coral, peach, honey and teal, neon-outlined ornaments (star, ticket stub, dice, controller), a glowing peg ring, chrome rim, teal pointer, no red with gold. This replaces every "cream/peach cream-chrome" colour in the card spec, the brief (`docs/ui/wheel-engaging.md`, "Floor wheel art direction") and the art request. The Prize Hall's pedestal drums follow the room: dark with a warm neon band, not cream.
- **C: yes, accept all** (two cards A and B; reveal back button = back icon plus "Wheels"; featured chips follow the pedestals through one server-set attribute; other toasts wait while the wheel panel is open; "100K" and "1.2M" from 100,000; ViewportFrame fallback only if icons fail to load live).
- **Order (UI audit, same chat):** shared overlap blockers first (one modal at a time, tournament banner hidden while a panel is open, ticket counter hidden while a menu is open, phone safe area), then card A, then card B; the Menus kit pass follows.

- **Look approved by Daniel, in chat, 2026-11-02, after screenshots** (menu wheel on phone landscape and portrait, floor wheel at about 6, 15 and 30 studs).
- **Classic spin wheel, Daniel 2026-11-02:** the spin wheel is a classic segmented wheel (about 22 degree wedges in alternating shades, dividers, a real prize on each wedge, the awarded prize on the wedge the pointer stops on), each rarity still covering exactly its true share; the list's mini pies stay odds pies. Rays were dropped from the reveal (they crossed the panel).

## Daniel to approve (all answered yes, see Decisions)
- [x] A. Replace the design.md rule "The spin animation doesn't colour equal slices by rarity" with: a menu wheel's face shows its own odds, one arc per rarity sized by its percentage; equal slices are never coloured by rarity; the venue wheel shows no rarity colours; the spin stops inside the rolled rarity's arc and its last 30 degrees never cross a higher one. Recommend yes.
- [x] B. Add a 4-pedestal real-model prize showcase (one prize per rarity, same size, swapped every 10 minutes with no timer shown) and a new decal face (cream/peach/coral/teal, cream-chrome rim, teal pointer) to the Prize Hall wheel, needing one image upload to the group. Recommend yes.
- [x] C. Build as two cards (A menu, B floor), and accept the UI defaults: reveal button reads a back icon plus "Wheels" (the S2 "Back to wheels" is 3 words and breaks the one-word button rule; same destination); featured chips follow the floor pedestals (synced by one server-set attribute, no remote) rather than a fixed `Config.WheelFeatured` list; other toasts queue while the wheel panel is open; tickets show "100K"/"1.2M" from 100,000; ViewportFrame fallback only if icon ids fail to load live. Recommend yes to all.

## Conflicts for Daniel
Settled by me or by evidence:
- **Icons.** The game-designer said 10 items have icons; ui-designer said 145. I counted `icon =` in `src/shared/Catalog.luau`: 145 entries. ui-designer is right (only the 5 animations/emotes lack icons). Chips therefore show real item art; the glyph is a fallback. Whether the ids load in a live server is unverified and is acceptance criterion A2. Spec text below is quoted as the designer wrote it; this pack's criteria override it.
- **Pool size.** Catalog and the designer say 150 items (60/45/30/15); `docs/design.md` "Launch set" still says 40. Proposed as a docs fix below.
- **Chip style.** Designer: kind glyph on a rarity glow. Trends guidance asks for neutral backgrounds behind pets; ui-designer uses a neutral disc with a rarity ring. Use the ui-designer version.
- **Quality-lessons wording.** The wheel row says "a featured jackpot", which the repo bans (arcade-redesign "Never", trends Avoid). Treat it as "featured prizes". The main session should reword that row. I may not edit it.
Open items for the main session (not Daniel decisions):
- **Missing lesson row.** Add a docs/quality-lessons.md row for Daniel's overlap feedback ("UI elements overlapping in weird, unpredictable ways"): rule = layout map per device/state, built by construction, intended-overlap list, zero unintended overlaps in the overlap audit plus a pure layout spec. A quick grep found only an unrelated "overlapping textures" row. I could not write it (my writes are limited to docs/cards/).
- **Overlap tool request** (from ui-designer): `IntendedOverlap` marks should cover only overlaps inside their own region, and regions should always be checked against each other; today a mark on an ancestor exempts everything, so marking the wheel would hide a card laid over it.
- **New code pieces the build needs:** pure `WheelLayout`, `Config.UIKit.Wheels`, `UI.plateMessage`, `UI.formatShort`, a toast hold while the panel is open, `Shared/WheelArt` additions, a showcase picker. The brief's landscape burst width should read about 262, not about 207.
- **Existing bugs found:** the reveal card sits on a free offset over the wheel (known in `menulayout.spec` for portrait and tablet); the global toast in `Main.client.luau:175` lands on the panel title and Close; the prizes footer's fixed 18/34 px notes spill when wrapped; the menu spin stops on a random wedge today.
- **Blocked until uploaded:** floor decal and pedestal pip decals (image uploads to the group); acceptance criteria B2/B9 are blocked until then, with the fallback of 16 recoloured wedges plus 8 ornament parts.
- **Tight window:** Super Epic Common arc 36 degrees leaves a 30-32 degree landing window under the 30/4 degree rules. Works; A4 must prove it.

## Card spec
(game-designer output; the pool and icon statements are superseded by the Conflicts section above)

### Show what the prize wheels can give
Label: UI

**Summary.** The menu wheels stop looking like blank pinwheels. Each one's face becomes its real odds, one coloured arc per rarity sized by its percentage, with prize art inside, so a glance shows what can drop and how Basic, Epic and Super Epic differ. In the Prize Hall, four turning pedestals show real prize models, one per rarity, next to a warmer, decorated wheel face. The spin gets a wind-up, ticks, an honest slow-down into the rarity the server rolled, and a reveal burst sized to the rarity.

**Player goal and MDA.** Mechanic: the wheel face is the odds; real prizes sit on the face, on a strip under each wheel and on pedestals in the hall; the spin stops inside the arc of the rarity the server rolled. Dynamic: players compare wheels at a glance, pick a prize to aim for and choose which wheel to save for; anyone walking through the hall sees what is up for grabs. Aesthetic: discovery and anticipation, with expression as the payoff. Needs: autonomy strong, competence OK, relatedness weak (pedestals are a shared thing to point at; no social mechanic added on purpose).

**Trend fit.** Follows "Casino imagery on pets or wheel art: slots, jackpots, loot-box mimics" (Avoid) and the paid-random-items row (show odds as percentages before the spin); follows the ui-designer guidance that every cue reads through icon, colour, motion and sound with a reduced-motion version. Tests nothing; ignores Captures and clips. Trend that changed the spec: the casino-imagery rule with the arcade-redesign "Never" line removed the jackpot display and bulb chase from the options.

**Options weighed** (shared pool; Basic 70/25/4.5/0.5, Epic 40/40/17/3, Super Epic 10/40/38/12):
| Option | Verdict | Why |
|---|---|---|
| ViewportFrame renders of models on the wheels | Reject for faces | 8 to 16 live viewports on a phone during a 3 s tween; models are planned to move to ServerStorage, which would break client viewports; ViewportFrames don't render particles. Keep only as a fallback if icon ids fail live. |
| Rarity colours on equal slices | Fail | Breaks the design.md rule: 1 of 8 slices gold reads as 12.5% Legendary |
| Rarity arcs sized by the odds (odds pie) | Adopt (menu) | Most honest picture; the wheels finally look different |
| Featured strip: one prize per rarity, equal size, this wheel's % | Adopt (menu) | Shows what exists without making Legendary read as typical |
| Prize list with odds per rarity | Keep as is | "Prizes & odds" stays the policy screen |
| Real prize models on pedestals by the floor wheel | Adopt (floor) | Only way to show real prizes in the world; ambient life |
| Lit prize plaques on the rim | Reject | 8+ SurfaceGuis; a plaque under the pointer reads as a result |
| Jackpot display; bulb chase | Reject | Banned by trends Avoid and arcade-redesign "Never" |
| Particles while slowing down | Reject | Hype before the stop is the near-miss feeling |
| Particles on the result | Adopt (menu, winner only) | Sized by rarity |

**Decisions made:**
1. The landing point is calculated, never random: arcs run Common, Rare, Epic, Legendary in the order the pointer meets them; the stop is inside the rolled rarity's arc; the last `QuietDegrees` of travel cross only that rarity or lower; the stop is at least `EdgeDegrees` from any higher arc; speed only falls after launch. No near miss by construction, provable in Lune.
2. Rarity comes from `Catalog.get(result.itemId).rarity`, odds from `result.wheel`: existing `WheelResult` fields, no remote, no new field (otherwise Risk high).
3. The floor wheel stays decorative: no rarity colours or item art; one decal of 8 equal wedges with ornaments in the Prize Hall palette replaces the 16 wedge parts (saves 15 parts). No sound from the floor wheel.
4. Pedestals: four, Common to Legendary, equal size, a Neon ring in the rarity colour, one ticket-pool item with a model each (pets first); server swaps every `RotateSeconds`, no countdown; client turns them only within `TurnRange`, still with reduced motion; a model over `MaxModelParts` is skipped for the next item.
5. Chips show the item's icon, else a kind glyph; arcs narrower than `ChipMinDegrees` get no chip on the face (the strip covers them).
6. Fallbacks: if arcs can't be drawn within 1 degree under the instance cap, neutral wedges plus a stacked proportional odds bar; if the decal isn't uploaded, keep the 16 wedges recoloured warm plus 8 ornament parts; if models are too heavy, pedestals show only the 10 wave-1 items.
7. economy-analyst not needed.
8. Lane UI + Art; Risk normal.

**Config.** `Config.WheelArt`: `PegCount = 24`, `WindUpDegrees = 8`, `WindUpSeconds = 0.15`, `QuietDegrees = 20`, `EdgeDegrees = 4`, `ChipMinDegrees = 24`, `TickVolume = 0.3`, `Burst = { Common = 8, Rare = 16, Epic = 28, Legendary = 40 }`. New `Config.WheelShowcase = { RotateSeconds = 600, TurnDegreesPerSecond = 20, TurnRange = 60, MaxModelParts = 6 }`. `Config.VenueWheel.FaceDecal = nil` until uploaded. Code constants: `WHEEL_VERSION` 2 to 3 in `Venue.luau`; `PrizeHallPlan.WheelParts` 22 to 7, plus 8 pedestal parts.

**Art requests.** (1) Venue wheel face decal: 1 PNG 1024x1024, round with clear corners, 8 equal wedges (cream, peach, coral, teal accent), one ornament per wedge (star, ticket stub, mascot face, dice, controller), no letters, no rarity colours, no red with gold; 0 parts, 0 SurfaceGuis. (2) Pedestals: 4 from plain parts (base cylinder plus Neon ring each), 8 parts, 0 lights; pip decals per ui-designer. (3) Kind glyphs: 3 white PNGs (paw, hat, wings), Lucide/Tabler MIT, via `Icons.luau`. (4) Sounds: `WheelTick` (soft click, 0.1 s or less) and `PrizeReveal` (bright chime, 1 s or less), Pro Sound Effects / Daily Sounds only; until picked use `BrickPop` (vol 0.25, pitch 1.4) and `Collect`, both in `Sfx.luau`. Every new art asset goes through the flaw review (B9). Not in this card: icons for items lacking them.

**Metrics.** Comprehension (at least 4 of 5 new testers can name a prize they could win and which wheel gives Legendary more often before their first spin); first-session spin rate (no rise means the barrier is tickets, not appeal); spin mix by wheel and ticket-pack purchases per spinner (a rise over 20% without a rise in earned-ticket spins means review the strip and showcase for nudging); Prize Hall phone frame rate (a drop over 5 fps means cutting turning or pedestal particles).

**Ethics check.** No loss-framed pressure (no timers, silent swap); no grinding; purchases separate from play (no shop link or Robux on wheel screens or reveal; S2 no-respin kept); cosmetic only; odds shown before every spin as % and as a shape, "Prizes & odds" unchanged, restricted gating untouched; no near miss and no casino look by construction; the visual result matches the server (the arc comes from the server's item; the floor wheel shows no result); no new announcements; works for a 9-year-old with no Robux.

**How to test.** Offline: `scripts/check.sh`, then `lune run tests/run wheelart`, `prizehall`, `venuewheel`, `wheel`, `wheellayout`, `menulayout`. Studio under the lock: `("tickets", 500)`, `("forceRarity", r)` per wheel (the rehearsal already spins all three), read `Spinner.Rotation` against the arcs, `measure-ui.luau` on three devices, overlap audit, stand at the wheel to check the pedestals, budget audit, force a Legendary.

*Original request:* "the prize wheels (in both menus and on the floor) need to look more engaging. The prize wheels don't really look great right now, both in the menu and in the main arcade floor. They are kind of empty: they don't have anything inside them besides a few triangles, and I don't think the player has much of a reason to spin them because they have no visibility over what kinds of prizes they can actually get. It just looks like a very generic pinwheel. So I think that needs to be fixed."

## UI brief
Full brief and mockup: `docs/ui/wheel-engaging.md` and `docs/ui/wheel-engaging.html` (the "Layout map" view outlines every region, hatches intended layers and shows live overlap/gap/overflow badges per frame and state).
- Wheels list: each row has a mini odds pie, one equal prize chip per rarity with that wheel's %, cost and affordability; text drops below today's amount. Chips: neutral disc with a rarity ring, 8 px gaps on every device.
- Spin screen: the spun wheel's arcs, pointer inside the wheel box, wind-up and ticks, reveal card in a column beside or under the wheel (not a free offset), collection count ("Pets 13/58") replaces "New! Find it in Customize."; error card and loading state added.
- Layout map: 20 states A1-A20 on 750x323, 401x720 and 1375x974 usable; landscape fits exactly (204 of 204 px). Seven named intended overlaps (wheel art, chip pips, goal-bar fill, marquee bulbs, reveal burst, flying refund ticket, owned badge) and a no-overlap table per device.
- Floor wheel and pedestals: art direction with a front/back/side/3-4 flaw checklist.
- Quality score: Clarity 4, Feedback 4, Reward 4, Visual 4, Motivation 5, Mobile and access 4, Polish 4, Immersion 4, Text load 4 (nothing under 4; the earlier 4 px chip-gap exception is gone). Prizes & odds exceeds the word budget on purpose (policy wording). Honest note from the brief: a kind glyph alone does not show a real prize; the design meets the lesson because the chips show real icons and the hall shows real models.

## Economy check
No economy change. No odds, cost, pool, refund, payout or round-length change; `economy-analyst` not run. The only timing change is a 0.15 s wind-up; the server cooldown stays 3 s.

## Proposed docs/design.md changes
- Monetization > Paid random items: replace "The spin animation doesn't colour equal slices by rarity." with the decision A text.
- Prize wheels: add "A showcase by the venue wheel shows one prize per rarity, same size, swapped every 10 minutes with no timer shown."
- Fix stale facts: Launch set ticket pool is 150 items (60 Common, 45 Rare, 30 Epic, 15 Legendary), not 40; `docs/cosmetics-plan-150.md` "No item has an icon yet" should say 145 of 150 have icon ids (animations and emotes have none), with live loading unverified.
- Reveal buttons: "Back to wheels" becomes back icon plus "Wheels" if decision C is approved.

## Trello description (paste-ready, under 15 lines)
Show what the prize wheels can give (UI + art, Risk normal). Pack: docs/cards/wheel-engaging.md. UI: docs/ui/wheel-engaging.md and .html.
Menu: each wheel face is its own odds pie (arc per rarity sized by %), mini pie + equal prize chips with % on each row, calculated landing inside the rolled rarity (no near miss), wind-up, ticks, rarity burst, reduced motion.
Floor: decal face (8 wedges, warm palette), 4 turning real-model prize pedestals, parts 23 to 8 + 8, no new lights or SurfaceGuis.
Layout by construction; overlap audit 0 unintended in 20 states x 3 devices; WheelLayout spec.
No odds, cost, pool, remote or payout change. Odds stay shown before every spin.
Needs: decal upload; WheelTick and PrizeReveal sounds (temporary BrickPop/Collect).
Criteria: A1-A18 (menu), B1-B9 (floor, incl. art flaw review). Tests: wheelart, wheellayout, prizehall, rehearsal, overlap-audit, device matrix.
