# B-security build report

Four cards, four commits. Nothing used Studio or Trello. I did not push. Each diff had an Opus code-reviewer pass.

## Cards

| Card | Status | Commit | What changed |
| --- | --- | --- | --- |
| 0562b6 Snack Drop forged samples | DONE | a363ddb | `tests/specs/snackdrop.spec.luau` now tests NaN, infinite and huge positions and times, junk samples, out-of-order and future times, off-floor points and the sample cap. Six mutations of `addSamples` each fail the spec. |
| 6bf58e Rate limit on MatchInput and ArcadeInput | DONE | c1fc7ef | New `src/server/RemoteGuard.luau` (token bucket and payload size walk). `StationService` drops excess calls. Numbers are in `Config.RemoteGuard`. New spec `remoteguard.spec` and scenario `remoteguard.scenario`. |
| a5a6c5 Forfeit flush | DONE | 0092341 | Main's Leave callback sends the game's pending samples in the forfeit message (`takePending` in the Snack Drop client). The server slack per sample now shrinks with the time gap. The server hash in `replaycontract.spec` is updated. New scenario `snackdropforfeit.scenario`. |
| dea276 Audit Majors M1, M2, M3 | PARTIAL | be6b1c9 | Equip rate limit and analytics cap (M1). Payload caps came with 6bf58e (M2). A report from the losing player no longer voids the battle and no longer stops the aura take (M3). One owner question is open (below). |

## Checks

- Every commit passed `scripts/check.sh` through `commit-lock.py run`.
- Each new test was mutation-checked (I broke the rule in the code and the test failed).
- The Snack Drop forfeit scenario passes for every seed tried (1 to 40) after the review fix.

## Findings fixed after review

- 0562b6: the review found that each sample got a fixed 0.3 stud allowance, so 1450 samples 1e-6 s apart moved 435 studs. The fix is in a5a6c5 because the server file is a replay-contract file.
- 6bf58e: a burst of 40 was too small for a network stall. It is now 120, with 30 a second.
- a5a6c5: the scenario depended on the seed. It now replays each path and fixes the server seed.
- dea276: a behind player could still dodge the take. The reason: the report block turned the take off at the final settlement. The block now starts after the settlement. A scenario in `aura.scenario` pins it. The server caps Equip analytics events, ignores a duplicate report and offers no rematch to a reported pair.

## Not verified

- Nothing ran in Studio. The client change (Main callback and `takePending`) has only a source-text test and the server-side scenario. Run one Snack Drop round and tap Leave twice in Studio to see the result card.
- The L2 fakes have no real network. The stall test sends 100 messages at once.
- No code re-review ran on the fixes after the first review of each card.

## Open for Daniel

1. A report at a tie (0-0, or 1-1 in the deciding round) still ends the battle with no result. In a tournament the match then goes to a coin flip. Question: must a report at a tie keep the battle running too?
2. Audit M3 also suggests a limit of report-voids a day and saving reports in a DataStore. I built neither. Question: do you want both?

## Leftovers (for Backlog cards)

- Snake: reject a fractional `turn.step` (audit M2). It needs a replay-contract edit.
- No test covers the limiter cleanup on `PlayerRemoving` in `StationService`, `CosmeticService`.
- The STE lint still flags long sentences in `docs/reviews/snackdrop-forfeit-flush-economy.md` and `docs/reviews/snackdrop-forfeit-flush-code.md`.
- A `snackdrop_round` analytics event (score, caught, sample count, path length) gives real cheat data (economy-analyst suggestion).
- Other audit Minors (m1 to m9) are not part of these cards.

## Review reports

`docs/reviews/snackdrop-forged-samples-code.md`, `docs/reviews/station-input-rate-limit-code.md`, `docs/reviews/snackdrop-forfeit-flush-code.md`, `docs/reviews/snackdrop-forfeit-flush-economy.md`, `docs/reviews/dea276-security-majors-code.md`.
