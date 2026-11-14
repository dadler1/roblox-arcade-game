## Code review: R-0043 P5, sets, set bonus, perk flag (commit 58c849f) (review)
Lane: Build (payout path) · Risk: high · Trends brief: current (last run 2026-11-01, review again by 2026-12-31)

Reviewer: code-reviewer (Opus), 2026-11-13. Inputs: `git show 58c849f`, pack `docs/cards/aura-timing-clash.md` (D1 to D3, AC11 to AC14, E1 to E3, Test plan), spec phase P5, `docs/reviews/aura-timing-clash-p5-build.md`, `docs/reviews/aura-timing-clash-p5-economy.md` (GO), `docs/review-policy-aura.md` (PA-3.1, PA-4.4). Read in full: the src diff, `CosmeticSets.luau`, the changed parts of `AuraRules`, `AuraLedger`, `AuraService`, `ProfileSchema.sanitizeAura`, `MogService.settleAura` and its caller, `ClashRules.perfectShownLimit`, `cosmeticsets.spec`, the P5 block of `aura.scenario` and the added `auraledger` cases.

**Trend that changed what I checked:** the code-reviewer guidance on perks ("the server computes them, they never change wheel odds" and outcome). I traced every read of `Config.AuraClash.Perk` and `perfectWiden`: the only scoring-adjacent read is `ClashRules.perfectShownLimit` (`src/shared/ClashRules.luau:105`), which feeds `perfectShown` (presentation); rounds are decided on `off`, and nothing calls `perfectWiden` yet.
**Quality lessons applied:** none of the code-reviewer rows touch this diff (they are visual, venue and interaction-audit rows); "ask for approvals in chat" is honoured by leaving the decisions below to the PO. **Design review lens:** not run, no visual change in this commit (the `setBonus` payload field has no client display until P6).

**Verdict** — **READY** (no Blocker, no Major; 3 Minor).

**Checks** — `scripts/check.sh --summary`: All checks passed (136,762 checks, 0 failed, 143 spec files). Targeted: `cosmeticsets` 301/0, `aurarules` 614/0, `auraledger` 335/0, `--layer L2 aura` 369/0 (aura.scenario, aurarooms.scenario).

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/shared/AuraRules.luau:158 | The `SetBonusCountsOnBattleCap = false` branch pays the full wanted milli with no window, no record and no cap, and `setBonusMilli` is fed the award before the cap clip (`AuraLedger.luau` `finishBattle` returns `base`, not `granted`). | Someone flips the flag in Config (it reads like a harmless accounting toggle): a player at the battle cap still gets 2.5 aura per win and 0.75 per draw with no limit, so the B1 draw farm reopens. Today it is pinned `true` by `clashrules.spec:81`, so not live. | Delete the flag and its branch now rather than at P8 (economy M2), or make the `false` branch still clip to `granted` and pass through the passive record. |
| Minor | src/shared/AuraRules.luau:47 | `reserved` holds back `ceil(bonus / 1000)` whole aura from the base room, so a fractional bonus costs up to 0.999 aura of base room per window. It rounds against the player, not a leak, and is documented; noted so nobody "fixes" it to `floor` (the build note's mutation test shows `floor` breaks the cap). | A player with 0.5 bonus and 99 earned gets 0 base room rather than 0.5; the window total reaches 99.5 not 100. | None needed; optionally say in the E2 docs line that the cap can stop up to 1 aura short. |
| Minor | src/server/AuraService.luau:152 | The bonus is gated on `Config.AuraClash.Enabled`, which P8 deletes. Nothing pins this coupling except a comment, and the spec says the bonus is live from P7. | P8 removes `Enabled` and the line together with a `true` constant left behind, or worse with the test inverted, and the bonus either never pays or pays before the P6 disclosure ships. | At P8, replace with an explicit gate and keep the aura.scenario case "no set bonus while the Timing Clash is off" in a form that still fails if the disclosure is missing. Logged below as an outstanding item. |

**Acceptance criteria**
| Criterion | Status | Where |
| --- | --- | --- |
| AC11 floor(base x 0.25 x 1000) milli to passive, exact milli on battle cap, none on placings or forfeits, caps under adversarial scripts, gradient 2.2 | met | `AuraRules.setBonusMilli` :147 (base after repeat factor, whole milli), `setBonusGrant` :157 (room = cap x 1000 - earned x 1000 - bonus), `grantCapped`/`remaining` reserve the bonus; `AuraLedger.setBonus` writes `auraPassive` only; `settleBattle` pays bonuses only when `leaverId == nil`, after base and take; placings untouched; tournament matches never reach `settleAura` (`MogService.luau:935`); `auraledger` 8 scripts day and week assert 100 / 60 / 100 / 200 and passive = ticks + bonus |
| AC12 8 sets, Common and Rare, no item in two sets, every id in Catalog and ticket-wheel pool | met | `src/shared/CosmeticSets.luau:12`; `cosmeticsets.spec` checks kind, rarity, no season, wheel pool, uniqueness, every combination completes |
| AC13 (P5 part) perfectWiden <= 0.05, 0 while PerksLive false, no ceil | met | `AuraRules.perfectWiden` :172 clamps to PerkCap; `aurarules` perk cases. The 10,000-match part belongs to P1 `clashrules` (unchanged) |
| AC14 PerksLive false, spec fails if true without signed section | met | `Config.luau:1518`; `cosmeticsets.spec` doc-scan (policy file has no "Timing Clash perk" section today, so the flag must stay false) |
| E1 exact milli as its own spec | met | `auraledger` "90 earned and 5.5 of bonus" cases; `aurarules` exact-room cases |
| E2 docs: passive may reach 120, 20 moved at cap | met | `docs/design.md` set-bonus paragraph (this commit); `auraledger` day-total case |
| E3 5 percent only under D1 = A, display raw | met | `Perk.DisplayCompare = "raw"`, `ClashRules.perfectShownLimit` compares raw `abs(x) * 100` |

**Missing or untestable criteria** — No criterion covers the new `setBonus` payload field on the `aura` message (only the scenario asserts it); P6 should add a display criterion. No criterion says the bonus is read at settle time from what is worn then (a player can put a set on mid-battle; harmless because ownership is checked, but undocumented). The PA-3 disclosure of the bonus has no criterion until P6.

**Risk checks** (all four run)
- **Value safety:** bonus goes only to `auraPassive` (never `flex`), so it is never taken (PA-2.5: the take reads `flex`), never the floor, never `auraBestBattle`. Battle record total `earned x 1000 + bonus <= 100,000` holds by construction: `setBonusGrant` uses the exact milli room and `grantCapped` reserves `ceil(bonus/1000)`; window roll clears `bonus` with `earned`. No double counting: `earned` never includes the bonus, the bonus is never counted on the passive tick record. Forfeit (either side leaving) pays no bonus; a leaver before the first reveal and a no-contest never reach `settlePlayers`. A regular leaver path returns before `settleRegular`. Two-account collusion and draw or loss farming are bounded by the 100 battle cap and the repeat factor (economy: 20.000 max bonus per window). `auraBest` (titles) does rise with the bonus through `shown`, as passive always did; the hall of fame (PA-4.4) is not built yet and its comment names `auraBestBattle`.
- **Remote abuse:** no remote added or changed. `AuraService.wornSet` reads `p.equipped` and requires `p.inventory[id] == true` and `Catalog.get(id).kind == slot` on the server; a forged ledger flag (`"yes"`, `1`) is no set (`setBonusMilli` requires `== true`). A client cannot claim a set it does not wear or own (aura.scenario "a piece that is not owned gives no bonus").
- **Persistence:** `ProfileSchema.sanitizeAura` keeps `flexToday.bonus` across a reload (whole, >= 0, <= cap x 1000), so a relog cannot clear the reservation; an old save has no `bonus` and reads as 0; junk values (-5, NaN, inf, string, table) are 0; VERSION unchanged, no key renamed. No extra DataStore writes. Downgrade risk (an older server would drop `bonus`) is gated by `Enabled = false` (economy M3).
- **Receipts and purchases:** not touched. No ticket, Robux or product path; nothing calls `DataService.addTickets`; sets are Common and Rare ticket-wheel items, so no paid-random-only exposure and no `PolicyService` change is needed.
- **Perk:** `PerksLive = false`, `ScoresOutcome = false`; no scoring function reads the perk; `perfectShownLimit` ignores `widen` unless `PerksLive`.

**Missing tests** — none blocking. The tests can fail: the build note's two mutations (floor reserve, ignoring the bonus in the room) break `auraledger`; scenario asserts exact milli values. Optional: a spec that `SetBonusCountsOnBattleCap = false` still never pays above the battle cap (or delete the flag).

**Test plan**
| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| AC11, E1 `aurarules`, `auraledger` (8 adversarial scripts, day and week), `aura.scenario` | L1 + L2 | yes | yes (614, 335, L2 369) |
| AC11 economy re-run | economy | yes (`aura-timing-clash-p5-economy.md`, GO) | yes |
| AC12 `cosmeticsets.spec` | L1 | yes | yes (301) |
| AC13 perk cap (P5 part in `aurarules`); 10,000 matches in `clashrules` | L1 | yes | yes (full suite green) |
| AC14 `cosmeticsets.spec` doc-scan | L1 | yes | yes |
| E2 `auraledger` day total plus docs line | L1 | yes | yes |
| Re-run after fixes (Risk high) | all | n/a (no fixes required) | n/a |

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Remove `SetBonusCountsOnBattleCap` and its uncapped branch | Minor, economy M2 schedules it for P8 | docs/cards/aura-timing-clash.md | `AuraRules.setBonusGrant` has no uncapped path; `aurarules` green |
| Replace the `Enabled` gate on the set bonus at P8 without losing the disclosure guard | P8 not built | docs/cards/aura-timing-clash.md | Opus review of the P8 diff; aura.scenario case still fails without the P6 disclosure |
| P6: show `setBonus` in the result and the PA-3 disclosure; feed `perfectWiden` from owned, right-kind items (economy M4) | P6 not built | docs/cards/aura-timing-clash.md | ui-reviewer L4 pass; wrong-slot spec for `perfectWiden` inputs |
| Flip `Enabled` only after every server runs P5, never roll back below P5 (economy M3) | release step | docs/cards/aura-timing-clash.md | launch checklist line |
