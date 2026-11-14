# Card pack: Pressing E on a mogging NPC does nothing (R-0021 again)
Slug: mog-npc-prompt-fix · Trends brief: n/a (bug fix) · Date: 2026-11-13
Requirements: R-0021
Lane: Fix · Product lane: venue · Risk: normal (touches `RegularService` and `MogService` entry points; no payout, data or remote change)

Short-form pack (Fix lane): the cause is not known yet, so the first job is finding it. Earlier ticket: `playtest-feedback-2026-11-04` (row 16; built by the walker-clock session). That fix was never verified in Studio, and the interaction audit only checks that the prompt exists and is enabled.

## Requirements covered
| Id | Daniel's words (verbatim) | Acceptance criterion and its check |
|---|---|---|
| R-0021 | "I could not challenge the NPCs in the new venue" (2026-11-04); repeated 2026-11-13 by a playtester, relayed: "when u run up to the mogging NPCs, apparently its still broken, e.g. if i hit e on them nothing happens" | (1) Pressing E (or touch or gamepad use) on every roaming regular and every arena NPC shows the prompt and starts the challenge in the live venue, including the extras and any NPC after an aura or venue change. Check: rehearsal row `regulars_prompts` extended to fire the prompt's server handler (not only check the prompt exists); `tests/scenarios/regulars.scenario.luau`; one Studio casual-mog step on 4 devices. (2) The root cause of why the earlier audit passed while the live game failed is found and written in the report, and a spec or audit row is added so it cannot regress. Check: the report with the cause; the new audit or scenario row in the commit |

## Preferences and lessons applied
Brief slice (venue lane, pasted):
- Every station that has a score has a board. After any venue rebuild or NPC change run an interaction audit (prompts present, enabled, usable), and a prompt fires: pressing E on an NPC must start the challenge (2026-11-13, R-0021 came back).
- The venue lives in the place file, not git. After any session that changed it, export `Workspace.Venue` to `backups/` and check the fingerprint (`scripts/studio/README.md`).
- One Studio user at a time (`docs/agent-coordination.md`, Studio lock); at most 5 minutes a stretch.

Lessons: 2026-11-13 "when u run up to the mogging NPCs, apparently its still broken, e.g. if i hit e on them nothing happens" (an audit proves the interaction, not the prompt); 2026-11-04 row on NPCs ("a venue rebuild never silently drops an interaction").

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-13 |
| Approved by Daniel (in chat) | [x] 2026-11-13 ("Yes, ticket them"; requirement read-back approved the same day) |
| Built (commit hash) | [x] 2026-11-13 (hash in the commit that holds this line; `git log -- docs/cards/mog-npc-prompt-fix.md`); built, not verified live |
| Code review (docs/reviews/mog-npc-prompt-fix-code.md) | [ ] |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | n/a |
| Economy checked, if Economy lane | n/a |
| Verified by the verifier lane (evidence paths in the ledger) | [ ] |
| Close-out: every outstanding item is its own Backlog card | [ ] |

## Files this ticket will touch
- `src/server/RegularService.luau` (prompt creation near line 516 and its `Triggered` handler), `src/server/MogService.luau` (challenge entry; read first: P2 of R-0043 changed it with the flag off), `src/shared/Regulars.luau` / `src/server/RegularRules.luau` only if the cause is there.
- `tests/adapters/rehearsal.luau` (row `regulars_prompts`), `tests/scenarios/regulars.scenario.luau`, `tests/scenarios/lib/game.luau` if a fake needs the handler.
- Shared files by name: none of `Config.luau`, `Icons.luau`, `Catalog.luau` unless the cause needs a Config value. Claim before editing (`scripts/agent-claims.py`); the aura wave (R-0043 P4 to P8) also touches `MogService`: this ticket goes before P5 or waits for the holder.

## Acceptance criteria
- [spec] A scenario fires the prompt's `Triggered` for each roaming regular, each extra and each arena NPC, at least once after an aura change and once after a venue rebuild step, and a challenge starts (R-0021 c1).
- [spec] A scenario for the case a player presses E on a regular who is mid-walk, in a challenge already, or has just been challenged: the press is answered (starts, or a clear refusal shown to the player), never silently ignored (R-0021 c1).
- [rehearsal] `regulars_prompts` fires the server handler and checks the result, on top of the existence check (R-0021 c2).
- [report] The report names the root cause in one paragraph and says why the old audit passed (R-0021 c2).
- [studio] One casual-mog step on phone landscape, phone portrait, tablet and desktop: walk up, press E, the challenge starts (R-0021 c1). Stop at the first failing finding; at most 5 minutes in the Studio lock.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| Handler fired for every regular, extra and arena NPC, after an aura change and a rebuild step | L2 | `lune run tests/run regulars` | commit + `docs/reviews/mog-npc-prompt-fix-code.md` | todo |
| Press answered in mid-walk, in-challenge and just-challenged cases | L2 | `lune run tests/run regulars` | same | todo |
| `regulars_prompts` fires the handler | L3 | `studio-rehearsal` row `regulars_prompts` | rehearsal report in `docs/reviews/` | todo |
| Root cause written, regression row exists | L0 | report paragraph; row in the commit | `docs/reviews/mog-npc-prompt-fix-build.md` | todo |
| Casual mog on 4 devices | L4 | Studio step (casual-mog) | verifier evidence | todo |

## Hand-off
- Done: root cause of the live failure NOT found in the code (no layer reproduces it; see `docs/reviews/mog-npc-prompt-fix-build.md`); why the old audit passed is written there. Silent returns in `RegularService.challenge` now answer; 8 L2 scenarios fire the prompt's handler for all 24 walkers (restart, clash on, mid-trip, busy, six leave times, second press); `regulars_press` rehearsal phase and `("regulars","press")` dev command press E through the prompt's own handler; Studio desktop: real E and the audit started 8 of 8.
- Unverified: the live published game (the Studio place holds an older `MogService` and `RegularRules` than git, Rojo was down); phone landscape, portrait and tablet taps; more than one player.
- Files held: released.
- Next session needs: `docs/reviews/mog-npc-prompt-fix-build.md`, `src/server/RegularService.luau`, `tests/adapters/rehearsal.luau`
- Outstanding items: `Daniel: sync the Studio place to git and publish, then press E on a walker on the live game` (steps in the build note); full `studio-rehearsal` run with `regulars_press` (needs Rojo in sync); phone-tap check of the prompt on 3 devices.

## Verdict
Ready to approve (Daniel approved the requirement on 2026-11-13). The three things to know: the earlier fix was never run live; the old audit only looked for the prompt, so passing it proved nothing; and this goes in front of the aura wave's `MogService` phases because both touch that file.
