## Code review: progression-without-a-wall P3, the Mastery engine (commit 9cc6e2f) (review)
Lane: Economy + UI · Risk: high · Trends brief: current (review by 2026-12-31)

**Verdict**: fix first (2 Major, 5 Minor, no Blocker).

**Checks**: `bash scripts/check.sh --summary`: 139,070 checks, 0 failed, 149 spec files, "All checks passed." `lune run tests/run mastery`: 1,097 checks, 0 failed (mastery.spec 1,031, mastery.scenario 66). `lune run tests/run --layer L2 mastery`: 66, 0 failed. `lune run tests/run auratitles`: 146, 0 failed.

Skills: the Skill tool is not available in this session, so `roblox-security-economy` and `roblox-datastore-persistence` were not loaded. The risk checks below were done by hand against the same list (value, remotes, persistence, receipts).
Trends: the code-reviewer guidance (no PII in custom events, remote validation, paid-random gating) changed one check. I confirmed that Mastery logs no analytics event and adds no paid path. Nothing else in the brief touches this diff.
Quality lessons: none of the art or venue rows apply, since this phase has no visual change. I applied the 2026-11-14 row (a test that passes on git says nothing about the published place): every result here is from git and Lune, and Studio was not used. Design-review lens: not run, because there is no UI or world change (the P4 results line and list come later).

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | src/server/MasteryService.luau:87 (`send`), :54 (`viewOf`), called from src/server/StationService.luau:333 | Only the rules call in `onMatch` is inside the pcall. `send` builds the whole view through `MasteryRules.view` and `MasteryAura.track` (which calls `AuraTitles.forBest/Rungs/progress`) and fires the remote with no pcall around it. `endMatch` has no pcall either, and it set `station.ending = true` at :392 before calling `payout`. The header comment "A failure here never touches the match" (:63) is wrong. | Suppose the AuraTitles API shifts (the aura branch is being changed tonight), or a `view` field turns out nil or odd. Then `onMatch` throws inside the payout loop. The other player's `MatchResult` is never sent, quests and analytics are skipped, `station.ending` stays true and both players stay seated with `InGame` set. The station is dead until the server restarts. Nothing throws today, so this is a latent fault, but it sits on the payout path. | Wrap the whole body of `onMatch` in the pcall, including `stateOf` and `send` (or call `pcall(MasteryService.onMatch, ...)` at StationService:333 and use `nil` on failure). Add an L2 row that stubs `MasteryAura.track` to throw and asserts that both results arrive and the seats clear. |
| Major | src/shared/MasteryRules.luau:55 (`sanitize` keeps only `isTrack[id]`), run on every load at src/server/ProfileSchema.luau:213 | Sanitize deletes the XP of any track that is not in the running server's `Config.Mastery.Tracks`. The profile is then saved without it. | When Fizz Float joins `Tracks` (AC18, already planned), servers on the old build keep running after the publish. A player earns Fizz Float XP on a new server, joins an old one, and the old server's reconcile drops `xp.FizzFloat` and autosaves. The progress is lost for good. The same happens if a track is ever renamed or removed. | Keep any string key of 40 characters or fewer with a finite, positive value, with a bound such as 64 entries. `view`, `totalLevels` and `titles` already iterate only `Config.Mastery.Tracks`, so the extra keys are inert. Add a spec row that an unknown track's XP survives `sanitize`. |
| Minor | src/server/StationService.luau:332 | `podium = scores[i] <= 3` with `count > 1`. In a 2- or 3-player race every finisher is "on the podium", so 2nd of 2 (a loss) gets the same +5 as the win. | Two accounts racing each other both get the bonus every race, so the bonus no longer marks a podium in small races. | Use `podium = place <= math.min(3, result.count - 1)`. Or confirm with Daniel that "podium" means top 3 whatever the field size. |
| Minor | src/shared/MasteryRules.luau:159-170, Config.Mastery (DailyXpFull/Factor) | Abuse rate (task item 7). A 24-hour script earns about 10.5 XP a minute, which is about 15,000 raw a day, or 1,500 + 25% of the rest ≈ 4,700 a day after the ceiling. That reaches level 50 (27,250) in about 5.8 days. An honest dedicated player gets there in about 27 days. | AC2b is met as written ("not in 1.9 days"). Scripted accounts still out-rank honest players about 5 to 1 on titles and trails. This is prestige only: no tickets, no aura, nothing sold. Two-account farming is limited by the per-pair halving, and forfeit wins and idle timeouts earn 0. I judge this **not a Major**: no value is at risk and the "never 0" rule is Daniel's. | Daniel should decide whether to add a second tier (for example a factor of 0.1 past 3,000 a day) or keep it as is. Logged as an outstanding item for the economy analyst. |
| Minor | src/server/StationService.luau:337 | BrickBuddies (co-op) can never earn the bonus: it has no "win" outcome and is not in `Config.BestScores.Games`, so `msg.best` is always nil. | The co-op game earns less per minute than every other game, which works against the "play together first" pillar. | Give the bonus for a new best `levelsCleared` (a per-profile best) or for clearing at least N levels. Add it to AC1. |
| Minor | src/server/MasteryService.luau:126, src/server/ProfileSchema.luau:214 | The title id length limit `40` is written inline twice. | A Config change in one place and not the other would let a saved id be cleared on load while the remote still accepts it, or the reverse. | Add `Config.Mastery.MaxTitleIdLength = 40` and use it in both places. |
| Minor | src/server/MasteryService.luau:23-34, :112 | A throttled `MasteryRequest` is dropped silently. | A client that opens the list twice within 0.5 s gets no answer for the second request. If P4 waits for a reply, the list stays empty until the next match. | P4 should keep the last `MasteryState` it received, or the server should send one deferred reply instead of dropping it. Note for P4. |

### Remote security (task item 1)
- `MasteryRequest` takes no payload, is throttled to 0.5 s per player and answers with `FireClient(player)` only.
- `MasteryTitle` checks that the id is a string of 40 characters or fewer, is throttled to 0.4 s, and goes through `canShow`, which needs a title the player has earned (game level or aura rung reached). `""` clears it.
- No remote writes XP, levels or `today`. XP comes only from `StationService.payout` with server outcomes and server time.
- `lastCall` is cleared on PlayerRemoving.
- The `MasteryState` payload holds the player's own view, their own `auraBest` and the grant. No other player's data is in it, and it uses plain arrays and string-keyed maps.
- No client listener exists yet (P4).
- The scenario covers forged and odd payloads (`5`, `{}`, `true`, 100 characters, `"Snake:10 "`, unearned `"Aura:1"`).

### XP and level maths (task item 2)
- **Level curve.** `cumulative`: the cost climbs 100 to 600 over 11 levels, so `cumulative(11) = 3,850`. Level 3 = 450, 10 = 3,250, 50 = 3,850 + 39 × 600 = 27,250. Checked by hand, all correct. `progress` jumps past the climbing part with integer division; the `into`, `toNext` and `fraction` values are consistent.
- **Repeat factor.** `TicketService.recordPair` runs inside `payout` (StationService:210, :270, :292) before the message loop. When the hook reads `p.pairs`, `rec.n` already includes this match, so `n > RepeatAfter (5)` halves from the 6th match. That is correct, and the window is `DiminishingReturns.WindowSeconds = 24 h`. `pairKey(game, userId)` matches. For Racers the hook takes the maximum over the opponents. An opponent who left is not in `players`, so no `recordPair` call happens for them and they add no count. Correct.
- **Seconds.** `os.clock() - station.startedAt`, where `startedAt` is set at StationService:532 when the match starts (it includes the countdown, a few seconds). It is not floored, while the quest hook floors it. Only a sub-second boundary differs. Harmless.
- **Outcomes.** `CountOutcomes = win/loss/draw/done`:
  - Practice Racers earns for "done", not for "dnf".
  - Turn-game `forfeit` and `forfeitWin` earn 0.
  - A BrickBuddies leaver earns 0 (and has no message anyway). The partner left behind gets "done" and earns.
  - Racers 4th place earns minutes only.
- **Ceiling split.** `throughCeiling` is correct: the full-rate part goes up to 1,500, then `max(1, floor(rest × 0.25))`. A halved finish gives at least 1. `today` resets when `DayClock.today()` (UTC) changes.

### NaN, damaged save and serialisability (task item 3)
- `sanitize` drops non-finite, negative and unknown entries (see the Major), floors values and caps at `MaxXp = 1e8`, which is under 2^53.
- `day` and `today` are floored, with non-finite values set to 0.
- `baseXp` rejects non-finite seconds, and `repeatFactor(NaN)` gives 1.
- `MasteryAura.track` turns a NaN or negative `auraBest` into 0.
- `reconcile` copies only values of the same type, so `#p.titleShown` always sees a string.
- `profile.mastery` holds only string keys and numbers, with no arrays, so it can be saved. Old saves load with defaults (scenario).
- No new DataStore writes: the change rides the existing autosave.

### Hook and pcall coverage (task item 4)
See Major 1. `stateOf` (`DataService.get` and `sanitize`) cannot throw. `grant.gained` after the pcall cannot throw. `send` and `viewOf` are not covered.

### Tickets, aura and shop (task item 5)
- MasteryService requires `DataService` (uses `get` only), `DayClock`, `PayoutRules` (uses `pairKey` only), `MasteryRules` and `MasteryAura`.
- No path calls `addTickets`, TicketService, ShopService, ProcessReceipt or any aura ledger.
- Boost and bought tickets are never read, so they cannot change XP.
- The static scan in mastery.scenario:138-158 agrees, and the L2 scenario confirms that ticket deltas equal the payout alone.

### Adapter independence (task item 6)
- `git show --stat 9cc6e2f` lists no MogService, AuraService or AuraTitles file.
- MasteryAura only `require`s AuraTitles and reads `Rungs`, `forBest` and `progress`. It writes nothing.
- `titleShown` is read only by MasteryRules and MasteryService. Nothing puts a Mastery title on the aura plate.
- The adapter's dependency on AuraTitles' API is what turns an aura-branch change into Major 1.

### Acceptance criteria

| Criterion | Status | Where |
| --- | --- | --- |
| AC1 counted finishes, 10/min, 600 s cap, +5 bonus, halved after the 5th, never 0 | met (one podium caveat, Minor) | MasteryRules.baseXp :133, grant :167-176; StationService:325-339; mastery.scenario rows 31-84 |
| AC2 level cost, 450 at level 3, badges, titles, trails | met (trail levels computed; the trail item grant is not built, see Outstanding) | MasteryRules.levelCost/cumulative/progress :68-104; grant :208-225 |
| AC2b daily ceiling 1,500 then 0.25, never 0, not level 50 in 1.9 days | met (about 5.8 days for a 24 h script; see Minor) | MasteryRules.throughCeiling :159; Config.Mastery |
| AC3 no addTickets or aura ledger; boost and bought tickets leave XP unchanged | met | static scan mastery.scenario:138; L2 ticket deltas :43-44; no boost read |
| AC5 AuraTitles unchanged; prestige list from one source | partly met: aura rungs and game titles from `MasteryRules.titles`; move counters are not in the list yet (P4) | MasteryAura.luau; MasteryRules.titles :268; auratitles spec 146/0 |
| AC18 Fizz Float has a Mastery track | not applicable yet (Fizz Float not built); see Major 2, which must be fixed before the track is added | Config.Mastery comment |

### Missing or untestable criteria
- No criterion says whether a **forfeit win** earns XP. Today the player whose opponent quits at minute 9 gets 0, which may clash with "playing a lot never pays nothing". Daniel to decide.
- No criterion covers **co-op** games (BrickBuddies bonus).
- No criterion says what "podium" means in small races.
- No criterion requires that a **Mastery failure cannot break results or seats** (Major 1).
- No criterion covers **forward compatibility** of saved tracks across mixed-version servers (Major 2).
- **Trail milestone grants** (P3 file list: "DataService trail grant through inventory") are not built: `newTrails` is computed and nothing grants it. This needs the P4 Catalog items, so it is untestable until then.

### Risk checks (Risk high)
- Value safety: run. Mastery holds prestige only. No ticket, Flex, item or Robux path. The only value that can be lost is Mastery XP itself (Major 2).
- Remote abuse: run. Validated, throttled, own player only. Nothing found.
- Persistence: run. Additive fields, defaults, floors, junk values handled, no extra writes. Major 2 is the forward-compatibility gap.
- Receipts and purchases: run. No product, no receipt path, nothing sells XP (AC19 holds for this phase).

### Missing tests
- L2: a fault-injection row in which a throwing MasteryAura or view still delivers both results and clears the seats (Major 1).
- L1: `sanitize` keeps an unknown track key (Major 2).
- L2: a Mountain Racers row covering podium in 2 and 4 player races, practice "done" against "dnf", and the repeat count over several opponents.
- L2: a BrickBuddies row (partner leaves: the remaining player earns, the leaver gets nothing).
- L2: a forfeit-win row (0 today; assert whatever Daniel decides).
- L2: the daily ceiling through the service path (the L1 spec covers the maths).

### Test plan

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| AC1, AC2, AC2b: `lune run tests/run mastery` | L1 | yes (mastery.spec) | yes, 1,031/0 |
| AC3: source scan + `--layer L2 mastery` | L1 + L2 | yes (mastery.scenario) | yes, 66/0 |
| AC5: `auratitles` unchanged + prestige-list case | L1 | yes (auratitles.spec; mastery.spec :163-175) | yes, 146/0 |
| AC18: economy/gamekit rows when Fizz Float lands | L1 | not yet (Fizz Float not built) | n/a |
| Risk high re-run after fixes | L0-L2 | full check.sh passes now; re-run due after the Major fixes | yes now |
| AC4, AC12, AC16, AC20, playtest | L4 / playtest | left to the Studio agents | n/a |

### Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Wrap all of `MasteryService.onMatch` in a pcall | Major 1, code fix needed | docs/cards/progression-without-a-wall.md (P3) | new L2 fault-injection row; re-review pass 2 |
| Keep unknown track XP in `sanitize` | Major 2, code fix needed | same (P3, before AC18) | new mastery.spec row |
| Daily ceiling second tier (script about 5.8 days against honest about 27 days) | Daniel decision; "never 0" is his rule | same, AC2b | economy-analyst after-build run |
| Forfeit-win XP, co-op bonus, podium in small races | criteria missing | same, AC1 | Daniel decision, then L2 rows |
| Trail milestone grant through inventory | needs the P4 Catalog trail items | same, P3/P4 | spec: a trail is granted once at 25/60/120, not sold, not on the wheel |
| Move counters in the prestige list | P4 | same, AC5 | mastery.spec prestige-list row |

## Re-review of 10beb0d (re-review pass 1 of 2, for both P2 and P3)
Lane: Economy + UI · Risk: high · Trends brief: current (review again by 2026-12-31). No trend changed what I checked: the brief's remote-validation and no-PII rows held, because no remote, analytics event or paid path changed.

**Verdict**: ready. Every Major from the P2 re-review (3bf1df1) and the P3 review is fixed in code. I found no new Blocker or Major. There are 3 new Minors. The P2 release step is still an open documentation item.

**Checks**: `bash scripts/check.sh --summary` gave 139,540 checks over 151 spec files, 0 failed, "All checks passed". This ran on the working tree, which also holds other sessions' uncommitted P4 edits (Main.client, Results, Progress, PoolLayout and others). `lune run tests/run mastery` gave 1,291 checks, 0 failed. `lune run tests/run payout` gave 123, 0 failed.

Skills: the Skill tool is not available in this session. I ran the risk checks by hand. Quality lessons: none of the visual rows apply. The P4 layout files in this commit were skipped as asked, and nothing in them breaks the suite. Design-review lens: not run, because the commit makes no visible change in scope.

| Previous finding | Status | file:line |
| --- | --- | --- |
| P2 Major: `mergeLegacy` returned early on a pool from another day | **fixed**. A stale pool is reset to `{today, 0, {}}`, as `takePooled` would reset it, and then merged. The spec rows "a pool from another day starts today's from the old servers' payments" and "and is today's" pass. | src/server/PayoutRules.luau:168-171; tests/specs/payout.spec.luau:278-281 |
| P2 Minor: `sealLegacy` kept the old window start | **fixed** (narrowed as far as code can go). `rec.t = now` on every seal, and the spec row "a sealed record's window runs from now" passes. | src/server/PayoutRules.luau:157; tests/specs/payout.spec.luau:263 |
| P2 Minor: the ProfileSchema comment said the fields are "No longer written" | **fixed** | src/server/ProfileSchema.luau:30-32 |
| P2 Minor: the "Migrate to latest update" release step for P2 is not written | **not fixed**. docs/launch-checklist.md:256 is still the generic row, and the pack does not mention "Migrate". This is a docs and `Needs Human` item, not code. | docs/launch-checklist.md:256 |
| P3 Major: a Mastery fault could freeze a station | **fixed**. All of `onMatch` (`stateOf`, the opponent count, `grant` and `send`) now runs inside one pcall, and StationService also calls it through `pcall`, setting `msg.xp = nil` on failure. The new L2 row (a profile whose `mastery` throws on read) checks that both players get results and both seats clear, and it passes. | src/server/MasteryService.luau:68-92; src/server/StationService.luau:344-351; tests/scenarios/mastery.scenario.luau:86-103 |
| P3 Major: XP for unknown tracks was deleted on load | **fixed**. `sanitize` now keeps any key that matches `^[%w_]+$`, is 24 characters or fewer and has a finite value above 0, up to `MaxSavedTracks = 24` entries, each capped at `MaxXp`. The spec and L2 rows changed to match. | src/shared/MasteryRules.luau:54-62; tests/specs/mastery.spec.luau:155-164 |
| P3 Minor: the Racers podium went to every finisher in a 2- or 3-player race | **fixed**. `place <= min(3, count - 1)` means 2 players give the bonus to 1st only, 3 players to the top 2 and 4 players to the top 3. A nil `count` short-circuits on `(result.count or 1) > 1`. | src/server/StationService.luau:343 |
| P3 Minor: the title-id length 40 was written inline twice | **fixed**. Both places now use `Config.Mastery.MaxTitleId`. | src/server/MasteryService.luau:128; src/server/ProfileSchema.luau:215 |
| P3 Minors: abuse rate, BrickBuddies bonus, a throttled `MasteryRequest` dropped silently | not touched (outside this fix; still outstanding items) | n/a |

**Points checked as asked**
- **Can the stale-pool reset only lower or equal what the new build pays?** Yes. With a stale pool, `takePooled` would start the day at `{today, 0, {}}` anyway (PayoutRules.luau `takePooled`, the day check). The merge then only raises `games[g]` and `earned` from records whose window began today (UTC). Each record is clamped to its `Share`, and the total is clamped to `Daily`. A record that today's mirror wrote is at most the pool's own full-rate use, since the mirror is capped at the share and the taper starts only after the share is used. With no record from today the pool is left empty, so pay is unchanged. A saved day in the future (clock skew) is reset to today, which is exactly what `takePooled` does.
- **Does the seal now under-pay the new build after midnight?** No. A seal at 23:00 on day D stamps `t` = D, and `mergeLegacy` on D+1 ignores it because its window did not begin today. Only old servers stay blocked for longer. The remaining residual is the b69ccc1 mirror (`takeCapped`, a rolling window): on D+1 it records 0 into a window that was sealed on D, so if the pool is not spent on D+1, an old server still running when that window expires could pay what the mirror missed. That window is now at most from the seal time to midnight. It is the release-step residual already logged.
- **Can unknown-track keys bloat a save, break serialisation or reach the client?** No, on all three counts.
  - Size: at most 24 keys of 24 `[%w_]` characters, each with an integer of 1e8 or less. That is under 1 KB, and the keys are JSON-safe.
  - Who writes them: no remote writes `xp`, and `grant` refuses an unknown track (MasteryRules.luau:167), which the spec checks.
  - What reads them: `view`, `titles` and `totalLevels` iterate `Config.Mastery.Tracks` or `isTrack` only (MasteryRules.luau:117, :267, :314), so unknown keys never reach `MasteryState`. `canShow` goes through `titles`, so a title such as `"Bogus:10"` cannot be shown either.
- **pcall coverage in StationService:** `onMatch` is now covered twice. Only `MasteryService.resultLine(line)` (StationService.luau:351) runs outside the pcall. It reads `grant.gained`, which `MasteryRules.grant` always sets to a number (MasteryRules.luau:188), so it cannot throw today. `BoardService.record` at :333 was outside the pcall before this change and is not part of this finding.

**New findings**

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/shared/MasteryRules.luau:58 | The cut-off at `MaxSavedTracks` follows `pairs` order, and known tracks are not kept first. The key-length limit `24` is written inline, which breaks the rule that tunables go in `Config`. | A save with more than 24 valid-looking keys can lose a real track's XP, chosen by table order. That save would have to be damaged, or come from a future build with more than 24 tracks (10 today). It cannot happen through any remote. | Keep the `isTrack` keys first, then unknown keys up to the limit, and move `24` to `Config.Mastery.MaxTrackId`. |
| Minor | src/server/PayoutRules.luau:162 | The header comment still says "On load, when the saved pool is today's", but the function now handles every saved day. | A later editor puts the early return back to match the comment, and the P2 Major returns. | Say: "On load: a saved pool from another day starts today's empty; then takes from the old records...". |
| Minor | tests/scenarios/tickets.scenario.luau:394 | The repaired-pool assertion dropped `day == 0` and checks nothing in its place. There is still no L2 row for the order "old server paid today, saved pool from yesterday", only the L1 spec row. | A ProfileSchema change that skips `mergeLegacy` for a pool from another day would still pass L2. | Assert `loaded.day == utcDay(now)`. Add an L2 row: seed a pool from yesterday plus legacy records stamped today with their shares, join, and check that a run pays only the taper. |

**Risk checks run**: value safety (merge and seal only lower what the new build pays or block old servers; no ticket path changed), persistence (unknown-track keys are bounded, serialisable and inert; old saves still load, and the L2 rows pass), remotes (unchanged; `MasteryTitle` now uses the Config bound) and receipts (not touched).

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| P2 release step "Migrate to latest update" | Docs and human only | docs/cards/progression-without-a-wall.md; docs/launch-checklist.md | A pack ship note plus a checklist row naming R-0048 P2; a `Needs Human` card |
| L2 row for a stale pool plus old-server payments today | Only L1 covers it | same | The tickets.scenario row above |
| Known tracks first in `sanitize`, and the key length in Config | New Minor | same | A mastery.spec row with 30 keys, where the known tracks survive |
| P3 Minors not addressed (abuse rate, BrickBuddies bonus, silent throttle) | Outside this fix | same | Economy-analyst note; AC1 change; P4 client keeps the last state |

Pass 1 of at most 2 for 10beb0d. No Blocker or Major is open.
