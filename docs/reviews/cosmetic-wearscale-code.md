## Code review: cosmetic wear scale fix (review, Fix lane, one pass)
Lane: Fix · Risk: normal · Trends brief: current (review again by 2026-12-31). No trend changed what I checked.

**Verdict** — ready. No Blocker, no Major. Three Minor items and two things only Studio can confirm.

**Checks** — `scripts/check.sh`: all passed, 13004 checks, 0 failed, 44 spec files (`wearscale.spec.luau`: 68 checks).

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/server/CosmeticService.luau:~289-300 (`onPlayer`, existing-character branch) | `watchWearerSize` runs only from `CharacterAdded`. The branch for a player who already has a character calls `applyAll` but not `watchWearerSize`. | Server script restart or Studio hot start: the worn hat is fitted once and is never refitted when the avatar later changes. Real play is unaffected. | Call `watchWearerSize(player, player.Character)` after `applyAll` in that branch. |
| Minor | src/server/CosmeticService.luau:~140 (`scaleToWearer`, attribute set) and ~225 (`refit` guard) | `WearFittedTo` is one value per character, but each slot is fitted separately. Equipping any hat or back item stamps the current measurement. | The scale changes at t. Inside the 0.15 s debounce the player equips a Back item. The attribute now matches the new measurement, so `refit` returns early and the Hat stays at the old size. The window is narrow. | Key the attribute by slot (`WearFittedTo_Hat`, `WearFittedTo_Back`), or have `refit` compare per slot. |
| Minor | src/server/CosmeticService.luau:~250-262 (`watchWearerSize`) | `UpperTorso` is looked up once. If it appears after `Head` it is not watched. Only the Head `Size` signal and the scale values are connected otherwise. | Rare race. The scale-value watchers still catch the usual cases. | Use `WaitForChild("UpperTorso", 10)` like Head. |

Checked and found fine:
- **Maths (`WearScale.luau`):**
  - Every input goes through `valid`: NaN, inf, 0, negative and non-numbers fall back to 1. A missing scale value counts as 1.
  - The factor is bounded: fit is clamped to `HatFitMin..HatFitMax` (back items 1..`BackFitMax`) and body to `BodyMin..BodyMax`. The spec sweeps this range.
  - Dividing the humanoid scale out means Roblox's own scaling is not applied twice.
- **Double scaling:** `CosmeticAssets.clone` returns a fresh copy each time, and `applyAccessory` destroys the old `Cosmetic_<slot>` first. Scaling happens once per instance, before `AddAccessory`. The temporary holder is unparented and destroyed.
- **Refit loops:** `AddAccessory` changes neither the humanoid scale values nor the Head or UpperTorso size, so refitting cannot re-trigger itself. The guard compares string keys. The debounce uses a counter, so a continuous scale tween rebuilds only once it settles. The delayed callback checks `player.Character == character` and `character.Parent`.
- **Respawn and leaks:** connections hang off the character's humanoid and parts, so they are destroyed with the character. Nothing global accumulates.
- **Server authority:** there is no remote or client input in this change. A client cannot replicate `Size` or `NumberValue` changes to the server, so it cannot influence the measurement. Equip is still validated by `EquipRules` and `DataService`, which this change does not touch. No value, purchase or save is affected.
- **Performance:** `GetDescendants` and 8 corners per part run per apply, not per frame. This is cheap.
- **Conventions:**
  - `--!nonstrict` is present.
  - Tunables are in `Config.Wear`, and the primitive fallback sizes moved there too.
  - The pure logic is in `src/shared` with a spec.

**Acceptance criteria** (the brief has none written down; derived from it)

| Criterion | Status | Where |
| --- | --- | --- |
| Hats and back items are readable at default size | met (maths); needs Studio to look at them | WearScale.fit; spec lines 27-46 |
| Humanoid scale values are not double-applied | met in the maths; needs Studio to confirm Roblox's side | WearScale.body; spec lines 56-65, 76-83 |
| Big-head avatars get larger hats | met | spec lines 67-74 |
| Scale changes re-fit worn items | met in code; needs Studio | CosmeticService `watchWearerSize`, `refit` |
| Bad values never produce nonsense | met | spec lines 106-132 |

**Missing or untestable criteria**
- Needs Studio: if Roblox rescales a worn accessory live when `HeadScale` changes, it may rebuild from the handle's original size and drop our `ScaleTo`. The refit after the debounce would then correct it. The brief says only the `AddAccessory` case was verified.
- The brief gives no numeric targets such as "a hat is at least X% of head width". The spec only restates the Config constants.

**Risk checks** — Risk is normal, so the high-risk checks were not run. I looked at remotes and exploits above: none are involved.

**Missing tests** — `CosmeticAssets.size`, `measureWearer`, `measureKey` and `refit` use Roblox instances, so Lune cannot test them. I accept that. If `measureKey` is moved into `WearScale`, it can get a small spec for float rounding and the NaN string.
