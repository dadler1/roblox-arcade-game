# Card pack: A bigger, flashier prize claw reveal
Slug: claw-reveal-flash · Trends brief: current (review by 2026-12-31) · Date: 2026-12-02
Requirements: R-0053
Lane: UI · Product lane: ui · Risk: normal (client, `Config` and `Sfx` only. If `WheelService`, `WheelRules`, a `Net` remote or a payout path changes, the card becomes Risk high.)

## Requirements covered
| Id | Daniel's words | Acceptance criterion and its check |
|---|---|---|
| R-0053 | "the UI should look more satisfying and flashy when a player rolls for a gift" (relayed, not verbatim). Narrowed on 2026-11-18 to the cosmetic prize reveal. On 2026-12-02 Daniel chose "Move to claw reveal". | c1 A prize claw cosmetic win has a clearly bigger, flashier capsule reveal than R-0074 (build-up before the crack, rarity burst, rarity sound sting) that grows with rarity, with no change to odds, costs, payouts or server result. Check: `ui-reviewer` motion review and contact sheet against the R-0074 baseline; `playtest-rig` motion sheet per rarity; `lune run tests/run clawreveal`, `wheel`, `economy` unchanged. Rows A1 to A5, A13. |
| R-0053 | same | c2 Time stays inside the R-0074 budget: Common, Rare, Epic 5.0 s or less, Legendary 6.5 s or less, Skip at 1.0 s shows the same card. Check: `clawreveal` spec. Rows A6, A7. |
| R-0053 | same | c3 Flash-safe (3 flashes a second or fewer, no full-screen flash, effects inside the claw box) and calm under Calm motion or reduced motion (one still frame, then the card). Check: `clawreveal` flash-rate and reduced-motion specs; `roblox-policy-compliance` note. Rows A8 to A11. |
| R-0053 | same | c4 Readable at 750x381: prize, name and rarity label fully visible and centred on the card. Check: `measure-ui.luau` at 750x381, 401x778, 1375x1032; `ui-reviewer` R1 to R10. Row A12 (see Conflicts, item 5). |

## Preferences and lessons applied
Brief slice (`docs/product/preferences/ui.md`, pasted; the two long retro and aura bullets are summarised, the full text is in that file):
- **The bar is the top Roblox games, not our own mockup.** Controls are labelled, glossy, bouncy, with sound and badges. Build against `docs/ui/references/README.md` and name the patterns used.
- **Look at it before presenting it (2026-11-18).** Every ui build opens its own screenshots (three sizes) and fixes what it sees before reporting; the reviewer and the PO open them too.
- **Centred, spaced, fun.** Measure AbsolutePosition centres; tune negative space on phone landscape; ask "would a 10-year-old want to tap it". Draw icons in code, never emoji or text glyphs.
- **Phone landscape first.** 750x381 (323 px usable) is the binding layout; also 401x778 and 1375x1032. Use `scripts/studio/measure-ui.luau` after the first UI change.
- Retro bullet (arcade game screens only): one pixel grid, calm sides, focus on the centre. The prize claw reveal is a menu window, so `hangout-ui-style` applies. The aura battle bullet does not apply.
- **Keyboard keys (2026-11-13):** never use Space or Esc as an exit or confirm key. Skip has no key.
- **Built in code** with `UI.make`; files start `--!nonstrict`; tunables in `Config`.
- **Visual gate:** `ui-reviewer` with a contact sheet of the whole screen on three devices, a compare against the mockup render, rubric R1 to R10. A missing Studio means NOT VERIFIED.
- Lessons rows 2026-11-03 and 2026-11-04 (overlap audit on every state, one decision per state) are met by the three-size audit.

Lessons applied by date: 2026-11-14 "a motion beat ... is not checked by one screenshot" (motion sheet per rarity, A13); 2026-11-18 "off-center elements ... review a screenshot" (A12, builder opens the shots); 2026-11-25 "review these yourself" (the builder and reviewer open every capture); 2026-11-13 Space is never an exit key (A7).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel (in chat; record the date and the decisions) | [x] scope: Daniel chose "Move to claw reveal" (2026-12-02). Design choices 1 to 10: PO 13 decided on 2026-12-02 under the autonomy rule (process.md, 2026-11-23). New sound ids: Daniel approves by ear before the publish. |
| Built (commit hash) | [ ] |
| Code review (docs/reviews/claw-reveal-flash-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] |
| Economy checked, if Economy lane (n/a: no economy change) | [ ] |
| Playtested, if player-facing (motion capture with `playtest-rig`) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- New or changed: `src/shared/ClawReveal.luau`, `src/client/ClawArt.luau`.
- Shared files (claim before you edit; parallel sessions use them): `src/shared/Config.luau` (the `Config.ClawReveal` block and `Config.Sound.StandIns`), `src/client/Sfx.luau` (3 new names), `tests/specs/clawreveal.spec.luau` (the Rare final-cue count at about line 336 changes).
- Run only, no edit: `tests/specs/soundmix.spec.luau`, `wheel`, `economy`.
- No edit expected: `src/client/WheelMenu.luau` (if one is needed it is one line, with a reason), `src/client/Icons.luau`.
- Never touched: `src/server/**`, `WheelRules`, `Net`, `Config.Wheels`, `Config.Payouts`, `Config.AnnounceRarities`, `docs/design.md`.
- Docs and tools: `docs/ui/claw-reveal-flash.md`, `docs/ui/claw-reveal-flash.html`, `reports/<date>-claw-reveal-flash/`.

## Acceptance criteria
Each row maps to a Requirements row above.
- [ ] [spec] A1 (c1) Every rarity has a `charge` phase after `carry` and before `crack` (Common 0.35 s, Rare 0.55, Epic 0.80, Legendary see choice 5). The capsule shakes sideways, the halo grows and the bulbs fill.
- [ ] [spec] A2 (c1) The 7 claw steps keep one length for every rarity at each perk factor. No file under `src/server`, `WheelRules`, `Net`, `Config.Wheels`, `Config.Payouts`, `Config.AnnounceRarities` changes. `wheel` and `economy` pass unchanged.
- [ ] [spec] A3 (c1, fairness) `charge.from` is at or after the end of the capsule light for every rarity and perk factor 0.6, 0.8, 1. The capsule shows one colour from the light to the card. No pile capsule lights.
- [ ] [spec] A4 (c1) Rings, ring reach, shell fly, spark reach and rays never get smaller from Common to Legendary. At each step at least one is strictly bigger. All are inside the caps (rings 3 or fewer, sparks 15 or fewer, rays 10 or fewer).
- [ ] [spec] A5 (c1) Every rarity plays a sting at the pop. `finalCues(r)` returns 2 cues for each rarity. The `ClawCharge` cue, when it has an id, starts at `charge.from` and has `stopAt = crack.from`.
- [ ] [spec] A6 (c2) `plan.total` is 5.0 s or less for Common, Rare, Epic and 6.5 s or less for Legendary at factors 0.6, 0.8, 1.
- [ ] [spec] A7 (c2) Skip shows from 1.0 s. One tap shows `skippedState`, equal to `stateAt(plan.cardAt)`: no shake, rings, shell pieces or sparks, and the bulbs are lit. The tap plays `finalCues` and stops the riser and motor within 0.15 s. Skip has no key; Space is never bound.
- [ ] [spec] A8 (c3) 3 flash peaks or fewer in any 1 s window for every rarity and factor. Peak alpha 0.5 or less. No new flash frame. During `charge` the halo alpha and scale never go down. Each bulb changes state at most once before the card.
- [ ] [spec] A9 (c3) No instance outside `ClawBox`, and `ClawBox.ClipsDescendants` is true. The flash is the existing box-sized frame in the rarity colour, never white, never full screen.
- [ ] [spec] A10 (c3) Calm or reduced motion: one still frame (claw holds the lit capsule) for `HoldSeconds`, then the card. No shake, riser, ring or spark. The same `finalCues` play.
- [ ] [spec] A11 `ClawBox` holds 220 instances or fewer per rarity at its busiest in Studio. No `[ClawArt]` warning.
- [ ] [ui] A12 (c4) At 750x381, 401x778 and 1375x1032 after the reveal, the prize, its name and its rarity label are fully inside their areas, centred within 2 px in their own row, with no overlap. (The pet sits in the claw box and the card holds words. See Conflicts, item 5.)
- [ ] [ui] A13 (c1) A motion sheet for each of the 4 rarities shows build-up, crack and burst. A reviewer compares it with an R-0074 baseline sheet of the same rarity and finds the new reveal clearly bigger.
- [ ] [spec] A14 Each new `Sfx` id has an `IDS` comment naming Pro Sound Effects or Daily Sounds. Daniel's approval by ear is recorded before ship.
- [ ] [ui] U-brief The measured numbers, timings and Pixel notes in `docs/ui/claw-reveal-flash.md` hold (see the UI brief section).
- [ ] [spec] Ring and shell timing (from the UI brief, Conflicts 1 to 3): rings last the pop and end at `cardAt`. The shell fly follows the crack open progress. Rings start at the capsule edge.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 charge phase, lengths, shake, glow, bulbs | L1 | `lune run tests/run clawreveal` (new `charge` block) | check output | todo |
| A2 claw steps equal; no server or economy change | L1 | `lune run tests/run clawreveal`, `wheel`, `economy`; `git diff --stat` has no `src/server` | check output, diff stat in pack | todo |
| A3 build-up only after the colour shows | L1 | `clawreveal` (charge.from at or after light end, all factors; colour constant) | check output | todo |
| A4 burst grows with rarity, inside caps | L1 | `clawreveal` (`ClawReveal.burst(r)` non-decreasing) | check output | todo |
| A5 sting for every rarity, riser stops at crack | L1 + L4 | `clawreveal` (cues, finalCues); `sound-check.luau` mode `claw` | `reports/<date>-claw-reveal-flash/claw-sounds.json` | todo |
| A6 time budget | L1 | `clawreveal` (totals at 3 factors) | check output | todo |
| A7 Skip state and sounds | L1 + L4 | `clawreveal` (skippedState); `sound-check.luau` claw, Skip at 1.2 s | `reports/<date>-claw-reveal-flash/claw-sounds.json` | todo |
| A8 flash rate, glow never down, bulbs once | L1 | `clawreveal` (flashPeaks; 60 Hz sample of `stateAt`) | check output | todo |
| A9 effects inside the box | L4 | `measure-ui.luau` descendant audit of the reveal panel | `reports/<date>-claw-reveal-flash/box-audit.json` | todo |
| A10 calm motion path | L1 + L4 | `clawreveal` (reducedPlan); Studio with `DevReducedMotion`; `roblox-policy-compliance` note | `reports/<date>-claw-reveal-flash/calm.png` | todo |
| A11 instance budget | L4 | `ClawArt.box(...).count` for 4 rarities in Studio | `reports/<date>-claw-reveal-flash/counts.json` | todo |
| A12 card readable and centred | L4 | `measure-ui.luau` at 750x381, 401x778, 1375x1032 for 4 rarities; `ui-reviewer` R1 to R10 | `reports/<date>-claw-reveal-flash/card-*.json` and captures | todo |
| A13 motion sheet versus baseline | L4 | `filmstrip.luau` + `filmstrip-sheet.mjs`, per rarity, before and after the build | `reports/<date>-claw-reveal-flash/motion-<rarity>.png` | todo |
| A14 sound sources and approval | L1 + human | `lune run tests/run soundmix`, `sfxsource`; Daniel listens | approval row in this pack | todo |
| Ring and shell timing | L1 | `clawreveal` (ring alpha is 0 at cardAt; shell fly follows open progress) | check output | todo |
| Visual gate (UI lane) | L4 | mockup versus build compare images; reviewer contact sheet at 3 sizes | `docs/reviews/claw-reveal-flash-ui.md` | todo |
Economy simulator: not needed (no source, sink, price, odds or payout change). `economy` spec runs unchanged as a guard. L2 and receipts: not needed (Risk normal). L3: not needed (no venue change).

## Verdict
Needs decisions: the spec and the UI brief agree on the design, but 7 product choices need Daniel and the mockup was not rendered.
1. Server, odds, costs and payouts do not change. Risk is normal. The 7 claw steps stay equal for every rarity, and the build-up starts only after the capsule shows its colour.
2. Every rarity gets a sting. Two or three sound ids are new and nobody has listened to them. Daniel must approve them by ear before ship.
3. The mockup was never rendered and the pixel numbers are hand-counted. The main session must render `docs/ui/claw-reveal-flash.html` at 3 sizes before Daniel sees it. The Studio instance count (A11) can fail.

## Daniel to approve
Decided by PO 13 on 2026-12-02 (autonomy rule): every choice takes its recommendation. Choice 5: Legendary build-up 0.6 s. Choice 9: the builder raises the Common shake to 1.5 if the motion review cannot see it. Choices 2 and 3 (sound ids) stay open for Daniel's ear before the publish (A14). PO 13 rendered the mockup at 750x381 (Epic, crack and card frames): no console errors, all effects inside the claw box.
- [x] Choice 1. The quicker-reveal perk shortens the build-up, with a 0.25 s floor. Recommend: yes.
- [x] Choice 2. Rare sting id 9116394876 "Magic Glows Soft Clusters Of Chiming Hits 2" (Pro Sound Effects). Recommend: yes; Daniel listens before ship.
- [x] Choice 3. Common sting and charge riser: the builder finds 2 candidates each and Daniel picks by ear. Until then Common uses the `Equip` stand-in and the riser cue is left out. Recommend: yes.
- [x] Choice 4. Epic gets 6 short rays at the pop. Recommend: yes (without them Rare and Epic differ only in ring reach).
- [x] Choice 5. Legendary build-up: 0.9 s (total 6.25 s, spec) or 0.6 s (total 5.95 s, UI brief). Recommend: 0.6 s. The Legendary extra is already 1.6 s, and more margin keeps Skip use low.
- [x] Choice 6. Instance budget: keep `MaxInstances` 220 (an R-0074 criterion). Use one frame per ray (Legendary 20 down to 10, Epic 6) and square the 5 round confetti pieces if Studio counts go over. Recommend: yes.
- [x] Choice 7. Calm motion keeps the R-0074 still frame (0.8 s) with the new sting, no bulb fill and no rings. Recommend: yes.
- [x] Choice 8 (UI). Resting marquee bulbs dim in the reveal box only, so the rarity fill is visible. Recommend: yes.
- [x] Choice 9 (UI). Common shake 1 grid is about 1 px. Recommend: raise to 1.5 if the motion review cannot see it.
- [x] Choice 10. The card entrance effect is out of scope (separate card). Recommend: keep out.

## Conflicts for Daniel
The agents did not disagree on a number the other relies on, but the UI brief found five problems in the spec. The builder follows the UI brief on 1 to 4, and 5 needs Daniel.
1. Spec `RingSeconds` 0.5 is longer than the 0.45 s pop (0.27 s at perk 0.6), and A7 needs no ring at `cardAt`. Resolution: the ring lasts exactly the pop.
2. Spec `ShellFlySeconds` 0.3 is longer than the 0.23 s crack open window. Resolution: the fly follows open progress.
3. Spec `RingReach` Common 60 is smaller than the Common halo radius at charge end (about 67). Resolution: rings start at the capsule edge (27 grid), not at halo size.
4. Instance count: today's Legendary is about 219 by hand. Three `UIStroke` rings make 222, over 220. Resolution: choice 6.
5. Criterion c4 says the prize is "centred on the card". In the build the pet sits in the claw box and the card holds words only. The card is left-aligned on phones, and `WheelLayout` reserves a 200 px art slot the card never draws (tablet card about 200 px empty, from code reading). Resolution in this pack: A12 checks the pet centred in the box and the words centred in their row. PO 13 decided (2026-12-02): keep it so. The R-0053 criterion now says this.
6. Possible bug to confirm in Studio: in the Legendary extra `partAlpha` is 0, so the gold core may not render. The builder checks this on the baseline sheet.
7. The old confetti alpha is 0.65 when cut at the card (a pop-off). The new alpha formula fixes it.
Also: UI brief uses `WheelLayout` numbers (card 116/120, portrait panel 600) and not the R-0074 pack (110, 590). The `WheelLayout` numbers win.

## Card spec
(game-designer output; the full text is below. Tables kept in short form.)

**Summary.** After the capsule lights, a short build-up runs (the lit capsule shakes harder, glows brighter, the marquee bulbs fill one by one). Then the capsule cracks and a burst comes out: rings, shell halves that fly apart, sparks, and rays from Epic. A sting plays for every rarity. Each effect grows with rarity. The claw steps stay the same, so the reveal gets more exciting without becoming less fair.

**Built today** (read from `src/`): 7 claw steps are 3.25 s, plus the 0.5 s guard is 3.75 s. Legendary adds a 1.6 s extra (rays, gold core), total 5.35 s. The capsule starts to light at lift start plus 0.1 s, fully lit at 1.95 s, carry ends 2.45 s. Flash is one box-sized frame in the rarity colour (pulses Common 1, Rare 1, Epic 2, Legendary 3; peak alpha 0.28 to 0.45). Confetti is `min(Config.WheelSpin.Burst[r], 15)`: Common 8, the others 15. Sounds: Common and Rare have no sting; Epic plays `RewardBig` at the pop; Legendary plays `LegendaryStinger` at the extra. There is no build-up between carry and crack, no ring and no shell burst.

**Player goal and MDA.** Mechanic: a build-up scaled by rarity, then a burst and a sting scaled by rarity. Dynamic: the player sees the colour first, so the build-up celebrates a result the player already knows. Each rarity has its own "size". Aesthetic: the joy of discovering a cosmetic. Needs: competence (rarity is clear from size and sting), autonomy (Skip and Calm motion stay).

**Trend fit.** None applies directly. Paid-random rules are followed: the odds strip stays on screen, no near miss, the server result is fixed before the claw moves.

**Decisions.**
1. A new `charge` phase goes after `carry` and before `crack`. The capsule is centred at 1.9x scale and fully lit. It is not a claw step: its length is set by rarity, like the Legendary extra, and it starts only after the colour shows. At perk 1 the light ends at 1.95 s and `charge` starts at 2.45 s. At perk 0.6 they are 1.17 s and 1.47 s.
2. Build-up: the capsule shakes sideways only (never rotated, because clipped halves fail on rotated frames). The three halo discs grow and brighten in one direction (no pulse, so not a flash). The 9 marquee bulbs light left to right in the rarity colour, each once. A quiet riser `ClawCharge` plays and stops at the crack.
3. Burst: the 3 halo discs get a `UIStroke` and become outline rings at the pop (3 instances). The capsule halves fly apart and fade (0 instances). Sparks use the existing confetti pool with reach by rarity. Legendary rays stay. Epic gets 6 short rays at the pop (12 instances, or 6 with one frame per ray). Everything stays inside `ClawBox`.
4. `FlashPulses` and `FlashPeak` do not change. Rings are outlines with alpha 0.6 or less, so they are not a new luminance pulse.
5. Stings, through `Sfx.play` only: Common `RevealCommon` (NEW, 0.4), Rare `RevealRare` (NEW, 0.5), Epic `RewardBig` (unchanged, 0.55), Legendary `LegendaryStinger` (unchanged, at the extra, 0.6), riser `ClawCharge` (NEW, 0.3). `finalCues` returns Pop plus the rarity sting for all four rarities. Skip and Calm motion play exactly these (R-0080). New ids come only from Pro Sound Effects or Daily Sounds, with the creator checked as in `docs/cards/sound-pack.md`.
6. The card does not change.
7. `WheelMenu.luau` needs no edit (its cue loop handles `stopAt`).
8. `Config.WheelSpin.Burst` does not change. `ClawArt` reads new `Config.ClawReveal.Sparks`.

**Per-rarity growth** (perk 1; totals include the 0.5 s guard):

| | Common | Rare | Epic | Legendary |
|---|---|---|---|---|
| Build-up | 0.35 s | 0.55 s | 0.80 s | 0.90 s (choice 5) plus the 1.6 s extra |
| Shake peak (grid, box 200) | 1.0 | 1.5 | 2.0 | 2.5 |
| Halo glow at end | x1.15 | x1.25 | x1.35 | x1.45 |
| Rings (reach) | 1 (60) | 2 (75) | 2 (90) | 3 (100) |
| Shell fly (grid) | 20 | 26 | 32 | 38 |
| Sparks (reach) | 10 (x1.0) | 15 (x1.15) | 15 (x1.3) | 15 (x1.45) |
| Rays | 0 | 0 | 6 short at the pop | 10 through extra and pop |
| Flash pulses, peak (unchanged) | 1, 0.28 | 1, 0.34 | 2, 0.40 | 3, 0.45 |
| Sting | RevealCommon | RevealRare | RewardBig | LegendaryStinger |
| Total | 4.10 s | 4.30 s | 4.55 s | 6.25 s (5.95 s at 0.6) |

**Config** (all under `Config.ClawReveal` unless noted): `ChargeSeconds {Common 0.35, Rare 0.55, Epic 0.8, Legendary 0.9}`, `ChargeMinSeconds 0.25`, `ShakeGrid {1, 1.5, 2, 2.5}`, `ShakeHz 12`, `ChargeGlow {1.15, 1.25, 1.35, 1.45}`, `ChargeCore 1.15`, `Rings {1, 2, 2, 3}`, `RingReach {60, 75, 90, 100}`, `RingSeconds 0.5` (see Conflicts 1), `RingAlpha 0.6`, `RingThickness 3`, `ShellFly {20, 26, 32, 38}`, `ShellFlySeconds 0.3` (see Conflicts 2), `Sparks {10, 15, 15, 15}`, `SparkReach {1, 1.15, 1.3, 1.45}`, `Rays {0, 0, 6, 10}`, `EpicRayLength 50`, `Sounds` plus `Charge`, `Common`, `Rare`, `Volumes` plus `Charge 0.3`, `Common 0.4`, `Rare 0.5`, and `Config.Sound.StandIns.RevealCommon = "Equip"`. Unchanged: step lengths, `LegendaryExtraSeconds`, `FlashPulses`, `FlashPeak`, `FlashMinGap`, `MaxSeconds`, `LegendaryMaxSeconds`, `SkipAfterSeconds`, `HoldSeconds`, `MaxInstances`, `Config.WheelSpin`.

**Art requests.** None: all art is `UI.make` frames. Sounds needed: `RevealCommon` (short bright chime, under 1.2 s), `RevealRare`, `ClawCharge` (soft riser).

**Metrics.** Skip rate per rarity (over 40 percent on Common: shorten the Common build-up). Claw plays per active player per day against income (a rise over 10 percent with flat income: tone down Common and Rare). Share of reveals closed before the card. Calm motion share. If no reveal event exists, a follow-up card adds `ClawRevealSkipped`.

**Ethics check.** All PASS: no loss framing, no grinding change, no buy prompt on the reveal, cosmetic only, odds strip stays, no near miss (one colour only, same claw steps for every rarity, build-up after the colour), flash-safe, Calm still frame, same reveal quality for a 9-year-old with no Robux.

**How to test.** Offline: `lune run tests/run clawreveal`, `wheel`, `economy`, `soundmix`. Studio (lock, 5 minutes or less): record a baseline filmstrip per rarity before the build and the same strips after; `sound-check.luau` mode `claw` with Skip at 1.2 s; `measure-ui.luau` at 3 sizes for 4 rarities; `ClawBox` counts to JSON; one pass with `DevReducedMotion`. The builder and reviewer open every capture before they report.

*Original request:* "the UI should look more satisfying and flashy when a player rolls for a gift".

Lessons applied by game-designer: 2026-11-14, 2026-11-18, 2026-11-25, 2026-11-13. Design review lens: motion, palette and structure pass; check at build that the Epic rays look like the Legendary rays, only shorter.

## UI brief
Files: `docs/ui/claw-reveal-flash.md` and `docs/ui/claw-reveal-flash.html`. The mockup has switches for rarity, baseline / new / side by side, three devices, claw tier, perk, reduced motion and smooth glow, plus a scrubber, a native-pixel solo hash, flash-peak and instance readouts, a per-rarity timeline with sound marks, and a motion sheet (baseline row over new row). The baseline is the R-0074 reveal as built.
Storyboard per rarity: carry, then the new charge (shake, halo grow, bulbs fill, riser), then crack, burst (rings from the capsule edge, shell fly, sparks, Epic and Legendary rays) with the sting at the pop. Legendary keeps its 1.6 s extra. Calm motion keeps the one still frame.
Quality score: 4 of 5 on every line except motivation and text load (5), self-scored and unverified. The mockup was NOT rendered (the agent had no browser), pixel numbers are hand-computed from `WheelLayout.luau`, instance counts are hand counts and flash safety is on paper only. The Luau glows are stacked discs, so the mockup's smooth glows differ (switch "smooth glow").
Open UI choices: resting bulbs dim in the reveal box only (recommend yes); Legendary charge 0.6 s (recommend); Common shake 1.5 grid if not visible (recommend); ring thickness scaled by box (3 grid).
Unverified: a rarity-coloured pip on a rarity-lit dome may be invisible in the build.

## Economy check
No economy change. Prices, odds, refunds, pools and payouts are untouched. `economy-analyst` did not run. The `economy` and `wheel` specs run unchanged as a guard (A2).

## Proposed docs/design.md changes
Add to the prize section, next to "Big wins": "Claw reveal (R-0053): after the capsule lights, the reveal grows with rarity: a build-up (shake, glow, bulb fill), a burst (rings, shell, sparks, rays from Epic) and a sting for every rarity. The claw steps keep one length for every rarity. The capsule never changes colour after it lights. Flashes stay at 3 a second or fewer, inside the claw box." Not applied: Daniel has not approved.

## Hand-off
(filled by the builder)
- Done:
- Unverified:
- Files held:
- Next session needs:
- Outstanding items:

## Trello description (paste-ready, under 15 lines)
claw-reveal-flash (R-0053). Make the prize claw cosmetic reveal bigger and flashier. Lane UI, Risk normal.
After the capsule lights: build-up (shake, glow, bulb fill), then crack and a burst (rings, shell, sparks, rays) that grows with rarity. A sting for every rarity.
Server, odds, costs and payouts do not change. Claw steps stay equal for every rarity.
Time: Common, Rare, Epic 5.0 s or less, Legendary 6.5 s or less. Skip at 1.0 s.
Flash-safe: 3 a second or fewer, inside the claw box. Calm motion: one still frame.
Touches shared: Config.luau, Sfx.luau, clawreveal.spec.luau.
Needs: Daniel listens to the new sounds. Render the mockup first.
Accept: A1 to A14 in the pack.
Pack: docs/cards/claw-reveal-flash.md. UI: docs/ui/claw-reveal-flash.md and .html.
