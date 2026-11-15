## Code review: FF-1 Fizz Float, R-0027.1, commit 510b6e5 (first review)
Lane: Risk high (Economy + UI + Venue) · Risk: high · Trends brief: current (review by 2026-12-31)

**Verdict: fix first.** The server is sound. Every score and ticket comes from the server's own replay of `{ tick, bits }` with the server-issued seed. No client value reaches the score, a run cannot pass 110 or be held open, and tickets move only through `payCapped` and `DataService.addTickets`. The commit is still not ready, for four reasons:
- It silently changes three unrelated `Config` values.
- The drawn sprites ignore ZIndex in a gui that layers by Global ZIndex.
- The screen builds about 650 instances against a criterion of 160.
- The payout ships tickets although Daniel's recorded D3 says "scores and boards only for now".

**Checks.** `bash scripts/check.sh --summary`: "139639 checks, 0 failed, 149 spec files. All checks passed." (`scripts/check.sh` is not executable in this checkout, so it was run with `bash`.) Targeted runs: `fizzfloat` 368 checks / 0 failed (the spec alone takes 12.2 s, 13% of the 90 s suite budget); `replaycontract` 89/0; `gamekit` 126/0; `economy` 334/0.

Not available in this session: the Skill tool (`roblox-security-economy` and `roblox-datastore-persistence` could not be loaded), the `frontend-design` skill and Studio. The Risk-high checks below were done by reading the code and running Lune.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | `src/shared/Config.luau:1146`, `:1760`, `:1839` | The commit changes three unrelated tunables, all to `0.9`: `GameShell.HintLift` 0.4 to 0.9, `Aura.Tag.TitleLift` 0.3 to 0.9, `MogStage.NumeralLift` 1.6 to 0.9. It looks like a find-and-replace for Fizz Float's own `Lift = 0.9` (Config:791). The build note does not mention any of them. | Every player's Aura title plate is lerped 90% to white (`AuraTags.luau:297`), which wipes out the rung colours. The mog 3-2-1 numerals sit 0.7 studs lower over the pedestal (`MogPedestals.luau:236`). The board-game hint text changes contrast. None of these is covered by a card, and only HintLift has a spec (still green at 0.9). | Restore 0.4, 0.3 and 1.6 (values from `git show 510b6e5^:src/shared/Config.luau`). |
| Major | `src/client/DrawnSprites.luau:221-229`, `:268-272` | `draw` gives the ZIndex prop only to the transparent root Frame. Every visible pixel rect keeps ZIndex 1. The Game gui is created by `UI.make` without `ZIndexBehavior` (`Main.client.luau:387`) and layers by absolute ZIndex. That is Global, as the V1 lesson (2026-11-09) and the HUD notes in `Door.luau:131` record. | All of these draw at z 1, so: (1) the pink `NeonRule` (z2) and `CounterEdge` (z4) cut through the can, the counter plates and the jelly pads; (2) the shelf lines (z2) cross the bubble and head in flight; (3) the puff "at z9" hides behind the counter (z3); (4) the empty-plate icons in the rack are fully hidden under their slot's opaque Void frame (`FizzFloat.luau:227-228`, z10). | In `draw`, set `f.ZIndex = p.ZIndex or 1` on every run (and re-apply it if the caller changes the root's ZIndex). Add a spec that every rect of a drawn sprite carries the root's ZIndex. Confirm with one capture in Studio. |
| Major | `src/client/Games/FizzFloat.luau:126-241` with `DrawnSprites` | Instance count. The criterion says at most 160 live. Counting runs the way `draw` merges them (scratch script, rect counts per sprite: tick 21, bubble18 46, bubble12 32, mascot 25, can 18, dot 4 ...) gives about 650 GUI instances: 6 plates of about 54 each (324), the hero 105, dots 48, pads 44, rack and tube 81, backdrop 19, can and puff 31. The build note estimated 250 to 300. | The [ui] criterion "at most 160 live and 40 transient instances" is missed by about 4 times on the device class the game targets. That is a real per-screen cost on a mid phone, even though half are hidden. | Build hidden states on demand instead of up front (tick, squash, bubble12, dots). Draw the snacks and the plate tick as fewer, coarser runs, or as one ImageLabel once `rfizz` is uploaded. Measure in Studio after the change. |
| Major (Daniel's call) | `src/server/StationService.luau:184`, `TicketService.luau:133-136`, `Config.luau:531`, `HowToPlay` tickets line | The pack's Status records D3 as changed on 2026-11-13: "no own cap of 20 for now, Fizz Float ships with scores and boards only and its ticket payout joins the progression system (R-0048)". The build pays up to 20 tickets a day on its own record and shows "up to 20 tickets a day" in How to Play. The build note says the task asked for this. The wiring itself is correct: own `fizzFloat` record, `payCapped`, `addTickets` only, idle pays 0. | If shipped as is, the solo daily ceiling rises from 90 to 110 against the decision Daniel recorded last. | Ask Daniel in chat which instruction stands (recommend his recorded D3). If D3 stands, make `payFizzFloat` return `{ tickets = 0 }` and drop the tickets line. Numbers: see `docs/reviews/fizzfloat-economy.md`. |
| Minor | `tests/specs/fizzfloat.spec.luau:367`; `tests/scenarios/fizzfloat.scenario.luau:149-153` | The `MaxEvents` (600) cap is never reached. The spec sets `startAt = now - 2`, so only ticks up to 180 are accepted (about 163 kept), and the scenario floods at 1 s in (about 89 kept). | Proven: in a scratch copy with the cap line changed to `if false then`, `lune run tests/run fizzfloat` still passes 368/368. A later edit that drops the cap goes unnoticed. The cap is defence in depth: ascending ticks under `now + 60` bound the list to about 3,000 anyway. | Advance the fake clock to about 40 s before the flood, assert `#game.inputs == C.MaxEvents`, and add a mutation entry for it. |
| Minor | `tests/specs/fizzfloat.spec.luau:298`, `:194-195` (bubble block) | `t.check("every plate pays once ...", true)` is a constant pass. "And spends no air" (`s.air == airBefore - 0 or s.air <= airBefore`) cannot fail, because air never rises after a pop. "Holding again adds no lift" passes whenever the can has left flight (`or s.phase ~= "flight"`). | These lines inflate the check count without testing anything. The real "pays once" test is at lines 262-268. | Delete line 298. Assert that air is unchanged, and pick a drop height where the can is still in flight after 10 ticks. |
| Minor | `src/client/Games/FizzFloat.luau:336-338` | X-to-leave sends `{ forfeit = true }` without flushing `pending` (up to 0.25 s of button changes). | The server replays to `now + 30` with the last reported bits held. A player who let go of the bubble just before leaving can be replayed as still floating, and the reverse. The result then differs from what the screen showed, though never above 110. | Call `flush(false)` before `ctx.send({ forfeit = true })`. |
| Minor | `src/client/Games/FizzFloat.luau:257-273` | `wiggle` captures `frame.Position` when it starts. Two taps less than 0.12 s apart (normal mashing; the 7-a-second cap still allows bursts) capture an offset position, and the later restore leaves it there. | The can random-walks one art pixel per overlapping wiggle and is never reset between launches (`can` is never repositioned). After a few mashed launches it stands off its launch spot. | Keep the home position once (`canHome`) and always restore to it, or skip a wiggle while one is running. |
| Minor | `src/client/Games/FizzFloat.luau:416-425` | The field-press handler listens on `shell.panel` and skips only the two pads. | Pressing the shell's Leave keycap (or a stat strip) also counts as a shake or hold press. In flight, the first Leave tap holds the bubble open. | Also skip `shell.leaveButton` (or listen on `field` only). |
| Minor | `src/server/Games/FizzFloat.luau:47` | The loop walks the whole client list on every call. Junk entries never count towards `MaxEvents`, so a list of junk is walked to the end, and `MatchInput` has no throttle. | This is the same pattern as `SnackDrop:addSamples` and is bounded by Roblox's remote payload limits. It is not exploitable for value, only for CPU per call. | Stop after `#list > C.MaxEvents` entries are examined, or `return` once a call has passed MaxEvents entries. |
| Minor | `src/shared/Config.luau` (GameNames, Quests.Arcade, BestScores) and `tests/specs/venuelayout.spec.luau:446-450` | FF-1 registers Fizz Float everywhere (How to Play shows 11 guides, the arcade-plays quest list, the board list) while FF-2 adds the stations later. `NO_STATIONS_YET` makes the layout check pass meanwhile. | If FF-1 is published before FF-2, players see a How to Play guide and a quest-eligible game they cannot find in the venue. | Publish FF-1 only together with FF-2, or note that in the pack. Delete `NO_STATIONS_YET` in FF-2 (already planned). |
| Nit | `src/server/StationService.luau:188` | `result.landed >= 3` is a literal, and the result titles are literals, although `GameCopy.fizzFloat.fullTable/tasty/goodFizz/ended` exist for them. | It drifts if `Launches` changes, and the copy lives in two places. | Use `result.landed >= result.launches` and the `GameCopy` strings. |
| Nit | `src/client/Games/FizzFloat.luau:557-566` | `render` rewrites 10 segment colours and several `Visible` flags every frame, even when nothing changed. | This is a small per-frame cost on phones. | Cache `lit` and the phase, and write only on a change. |
| Nit | `src/shared/Sim/FizzFloat.luau:31-32` | `math.cos` and `math.sin` come from the platform maths library, which can differ by one ulp between the client's device and the server. | In rare cases a plate edge resolves differently between the prediction and the replay (the server still decides). BasketToss and Volley already do the same. | Optional: put the two constants in Config as literals. |

### Server authority and exploit hunt (Risk high, priority 1)
- **Client values.** Only `e[1]` and `e[2]` are read. Both must be whole numbers. Bits must be 0 to 7, ticks at least 1 and at most `now + 60`, strictly ascending. NaN and inf fail `% 1 == 0`; a duplicate, past or out-of-order tick fails the ascending rule. `score`, positions and charge are never read (`Games/FizzFloat.luau:42-67`; scenario "a made-up score pays 0").
- **Retro-filled inputs.** Inputs for past ticks are accepted while they ascend, so a script can hand in a perfect bot run. The seed is public by design, so this is inherent to the replay model, and it is bounded by 110 points and 13 tickets a run (20 a day). That is the same exposure as the other client-replay games. Accepted.
- **Time.** The replay length is `elapsedTicks + 30`, capped at `Sim.MaxTicks` (2970). It uses the server clock only, so the client cannot stretch or shrink time. The deadline `task.delay(4 + 49.5 + 1.5)` ends any run. `finish` is guarded by `alive`, and `destroy` clears it, so the deadline after a destroy is a no-op. `ctx.finish` is also guarded by `matchId`. A run cannot be held open.
- **Clock skew.** The client steps from its own `GetServerTimeNow`, so its ticks cannot lag the clock. A client clock up to 1 s ahead is tolerated. Inputs more than 1 s ahead are dropped for good, so the prediction diverges but no value is lost. A `done` sent with up to about 2 s of skew still replays the last landing, because 90 score ticks plus 30 grace ticks follow it.
- **Scoring.** `eaten` persists across launches, a plate pays once, and the counter pays 0. The bonus needs three positive results, which means three distinct plates, so the maximum is 50 + 30 + 20 + 10 = 110 (`Sim.MaxScore`, derived from Config). This was checked by reading and by the 200-seed random run.
- **Leave and forfeit.** `forfeit`, `done` and `leave` all call `finish`. A player who stood up is not in `players`, so nothing is paid or recorded.
- **Idle.** No accepted input pays 0 with outcome `idle`, which is not in `CountOutcomes`. No `MatchScore` or board record is written. Mutation `fizz-idle-pays` catches a regression.

### Risk checks (Risk high)
- **Value safety.** The only ticket path is `payFizzFloat` → `payCapped` → `DataService.addTickets`. `unitsOf` rejects NaN, inf and negatives. The score is a server integer, so the cap record cannot be NaN-poisoned. A damaged `fizzFloat` record is reset by `takeCapped`, and a missing profile pays 0. No duplication path was found.
- **Remote abuse.** No new remote. `MatchInput` checks seat, `matchId` and a table payload, and the module filters the rest. There is no throttle (shared with every game; see the Minor finding).
- **Persistence.** The `fizzFloat` default is in `ProfileSchema.new`. `reconcile` keeps a stored value only if its type matches, so old saves load with the default and junk falls back. It is one more small table, so the DataStore budget is unchanged.
- **Receipts and purchases.** Not touched. Nothing is offered for sale, and `boosted()` scales tickets, never the score.

### Determinism (priority 2)
- The Sim is fixed-tick. It uses no `os.clock`, `math.random` or `pairs` over a hash part; plates and pads are iterated as arrays.
- `Sim.world` uses `SeedMix.random` plus `NextInteger`. The seed is under 2^31 and SeedMix keeps products under 2^53.
- The client tags each change `s.tick + 1` before `Sim.step`, which matches `Sim.replay`'s `events[n][1] <= s.tick + 1`. `replaycontract` pins this.
- The latch makes a sub-tick tap one recorded rising edge.
- The Lune `Random` is not Roblox's, so the 200-seed agreement is shown on Lune boards. In the game both sides use Roblox's.
- The only cross-device hazard is the trig Nit above.

### Client conventions and leaks (priority 3)
- **Conventions.** `--!nonstrict`, tabs, `UI.make`, palette tokens only (B2), no TweenService or `UI.button`, and no literal text size (`GAME_TEXT_SIZES.FizzFloat = 0`).
- **Destroy.** It disconnects RenderStepped and the four input connections and unbinds `FizzFloatKeys`. The twinkle loop, the headshot task and every `task.delay` check `alive`.
- **Pointers.** Pad touches are keyed by InputObject and released on `UserInputService.InputEnded`, so inputs that began on a pad end cleanly. Mouse drags across the STEER key do not swap sides, because `InputChanged` carries a MouseMovement object, not the MouseButton1 one. That only matters on desktop, which has keys.
- **Flashes.** All under 3 Hz: the twinkle is 0.2 Hz, and the flashes are at most one per launch event.
- **Pixel rule.** `px`, `py` and `snap` keep positions on the AP grid. The headshot uses `ResampleMode.Pixelated`.
- **Errors at runtime.** Nothing on the phone path should throw: `shell.pads.L` is checked before use, and the plate and pad tables are built from the same world.

### Acceptance criteria (R-0027.1, the ones FF-1 can meet)

| Criterion | Status | Where |
|---|---|---|
| Daniel approves the pack before build | met (with the D3 conflict above) | pack Status row, 2026-11-13 |
| `gamekit` passes with `ALLOW` empty; `replaycontract` has FizzFloat in `GAMES` | met | `gamekit` 126/0; `replaycontract.spec.luau:149-176` |
| Same score client and server on 200 seeds; bot at 4 taps a second reaches every plate; taps over the cap add no power; a macro never outscores | met | `fizzfloat.spec.luau:70-167` |
| Hold adds no lift after a release until a pad refills; MaxBounces; pays once; counter 0; at most 110; idle round ends by itself | met (two of the checks are weak, see Minor) | `Sim/FizzFloat.luau:216-224, 257-287`; spec 169-320 |
| Malformed, out-of-order, future or over-limit events: no error, no balance change; client score ignored; seeds server-issued | met, except that the over-limit (MaxEvents) part is untested | scenario 126-160; `StationService.luau:475` |
| No slingshot or umbrella names; nothing flashes over 3 Hz; no purchase screen | met (words spec; reading); flash rate needs Studio | spec 420+ |
| [ui] judge v2, layout, 160 instances, devices, testers | instance count **not met** (about 650); the rest needs Studio | finding 3 |
| [economy] `payCapped` with its own record, 8 points a ticket, cap 20; `GAME_TYPES` has FizzFloat | met as written, but in conflict with D3 as last recorded | `TicketService.luau:133`; `AnalyticsEvents.luau:46` (derived from GameNames) |
| [economy] totals 110, 185, 195, 225, 1335; grinder; idle pays 0 and does not count | idle: met (scenario; mutation). Totals: left to the economy analyst | `fizzfloat.scenario.luau:100-124` |
| R-0027.2 (stations, board, prompt, 62 stations, backup) | FF-2, needs Studio | none |

**Missing or untestable criteria.**
- Nothing covers the layering of drawn sprites (finding 2), or keeping unrelated Config values as they were.
- "A round ends within IntroSeconds + 3 launches + 1 s" is ambiguous. The spec tests `idle.tick <= Sim.IdleTicks` (16.5 s), and the server deadline is 55 s.
- "Every press answers within 0.1 s" and "4 of 5 testers land a plate" need L4 or L6.

### Missing tests
- A `MaxEvents` cap test, plus a mutation for it.
- A ZIndex check that every rect of a drawn sprite carries the root's ZIndex.
- A spec pinning `HintLift`, `TitleLift` and `NumeralLift` (or a Config diff guard).
- A forfeit flush marker in `replaycontract` once that is fixed.

### Test plan

| Row | Layer | Exists | Passes |
|---|---|---|---|
| Kit rows A1-A12, B1-B6 | L0/L1 | yes (`gamekit`) | yes |
| Replay contract entry | L1 | yes | yes |
| Determinism, reach, tap cap, bubble, 110 | L1 | yes (`fizzfloat.spec`) plus mutations | yes (some checks vacuous) |
| Server authority, malformed input, idle | L2 | yes (`fizzfloat.scenario`, 44 checks) | yes (MaxEvents not reached) |
| Cap, ceiling, totals | L1 | yes (`economy`) | yes |
| `fizzFloat` default and cap record | L2 | partly: own-record and second-run cap in the scenario; the default rests on the generic `reconcile` loop, with no dedicated spec | yes |
| Mockup, built screen, devices, testers, all R-0027.2 rows | L3/L4/L6 | for the Studio agents | not run |

### Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Revert the three stray Config lifts | needs a builder commit | `docs/cards/idea-robloxian-slingshot.md` | `git show HEAD:src/shared/Config.luau` shows 0.4, 0.3 and 1.6 |
| ZIndex for drawn sprite rects | builder fix plus Studio capture | same | new spec; capture of the counter and the rack |
| Instance budget (about 650 against 160) | design and build change | same | instance count from `measure-ui.luau` at 160 or less |
| D3 payout decision | needs Daniel in chat | same | recorded decision; `payFizzFloat` matches it |
| MaxEvents test and mutation; vacuous checks | builder fix | same | the mutation is caught |
| Forfeit flush, can drift, Leave counted as a press | builder fix | same | code review re-pass |
| Ship FF-1 with FF-2 | release ordering | same | FF-2 merged; `NO_STATIONS_YET` deleted |

**Trend that changed what I checked:** the code-reviewer guidance on analytics ("no PII or age data in custom events"). I checked that the new `idle` outcome and `MatchScore` carry only the game type, the outcome and a bucket. They do.

**Quality lessons applied:** 2026-11-09 V1 (the Game gui layers by Global ZIndex) found finding 2. 2026-11-04 "every station that has a score gets a board": `BestScores` includes FizzFloat, and the board waits on FF-2. 2026-11-14 "a test that passes on git says nothing about the published place": FF-1 must be synced and published before any verification.

**Design review lens:** the layering, instance-count and can-drift findings above are the lens findings that can be seen in code. The zone look (Sports Court) belongs to FF-2. No capture was possible.

## Code review: FF-1 Fizz Float, fix commit e15e722 (re-review pass 1 of 2)
Lane: Risk high (Economy + UI + Venue) · Risk: high · Trends brief: current (review by 2026-12-31)

**Verdict: fix first. The fixes add no new Major or Blocker.** Two Majors stay open, and both are decisions for Daniel, not builder bugs: the instance budget (about 350 against a criterion of 160, which the build note admits) and D3 (the ticket payout). Either Daniel raises or waives the [ui] 160 budget, or the screen needs a coarser art pass. If both are still open after pass 2, escalate to Daniel.

**Checks.** `bash scripts/check.sh --summary`: "139646 checks, 0 failed, 149 spec files. All checks passed." `lune run tests/run fizzfloat`: 372/0 (spec 10.7 s); `economy`: 337/0.

### Previous findings

| Previous finding | Status | file:line |
|---|---|---|
| Major: three stray Config values | fixed. `git diff 510b6e5^ e15e722 -- src/shared/Config.luau` has no Lift line except Fizz Float's own `Lift = 0.9`. `git diff b491d09` removes only the three intended list lines (`Games`, `Units`, `Arcade`). | `Config.luau:1146`, `:1760`, `:1839` |
| Major: ZIndex on drawn rects | fixed. Every run carries `p.ZIndex or 1`. FizzFloat is the only caller of `DrawnSprites.draw`, and nothing changes a root's ZIndex after creation, so the re-apply case does not arise. No spec was added (see the new Minor). | `DrawnSprites.luau:201`, `:228` |
| Major: instance count (about 650 against 160) | **not fixed, consciously left.** Lazy builds (the tick, squash, puff, bubble12, bubble10, a mascot only on failure), one-pixel dots and a single chip face bring it to about 350 by the build note's count. That is still about 2.2 times the criterion. Needs a Studio count with `measure-ui.luau`. | `client/Games/FizzFloat.luau:126-241` |
| Major (Daniel's call): D3 payout | **open, left to the owner** (the build note says so) | `StationService.luau:184-197` |
| Minor: MaxEvents never reached | fixed for the inputs cap: the flood now reaches exactly 600. Proven: with the `#self.inputs >= C.MaxEvents` test removed in a scratch copy, the spec fails with "got 653, expected 600". The asked-for mutation entry was not added (`tests/mutation/mutations.luau` has only the three earlier `fizz-*` ids). | `fizzfloat.spec.luau:388-392` |
| Minor: vacuous checks | fixed. The constant pass is deleted. Air is now `t.equal` to its value at the pop, and the gravity check is guarded by an explicit "still in flight" check instead of `or`. | `fizzfloat.spec.luau:187-196` |
| Minor: X leaves without a flush | fixed for X: `flushNow()` comes before `forfeit`. The forward reference is sound because the key closure reads the upvalue, which is reassigned at :548 before any input can run (mount does not yield before then). Leave key: see the new Minor. | `client/Games/FizzFloat.luau:343`, `:282`, `:548` |
| Minor: can drift | fixed. `canHome` is taken once, and a wiggle is skipped while another one runs. `wiggle` is only ever called with `can`, and nothing else moves `can`. | `:257-276`, `:479` |
| Minor: Leave counted as a press | fixed. `overLeave` uses `shell.leaveButton` (`ArcadeShell.luau:244`, the keycap's hit), with the same coordinate test as `overPad`. | `:421-433` |
| Minor: server walks the whole list | fixed. The loop stops after `MaxEvents` entries are examined. | `server/Games/FizzFloat.luau:47-52` |
| Minor: publish FF-1 with FF-2 | open (release ordering) | none |
| Nit: literal `>= 3` and literal titles | fixed (`result.launches`, `GameCopy.fizzFloat.*`) | `StationService.luau:189-193` |
| Nit: tube rewritten every frame | fixed. Writes happen only when `lit` or `floating` changes, and the first frame writes because `shownLit = -1`. | `:592-597` |
| Nit: trig ulp | open (optional) | `Sim/FizzFloat.luau:31-32` |

### New findings in the fix diff

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | `tests/specs/fizzfloat.spec.luau:393-399` | "A list of junk changes nothing" does not test the new `examined` cap. Junk is dropped by the type check whether or not the cap exists. | Proven: in a scratch copy with the line changed to `if #self.inputs >= C.MaxEvents then`, `fizzfloat.spec` still passes all 328 checks. A later edit that drops the bound goes unnoticed. | Count the entries examined (for example a list whose `__iter` or `__index` counts reads, or a junk list followed by one valid event at index `MaxEvents + 1`, then assert that event is not taken). Add a mutation id for both caps. |
| Minor | `src/client/Main.client.luau:416` (via `GameShell.luau:28`, `ArcadeShell.luau:273`) | The flush was added to X only. The on-screen Leave keycap, which phones use, still fires `{ forfeit = true }` straight from `Main.client` and never drains Fizz Float's `pending`. | This is the same scenario as the earlier finding, now on touch: a button change in the last 0.25 s is replayed with the old bits held, so the result can differ from the screen (never above 110). | Let the game expose a `beforeLeave`/`flush` hook that `onForfeit` calls, or have Fizz Float wrap the shell's forfeit. |
| Minor | `src/client/Games/FizzFloat.luau:173-174`, `:565` | The arc-preview dots shrank from the 3×3 `dot` sprite (2×2 white with a dark shadow, `DrawnSprites.luau:177`) to a single `P.Paper` art pixel. That pixel is still placed at `px - AP, py - AP`, so it now sits half a pixel up and left of the old centre and has no outline. | The arc preview is the game's main teaching aid. At AP 3 on a phone, a 3 px light dot with no outline on the plum jar wall and the shelf lines is much harder to read than before. | Use a 2×2 paper rect (one instance) at the same offset, or keep a one-pixel shadow. Confirm with one capture in Studio. |
| Minor | `src/client/Games/FizzFloat.luau:189-216` | The mascot is now drawn only after `GetUserThumbnailAsync` fails or there is no userId, so the bubble is empty while the call is pending. The comment at :189 still says "the mascot until it loads". | If the thumbnail call stalls past the 4 s intro (a slow or throttled service), the first flight shows an empty bubble. This is rare and cosmetic. | Draw the mascot up front and `Destroy` it when the headshot arrives (it is still 25 instances only until then), or fix the comment. |
| Minor | `tests/specs` (none) | The ZIndex fix has no spec, which the first review asked for. | A refactor of `draw` that drops `f.ZIndex` brings back the layering bug unseen. `DrawnSprites` is client code, but its `draw` only needs `Instance.new`, so the Lune loader shim can cover it. | Add a spec that every child of a drawn sprite has the root's ZIndex. |
| Nit | `src/client/Games/FizzFloat.luau:157` | The chip text went from z 8/7 to z 9/8. It is now above the hero's bubble (z 8) and level with the headshot and mascot (z 9). | When the hero flies past a shelf chip, the chip number draws over the bubble, and over the head when they are level. | Lower the chip one step (root 5, face 6, text 7/8) so the hero (8/9) always draws above it. |

### Checks of the fix code (read as the engine runs it)
- **Lazy builds.** `puff`, `bubbleSmall`, `tubeBubble`, `pad.squash` and `p.tick` are each built under an `if not x` guard before first use, and every later write is guarded with `if x`. `showPuff` captures `mine`, so a delayed hide never indexes nil. `pad.squash` is always built before the 0.2 s delay that reads it. `p.tick` is built once a plate, because a plate pays once and `state` is created once in `onState`.
- **`showMascot`.** It is called on no userId, on a failed pcall or an empty image, and only while `alive`. It is never called after a successful headshot.
- **The `Sim.world` push.** With Config as it is, counter plates 1 and 2 are always at least 48 apart (more than 39) and plate 4 is far to the right, so the push never fires. It is deterministic anyway: array order and integer arithmetic. Order stays left to right because the push only moves right. Plates are checked before pads (`Sim:264-282`), so the new pad-and-plate overlap on the counter (pad 1 up to x 282+18 = 300, plate 4 from 300-18 = 282) lands on the plate. The "bot reaches every plate on 200 seeds" check and the 200-seed client/server agreement still pass at jitter 18/21. `replaycontract` hashes were updated and pass.
- **The blind-script check is not vacuous.** With jitter put back to 6/9 in a scratch copy, it fails: average 85.4 of 110, and the full score repeats on 133 of 300 seeds.
- **The economy spec additions.** The grinder ceiling, the boosted grinder and the first-steps checks pass, and they assert real values.

### Risk checks (Risk high, fix diff only)
- **Value safety.** Unchanged. The server change only stops reading earlier.
- **Remote abuse.** `addInputs` CPU is now bounded at 600 entries a call.
- **Persistence.** Not touched.
- **Receipts.** Not touched.

**Trend that changed what I checked:** none new. The analytics guidance was applied in pass 1.

**Quality lessons applied:** V1, 2026-11-09 (Global ZIndex). It confirmed the rect fix and found the chip-text Nit.

**Design review lens:** the dot readability and chip-over-bubble findings above. No Studio capture was possible.

### Outstanding items (re-review)

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Instance budget (about 350 against 160) | design decision or a coarser art pass | `docs/cards/idea-robloxian-slingshot.md` | Daniel waives or raises the budget, or `measure-ui.luau` shows 160 or less |
| D3 payout | needs Daniel | same | a recorded decision, and `payFizzFloat` matches it |
| Leave-key flush, `examined` cap test, mutation ids, ZIndex spec, dot size | builder fixes | same | re-review pass 2 |
| Ship FF-1 with FF-2 | release ordering | same | FF-2 merged |
