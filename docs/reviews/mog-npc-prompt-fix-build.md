# Build note: pressing E on a mogging NPC (R-0021, ticket `mog-npc-prompt-fix`)

Date 2026-11-13 · owner `mog-npc-prompt-fix` · Fix lane, Risk normal.

## Root cause: not found in the code; the audit gap is
**Cause.** I could not make the prompt-to-challenge path fail in any layer I can run. In L2 (`tests/scenarios/regulars.scenario.luau`) a press on every one of the 24 walkers starts a challenge: before and after a restart of the crowd, with the Timing Clash flag off and on, mid-trip, after a challenger left at 0.2 / 3 / 8 / 20 / 45 / 90 s, after a match played to its end, and for a second press by the same player. In Studio (desktop, real `E` key through `user_keyboard_input`, then the new press audit) E started the challenge on every walker I tried, including far and mid ones that were mid-trip, and an extra and a named regular. A walker is never left busy (`MogService.isBusy`) or with its prompt off after a match ends or a challenger leaves. The prompt is never shadowed by a nearer E prompt (179 other prompts, 96 samples, 0 shadowed). So the live failure is not in `RegularService` / `MogService` logic as it is in git. What I did find, and could not rule out as the live cause: **the Studio place does not hold the repo's code** (hashes, 2026-11-13: `MogService` 1175470142:73014 in Studio against 1612210299:87527 in git, `RegularRules` differs too; `RegularService`, `DevCommands`, `MogFlow` and the client `Mog` match). The published game is built from the place, not from git, so the live game runs the older `MogService` (before R-0043 P2/P3) and Rojo was not running. I also could not test a real phone tap, more than one player, or the published server (StreamingEnabled is on, min radius 64). A press that fails only there stays unverified.

**Why the old audit passed.** Three things, each proving something weaker than "E starts a challenge":
1. `regulars_prompts` only counted `MogPrompt` instances (`st.prompts == 24`) next to name tags and streaming modes; it never pressed one, and `st.prompts` counts the instance, not that it is enabled, in reach or wired to a handler.
2. The rehearsal's casual-mog row (`mog_start`) starts a mog against the practice bot (`("mog","win")`), not against a walker through its prompt.
3. Every scenario and `("regular", name)` (`RegularService.devStart`) call `RegularService.challenge` directly, which is what the prompt's handler calls but not the handler itself, and `devStart` also puts the regular next to the player first. The 2026-11-04 fix (`244ef7d`) was checked by existence only; the walker-clock rewrite and the aura wave were never checked by a press.

## What changed
- `RegularService.challenge`: the two silent returns now answer (unknown walker: "They've stepped out. Try someone else."; no body: "Get back up first."), so a press is never ignored; every notice is remembered per player (`lastNotice`, weak keys) for the audit.
- The prompt handler is `npc.press`, kept on the walker, so the audit runs exactly the function the prompt's `Triggered` runs.
- `RegularService.devPress(player, which)` / `devPressAudit(player, n)` / `devPressResult()` and `DevCommands` `("regulars","press",n)`, `("regulars","pressResult")`: put the player 3 studs in front of a walker, run `npc.press`, and report prompt enabled, reach (at least 8), action text, whether a match started and any refusal; each match is ended by respawning the player.
- Rehearsal phase `regulars_press` (`tests/adapters/rehearsal.luau`, `.claude/skills/studio-rehearsal/SKILL.md` row 5c): presses E on 6 walkers spread over the crowd, fails on any that did not start a challenge. It takes about 50 s; call it again if it says so.
- L2: 8 new scenarios in `tests/scenarios/regulars.scenario.luau` (every walker pressed, before and after a restart, clash on; mid-trip; busy / just challenged / unknown id answered; six leave times; a played-out match then a second press; the audit itself including a switched-off prompt).

## Evidence
| Check | Result |
|---|---|
| `lune run tests/run regulars` | 830 checks, 0 failed |
| Studio, desktop: real `E` on named and extra walkers | challenge started (aura room built, walker held, prompt off) |
| Studio, `("regulars","press",8)` | 8 of 8 started (named and extras; far, mid; walking and standing) |
| Competing prompts | 0 of 96 samples shadowed |
| Phone landscape / portrait / tablet | not run: the press goes through the same handler, but a tap on the touch button was not exercised |

## Follow-up commit (code review `mog-npc-prompt-fix-code.md`)
- **The prompt is never hidden now.** It used to switch off while a walker was in a challenge and for 3 s after a match, the likeliest remaining "nothing happens" for a player who ran up in that window. It stays on and says why: "Aura battle", "In a challenge", "Catching their breath", "In the bracket". A press is answered the same way: busy ("They're busy right now."), resting ("They're catching their breath."), unknown walker, no body. A boolean attribute `Free` on the prompt says whether the walker can be challenged now; the nil guard on `npc.prompt` is inside one helper (`showPrompt`).
- **Not done, needs a claim on files outside this ticket:** `src/client/FirstHint.luau` (line ~256) and `src/client/Quests.luau` (line ~566) read `prompt.Enabled` to mean "free walker". Now they would also point at a busy one. They should read `prompt:GetAttribute("Free")` instead. Until then the arrow can lead a player to a walker that answers "In a challenge".
- Tests: the busy scenario asserts the busy words (it fails on "walk up to them"); a new scenario presses all 24 walkers after the aura really changed (`AuraService.settleRegular` wins and a loss, then 35 s); the audit scenario also fails a prompt with a hold time; `regulars_prompts` now needs every prompt usable (`stats().promptsUsable`) and says it does not press E; the `regulars_press` row says the handler is called directly (no real key, tap, pad, line-of-sight or competing-prompt press).

## Unverified and follow-ups
- The live published server. Daniel should sync the place to git (Rojo Connect, or `push-scripts.py` with the HTTP allowlist, which refused `127.0.0.1:8765` and `34891` this session) and publish, then re-test E on the live game; if it still fails, read the live server's console during a press.
- Studio holds this change through `multi_edit` (the audit's wait loop is slightly shorter than the git file), so Rojo will overwrite it with the git version.
