## Code review: 766df8e (efad3a), eedeb73 (94a379 part 2), 14e5232 (aura P4 glance) (review)
Lane: Fix (no card pack for efad3a or 94a379) · Risk: normal · Trends brief: current (review again by 2026-12-31)

**Verdict**
- 766df8e (tournament seed wrap): **ready**.
- eedeb73 (cannon trail colour): **fix first**. The trail never shows, because the client watches the wrong parent.
- 14e5232 (Adds aura badge): **ready** for the policy gate. The badge mounts in Customize only.

**Checks** - `scripts/check.sh --summary`: 224214 checks, 0 failed, 188 spec files. All checks pass.

**Trends** - The brief asks for "one emitter per item, an off switch, client-only motion that cleans up on leave". This guidance made me check the Calm path, the trail cleanup and the `ChildAdded` disconnect in eedeb73.

**Quality lessons applied** - "Model flaw reviews": each finding has a failure scenario. The other lessons (signs, cabinets, wheels, crowd) do not apply to these diffs.

### Findings

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Blocker | src/client/ClashStage.luau:523, :530 | The watch connects to `workspace.ChildAdded` and scans `workspace:GetChildren()`. The server puts the clone in `workspace.MogClones` (`src/server/MogService.luau:350`, `getFolder` at :218). `ChildAdded` does not fire for grandchildren. | A Legendary showcase plays `CannonTrailColour`. The double flies, but no client ever finds a child named `StuntDouble` under `workspace`. No trail shows. The card goal is not met. | Watch `workspace:WaitForChild("MogClones")` (or `DescendantAdded` filtered to that folder). Scan that folder for a double already in flight. |
| Major | src/client/ClashStage.luau:515-519 | The watch takes every model named `StuntDouble`. It does not check which match the double belongs to. | After the Blocker fix: two mogs end at the same time on two pads. This client tints the other pad's double in its own winner's colour. A different colour shows on each client for one double. | Let the server set an attribute on the clone (for example the loser's `UserId`). The client adds a trail only when that id is the loser of its own match (`r.oppSeat` or self). |
| Minor | tests/specs/clashfx.spec.luau:196-202 | The spec checks the clone name and the `Disconnect` text only. It does not check the parent that the client watches. | This is why the Blocker passes the suite. | Add a source check that the client watches the folder name that `MogService.getFolder` uses (one shared constant in `ClashFx`, for example `ClashFx.CloneFolderName = "MogClones"`). |
| Minor | src/server/TournamentRules.luau:91 | `math.floor(seed) % SEED_WRAP` returns NaN for a NaN or infinite seed. | No effect today. The only caller is `TournamentService.luau:559` with `os.time()`. | No change needed now. A guard (`if seed ~= seed or seed == math.huge then seed = 0`) is optional. |

### 766df8e: seed wrap checks

- **Existing results stay the same.** `os.time()` is under 2147483647 until 2038-01-19. For a value in `[0, 2147483646]`, `math.floor(seed) % 2147483647` returns the same value. The one production caller is `TournamentService.luau:559` (`os.time()`). `tournament.spec.luau:41` passes `seed or 1` (small values). No save keeps the seed, so no stored result can change.
- **Callers still hold.** `simulate` gets `self.seed * 31 + count * 7 + index` (:415). This is under 2^36, and `seed * 11 + 5` is under 2^40. `_coin` uses `self.seed * 17 + count * 101 + index` (:314). `RegularRules.clashRng` wraps its seed again before `* 100000` (RegularRules.luau:44), so it stays under 2^48. The clashnpc specs at lines 71-316 use `clashRng` directly and are not changed.
- **SeedMix inputs stay exact.** `SeedMix.random` does `n % M32` (SeedMix.luau:18). This is exact for each integer under 2^53. All the inputs above are integers under 2^48.
- The new spec values over 2^53 (`2 ^ 60 + 12345`) depend on the `%` rounding of doubles. The checks only ask for a range and for two values that are not equal. They pass, and no production path sends such a value.

### eedeb73: requested checks

- **Connection leak:** none. `self.cannonWatch` disconnects in `self.undo` (:524-529). `MogCutscene.resetMatch` calls `fx:destroy()` (MogCutscene.luau:418-420). A second `CannonTrailColour` returns early (:513), so there is only one connection.
- **Trail cleanup:** the trail and the two attachments go through `_track` (:504-506). The server destroys the clone after `CannonLoadSeconds + CloneSeconds` (MogService.luau:415), and the trail goes with it. `_trailOn` checks `self.dead` after the `WaitForChild` (:483).
- **Calm and Reduced Motion:** `ClashFx.cannonTrail(color, false)` returns nil (ClashFx.luau:109). The spec covers this.
- **Photosensitivity (ClashFx header):** lifetime is `min(0.7, CosmeticFx.MaxLifetime)`. The trail fades and does not blink. The entry has `flashes = 0` (ClashFx.luau:50). This agrees with the 3 Hz rule.
- **Server traffic:** none. The spec at clashfx.spec.luau:204 checks that `ClashStage` has no `FireServer` and no `InvokeServer`.
- **Performance:** one Trail and two Attachments for each double, for about 0.9 s. The cost is low.

### 14e5232: policy gate (docs/review-policy-aura.md, PA-3.4)

- `AuraHintBadge.markTile` has one caller: `Menus.openCustomize` (Menus.luau:836). That grid shows owned items only. No shop, wheel, ticket pack or Robux prompt mounts it.
- `AuraHint.shows` reads `Config.Aura.HintSlots` only. The text is the fixed `"Adds aura"`. No rate or price shows on a buying surface.
- PA-3.4 also asks for one neutral footnote in the wheel odds popup. This commit does not add it. That is out of scope here (see Outstanding items).

**Acceptance criteria** - No card pack exists for efad3a or 94a379 (Fix lane). Against the commit goals:

| Criterion | Result | Where |
| --- | --- | --- |
| efad3a: the tournament seed stays under 2^31 and real `os.time()` seeds do not change | met | TournamentRules.luau:91, clashnpc.spec.luau:320-329 |
| 94a379 part 2: the double leaves a trail in the winner's colour | not met | ClashStage.luau:523 watches `workspace`, the clone is in `workspace.MogClones` |
| 94a379 part 2: no trail in Calm or with Reduced Motion | met | ClashFx.luau:109, clashfx.spec.luau:192 |
| 94a379 part 2: the trail looks correct in flight | needs Studio | L3 or L4 run of a Legendary showcase |
| 14e5232: no aura text on a buying surface (PA-3.4) | met | Menus.luau:836 is the only mount |

**Missing or untestable criteria** - No criterion says which double a client tints when two mogs end at the same time (the Major).

**Risk checks** - Not required (Risk normal). Value safety is not touched: none of the three commits adds or removes tickets, Flex or items.

**Missing tests** - A spec that ties the client watch target to the server clone folder (the first Minor).

**Test plan** - No pack, so no plan to check. The touched specs (`clashnpc`, `clashfx`, `aurahint`) pass in the full suite.

**Outstanding items**

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Cannon trail watches the wrong parent (Blocker) | Found in this review | none (card 94a379) | Fix, then a Studio run of a Legendary mog shows the trail |
| Cannon trail tints doubles from other matches (Major) | Needs a server attribute | none (card 94a379) | L2 or source spec that the client filters by loser id |
| Wheel odds popup aura footnote (PA-3.4) | Not in 14e5232 | docs/cards/aura-battles.md | Source scan that the footnote mounts only in the odds popup |

## Fixes (builder d-batch, 2026-11-23)

- Blocker (trail watched Workspace, the clone is in `workspace.MogClones`): fixed. `ClashStage` now watches the folder (and the folder's creation). `clashfx.spec` pins the folder name against `MogService`.
- Major (another match's double): reduced. The client tints only a double that starts within `ClashFx.CannonTrailRange` (60 studs) of its own ring marks. The exact fix (a server attribute with the loser id on the clone) needs `MogService`, which another builder holds. It stays open in the report.
