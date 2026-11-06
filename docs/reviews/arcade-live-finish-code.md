## Code review: arcade-live-finish, commit fc0843f (review)
Lane: UI · Risk: normal · Trends brief: current (review by 2026-12-31); no trend changed what I checked (pet/perk/duel items do not apply).
Lessons applied: 2026-11-04 row 58 (shared art system, objectives clear), reduced motion / "nothing blinks", games share one text size.

**Verdict** - ready (no Blocker or Major; 3 Minor).
**Checks** - `scripts/check.sh --summary`: 108286 checks, 0 failed, 127 spec files. All checks passed.

### Server authority (diff checked)
- `git show --stat`: only src/client/Games/{Arcade,BrickBuddies,SpellVolley}.luau, GameCopy.luau (one string), two specs and the pack. No change to Sim/, server modules, payouts, Net or remotes.
- Payload and rate: before `ctx.sendArcade({ y = target })` / `({ x = target })` behind `sendAcc >= 1 / 30 and target ~= lastSent` (SpellVolley old l.174-177, BrickBuddies old l.173-177). Now SpellVolley.luau:217-220 and BrickBuddies.luau:362-365: identical.
- Arcade.control adds an optional `zone`; only the InputBegan source changes (Arcade.luau:55). Drag still only sets `control.value`; the send gate above is the only path to the server, so a bigger drag zone cannot send more than 30 Hz or a new shape. The shell pad/rail keycaps are not wired to sendArcade.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | SpellVolley.luau:217, BrickBuddies.luau:362 | `1 / 30` is inline; `Config.GameShell.ArcadeSendHz = 30` exists (Config.luau:1033, used by `_Template.luau:43`). | Changing the Config value does nothing for these two games. The spec (arcadescreens.spec ~l.226) pins the literal, so it fights the Config rule. | `local SEND_GAP = 1 / Config.GameShell.ArcadeSendHz`; change the spec to look for that. |
| Minor | BrickBuddies.luau:223, 241 (and shards at 218) | Delayed `Destroy()` calls do not check `IsDescendantOf(game)`; the game has no `alive` flag (destroy at 520 only disconnects). | Harmless today (Destroy twice is a no-op, court dies with `shell.panel:Destroy()`), but a late `onState` after `destroy` would parent a sprite to a destroyed court and error. Main.client only calls onState on a live controller, so I could not build a failing case. | Add `alive`, guard `onState`/`onFrame` and the delays, as SpellVolley does (l.126, 141, 198). |
| Minor | SpellVolley.luau:100, BrickBuddies.luau:292 | `AbsoluteSize` change connection is not stored or disconnected in `destroy`. | Dies with the court (child of the panel), so no leak in practice; inconsistent with the rule "all connections disconnected". | Keep it in a list and disconnect in destroy. |

### Lifecycle
- SpellVolley: RenderStepped `conn` and `control.destroy()` (ContextAction unbind, 3 UIS connections) in destroy (303-307); serve count loop checks `alive`; hit spark and ghost check `IsDescendantOf(game)`; trail is a fixed pool. Round end: shell destroys panel (ArcadeShell.luau:403-409). OK.
- BrickBuddies: conn and control destroyed; bricks rebuilt with `Destroy` of old frames (160); balls and trail dots freed when the ball leaves (504-511); shards capped at `MAX_SHARDS` per update, 3 per brick, with no shards under reduced motion. Per-frame work: one GameFx.tween per ball per 30 ms (fixed pool of TRAIL_DOTS), fine on mobile.
- Nothing carries across rounds: all state is local to `mount`.

### Conventions
`--!nonstrict` both; tabs; colours only via `ArcadePalette`; ids only through GameHud/GameAssets (no `rbxassetid` in either file); no UICorner/UIStroke/TextSize/UI.label (the new spec block bans them); GameCopy `highFive` string is ASCII. Tunables: game-local constants (SAVE_EDGE, FEEDBACK_GAP, STARS ...) sit at file top, not in Config; acceptable as visual constants, noted only.

### Feedback and reduced motion
- Bagel Tennis scoring event (onState 267-279): Sfx Point, goal fly-in, `shell:score`, `shell:flash`, serve count. Paddle hit: spark and sound; rally tier pop; smash star. Wall bounce sound. `nearMiss`/`streak` deliberately absent (pack correction 2026-11-04).
- Brick Buddies: break -> shell:score + streak + shards + BrickPop (via shell); ball lost -> Denied + streak reset; boom -> star + nudge + Explosion; new level -> Fanfare + flash; High five and Saved! (2.5 s gap). Streak resets client-side on predicted fall; counts rebuild from server brick state, so a mis-predicted fall can zero the flame early (cosmetic).
- Reduced motion: trail pool not created (SpellVolley 76), shards skipped (BrickBuddies 207), trail skipped (391); GameFx.tween/steps/nudge/word gate on `UI.reducedMotion()` (GameFx.luau 21, 37, 73, 101, 199). Static flash sprites unchanged.

### Specs
- `arcadescreens.spec` ratchet rows `BrickBuddies = 0`, `SpellVolley = 0` (l.13, 18): the count loop (l.199-207) fails any `TextSize = <digits>`; the new live block (l.217-243) also fails on the bare substring `TextSize`, `UICorner`, `UIStroke`, `GameArt`, raw colours. I did not run a scratch mutation because the spec reads `src/client/Games/*.luau` by relative path and I may not edit src or copy the tree cheaply; this is by reading the pattern, not by execution. The rows are genuinely 0: `grep TextSize` over both files returns nothing.
- `arcadelayout.spec` (SpellVolley layout l.163) and `gamelayout.spec` (rects for both games at l.141-166) cover the layouts; they do not exercise the mount code. The live block checks source text (send string, 1/30, `shell.panel` zone, juice calls), not behaviour. Weak but pins the send path. No behavioural L2 test of mount exists (needs a client harness); that is the main gap.

### Acceptance criteria (R-0033, R-0024 criteria 1 to 4, from the pack's table)
| Criterion | Status | Where |
| --- | --- | --- |
| On the shared retro shell, HUD from GameHud sprites, no round shapes/UICorner/UIStroke | met | both files, spec live block |
| One text size, words through GameHud/shell | met | no TextSize in either file; ratchet 0 |
| Every scoring event has feedback; streak/near-miss only where they suit | met | see Feedback above |
| Distinct hero visual and clear objective (intro, score tabs, serve count) | needs Studio | ui-reviewer contact sheet, 3 devices (pack status row still open) |
| Input unchanged, whole-screen drag zone | met | Arcade.luau:55, SpellVolley.luau:107-116, BrickBuddies.luau:260-269 |

**Missing or untestable** - on-screen look, sprite crispness at scale, 750x381 overlap of "x5"/"HIGH FIVE" words with the tabs: Studio only. Tapping a shell button over the panel also sets the paddle target (zone = panel); harmless but unspecified.
**Risk checks** - Risk normal; value/remote/persistence checks not needed (no remote, schema, payout changes).
**Missing tests** - a behavioural test of the streak/fall logic would need the mount split into a pure module; not blocking.
**Test plan** - pack has an L0/L1 spec row set (arcadescreens, gamelayout, arcadelayout) which exist and pass (full suite green). L3/L4 rows left to Studio agents.

| Outstanding item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| ui-reviewer contact sheet, 3 devices, compare to mockup | needs Studio | docs/cards/arcade-live-finish.md | ui-reviewer report |
| Use Config ArcadeSendHz in both games and the spec | Minor | same | arcadescreens.spec |
