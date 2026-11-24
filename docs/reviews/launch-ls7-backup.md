# Launch wave LS7: venue backup round trip and JoystickJetpack fix (2026-11-23)

Result: the backup round trip passes with one small drift. I committed the final backup. I fixed the `JoystickJetpack` fault and the hat audit shows 0 items over 1.49. The place is ready for `save_place`.

I set no requirement to `verified`. I did not save, publish or push the place. I wrote no game code.

Owner: `ls7`. Studio: "The Mog Arcade" (studio id a86e644c). Gate: G8 in `docs/launch-checklist.md`. Cards: 6afe339c, 6afcd345 (LB3), 6aeacd1a (JoystickJetpack).

## Sync check

`python scripts/studio/sync-to-head.py` was not needed. The rig sync check (the receiver's `/sync` route) gave `0 differ (278 scripts)`. No script file under `src/` had a change in the working tree.

## 1. Round trip on a scratch copy

| Check | Result |
| --- | --- |
| Export of `Workspace.Venue` | 7080 instances, `skipped` none, `unencoded` 0 |
| Restore into `Workspace.VenueRestored` | 0 failed, mesh failures 0, `references set: 51 of 51`, reserved `RBX_` attributes skipped 480 |
| Fingerprint, live venue | `7080 instances hash=962894825 skipped=0 unencoded=0` |
| Fingerprint, restored copy | `7080 instances hash=292266118 skipped=0 unencoded=0` |
| `diff` | 50 instances differ |
| Part counts, live and restored | the same: 6 `VehicleSeat`, 18 `Weld`, 0 `WeldConstraint`, 97 `UIGradient`, 18 `CarWeld`, 1056 `MeshPart`, 18 unanchored parts |
| `RBX_AI_GENERATED` | 120 parts in the live venue, 0 in the copy (the restore skips the attribute, as designed) |
| Bumper rink | 6 cars. Each has a `VehicleSeat` named `Seat`, 3 `CarWeld` and `PrimaryPart` = `Puck` |
| Scratch copy | deleted. `Workspace.VenueRestored` does not exist. The live venue still has 7080 descendants |

### The drift

- **What differs:** `CollisionFidelity` on 50 of 1056 `MeshPart` parts. The live value is `Box`. The restored value is `Default`. No other property differs. I compared 19 properties of every part by path (`Size`, `CFrame`, `Color`, `Material`, `MeshId`, `TextureID` and others). Missing parts: 0.
- **Weld float step (LB3 minor): not seen.** The 18 unanchored car parts have the same `CFrame` in both copies. The `Weld` values (`C0`, `C1`) are equal. No anchoring change is necessary.
- **Cause:** the restore builds each mesh with `AssetService:CreateMeshPartAsync` (1056 of 1056 meshes) and then assigns `CollisionFidelity` before the part has a parent. The value does not stay. A test on a restored part showed that an assignment after the part has a parent works (`Default` changed to `Box`).
- **Effect:** a restored venue has Default collision on 50 meshes (listed by `diff`) instead of Box. This is a small physics and performance change. It is not a loss of parts.
- **Fix, not done (it is outside this task):** in `scripts/studio/venue-backup.luau`, set `CollisionFidelity` in the second pass, after the part has a parent. Then the two fingerprints match. Until then, a restore gives a different fingerprint by this one property.
- **Same-name siblings:** the fingerprint compares references by path, so a swap between same-name siblings is not seen. Accepted by LB3. I did not test it.
- **LB3 note correction:** the 6 `VehicleSeat` hid 18 `CarWeld`, not 6. The live venue has 18 `CarWeld`. The restore keeps all 18.

Timing: one call that did classes, export, restore and two hashes ran past the MCP time-out. The export had already arrived. Run the steps in separate calls (export, restore, hash).

## 2. Final backup

- File: `backups/venue-2026-11-23-213715.json` (2.9 MB). Format `venue-export-1`, 7080 records, `skipped` none, `unencoded` 0.
- Its stored fingerprint equals the live venue: `7080 instances hash=962894825 skipped=0 unencoded=0`.
- The venue did not change between the export and the end of this run. The fingerprint was the same again after step 3.
- `backups/` is in `.gitignore`. Git tracks the earlier backups, so I added the file with `git add -f`. Commit: e3a007d.

## 3. JoystickJetpack (card 6aeacd1a)

Result: fixed in `ServerStorage.Assets.Cosmetics.JoystickJetpack`. The change is in the open Studio place only. It is not saved.

- **Change:** I removed the `WeldConstraint`. A `Weld` named `GlowWeld` joins `Handle` (Part0) to `Glow` (Part1) with `C0` = the old offset (0, -0.855, 0). The `Weld` sits under `Glow`.
- **Finding that changes the card text:** the first try, a `Weld` under `Handle`, did not work. The engine removes every weld under `Handle` when it equips an accessory (`Humanoid:AddAccessory`). A `Weld` under `Glow` stays and holds. A `WeldConstraint` under `Glow` does not hold.
  - Distance from `Glow` to `Handle` on a rig:
    - `Weld` under `Handle`: 57.7 studs.
    - `Weld` under `Glow`: 0.86 studs.
    - `Weld` under the Accessory: 0.86 studs.
    - `WeldConstraint` under `Glow`: 59.15 studs.
- **Hat audit** (`scripts/studio/hat-audit.luau`, Server datamodel of a playtest, run before and after):

| Run | Hats | Worst hat | Back items measured | Worst back item | Over 1.49 | Jetpack |
| --- | --- | --- | --- | --- | --- | --- |
| Before (weld under `Handle`) | 49 | 1.15 | 38 | 40.48 | `JoystickJetpack` | 40.478, Glow 59.98 studs from `Handle` |
| After (weld under `Glow`) | 49 | 1.15 | 38 | 1.421 | none | 1.170, Glow 0.86 studs from `Handle` |

Hat limit 1.40: none over. Back item limit 1.49: none over.

## State and next steps

- Ready for `save_place`. Venue fingerprint: `7080 instances hash=962894825 skipped=0 unencoded=0`. The saved place must include the jetpack change, because it is not in git. Daniel decides the save and the publish.
- Backup run is not complete for `ServerStorage`: the backup covers only `Workspace.Venue`. The jetpack fix is in `ServerStorage.Assets`.
- Files held: none, released. Studio lock released. Receiver stopped. I stopped the playtest.
- Outstanding items (not written to Trello):
  1. Restore `CollisionFidelity` after the part has a parent in `venue-backup.luau` (a tool fix, small).
  2. Record in `docs/studio-gotchas.md` or the cosmetic notes: a multi-part accessory must hold its welds under a non-Handle part.
  3. Close G8 in `docs/launch-checklist.md` after Daniel saves the place and notes the version history. I did not edit the checklist.
