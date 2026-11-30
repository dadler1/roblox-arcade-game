## Code review: hide-aura-battles, commit 204f5f1 (review)
Lane: game-design · Risk: medium (card says normal-tier review of a server switch) · Trends brief: current (review by 2026-12-31). The trend "duels honour Duels off" did not change the checks: the new gate sits before the Duels-off checks and only adds a refusal.

**Verdict** — ready. 0 Blocker, 0 Major, 2 Minor.

**Checks** — `scripts/check.sh --summary`: 231555 checks, 0 failed, 203 spec files. All checks passed.

### Findings
| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/server/MogService.luau (closeArena, wall at mouth.z, height 14) | The wall is built from the layout and the saved place is not checked for other ways into the arena (balcony or bridge over the mouth, `bridge = rect(76,124,-10,-1)`). | A player could still reach the pit by another route, or the 1-stud wall could cut the bridge walkway. Not visible in code. | Needs Studio: one walk test at the mouth and the bridge. |
| Minor | tests/specs/battles-hidden.spec.luau | The client checks are source scans (string `has`), not behaviour. | A refactor that keeps the string but breaks the gate would pass. | Acceptable for launch; the server gate has real L2 tests. |

### Focus answers
1. Server refusal: met. `onChallenge`, `onRespond`, `onRematchVote` (MogService), `startNpc`, `startTournament` (returns nil, "off"), `RegularService.challenge`, and `TournamentService.onJoin` (and `start` returns early, so no sign-up window opens) all return with no notice, no `warn` and no error. `startPractice` and `startRegular` go through `startNpc`, so they refuse too. The remaining remotes (Pick, Leave, Report, Setting, Slot, Blocked, Skip) need an existing match, so they start nothing. `battles-hidden.scenario.luau` checks no MogState, Notice or TournamentState event.
2. Dead UI: met. The HUD door uses `present = false` (Doors supports `present`, line 75). `Mog.openMenu` returns early. The FirstHint "arena" stage returns nil. The quest goal is off through `duelsOff` in `QuestService.rulesContext`, and a 40-day scenario plus a 60-seed spec show no `finishMog`. The regular prompt is not created, and every `npc.prompt` reader (`showPrompt`, the press audit) is nil-safe. No other client file references a challenge.
3. `closeArena`: safe. It is pcall-guarded, returns nil without a layout, destroys any old `AuraArenaClosed` before it builds a new one, uses CanQuery and CanTouch false, and runs once from `start()`. It is a plain run-time part, so the place file is unchanged. Residual route risk is the first Minor.
4. Rehearsal adapter: met. `skipBattleRows` and `battlesHidden` file `ctx.check(id, true, "skipped (R-0066)")` for regulars_press, mog_start, aura_checks (3 rows), tournament_start, tournament_wait (3 rows), mog_beats, mog_return and tournament_rebind. `regulars_prompts` now expects 0 prompts.

**Acceptance criteria**
| Criterion | Status | Where |
| --- | --- | --- |
| 1 no way into a battle | met in code; arena wall needs Studio | Main.client:187, Mog.luau:742, FirstHint:71, QuestService:59, RegularService:525, TournamentService, MogService.closeArena |
| 1 no battle hint or How to play text | met (AuraHintBadge "Adds aura" and How to play have no battle text, spec checks the text) | battles-hidden.spec |
| 2 refusal, no console error | met | MogService battlesLive gates, scenario |
| 3 aura score, chip, pet aura stay | met (AuraService, ProfileSchema, DataService untouched) | stat |
| 4 switch on, old specs pass | met: `Game.start` turns the switch on for the existing scenarios | tests/scenarios/lib/game.luau |
| 5 rehearsal skips with "skipped (R-0066)" | met in code; run needs Studio | rehearsal.luau |

**Missing or untestable criteria** — "a player must not walk into a dead arena" cannot be proved without Studio. The 750x381 capture of the lobby and HUD is in the pack's plan and is not part of this diff.

**Risk checks** — No value, receipt or schema path changed. Remote abuse: every changed remote only gained an early refusal. `TournamentJoin` stays connected on purpose so the remote has a handler.

**Missing tests** — None for the logic. A Studio walk test for the mouth wall (see Minor 1).

**Test plan**
| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| battles-hidden.spec | L1 | yes | yes (suite green) |
| battles-hidden.scenario (5 scenarios) | L2 | yes | yes (suite green) |
| C5 smoke rehearsal | L3 | PO runs it after pet-aura | not run by this review |
| 750x381 lobby and HUD capture | L4 | Studio agents | not run |

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Arena mouth wall and bridge route walk test | Needs Studio | docs/cards/hide-aura-battles.md | L3/L4 walk to the mouth, bridge and ramp with the switch off |
| C5 smoke rehearsal with the switch off | Needs Studio, PO runs it | docs/cards/hide-aura-battles.md | `studio-rehearsal` run shows the rows "skipped (R-0066)" and no console error |
