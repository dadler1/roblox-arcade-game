# Cloud run report: progression without a wall (R-0048 P2 to P4), 2026-11-15
Branch `claude/zen-einstein-4bcmc8` (pushed; main untouched). Unattended Linux, no Studio. `scripts/check.sh`: 139,598 checks, 0 failed.

**Tooling.** `rokit install` was blocked by the proxy; lune, selene, stylua, luau-lsp and rojo came from direct GitHub release URLs. Selene could not fetch the Roblox API dump (TLS), so lint ran on a stand-in `roblox.yml` (gitignored, Roblox globals untyped): re-run full lint once with real tooling.

## Commits
| Hash | What |
|---|---|
| baf9c84 | P2: daily pool of 90 (UTC), full rate to 20 a game then half, floor 1; legacy seeding; economy, payout, L2 and mutation tests |
| b69ccc1, 3bf1df1 | P2 review fixes: old per-game caps mirrored and sealed, merged on load (older server sharing the save) |
| 9cc6e2f | P3: `MasteryRules` (levels, XP, daily ceiling, badges, titles, trail milestones), `MasteryService`, Aura track via read-only `MasteryAura`, profile fields |
| 10beb0d | P2/P3 review fixes (Mastery faults can't freeze a station, unknown-track XP kept, stale pool merge) plus pure layouts |
| 47b69a1 | P4: earned-today bar, Earned today card, Mastery window, results XP line and Done stub |
| 6fffd6b, last | P4 review fixes: pane/medal row fit, portrait rail strip, results never overlap; then wider strip rows, ring instead of tick on the shown title, 32 px number box |
Reviews (Opus): `progression-p2-economy.md`, `-p2-code.md`, `-p3-code.md`, `-p4-ui.md`. P2 and P3: no Blocker or Major open after re-review. P4: code-only (the reviewer had no shell or Studio). Blockers 1 to 6 fixed; its re-review found 3 residual fit Blockers (portrait rail names, long title chips, three-digit sockets), fixed in the last commit with spec rows but NOT re-reviewed. Blocker 7 (done banner, Rides) and 13 Majors are deliberately open (below).

## Needs the owner or Studio
1. **Release:** publish P2 with "Migrate to latest update"; roll back only with a full shutdown (`docs/launch-checklist.md` 6a). A mixed old and new fleet past UTC midnight can still pay up to 90 extra.
2. **Studio:** nothing in P4 has been seen on a device. Run `measure-ui.luau` and the overlap audit at 750x381, 401x778, 1375x1032, then the ui-reviewer contact sheet and the mockup compare.
3. **Aura chip moved:** the +N slot is now under the new bar (phone y 64 to 116): `Config.Aura.Chip.Pos`, `DoorLayout`, two aura layout specs. `MogService`/`AuraService` untouched; merge with the aura branch may touch `Config.luau` and those specs.
4. **Decisions:** a 24 h script reaches level 50 in about 6 days (honest ~27): lower `DailyXpFactor` or count input minutes? 1-ticket plays past a share pay 1 (full rate; Snake: pool fills in 22 min when dying early): keep and measure, or carry a half-ticket remainder? XP for forfeit wins and a Brick Buddies bonus (no AC). Repeat-opponent XP reads `profile.pairs`.
5. **Spec gaps I filled:** versus cap stays a rolling 24 h window (not UTC); `Config.Payouts.*.dailyCap` keys removed (replay-contract hashes refreshed); analytics reasons now `taper`/`pool` (dashboards using `dailyCap` break).

## Skipped or not built
- P5 Wishlist meter and the telemetry (waiting on the policy re-review). No `PerksLive` flag. No ledger or Trello changes.
- **Trails:** milestones computed at total 25/60/120, no trail items granted (art and catalog needed); move counters (R-0046) not in the list.
- **UI left out:** done banner with X and a Rides button (no destination; AC12 partly unmet), half-ticket and roll icons, payout pulse and level-up sounds, the pixel results card with XP block, padlock on locked title chips, more than two titles on Trophies, outline on the done tick. The HUD bar has no word, per the brief (you asked for labelled buttons: judge it).
- Backlog cards for these were not written (no Trello access by instruction): each line above is one card.
