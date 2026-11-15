## Code review: R-0048 P2, shared daily arcade pool and taper (commit baf9c84) (review)
Lane: Economy + UI · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict**: fix first. There is one Major and no Blocker. The pool math, server authority, the NaN and damaged-save handling and the legacy seeding are all sound. The open issue is what happens when an old server and a new server run at the same time.

**Checks**: `scripts/check.sh --summary` reports 137,936 checks, 0 failed, 147 spec files, all passed. The working tree also held another agent's uncommitted P3 `Config.Mastery` block, which is unrelated to this review. The touched specs each pass on their own:

| Spec | Checks | Failed |
| --- | --- | --- |
| `payout` | 109 | 0 |
| `--layer L2 tickets` | 690 | 0 |
| `economy` | 407 | 0 |
| `replaycontract` | 77 | 0 |

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | src/server/TicketService.luau:95-101 (and ProfileSchema.luau:31-35) | The new build no longer writes the legacy per-game cap records (`snake`, `snackDrop`, `basketToss`, `runEscape`, `racePractice`). An older server still pays from those records. The commit says an old server "still finds its fields", but it only finds stale ones. `ProfileSchema.extras` keeps `arcadePool` intact through an old server, so nothing re-seeds. | During a rolling update, or after a rollback and a later roll-forward on the same UTC day, a player spends the 90-ticket pool on a new server. They then join an old server. Its legacy windows date from before the update, so it pays another 20+20+20+20+10 = 90. They go back to a new server, and its pool is not raised by what the old server paid. Up to +90 tickets per player per mixed-version day: value is duplicated. The reverse order gives the same result. | In `payPooled`, also record the pay in the legacy record for that game: `PayoutRules.takeCapped(p[legacyField], now, take.amount, share)`, or set `{t = now, earned = share}` once that game's share is spent. Old servers then see the caps as used. Otherwise, make "Migrate To Latest Update" (shut down all old servers) a written release step for this card, and drop the claim from the comment at ProfileSchema.luau:29-30. |
| Minor | src/server/PayoutRules.luau:155 | The floor of 1 makes a 1-ticket run pay full rate after its game's share is spent: `rest = 1` gives `taperPaid = 1`. Mountain Racers practice (`practice = 1`) never tapers, and nor does any Snake, Basket Toss or Run run worth 1 ticket. | A script that plays short 1-ticket runs earns at full rate until the pool is spent. The 90 ceiling still holds, so the economy is safe, but the "half rate" text is wrong for those runs. AC7 allows this, but the economy report does not state it. | Have the economy analyst confirm this in `progression-without-a-wall-economy.md`. If it is not wanted, use the floor of 1 only when `fullPart == 0 and wanted >= 2`. |
| Minor | src/server/PayoutRules.luau:143 | `takePooled` asserts when a game has no `Share` entry. The gamekit fixture still writes the old shape (`tests/specs/gamekit.spec.luau:600`: `dailyCap = 20`), and no gamekit rule requires a share for a solo game. | A new solo cabinet such as Fizz Float, wired to `payPooled` without a `Config.Payouts.ArcadePool.Share` row, throws on every payout. The player gets nothing and the server logs an error. | Add a gamekit or economy row: every solo game in `GameNames` has a `Share` entry. Update the fixture to `{ pointsPerTicket = 10 }`. |
| Minor | src/server/ProfileSchema.luau:200-205 | The comment says "a damaged pool starts empty". That is true for a damaged table, but a non-table value (for example `arcadePool = 7` in the store) goes through `seedPool` from the legacy records instead. | No value is gained, because the legacy records are at most 24 hours old and the seeding is conservative. The comment and the behaviour disagree, and a later editor could rely on the comment. | Reword the comment, or seed only when `data.arcadePool == nil`. |
| Minor | src/client/HowToPlay.luau:98,148 (and the Basket Toss, Run and Racers rows) | The guide text says "Full rate for the first 20 tickets a day, then half." It does not mention the shared daily total of 90. | A player reads the text as unlimited half-rate pay and is surprised when the "Today's play tickets are done." note appears. | Add the total, e.g. "...then half, up to %d a day across all cabinets." using `POOL.Daily`. |
| Minor | docs/testing.md:133; .claude/skills/player-motivation/SKILL.md:16 | Both still describe `payCapped` and `dailyCap = 20`. | A later agent follows the stale description and re-adds per-game caps. | Update both to describe the arcade pool. |

**Acceptance criteria** (P2 scope)

| Criterion | Status | Where |
| --- | --- | --- |
| AC6: at most 90 a UTC day, 630 a week; versus stays 60 outside the pool | met | `PayoutRules.luau:157-158` (`room`); `tickets.scenario` "one pool is shared ... 630" and the UTC-midnight farm; versus still uses `takeCapped` (`TicketService.luau:49`) |
| AC7: full rate up to the share (20, practice 10), then 50% rounded down, at least 1, never 0 while the pool has room | met (see the Minor on 1-ticket runs) | `PayoutRules.luau:153-158`; `payout.spec`; `tickets.scenario` Racers practice row |
| AC8: casual and board-gamer profiles unchanged; first-spin targets pass | met in L1; the after-build analyst run is still open | `economy.spec` passes (407 checks) |
| AC9: colluding pair 120 a day, hub 60, scripted farm at most 630 a week | met | `tickets.scenario` (the versus cap scenarios are unchanged; the farm and 7-day rows are new) |
| AC10: `Window = "day"` ships; switching to week needs no data migration | met | `Config.luau:543`. `Window` has no reader, which is correct until P6; a spec pin that only "day" is accepted would stop a silent switch. |
| AC11: new fields default on load; a v2 save loads with no loss; VERSION unchanged; damaged records start fresh | met | `ProfileSchema.luau:200-205`; `tickets.scenario` "a damaged pool record ..." and "a profile saved before the pool ..." |

**Missing or untestable criteria**
- No criterion covers mixed-version or rollback behaviour (the Major above). Add one: "a pool spent on a new server is not paid again on an old server the same day".
- The `pool` field in the Profile push (`DataService.luau:154`) has no client reader yet, which is expected for P4. No criterion covers what it shows (`poolView` blanks a day that is not today).

**Risk checks** (Risk high; all four were run)
- **Value safety.**
  - Every credit still goes through `DataService.addTickets` (`TicketService.luau:103`), and the static scan in `tickets.scenario` still passes.
  - `takePooled` cannot pay below 0 or above the room left (`amount = min(desired, room)`, with `earned` clamped to [0, Daily]).
  - `taperLost` and `poolLost` are never negative, and they add up to `wanted - amount`.
  - Gap: the mixed-version Major above.
- **Remote abuse.**
  - There are no new remotes.
  - `payPooled` receives only server values: unit counts from the server replay, or the `practice` constant. `unitsOf` still rejects NaN, infinity and negative scores.
  - The game key is a literal in each `pay*` function.
  - A client cannot read or write the pool, the taper or the share. It only receives `poolView` in the push.
- **Persistence.**
  - `cleanPool` keeps only finite whole numbers: day ≥ 0, earned in [0, 90], known game keys capped at their share. `isFinite` now also rejects NaN explicitly.
  - Keys are strings. An empty `games` table is stored as `[]` and loads back as a table, so it serialises safely.
  - The record is small (a few dozen bytes) and adds no extra writes.
  - Reconcile cannot be abused to re-seed. Only a server writes the save. A save with no `arcadePool` seeds from the legacy windows of the last 24 hours, which only lowers today's pool. The same holds for a save that an older server rewrote, because `extras` keeps the field.
  - `seedPool` counts the uncapped legacy total toward `earned`, clamps it to Daily, and counts a legacy window that started yesterday (UTC) as today's. That is conservative and only applies on the day of the update.
  - VERSION is unchanged, so an older server does not refuse the save.
- **Receipts and purchases.** Not touched. The L2 layer, including the purchase and receipt scenarios, passes as part of `check.sh`.
- **Analytics.** The `PayoutLimited` reasons are now `taper`, `pool`, `repeatOpponent` and `versusCap`. Both new reasons are emitted and listed in `AnalyticsEvents.FIELDS`. No PII is logged: only the game key, the reason and the bucket. This is the trends brief's guidance, and it shaped this check.
- **Config readers.** No remaining reader of `dailyCap` or `practiceDailyCap` is left in `src/`, `tools/` or `scripts/`. The only leftovers are the gamekit test fixture and two docs (Minors). The replay-contract refresh changes only the five `Config.Payouts.<game>` hashes. Each of those rows lost only its `dailyCap` or `practiceDailyCap` key; the score rates, sims and server game files are unchanged.

**Mutations**: there are three new or retargeted mutations: `cap-record-check-removed` (retargeted to the pool), `pool-ceiling-removed` and `pool-renews-off-midnight`. Each names a `caughtBy` scenario that exists in `tickets.scenario`.

**Missing tests**
- The mixed-version case: an old-format write after a new-server payout on the same day.
- A gamekit or economy rule that every solo game has a `Share` entry.

**Test plan**

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| AC6, AC7, AC10: `payout` | L1 | yes | yes (109) |
| AC8, AC6: `economy` | Economy | yes; the analyst's after-build run is still open | yes (407) |
| AC9: `tests/scenarios/arcadepool.scenario.luau` | L2 | **no**. It is covered in `tests/scenarios/tickets.scenario.luau` instead (pool, farm, UTC midnight, damaged record, legacy save). | yes (690) |
| AC11: `profileschema` (old save, damaged record) | L1 + L2 | `profileschema.spec` has no pool rows. The cases are in `tickets.scenario` (L2) and `payout.spec` (`cleanPool`). | yes |
| Risk high: receipts and data, L2 | L2 | yes | yes (within check.sh) |

Two listed test ids do not match where the tests actually live. The criteria are still covered, so this is reported as a Minor: update the pack rows to name `tickets.scenario`, or add the files the pack names.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Mixed-version double pay | Needs a code fix or a release step | docs/cards/progression-without-a-wall.md | Old-server scenario row or launch-checklist line |
| Taper floor on 1-ticket runs | Needs an economy decision | same | Analyst note in progression-without-a-wall-economy.md |
| Share entry required for every solo game | Spec not written | same | gamekit or economy spec row |
| Test plan rows name missing files | Pack not updated | same | Pack rows point at tickets.scenario |
| Stale `payCapped` and `dailyCap` docs | Docs not touched | docs/testing.md, player-motivation skill | grep finds no `dailyCap` outside VersusDailyCap |

**Quality lessons applied**: from 2026-11-14, a passing git review says nothing about the published place, so the playtester must check that the Studio hashes match before verifying the half-rate line. The art, venue and crowd lessons do not apply because this card makes no world change.

**Design review lens**: the only visible change is the guide and note copy, so the lens's copy rules were applied. The "Half rate today" and "Today's play tickets are done." notes are plain and fit within 5 words. The guide text leaves out the daily total (Minor above).
