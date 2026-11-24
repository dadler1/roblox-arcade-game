# LB3 build: venue backup encoders

Owner: `lb3-backup-enc`. Requirement: launch scope row LB3, gate G8 (cards 6afe339c and 6afcd345). Status: built, not verified. Files: `scripts/studio/venue-backup.luau` and `scripts/studio/README.md`.

## What changed
1. The export now saves `VehicleSeat`, `Weld`, `WeldConstraint` and `UIGradient`.
2. The export writes an instance reference as `["I", <record id>]`. A first pass gives each instance its id. The restore sets references in a second pass. This covers `Weld.Part0`, `Weld.Part1`, `WeldConstraint` and `Model.PrimaryPart`.
3. The export writes `CustomPhysicalProperties` for parts. The bumper car `Puck` needs it. The export skips nil values.
4. The restore skips each attribute that starts with `RBX_`. It counts them. Any other attribute that fails to set counts as one failure, and the restore goes on.
5. The fingerprint ignores `RBX_` attributes and compares a reference by the path of its target.
6. The restore message adds `references set: N of M` and `reserved RBX_ attributes skipped: K`.

## The uncommitted diff that was already there
The 85 added and 9 removed lines were StyLua formatting only: long property lists split one name to a line, and `if (Content :: any) then` became `if Content :: any then`. No behaviour changed. I kept it and committed it with my change.

## What the 2026-11-18 backup holds
File: `backups/venue-2026-11-18-200744.json`, 6959 records. Skipped in the file: 6 `VehicleSeat`, 97 `UIGradient`, 12 `Weld` (115 instances). The 6 `VehicleSeat` hid 6 more `CarWeld` children, so about 121 instances were lost. The 6959 records use these classes: Folder, Part, WedgePart, Model, MeshPart, SurfaceGui, Frame, UICorner, TextLabel, UIStroke, Seat, Decal, PointLight, ProximityPrompt, UIPadding, SpotLight, SurfaceAppearance, SurfaceLight, SpawnLocation. The encoder handles all of them. The file shows 120 parts with the four `RBX_AI_*` attributes.

## Classes the encoder still lacks
The backup file shows no other missing class. A class inside a skipped class stays hidden, so a new export can show more. `src/` can put these into the venue. The encoder has no entry for them: `Beam`, `Trail`, `Animation`, `Animator`, `AlignPosition`, `AlignOrientation`, `LinearVelocity`, `Tool`, `Camera`, `WorldModel`, `BindableEvent`. The game builds most of them at run time, so they are not in the saved venue.

A `"classes"` run in Studio is the proof. Also not saved: `Model` properties other than `PrimaryPart` (for example `WorldPivot`), and `Seat` and `VehicleSeat` run-time state.

## My own checks
- `stylua --check` on the file passes.
- `luau-lsp analyze` on the file reports no error (the file is not in `scripts/check.sh` scope, so I ran it by hand).
- I read the code against `BumperRinkDress.buildCar` (the `VehicleSeat` and `Weld` properties) and the JSON (class counts).
- No offline Lune test. The file needs `game`, `HttpService` and `Instance`, so no pure helper can run in Lune.

## Unverified
- The round trip on a scratch copy and the hash and diff match (wave LS7). Steps are in `scripts/studio/README.md`.
- A restored `Weld` can move an unanchored part by a float step when the restore sets `Part0`. Then the fingerprint shows a `CFrame` difference. LS7 will show it.
- `"classes"` and `"diff"` were not run in Studio.
- Siblings with the same name make a reference path ambiguous in the fingerprint.

## Hand-off
- Done: one commit (hash in the chat report). Encoders for `VehicleSeat`, `Weld`, `WeldConstraint`, `UIGradient`, references, `CustomPhysicalProperties`. `RBX_` guard in the restore. README steps.
- Unverified: the whole round trip, the match of the two fingerprints, and the 6 rink cars after restore. Closing check: the README "Round trip on a scratch copy" steps, wave LS7, on a copy of the place.
- Files held: none, released.
- Next session needs: the README section "Changes of 2026-11-23" in `scripts/studio/README.md`, `scripts/studio/venue-backup.luau` and this note.
- Outstanding items, all without a card (I did not write to Trello):
  1. "LS7: round trip on a scratch copy with the new encoders". A Studio session does it.
  2. "Backup: add `Beam`, `Trail`, `Model.WorldPivot` if a `classes` run shows them".
  3. "Make a fresh venue backup after LS7". All earlier backups lack the rink.

## Verdict
Ready to approve for the code. Needs the LS7 Studio run before the requirement can be `verified`.
1. Make a new export once LS7 passes. The old files lack the rink cars.
2. Old fingerprints do not match the new code.
3. The restore no longer stops on `RBX_AI_GENERATED`.
