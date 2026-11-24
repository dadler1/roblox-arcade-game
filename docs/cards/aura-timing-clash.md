# Card pack: Aura battle Timing Clash (replaces rock-paper-scissors)
Slug: aura-timing-clash · Trends brief: current (review by 2026-12-31) · Date: 2026-11-12
Requirements: R-0043 (supersedes and folds in R-0025)
Lane: Standard + UI + Economy (strictest: Risk high) · Product lane: game-design · Risk: high

Risk is high: the card touches `MogService`, `AuraLedger`, `AuraService` (payout and ticket paths) and the `MogPick` remote.

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0043 | "the aura minigame is feeling very lackluster. The rock-paper-scissors minigame feels inconsequential with absolutely no skill involved and that feels like the biggest thing that's missing from a comprehensive gameplay loop. Could you come up with a simple game to replace the existing aura battles that heavily incentivizes players to collect cosmetics?" | The 8 criteria in `docs/product/ledger.json` (id R-0043), mapped below as AC1 to AC16 and the economy rows E1 to E3 |

Daniel's choices in chat (2026-11-12): game = the timing clash (best of 3, about 20 s); cosmetics as look and payoff plus small capped perks (at most 5 percent on the perfect window, behind a Config flag, off until the aura policy re-review clears it).

## Preferences and lessons applied
Preferences: the designers read `docs/product/preferences/game-design.md` and `ui.md` themselves (the Brief slice is not pasted here; card-pipeline had no shell to extract it). Applied lessons (by date): 2026-11-03 private battle shows no audience; 2026-11-02 crowd faces the stage centre; 2026-11-04 crowd mix unchanged, interaction audit (every regular still challengeable), labels say what they do, one art system for game screens; 2026-11-02 zone aesthetic and approvals in chat; 2026-11-01 top-Roblox-games bar.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-12 |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-12: D1 to D3 and the lock lamp; the overlay mockup `docs/ui/aura-timing-clash-overlay.html` (visuals approved: real avatars with a light bottom overlay; Skip pill dropped from the result); the 8 starter sets (Snack Attack, Coffee Break, Ticket Rush, Retro Tunes, Space Trip, Beach Day, Cosy Nap, Pinball Party); the `docs/design.md` edits (made at build start P1). The earlier console mockup was rejected (see Correction). |
| Built (commit hash) | [ ] P1 to P6 committed; P4 in the commit named in `docs/reviews/aura-timing-clash-p4-build.md`; P5 (sets, set bonus, perk flag) in the commit named in `docs/reviews/aura-timing-clash-p5-build.md`; P6 (client overlay, set bonus disclosure) in the commit named in `docs/reviews/aura-timing-clash-p6-build.md`; P7 (cutscene staging, world effects) in the commit named in `docs/reviews/aura-timing-clash-p7-build.md`; P8 (retire RPS, remove `Enabled`) in the commit named in `docs/reviews/aura-timing-clash-p8-build.md` |
| Code review (docs/reviews/aura-timing-clash-code.md; Opus for MogService, AuraLedger, AuraService, then re-review) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked (docs/reviews/aura-timing-clash-ui.md) | [ ] |
| Economy checked after build (re-run of docs/reviews/aura-timing-clash-economy.md) | [ ] P5 re-run: GO, no Blocker or Major, 5 Minor (`docs/reviews/aura-timing-clash-p5-economy.md`); re-run again after P5 review fixes |
| Policy re-review signed in docs/review-policy-aura.md (gate before `PerksLive = true`) | [ ] |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Correction 2026-11-12 (Daniel): the battle is a world scene, not an arcade screen
Daniel, after seeing the judged console mockup: "this is all wrong. The aura battle shouldn't be an arcade game like everything else, it should still show the real player models and have the camera panning around them like before - its an opportunity for players to use their cosmetics and show them off."
- **Rejected:** `docs/ui/aura-timing-clash.html` (drawn figures, arcade console at the bottom). Its audit tooling (data-frame tags, marks) can be reused; the visuals cannot. Committed as 0a74170 for history.
- **New UI brief (ledger R-0043 criteria 3, 3b, 3c):** the real avatars with their equipped cosmetics in the venue; the camera pans on the entrance, round result and finisher beats as the Mog cutscene does today and drifts slowly during the 3 s sweep; the UI is a light overlay: a slim translucent meter and the Stop button at the bottom (about a quarter of the view at most), Leave, Report and the round score as a light overlay; window-family sticker style, no arcade bezel. Mockup frames are the overlay drawn over real Studio captures of the Mog stage with two dressed avatars (one Studio stretch of at most 5 minutes).
- **Unchanged:** the rules, economy, server phases P1 to P5, D1 to D3, the lock lamp rule, the sets, the perk. The Battle gear panel stays a window-family menu (assumed).
- **Affected phases:** P6 (client screen) builds the overlay on the existing `MogCutscene` camera, not a new screen; P4 (presentation data) gains the camera beat for the sweep drift. Ticket the redesign through `ui-designer` before P6.

**Approved 2026-11-12 (chat):** the overlay visuals ('Yes, approve the visuals'; judge v2: audit exit 0 on 26 frames, 3 defects in 45 judged lines, gap list in `docs/reviews/aura-timing-clash-overlay-audit.md`); Skip pill dropped from the match result; the 8 starter sets; the `docs/design.md` edits. UI source of truth is now `docs/ui/aura-timing-clash-overlay.md` and the overlay mockup, not `docs/ui/aura-timing-clash.md`.

## Files this ticket will touch
New: `src/shared/ClashRules.luau`, `ClashShowcase.luau`, `CosmeticSets.luau`; `src/client/ClashMeter.luau`, `ClashLayout.luau`; specs `clashrules`, `clashnpc`, `clashshowcase`, `cosmeticsets` and `tests/scenarios/clash.scenario.luau`.
Edited: `src/server/MogService.luau`, `MogFlow.luau`, `MogRules.luau` (deleted in P8), `RegularRules.luau`, `Regulars.luau`, `TournamentRules.luau`, `AuraLedger.luau`, `AuraService.luau`; `src/shared/AuraRules.luau`, `MogTimeline.luau`, `MogMoves.luau`, `MogPedestals.luau`, `Net.luau` (comment only), `Config.luau` (`AuraClash`, `UIKit.Clash`), `Catalog.luau` (`fitsSlot` loosened only), `Icons.luau`, `Sfx.luau` (4 sounds); `src/client/Mog.luau`, `MogCutscene.luau`, `MogShots.luau`, `MogStage.luau`; `tests/adapters/rehearsal.luau`; existing mog, aura and economy specs; `docs/review-policy-aura.md`, `docs/design.md` (after approval).
Shared files named: `Config.luau`, `Catalog.luau`, `Icons.luau`, spec files. Claims: `.agent-claims.json` held no claims on 2026-11-12 (the status script could not be run: no shell). Uncommitted edits in `scripts/studio/*` and `docs/reviews/wheel-engaging-code.md` do not overlap. P2, P5, P8 all touch MogService, AuraLedger or AuraService: run them one at a time, never in parallel.

## Acceptance criteria
Each tagged by source; the R-0043 criterion number is in brackets. Full wording and the Config table are in the spec (`docs/cards/aura-timing-clash-spec.md`).
- [ ] AC1 [spec, 1] Best of 3 Timing Clash; lower `off` wins a round; exact tie or double miss replayed; at most 5 rounds; sweep speed per round from `HalfPeriods` (1.0, 0.85, 0.75 s).
- [ ] AC2 [spec, 1] A typical seeded match lasts 15 to 22 s with the short intro; the 5-round ceiling is at most 53 s.
- [ ] AC3 [spec, 2] Server stop time = receive time minus clamp(ping/2, 0, 0.12); `MogPick` carries only the round number; a spec fails if any client time, position or score is read.
- [ ] AC4 [spec, 2] Early rejected and not spent; late scores 100; duplicate keeps the first; wrong round rejected; missing scores 100; two missing is a wash; bad payloads dropped.
- [ ] AC5 [spec, 2] An NPC stop is committed at round open from its seed and level before any human input; changing the human stop never changes it.
- [ ] AC6 [spec+ui, 3] One decision per state (waiting, ready, sweep, round result, match result), a visible clock, the round score; Stop target at least 44 px, text at least 16 px; checked on 750x381 first, then 401x778, 1375x1032, 1032x1375.
- [ ] AC6a [ui, 3] The opponent's lock lamp lights only after you have locked or the window closed (the mockup draws it as specified; builder follows this rule, see Conflicts). Jump button and thumbstick are hidden during a battle. Leave and Report are quiet 112x44 buttons away from Stop; the Skip pill takes the Stop slot during intros.
- [ ] AC7 [spec, 4] A full match runs in the private ring (stand-in present, arena empty, exits return the player) and in a tournament bracket with NPCs at table levels; Ace never fills a bracket seat.
- [ ] AC8 [spec, 4] Leave mid-sweep is a forfeit (no base, take or cannon); Report ends with no result; Full, Calm and Off cameras work; the cannon launches the loser's double.
- [ ] AC9 [spec, 5] `ClashShowcase` has an entry for every cosmetic kind at every rarity; every effect fits a fixed beat; nothing plays during the sweep.
- [ ] AC10 [spec, 5] Cosmetics never change results (1,000-seed outfit fuzz).
- [ ] AC11 [spec+economy, 6] A worn complete set adds `floor(base x 0.25 x 1000)` milli-aura to the passive ledger, charged to the battle cap in exact milli-aura (not floored); never on placings or forfeits; 100 battle, 60 tournament, 100 passive tick record and 200 combined hold under adversarial scripts; the gradient stays 2.2000.
- [ ] AC12 [spec, 6] `CosmeticSets`: 8 sets, Common and Rare only, no item in two sets, every id in Catalog and the ticket-wheel pool.
- [ ] AC13 [spec+economy, 7] `perfectWiden` never exceeds 0.05 and is 0 while `PerksLive = false`; top skill with no cosmetics beats an average all-Legendary player in at least 70 percent of 10,000 seeded matches (simulated 80.97 percent; 73.0 percent with 20 ms jitter); the perk moves that by 1 point or less. A spec fails if the perfect threshold is rounded up (`ceil(3.15)` = 4).
- [ ] AC14 [spec, 7] `PerksLive` is false and a spec fails if it is true while `docs/review-policy-aura.md` has no signed "Timing Clash perk" section.
- [ ] AC15 [spec, 8] Take, floor, per-pair and per-victim limits, titles, tags, hall-of-fame inputs and the Battles off switch behave as before; aura specs stay green.
- [ ] AC16 [spec, 8] After P8 no RPS path is reachable; no saved key renamed; `ProfileSchema` VERSION unchanged.
- [ ] E1 [economy, 6] Exact milli accounting is a spec of its own (economy blocker B1: a floored charge lets draw or loss farming earn thousands a day).
- [ ] E2 [economy, 6] Documentation says the passive ledger may reach 120 a day (100 ticks plus up to 20 bonus) and that at the cap a set moves 20 aura from the battle ledger into the passive one; "passive at most 100" refers to the tick record only (economy finding B2).
- [ ] E3 [economy, 7] The 5 percent figure is a go only under D1 = A, with the Perk display on the raw score (see P1 in Conflicts).

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1 rounds, scoring, washes, MaxRounds, speeds | L1 | `lune run tests/run clashrules` | check output | todo |
| AC2 match length and ceiling | L1 | `lune run tests/run mogtimeline` (clash rounds) | check output | todo |
| AC3 server time only | L1 + L2 | `clashrules`; `tests/scenarios/clash.scenario.luau` (forged fields ignored, ping fake 0.05); Opus code review of `onPick` | check output; docs/reviews/aura-timing-clash-code.md | todo |
| AC4 early, late, duplicate, wrong round, missing, bad payload | L2 | `lune run tests/run --layer L2` (`clash.scenario`) | check output | todo |
| AC5 NPC no peeking | L1 (weak) + L2 | L2 is the real evidence: `clash.scenario` ("a player who never stops loses ... first stop does not depend on the player's"). L1 `clashnpc.spec` only pins that `stopPlan` and `clashRng` take no human input (arity) | check output | todo |
| AC6, AC6a one decision per state, clock, 44 px, 16 px, lock-lamp rule, four devices | L1 + L4 | `clashlayout.spec`; `scripts/studio/clash-overlay-check.luau` per state on 750x381, 401x778, 1375x1032, 1032x1375; judge v2 on the mockup; cover-the-words test | docs/reviews/aura-timing-clash-p6-build.md; docs/reviews/aura-timing-clash-p6-ui/ | P6 built: layout, lamps, taps and text clean on four devices; ui-reviewer and cover-the-words pass pending |
| AC7 ring and bracket, no Ace in brackets | L2 + L3 | `clash.scenario`, `aurarooms.scenario`, `tournamentrules.spec`; `studio-rehearsal` mog_start, arena_empty, standin_present, mog_return, tournament-to-champion | rehearsal report | todo |
| AC8 Leave, Report, camera modes, cannon | L2 + L3 | `clash.scenario` ("leaving mid-sweep is a forfeit: no base, no take, no cannon", "a report mid-sweep ends the battle with no result"; `mog.scenario` covers the same exits for the old duel path); rehearsal mog_beats in Full and Calm | rehearsal report | todo |
| P2 Minor A: throttle floor for a stop refused as too early | L2 | `clash.scenario` "a stop refused as too early is not spent and does not use up the throttle"; `Config.AuraClash.EarlyRetrySeconds` | check output | built (review in `docs/reviews/aura-timing-clash-p2-code.md`, re-review) |
| P2 Minor B: no stale spectator `roundResult` after `over` | L2 | `clash.scenario` "someone leaving in the reveal lead: the spectators get the end and no stale round result after it". Decision 2026-11-23: the guard stays `m.ended`, so a leave in the lead of the deciding round skips that round's `roundResult` (the spectators already have `over`) | check output | built, decision recorded |
| P2 Minor 4: `closesAt` against the grace | L1 + L2 | `mogtimeline` (`clashCloseAt` adds `MaxCompensationSeconds`); `clash.scenario` "a stop sent in time that lands just after the window still counts (the compensation grace)". The client must not show a miss before `roundResult` (P4 brief note) | check output | built |
| AC9 presentation entry per kind and rarity, fixed beats | L1 + L3 | `clashshowcase.spec`, `clashfx.spec`; Studio capture of an entrance and a finisher per rarity | docs/reviews/aura-timing-clash-p7-playtest/ | P7: specs pass; entrances traced per rarity in text; contact-sheet PNGs missing (3D view blank in Studio) |
| AC10 cosmetics never change results | L1 | `clashrules` 1,000-seed outfit fuzz | check output | todo |
| AC11, E1 set bonus inside caps, exact milli | L1 + L2 receipts/data + economy | `aurarules`, `auraledger` (8 adversarial scripts, day and week), `aura.scenario`; re-run of the economy simulator (`tests/lib/economy.luau`, `economy.spec`) after P5, and again after fixes | docs/reviews/aura-timing-clash-economy.md | todo |
| AC12 set data | L1 | `cosmeticsets.spec` | check output | todo |
| AC13, E3 perk cap and skill simulation | L1 + economy | `clashrules` 10,000 seeded matches (also with 20 ms jitter; `ceil` guard) | check output | todo |
| AC14 flag gated on the policy section | L1 | `cosmeticsets.spec` doc-scan case | check output | todo |
| AC15 aura behaviour unchanged | L1 + L2 | `aurarules`, `auratitles`, `auraledger`, `auratags`, `aura.scenario` | check output | todo |
| AC16 RPS unreachable, keys unchanged | L1 | source-scan case in `auranames.spec`; profile-schema spec; Opus review of the P8 diff | check output | built (cloud, no Studio; review in `docs/reviews/aura-timing-clash-p8-code.md`) |
| E2 documentation of the 120 passive and 20 moved | L1 | `auraledger` case (day total) plus docs line | check output | todo |
| Re-run after fixes (Risk high) | all of the above | full `scripts/check.sh` and L2 | docs/reviews/aura-timing-clash-code.md (re-review) | todo |

## Hand-off
Filled by the builder before it ends (see `docs/product/ticket-template.md`).

**P4 (aura-clash-p4, 2026-11-13):** `src/shared/ClashShowcase.luau` (table, `effectFor`, empty `ById` seam), `sweep` and `sweepPortrait` shots plus `MogShots.sweepShot` (Full drifts, Calm a still, Off nothing), `Config.AuraClash.Showcase`, `tests/specs/clashshowcase.spec.luau` (402 checks). Data only, no Studio. Detail and what is unverified: `docs/reviews/aura-timing-clash-p4-build.md`. P6/P7 wire it: play the `sweep` beat at sweep start; build the effects named in the table.

**P5 (aura-clash-p5, 2026-11-13):** `src/shared/CosmeticSets.luau` (8 sets), `AuraRules` (`setBonusMilli`, `setBonusGrant`, `perfectWiden`, bonus reserved out of the battle room), `AuraLedger` (`setBonus`, bonus paid last, none on a forfeit or placing), `AuraService` (`wornSet`, `setBonusFor`, payload `setBonus`), `ProfileSchema` (`flexToday.bonus` survives a reload); specs `cosmeticsets`, `aurarules`, `auraledger` (8 adversarial scripts, day and week), `aura.scenario`. The bonus is paid only while `Config.AuraClash.Enabled` is true (P7 must not enable it before P6 ships the disclosure and `setBonus` display; P8 removes the test). Built on Sonnet, not Opus: the Opus code review and re-review are still due. Detail, decisions and what is unverified: `docs/reviews/aura-timing-clash-p5-build.md`.

**P6 (aura-clash-p6, 2026-11-14):** `src/shared/ClashLayout.luau` and `ClashScript.luau` (pure), `src/client/ClashMeter.luau` (the overlay), `MogCutscene` (a clash branch: no pedestals, `handleClash`, the showcase seam), `Mog` (message routing, the set bonus disclosure on the challenge cards and in the menu, set list), drawn icons `lock`, `stop`, `diamond`, `disc`, `leave`, `Config.AuraClash.UI` and `DisclosureShown`; specs `clashlayout`, `clashscript`; Studio audit `scripts/studio/clash-overlay-check.luau`; contact-sheet inputs `docs/reviews/aura-timing-clash-p6-ui/`. The set bonus is disclosed before a battle and in the result, and a spec fails if `Enabled` is true while `DisclosureShown` is not (P7 may now switch the clash on once the world effects exist). Not done: the mockup's full Battle gear panel (Wear button, crowd card), the world effects of the presentation table and the opponent's entrance gear (P7), the tutorial tell (P7). Measured results, deviations and what is unverified: `docs/reviews/aura-timing-clash-p6-build.md`. A `ui-reviewer` pass is the PO's next step.

**P7 (aura-clash-p7, 2026-11-14):** `ClashFx` (pure effect table, caps, crowd reaction) and `ClashStage` (builds the effects on the client), the cutscene wiring (`showcase`, `showcaseLate` for the opponent's entrance, `perfect`, `crowd`), pet extents in the `MogShots` pair bounds plus a lower landscape sweep look, `ArenaCrowd.react`, plaque styles, pet tricks on request, `ItemId` on worn accessories and pets (`CosmeticService`), the tutorial's `clashTell`, the "Aura battle!" toast gone for a clash, any emote in any flourish slot while the clash is on, ping units checked (`GetNetworkPing` is in seconds). Specs `clashfx` (new) and the extended `mogshots`, `mogshotsaspect`, `clashscript`, `firststeps`, `petmotion`, `clash.scenario`. Studio: casual battle vs a regular, win panel with the set chip and disclosure, Calm and Off, tournament to champion, overlay clean on the four devices. Not verified: contact sheets (3D view blank), the scripted rehearsal kit (Studio HTTP allowlist), Report, the opponent's emote effects, the cannon trail recolour. `Enabled` stays false (P8 removes it). Detail: `docs/reviews/aura-timing-clash-p7-build.md`.

**P8 (cloud build, 2026-11-15):** rock-paper-scissors and `Config.AuraClash.Enabled` are gone: `MogRules`, `MogStage`, the read loop, the legacy panel, the RPS NPC choosers and habits, the retired Config keys; the set bonus is unconditional; the tutorial reads `clashTell` only; `auranames.spec` holds the AC16 scan. `PerksLive` and `Perk.ScoresOutcome` untouched (Gate G is Daniel's). Deviation: the Rematch and Done pedestals of `MogStage` were unreachable since P6 and are deleted with the file. The PA-2.4 rematch hint, missing from the overlay, was added after review as a toast when Rematch appears. Detail, every deletion and what Studio must still check: `docs/reviews/aura-timing-clash-p8-build.md`. **GO-LIVE NOTE (Opus review, Major 1):** `Enabled` was still `false` in git before P8, so this phase is the first one in which every casual battle, regular challenge and tournament match runs the Timing Clash and the 25 percent set bonus pays; there is no switch to roll back. Needs Daniel's explicit go-live approval in chat (record the date here), and no publish before Gate G is signed and the L3 rehearsal and L4 device and tournament runs pass on this build. The PA-2.4 rematch line now shows as a toast when Rematch appears (`ClashLayout.rematchNotice`); a ui-reviewer look is still due. Review: `docs/reviews/aura-timing-clash-p8-code.md`.

## Verdict
Needs decisions: the design is complete and consistent, but three decisions (D1 to D3) and one conflict (lock lamp) need Daniel before building.
1. The perk as Daniel asked ("widen the perfect window") cannot change who wins without breaking "No pay-to-win" and `docs/design.md` lines 82 and 108. The recommendation is presentation only (D1 = A): the 5 percent widening changes what is celebrated as Perfect, not the result. Integer rounding would make it a no-op, so the Perfect badge compares the raw score.
2. The set bonus is +4.5 aura on a casual 15-minute day, +12 on a 45-minute day, and is safe against farming only with exact milli charging against the battle cap (the economy blocker B1).
3. Nine build phases, three of them (P2, P5, P8) on the payout path with Opus review; the old game keeps running behind `AuraClash.Enabled` until P7 so no commit breaks the game. The mockup is not yet rendered or measured.

## Daniel to approve
- [x] D1 perk effect: **Daniel chose A (celebrate only), 2026-11-12.** Recommend A: the widened window changes only what is celebrated as Perfect (outcome-neutral, 5 percent cap, `PerksLive` false until the policy re-review). B (a perfect counts as 0 off) lets a paid-random rarity change a duel (+0.23 points of win rate at average skill, +0.88 at top skill) and fails the ethics line; economy says no-go on B.
- [x] D2 where the set bonus lands: **Daniel chose A (passive ledger, counted on the battle cap), 2026-11-12.** Recommend A: the passive ledger, counted on the battle cap (never taken, off the hall of fame). B: battle ledger, needs policy lines PA-3.1 and PA-4.4 changed and pays about two thirds as much.
- [x] D3 what completes a set: **Daniel chose A (wear one Hat, Back and Pet of a set, no stacking), 2026-11-12.** Recommend A: wearing one Hat, Back and Pet of a set, no stacking (two of three pieces give nothing). B: owning sets stacks +5 percent each, up to 4; a stronger collection pull but gacha-completion pressure.
- [x] Lock lamp rule: **Daniel chose the recommendation (light after your own lock or the close), 2026-11-12.** Recommend: the opponent's lamp lights only after you locked or the window closed, so it cannot reveal where they stopped.
- [ ] Draw the 8 starter sets as proposed in the spec (Snack Attack, Coffee Break, Ticket Rush, Retro Tunes, Space Trip, Beach Day, Cosy Nap, Pinball Party), and approve the `docs/design.md` edits below once built.

## Daniel's decisions, chat 2026-11-12
- Chose the timing clash and 'Both, perks capped small' (look and payoff plus a perk capped at 5 percent) before the design run. After the economy check he chose **D1 A**: the perk is presentation only (the widened window changes what is celebrated as Perfect, never who wins; `PerksLive` stays false until the policy re-review); **D2 A**: the set bonus goes into the passive ledger counted on the battle cap in exact milli-aura; **D3 A**: a set is complete when one Hat, one Back item and one Pet of it are worn, no stacking; the lock lamp lights only after your own lock or the close.
- Effect on R-0043 criteria 6 and 7 (ledger updated): the perk no longer changes outcomes, so the simulation criterion becomes 'the widened window does not change any round result'.

## Conflicts for Daniel
1. Perk no-op (economy P1): the spec's integer rule `off <= 3.15` equals `off <= 3`, so the perk as written does nothing under A or B. Resolution proposed here: A with the Perfect badge shown on the raw score (about +1.1 points of Perfects shown, 21.9 to 23.0 percent, still outcome-neutral). Spec and economy agree once that is adopted; the spec text still reads the integer way, so the builder follows this pack.
2. Lock lamp (UI vs spec): the spec shows the opponent's lock pip; the UI designer found the instant it lights tells you roughly where they stopped. Resolution: light it after your own lock or the close. The mockup shows the pip as the spec wrote it; the builder follows the rule above.
3. Passive wording (economy B2): the spec says passive stays at most 100; with the bonus the passive ledger can hold 120. Wording to change in the policy re-review and the aura card.
4. Perk vs `Config.Perks.NeverContexts` and `docs/design.md`: the perk is its own `Config.AuraClash.Perk` number, not a `Config.Perks` kind, so those bans are untouched.
5. Economy used a re-implementation of the meter and NPC levels (ClashRules does not exist yet); the set-bonus runs used the real `AuraRules`. Re-run after P1 and P5.
6. UI mockup is unrendered and unmeasured (no browser available to the designer): needs one render pass and judge v2 before approval of the visuals.

## Card spec
The full game-designer spec (rules, server authority, NPC levels, presentation table, sets, set bonus, perk, retire plan, build phases, Config table, metrics, ethics check) is at `docs/cards/aura-timing-clash-spec.md`, verbatim. Key numbers: meter is a triangle wave, passes of 1.0 / 0.85 / 0.75 s; score is points off centre 0 to 100, miss = 100; perfect at 3 or less (about 15 ms); exact tie replayed, at most 5 rounds; about 4.6 s a round, 17 to 20 s a match; stop time = receive minus min(0.12, ping/2); NPC levels Rookie / Regular / Sharp / Ace with timing SD 85 / 55 / 38 / 26 ms, Ace never in a bracket; set bonus 25 percent of base; perk cap 0.05, flag false.

Build phases (one commit each): P1 rules and spec (Sonnet); P2 server flow and remote (Opus, Opus review); P3 NPC levels; P4 presentation data; P5 sets, set bonus, perk flag (Opus, Opus review, economy re-run); P6 client screen (ui-reviewer, L4); P7 cutscene staging (playtester); Gate G policy re-review signed by Daniel before `PerksLive = true` or publish; P8 retire RPS (Opus review of the whole MogService diff).

## UI brief
Designed by `ui-designer`: the battle screen per state (waiting, ready, sweep, round result, match result with aura line and set bonus, never a red loss), Leave and Report, and a Battle gear panel (round 1/2/3 flourish slots, finisher, set progress "2/3"), on four devices. Self-score: Clarity 4, Feedback 4, Reward 4, Visual 4, Motivation 5, Mobile 4, Polish 4, Immersion 4, Text load 5, Fun 4 (nothing under 4; two lines provisional until rendered). New pieces: `ClashLayout.luau`, `ClashMeter.luau`, `Config.UIKit.Clash`, drawn icons, sounds ClashTick, ClashGo, ClashLock, ClashPerfect; no new colours. Also: hide jump and thumbstick during a battle; set bonus needs a decimal display rule ("+1.2"). Files: `docs/ui/aura-timing-clash.md` and `docs/ui/aura-timing-clash.html`.

## Economy check
Verdict: fair-first yes; safe against farming only with exact milli charging against the battle cap; 5 percent perk GO under D1 = A, NO-GO under D1 = B. Report: `docs/reviews/aura-timing-clash-economy.md`. Numbers: set bonus +4.5 aura on a casual 15-minute day, +12 on 45 minutes, same for Common and Rare sets; gradient 2.2000 unchanged; caps hold in 8 adversarial scripts over a day and a week. Average human wins 71.2 / 49.9 / 31.9 / 17.6 percent against Rookie / Regular / Sharp / Ace. Skill dominates: 5 ms of timing SD is worth 4.4 points of win rate; the top player with no cosmetics beats an average all-Legendary player 80.97 percent. Recommended Config: keep `SetBonus` 0.25, `PerkCap` 0.05, `PerksLive` false, levels as specced; add `SetBonusCountsOnBattleCap`, `Perk.ScoresOutcome = false`, `Perk.DisplayCompare = "raw"` and a milli `bonus` field inside `flexToday`.

## Proposed docs/design.md changes
Once Daniel approves (not made yet): line 109 (Loop) replaced with the Timing Clash loop; line 108 gains "A cosmetic may change how a stop is celebrated, never how it is scored"; lines 112 to 113 (MG1, cutscene) change from pedestal picks to one Stop button over a sweeping meter, ties replayed; a new economy bullet for the set bonus (25 percent of base, passive ledger, counted on the battle cap in exact milli-aura, Common and Rare sets only). Full text in the spec section 7.

## Trello description (paste-ready, under 15 lines)
Aura battle Timing Clash (R-0043, replaces rock-paper-scissors; folds R-0025). Risk high.
Best of 3, about 20 s: both players stop a sweeping meter nearest the centre; server judges from its own clock; remote carries only the round number.
Cosmetics give entrances, finishers and crowd reactions; wearing a full Common/Rare set adds 25 percent of battle aura (passive ledger, counted on the 100 battle cap, exact milli). Perk (max 5 percent perfect window) behind a flag, off until the policy re-review.
NPC regulars at Rookie/Regular/Sharp/Ace; Ace never in brackets.
Acceptance: AC1 to AC16 and E1 to E3 in the pack; test plan L1 to L4 plus economy re-run.
Needs Daniel: D1 perk effect, D2 set bonus ledger, D3 set definition, lock-lamp rule.
Pack: docs/cards/aura-timing-clash.md · spec: docs/cards/aura-timing-clash-spec.md
UI: docs/ui/aura-timing-clash.md and .html · Economy: docs/reviews/aura-timing-clash-economy.md
