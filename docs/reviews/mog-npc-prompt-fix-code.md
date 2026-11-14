## Code review: mog-npc-prompt-fix, commit c1a7da3 (review)
Lane: Fix · Risk: normal · Trends brief: current (review by 2026-12-31); no trend changed what I checked (no pets, perks or duels in the diff).
Lessons applied: 2026-11-13 "an audit proves the interaction, not the prompt"; 2026-11-04 "a venue rebuild never silently drops an interaction".

**Verdict: NEEDS FIXES.** The code is sound and safe to keep. One Major remains: the acceptance criterion "root cause found" is not met, and the live failure is still unexplained. Nothing in the diff loses value or opens an exploit.

**Checks** — `lune run tests/run regulars`: 830 checks, 0 failed (spec 496, scenario 334). Full `scripts/check.sh` not run (told to run regulars only).

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | docs/reviews/mog-npc-prompt-fix-build.md (Root cause); pack c2 | The report says the cause was "not found in the code"; its only lead (the Studio place holds an older MogService and RegularRules than git) is a hypothesis, unconfirmed. Criterion R-0021 c2 asks for the cause. | The playtester's "E does nothing" may still happen on the published game; the new answers and audit only help once the place runs this code. | Keep as an open item: sync the place to git, publish, press E live (the pack's Daniel task). Mark R-0021 `built`, not verified. Not a code change. |
| Minor | src/server/RegularService.luau:960-961, 979 | The prompt is switched off while a walker is busy or held (AfterMogSeconds = 3 s after a match). A player who runs up in that window sees no prompt and no message. Line 979 also dereferences `npc.prompt` with no nil guard (the line 960 check has one). | A player at a walker that has just finished a match sees nothing for 3 s. This is the nearest remaining "nothing happens" and the likeliest real cause for a single playtester. | Optional: a short "busy" label (prompt ActionText or ObjectText) while disabled, or keep the prompt enabled and let `challenge` refuse with the existing notices. Guard line 979. |
| Minor | tests/adapters/rehearsal.luau (regulars_press) vs pack criterion 3 | The old row `regulars_prompts` is unchanged and still checks only that prompts exist; the press is a separate new row. The weakness is closed by adding a row, not by fixing the old one. | Someone who runs only `regulars_prompts` still gets a pass on existence alone. | Note in the SKILL row that `regulars_prompts` is existence-only and `regulars_press` is the one that counts, or fold the press into it. |
| Minor | RegularService.luau:1154-1200 | `devPress` teleports the player 3 studs in front and calls `npc.press` directly. It does not test the real ProximityPrompt trigger path: reach is only read as `MaxActivationDistance >= 8`, and line of sight, `HoldDuration` and a competing prompt are not exercised. A touch or gamepad press is not covered. | A prompt with a long HoldDuration or an unreachable placement would still pass. | Accept for Studio, as the build note says; the 4-device Studio step still covers it. Add a HoldDuration check to the row if cheap. |
| Minor | tests/scenarios/regulars.scenario.luau ("already in a challenge" scenario) | The Bob case asserts only `#notes == 1 and matchOf(bob) == nil`, so it also passes if the refusal was TOO_FAR rather than "busy". Pack criterion "after an aura change" is covered only by the Clash flag on and a crowd restart, not by an aura change after the crowd is built. | A regression in the busy refusal text path would not be caught. | Assert the text equals the busy notice; add one press after an aura change. |

**Root cause and fix location.** The report is credible about the audit gap. The old row counted `MogPrompt` instances only; `devStart` and the scenarios called `challenge` directly, so none pressed the prompt. The new `npc.press` (RegularService.luau:530-533) is exactly the function `Triggered` runs, so the audit and the scenarios now exercise the real wiring. As a fix for the live bug it is unconfirmed (see Major). The silent returns are closed: `byId` miss now sends NOT_HERE (line ~1075) and a missing body sends NO_BODY (line ~1084). I traced every other path: `held`, TOO_FAR, `startRegular` returns a string on every false path (Busy, TargetBusy, RingsFull, Gap, `why or Busy`), so a press ends in a match or a notice.

**Does a press stay silent?** Mid-walk: no, `endPlan` runs first and range uses `placeOf`. In a challenge or just challenged: the prompt is hidden (Minor above), and the handler answers if called. Extras and arena NPCs: the same handler, 24 walkers covered. After an aura or venue change: restart is covered, an aura change only partly.

**Server authority.** The only remote route is `onChallenge` (MogService.lua:1703), which type-checks the id, throttles it (`ChallengeCallGapSeconds`) and sends negative ids to `challenge`, which re-checks hold, body, health, range and `startRegular`'s busy, rings and gap checks. A client cannot start a challenge it should not. The new notices on bad ids are throttled by the same gap. The dev commands sit behind DevCommands, which is Studio-only (line 741); `devRestart` also checks IsStudio, while `devPress` and `devPressAudit` have no own IsStudio guard but are only reachable through DevCommands. `lastNotice` uses weak keys and cannot leak.

**R-0043 P2 MogService.** c1a7da3 does not touch MogService. I read `startRegular` and `onChallenge` as they are in git. The clash flag off is covered by the first scenario (flag off, 24 walkers started); the flag on by the second.

**Test quality.** The scenarios can fail: `press` uses the fake's `_trigger` (a disabled prompt returns false, so the test fails), and the "silent" outcome is asserted never to happen. The audit scenario includes a negative (prompt off fails the audit). Leave-at-six-times and play-to-end check `isBusy` and the prompt coming back. The rehearsal row demands at least 6 presses, at least 1 extra, 0 failures, and reports "call again" if it times out; its 50 s wait is close to the ~48 s expected (handled by the re-call). The old `regulars_prompts` existence-only weakness is not closed in place (Minor).

**Acceptance criteria**
| Criterion | Status | Where |
|---|---|---|
| Scenario fires `Triggered` for every walker, after an aura change and a rebuild | met for walkers, restart and clash; aura change partly | scenario `pressEveryone` x2 |
| Mid-walk, in-challenge, just-challenged answered | met | scenarios "mid-trip" and "already in a challenge" |
| `regulars_prompts` fires the handler | met by new row `regulars_press`, not by the old row; needs Studio to run it | rehearsal.luau P.regulars_press |
| Report names root cause and why the old audit passed | audit gap met; root cause not met | build note |
| Casual mog on 4 devices | needs Studio | not run |

**Missing or untestable criteria.** The pack does not cover a touch or gamepad press, StreamingEnabled (streamed-out prompts), a press during the post-match hold, or two players pressing at once. The live published game is unverifiable from code.

**Risk checks** — Risk normal: none of the high checks required. Server authority and remote abuse looked at above.

**Missing tests** — none needed beyond the Minor assertions above.

**Test plan** — | Row | Layer | Exists | Passes |
|---|---|---|---|
| Handler fired for every walker, after aura change and rebuild | L2 | yes | yes (830 checks) |
| Press answered mid-walk, in-challenge, just challenged | L2 | yes | yes |
| `regulars_prompts` fires the handler | L3 | yes, as `regulars_press` | not run (Studio, needs Rojo in sync) |
| Root cause written, regression row exists | L0 | row yes; cause not found | n/a |
| Casual mog on 4 devices | L4 | no | no |

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Daniel: sync the Studio place to git, publish, press E on a walker live | Studio place holds an older MogService than git | docs/cards/mog-npc-prompt-fix.md | live press, then verifier lane |
| Full `studio-rehearsal` run with `regulars_press` | needs Rojo in sync | same | rehearsal report |
| Phone tap on 3 devices (phone landscape, portrait, tablet) | not run | same | Studio casual-mog step |
| Busy-window prompt feedback (Minor 1) | design choice | same | Studio look at a walker 3 s after a match |

## Re-review (pass 1 of 2), fix commit 55a5af9

**Verdict: READY** for the fix diff. `lune run tests/run regulars`: 894 checks, 0 failed (spec 496, scenario 398). Full `scripts/check.sh` not run (told regulars only).

| Previous finding | Status | file:line |
|---|---|---|
| Minor 1: prompt hidden while busy or held; no nil guard | fixed: prompt always on, text by state ("Aura battle", "In a challenge", "Catching their breath", "In the bracket"); nil guard in `showPrompt`; press in the rest window gets RESTING, bracket and busy keep their notices | RegularService.luau:39-45, 543-557, 982, 1098-1104 |
| Minor 2: `regulars_prompts` existence-only | fixed: it now requires `promptsUsable == regulars` (on, no hold, reach, words, handler); SKILL row says `regulars_press` is the one that counts | RegularService.luau stats (promptsUsable); rehearsal.luau ~539; SKILL.md row 5c |
| Minor 3: devPress honesty | fixed: HoldDuration is now checked (`ok` needs text "Aura battle" and hold 0); notes in rehearsal.luau and SKILL say the handler is called directly (no key, tap, pad, line of sight) | RegularService.luau devPress; rehearsal.luau ~760, ~799 |
| Minor 4: Bob busy scenario passes on TOO_FAR | fixed: asserts `notes[1] == "They're busy right now."` and exactly one note; Cat's rest case asserts the breath notice | regulars.scenario.luau ~300-340 |
| Minor 4b: no "after an aura change" case | fixed: new scenario settles real aura changes (asserts the total moved), waits 35 s, presses all 24 | regulars.scenario.luau ~335-360 |
| Major: root cause unconfirmed | open by design (needs live Rojo sync, publish and Daniel's re-test); not counted against this diff. R-0021 stays `built`, not verified | n/a |

**New findings: none.** A visible prompt on a busy, resting or bracketed walker only reaches `challenge`, which refuses on `npc.held`, the new `holdUntil` check, then `startRegular`'s busy, rings and gap checks, so no second challenge can start. The remote route is unchanged (type-checked and throttled `onChallenge`). The `Free` attribute is a display hint only. `devPress`'s 6 s wait is Studio-only behind DevCommands. Outstanding items from the first report stand (live press, full rehearsal run, 4-device tap).
