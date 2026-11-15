# Mutation sanity for the L2 scenarios

A scenario is only trusted after a deliberately injected bug makes it fail. This folder holds the injected bugs and a runner that checks, for each one, that the scenario meant to catch it really does.

```bash
export PATH="$HOME/.rokit/bin:$PATH"
lune run tests/mutation/run              # every mutation, about 15 seconds
lune run tests/mutation/run shop         # only mutations whose id contains "shop"
```

## How it works

- `mutations.luau` is the list: an id, the bug in words, the file, the exact text to find (it must occur once), the text to put in its place, the scenario file to run and the name of the scenario that must fail.
- `run.luau` copies `src/`, `tests/` and `tools/` to a folder in the system temp directory and works only there. The working tree, and any Rojo sync of it, is never touched; the copy is deleted at the end. For each mutation it runs the scenario file unmutated first (it must pass), applies the one change, runs the file again, requires a failure that names the expected scenario, and puts the original text back before the next mutation. It exits 1 if a mutation survives, is caught by the wrong scenario or could not be applied.
- `tests/specs/mutation.spec.luau` runs with every `scripts/check.sh`: it checks that each `find` text still occurs exactly once in its file and that the scenario named in `caughtBy` still exists. A refactor that moves a mutated line fails that spec, not the slow runner.

## Adding a mutation

1. Pick a bug class the new scenario is meant to catch (a check removed, a value doubled, a guard inverted, a timer shortened).
2. Add an entry to `mutations.luau` with the smallest change that introduces it. Use long strings (`[[ ... ]]`) for several lines and keep the tabs.
3. `lune run tests/mutation/run <id>`; the status must read `caught` and the first failing check should be the one you expect. A mutation that `SURVIVED` shows a scenario that does not test what it claims: fix the scenario, not the list.

## Last run (23 mutations, all caught)

| Mutation | Bug injected | Caught by (first failing check) |
|---|---|---|
| `receipt-idempotency` | a purchase id is granted every time it is delivered | shop: "the balance is unchanged after duplicates (got 420, expected 120)" |
| `grant-twice` | a ticket pack pays twice | shop: "the pack's tickets arrive (got 220, expected 120)" |
| `confirm-without-save` | a receipt is confirmed though its save failed | shop: "the receipt is NotProcessedYet" |
| `grant-ignores-refusal` | a purchase is confirmed though DataService.addTickets refused the tickets | shop: "NaN: the receipt is NotProcessedYet" |
| `skip-daily-cap` | the daily ticket cap never limits a payout | tickets: "opponent 7: pays what the cap leaves (got 9, expected 6)" |
| `full-station` | a player can sit in a taken seat of a running match | stations: "the dev seat command also refuses" |
| `timer-early` | a board-game turn timer fires ten times too early | stations: "the match goes on" |
| `tournament-skips-final` | the second semi-final is treated as the final | tournament: "it was announced" |
| `duels-off-at-signup` | a Duels-off player can sign up for the tournament | tournament: "Duels off cannot sign up" |
| `remote-type-check` | MogChallenge no longer checks its argument is a number | fuzz: "no error escaped a handler: MogChallenge [idle / no arguments]" |
| `stop-any-round` | a stop is accepted for any round number | clash: "one early stop was refused by the rules (got 5, expected 1)" |
| `session-lock` | another server's fresh lock is ignored | data: "still waiting, not kicked yet" |
| `final-save-keeps-lock` | the final save keeps the session lock | data: "the lock was released" |
| `aisle-walls-ignored` | an aisle leg ignores walls | regulars: "one warning names the dropped corners (got 0, expected 1)" |
| `score-guard-removed` | TicketService stops checking a solo-game score is finite and non-negative | tickets: "paySnake with NaN: the cap window did not start (got 1700000001, expected 0)" |
| `add-tickets-guard-removed` | DataService.addTickets accepts a NaN or infinite amount | tickets: "a refused change sends the client nothing (got 50, expected 1)" |
| `board-inf-guard-removed` | BoardService.record accepts an infinite score | tickets: "+inf is not a personal best" |
| `cap-record-check-removed` | a damaged saved daily-cap record is trusted | tickets: "paySnake does not throw on a damaged record" |
| `bumper-no-deck` | a bumper car driver who gets out is left where the car was, not put on the deck | bumpercars: "the exit lands on bay 3's deck spot (x) (got -50, expected -74)" |
| `bumper-prompt-stays-off` | a parked bumper car's Drive prompt is not switched back on | bumpercars: "a plain exit: the prompt is on" |
| `bumper-strikes-never-trip` | three strikes in 20 s never set the driver down | bumpercars: "three strikes in 20 s set the driver down (got Humanoid, expected nil)" |
| `bumper-taken-car-can-be-retaken` | the Drive handler does not check the bay is free | bumpercars: "a stale trigger on a returning car seats nobody" |
| `bumper-wires-template` | a tagged car template in ServerStorage can be wired as a bay's car | bumpercars: "a tagged template in storage is never wired as a bay's car" |

The same list is summarised in the mutation table of `docs/testing.md`. The runner never leaves a mutation applied in the working tree, and no mutation is ever committed.
