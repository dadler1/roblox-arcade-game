## Code review: ONB1, commit 58ba0d5 "Lead a new player to a cabinet, then a tutorial mog" (review)
Lane: Standard (assumed, no card pack) · Risk: normal · Trends brief: current (review by 2026-12-31)

Written by `code-reviewer` (trial of the upgraded agent, 2026-11-01). The agent had no Write tool in that run, so the main session saved its report here unchanged in substance; its two Minors were spot-checked against `src/server/DataService.luau:123-125`.

**Trend that shaped the review:** first-minute bounce is scored in two bands (under 60 s, 61-180 s). The review checked that the hint can't trap or pester a new player (dismiss, expiry, one-session offer) and that the funnel step is logged correctly. Block-list and age-group guidance doesn't apply: the hint only points at NPC regulars. The `OnboardingTime` event carries only a step name, so no PII.

**Verdict** — ready. No Blocker or Major. Two Minors and one note.

**Checks** — `scripts/check.sh` on HEAD (contains 58ba0d5): all passed, 5428 checks, 0 failed, 37 spec files.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | src/server/DataService.luau:124-129 | `seen.ArenaOffered` is stamped when the arena stage is sent, not when the player sees it. | A new player finishes their first match and leaves from the results panel, or the client loads late. The stage is already marked offered, so no later session shows it. That player never gets the tutorial-mog nudge. | Accept it, since the design says "one session only". Or log a count of players who got the stage but never reached a mog. |
| Minor | src/server/DataService.luau:119-131, 212 | The once-per-session wiring (`s.arenaOffered`, the write to `seen`, the clear in `resetProfile`) sits inside `push` and has no spec. Only `FirstSteps.stage` is tested. | A later refactor of `push` could re-offer the arena stage on every ticket change (or never reset it), and no spec would fail. | Move "mark offered and return the stage" into a pure function in `src/shared/FirstSteps` that takes the `seen` table and the session flag, and spec it. |
| Note | src/shared/FirstSteps.luau:36-45 | A player who finished a match before this deploy, has no prize and has no `ArenaOffered` stamp gets the arena stage once on their next join. | Existing testers see the mog hint in a returning session. | Fine pre-launch. No action. |

**Checked and found fine**
- **Server authority:** nothing new is client-sent. The stage is computed on the server and pushed. The client's `mogged` and `matchDone` flags only hide the hint.
- **Funnel step:** `FirstMogFinished` is appended at the end of `STEPS`, so saved `logged` positions stay valid. `reach` logs it only after the earlier steps, and the spec covers an early mog. `seen.FirstMogFinished` is set either way, so the hint still ends.
- **Forfeit and leaver:** MogService.luau:748 skips forfeits. `Analytics.step` returns early if the profile is gone or temporary, and runs under `task.spawn`, so a failure can't break the mog cleanup.
- **`p.onboarding.seen` in `Analytics.step`:** the new line sits outside the `pcall`, but `ProfileSchema` always supplies `onboarding` (ProfileSchema.luau:59), so it can't error.
- **Cleanup:** the hint loop ends on mogged, dismissed or expired, then calls `hide()`. The only new connection is the `MogState` hook, which lives for the session like the existing `MatchResult` one. `padPart:IsDescendantOf(workspace)` is used, not `Parent == nil`, and the pad search runs at most every 5 s.
- **Conventions:** `--!nonstrict`, tabs, tunables in `Config.FirstSteps`, pure rules in `FirstSteps` with Lune specs, hint line built with `UI.make`. A few client constants are inline, in the file's existing style.
- **Pillars:** no paid or gambling element, works without chat (line, beam, arrow), never forced.

**Acceptance criteria** — no card pack, so the design.md "First minute" paragraph (docs/design.md:56) was used.

| Criterion | Status | Where |
|---|---|---|
| Pitch for the first 6 s on screen, then the nearest free solo cabinet | met (needs Studio for how it looks) | FirstSteps.showPitch; FirstHint.cabinetTarget |
| After the first match, arena stage points at Pixel Pete, or the pad if none is free | met (needs Studio) | FirstHint.regularTarget and arenaPad; FirstSteps.pickRegular |
| Gives up after 120 s on screen | met | FirstSteps.arenaExpired; the FirstHint loop condition |
| Offered in one session only | met on the server, wiring untested | DataService.guideStage (Minor 2) |
| The x skips it | met | FirstHint close button sets `dismissed` |
| A first mog or any prize ends it | met | MogService.luau:748; FirstSteps.stage |
| Never forced, never paid, never against a real player | met | Only NPC regulars are targeted. No ticket call in the diff. |

**Missing or untestable criteria** — nothing covers a regular that becomes busy as the player arrives. The client falls back to the pad, so it should work, but only a playtest shows it. "Measure time to first sit" is covered by the existing `FirstSit` step.

**Risk checks** — not applicable (Risk normal).

**Missing tests** — the once-per-session offer and the `resetProfile` reset (Minor 2). The client targeting in `FirstHint` needs the engine, so it belongs in the playtester pass: seconds to first sit, and whether a new player reaches a first mog inside 180 s.
