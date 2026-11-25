# Card pack: Season wheel as the 4th cabinet (R-0056)
Slug: season-wheel-cabinet · Trends brief: current (review by 2026-12-31) · Date: 2026-11-24
Lane: Risk high (UI + Economy apply; the wheel list sits on the `SpinWheel` path, so the strictest lane is used)
Risk: high

Requirement: R-0056. Daniel, 2026-11-24, Trello #34 (A3c): "1. Its a 4th cabinet" and "150 tickets". This pack follows `docs/cards/season-ticket-wheel.md` (server side built in commit 59e8c12; its AC7 is replaced by this card).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] |
| Built | [x] |
| Code review (docs/reviews/season-wheel-cabinet-code.md) | [x] |
| Fixes re-reviewed | [x] |
| UI checked, if UI lane | [ ] |
| Economy checked after build, if Economy lane | [ ] |
| Playtested, if player-facing | [ ] |
| Close-out: every outstanding item is its own Backlog card (`docs/workflow.md`) | [ ] |

## Summary
The Prize Wheels list gets a fourth cabinet for the season wheel, after Basic (50), Epic (100) and Super Epic (250). A spin costs 150 tickets. While `Config.Season.Open` is false or the season pool misses a rarity, the cabinet shows a shut "Coming soon" state and cannot be spun. Today it is shut for both reasons: no season item exists yet (cards A4h, A4i). No countdown, no date, no "limited".

## Acceptance criteria
- [ ] AC1 [spec] `WheelRules.listed()` returns 4 entries in order: Basic, Epic, SuperEpic, `Config.Season.id`. The season cost is `Config.Season.cost` (150).
- [ ] AC2 [spec] The season entry has `shut = true` when `Open` is false, or the pool is empty, or the pool misses a rarity. It has `shut = false` only when `Open` is true and the pool is complete. A ticket entry has `shut == not available(Catalog.pool(nil), odds)`.
- [ ] AC3 [spec][ui] `WheelLayout.compute(safe, "list")` returns `Cab1` to `Cab4` on 750x381, 401x778 and 1375x1032. Each cabinet is inside `Body`, none overlap, the gap is 8 px or more, no cabinet extends sideways.
- [ ] AC4 [spec][ui] At 750x381 and 1375x1032 all four fit with no scroll. At 401x778 the list scrolls vertically only (4 x 168 + 24 = 696 px in a 612 px body).
- [ ] AC5 [ui] Phone landscape (body 710x215): 4 cabinets of 171.5x198, gap 8. Pie 72, cost stub 76x28, 2x2 chip grid of 32 px discs, Spin 83.5x44, Odds 64x44. Tablet (body 936x564): 228x410, gap 8, pie 208, Spin 116x52, Odds 88x52. Portrait: 361x168, pie 92, Spin 247x44, Odds 90x44.
- [ ] AC6 [spec][ui] Every cabinet has a `Pie<i>` rect and four rarity chips on all three devices. Every Spin and Odds rect is 44x44 or more.
- [ ] AC7 [ui] At 750x381 every text label measures 16 px (`Config.UIKit.MinText`) or more and nothing is clipped. Landscape chips are pictures only. `goalLabel` returns the number alone when "N more" does not fit.
- [ ] AC8 [spec][ui] While the season entry is shut: no Spin button, no goal bar, fill 50% transparent, pie and chips dimmed to 60%, lock badge on the pie, "Coming soon" text. Odds still opens. No tap sends `SpinWheel`.
- [ ] AC9 [spec] Season chips and the Prizes & odds list use only `Catalog.pool(Config.Season.id)` and `Config.Season.odds`. A ticket cabinet lists no item with a `season` field. Fix the hard-coded `Catalog.pool(nil)` at `WheelMenu.luau` lines 162, 502, 797, 1181 and `Menus.luau` line 254.
- [ ] AC10 [spec] `runSpin` resolves the wheel with `WheelRules.find(result.wheel)`. No `Config.Wheels[1]` fallback.
- [ ] AC11 [spec] The three ticket cabinets keep names, prices (50, 100, 250), odds and trim, in the first three places.
- [ ] AC12 [ui] `UI.Colors.Season` = `Palette.Magenta` (FF3CC8). It is not Cyan, Purple, Accent, Gold or any `Config.RarityColors`. A spec checks the hue gap (nearest gaps: Epic 46, Coral 50, Purple 54).
- [ ] AC13 [spec] No countdown, date, or the words "limited", "last chance", "ends" on the cabinet or its Prizes & odds list.
- [ ] AC14 [spec] The world wheel prompt opens the list with four `Cabinet*` frames.
- [ ] AC15 [spec] Server behaviour is unchanged: `SpinWheel(Config.Season.id)` is refused while shut and no ticket moves.
- [ ] AC16 [economy] 150 fits the caps: no new ticket source. About 2.3 days to earn 150 with quests and gift (64 a day), 3.4 days without (43.5 a day), 1.7 days at the 90 solo cap. No Config change.
- [ ] AC17 [ui] Only if Q1 = option B: Prize Hall plinth and neon sign (coral, peach, honey neon, no cream) open the same list. It is not a second tagged wheel (`VenueWheel` supports one). It is added through `Venue.ensure()` as `addSnackDropCabinets` does.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1, AC2, AC9, AC11 | L1 | `lune run tests/run wheel` (new `listed` cases, `Open` flag swapped, pool per entry) | `docs/reviews/season-wheel-cabinet-code.md` | pass |
| AC3, AC4, AC5, AC6 | L1 | `lune run tests/run wheellayout` (four-cabinet overlap audit, three devices) | same | pass |
| AC10 | L0/L1 | `scripts/check.sh` plus a spec that reads `WheelMenu.luau` for the fallback | same | pass |
| AC12 | L1 | new spec: hue gap of `UI.Colors.Season` | same | pass |
| AC15 | L2 | `lune run tests/run --layer L2 seasonwheel` (existing; must stay green) | same | pass |
| AC16 | economy | `lune run tests/run economy` simulator report | `docs/reviews/season-wheel-price-economy.md` | pass (before build) |
| AC5, AC7 | L4 | `scripts/studio/measure-ui.luau` at 750x381, 401x778, 1375x1032 | `docs/reviews/season-wheel-cabinet-ui.md` | not run |
| AC8, AC13 | L4 | Studio: open the list, tap the shut season cabinet, contact sheet, copy pass | same | not run |
| AC14 | L3 | rehearsal row `wheel_list_four` (fire prompt handler, count `Cabinet*`) | `docs/reviews/season-wheel-cabinet-ui.md` | not written |
| AC17 | L3 | `Venue.ensure()` adds the piece once; backup fingerprint | `backups/` | todo (Q1 B only) |
| Risk high | review | `code-reviewer` on Opus, then re-review after fixes | `docs/reviews/season-wheel-cabinet-code.md` | pass (re-review: ready, 2 new Minor) |
| Open state (A4h, A4i) | L4 | Studio capture with `Open = true` | not run | blocked until a season item exists |

## Hand-off
The build and the review fixes are complete. `scripts/check.sh` passed with 229210 checks and 0 failures. No Studio run, push or publish occurred.

Changes after the first review:
- The wheel list sizes the art from the cabinet (`WheelLayout.listFit`).
- A tablet narrower than four tap chips for each cabinet shows stacked cabinets that scroll.
- A phone screen under 750 px wide uses a smaller pie, a narrower Odds button and a smaller Spin word.
- The spec checks the list at 5 more screen sizes.

Differences from the brief: the cost digits are 18 px (not 20 px). The stub is 75.5 px wide (not 76 px). A phone held upright uses a 720 px window cap.

Verifier work in Studio:
1. Measure AC5, AC7, AC8 and AC13 at the three project sizes.
2. Measure the list at 768x1024, 667x375 and 640x360.
3. Measure the spin and reveal views on a phone held upright.
4. Judge the magenta season trim on the contact sheet.
5. Write and run the rehearsal row `wheel_list_four` (AC14).

Outstanding items (each one needs a Backlog card):
| Item | Check that closes it |
|---|---|
| The Spin word is smaller than 16 px on a phone screen 617 px wide or less. | `wheellayout.spec` at 568 px passes. |
| At 768x966 only 36 px of the season cabinet shows before a scroll. | The UI reviewer accepts the list or the window cap grows. |
| The spin and reveal views overflow at 768x966 and 640x302. | `wheellayout.spec` audits these views at these sizes. |
| The rehearsal row `wheel_list_four` does not exist. | `studio-rehearsal` runs the row. |

## Verdict
Approved 2026-11-24. Daniel chose Q1 = A in chat. The PO approved the three UI trade-offs under the autonomy rule. AC17 drops out.
1. The season wheel is shut today. No season item exists, so Daniel sees a "Coming soon" cabinet.
2. Phone landscape pays for four cabinets: pie 72 (was 96) and picture-only chips.
3. The three existing cabinets are menu cards, not world models. The world has one prize wheel.

## Daniel to approve
- [x] Q1: Where is the 4th cabinet? Daniel: A, the wheel list only (chat, 2026-11-24). No world change.
- [x] Phone landscape pie shrinks from 96 to 72. PO: yes.
- [x] Landscape chips are pictures only. Odds button and pie open the same prize list. PO: yes.
- [x] Season colour is magenta (FF3CC8). PO: yes.
- [x] 150 tickets (decided; 125 is the fallback if season spins take over 50% of all spins).

## Conflicts for Daniel
- Request and ledger say "in the prize hall". The game-designer read "4th cabinet" as the wheel list (`docs/reviews/C1-economy-build.md:42`). The agents did not settle this. See Q1. The PO must correct R-0056 wording to match the answer.
- The designer asked for text of 16 px or more in every label. The UI brief uses picture-only chips on landscape. They agree if chips carry no text (AC7).

## Card spec
Source: game-designer, 2026-11-24 (condensed to the decisions; criteria are above).
- Built already: `WheelRules.seasonWheel()`, `WheelRules.find(Config.Season.id)` (open only when `Config.Season.Open`, false today at `Config.luau:1650`), `Config.Season.cost = 150`. No catalog item has `season =`, so `Catalog.pool("Season1")` is empty.
- The three cabinets are menu cards: `WheelMenu.openList` builds `"Cabinet" .. wheel.id`; `WheelLayout._list` fixes `Cab1` to `Cab3`.
- `client/VenueWheel.luau` handles one tagged wheel; a second tagged world wheel would break the first.
- Decision 1: order Basic, Epic, Super Epic, Season. Decision 2: `WheelRules.listed()` returns `{ wheel, poolId, shut }`. Decision 3: visible while shut (replaces old AC7 "hide the row"). Decision 4: each wheel uses its own pool. Decision 5: new layout for all devices. Decision 6: no world change unless Q1 = B. Decision 7: no Config change; `Open` stays false until content cards A4h and A4i, 3 to 4 weeks after launch.
- Metrics: Odds taps on the shut cabinet per list open; first spin wheel id for new players; after opening, season share of all spins (above 50% means revisit price) and duplicate-refund rate.
- Ethics check: all seven items pass (no countdown, no new ticket source, no buy button, cosmetic only, odds shown before a spin, 150 earnable in play).

## UI brief
Paths: `docs/ui/season-wheel-cabinet.md` and `docs/ui/season-wheel-cabinet.html`. The mockup is not rendered yet: the main session must render the PNGs.
- Four cabinets across on landscape (171.5 px each) and tablet (228 px). Stacked and vertically scrolling on portrait.
- Shut state: 50% fill, dimmed pie, lock badge, "Coming soon", Odds only.
- Season colour magenta. World plinth and sign mocked, marked "pending Q1".
- Quality score: 4,4,4,4,5,4,4,4,5,4 (clarity, feedback, reward, look, ethics, mobile, polish, immersion, text, fun). Benchmark sources rated L.
- Design review lens findings: 44 px chip taps need 200 px of 155.5, so chips are pictures; "N more" does not fit 83.5 px; the 240 px tablet pie does not fit 212 px; shut state needs badge plus word; magenta stays out of the zone neon.

## Economy check
Verdict: fits. 150 sits between Epic (100) and Super Epic (250) by prize weight (7.41 against 7.42). Economy spec passes (401 checks). No new ticket source, caps unchanged. No Config change. Optional guard: a spec row that pins the price to the prize-weight range (`docs/reviews/season-wheel-price-economy.md`, lines 120 to 126).

## Proposed docs/design.md changes
- Prize wheels section: "The wheel list has four cabinets: Basic, Epic, Super Epic and the season wheel, last. The season cabinet shows Coming soon while `Config.Season.Open` is false or its pool misses a rarity (R-0056)."
- Line 127: remove "today it is still a Robux spin".
- `docs/cards/season-ticket-wheel.md` AC7: mark as replaced by this card.

## File list
- `src/shared/WheelRules.luau`: add `listed()`.
- `src/shared/WheelLayout.luau`: four-cabinet `_list` for short, narrow and wide modes; new sizes, `MicroStub`.
- `src/client/WheelMenu.luau`: loop over `listed()`, season trim, pool per wheel, `runSpin` lookup, `goalLabel` number-only case, portrait ScrollingFrame, shut state.
- `src/client/Menus.luau`: `openPrizes` uses the wheel's pool.
- `src/client/UI.luau`: add `UI.Colors.Season`.
- `src/server/Venue.luau`: plinth and sign via `Venue.ensure()` (Q1 = B only).
- `tests/specs/wheel.spec.luau`, `tests/specs/wheellayout.spec.luau`, new hue-gap spec.
- `docs/ui/season-wheel-cabinet.md` and `.html` (written).

## Open questions
- Q1: wheel list only (A, recommended) or also a Prize Hall plinth and sign (B)?
- Q2 to Q4: pie 96 to 72, picture-only landscape chips, magenta season colour (see "Daniel to approve").

## Trello description (paste-ready)
Season wheel as the 4th cabinet (R-0056). 150 tickets per spin. Shut "Coming soon" state while a rarity is missing or `Season.Open` is false.
Criteria: four cabinets fit 750x381 with no scroll; pie and four chips on each; 44 px taps; 16 px text; season pool only; no countdown or "limited".
Lane: Risk high. Pack: `docs/cards/season-wheel-cabinet.md`. UI: `docs/ui/season-wheel-cabinet.md`, `.html`.
