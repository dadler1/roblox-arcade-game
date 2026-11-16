# Card pack: Dev: the studio-rehearsal adapter accepts the post-cutover place
Slug: fix-rehearsal-adapter-post-cutover · Trends brief: n/a (fix) · Date: 2026-11-16
Requirements: R-0043
Lane: Fix · Product lane: process · Risk: normal · Source: Backlog card 267, `docs/reviews/overnight-merge-verify.md`

## Requirements covered
| Id | Criterion served (Daniel's verbatim words are in the ledger) | Check |
|---|---|---|
| R-0043 | criteria 5 to 7 (camera beats, per-rarity presentation, ring, bracket and NPCs) are checked by rehearsal rows | the scripted rehearsal runs end to end on the current place (Layout redesign, `ServerStorage.Venue_Retired` present) |

(Daniel's words for each id are in `docs/product/ledger.json`; this pack is a fix from the verifier's finding and changes no criterion.)

## Preferences and lessons applied
No player-facing UI changes. Test tooling only.
Lessons: none specific. The verifier hit `edit_baseline`, `edit_no_leftovers` and `config_patched` failing in `prepare` (`docs/reviews/overnight-merge-verify/studio-results.md`).

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-16 (PO, from the verifier finding; no mockup needed, see Verdict) |
| Approved by Daniel (in chat; record the date and the decisions) | [x] 2026-11-16: fix wave plan approved in chat (three Sonnet builders in group 1, tile ticket in group 2) |
| Built (commit hash) | [ ] |
| Code review (docs/reviews/fix-rehearsal-adapter-post-cutover-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | n/a |
| Economy checked, if Economy lane | n/a |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
`tests/adapters/rehearsal.luau` (the `prepare` checks around lines 222 to 256, `LAYOUT_LINE_CURRENT`, `LAYOUT_LINE_REDESIGN`), `tools/rbxtest/studio/` if the kit scripts assume the pre-cutover state, `.claude/skills/studio-rehearsal/SKILL.md` (one line on the new baseline). Claim these. Offline only: the adapter is checked by its Lune spec and by reading the verifier's failure output; the engine run is the verifier's job.

## Acceptance criteria
1. [spec] `prepare` treats a place that is already past the cutover (Layout `redesign`, `Venue_Retired` present) as a valid baseline: the three checks pass or are replaced by checks that describe the real state. (R-0043 rehearsal rows)
2. [spec] `restore` returns the place to that same post-cutover state and never re-patches Config to the old layout.
3. [spec] A pre-cutover place still fails clearly with the old message, so the adapter cannot run on the wrong state silently.
4. [review] The `studio-rehearsal` skill names the current baseline in one line.

## Test plan
| Criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| 1, 2, 3 | L1 | no Lune spec covers the adapter today (`git ls-files tests | grep -i rehears` finds only `tests/adapters/rehearsal.luau`). If its `prepare` and `restore` logic can be split into a pure function, add a spec for it (`lune run tests/run rehearsal`); otherwise the criteria are checked by the verifier's engine run and by `scripts/check.sh` (type check and lint) | build report | [ ] |
| 4 | review | diff | build report | [ ] |
| engine run | L3 | the scripted rehearsal on the playtest copy | `docs/reviews/` rehearsal table | [ ] (verifier) |

## Hand-off
- Done:
- Unverified:
- Files held:
- Next session needs:
- Outstanding items:

## Verdict
ready to approve. Finding 5 of `docs/reviews/overnight-merge-verify.md`. 1) Builder does not touch Studio. 2) It unblocks the R-0043 camera, rarity and tournament rows (card 270). 3) Low risk, tests only.
