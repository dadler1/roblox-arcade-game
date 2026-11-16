# Verification: overnight-merge wave (2026-11-16, verifier-overnight-merge)

Code under test: `main` at ad4c704 (aura P8, progression P2 to P4, Fizz Float FF-1, bumper cars P1 to P2, ball pit P1 to P2). Brief: `overnight-merge-verify-brief.md`.

**Result: no requirement is `verified`.** Offline checks all pass. The Studio stretches did not run: the sync check showed that the open place does not hold main (`overnight-merge-verify/sync-check.md`), so every engine and device criterion is blocked until the PO gets a Rojo accept (or `push-scripts.py`) and, for the venue changes, a publish. Nothing was fixed or changed in the place.

## Offline results (all pass)
- `scripts/check.sh --summary`: 192,991 checks, 0 failed, 157 spec files (`overnight-merge-verify/offline-check.txt`).
- Named specs and L2 layer (`overnight-merge-verify/offline-specs.txt`): economy 411, fizzfloat 375 (spec and scenario), replaycontract 89, aura group 2,001, bumper group 22,060, ballpit 32,636, mastery group 1,344, payout 123, clash group 17,182, profileschema 131, auranames 21, cosmeticsets 301, venuelayout 3,517, ledger 1,900, L2 layer 2,910; all 0 failed. `arcadepool` and `wishlist` match no spec file (the pool tests live in `economy`, `payout` and `tickets.scenario`; the Wishlist meter P5 is not built).
- Fizz Float payout path read: `TicketService.payFizzFloat` calls `payPooled(..., "FizzFloat")`, which calls `PayoutRules.takePooled`; `fizzfloat.scenario` expects the second run to pay 10 and the third 6 (lines 204 to 212) and passes. The unused `ProfileSchema.fizzFloat` legacy record is still there (line 37, 80): noted, not removed.

## Criteria table
| Req | Criterion | Check run | Result | Evidence |
| --- | --- | --- | --- | --- |
| R-0027 | 1 kit, pack approval, replay contract, server authority | `fizzfloat`, `replaycontract`, `economy` specs; `docs/ui/new-arcade-game-checklist.md` rows not walked in Studio | partial (offline pass) | offline-specs.txt |
| R-0027 | 2 station left of Basket Toss with seat, prompt, board; venue backup after the change | needs FF-2 (stations 59 to 62 not built per the cloud report) | blocked, not built | cloud-fizzfloat-report.md |
| R-0027 | Phone cost: about 350 field instances against a budget of 160 | needs a device-simulator run | **not measured** (Studio stale) | none |
| R-0043 | 1, 2 rules and server authority | `clash`, `clashrules`, `clashnpc` specs, `clash.scenario` (forged, duplicate, missing) | pass offline | offline-specs.txt |
| R-0043 | 3, 4, 5, 7 (UI, camera, effects, presentation) | needs Studio, four devices, captures | blocked | sync-check.md |
| R-0043 | 6 ring, bracket, NPCs | `clash.scenario`, `aurarooms.scenario`, `tournament.scenario` pass; rehearsal tournament step not run | partial | offline-specs.txt |
| R-0043 | 8, 9 set bonus, perk cap | `aurarules`, `auraledger`, `economy`, `cosmeticsets`, `clashrules` pass; `PerksLive` stays false | pass offline (policy sign-off is Gate G) | offline-specs.txt |
| R-0043 | 10 old aura behaviour, RPS gone | `auranames` scan, `aura*` specs pass | pass offline | offline-specs.txt |
| R-0044 | 1 drivable bumper cars | `bumpercars.scenario` pass; no rink built (P3 not done) | blocked, not built | cloud-bumper-cars-report.md |
| R-0044 | 2 no rewards | `bumpernoreward` spec, `bumpercars.scenario` no_reward | pass offline; code-review of diff exists | offline-specs.txt |
| R-0044 | 3 placement approved, zone check | `zoneaesthetics` in check run | partial | offline-check.txt |
| R-0045 | 1 splash, bounce, sound | `ballpit.spec` pass; engine effect unseen | blocked | sync-check.md |
| R-0045 | 2 cap, budget, leave on all sides | `ballpit.spec` caps pass; budget audit and walk rows not written or run | blocked | sync-check.md |
| R-0045 | 3 placement approved | pack and ledger note | partial | ledger notes |
| R-0047 | 1 wins pay 10, 10, 13, 9; caps unchanged | `economy` 411, `payout` 123, `tickets.scenario` pass | pass offline | offline-specs.txt |
| R-0047 | 2 fair-first rows, collusion | `economy` ENFORCE_FAIR_FIRST rows pass | pass offline | offline-specs.txt |
| R-0047 | 3 design.md corrected "to the measured numbers" | the card hand-off says corrected; the cloud report lists the pack-size sentence as skipped; **I did not check the doc against the economy numbers** | unverified | none |
| R-0048 | 1 mastery pays no tickets or aura | `mastery` specs and scenario pass | pass offline | offline-specs.txt |
| R-0048 | 2 daily pool 90, 20 full then half, never 0, UTC | `economy`, `payout`, `tickets.scenario` pass; no real Studio walk | pass offline | offline-specs.txt |
| R-0048 | 3 pity rule | Wishlist meter P5 not built | blocked, not built | cloud-progression-report.md |
| R-0048 | 4 Fizz Float joins the pool | scenario pass | pass offline | offline-specs.txt |
| R-0048 | UI: progress bar, Mastery window, results line (P4 last fit fix never re-reviewed) | needs Studio on three devices | blocked | sync-check.md |

Statuses were left as they are: a requirement is `verified` only when every criterion passes with evidence, and each of the six has at least one criterion that is blocked, not built or not measured. Ledger notes carry the reason.

## Findings
- **Studio lags git** (sync-check.md). Not a code defect: the place needs the sync before any engine check.
- Fizz Float phone cost: still the open measurement (about 350 against 160). It needs the simulator at 750x381 once Fizz Float is in Studio.
- R-0043 notes in the ledger still say "Flag Enabled stays false"; after P8 there is no flag, so battles run the clash as soon as the place has main (the cloud report's go-live note). Daniel's approval of go-live is the open decision.

## Hand-off
- Done: offline verification of the whole wave on main ad4c704 (check.sh 192,991 checks, 0 failed; named specs and L2 layer green); sync check against the open place; ledger notes written; no status changed.
- Unverified: every Studio and device criterion for R-0027, R-0043, R-0044, R-0045 and R-0048 (rehearsal rows, Clash round, daily-pool walk, progress UI and clash overlay on three devices, Fizz Float phone cost); R-0047 criterion 3 (design.md wording).
- Files held: none after the commit (claims released).
- Next session needs: the PO to get the place onto main (Rojo accept or `push-scripts.py`, and a publish if the venue changes are to be tested in the saved place), then rerun this brief's Studio steps 3 to 5 with `docs/reviews/overnight-merge-verify/sync-check.md` showing `0 differ`.
- Outstanding items (the PO logs the Backlog cards): "Verify wave overnight-merge in Studio after sync" (engine criteria above); "Measure Fizz Float phone cost (350 vs 160 instances)"; "Check design.md payout wording (R-0047.3)"; Fizz Float FF-2 stations, bumper cars P3 to P5 and ball pit rehearsal rows are not built, so R-0027.2, R-0044.1 and R-0045.2 cannot pass yet.
