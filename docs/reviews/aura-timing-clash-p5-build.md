# R-0043 P5 build note: sets, set bonus, perk flag (aura-clash-p5, 2026-11-13)

Risk HIGH (aura ledger and payout path). Built on Sonnet 5.5 (the PO could not start an Opus session); the planned Opus review applies. No Studio. Pack: `docs/cards/aura-timing-clash.md` (AC11, AC12, AC13, AC14, E1 to E3); spec: `docs/cards/aura-timing-clash-spec.md`.

## What changed
| File | Change |
|---|---|
| `src/shared/CosmeticSets.luau` (new) | The 8 approved starter sets as data (`List`), `get`, `setOf(itemId)`, `completeFor(hat, back, pet)` (the set that one Hat, one Back and one Pet of the same set complete, else nil), `progress(setId, hat, back, pet)` (0 to 3, for the "2/3" line in P6). Pure. |
| `src/shared/AuraRules.luau` | `setBonusMilli(base, worn)` = `floor(base x SetBonus x 1000 + 1e-9)` (0 unless `worn == true` and base > 0). `setBonusGrant(rec, now, wantedMilli)` charges the bonus to the battle record in exact milli (`rec.bonus`, same window as `earned`; honours `SetBonusCountsOnBattleCap`). `grantCapped` and `remaining` now reserve `ceil(bonus / 1000)` whole aura out of the room, so base awards, takes and placings never use the room a bonus holds. `perfectWiden(hat, back, pet)` = `PerkCap x meanRank / 3`, 0 while `PerksLive` is false, never above `PerkCap`. |
| `src/server/AuraLedger.luau` | `finishBattle` also returns the unclipped award. New `setBonus(p, award, setWorn, now)` pays the bonus into `auraPassive` (never `flex`, so never taken, never `auraBestBattle`/hall of fame, never the floor). `settleBattle(..., now, aSet, bSet)` and `settleVsRegular(..., now, setWorn)` pay the bonus LAST (base, take, then bonus); a forfeit (`leaverId ~= nil`) pays no bonus to either side; placings never pay one. Results gain `aBonus`/`bBonus`/`bonus` (milli-aura). |
| `src/server/AuraService.luau` | `wornSet(p)` (owned Hat, Back and Pet in the right slots, via `CosmeticSets.completeFor`); `settlePlayers` and `settleRegular` pass the flag to the ledger and add `setBonus` (aura, nil when 0) to the `aura` payload. |
| `src/server/ProfileSchema.luau` | `sanitizeAura` keeps `flexToday.bonus` across a save and a load (damaged value = 0, at most the cap). Without this a relog would have cleared the reserved bonus mid-window. VERSION unchanged; an old save has no `bonus` and reads as 0. Outside the pack's file list, needed for B1. |
| `Config.AuraClash` | Nothing to add: `SetBonus`, `SetBonusCountsOnBattleCap`, `Perk.PerksLive = false`, `Perk.ScoresOutcome = false`, `Perk.DisplayCompare = "raw"`, `PerkCap = 0.05` were already there (P1). Specs now pin them. |
| Specs | `tests/specs/cosmeticsets.spec.luau` (new, AC12 and AC14), `aurarules.spec` (bonus values, repeat factor, exact milli room, window roll, perk cap and ceil guard, gradient 2.2), `auraledger.spec` (unit cases, relog, and the 8 adversarial scripts, each a day at a 7 s loop and a week at a 31 s loop with a Legendary outfit and a set worn together), `aura.scenario` (L2: bonus through the real `settlePlayers` and `settleRegular`, payload, forfeit, partial set, unowned piece, cap). |

## Decisions the builder made (check them)
1. **Gated on `Config.AuraClash.Enabled`.** `AuraService.setBonusFor` pays the bonus only while `Enabled` is true (false today), so "nothing existing changes until P8" holds and no player earns a bonus nobody can see or has been told about (the PA-3 disclosure footnote is a P6 client item). The ledger itself is ungated and tested directly. P8 removes `Enabled`, so P8 must also remove this test (one line, commented in the code). If the PO wants the bonus live under the old RPS battle, drop the `Enabled` test.
2. **Bonus base is the award after the repeat factor, before the cap clip** (spec: `floor(base x 0.25 x 1000)`); at the cap the room is 0, so the bonus is 0 anyway.
3. **Forfeit:** no bonus to either side (the stayer still gets the win base, as before). The card said "never on a forfeit" without naming a side (economy B4).
4. **Payload field `setBonus`** is new on the `aura` message. The client ignores unknown fields; P6 can show it.
5. **`perfectWiden` takes rarity strings** (hat, back, pet) and returns 0 while `PerksLive` is false. Nothing calls it yet (P6/P7 display only); `ClashRules` scoring does not read it (`Perk.ScoresOutcome = false`).

## Verified
- `scripts/check.sh --fix`: type check, lint, format and the whole suite green (see the commit hook run).
- Mutations: reserving the bonus with `floor` instead of `ceil`, and ignoring the bonus in the exact-milli room, each make `auraledger` fail.
- Economy re-run: `docs/reviews/aura-timing-clash-p5-economy.md` (economy-analyst).

## Not verified
- Studio and the live place (no Studio used); the client does not show the bonus (P6).
- The 10,000-match AC13 skill simulation belongs to `clashrules` (P1) and is unchanged by this phase.
- The AC14 policy section does not exist yet (gate G); `PerksLive` stays false and the spec only fails if it is flipped without a signed section.
- A second Opus pass is the PO's planned code review; this build ran on Sonnet.

## Economy re-run (docs/reviews/aura-timing-clash-p5-economy.md)
GO: no Blocker or Major. The real code holds side 100.000, tournament 60, ticks 100, combined 200 in all 8 scripts (day, week, relog), gradient 2.2000. Minors: M1 documented in `docs/design.md` (passive ledger up to 120, 20 moved at the cap); M2 delete `SetBonusCountsOnBattleCap` and its branch at P8; M3 flip `Enabled` only after every server runs P5 and never roll back below P5; M4 at P6 feed `perfectWiden` through an owned, right-kind rarity and add a wrong-slot spec; M5 info.
