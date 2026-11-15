## Code review: R-0043 P8, retire rock-paper-scissors and the `Enabled` switch (commit bf893ff) (review)
Lane: Build (cloud, no Studio) · Risk: high · Trends brief: current (review again by 2026-12-31)

**Verdict** — fix first (0 Blocker, 2 Major, 4 Minor, 5 Note). The code deletion itself is clean: no nil index, no stale Config read, no change to the aura maths. The two Majors are about what this commit *turns on*, not what it removes.

**Checks** — `scripts/check.sh --summary`: 134391 checks, 0 failed, 145 spec files, all checks passed (selene on the hand-built std, as the builder noted; Roblox-specific lints not judged here).

**Trend applied:** the code-reviewer guidance on perks ("the server computes them ... they never change wheel odds", and nothing scores from them) drove check 2: `PerksLive` and `Perk.ScoresOutcome` are still false and only `ClashRules.perfectShownLimit` (presentation) and `AuraRules.perfectWiden` read the perk, both gated on `PerksLive`. The "Duels off and block lists" line drove a re-read of `settleAura`'s `pairOk` (unchanged).

**Quality lessons applied:** 2026-11-13 and 2026-11-14 (an interaction audit proves the interaction; a test that passes on git says nothing about the published place): the practice bot, the regular challenge and the tournament now run a path never shipped in the live config, so the L3 interaction audit is listed as an outstanding item. **Design review lens:** the diff draws nothing new (it removes the legacy panel, the pedestals and a toast); the only visual consequence is Major 2 below. The `frontend-design` skill is not available in this session.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | src/shared/Config.luau (parent commit: `Config.AuraClash.Enabled = false` at line 1487); src/server/AuraService.luau:152-154; src/server/MogService.luau:1327 | **P8 is the go-live, not a dead-branch deletion.** At bf893ff^ `Enabled` was `false` in git (the P7 build and code review both confirm it stayed false). The spec's plan was "true from P7", but nobody flipped it, so this commit is the first one where every casual battle, regular challenge and tournament match runs the Timing Clash, the tournament stage drops the legacy panel (`LegacyPanelForStage` was true), and the 25 percent set bonus starts paying into the passive ledger. The commit message and the build report describe it as removing branches ("now unconditional") and don't say that the live behaviour changes. There's no switch left to roll it back. | A publish from this tree (or a merge someone treats as "cleanup") ships a new game loop and a new payout source that have never run with the live config: the tournament-on-stage clash through `MogCutscene` (never the shipped path), the practice and regular battles at levels, and the set bonus. If any of them breaks in the engine, the only rollback is reverting a 5,000-line commit. | Record in the pack that P8 is the go-live, with Daniel's approval in chat (quality lesson 2026-11-02, "ask for approvals in the chat"). Block publish on Gate G plus the L3 rehearsal and an L4 tournament-match run with this build. No code change is needed if Daniel accepts that. |
| Major | src/server/MogService.luau:812-821 (sends `rematchTake`); src/client/MogCutscene.luau:545-594 (no `rematchTake` branch); src/client/ClashMeter.luau:341, 653 (Rematch button text is `COPY.Rematch` / `COPY.Waiting` only) | **Policy PA-2.4's rematch disclosure is no longer shown anywhere.** `docs/review-policy-aura.md:54` marks PA-2.4 *closed (rematch-notice)*: the Rematch control must read "Rematch (no take today)" or "Rematch / Winner may take aura". In the shipped config (`Enabled = false`) the RPS Rematch pedestal showed it. P8 deletes that pedestal (`MogStage`), and the clash overlay that replaces it never reads `rematchTake`. The message reaches `handleClash`, matches no branch and is dropped. The builder logged this as "dates from P6", but P6's overlay was behind the off switch, so P8 is where players lose the disclosure. | Two friends finish a battle in which aura moved. The loser presses Rematch with no line saying the winner may take aura again, or that no take is possible today. A policy item marked closed is now false, on a path that moves value. | Handle `rematchTake` in `MogCutscene.handleClash` → `meter:setRematchHint(AuraRules.rematchHint(msg.takes))` and show it on or under the Rematch button. Add a source-scan check like the `bonusDisclosure` scan in `clashlayout.spec` so it can't disappear again. Otherwise, reopen PA-2.4 in the policy file before publish. |
| Minor | src/server/RegularRules.luau:29-30 | The `levelOf` comment says the Studio practice bot has no level and falls back to Regular. Since P8 the bot carries `level` (MogService.luau:1838), so the comment is wrong. | Someone "fixing" the bot later trusts the comment and drops `level`, and the `mog win`/`mog lose` dev commands silently become Regular-vs-player. | Update the comment. |
| Minor | src/server/MogService.luau:1834-1839; src/server/DevCommands.luau:138-146 | The new practice-bot level mapping (`mog win` → playerMode `lose` → bot level Rookie; `mog lose` → Ace) has no test, though scenarios run with `isStudio = true` and could call `startPractice`. It is correct today: the double inversion in DevCommands matches the bot-result semantics of `startPractice`. | An edit to either side of the inversion swaps Rookie and Ace, and only a Studio run would notice. | Add a scenario case: `startPractice(p, "lose")` → `matchOf(p).npc.part.level == "Rookie"`, `"win"` → `"Ace"`, anything else → Regular. |
| Minor | src/shared/CrowdMotion.luau:100; src/client/ArenaCrowd.luau:144-156 | The crowd cheers on a `reveal` MogShow/MogState kind that no longer exists. Clash sends `roundResult`, which has no cue. Contestants get the P7 `ArenaCrowd.react` through their plan, but nearby spectators (MogShow only) see the crowd react at `start` and `over` and not to any round. This is live from P8 because the tournament stage switches over here. | A tournament on the stage: spectators in the hall watch three round results with a still crowd. Under RPS, every reveal cheered. | Map `roundResult` to a cue (or let `cheerFor` accept it) and drop the dead `reveal` entry. |
| Minor | src/shared/Config.luau:1441-1447 | Comments on the kept `MogCutscene` keys still talk about reads and pedestals ("before the first read: the camera settles and the pedestals rise", `BackToPickSeconds`). These keys now time the first round. | Maintainability only: the next tuner reads "pedestals" for a value that sets the first-round delay. | Reword when MogShots' RPS beats are retired (builder's item 2). |
| Note | src/server/MogService.luau:1601-1606 | `onPick` no longer touches the throttle for a sender with no match (before, the `pick` throttle ran first). Harmless: the path is one table lookup and returns. Stops from players in a match still pass `flow:allow(..., "stop", StopGapSeconds)` first, a non-integer round is dropped, `part` comes from `m.byId[player.UserId]` (a regular has no player and can't be impersonated), and `TooEarly` clears only the sender's own `stop` key (MogService.luau:1594-1596). Covered by clash.scenario 720 and the fuzz stop burst. | — | None. |
| Note | src/server/MogService.luau:791-822, 973-996 | Payout path: `settleAura` and `forfeit` lose only the `m.rules` branch. The `roundsPlayed < 1` forfeit gate, the phase-`over` "result stands" rule, the draw flags, the bot/regular routing and `pairOk` are byte-for-byte the clash branch that was already reviewed in P2. `conclude`, `endNoResult`, `timeoutMatch` and `doRematch` never read `m.rules`. `doRematch` re-checks friendship (aura.scenario:683 still covers it) and re-seeds the NPC through the new `runNpc(m, player, npc)`. | — | None. |
| Note | src/server/AuraService.luau:152-154; tests/specs/clashlayout.spec.luau:216-223; tests/scenarios/aura.scenario.luau:899-901 | The P5 outstanding item ("replace the Enabled gate without losing the disclosure guard") is closed in a form that still fails: `clashlayout.spec` scans `Mog.luau` (at least 4 `bonusDisclosure()`) and `ClashMeter.luau` (`setBonusLine()`), and `bonusDisclosure` is now unconditional (Mog.luau:188-190). `DisclosureShown` is a constant that the server never reads, so the guard is the spec, not the flag. That is acceptable but worth knowing. Regular battles show the disclosure in the menu and the result, not on a challenge card (no card exists for a regular), as accepted at P6. | — | None. |
| Note | tests/adapters/rehearsal.luau:20, 886 | The comment still says regulars "play their own picks". The rehearsal's `dev("mog", "win")` now means "the bot is a Rookie", and nobody stops for the player, so the player loses every round. The rehearsal checks only beats and the ring, so it still passes. | — | Reword the comment at the next rehearsal edit. |
| Note | src/shared/ClashScript.luau:27 | `endRise = true` sits in ClashScript's drop list with no producer left. Builder's item 3. | — | Tidy later. |

Nothing else was found. The checks behind that:
- Removed Config keys: all 52 grepped. None is still read; the hits are same-named keys in other tables (`Config.AuraClash.RevealSeconds`, `Gift.RiseSeconds`, `Door.HoverScale`, `WheelMenu.TickVolume`, `AuraRooms.Enabled`). `CeilingSeconds` moved inside `Config.MogCutscene` with the same value.
- Removed functions (`MogRules`, `MogStage`, `readLines`, `flourishWinner`, `MogMoves.Order/Moves/beats/isMove/animationFor`, `RegularRules.choose`, `MogScript` RPS plans, `MogTimeline.window/earlyClose/afterResolve`, `MogPedestals` layout/hit APIs, `Mog.beatLog`): none is referenced from `src/`, `tests/` or `tools/`.
- `MogMoves.Callouts`: only `MatchWon`, `MatchDrawn` and `Consolation` are read, and all exist.
- `def.signature` (RegularService:867) is still in `Regulars`.

### Acceptance criteria

| Criterion | Status | Where |
|---|---|---|
| AC16: no RPS path is reachable after P8 | met | MogRules and MogStage deleted. MogService.luau:1327 always builds `ClashRules`, :1601 `onPick` only forwards to `onStop`, :464 `run` → `runLoop` (clash). `auranames.spec` AC16 scan (tests/specs/auranames.spec.luau:172-205). The leftover RPS camera beats in `MogShots` have no caller. |
| AC16: no saved key renamed | met | `MogMoves.Slots` = `Aura,Disrespect,Goofy,Signature` (MogMoves.luau:24, auranames.spec:165). `fitsSlot` now loosens Aura/Disrespect/Goofy to any emote, so saved equips stay valid. `Catalog.moveFamily` is kept as data. |
| AC16: `ProfileSchema` VERSION unchanged | met | Not in the diff. `ProfileSchema.VERSION = 2` (src/server/ProfileSchema.luau:19). |
| P8 row: section 5 deletions | met, with one deviation | Every table row in section 5 is done. The deviation: the `MogStage` Rematch/Done pedestals were deleted too. I accept it as a code change, because `ClashScript.overPlan` plans no `endRise` and `MogCutscene` never builds a stage, but it is what exposes Major 2 (PA-2.4). |
| P8 row: `Enabled` removed | met | `Config.AuraClash.Enabled == nil` (auranames.spec:175). No reader is left (grep). |
| P8 row: `auranames.spec` word scan | met | auranames.spec:183-205, passing. |
| P8 row: Opus review of the whole MogService diff | met by this report | — |

**Missing or untestable criteria** — No criterion says when the Timing Clash goes live or who approves it (Major 1). No criterion covers PA-2.4's rematch line on the clash overlay (Major 2). AC16 "no RPS path is reachable" is checked by a name scan, which can't see an unreachable-but-present RPS beat (`MogShots`). That is fine for reachability, but the criterion doesn't say whether leftover data counts.

**Risk checks** (Risk high; run in this order)
- **Value safety:** ran. The aura base, take, draw base, forfeit and leaver rules and the battle-cap accounting are unchanged (diff confined to removing `m.rules`). The set bonus maths are unchanged; only its gate went (now `wornSet(p) ~= nil`, ownership still checked in `CosmeticSets.completeFor` via `wornSet`). aura.scenario keeps every amount case: 2.5 win, 1.25 repeat, 0.75 draw, 0.5 loss, 2-of-3 none, unowned none, forfeit none, regular 2.5, cap none. The only value change is that the bonus becomes live (Major 1).
- **Remote abuse:** ran. `MogPick` carries only `round`, through throttle, then the state check, then the type/integer check, then `m.byId` and `commitStop`. A stop from a non-player, a regular id or another player's match can't land. `MogSlot` validates the slot against `Slots`, the item's kind/animation and ownership, and is throttled. No new remote.
- **Persistence:** ran. No schema change and no key rename. Loosening `fitsSlot` makes old saves more valid, never less.
- **Receipts and purchases:** not touched by the diff. The policy gate isn't involved: sets are worn items already owned, no paid-random path.

**Missing tests** — The practice-bot level mapping (Minor 2). A source-scan or L2 check that `rematchTake` reaches the Rematch control (Major 2). Nothing deleted was the only coverage of a rule that still exists: rematch friendship (aura.scenario:683), reports (mog.scenario, 8 `MogReport` uses; clash.scenario:467), wrong-round/forged/early stops (clash.scenario:211, 288, 720) and the stop burst (fuzz, now 80 stops → 1 `stopped`, after advancing past `sweepAt` so it really tests the throttle and duplicate rule) all remain. The rewritten draw cases really draw (`MaxRounds = 2`, each wins one round, `over.drawn == true` asserted). The leave-before-first-result case still asserts no aura message and no base. The "same stops, same winner whatever the aura" case keeps all four directions.

**Test plan**

| Row | Layer | Exists | Passes |
|---|---|---|---|
| AC16 source scan (`auranames.spec`) | L1 | yes | yes (check.sh) |
| AC16 profile schema (`profileschema` spec, VERSION) | L1 | yes | yes |
| AC16 Opus review of the P8 diff | review | this file | n/a |
| Scenarios replaying battles as Timing Clash (`aura`, `aurarooms`, `fuzz`, `mog`, `regulars`, `tournament`, `clash`) | L2 | yes | yes |
| L3 rehearsal and L4 device and tournament checks | L3/L4 | listed in the build report | left to the Studio agents |

**Unverified without Studio**
- The clash overlay on the four devices after the HUD swap code was removed. The rematch on the same overlay (`resetMatch` then `initMatch`, MogCutscene.luau:511-515) is checked only in L2 on the server side.
- A tournament match on the stage through `MogCutscene` (never the shipped path before this commit), with the crowd, MogShow spectators and the bracket's `onDone`.
- The practice bot at Rookie and Ace (`mog win`, `mog lose`), `RegularService` challenges by prompt (the interaction audit, quality lessons 2026-11-13 and 2026-11-14), and `TournamentService` auto mode through `devPick`.
- The `FirstHint` arena line reading `clashTell` from live regulars, and the contact sheets and the scripted rehearsal (`mog_beats` with a non-stopping player).
- The published place: none of this is in it until Daniel publishes (lesson 2026-11-14).

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Record P8 as the Timing Clash and set bonus go-live and get Daniel's approval in chat; block publish on Gate G plus L3/L4 with this build | Needs Daniel | docs/cards/aura-timing-clash.md | Pack line with the date and decision; rehearsal and tournament L4 report |
| Show the PA-2.4 rematch line on the clash overlay's Rematch button (`rematchTake` → `AuraRules.rematchHint`) and guard it with a spec scan, or reopen PA-2.4 | Not built | docs/cards/aura-timing-clash.md | clashlayout/clashscript spec scan; ui-reviewer L4 look |
| Crowd cue for `roundResult` on MogShow (spectators); drop the dead `reveal` cue | Not built | docs/cards/aura-timing-clash.md | crowdmotion spec case; L3 tournament on stage |
| Practice-bot level mapping scenario case; fix the `RegularRules.levelOf` comment | Not built | docs/cards/aura-timing-clash.md | new scenario case passes |
| Retire `MogShots` RPS beats, the ClashScript drop list and the `MogSigns` lantern/pip code; reword the read/pedestal comments in `Config.MogCutscene` and rehearsal.luau | Builder's items 2-4; out of P8 scope | docs/cards/aura-timing-clash.md | auranames scan extended; check.sh |

## Re-review of the fixes (d991b03)
Pass 2 of at most 2 · Lane: Build · Risk: high (fix diff is client-side plus comments, tests and the pack) · Trends brief: current (review again by 2026-12-31); no trend changed what was checked.
**Verdict:** ready. No Blocker or Major is open. Major 1 is a decision for Daniel, recorded honestly in the pack (see below). It stays an outstanding item, not a code finding.
**Checks:** `scripts/check.sh --summary`: 134412 checks, 0 failed, 145 spec files. All checks passed. (The file isn't executable in this checkout, so it was run with `bash scripts/check.sh`.)

| Previous finding | Status | file:line |
|---|---|---|
| Major 1: P8 is the go-live | **fixed as a record** (needs Daniel) | docs/cards/aura-timing-clash.md:102, "GO-LIVE NOTE". It states that `Enabled` was false before P8, that every casual, regular and tournament battle now runs the clash, that the 25 percent set bonus pays, that there's no rollback switch, that Daniel's chat approval is needed, and that publishing is blocked on Gate G plus L3/L4. Nothing in the diff flips a flag (`PerksLive`, `TakeLive` and `TakePercent` are untouched) or publishes anything. |
| Major 2: PA-2.4 rematch disclosure missing | **fixed** | src/client/MogCutscene.luau:584-594; src/shared/ClashLayout.luau:360-369; tests/specs/clashlayout.spec.luau:219-235 |
| Minor: `levelOf` comment | fixed | src/server/RegularRules.luau:29-30 |
| Minor: practice-bot level untested | fixed | tests/scenarios/mog.scenario.luau:356-369. win→Ace, lose→Rookie, random/nil→Regular; it passes. |
| Minor: dead `reveal` crowd cue | fixed | src/shared/CrowdMotion.luau:100; src/client/ArenaCrowd.luau:154-157; tests/specs/crowd.spec.luau:230-235 |
| Minor: stale read/pedestal comments in `Config.MogCutscene` | fixed | src/shared/Config.luau:1441-1452 |

**How the Major 2 fix behaves (traced):**
- *Only when Rematch is offered.* The server sends `rematchTake` only from `settleAura` when `m.ending.rematchUntil and not m.noRematch` (MogService.luau:814). That is the same `rematchOffered` that sets `over.canRematch`. It returns early for bots and regulars (795, 801-808), and `rematchTakes` returns nil with the take off. On the client, `rematchNotice` returns nil when `AuraRules.rematchHint` is nil (a non-boolean, or the stake line off: AuraRules.luau:268-272). So no toast against a regular or bot, with the take off, or for a forged value.
- *Ordering.* `conclude` sends `over` to each part (MogService.luau:868-886) before `task.spawn(settleAura, ...)` (899). Both go out on the same MogState remote, so `over` always lands first. The client also checks `r.canRematch ~= false` inside the delayed callback, not when the message arrives, so even a reversed arrival would only matter if `rematchTake` came after `winnerAt` without an `over`. That can't happen on this path.
- *Timing.* The delay targets `r.winnerAt`, set from `roundResult.matchOver` (566) and overwritten by `over.winnerAt` (572). That is the same server-time stamp `ClashMeter:scheduleMatch` uses to show the match panel with Rematch (ClashMeter.luau:826-836), so the toast and the button appear together. If `winnerAt` has already passed, the delay is 0.
- *Once per battle, again after a rematch.* There is one `conclude` per match (`m.concluded` guard) and so one `rematchTake`. `MogCutscene.start` builds a new `r` table each run (MogCutscene.luau:78, `run = r` at 525). A callback left over from the previous battle fails `run == r` and stays silent, and the next battle's `conclude` sends a fresh answer.
- *Wording.* `false` gives "Rematch (no take today)", the exact PA-2.4 string. `true` gives "Rematch: winner may take aura", the policy's "Rematch / Winner may take aura" in one line. Neither contains a PA-2.2 word ("take" isn't on the list).

**Crowd cue:** spectators get `roundResult` through MogShow (`spectate(m, "roundResult")` MogService.luau:1242, tournament only, contestants excluded at 615). Contestants drop `roundResult` on MogState and react only through `ClashStage:reactCrowd` (MogCutscene.luau:329), so nobody reacts twice. Before this change contestants' `roundResult` had no cue at all, so nothing regresses.

**New findings**

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | docs/cards/aura-timing-clash.md:102 | The P8 line still says "Found, not fixed: the PA-2.4 rematch hint is not on the overlay's Rematch button", and the go-live note added in the same paragraph says it now shows as a toast. | A verifier reading the pack can't tell whether PA-2.4 is open. | Strike or reword the "Found, not fixed" sentence. |
| Minor | docs/review-policy-aura.md:54; src/server/MogService.luau:812-813 | The policy's closure text and the `settleAura` comment still describe the deleted Rematch *pedestal* ("the pedestals rise"). The disclosure is now a 4-second toast when Rematch appears, and the Rematch window lasts 8 s (`RematchSeconds`), so the line isn't on the control the whole time it is offered. | The policy says "the card says" and "the pedestal reads", but a player who looks up 5 s later sees a bare Rematch button. This is a UX and policy-fidelity gap, not a value path. | Update the PA-2.4 status text to "toast when Rematch appears" (or move the line onto the button later). The ui-reviewer L4 look already listed in the pack decides it. |

**Risk checks (fix diff):** value safety: no value path changed. The notice is display-only and the server sends it. Remote abuse: no new remote or handler on the server, and the client ignores a non-boolean `takes` (spec case "a forged answer shows nothing"). Persistence and receipts: not touched.

**Test plan:** clashlayout.spec (rematchNotice: four cases plus the take-off case plus a source scan), crowd.spec (roundResult cue, reveal gone), mog.scenario (practice-bot levels). All exist and pass in check.sh. The source scan only checks that the strings are present, not the timing. Timing is L4 (toast together with the Rematch button), left to the Studio agents.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Daniel's go-live approval for P8 in chat (date recorded); no publish before Gate G plus L3/L4 on this build | Needs Daniel | docs/cards/aura-timing-clash.md | Pack line with date and decision; L3 rehearsal and L4 tournament report |
| ui-reviewer look at the rematch toast against the Rematch button on the four devices | Needs Studio | docs/cards/aura-timing-clash.md | L4 contact sheet |
| Reword the PA-2.4 closure text, the `settleAura` comment and the stale "Found, not fixed" pack sentence | Doc-only Minors above | docs/review-policy-aura.md; docs/cards/aura-timing-clash.md | Read-through |
