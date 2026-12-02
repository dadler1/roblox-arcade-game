# Card pack: Pet Book milestones
Slug: pet-book-milestones · Trends brief: current (review by 2026-12-31) · Date: 2026-12-01
Requirements: R-0084
Lane: Risk high (Economy and UI also apply) · Product lane: economy · Risk: high
Builder: Sonnet. Depends on: `tiny-sim-147-pets` (built, commit b75973c). Runs after or before `fair-claws` (R-0048), never at the same time (shared files below).

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0084 | "Build both (Recommended)" (Daniel, AskUserQuestion 2026-12-02, PO 10: "Do I build P7 and P10 after this wave?"). Source: audit proposal P10, "Pet Book goals: set milestones with ticket rewards between pet 5 and the first Epic" | C1: The Pet Book has set milestones by pets owned (proposal: 10, 25, 50 and 100 pets) with a one-time ticket reward each, claimed in the Pet Book; never at 147 and no 'you are behind' copy. Check: pet book milestone spec (claim once, rejoin, no double claim); economy-analyst report with the 147-pet simulator |
| R-0084 | (same) | C2: The Pet Book header shows the next milestone and the progress to it. Check: measure-ui.luau on 750x381, 401x778 and 1032x1375; contact sheet |
| R-0084 | (same) | C3: Rewards go through DataService.addTickets and the claimed flags are saved state. Check: profileschema spec; Opus code review (Risk high) |

## Preferences and lessons applied
Brief slice, `docs/product/preferences/economy.md`:
- **Everything that changes tickets goes through `DataService.addTickets`;** payout math lives in `PayoutRules` and `TicketService`; every tunable number lives in `Config`. The server is the authority; clients send inputs only.
- **Risk high** (Opus on the code review plus `roblox-dev:roblox-reviewer`, and a re-review): `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema`, remotes, payout paths, Robux products.
- **`economy-analyst` runs before and after** any change to payouts, daily caps, diminishing returns, boosts, wheel costs and odds, refunds, snack prices and products; the simulator report lands in `docs/reviews/<slug>-economy.md`. Fair-first targets are warnings until the rebalance card lands (`ENFORCE_FAIR_FIRST`).
- **Wheels show what can be won:** real prizes, rarities and odds visible; paid random items follow Roblox's rules (odds disclosure) and the ethics check for a young audience. Read `docs/review-policy-odds.md`.
- **A plus button sits wherever the ticket balance shows,** so the path of least resistance is buying more tickets; the balance readout never overlaps it and shows five to seven digits (123K).
- **No pay-to-win pressure;** rewards motivate through goals and variety (`player-motivation`), not guilt, streak loss or fake urgency.
- **A game's payout is decided from a replay** for the client-replay games (Snake, Snack Drop, Basket Toss, Run and Escape, Mountain Racers): any slice that changes a rule, score or payout is Risk high.

Brief slice, `docs/product/preferences/ui.md` (the retro and aura-battle bullets apply to arcade games and the battle only; the Pet Book is a menu and keeps `hangout-ui-style`):
- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges; each says what it does before it is pressed. An icon-only dark disc fails. Decide per control: labelled button, icon with a persistent word, or world object. Build against `docs/ui/references/README.md` and name the patterns used.
- **Look at it before presenting it (2026-11-18).** Daniel finds off-centre and empty elements by eye in seconds. Every ui build opens its own screenshots (three sizes) and fixes what it sees before reporting; the reviewer and the PO open them too (`docs/workflow.md`, "Look before you present"). Lessons row 2026-11-18.
- **Centred, spaced, fun.** Measure the AbsolutePosition centres of container and icon in Studio; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code (`DrawnIcons`), never emoji or text glyphs. Keep the dark neon panels, put saturated colour in the blocks inside.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also measure 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- **Keyboard keys (Daniel, 2026-11-13):** never use Space as an exit, leave or confirm key; the keyboard Exit shortcut is X (gamepad B) beside an on-screen Exit button.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with the contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED, never skipped.
- **Lessons that apply (read the rows):** 2026-11-03 HUD overlaps and "does not look like the mockup"; 2026-11-04 balance readout and stacked buttons, tooltips, tick as sticker, plate hierarchy, door labels, Style menu rail; 2026-11-02 overlap audit on every state, negative-space pass, plus button beside every ticket count, frame contrasts with its fill.

Lessons (`docs/quality-lessons.md`):
- 2026-11-04 "the Style menu makes me scroll sideways to move between categories" (the book keeps its vertical rail; the goal rack adds no sideways scroll).
- 2026-11-04 "the check mark just looks like two lines; make it cartoonish" (the claimed tick is a sticker with a chunky outline).
- 2026-11-04 "the hover tooltips just repeat the label and run off the screen" (no tooltip on a stub that repeats its label).
- 2026-11-04 "the door label 'Arena' is ambiguous" (the Pets door keeps its word; the "!" mark explains nothing alone, the stub says "Claim").
- 2026-11-02 "Whenever the player's ticket amount is visible, there should always be a plus button..." (no balance shows in the book, so the rule does not apply; the HUD balance keeps its plus. See Conflict 4).
- 2026-11-02 "Do one more passthrough of all UI screens, explicitly focused on negative space" and 2026-11-03 HUD row "the check mark in the Daily Gift is small and thin" (door badge matches the Gift badge size).
- 2026-11-18 "there are a lot of issues with the UI having off-center elements. These things are easily detectible if you were to just review a screenshot of the game" (look-before-present gate on three devices).
- 2026-11-25 "The Plus next to the 520 tickets ... is off-center from the circle it's in" (centre the glyph in its stub and badge).
- 2026-11-02 row on wheels, "the player has no visibility over what prizes they can get" (not touched: claw odds do not change).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [x] 2026-12-02: audit proposal approved; decisions in "Decisions 2026-12-02" |
| Mockup PNGs rendered from `docs/ui/pet-book-milestones.html` (the ui-designer had no browser) | [ ] |
| Built (commit hash) | [ ] build notes: `docs/reviews/pet-book-milestones-build.md` (the PO sets the hash) |
| Code review (docs/reviews/pet-book-milestones-code.md), `code-reviewer` on Opus plus `roblox-dev:roblox-reviewer` | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (docs/reviews/pet-book-milestones-ui.md) | [ ] |
| Economy checked after build (docs/reviews/pet-book-milestones-economy.md, re-run) | [ ] |
| Playtested | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card (`docs/workflow.md`) | [ ] |

## Files this ticket will touch
Shared with `docs/cards/fair-claws.md` (R-0048; that pack was not written when this pack was made): `src/shared/Config.luau`, `src/server/ProfileSchema.luau`, `tests/specs/profileschema.spec.luau`, and possibly `src/shared/Net.luau`, `src/server/DataService.luau`, `src/server/DevCommands.luau`. **The two builds run one after the other, never together.** The second build adds its field after the first in `new()`, the `Profile` type and `reconcile`. This card uses the field `petBookClaimed`; `fair-claws` must use another name (suggested `clawPity`). Neither build takes a `ProfileSchema.VERSION` step (Decision 8).
- New: `src/shared/PetMilestones.luau` (pure logic; the name was free in `src/` on 2026-12-01, run `git ls-files` again before Write), `src/server/PetMilestoneService.luau`, `tests/specs/petmilestones.spec.luau`, `tests/scenarios/petmilestones.scenario.luau`.
- Edited: `src/shared/Config.luau` (`PetBook.Milestones`, `PetBook.MilestoneWords`, `ClaimTimeout`, `RemoteGuard.PetMilestoneClaim`), `src/shared/Net.luau` (`PetMilestoneClaim`, `PetMilestoneResult`), `src/shared/CornerMarks.luau` (`pets`), `src/server/Main.server.luau`, `src/server/ProfileSchema.luau`, `src/server/DataService.luau` (push only), `src/server/AnalyticsEvents.luau`, `src/server/DevCommands.luau`, `src/client/Menus.luau` (header, rack), `src/client/Main.client.luau` (door mark, result handling), `src/client/State.luau` (profile field), possibly `src/shared/StyleMenuLayout.luau` and `src/shared/DoorLayout`-type files (4 columns instead of 5, rack column), `src/client/DrawnIcons` (stub pip and tick; check the real file name with `git ls-files`).
- Specs edited: `tests/specs/profileschema.spec.luau`, `tests/specs/cornermarks.spec.luau`, `tests/specs/economy.spec.luau` (milestone lines from the economy report, section 5), the Pet Book and layout specs.
- Docs after approval only: `docs/design.md` (see Proposed changes).

## Acceptance criteria
Tags: [spec] game-designer, [ui] UI brief, [economy] economy report. The R-0084 column maps to C1, C2, C3 in the requirements table.

| Id | Criterion | R-0084 |
|---|---|---|
| AC1 [spec] | `Config.PetBook.Milestones` has `{ id, pets, tickets }` entries. Ids are unique, `pets` values rise, `tickets` are positive whole numbers. Every `pets` value is less than `PetBook.total(Catalog.Items)` (148 today). Economy rule E3 below is stricter. | C1 |
| AC2 [spec] | `PetMilestones.next` and `progress` return the lowest unclaimed goal and `{ have, need, tickets }`. A new player (starter pet only) gets have 1, need 10 (need 5 if pet 5 is approved). After the last goal is claimed the result is nil. | C2 |
| AC3 [spec] | `PetMilestones.claimable` lists exactly the unclaimed goals whose threshold is at most the owned count. Retired and non-pet items are not counted. | C1 |
| AC4 [spec] | A valid claim sets the flag and pays the Config amount through exactly one `DataService.addTickets` call. The reason SKU is `PetBook_<id>`. | C1, C3 |
| AC5 [spec] | A second claim of the same id is refused with "claimed". The balance does not change. | C1 |
| AC6 [spec] | The server refuses a claim below the threshold ("short"), an unknown or non-string id ("id"), a profile that cannot save ("saving") and a claim inside the rate limit. No ticket or flag changes. | C1, C3 |
| AC7 [spec] | Two claims of the same id in one frame pay once. | C1 |
| AC8 [spec] | A player claims, leaves (save), rejoins and claims the same id again: refused, and the balance equals the balance after the first claim. | C1, C3 |
| AC9 [spec] | If `addTickets` fails before it credits, the flag is cleared and the reason is "error". | C3 |
| AC10 [spec] | `ProfileSchema.new()` has `petBookClaimed = {}`. `reconcile` of an old save gives `{}`. `sanitize` drops values that are not `true` and keys that are not strings, and keeps unknown ids. Serialize then reconcile keeps the flags. `VERSION` stays the same. | C3 |
| AC11 [spec] | If the owned count falls below a claimed threshold (a pet is retired), the goal stays claimed and no ticket is removed. | C1 |
| AC12 [spec] | `CornerMarks.pets(unseenCount, claimableCount)` returns "bang" when either count is above 0, else nil. | C2 |
| AC13 [spec] | No Pet Book or milestone string in Config contains "limited", "left", "hurry", "behind", "only", a digit plus time unit or "Robux". Every milestone word is a Config key. | C1 |
| AC14 [spec] | The header pill shows the count and the progress meter toward the next goal, with its ticket cell. The next goal, its progress (for example 7/10) and its reward show on the next stub, directly under the header (PO ruling on Conflict 2, 2026-12-02). Claimable rows show a Claim target of at least `Config.UIKit.MinTap`. Nothing clips at 750x381, 1280x720 and 1920x1080. | C2 |
| AC15 [spec] | A claim in Studio pays the tickets, plays the claim moment, removes the button from that row and clears the Pets door "!" when no other goal is ready. | C1 |
| UI1 [ui] | At 750x323 usable: cards viewport 448x240 at (132,52), 4 columns of 104 (tolerance 1), cards 104x112, gap 8, two whole rows (232 of 240), at least 8 cards fully visible, no sideways scroll. (Replaces the old "10 cards" figure; see Conflict 1.) | C2 |
| UI2 [ui] | At 750x323 the rack is at (588,52), 108 wide, 4 stubs 108x52 (tolerance 1) at y 52, 112, 172, 232, gap 8. Stub 1 top and stub 2 bottom equal card row 1 top and bottom. Stub 3 top and stub 4 bottom equal card row 2 top and bottom. Gap viewport to rack 8. | C2 |
| UI3 [ui] | On all devices X, Hide aura chip (portrait: its icon) and the count pill are 44 high with equal centre y (tolerance 1). Gaps chip to pill and pill to X are 8. Tab to chip at least 8 at "100 of 147". Widest pill at most 176 wide. No overlap. | C2 |
| UI4 [ui] | At 401x720 the pill is 221x44 at (124,52). Rack 2x2, stubs 106.5x52 (tolerance 1) at y 104 and 164, gap 8. Grid 221x385 at (124,224), 2 columns of 102, two whole rows visible. | C2 |
| UI5 [ui] | At 1375x974 the rack is at (688,52), 4 stubs 108x136 at y 52, 196, 340, 484. Grid 545x584 at (135,52), 5 columns of at least 96 (design 101). Each stub top equals a card row top (tolerance 1). 4 whole rows show. | C2 |
| UI6 [ui] | Pill meter fill equals min(1, owned / next target) of the track while any goal is unclaimed (tolerance 1 px), 100 percent while a goal is ready, owned / total after the last claim. The ticket cell exists only while a goal is unclaimed. The meter never shows owned / 147 while a goal remains. | C2 |
| UI7 [ui] | Exactly 4 stubs in every state (5 if pet 5 is approved). A stub is `done`, `ready`, `next` or `later`. At most one `next`, up to 4 `ready`. `later` and `done` are not tappable. A `ready` stub (phone) or its 92x44 button (tablet) is the only target. | C1 |
| UI8 [ui] | Every tap target is at least 44 px on its short side and 8 px or more from its neighbours on three devices: stub 108x52, Claim button 92x44, chip, X, rail button, card. | C2 |
| UI9 [ui] | Text 16 px or more everywhere, at most 3 sizes (16, 20, 26). At most 20 words added (design 7; worst frame 14 in total). Every string comes from `Config.PetBook.MilestoneWords`. None of "behind", "only", "left", "hurry", "limited", "new", "soon", "Robux" and no time unit. | C1 |
| UI10 [ui] | Contrast: reward number and ticket gold on Trim at least 4.5:1 (design 9.4). Dim gold on Trim at least 4.5:1. Mist on Trim at least 4.5:1. Refusal tag Ink on cream at least 4.5:1. Cyan rim against the next face at least 3:1. Colour is never the only signal. | C2 |
| UI11 [ui] | Pressed and pending look within 0.1 s of the tap (`BrickPop`). Pending waits at most `ClaimTimeout` (3 s). Success plays `Collect`, stamp 0.25 s, three tickets in 0.6 s (0.08 s stagger), toast "+N" 1.6 s, 0.4 s count-up. Refusal returns the stub to ready within 0.1 s with the tag for 2 s. No full-screen pop-up; the book stays open. | C1 |
| UI12 [ui] | Reduced motion (`UI.reducedMotion()`): no squash, stamp, flight, count-up, door hop or shimmer. State, tick, toast and sound remain. | C1 |
| UI13 [ui] | The Pets door (56x64 phone, 80x92 tablet) shows a 24 px (28 tablet) "!" badge exactly while a goal is ready or a new pet is unseen. Opening the book clears only the new-pet cause. It clears when the last ready goal is claimed. Size equals the Gift door badge. | C2 |
| UI14 [ui] | No overlap except the declared list (a to g in the brief's "Layout map"). No clipped text ("Claim" and "200" whole at 20 px in the 62 px column). Nothing outside the safe area. Nothing animates when idle. | C2 |
| UI15 [ui] | Every state exists on three devices with the real state in the shot: loading, none ready, one ready, several (with a done), four ready, pending, refused, claimed, all claimed. At most 14 instances a stub. | C1, C2 |
| UI16 [ui] | The built screen matches `docs/ui/pet-book-milestones-mockup-<device>.png` difference by difference (visual gate). | C2 |
| E1 [economy] | `Config.PetBook.Milestones` equals the approved table (economy report section 4): 10/30, 25/60, 50/100, 100/200, plus 5/15 only if Daniel approves pet 5. | C1 |
| E2 [economy] | Simulator spec: the ladder pays at most 10% of the cheapest possible spin spend that produced the pets (report: hard bound 8.2% at pet 100, 10.0% at pet 10). | C1 |
| E3 [economy] | Simulator spec: the highest milestone is at least 10 pets under the Pet Book total (148, not 147). | C1 |
| E4 [economy] | Simulator spec: milestones up to pet 50 are at most 6% of 100 days of casual play income. First-spin time, caps and farming ceilings do not change (fair-first pass). | C1 |

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1 ladder valid, below total | L1 | `lune run tests/run petmilestones` | `scripts/check.sh` output | done 2026-12-02 (build) |
| AC2 next and progress | L1 | `lune run tests/run petmilestones` | check output | done 2026-12-02 (build) |
| AC3 claimable, retired excluded | L1 | `lune run tests/run petmilestones` | check output | done 2026-12-02 (build) |
| AC4 one addTickets call, amount, SKU | L2 | `lune run tests/run --layer L2 petmilestones` (`tests/scenarios/petmilestones.scenario.luau`) | check output | done 2026-12-02 (build) |
| AC5 second claim refused | L2 | same scenario | check output | done 2026-12-02 (build) |
| AC6 short, bad id, cannot save, rate limit | L2 | same scenario | check output | done 2026-12-02 (build) |
| AC7 double claim in one frame pays once | L2 | same scenario | check output | done 2026-12-02 (build) |
| AC8 rejoin then claim refused (receipt and data test) | L2 | same scenario (fake store join and leave, as `data.scenario`) | check output | done 2026-12-02 (build) |
| AC9 pay failure rolls back | L1 | `lune run tests/run petmilestones` (claim with a failing pay) | check output | done 2026-12-02 (build) |
| AC10 schema default, reconcile, sanitize, round trip, no VERSION step | L1 | `lune run tests/run profileschema` | check output | done 2026-12-02 (build) |
| AC11 retired pet keeps claim | L1 | `lune run tests/run petmilestones` | check output | done 2026-12-02 (build) |
| AC12 Pets door mark | L1 | `lune run tests/run cornermarks` | check output | done 2026-12-02 (build) |
| AC13 no pressure words, text in Config | L1 | `lune run tests/run petmilestones` | check output | done 2026-12-02 (build) |
| AC14 header and rows fit on three devices | L4 | `scripts/studio/measure-ui.luau` on the Pet Book | `reports/<date>-pet-book-milestones/measure.json` | todo |
| AC15 claim end to end | L4 | dev command `petmilestone` (own N pets, claim) and capture | `reports/<date>-pet-book-milestones/claim.png` | todo |
| UI1, UI2, UI4, UI5 layout numbers | L1 + L4 | layout spec on `StyleMenuLayout` (`lune run tests/run stylemenulayout`), then `measure-ui.luau` at 750x381, 401x778, 1032x1375 | `reports/<date>-pet-book-milestones/measure.json` | L1 done 2026-12-02 (build); Studio part todo |
| UI3, UI8, UI14 centres, targets, overlaps | L4 | `measure-ui.luau` (centres, 44 px targets, overlap audit) | `reports/<date>-pet-book-milestones/measure.json` | todo |
| UI6, UI7 meter and stub states | L1 + L4 | `lune run tests/run petmilestones` (view-model cases) and capture of each state | `reports/<date>-pet-book-milestones/` | L1 done 2026-12-02 (build); Studio part todo |
| UI9, UI10 copy and contrast | L1 | `lune run tests/run petmilestones` (words), contrast check from the brief | check output | UI9 words done 2026-12-02 (build); UI10 contrast todo |
| UI11, UI12 motion and reduced motion | L4 | Studio capture of the claim moment, reduced-motion on and off | `reports/<date>-pet-book-milestones/claim-*.png` | todo |
| UI13 door badge | L1 + L4 | `lune run tests/run cornermarks`; capture on `hud-land`, `hud-port`, `hud-tab` | `reports/<date>-pet-book-milestones/` | L1 done 2026-12-02 (build); Studio part todo |
| UI15 all states on 3 devices | L4 | contact sheet of every state on three devices | `reports/<date>-pet-book-milestones/contact.png` | todo |
| UI16 build matches mockup | L4 | `ui-reviewer` compare images | `docs/reviews/pet-book-milestones-ui.md` | todo |
| E1 to E4 economy | Economy | `lune run tests/run economy` with the new lines; `economy-analyst` re-run after the build | `docs/reviews/pet-book-milestones-economy.md` | spec lines done 2026-12-02 (build); economy-analyst re-run todo |
| Risk high: code, data safety, remote | Review | `code-reviewer` on Opus, `roblox-dev:roblox-reviewer`, re-run of L2 and the data tests after fixes, re-review of the fix diff | `docs/reviews/pet-book-milestones-code.md` | todo |

## Verdict
Needs decisions: the design is complete, but the economy report adds a fifth goal, the UI brief gives up 2 cards of the grid, and one `docs/design.md` rule needs Daniel's word.
1. Daniel approved ticket rewards, so the ladder pays tickets. The economy report confirms 10/25/50/100 for 30/60/100/200 and finds it safe (pay-back at most 8.2% of the cheapest spend, share of income 1.4 to 3.2% at day 100, not 4%).
2. A casual player waits 15 to 23 days for the first reward. The analyst recommends a goal at pet 5 for 15 tickets (day 7 to 10). The UI brief has 4 stubs, so that goal needs a rework of the rack.
3. The goal rack costs space: landscape phone shows 8 cards, not 10, and the header carries the progress on the pill, with the "7 of 10" line on the next stub.

## Daniel to approve
- [ ] Reward numbers 10/30, 25/60, 50/100, 100/200 (economy-analyst and game-designer agree). Recommended: approve.
- [ ] Add a goal at pet 5 for 15 tickets (total 405)? Economy-analyst recommends yes. Pack recommendation: ask the PO; the 4-stub mockup is ready now, and pet 5 means a 5-stub redesign. If yes, the ui-designer redraws before the build.
- [ ] `docs/design.md` rule "rewards never pay for spending or spinning" versus pet milestones paid after spins (game-designer question (a)). Recommended: the R-0084 approval wins, because the ladder is fixed, small and pays at most 8.2% of the cheapest spend. Then add the ladder as a ticket source in `docs/design.md`.
- [ ] No cosmetic title in this card (game-designer decision 12). Recommended: approve; a title derived from the owned count can be a later card.
- [ ] No `ProfileSchema.VERSION` step; new field `petBookClaimed` (game-designer decision 8). Recommended: approve (an old server keeps unknown fields). The Opus review checks it.
- [ ] Claim by one button per goal, no Claim-all, and a "!" on the Pets door while a goal is ready. Recommended: approve.
- [ ] Layout trade-off: goal rack column (phone landscape shows 8 cards in 4 columns, not 10 in 5) versus a header chip with a tray (10 cards, one extra tap, goals hidden). Recommended: the rack.
- [ ] After the last claim: keep the four tick stubs (layout never jumps). Recommended: keep.

## Conflicts for Daniel
1. **Grid size.** `docs/cards/pet-book.md` AC10 and UI1 need at least 10 cards on 750x381. The rack column makes it 8 (4 columns). The two-whole-rows rule still holds. Decision above.
2. **Header line.** R-0084 criterion C2 and AC14 want the next goal in the header. The title row has about 14 px spare at "100 of 147". The ui-designer puts progress on the pill meter and the ticket cell, and the "7/10" plus reward on the next stub directly under the header. The alternative is an icon-only Hide aura chip on phones (not recommended). The PO must accept this reading of C2 or choose the alternative.
3. **Pet 5.** The game-designer and the ui-designer have 4 goals. The economy-analyst recommends 5 (405 tickets). Not settled; see approvals.
4. **Total is 148, not 147.** The claw pool has 147 pets, the Pet Book total is 148 (it counts the starter). "Never at 147" becomes "at least 10 under the total" (E3). No visible conflict, but the ledger wording is 147.
5. **HUD balance.** `Hud` has DisplayOrder 0 and `Menus` has 5, so the balance sits under the book. The ui-designer sends tickets to the top-left and uses the existing toast. The builder must check that the readout is visible with the book open, and say so in the hand-off. Open: the plus-button rule is not triggered because the book shows no balance.
6. **Unrendered mockup.** The ui-designer had no browser. The HTML has audit lines but no PNGs. The main session must render them before the build (visual gate compare), or the UI check is NOT VERIFIED.
7. **Stale line.** `docs/product/preferences/economy.md` says fair-first targets are warnings; `ENFORCE_FAIR_FIRST` is already true (economy-analyst). PO to fix the preference text.

## Card spec
Verbatim from the `game-designer` (the economy and UI differences are Conflicts 1 to 3).

```
## Give Pet Book milestone rewards
Label: Rewards

**Summary** — The Pet Book gets four fixed collection goals: own 10, 25, 50 and 100 pets. Each goal pays tickets one time, and the player claims them with a button in the book. The header shows the next goal and the progress to it. This gives a casual player something to aim at between pet 5 and pet 100, across the 2 to 3 hour content wall (audit 2026-12-02 economy finding 6).

**Player goal & MDA**
- Mechanic: own N different pets, then tap Claim on that goal's row to get a fixed ticket reward.
- Dynamic: each claw prize that is a new pet moves a visible bar. The goal-gradient effect makes the player play more as the bar gets close to full. The starter pet gives endowed progress (1 of 10 on day one).
- Aesthetic: discovery and collection, with a small celebration.
- Needs: competence is strong (a clear goal, visible progress, a reward the player can trust). Autonomy is OK (any pet counts, from any source, at any speed, and nothing expires). Relatedness is weak and stays out of scope. The milestone is private, with no announcement and no comparison with other players.

**Trend fit** — Follows `docs/trends.md` game-designer guidance:
- "Favour reasons to return on separate days": the goals arrive over weeks.
- "No 'limited' labels": no word, timer or expiry in the book.
- The pets block ("no trading, no variants that merge"): the milestones count different owned pets only.

None of these changed the spec. They confirmed the choices of no daily claim and no countdown.

**Decisions**
1. **Rewards are tickets, as Daniel approved (R-0084).** Proposed ladder for `economy-analyst` to confirm with the 147-pet simulator (b75973c): 10 → 30, 25 → 60, 50 → 100, 100 → 200 tickets. That is about 390 tickets in total, about 4% of casual income. The analyst owns the final numbers.
2. **There is never a goal at the full count.** A Config spec makes sure that every threshold is less than `PetBook.total(Catalog.Items)`. If the catalog ever shrinks below a threshold, the spec fails. 147 stays "complete", and the book shows "N of T" as it does now.
3. **The player claims by a button, not automatically.** The request says "claimed in the Pet Book". A tap gives the player a moment of competence. Each claimable row has its own Claim button. There is no Claim-all. An existing player can have up to four rows ready at one time, which is at most four taps.
4. **The Pets door gets a "!" while any goal is claimable.** It works like the Gift door: the mark stays until the claim. It is not session-local and it never expires. It is not pressure: an unclaimed reward waits forever. New rule `CornerMarks.pets(unseenCount, claimableCount)` replaces the call to `CornerMarks.style`. It returns "bang" when either count is above 0.
5. **The count is exactly the header's count.** The count is `PetBook.counts(Catalog.Items, inventory).owned`: distinct owned pets that are `kind == "Pet"` and not `retired`. The server and the client call the same pure function, so the header and the claim cannot disagree.
6. **Retired pets do not change a claim that is already made.** A claimed goal stays claimed for ever, and the saved flag is never removed. The server checks the threshold against the count at claim time. If a pet is retired and the count falls below an unclaimed threshold, that goal is not claimable until the count rises again.
7. **Ids are stable.** The ids are `"m10"`, `"m25"`, `"m50"` and `"m100"`. An id is never reused for a different goal. If a threshold changes, the id stays, so a claimed goal stays claimed.
8. **Saved state is a new field, `petBookClaimed: { [string]: boolean }`, default `{}`.**
   - **Recommendation: no `ProfileSchema.VERSION` step.** This differs from the brief. The `ProfileSchema` header says that a new field with a default needs no step. A step would make a server on the old build return "newer" and refuse the profile during a rolling update. An old server keeps the field through `extras()` and writes it back unchanged.
   - Migration: `reconcile` fills `{}` for old saves. A new `PetMilestones.sanitize` keeps only string keys of at most 16 characters with the value `true`, at most 16 entries. It keeps unknown ids, so a removed and re-added goal stays claimed.
   - Name clash: the fair-claws pack (R-0048, not written yet) must not use `petBookClaimed`. Suggested name for it: `clawPity`. The two builds run one after the other. The second build adds its field to `new()`, the `Profile` type and `reconcile` after the first build, and neither build takes a VERSION step.
9. **The claim is server-authoritative.**
   - New remotes in `Net.luau`:
     - `PetMilestoneClaim` (client → server). The payload is one milestone id string. The client sends no number.
     - `PetMilestoneResult` (server → client): `{ id, tickets }` or `{ refused = reason }`.
   - `PetMilestoneService.claim(player, id)` runs these steps without a yield, in this order:
     1. Check the rate limit (`RemoteGuard.limiter(Config.RemoteGuard.PetMilestoneClaim)`).
     2. Check that the id is a string of at most 16 characters and is a known id in Config.
     3. Check that the profile is loaded and `DataService.canSave(player)` is true. If not, the reason is "saving", the same rule as the gift.
     4. Check that the goal is not already claimed.
     5. Check that the server inventory count is at least the threshold.
     6. Set `petBookClaimed[id] = true`.
     7. Make one call to `DataService.addTickets(player, tickets, AnalyticsEvents.petBook(id))`.
   - If addTickets returns false or throws before it credits, the flag is cleared and the reason is "error". This copies `GiftFlow`.
   - The flag and the balance are in the same profile table, so the same data store write saves both. A crash before the save loses both, so the player can claim again and is paid once. A crash after the save keeps both. Server Luau is single-threaded and the handler does not yield, so a second claim of the same id that arrives at the same time sees the flag and is refused.
   - Pure order in `PetMilestones.claim(state, ownedCount, id, cfg)`. The wiring is in `src/server/PetMilestoneService.luau`, started from `Main.server`. `DataService.push` adds `petBookClaimed`.
10. **Pure logic is in a new module, `src/shared/PetMilestones.luau`.** A Glob for `PetMilestone*` in src returned nothing, so the name is free. The builder runs `git ls-files` before Write. Its functions are `list(cfg)`, `next(owned, claimed)`, `progress(owned, claimed)` → `{ have, need, tickets }` or nil after the last goal, `claimable(owned, claimed)`, `claim(...)` and `sanitize(...)`. `PetBook.luau` stays unchanged.
11. **The header changes.** The "N of T" pill stays, because R-0070 asks for it. The meter now fills toward the next goal (7 of 10) and not toward 147. A 7/147 bar reads as "far behind", and a 7/10 bar reads as "close". After the last goal is claimed, the meter returns to N of T and the header shows no next-goal line.
12. **Title extra: recommendation is no for this card.** Two title families already exist (Mastery and aura). A third family needs a display slot and either a saved field or a derived rule. The "N of T" count is already the collector's visible status, and the card must stay one sitting. If Daniel wants a title later, it can be a follow-up card: a title derived from the owned pet count, with no saved field, like the aura titles derived from `auraBest`.
13. **No Robux in the book.** No balance shows in the Pet Book, so the "plus next to every balance" rule (economy preference 2026-11-02) does not apply. The tickets land in the HUD balance, which already has its plus button.

Proposed `docs/design.md` changes (not made; they need Daniel's approval):
- Economy rules: add a bullet "Pet Book milestones (R-0084): one-time ticket rewards at 10, 25, 50 and 100 distinct pets owned (numbers from the economy-analyst report). Claimed by a button in the Pet Book. Never at the full count. No expiry, no comparison, no announcement. Saved in `petBookClaimed`."
- The line "New ticket sources are play payouts, the X2 quest board and the daily gift" gets "and Pet Book milestones".

Open questions for Daniel:
- (a) Conflict with `docs/design.md`. The quest rule says rewards never pay for spending or spinning. Pets come from ticket claws, and players can buy tickets with Robux, so a pet-count reward pays a small fixed bonus that comes after spinning. My recommendation: the R-0084 approval wins. The reward is fixed, small (about 4% of income), counts free and starter pets, and can never pay back what the spins cost. Which wins?
- (b) Approve "no title" (decision 12)?

**Art requests** — none. The ui-designer draws icons in code (the goal pip and the claimed tick).

**Config**
- `Config.PetBook.Milestones = { { id = "m10", pets = 10, tickets = 30 }, { id = "m25", pets = 25, tickets = 60 }, { id = "m50", pets = 50, tickets = 100 }, { id = "m100", pets = 100, tickets = 200 } }`. The tickets values are proposals until `economy-analyst` confirms them.
- `Config.PetBook.MilestoneWords = { ... }`: the ui-designer writes the keys and words under the text budget.
- `Config.PetBook.ClaimTimeout`: seconds a pending button waits for the result. Proposal: 3, the same as `EquipTimeout`.
- `Config.RemoteGuard.PetMilestoneClaim = { PerSecond = 1, Burst = 2 }`.

**Metrics**
1. Days from first join to each goal claimed, and the share of players who claim m10 by day 14. If the median day for m10 is more than 21, move m10 down or add a goal at 5 to 7.
2. Time from "goal ready" to claim. If many ready goals stay unclaimed for more than 3 days, the claim is not visible enough: revise the door mark or the header.
3. Claw spins in the 24 hours after a claim, compared with the player's baseline. If spins rise more than about 20% only for players who buy tickets, review the ethics of the ladder.
4. Day-7 and day-14 return of players with a goal within 3 pets compared with others. No lift means the goal gradient is too weak.

**Ethics check**
- [pass] No loss-framed pressure: no expiry, no countdown, no streak, and no "behind", "limited" or comparison copy (AC13). A ready reward waits for ever.
- [pass] No grinding to the point of exhaustion: four one-time goals over months. Pets come from the existing claws inside the existing caps.
- [pass] Purchases are separate from play: no Robux prompt, no shop link and no balance in the Pet Book. The empty-state button opens the claws, not the shop.
- [pass] No pay-to-win: the reward is tickets for cosmetics only, with no effect on a match, aura or a board.
- [pass, with note] Paid random items: the milestone is fixed, not random, and claw odds and `ArePaidRandomItemsRestricted` are unchanged. The note: it adds a small fixed value to owning more pets. That is the open question (a). The ladder is capped at about 390 tickets in total.
- [pass] Social pressure is positive: private progress, no announcement, no leaderboard.
- [pass] A 9-year-old with no Robux can do it: the starter pet and earned tickets reach every goal. A free player reaches m10 at about day 14 (estimate), and the economy-analyst confirms it.

**How to test**
- Offline: `lune run tests/run petmilestones`, `lune run tests/run profileschema`, `lune run tests/run cornermarks`, then `lune run tests/run --layer L2 petmilestones`. The commit hook runs the full suite.
- In Studio (after `scripts/check.sh`, take the Studio lock):
  1. Run `DevCommands("petmilestone", "own", 10)`. It gives the first 10 listed pets.
  2. Open the Pet Book on the 750x381 device. The header shows the goal and the m10 row is ready.
  3. Tap Claim. The balance rises by the Config amount and the door "!" goes.
  4. Tap again and use the dev "claim m10". Both are refused.
  5. Stop and start the play session. m10 is still claimed.
  6. Run `measure-ui.luau` on all three devices (AC14).
```

## UI brief
Files: `docs/ui/pet-book-milestones.md` (brief) and `docs/ui/pet-book-milestones.html` (mockup; frames open with `#only=<id>`, ids listed in the brief's "Mockup" section). No PNGs yet (Conflict 6).
- Design: a rack of 4 ticket stubs in a right column beside the card grid (phone landscape: stubs 108x52 at (588,52), each pair aligned to one card row; portrait: 2x2 rack; tablet: 4 tall stubs 108x136, one per card row). A stub is `done` (sticker tick), `ready` (Claim), `next` (cyan rim, "7/10" and the reward) or `later`. The four stubs stay after the last claim, so the layout never jumps.
- Header: the "N of T" pill gets a ticket cell, and its meter fills toward the next goal (100% while a goal is ready, owned / total after the last claim). The Hide aura chip, count pill and X stay 44 high on one centre line.
- Claim moment: press, stamp 0.25 s, three tickets fly to the HUD corner, toast "+N", 0.4 s count-up, `Collect` sound. No full-screen pop-up; the book stays open. Refusal puts the stub back to ready with a tag for 2 s. Reduced motion keeps state, tick, toast and sound.
- Pets door: a "!" badge (24 px phone, 28 px tablet, same as the Gift door) while a goal is ready or a new pet is unseen.
- Copy (`Config.PetBook.MilestoneWords`): claim "Claim", refusedFew "Need more pets", refusedBusy "Try again", toast "+%d". At most 7 words added.
- Quality score: Clarity 4, Feedback 4, Reward moments 4, Visual appeal 4, Motivation 5, Mobile and access 4, Polish and cost 4, Immersion 4, Text load 5, Fun 4. Nothing under 4. The mockup is unrendered and the pet art is stand-ins.
- Open points from the ui-designer: rack or tray, header next-goal reading, keep or collapse ticks after the last claim, HUD readout visibility. All are in the approvals and conflicts above.

## Economy check
Report: `docs/reviews/pet-book-milestones-economy.md` (before the build; run again after).
- **Verdict:** confirm 10/25/50/100 for 30/60/100/200 tickets. Add pet 5 for 15 tickets (total 405) as a recommendation. Fair-first: pass. Safe against farming: yes.
- **Recommended Config:** `Config.PetBook.Milestones = { {pets=5,tickets=15}, {10,30}, {25,60}, {50,100}, {100,200} }`; drop the first row to keep 4 goals (390 tickets).
- **Check:** `lune run tests/run economy` gives 468 checks, 0 failed. Casual with quests and gift reaches 50% of the catalog on day 103. Model: real `WheelRules.roll` and refunds, N=1000 per profile, seed 7, 400 days, distinct pets including the starter. The claw pool has 147 pets, the Pet Book total is 148.
- **Median day to pet 5/10/25/50/100 (Epic claw):** casual play only 10/21/59/134/381; casual with quests and gift 7/14/40/91/258; casual 4 days a week 9/22/65/149/over 400; regular 4/9/26/59/168; heavy 3/7/18/40/113; new player 6/13/36/83/236. The Basic claw is about half the pace.
- **Share of income (median player, Epic claw, 405 ladder):** 0.7 to 4.2% at day 28, 1.4 to 3.2% at day 100, 0.7 to 2.3% at day 400. About 2 tickets a day over 100 days. Peak 5.8% in month 1 for a Basic-claw casual with quests and gift. The audit's "about 4%" was too high.
- **Pay-back:** hard bound 8.2% of the cheapest possible spend at pet 100 (10.0% at pet 10 with pet 5). Simulated median 2.4 to 3.5% (Epic claw), 2.9 to 6.7% (Basic claw). Robux, spin-farming, duplicates and alt accounts do not beat the ladder's intent. The Medium pack bonus (+16.7%) is larger.
- **Gap:** casual players wait 15 to 23 days for the first reward, 2 to 3 times the day 7 wall. The last gap (pet 50 to 100) is 167 to 247 days. Pet 75 is not recommended before launch data.
- **Fair-first:** first Basic spin (13 min, 7 with quests and gift), the casual spin rate and all caps are unchanged. The ladder has its own lifetime ceiling (405).
- **Spec lines to add** (report section 5): pay-back at most 10% of the cheapest spend, a milestone at most (total minus 10), milestones up to pet 50 at most 6% of 100 days of casual play income, and an optional `milestones` option for `Economy.catalogPace`. Measure after launch with a new `PetBookMilestoneClaimed` event.

## Proposed docs/design.md changes
Once Daniel approves (not made):
- Economy rules: add "Pet Book milestones (R-0084): one-time ticket rewards at 10, 25, 50 and 100 distinct pets owned (numbers from `docs/reviews/pet-book-milestones-economy.md`; pet 5 only if approved). Claimed by a button in the Pet Book. Never at the full count. No expiry, no comparison, no announcement. Saved in `petBookClaimed`."
- Change "New ticket sources are play payouts, the X2 quest board and the daily gift" to add "and Pet Book milestones".
- Resolve the quest rule "rewards never pay for spending or spinning" by naming the ladder as a fixed, small exception (Daniel's decision, see approvals).

## Trello description (paste-ready, under 15 lines)
Pet Book milestones (R-0084, Economy lane, Risk high). Fixed one-time ticket rewards at 10, 25, 50 and 100 pets (30, 60, 100, 200 tickets), claimed with a button in the Pet Book. Never at the full count, no "behind" copy.
Header meter and goal rack show the next goal. Pets door shows "!" when a goal is ready.
Server-authoritative remote, saved flags `petBookClaimed`, paid by `DataService.addTickets`.
Criteria: AC1 to AC15, UI1 to UI16, E1 to E4 (pack).
Economy: pay-back at most 8.2% of cheapest spend; 1.4 to 3.2% of income at day 100; optional pet 5 goal for 15 tickets.
Reviews: code-reviewer on Opus, roblox-dev:roblox-reviewer, re-review, ui-reviewer, economy-analyst after build.
Build order: not at the same time as fair-claws (R-0048; shared ProfileSchema and Config).
Pack: docs/cards/pet-book-milestones.md. UI: docs/ui/pet-book-milestones.md and .html. Economy: docs/reviews/pet-book-milestones-economy.md.

## Decisions 2026-12-02

PO: 4 goals 10/25/50/100 pets for 30/60/100/200 tickets (Daniel's words: between pet 5 and the first Epic, so no pet-5 goal); phone grid 8 cards with scroll; the last goal stays at least 10 under the book total (148); R-0084 wins over the old design.md spend rule; no title; Claim button per goal and a "!" on the Pets door; the builder checks the HUD DisplayOrder.

PO (2026-12-02, fix pass): Conflict 2 is settled. The ui-designer layout stands. The next goal shows on the next stub under the header, not in the header row. AC14 is amended to match.
