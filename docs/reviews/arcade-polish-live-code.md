## Code review: arcade-polish-live, commit b0509b0 (review)
Lane: UI (Fix lane, short form) · Risk: high for `BasketToss.luau` (client-replay), normal for the other two files · Trends brief: current (review by 2026-12-31)
Requirements: R-0033 criteria 4 and 11, R-0024 criterion 2.

**Verdict:** fix first. There is one Major (an empty stat tab on Brick Buddies) and nothing that touches value. Payout safety is proven (see Risk checks).

**Checks:** `scripts/check.sh --summary`: 110010 checks, 0 failed, 131 spec files, all checks passed. `lune run tests/run replaycontract`: 77/0. `arcadescore`: pass (2 files). `arcadescreens`: 422/0. `gamecopy`: 1302/0.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Major | `src/client/Games/BrickBuddies.luau:338-347` (`showLifeTab(false)`), with `ArcadeShell.luau:152-153` | `showLifeTab` hides the heart stat and moves the flame into its place, but the `TopTabL` strip the two stats sit on stays drawn. At the start (one ball, streak under 2) both stats are hidden, so the corner shows an empty dark tab with nothing on it. It is visible in `docs/reviews/arcade-polish-live/750x381-brickbuddies-mid.jpg` (top-left). The comment at :334-335 says "the corner never holds a gap". | Every round of Brick Buddies opens, and spends most of its time, with a function-less tab in the corner. That breaks R-0033 criterion 11, which this card exists to fix, and A10 is likely to fail again. | Hide the top-left strip image (the shell tags it with `LayoutRegion = "TopTabL"`) whenever neither stat is shown, or keep the heart visible from one ball. Then add a check to `arcadescreens.spec` for the "nothing shown" state. |
| Minor | `src/client/Games/SpellVolley.luau:261-265`; `Config.SpellVolley.ServeDelay = 1.2`, `Config.GameShell.IntroHoldSeconds = 1.2` | The Bagel intro card holds exactly as long as the server's first serve delay. The server clock starts at `start` (server `SpellVolley.luau:43`), and the client mounts one network trip later. | On a 200 ms connection the bagel is already flying for about 0.2 s under the centred card. On a slow phone it is longer. Nothing desyncs (input is never blocked), but the first rally starts hidden. Changing either number later silently makes it worse. | Tie them: hold `math.min(IntroHoldSeconds, ServeDelay - margin)`, or the server-side `IntroSeconds` from outstanding item 3. Note the coupling beside both Config keys. |
| Minor | `src/client/Games/BrickBuddies.luau:343-346` | While the heart is hidden the flame sits in the heart's slot. When a second ball appears it jumps 57 px right mid-rally, and back when one ball is lost. | A HUD element moves during play, which is the moment the eye should be on the field. | Accept it (the re-judge can rule on it), or fix it together with the Major by keeping the slots fixed and hiding the strip. |
| Minor | `src/client/Games/BrickBuddies.luau:281-301` | `plaqueAt` (where the plaques go: columns or bands, three devices) is layout logic inline in a client screen, with no spec. Each plaque also carries a blanket `IntendedOverlap` (:317), so `overlap.luau` reports any overlap of a plaque, with a tab, the chip or the Leave key, as intended. | A later layout change (a wider tab, the chip moving into a gutter) puts a plaque over HUD, and neither Lune nor the Studio overlap audit flags it. I computed the plaque rects against `ArcadeLayout` on 750x323, 401x720 and 1375x974: no collision today (the plaques are at y 126 and 96/543 against the chip at y 55 and 15). | Move `plaqueAt` into `ArcadeLayout` (as `layout.plaques`) with a spec that checks it against stats, tabs, chip, Leave and field. Scope `IntendedOverlap` to the stage wall (`IntendedScope`) if the audit supports it. |
| Minor | `src/client/Games/BasketToss.luau:191-193` | The POWER word has no `IntendedOverlap` and no overlap-audit run (the pack says so). It sits 30 px above the meter at a fixed `x = meterX - 3`, 120 px wide. | On a field where a throw spot or the aim dots reach the top-left, the word overlaps the shooter. Not seen in the three captures. | Run `overlap-audit.luau` in the verifier stretch. No code change needed unless it flags. |

**Acceptance criteria**

| Criterion | Status | Where |
|---|---|---|
| Both games show an intro card on all 3 devices | met in code, needs Studio for sight | `BrickBuddies.luau:493`, `SpellVolley.luau:261`. `ArcadeShell:intro` with `digits = false` shows the card for `IntroHoldSeconds` and has no `onDone`. The captions are `GameCopy.pictos` (`GameCopy.luau:214-217`). The captures are of a clone of the card, so the verifier must confirm the live card. |
| Bagel table reads as an air hockey table with depth | needs Studio (re-judge A1, A3) | `ArcadeScenery.luau:151-225`. The capture shows the bands, lip, holes, ring and goal mouths. |
| Every element has a function; no unlabelled meter; no duplicate counters | **not met** (the Major above) | POWER label `BasketToss.luau:191`, post removed, plaques `BrickBuddies.luau:281-333`. The empty TopTabL tab is left over. |
| `replaycontract` and `arcadescore` unchanged and passing | met | `git diff b0509b0~1 b0509b0 -- src/shared/Sim src/server tests/specs/replaycontract.spec.luau` is empty, `Config.luau` is not in the commit, and both specs pass. |

**Missing or untestable criteria**
- The BRICKS and LEVEL plaques (new behaviour) have no criterion and no on-screen evidence after a break or a level-up (the hand-off lists them as unverified).
- The heart from two balls and the flame swap have no criterion seen on screen.
- "Snake's side columns" (the second half of F6) is out of scope here, as the pack's outstanding item 2 says.
- Removing the Basket Toss backboard post changes the hoop art (the board now floats). No criterion covers whether that still reads as a hoop. The re-judge should look at it.

**Risk checks (Risk high, Basket Toss)**
- **Value safety and payout:** not touched. `src/server`, `src/shared/Sim` and `replaycontract.spec` are unchanged, and `Config.luau` is not in the commit, so `Config.Payouts` and `Config.BasketToss` (hashed by the contract) are unchanged. The Basket Toss diff only removes `local post` and its two `put(post, ...)` lines and adds `meterWord` (:191-193). No line touching input, charge (`pressed`, `chargeFrom`, `Sim.meter`), `release`, `Sim.shoot`, `ctx.send`, `round`, the seed or the score changed (`BasketToss.luau:274-294`, 395 and 599 are identical to the parent).
- **Mutation proof on a scratch copy** (src, tests, tools, scripts, art and docs copied to the scratchpad; the working tree was not touched):

| Mutation | Spec | Result |
|---|---|---|
| `ctx.send` moved above `Sim.shoot` | replaycontract | caught |
| shot send removed | replaycontract | caught |
| an extra `Sim.shoot` before the real one | replaycontract | caught |
| `Sim.newGame(data.seed)` removed | replaycontract | caught |
| `ctx.send({ done = true })` removed | replaycontract | caught |
| an extra `ctx.send` shot | replaycontract | caught |
| client power doubled (`Sim.meter(...) * 2`) | replaycontract | **survived** |
| client `ready(t)` guard dropped | replaycontract | **survived** |
| POWER label removed | arcadescreens | caught |
| Brick intro removed | arcadescreens | caught |
| Bagel intro removed | arcadescreens | caught |
| heart always shown | arcadescreens | caught |
| Bagel `sendArcade` payload changed | arcadescreens | caught |

  The two survivors are lines that are not markers. They are not a payout hole: the client is untrusted anyway, and the hashed shared `Sim.shoot` type-checks and clamps angle and power (`Sim/BasketToss.luau:185-195`), as the server replays them. They are listed below as a test gap.
- **Remote abuse:** no remote was added or changed. The Bagel `ctx.sendArcade({ y = target })` and Brick `ctx.sendArcade({ x = target })` lines are unchanged and still pinned by `arcadescreens`. No `ArcadeSendHz` code was touched (`sendAcc`/`lastSent` unchanged).
- **Round clock:** `shell:intro` is called with no `onDone`. Its layer is `Active = false`, and `Arcade.control` on `shell.body`/`shell.panel` and the `onState`/`onFrame` handlers are untouched, so input, sends and prediction run from mount. The intro gates nothing, and the server's `serveAt`/`launchAt` are unchanged.
- **Persistence and receipts:** not applicable. No `DataService`, `ShopService`, `ProfileSchema` or receipt code was touched.
- I could not load `roblox-security-economy` or `roblox-datastore-persistence`: no Skill tool in this session. I judged them not needed, since the diff touches no economy or persistence code.

**Lifecycle and performance**
- The plaques, the POWER label and the table ops are children of `shell.panel`/`field`/the stage. `ArcadeShell:destroy` (:455-462) cancels the intro run, destroys the panel and calls `stageParts.destroy()`.
- The diff adds no connection, tween or `task.delay`. The intro's delayed finish goes through `IntroRun` (it is cancelled on destroy, and the layer is checked with `IsDescendantOf(game)`).
- The Bagel table makes 385 (750x323), 358 (401x720) and 468 (1375x974) static Frames, against `StageBudget` 600. Before, it was one tile plus marks. They are built once per mount, with no per-frame work. That is acceptable on a mid phone.

**Conventions**
- The diff is ASCII.
- No UICorner, UIStroke, raw `Color3` or TweenService.
- The colours are `ArcadePalette` names or mixes.
- The words are in `GameCopy`.
- The tunables (`TABLE_STEP`, `TABLE_BANDS`, `TABLE_HOLES`, `PLAQUE_W/H`) are file-local constants, like the rest of `ArcadeScenery`. That fits the surrounding style.
- No sprite sheet was added, no `GameAssetData` or `art/` change, and **no upload** (`tableTile` is no longer used, but it stays in the sheet).

**Missing tests**
- `plaqueAt` placement (see the Minor).
- The "nothing shown in the top-left tab" state (see the Major).
- The replay contract does not pin `Sim.meter(` or the `ready(t)` guard in `BasketToss.luau`. Adding `"Sim%.meter%("` to `MARKER_PATTERNS` would pin the power line. That is an X-card change to the contract, not this card's.

**Test plan**

| Row | Layer | Exists | Passes |
|---|---|---|---|
| intro cards wired (`arcadescreens` live `wired` contains `:intro(`) | L1 | yes | yes, and fails on removal |
| intro captions and word budget (`gamecopy`) | L1 | yes | yes |
| Bagel table: bands, holes, no tile, budget (`arcadescreens`) | L1 | yes | yes |
| POWER label, no post, heart from two balls (`arcadescreens`, a source grep) | L1 | yes | yes, and fails on removal |
| replaycontract, arcadescore | L1 | yes | yes |
| captures on 3 devices, overlap-audit, measure-ui | L3/L4 | partly (captures only) | left to the Studio agents |

The pack's test plan is a single row, "each criterion above", marked todo. It does not give one row per criterion. That is a Major under the review rules, folded into the fix list: split it into one row per criterion in the fix pass.

**Design review lens** (from the captures)
- (4) and (13): the plaques have one hierarchy (word above, number below), which passes. The empty TopTabL tab is the lens-4 finding (decoration with no meaning).
- (9): no overlap in the captures. The overlap audit has not been run.
- (1) and (2): the Bagel table now reads as an air hockey surface.
- The frontend-design skill was not available in this session.

**Trends and lessons applied**
- No trend changed what I checked: the brief's points on duels, PII, paid-random, pets and perks don't apply to this diff. The economy guard drove the replay checks.
- Quality lessons applied: 2026-11-01 "top Roblox games bar", the UI half: the captures compared with the mockup bar. 2026-11-04 "every prop has a function", applied to UI elements: the source of the Major.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Empty TopTabL tab in Brick Buddies | the Major above | `docs/cards/arcade-polish-live.md` | capture at one ball and streak 0 shows no empty tab; a new `arcadescreens` check |
| Test plan needs a row per criterion | the pack has one generic row | `docs/cards/arcade-polish-live.md` | the pack's Test plan has 4 rows |
| Bagel intro vs first serve timing | depends on network latency; needs a server intro delay | `docs/cards/arcade-polish-live.md` (outstanding 3) | server `IntroSeconds` or a client hold under `ServeDelay` |
| `plaqueAt` into `ArcadeLayout` with a spec | inline client logic, blanket `IntendedOverlap` | `docs/cards/arcade-polish-live.md` | spec over 3 devices |
| Replay contract does not pin `Sim.meter(` | contract changes are an X-card | `tests/specs/replaycontract.spec.luau` | a mutation of the power line fails replaycontract |
| Studio: live intro card, heart/flame, plaques after a break and a level-up, overlap-audit | needs the engine | `docs/cards/arcade-polish-live.md` | verifier stretch on 3 devices |

## Re-review (pass 1 of 2) of 7276b39
**Verdict** pass for the Major and the test-plan Major. Two new Minors (spec strength). `scripts/check.sh --summary`: 110113 checks, 0 failed, 132 spec files. `replaycontract` 77/0, `arcadescore` 368/0, `arcadescreens` 495/0, `gamecopy` 1302/0.

| Previous finding | Status | file:line |
| --- | --- | --- |
| Major: empty TopTabL tab in Brick Buddies | fixed | `BrickBuddies.luau` `refreshTab` hides the heart frame and the `TopTabL` strip image (`tabImage.Visible = show.tab`) by `BrickHud.tabs`; called at start, on streak change, break, and life change. `BrickHud.tabs` (new, pure): one ball and streak under ShowFrom gives no tab. The heart now shows with the flame, so the tab never has an empty half. |
| Major: test plan one row | fixed | `docs/cards/arcade-polish-live.md` Test plan has 4 rows, one per criterion. |
| Minor: flame tab jump | fixed | the flame stays in its slot; `flameTab`/`Position` writes are gone (spec asserts no `flameTab`). |
| Minor: `plaqueAt` spec and mark | fixed | moved to `BrickHud.plaqueAt`; spec checks both plaques on 750x323, 401x720, 1375x974 against screen, grid, field, strips, stats, Leave, chip, and columns vs bands. Mark is now `IntendedScope = "inside"`. |
| Minor: POWER label overlap audit | not fixed, unchanged (needs Studio, verifier stretch) | `BasketToss.luau` `meterWord` |
| Minor: Bagel intro vs ServeDelay | partly fixed | `SpellVolley.luau` `introUp()` hides the bagel and trail while the card is up (the layer is destroyed at the end of the hold, so it comes back). The coupling is not tied: the hold is still 1.2 s from client mount, so the first rally can start up to one network trip hidden, and nothing in a spec ties `IntroHoldSeconds` to `ServeDelay`. |

Proof 1: `git diff b0509b0 7276b39 -- src/shared/Sim src/server tests/specs/replaycontract.spec.luau` is empty; `BasketToss.luau` has no diff in this range; the `SpellVolley.luau` diff changes only `bagel.Visible` and the trail condition; the `BrickBuddies.luau` diff touches no `ctx.sendArcade`, step, seed or score line (`shell:score`/`shell:streak` calls are unchanged, `refreshTab()` added after them). Specs listed above pass.
Proof 3: the server is untouched (`serveAt = os.clock() + C.ServeDelay`, server `SpellVolley.luau:43`); the client change only gates `Visible` and trail dots, with no input block, send or state change, so the serve happens at `serveAt` as before. Seen in code only; a live serve under the card needs Studio.
Proof 2 (scratch-copy mutations):
| Mutation | Result |
| --- | --- |
| `tab = heart or flame` -> `tab = true` (empty tab drawn) | caught (`arcadescreens`, 3 failed) |
| `tabImage.Visible = true` | caught (1 failed) |
| plaque width 200 | caught (6 failed) |
| `IntroHoldSeconds` 1.2 -> 0.6 (intro below ServeDelay) | **survived** (arcadescreens, gamecopy, introrun, arcadelayout all pass) |
| `introUp()` removed from the `bagel.Visible` line | **survived** |

New findings:
| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | `tests/specs/arcadescreens.spec.luau` ("keeps the bagel hidden under the intro card") | The check looks for the string `not out and not introUp()`, which also occurs on the trail line, so removing it from the `bagel.Visible` line passes. | The bagel shows and flies under the card again with the spec green. | Anchor the check on `bagel.Visible = not out and not introUp()`. |
| Minor | `Config.GameShell.IntroHoldSeconds` / `Config.SpellVolley.ServeDelay` | No spec ties the two. With the hide, a shorter hold is harmless; a hold longer than ServeDelay plus latency hides the rally. | Someone raises the hold to 2 s and the first rally is played blind. | Add a spec `IntroHoldSeconds <= ServeDelay`, or a comment beside both keys. |

Unverified (needs Studio): live intro card on 3 devices, heart and flame with a feed that breaks bricks and adds a second ball, plaques after a break and a level-up, POWER overlap audit, a live Bagel serve under the card.
