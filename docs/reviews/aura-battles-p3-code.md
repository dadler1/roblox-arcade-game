## Code review: aura-battles P3 (display), uncommitted (review)
Lane: Risk high (also UI and Economy) · Risk: high · Trends brief: current (last run 2026-11-01, review again by 2026-12-31)

**Verdict**: fix first. One Blocker (the PA-2.1 tournament line is missing while the take is switched on) and five Majors.

**Checks**: `scripts/check.sh --summary`: all checks passed (100,974 checks, 0 failed, 105 spec files). `lune run tests/run aura`: 1,585 checks, 0 failed.

Scope: only the files named in the brief. `Config.AuraRooms.WallRoofOverlap` is in the same Config diff but belongs to another session, so it was not reviewed.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Blocker | `src/shared/Config.luau:1222` (`TakeLive = true`); `src/client/Tournament.luau` (not touched) | PA-2.1 needs two texts before the take goes live. The challenge-card line is in. The tournament card line **"No aura is taken in tournaments."** is missing: no string in `src/` contains it. The policy says: "Without this text the take must not be published." Gate G1 is therefore not fully met, yet the gate is open. | The place is published with the take live. A tournament sign-up card (`Tournament.luau` card, pitch and Join) gives no assurance that a tournament moves no aura, so the policy reviewer's consent condition is unmet. | Add the line to the tournament sign-up card (a `Config.Aura` or `Config.Tournament` string), and extend `auratags.spec` so it checks that string and its mount in `Tournament.luau`. If that can't ship in this commit, keep `TakeLive = false`. |
| Major | `src/client/MogCutscene.luau:251` (rematch vote); policy PA-2.4 | A casual rematch (`MogRematchVote`) is a new battle that can take aura (the reverse ordered pair is still allowed). PA-2.4 says its card must read "Rematch (no take today)" for a pair that has already had a take. Neither that text nor the stake line is on the rematch prompt. | Bea loses 50 to Ann and votes Rematch. Nothing on screen says whether this second battle can move aura. If Bea wins, she takes from Ann without Ann ever seeing a stake line for that battle. | Show the stake line (or "no take today" when the server says the pair is spent) on the rematch prompt. The server already knows the pair state, so send a `stake` field with `canRematch`. |
| Major | `src/server/AuraService.luau:256`, `:293`; `src/client/AuraChip.luau:404-408` | `maxed` is set on **every** battle message once the battle cap is reached (`battleRoom <= 0`), not only on the battle that reached it. The client then shows "Daily aura max reached" after every later battle that day. AC21 says "one 'Daily aura max reached' toast, no streak". The passive tick uses the same text for a different cap, so the player can't tell which maximum it means. | A player who hits the battle cap and keeps playing with friends sees the same toast after every battle (about 10 a session), in effect a nag streak. | On the server, report `maxed` only on the transition (`battleRoom` was > 0 before this settle and is <= 0 after), as the tick does with `capReported`. Consider "Battle aura max today" versus the passive line. |
| Major | `src/client/AuraChip.luau:429-447` with `:627-640` | A battle message waits for the cutscene to end before `onBattle`, but `onProfile` (any `DataService.push`, for example `addTickets` when a mog completes a quest, `QuestService` to `addTickets`, DataService:349) and `onTick` (every 30 s) are applied at once. A push during the cutscene sets `view.aura`/`view.best`. `checkRung` then fires `titleToast` mid-cutscene, before the result is revealed, and `onBattle` later finds `before == view.aura`, so the 0.4 s count-up never plays. A tick that reaches the passive cap also toasts mid-cutscene. | A battle win finishes a daily quest. The quest payout push arrives while the cutscene is still playing, and "You are Aura Glow!" pops over the cutscene before the winner is shown, which spoils the result. After the cutscene the chip number does not count up. | Defer the rung check, title toast and number update in `onProfile`/`onTick` while `MogCutscene.isActive()` or while an `aura` message is pending (queue them and flush after `onBattle`). Take `before` from the value shown before the battle started, not from `view.aura` when the message arrives. |
| Major | `src/client/Mog.luau:706-737` with `src/server/MogService.luau:1613` | The switch flips locally and toasts "Your aura is hidden" / "Your aura is safe" before the server confirms. `onSetting` silently drops a second change within `SettingGapSeconds` (0.5 s) **and sends no push**, so the menu is never corrected. | Tap Hide aura off. The push arrives and the menu rebuilds. Tap Hide aura on again within 0.5 s. The server drops it, the row shows ON, and the toast says "Your aura is hidden", but the `Aura` attribute is still public. That is false privacy assurance. The same race on Battles off says "Your aura is safe" while challenges are still open. | Either push the profile on a rate-limited setting too (cheap; the menu then snaps back), or disable the row until the push arrives and toast only on the confirmed state (in the `State.changed` handler). |
| Major | `src/client/AuraTags.luau:362-383`, `src/shared/AuraLayout.luau:28-36`; stand-in at `src/server/AuraRooms.luau:411` | A stand-in is always `plainOnly` and carries no `AuraRung`, so while a player is in a private battle their plate loses its title row and its tier look changes. Quality lesson 2026-11-03 (private arena): "to everyone else the player stays where they stood, idling ... never a gap, a ghost or a hint of the battle". | Ann stands 10 studs from Bea, with Bea's plate showing "Aura Glow / 2.1K". Bea accepts a battle and the plate under the stand-in drops to the plain shape with no title, so Ann can tell Bea left. | Freeze `AuraRung` on the stand-in next to `AuraValue` (nil when hidden, the same rule as `frozenAura`). In `gather`, treat a stand-in (`not regular`) as a titled model (`plainOnly = regular`) that reads the model's rung. Add a row to `auralayout.spec`/`aurastandin.spec`. |
| Major | `src/client/AuraTags.luau:62`, `:202` | `hiddenAt` is never pruned, and its keys include stand-in **models** (`id = model`). Every stand-in a client ever saw stays referenced for the whole session. It is a leak (small per entry, but unbounded across a long server). | A busy server with many private battles: each client holds a growing table of destroyed stand-in Models and old UserIds. | Drop entries older than `T.Hysteresis` at the end of `step` (or use a weak-keyed table for model ids). |
| Minor | `src/client/AuraTags.luau:196-207` | `setFade(false)` already sets `slot.shown = false`, so `releaseSlot` always frees `slot.id` immediately, which contradicts the comment ("frees when its fade-out ends"). Another id can claim a slot mid-fade. That is harmless at 4 Hz with a 0.15 s fade, but the Completed handler's freeing branch is dead code. | After a frame hitch (step interval under 0.15 s of fade), a plate is re-dressed for someone else while it is still fading out, which shows as a one-frame flicker. | Check the release condition before calling `setFade`, or fix the comment and remove the dead branch. |
| Minor | `src/client/AuraChip.luau:239-249` | `tryPulse` resets `pulseTimer = false` on every call, so each passive tick while blocked (modal open, cutscene) schedules **another** `task.delay` chain, and each one re-arms every second. | A 20-minute shop browse leaves about 40 timer chains, each waking once a second until the slot frees. | Reset `pulseTimer` only inside the delayed callback, not at the top of `tryPulse`. |
| Minor | `src/client/AuraChip.luau:384-386` | When a win earns no base (the battle cap was reached) and nothing is taken, the toast reads "You won 0 aura". | A capped player wins and sees "You won 0 aura", and then (see the Major above) "Daily aura max reached". | Use "Good battle!" (or nothing) when `gained == 0` and `took == 0`. |
| Minor | `src/client/AuraTags.luau:397-411` | The quality gate reads `settings().Rendering.QualityLevel`, which is `Automatic` (0) for most players and nearly all phones. So "off at quality 3 or below" (AC19) only applies when a player has set the slider by hand. | A mid phone on Automatic quality draws up to 8 CanvasGroup plates even when the engine has dropped its own quality. | Accept the limit and document it in `docs/ui/aura-battles.md`, or add a frame-time based fallback. |
| Minor | `src/client/AuraTags.luau:310-323` | Obstacles (other players' name tags) are only collected within `T.MaxDistance` (80). The engine draws name tags to `NameDisplayDistance` (100 by default), so a near plate can cover a name tag 80 to 100 studs away. | Two players in line with the camera: the plate of the near one (at 20 studs) covers the far one's name (at 90 studs). | Gather obstacles up to the name display distance and candidates up to 80. |
| Minor | `src/client/AuraTags.luau:270-274` | The obstacle rect for a player's name tag is anchored at the **plate** anchor, which is raised above the highest accessory, but the engine's tag follows the head and not hats. For a player in a tall hat, the obstacle rect sits higher than the real tag. | A neighbour's plate could overlap the lower part of a hat-wearer's real name tag. M1 to M5 are unmeasured, as the pack says. | Compute the obstacle rect from the head-based anchor (no accessory term) and keep the accessory lift only for the plate. |
| Minor | `src/client/Mog.luau:491` | The legacy tournament end card's Rematch sends `MogChallenge` (a casual battle with a take) without showing the stake line before Send. The outgoing card shows it afterwards, with Cancel. | A tournament contestant taps Rematch and only sees the take text after the challenge has been sent. | Hide Rematch while `stakeLine()` is non-nil, or show the line on that card. |
| Minor | `src/server/AuraService.luau:247-253` (pre-existing, P2) | `took` tells the winner the exact amount taken. For a loser under 500 battle aura that is floor(10%), which reveals the loser's battle aura to about ±10 **even while the loser hides it**. Not new in P3; the policy's stake line discloses "up to 10%". | A hidden player loses and the winner works out their battle aura. | Policy call: accept (the amount was consented to) or round/bucket `took` for a hidden loser. Record the decision in the pack. |

### Focus answers

1. **Stake line and PA-2.1.**
   - Before Send: shown in the Aura menu at LayoutOrder 9, after the "Challenge a friend" header and above every Challenge row (`Mog.luau:786-801`).
   - Before Accept: shown on the incoming card (`Mog.luau:197-217`, the server sends `stake` at `MogService.luau:1456`). It is also on the outgoing card.
   - Client and server read the same `AuraRules.stakeLine()`, so both go nil together on the kill switch.
   - Still missing for PA-2.1: the tournament card line (Blocker). Rematch prompts are not covered (PA-2.4, Major).
   - Banned words: none in any player text I could find. The `auratags.spec` word scan covers `StakeLine` and every `toast("...")` literal in AuraChip and Mog; it does not cover menu labels, card titles or the Tournament card. "Stake" appears only as an instance Name.
2. **Authority and privacy.**
   - `Aura`, `AuraRung` and `AuraShield` are written only by `publish`, and all three are nil while `auraHidden` (`AuraService.luau:50-67`). `setHidden` and `onSetting` both call `publish`.
   - The stand-in freezes from the public attribute, so it is nil while hidden.
   - The client has no `SetAttribute`/`FireServer` for aura (spec checked).
   - `auraTick` and `aura` messages go to the owner only and carry only the owner's own numbers (`outcome`, `best`, `maxed`), plus `took` (see the last Minor).
   - `DataService.push` sends `aura`/`auraBest`/`auraRest`/`auraHidden` to the owner only.
3. **Client robustness.**
   - `step` is pcall-wrapped. A model without a Head is skipped. A respawn re-adorns each step. A leaver's plate is released the next step.
   - Leaks: `hiddenAt` (Major) and the pulse timers (Minor).
   - Tween Completed handlers attach to per-fade tweens that are collected afterwards. No connections pile up: one Heartbeat, and three signals in AuraChip.
   - `AuraChip.start` reads the default `State.profile` table safely.
4. **Pulse and toasts.**
   - No toast on first login: `rungKnown` is set on the first push, after the baseline.
   - No double title toast: battle, push and tick share `view.rung`.
   - Problems found: the push/tick during the cutscene (Major), repeated "max reached" (Major), and the timer pile-up (Minor).
   - The count-up is token-guarded, and a push equal to `countTarget` does not cut it.
5. **AuraLayout.** Pure and well covered: shapes, stack heights, name rects, the two-pass greedy placement, the own plate exempt, the pool limit, the top margin, a 7-player crowd and the pulse rule. The spec checks no plate covers a name tag and no plate overlaps another plate. Gaps: the stand-in title case (see the Major), and the obstacle anchor (Minor).
6. **Conventions.** Every new file starts `--!nonstrict` with a header comment, uses tabs and `UI.make` (wrapped as `make`), takes its tunables from `Config.Aura.Tag/Chip/Pulse/Toast`, uses colour tokens only (spec checked) and draws its icons. A few inline literals remain (`STAKE_HEIGHT = 44` in Mog, the settings row sizes 56/44/64x36, the count-up `steps = 8`); they match the surrounding Mog style. No Minor raised.

### Acceptance criteria (P3 rows)

| Criterion | Status | Where |
| --- | --- | --- |
| AC17 client cannot set aura | met | `AuraService.luau:50-67` (the server writes); `auratags.spec` (no SetAttribute or FireServer); `aura.scenario` |
| AC18 Hide aura: attribute nil, no tag for others, chip dimmed with a badge; Battles off: tag shows, takes refused | met (L2/L1); needs Studio for the device check | `AuraService.shownTo/publish`; `AuraChip.luau:125-126,153`; the shield plate at `AuraTags.luau:240-250` |
| AC19 separate billboard, gap, pool 8 within 80, 4 Hz declutter, quality off, cutscene hidden, format, tokens | met in code; needs Studio (M1-M5 unmeasured); see the quality-gate and obstacle Minors | `AuraTags.luau`, `AuraLayout.place`, `auralayout.spec` |
| AC20 fits 750x381, own plate 8 px from the top, toast 340 max | needs Studio | `T.TopMargin`, `K.MaxWidth`, `AuraLayout.shapesFor` short-screen rule |
| AC21 quiet passive, +N at most once a minute, whole aura only, resting chip, one max toast | **not met**: battle `maxed` repeats every battle | `AuraService.luau:256,293`; `AuraChip.luau:404` |
| AC22 no leaderboard shows aura | met | `auratags.spec` leaderstats scan |
| AC23 titles table | met (P1) | `auratitles.spec` |
| AC24 title on the plate, the chip (caption when large) and a toast on a rung | met in code; needs Studio | `AuraTags.dress`, `AuraChip.refresh` caption, `titleToast` |
| AC25 hall of fame | out of scope (P7); `Board.RowLive = false` keeps the row hidden | `Config.luau:1254` |
| AC26 AuraValue authoritative, no AuraOwner, stand-in frozen | met | `AuraLayout.valueFor`, `auratags.spec`, `auralayout.spec` |
| AC27 "Adds aura" badge | out of scope (P4); not in this diff | none |
| PA-2.1 (gate G1) | **not met**: the tournament line is missing | see the Blocker |

**Missing or untestable criteria**
- No criterion covers the order of toasts against the cutscene (a push or tick during a battle). Add one to AC21 or AC24: "no aura toast or chip change shows during a cutscene".
- No criterion covers a stand-in's plate matching the live plate (title row). That is the private-arena quality lesson; add it to AC26.
- PA-2.4's "Rematch (no take today)" has no AC row and no owner phase.
- AC19's "off at quality 3 or below" can't be met on Automatic quality (see the Minor).

### Risk checks (Risk high)

- **Value safety:** the take path itself is unchanged since P2. This diff only flips `TakeLive` and routes `stakeText` through `AuraRules.stakeLine()` (same text, same kill switch: `TakePercent > 0 and TakeLive`). No new ticket, Flex or item path, and AuraService still never calls `addTickets`.
- **Remote abuse:** no new remote. `MogState` gains server-to-client kinds only. `MogSetting`'s table form is type-checked per field and rate-limited; the added `publish` call does no client-driven write. Issue found: the dropped-change UI desync (Major).
- **Persistence:** no `ProfileSchema` change. The push adds read-only fields, at no extra DataStore cost.
- **Receipts and purchases:** not touched.
- **Policy:** G1 is partly met (Blocker). PA-2.2 word list: clean in the scanned strings.

### Missing tests

- `auratags.spec`: assert the tournament no-take string and its mount in `Tournament.luau`; widen the banned-word scan to every string literal in `Mog.luau`, `AuraChip.luau` and `Tournament.luau` (not only `toast(`).
- `aura.scenario`: a second battle after the battle cap sends no `maxed`; a hidden player's settle publishes no `AuraRung` or `AuraShield`; a rate-limited `MogSetting` still pushes (once fixed).
- `auralayout.spec`/`aurastandin.spec`: a stand-in gets the same shapes as the live player (title row).
- An L1 test of the AuraChip ordering (defer while the cutscene is active) needs a pure helper; consider moving the rung and toast queue into `AuraLayout`.

### Test plan

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| AC17 `aura.scenario` forged attribute | L2 | yes | yes |
| AC18 `aura.scenario` | L2 | yes | yes |
| AC19 `AuraLayout` spec | L1 | yes (`auralayout.spec`) | yes |
| AC21 pulse-rate spec | L1 | yes (`auralayout.spec` pulse; `auratags.spec` no Sfx) | yes, but does not catch the repeated battle max toast |
| AC22 leaderstats scan | L1 | yes (`auratags.spec`) | yes |
| AC23 `auratitles.spec` | L1 | yes | yes |
| AC26 `auratags.spec` | L1 | yes | yes |
| AC19/20/24 Studio M1-M6, `measure-ui` | L3/L4 | left to the Studio agents | n/a |

### Trends and lessons applied

- Trend guidance (code-reviewer) changed what I checked: "duels honour Battles off". I confirmed that Battles off is shown as a shield, refuses challenges, and that the setting desync can mislead (the Major). I also confirmed no PII is logged (`AuraTake` analytics keeps ids and amounts only).
- Quality lesson 2026-11-03 (private arena, "never a hint of the battle") produced the stand-in plate Major.
- Lesson "visuals at the top-games bar" and the design-review lens: left to ui-reviewer (this is the code pass). Zone aesthetic map: not applicable (HUD and per-head plates, tokens only).

## Fixes applied by the builder (aura-p3, same commit)
Blocker: "No aura is taken in tournaments." is on the tournament sign-up card (client/Tournament, shown while the take is on). Major: `maxed` is sent only for the battle that reaches the cap; a profile push, a tick and the title toast wait for the cutscene to end (AuraChip.afterCutscene); the switch toasts follow the server's answer and a rate-limited MogSetting now answers with the profile push; stand-ins carry a frozen `AuraRung` (AuraRooms) so the title row stays; `hiddenAt` is pruned. Minor: pulse timers no longer pile up, "You won!" at the cap, name tags up to 100 studs are obstacles and sit at the head-based anchor, releaseSlot's comment and dead branch, the legacy tournament end card shows the stake line before its Rematch. Not changed: the rematch vote inside the cutscene (MogCutscene, `Rematch (no take today)` of PA-2.4 needs the pair's take state from the server; the cutscene belongs to the aura-arena session) and the quality gate on Automatic graphics (limit documented, same as the other client loops). Open for Daniel: `took` lets a winner estimate a hidden loser's battle aura (P2 behaviour).
