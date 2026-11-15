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


## Re-review of b69ccc1 (re-review pass 1 of 2)
Lane: Build · Risk: high · Trends brief: current (review again by 2026-12-31; no trend changed what I checked)

**Verdict**: fix first. The mirror is safe: it cannot throw, it does not change what this build pays and it writes no NaN. It closes only one of the two orders the Major described, though, so the Major is **not fixed**. One new Minor.

**Checks**: `lune run tests/run --layer L2 tickets` gives 700 checks, 0 failed. `scripts/check.sh --summary` gives 139,070 checks over 149 specs, 0 failed, "All checks passed". 

| Previous finding | Status | file:line |
| --- | --- | --- |
| Major: an old server sharing the save pays a second 90 | **not fixed** (partly closed) | src/server/TicketService.luau:103-111 |
| Minor: the taper floor of 1 on 1-ticket runs | not touched (economy decision, still an outstanding item) | src/server/PayoutRules.luau (takePooled) |
| Minor: `takePooled` asserts when a game has no Share entry, and the fixture is stale | fixture fixed (tests/specs/gamekit.spec.luau:600 now `{ pointsPerTicket = 10 }`). Still no gamekit or economy rule that every solo game has a `Share` row, so that item stays open. | tests/specs/gamekit.spec.luau:600 |
| Minor: the reconcile comment does not match what the code does | fixed | src/server/ProfileSchema.luau:199-201 |
| Minor: the HowToPlay guide leaves out the shared daily total | **not fixed**. Only a source comment was added at line 8. The player-facing strings at :98, :148, :166, :184 and :208 still say "...then half." with no mention of the 90 total. | src/client/HowToPlay.luau:98 |
| Minor: stale `payCapped` and `dailyCap` docs | fixed (docs/testing.md:133; player-motivation SKILL.md:16). A grep finds no `dailyCap` left in either file or in the fixture. | docs/testing.md:133 |

**What the mirror does, checked one point at a time**
- **Can it throw?** No. `legacyFieldFor` returns nil for a game with no legacy field, such as `FizzFloat`, and the mirror is then skipped (TicketService.luau:105). `Share[gameKey]` must exist, because `takePooled` already asserted it a few lines earlier. A legacy field that is not a table is replaced (TicketService.luau:107). A table with junk fields is reset by `takeCapped`'s `isFinite` guard (PayoutRules.luau:62).
- **Can it change a balance or what this build pays?** No. It writes only `p[field]`, which nothing in this build reads except `seedPool` (and that runs only when `arcadePool` is missing). `addTickets` still receives `take.amount` unchanged (TicketService.luau:112).
- **NaN?** No. `take.amount` is a floored, finite number, `os.time()` is finite, and a damaged record is reset before `+=`.
- **Racers practice share of 10:** the mirror's cap is `Share.MountainRacersPractice = 10`, the same as the old `practiceDailyCap`. Snake, Snack Drop, Basket Toss and Run all mirror at a cap of 20, the same as the old `dailyCap`. The mirror records the taper pay as well, so its `earned` is never below the pool's full-rate `games[game]`, which errs on the safe side.

**Why the Major stays open**

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major (carried over) | src/server/TicketService.luau:103-111; src/server/ProfileSchema.luau:207-211 (as committed in b69ccc1) | The mirror runs one way only: from the pool to the legacy record. What an old server pays goes into the legacy records and never reaches `arcadePool`, and `ProfileSchema.extras` carries the stale pool through the old server. | Old server first: on day D at 10:00 a player earns 20+20+20+20+10 = 90 on an old server. Their save already has an `arcadePool` from an earlier new-server session. At 11:00 they join a new server. `reconcile` only cleans the pool (`seedPool` runs only when the pool is missing), so the pool shows 0 used and pays another 90. That is +90 on day D. The same happens in part whenever the new server spent only some games' shares: the old server pays the unspent games, then the new server pays them again. | Fold the legacy records into the pool when the profile loads or before `takePooled`: per game, `games[g] = max(games[g], legacy.earned)` and `earned = max(earned, sum)` when the legacy window falls on today's UTC day. Or make "Migrate to latest update" a written release step for this card in `docs/launch-checklist.md` (row :256 is generic today) and drop the claim in the ProfileSchema.luau:30-31 comment. |
| Major (part of the same item) | src/server/TicketService.luau:109 | The mirror uses `takeCapped`, which has a rolling 24 h window, while the pool uses the UTC day. A window that started before midnight is still full the next morning, so new-day payouts are mirrored as 0 (`cap - earned = 0`). | Day D at 23:00: the player spends the full pool on a new server, so every legacy window gets `t = 23:00 D, earned = share`. On day D+1 at 00:05 the pool renews and pays 90; the mirror records nothing. At 23:01 on D+1 the legacy windows expire, and an old server still running pays another 90. That makes 180 on D+1, and it repeats each day an old server stays up (Roblox keeps old servers until they empty unless they are migrated). | Mirror the UTC day instead: set `p[field] = { t = utcDay(now) * 86400, earned = min(share, max(old earned if the same day, games[g] + taper paid)) }`, so an old server sees the cap as spent until the same midnight at which the pool renews. Add a scenario: spend the pool at 23:00, play at 00:05, then let the old window expire. |

**New finding**

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/server/ProfileSchema.luau:30-31 | The comment still says the legacy cap fields are "No longer written". b69ccc1 now writes them on every pooled payout. | A later editor trusts the comment, deletes the fields or the mirror as dead code, and brings the mixed-version double pay back. | Say: "written as a mirror by TicketService.payPooled so an older server sees spent caps; read only by seedPool". |

**New scenario check**: "the old per-game cap record follows the pool" (tests/scenarios/tickets.scenario.luau:226-239) exists and passes. It resets the pool for each game, pays a run of 30 x unit and checks that `earned == Share[key]` and `t > 0` for all five solo games, Racers practice (10) included. It covers only the order "new server pays, then the legacy record is read". It does not cover the reverse order or the window that crosses UTC midnight (the two rows above), and no row covers a game with no legacy field (`FizzFloat`). That last gap is low risk, because `legacyFieldFor` returning nil is plain code.

**3bf1df1**: the `mergeLegacy` and `sealLegacy` follow-up was committed later as 3bf1df1. It is reviewed in the next section.

**Risk checks run**: value safety (the mirror cannot change a balance; double pay is still possible across versions, see the Major), persistence (the mirror writes valid `{t, earned}` records, never NaN, and adds no new field) and remotes (none changed). Receipts were not touched.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Mixed-version double pay: old server first, and the window that crosses midnight | The mirror runs one way and on a rolling window | docs/cards/progression-without-a-wall.md | Scenarios for "old server pays, then new" and "spent at 23:00, old server at 23:01 the next day", or a launch-checklist migrate step |
| HowToPlay guide leaves out the daily total | Only a comment was added | same | The guide string names `POOL.Daily` |
| No rule that every solo game has a Share row | The fixture was fixed but no rule was added | same | A gamekit or economy spec row |
| Taper floor on 1-ticket runs | Economy decision | same | Analyst note |

Pass 1 of at most 2. If the Major is still open after pass 2, escalate to Daniel.

## Re-review of 3bf1df1 (sealLegacy and mergeLegacy; same pass 1 of 2)

**Verdict**: fix first. Both helpers are safe: they cannot throw, and they only seal records or lower what the new build pays. One code-closable path is still open (a Major), and the release step the commit relies on is not written anywhere a publisher will see it.

**Checks**: `lune run tests/run payout` gives 122 checks, 0 failed. `lune run tests/run --layer L2 tickets` gives 703, 0 failed. `scripts/check.sh --summary` on the current working tree gives 139,334 checks with **2 failed**: `auralayout.spec` (the +N slot gap) and `siblingparity.spec` (the readout-to-chip gap). Both are layout specs. They come from other sessions' uncommitted edits (`src/shared/Config.luau`, `DoorLayout.luau`, the new `PoolLayout.luau`), not from 3bf1df1, which touches no layout code. Re-run the checks once those claims land.

**What was asked, point by point**
- **Only raises?** `sealLegacy` (PayoutRules.luau:149-158) sets `earned = max(earned, share)`. A record that has expired or is damaged is restarted at `{t = now, earned = 0}` and then raised to the share, so an old server sees it as spent either way. `mergeLegacy` (:162-178) uses `max` for `games[g]` and for `earned`, and clamps to `Share` and `Daily`. Yes, both only raise.
- **Can they throw on a damaged record?** No. Both guard with `type(rec) == "table"` and `isFinite(t, earned)`, and `Share[game] or 0` covers a missing share. The spec rows for a string record and a NaN `t` pass (payout.spec).
- **Do they change what the new build pays?** `sealLegacy` writes only the legacy fields and runs after `addTickets` (TicketService.luau:114-116), so it cannot. `mergeLegacy` can only *lower* later pay on the day an old server paid, which is its purpose. It never raises pay, and a profile with no old-server payments today is left unchanged.
- **NaN?** No. Every write is a max or min of finite numbers.

**Findings**

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | src/server/PayoutRules.luau:164-166 (`mergeLegacy` returns early when `pool.day ~= today`) | The merge runs only when the *saved* pool is today's. The most common reverse order is a player whose first new-server visit of the day comes after an old server. Their saved pool is from an earlier day, so nothing is merged, and `takePooled` then renews the pool empty. | Day D: the player's save has a pool from day D-1. At 10:00 an old server pays 90 and stamps the legacy windows with today's `t`. At 11:00 they join a new server. `reconcile` keeps `day = D-1`, `mergeLegacy` returns, and the first `takePooled` starts a fresh day and pays 90. That is 180 on day D, with no midnight crossing and no rollback needed. It is the "old then new" path the economy review's Major names, and code can close it. | When `pool.day ~= utcDay(now)`, reset the pool to `{day = today, earned = 0, games = {}}` (exactly what `takePooled` would do) and then merge, instead of returning. Add a payout.spec row ("a pool from yesterday is renewed and takes today's old payments") and an L2 row (old-server payments today, saved pool from yesterday, new run pays 0 once the shares are taken). |
| Minor (known residual, release step) | src/server/PayoutRules.luau:152-156; TicketService.luau:109 | `sealLegacy` and the b69ccc1 mirror keep a live window's start time. The merge counts only windows that began today (UTC). Old servers still running after UTC midnight can therefore still pay: a pool spent at 23:00 on day D leaves windows that expire at 23:00 on D+1, and an old server then pays up to 90 on D+1. Old-server pay inside a window that began yesterday is never merged either. | Reached only when old servers survive past a UTC midnight. The commit message says this is for the release step. | Code can narrow it at no cost to players: in `sealLegacy`, always set `t = now` (this only ever blocks old servers for longer). The rest needs the release step below. |
| Minor | docs/cards/progression-without-a-wall.md (no match for "Migrate") | The release step the commit relies on ("publish with Migrate to latest update") is not in the pack's hand-off or as a P2 line in `docs/launch-checklist.md`. Only the generic row at :256 exists, and it is triggered by save-format changes. P2 did not bump `VERSION`, as economy review :63 notes. | The publisher does not see a save-format change, publishes normally, old servers live on for hours, and the residual above opens. | Add the step to the pack's ship notes and to a launch-checklist row that names R-0048 P2. Daniel publishes, so this is also a `Needs Human` card. |

**Major status after both commits**: **not closed.** Closed by code: new server first, then old (the b69ccc1 mirror plus `sealLegacy`), and old then new *when the saved pool is today's* (`mergeLegacy`). Still open in code: old then new when the saved pool is from an earlier day (the Major above, a one-line fix). Left to the release step, which is not yet written down: old servers that live past UTC midnight.

**Tests added**: the payout.spec rows (seal of a live record, a damaged record and records the new build never touched; merge of today's records but not yesterday's; a stale pool left alone; clamps) and one L2 block in the mirror scenario (a spent pool seals Snake and practice). The row "a stale pool is left to renew" (payout.spec) pins the behaviour behind the Major. It must change along with the fix.

**Outstanding items (3bf1df1)**

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Merge skipped when the saved pool is from an earlier day | `mergeLegacy` returns early | docs/cards/progression-without-a-wall.md | The spec and L2 rows above |
| Release step "Migrate to latest update" for P2 not written | Docs only | same; docs/launch-checklist.md | A pack ship note plus a checklist row; `Needs Human` card for Daniel |
| check.sh red on auralayout and siblingparity | Other sessions' uncommitted layout edits | n/a | Green once their claims commit |

Pass 1 of at most 2 for both commits.
