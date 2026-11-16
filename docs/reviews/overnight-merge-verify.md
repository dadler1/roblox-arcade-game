# Verification: overnight-merge wave (2026-11-16, verifier-overnight-merge)

Code under test: `main` at ad4c704 (aura P8, progression P2 to P4, Fizz Float FF-1, bumper cars P1 to P2, ball pit P1 to P2). Brief: `overnight-merge-verify-brief.md`. Evidence folder: `overnight-merge-verify/`.

**Result: no requirement is `verified`.** Offline checks all pass. The place was stale at first (`overnight-merge-verify/sync-check.md`); after Daniel's Rojo accept the sync check showed `0 differ` (`sync-retries.txt`), and a hand-driven Studio stretch ran on phone landscape, phone portrait and tablet portrait (`studio-results.md`). Each requirement still has criteria that are not built, not run or not measured. Nothing was fixed; the saved place and its venue were not changed (the receiver is stopped, the lock released, the simulator reset).

## Offline results (all pass)
- `scripts/check.sh --summary`: 192,991 checks, 0 failed, 157 spec files (`offline-check.txt`).
- Named specs and the L2 layer (`offline-specs.txt`): economy 411, fizzfloat 375, replaycontract 89, aura group 2,001, bumper group 22,060, ballpit 32,636, mastery group 1,344, payout 123, clash group 17,182, profileschema 131, auranames 21, cosmeticsets 301, venuelayout 3,517, ledger 1,900, L2 layer 2,910; all 0 failed. `arcadepool` and `wishlist` match no spec file (the pool tests live in `economy`, `payout` and `tickets.scenario`; the Wishlist meter P5 is not built).
- Fizz Float payout path: `TicketService.payFizzFloat` calls `payPooled(..., "FizzFloat")` and `PayoutRules.takePooled`; `fizzfloat.scenario` expects the second run to pay 10 and the third 6 (lines 204 to 212) and passes. The unused `ProfileSchema.fizzFloat` legacy record is still there (lines 37, 80): noted, not removed.

## Studio results (summary; detail in `studio-results.md`)
- Sync: repo 265 scripts, Studio 265, 0 differ, after the Rojo accept (try 3).
- The scripted rehearsal could not run: `prepare` fails its baseline because the place is already past the VR9 cutover (Config `Layout = "redesign"`, `ServerStorage.Venue_Retired` present).
- Bumper cars: 0 cars, 6 bays empty (rink not built, P3).
- Ball pit: built by `Venue.ensure` in the playtest; 8 of 8 walks (4 sides, 4 corners) enter and leave; hip height 3.0 to 1.4 and back; absent from the saved venue.
- Earned-today card: fits and clean on 750x381, 401x778 and 1032x1375.
- Clash round on 750x381: ran from start to the Final panel with set-bonus line; overlay controls look right but were not measured numerically.
- Fizz Float (test station cloned in the playtest only): runs on 750x381 and 401x778; field 398 GuiObjects against the 160 budget.

## Criteria table
| Req | Criterion | Check run | Result | Evidence |
| --- | --- | --- | --- | --- |
| R-0027 | 1 kit, replay contract, server authority | `fizzfloat`, `replaycontract`, `economy` specs pass; kit checklist rows and economy-analyst report not re-walked | partial | offline-specs.txt |
| R-0027 | 2 station left of Basket Toss, seat, prompt, board; venue backup after change | 0 FizzFloat stations in the venue (FF-2 not built) | blocked, not built | studio-results.md |
| R-0027 | Phone cost, about 350 field instances against 160 | counted in the engine: 398 field GuiObjects (491 in the screen) on 750x381 and the same 398 on 401x778; frame time not measurable (Studio capped at about 15 fps, 66.7 ms with Fizz Float and with Snack Drop alike) | **finding: over budget; frame cost not measured** | studio-results.md, phone750-fizzfloat-screen.jpg |
| R-0043 | 1, 2 rules and server authority | `clash`, `clashrules`, `clashnpc` specs, `clash.scenario` (forged, duplicate, missing) | pass offline | offline-specs.txt |
| R-0043 | 3, 4 battle UI, overlay on four devices, about a quarter of the view | seen on 750x381 only, not measured; the Earned-today card overlaps the overlay (finding 1) | blocked / partial | phone750-clash-*.jpg |
| R-0043 | 5, 7 camera beats, presentation per rarity | not run (rehearsal blocked, no capture per rarity) | not verified | none |
| R-0043 | 6 ring, bracket, NPCs | scenarios green; a casual battle vs the practice bot ran to Final in the private ring; tournament-to-champion not run | partial | offline-specs.txt, phone750-clash-final-card-open.jpg |
| R-0043 | 8, 9 set bonus, perk cap | specs green; set-bonus line shown on the result; `PerksLive` stays false (policy sign-off is Gate G) | pass offline | offline-specs.txt |
| R-0043 | 10 old aura behaviour, RPS gone | `auranames` scan, `aura*` specs | pass offline | offline-specs.txt |
| R-0044 | 1 drivable bumper cars | `("bumper")` says 0 cars, 6 bays without a car | blocked, not built (P3 to P5) | studio-results.md |
| R-0044 | 2 no rewards | `bumpernoreward`, `bumpercars.scenario` no_reward | pass offline | offline-specs.txt |
| R-0044 | 3 placement approved, zone check | `zoneaesthetics` in the check run; Daniel's approval is in the ledger notes | partial | offline-check.txt |
| R-0045 | 1 splash, bounce, sound | `ballpit.spec` pass; nobody jumped in, no sound or capture | not verified | none |
| R-0045 | 2 cap, budget, leave on all sides | walk in and out on 8 approaches pass; part count 16 (spec cap 30); stage budget audit, hemmed-in and phone perf not run | partial | studio-results.md |
| R-0045 | 3 placement approved | ledger note (Daniel chose Party Room centre) | partial | ledger |
| R-0047 | 1 wins pay 10, 10, 13, 9; caps unchanged | `economy` 411, `payout` 123, `tickets.scenario` | pass offline | offline-specs.txt |
| R-0047 | 2 fair-first rows, collusion | `economy` ENFORCE_FAIR_FIRST rows | pass offline | offline-specs.txt |
| R-0047 | 3 design.md wording corrected to measured numbers | not compared; the cloud report lists the pack-size sentence as skipped | not verified | none |
| R-0048 | 1 mastery pays no tickets or aura | `mastery` specs and scenario | pass offline | offline-specs.txt |
| R-0048 | 2 daily pool 90, 20 full then half, never 0, UTC | `economy`, `payout`, `tickets.scenario` pass; bar and card show 0 / 90 in the engine; no real pool walk or UTC roll (no DevCommand fills the pool) | pass offline, engine walk not done | offline-specs.txt, phone750-earned-today-card.jpg |
| R-0048 | 3 pity rule | Wishlist meter P5 not built | blocked, not built | cloud-progression-report.md |
| R-0048 | 4 Fizz Float joins the pool | pays through the pool (scenario); the card has no Fizz Float tile (finding 2) | partial | studio-results.md |
| R-0048 | UI: progress bar and card on three devices | card and bar clean on 750x381, 401x778, 1032x1375; Mastery window and results XP line not reached (finding 4) | partial | the three card images |

A requirement is `verified` only when every criterion passes with evidence; each of the six has at least one criterion that is blocked, not built or not run. Ledger notes carry the reason.

## Findings (not fixed; the PO makes tickets)
1. **The Earned-today card stays open when an aura battle starts**; the meter, Stop and Leave sit over it and Leave touches its edge (R-0043 and R-0048). Images `phone750-battle-start-card-open.jpg`, `phone750-clash-round1-card-open.jpg`, `phone750-clash-final-card-open.jpg`.
2. **Fizz Float has no tile on the Earned-today card**: `PoolLayout.Games` omits it although it pays through the pool (R-0048.4).
3. **Fizz Float phone cost**: 398 GuiObjects in the field (491 in the screen) against the budget of 160, on 750x381 and 401x778; the frame cost could not be measured because this Studio runs at about 15 fps (66.7 ms) with a 93-object screen too. Waive the budget or ask for coarser art; a real phone or a Studio window with a free frame rate would close it.
4. **The Mastery window is unreachable in a playtest** (its button appears only when the pool is full, no DevCommand fills it), so the P4 last fit fix is still unseen.
5. **The rehearsal adapter is out of date** for the post-cutover place: `prepare` fails `edit_baseline`, `edit_no_leftovers`, `config_patched`.
6. The venue's saved Edit state has no ball pit, so the pit will exist only after the place runs the new `Venue.ensure` (a published server, or a Studio save after the build); the venue backup after that change is still to be taken (backup of 2026-11-16, 7362 instances, hash 166302445, predates it).
7. R-0043 ledger notes still say the flag stays false; after P8 there is no flag, so go-live waits on Daniel's approval (cloud P8 report).
8. The unused `fizzFloat` record in `ProfileSchema` (lines 37, 80) remains; noted per the brief.

## Hand-off
- Done: offline verification of the whole wave on main ad4c704 (check.sh 192,991 checks, 0 failed, named specs and L2 green); sync check, Rojo accept and a hand-driven Studio stretch (card on 3 viewports, clash round on 750x381, Fizz Float on 2 viewports, ball pit walk, bumper audit); ledger notes written; no status changed.
- Unverified: scripted rehearsal rows; tournament-to-champion; camera beats and per-rarity captures; clash overlay measured on four devices; ball pit splash, sound, budget and hemmed-in rows; bumper cars (not built); Fizz Float stations and backup (not built); pity rule (not built); Mastery window and results XP line; a real daily-pool walk and UTC roll; R-0047 design.md wording.
- Files held: none after the commit (claims released, lock released, receiver stopped).
- Next session needs: this file, `overnight-merge-verify/studio-results.md`; a rehearsal adapter that accepts the post-cutover place, a DevCommand that fills the arcade pool, then Fizz Float FF-2 stations, bumper cars P3 to P5 and the ball pit rehearsal rows.
- Outstanding items (the PO logs the Backlog cards): "Fix: Earned-today card stays open over aura battles"; "Fix: Fizz Float tile missing from the pool card"; "Decide: Fizz Float GUI budget 398 vs 160 (waive or coarser art), then measure frame cost on a real phone"; "Dev: DevCommand to fill the arcade pool, then see the Mastery window (R-0048 P4 fit fix)"; "Dev: update the studio-rehearsal adapter for the post-cutover place"; "Venue backup after the ball pit is built in the saved place"; "Verify R-0045 splash, sound, budget, hemmed-in"; "Verify R-0043 UI on four devices and the tournament to champion"; "Check design.md payout wording (R-0047.3)"; Fizz Float FF-2, bumper cars P3 to P5 and the pity meter P5 are not built, so R-0027.2, R-0044.1 and R-0048.3 cannot pass yet.
