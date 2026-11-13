# R-0043 P3 build report: NPC regulars play the Timing Clash

Owner `aura-clash-p3`, Sonnet. Covers AC5 and AC7 (criterion 4 of R-0043). Nothing changes while `Config.AuraClash.Enabled = false`: the rock-paper-scissors loop, `RegularRules.choose`, `habit`, `signatureOn` and `tell` are untouched.

## What was built

| File | Change |
|---|---|
| `src/server/RegularRules.luau` | `levelOf(regular)` (own `level`, else Regular), `clashRng(seed, round, npcId)` (one `SeedMix` stream per match seed, round and NPC), `stopPlan(level, halfPeriod, rng, bias?)`: pure, seeded, takes no player input. Fixed draw order (miss, crossing, normal) so a miss does not shift the rest. Crossing 1 or 2 by `CrossingWeights`, error `Normal(bias, sd)`, or a miss with probability `miss`; `at` is clamped to 0.01 s .. `StopWindowSeconds`. |
| `src/shared/Regulars.luau` | `level`, optional `bias` (seconds) and `clashTell` per regular: Pete and Tess Rookie, Jo Regular with bias -0.02 (early), Rae Regular, Benny Sharp, Carl Ace; extras Rookie / Regular / Rookie by position. |
| `src/server/TournamentRules.luau` | With the switch on: `simulate` is a seeded `ClashRules` match between the two levels (same stop path as a played match, `comp = 0`, coin only for a 5-round draw); `fillSeats` fills empty seats by `Config.AuraClash.TournamentFill` (nearest level if none is free), an Ace is dropped from the free list before anything is chosen, and the regulars keep the fill order so a lone player meets a Regular and the other semi is Regular v Sharp. With the switch off the old code runs unchanged. |
| `src/server/MogService.luau` | `scheduleNpcStop(m, round)` is called from `openClashRound`, before any human input: the plan comes from the NPC's level and seed alone, and the stop is delivered at `sweepAt + plan.at` through `commitStop` and `ClashRules:stop` (comp 0), so the early, late, duplicate and wrong-round checks apply to it. `runNpc` in a clash only sets a fresh seed per match (a rematch gets a new one). A miss never stops. Practice bot and entries with no level play Regular. |
| `tests/specs/clashnpc.spec.luau` (new) | Levels equal the spec; each regular's level; plan determinism by seed, round and id; AC5 (round 1 plan unchanged across five different human behaviours; later rounds at the same speed too); plan bounds; error, bias, miss and crossing rates against `Config` over 20,000 draws per level; Jo's bias override; a missed NPC round scores 100; average human (sd 55 ms) against each level over 10,000 matches (bands: economy report +-3 points); the report's extra case (top player with 20 ms jitter on them alone beats an average one, at least 70 percent); `fillSeats` never gives an Ace and follows the table, nearest level when empty; `simulate` between regulars. |
| `tests/specs/regulars.spec.luau`, `tournament.spec.luau` | Level data; the old RPS tell kept; full tournament brackets with the switch on (40 seeds each for 1, 2, 3 humans: no Ace, levels equal the table, lone player's semi, cancelled when only an Ace is left, 12 seeds played to results with a sim semi). |
| `tests/scenarios/clash.scenario.luau` | The "stops are the player's alone for now" case is replaced by two: an exact stop beats Pixel Pete and the NPC's stop appears in the reveal (position and score, no rejected stop); a player who never stops loses, and the NPC's round 1 stop equals the one from the exact-stop run (same scenario seed). |

## Measured (seeded, from the spec)

| Check | Result | Reference |
|---|---|---|
| Average human (sd 55 ms) v Rookie / Regular / Sharp / Ace, 10,000 matches each | 71.5 / 50.2 / 32.1 / 17.7 percent | economy report 71.2 / 49.9 / 31.9 / 17.6 |
| Top (26 ms plus 20 ms jitter, top only) v average (55 ms) | 72.5 percent | report J1 72.9, line 70 |

## Criteria and acceptance rows covered

- **AC5** (NPC no peeking): `clashnpc.spec` "AC5" case (L1) plus the scenario's idle-player run: the NPC's round 1 stop is the same whatever the human did. Status stays `todo` for the PO to flip after the verifier.
- **AC7** (bracket, no Ace): `clashnpc.spec` and `tournament.spec` (L1): no Ace in any bracket, fill levels by table, sim semis; `clash.scenario` L2 for the private ring against a regular. **Not covered here:** the `studio-rehearsal` rows (mog_start, arena_empty, standin_present, mog_return, tournament-to-champion); P7.
- The anti-farming line holds: an NPC win or loss pays as before; no ledger or cap code was touched.

## Deviations and notes for the PO

1. `stopPlan(level, halfPeriod, rng, bias?)` takes the round's `halfPeriod` instead of the round number (the spec says `(level, round, rng)`): a wash replays a round at the same speed, so the round number alone cannot give the speed. The round still seeds the rng through `clashRng`.
2. `tell` is **not** rewritten yet: the live tutorial (`FirstSteps`, `FirstHint`) reads `tell`, and it would describe the wrong game while the switch is off. The new lines are `clashTell`. P7 (or whoever flips `Enabled`) should point those readers at `clashTell` and P8 deletes `tell`, `habit` and `signatureOn`. Not edited: `FirstSteps`, `FirstHint` are outside this phase's files.
3. The tournament spec is `tournament.spec` (the pack and phase table call it `tournamentrules`); the brief's "updates to `regulars` and `tournamentrules`" went there.
4. The tournament fill and `simulate` change only when `Enabled` is true, so the legacy path is byte-for-byte what it was.
5. No `Config` key was added; `Levels`, `CrossingWeights` and `TournamentFill` from P1 were enough.
6. A rematch against a regular draws a new match seed (so a player cannot replay the same NPC stops by rematching).

## Not verified

- Nothing was run in Studio (not allowed this phase): the real task scheduler's timing of `scheduleNpcStop` (a `task.delay` to `sweepAt + at`) is tested on the virtual clock only. The stop time passed to the rules is the planned one, not the clock's, so a late wake-up does not shift the score; it can only delay the lamp/early-close by that wake-up.
- The tutorial still shows the RPS tells (note 2).
