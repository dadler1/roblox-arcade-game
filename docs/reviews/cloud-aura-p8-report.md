# Cloud overnight run: R-0043 P8 and follow-ups (2026-11-15)

Branch `claude/lucid-maxwell-qq8olg` (pushed; main untouched). No Studio, Trello, Dev Pulse, ledger or place was touched; nothing is set `verified`.

## Step 0
Tools installed from GitHub release zips (rojo, luau-lsp, lune, selene, stylua; no rokit). `scripts/check.sh` was green before any edit. Caveat: selene's `generate-roblox-std` fails TLS behind the sandbox proxy, so lint ran with a hand-built `roblox.yml` (globals `any`, base luau): it catches undefined/unused variables, not Roblox-specific lints. Run `scripts/check.sh` on a normal machine before merging.

## Commits, in order (full check green before each)
1. `bf893ff` R-0043 P8: RPS, `MogRules`, the read loop, legacy panel, pick pedestals (`MogStage`), RPS NPC logic, `Config.AuraClash.Enabled` and the retired Config keys gone; set bonus unconditional; tutorial reads `clashTell` only. Build report: `docs/reviews/aura-timing-clash-p8-build.md`.
2. `d991b03` Opus review fixes (report `aura-timing-clash-p8-code.md`: 0 Blocker, 2 Major, 4 Minor): PA-2.4 rematch notice (toast) on the overlay, spectator crowd cue, practice-bot scenario, comments.
3. `84fba88` Opus re-review of the fix diff appended (verdict: ready) plus two doc nits.
4. `a172544` Removed `SetBonusCountsOnBattleCap` and its uncapped branch (P5 review).
5. `fcf74e0` Throttle floor for early stops, `EarlyRetrySeconds` (P2 re-review Minor A), with a scenario that fails without it.
6. `ba0e498` NPC clash seed kept exact for large seeds (P3 Minor), spec fails without it.
7. `23fcade` Two honest spec labels (P1 forged-extras test, R-0047 "Casual (38.5)").
8. This report.

## Needs Daniel
- **Go-live (review Major 1):** `Enabled` was false in git, so P8 is the first build where every battle, regular challenge and tournament match runs the Timing Clash and the 25 percent set bonus pays. No switch is left. Needs your approval, and no publish before Gate G is signed and L3/L4 pass on this build. Noted in the pack. `PerksLive` and `Perk.ScoresOutcome` stay false.
- **Spec deviation:** the Rematch/Done pedestals of `MogStage` were unreachable since P6, so `MogStage.luau` and `mogstage.spec` were deleted (restore command in the build report).

## Unverified (needs Studio)
All client paths: the overlay on four devices, a tournament match on the stage without the legacy panel, rematch on the same overlay, the PA-2.4 toast timing and whether a toast is enough (ui-reviewer L4), practice bot `mog win/lose`, regular prompts (interaction audit), contact sheets, scripted rehearsal.

## Skipped, and why
- P2 Minor B (deciding round result skipped on a leave in the reveal lead): the reviewer left it as fix-or-accept, a behaviour decision.
- P2 `closesAt` vs real close, P3 AC5 evidence wording, P5 `reserved` note: doc/brief notes, not code.
- R-0047: `design.md` pack-size sentence and the optional upper-bound row (doc edit / pace decision).
- Leftovers found, not in section 5: `MogShots` RPS beats and their framing specs, `MogSigns` lantern/pip code, the `ClashScript` drop list, `MogPedestals` is trimmed but `Config.MogStage` keeps seven keys.
- Mutation `stop-any-round` replaced `pick-any-read`; `lune run tests/mutation/run` was run for that one only.
