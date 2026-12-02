# Studio helpers

Used from a Claude session with the Studio MCP (`execute_luau`, `start_stop_play`). Playtests run the scripts as they are in the Edit datamodel when play starts, so Studio must hold the same code as the repo.

| File | Use |
| --- | --- |
| `studio-hashes.luau` | Run in the Edit datamodel; lists a hash per script |
| `compare-hashes.py` | Compares that list with `src/`; prints the scripts that differ |
| `push-scripts.py` | Pushes changed files into Studio when Rojo is down |
| `sync-to-head.py` | A verifier's first Studio step when Rojo is down: reads the `studio-hashes.luau` output, lists the scripts that differ from git HEAD and, with `--apply`, checks the receiver's `/src/<path>` route and prints the Luau push snippet (see "Before you trust a playtest") |
| `published-sync.py` | Sync check for the PUBLISHED place, with no Studio: runs `studio-hashes.luau` through the Open Cloud Luau Execution API and compares the result with `src/` (see "Published-place sync check"). Needs `ROBLOX_OPEN_CLOUD_KEY`. `python scripts/studio/published-sync.py selftest` checks it offline |
| `venue-fingerprint.luau` | Run in the Edit datamodel; read-only count and hash of `Workspace.Venue` for backup checks |
| `measure-ui.luau` | Run in the Client datamodel during a playtest; measures buttons, text, overlaps |
| `filmstrip.luau` | Run in the Client datamodel during a playtest, MODE `start` / `read` / `stop`: a text trace of one motion beat (camera, avatar tracks, sounds, ScreenGuis, named UI elements) sampled every 0.1 s in a background thread, to read next to `screen_capture` frames. Procedure and measured rates: `docs/testing.md`, "Filmstrips" |
| `filmstrip-sheet.mjs` | `node scripts/studio/filmstrip-sheet.mjs <frames-dir> <trace.txt> <out.png>`: a PNG contact sheet (at most 12 frames, each labelled with the trace state at its time, and a timeline) from the screenshots and the trace. Node and Chrome only |
| `motion.luau` | Run in the Client datamodel during a playtest, MODE `start` / `read` / `stop`: real frames of the game view at about 15 a second (`CaptureService:CaptureScreenshot` requests that overlap), for a set time. It records the completion time and content id of each frame; `python scripts/rig/motion-collect.py <run> <beat> "<header>"` (or the receiver's `/motion/finish`) copies the engine's PNGs to `reports/<date>/<run>/motion/<beat>/`. Procedure and numbers: `docs/testing.md`, "Motion capture" |
| `motion-sheet.mjs` | `node scripts/studio/motion-sheet.mjs <motion-dir> <out-prefix>` writes `<prefix>.strip.png` (every frame, ten to a row) and `<prefix>.sheet.png` (12 large frames, optional filmstrip trace); `--selftest` checks the layout maths. Node and Chrome only |
| `../rig/` | The playtest rig (R-0054): `sync-check.luau` (the sync check in one Edit call), `motion-collect.py`, later `run.py` and its README |
| `overlap-audit.luau` | Run in the Client datamodel during a playtest with a screen open: overlaps, clipped and off-screen elements, text overflow and the style checks (tap size, contrast, default look, fonts, palette, unlabelled buttons) for one screen state. Install snippet in its header |
| `doors-glass.luau` | Run in the Edit datamodel (MODE `apply`, `check`, `remove`): dresses the saved `Workspace.Venue` with the doorway frames and signs (`DoorwayDress`) and the glass look and trim (`GlassDress`), the same code a rebuild runs with `Config.Venue.DressDoorways` and `DressGlass` on (2026-11-03) |
| `venue-backup.luau` | Run in the Edit datamodel; exports `Workspace.Venue` as JSON to `backups/`, restores it, fingerprints it |
| `backup-receiver.py` | Localhost server that files those exports (start it first) |
| `prizehall-check.luau` | Run in the Edit datamodel after `venue-v2.luau` built `Workspace.VenueV2` (VR5): part, light and SurfaceGui counts, the wheel's names and prompt, the claw slots (and a claw / soon text search), colliders and every mesh's measured size |
| `sign-areas.luau` | Run in the Edit datamodel after `venue-v2.luau` built `Workspace.VenueV2` (signs follow-up): flood-fills each generated mesh's own blank sign area from its sign plate's centre and prints its size as fractions of the shell (what `SignStyle.Areas` holds). Re-run when a template is re-rolled |
| `arcade-floor.luau` | Run in the Edit datamodel (MODE "apply" or "check"): applies the 2026-11-03 Arcade floor pass to the saved `Workspace.Venue` through `ArcadeDress.dressFloor` (13 floor pockets, 110 LED dashes, gold chevrons), makes the reserved slots invisible markers and deletes their `Lit_*` insets, and moves the lobby's floor trim apart. Safe to run again; reports built against planned parts |
| `sound-check.luau` | Run in the Client datamodel during a playtest (MODE `audition`, `groups`, `results`, `claw`, `menus`, `read`; paste the file as the code): the sound pack check (R-0080). `audition` plays the 10 new sounds for Daniel; `groups` checks `SoundService.Mix` and the routing; the other modes log every Sound the beat makes and `read` checks the order, the 0.6 ceiling and that no `ClawMotor` is left. Card pack: `docs/cards/sound-pack.md` |
| `pad-insets-folder.luau` | Run in the Edit datamodel: creates the empty `Workspace.Venue.Arcade.PadInsets` folder the saved place lacks (the `padinsets_parts` budget row and the Prize Hall read it; `VenueV2.buildSlots` makes it on a fresh build). Safe to run again |
| `arcade-empty-audit.luau` | Run in the Edit datamodel, read-only: grid-samples the Arcade rooms and reports the floor that is 12 or more studs from every prop (per room, and the biggest clumps). `loadstring(src)(FAR, CELL)` |
| `aisle-overlap-check.luau` | Run in the Edit datamodel, read-only: samples a grid round every corner of the ring path and every aisle junction and counts points under two or more of the aisle pieces (0 since the 2026-11-03 mitred rebuild). The aisle parts do not answer spatial queries, so it works from their size or `Tri` attribute |
| `floor-overlap-audit.luau` | Run in the Edit datamodel, read-only: coplanar (z-fighting) and stacked-plate pairs among the venue's flat floor parts, same-colour overlaps listed apart, orphan rectangles. `loadstring(src)("VenueRestored")` audits a restored backup |
| `roof-audit.luau` | Run in the Edit datamodel, read-only: ray grid up from the floor (cells under no roof), wall tops against the roof (open wall joints), roof steps between zones, and head-height rays for open sky. `loadstring(src)("cells,walls,steps,sky", "Venue")`; the second argument audits a restored copy (`"VenueRestored"`). It reads a fresh `VenueLayout` and puts `CanQuery` back. 2026-11-03 after the full roof: 0, 0, 0, 0 (`docs/reviews/full-roof-audit.md`) |
| `roof-apply.luau` | Run in the Edit datamodel (MODE `apply` or `check`): replaces every `Ceiling_*`, `RoofHeader_*` and `RoofStep_*` part of `Workspace.Venue.Shell` by what `VenueV2.rebuildRoof` (Shared/RoofPlan) makes today. The new roof is built apart first. Safe to run again; save and publish the place afterwards |
| `racer-driver.luau` | Run in the Client datamodel during a playtest (MODE `start`, `read`, `stop`, `plan`; paste the file as the code): a Mountain Racers driver bot for a finish check. It plans a clean run from the race's seed with the real `Sim`, then sends it through the real `MatchInput` remote, paced inside the server's one-second window. The server decides the finish and the payout. Studio only (`RunService:IsStudio()`), nothing in `src/`. Arm it BEFORE the player sits down. Spec: `tests/specs/racerdriver.spec.luau` |
| `studio-lock.py` | The Studio lock: `status`, `acquire <owner> <purpose>`, `release <owner>`. Only one session or agent uses Studio at a time; take the lock first. State is `.studio.lock` in the repo root (git-ignored); a lock older than 2 hours counts as free |

## Automatic venue backup (no clicks)
Claude can back up and restore the venue without Daniel saving anything. Studio can't write files, so a script in Studio sends the venue as JSON to a tiny localhost server that files it in `backups/` (git-ignored, newest 10 kept). One-time setup: Studio must be connected as an MCP server and `HttpService.HttpEnabled` on (it is in this place).
1. Start the receiver in the background: `python scripts/studio/backup-receiver.py` (it exits with an error if another copy is already running on port 34891).
2. Back up: `execute_luau` (Edit) with
   `local HttpService = game:GetService("HttpService")`
   `return loadstring(HttpService:GetAsync("http://127.0.0.1:34891/script/venue-backup.luau"))("export")`
   It answers with the file name, the instance count and a fingerprint.
3. Check a backup: `"restore"` rebuilds the newest one as `Workspace.VenueRestored` beside the live venue (replacing nothing); `"hash"` and `"hash", "VenueRestored"` must give the same fingerprint, `"diff"` lists any differences. Delete `Workspace.VenueRestored` afterwards. To bring a backup back for real: restore it, delete or rename `Workspace.Venue`, move the restored children under a Folder named `Venue`, then save the place.
4. `"classes"` lists the classes in the venue and any this script can't save. Properties saved are listed at the top of `venue-backup.luau`; a venue with other classes needs them added first. The export file also names the skipped classes (`skipped` in the JSON) and the count of values it could not encode (`unencoded`).
Tested 2026-11-01: export, restore and fingerprint match exactly (2144 instances, 0 failures, 0 differences). Not covered: scripts in `ServerScriptService` and the rest of the place (those are in git); lighting and terrain (rebuilt by `Venue.build()`); a full restore into a brand-new place.

### Changes of 2026-11-23 (LB3, cards 6afe339c and 6afcd345): offline only, not yet run in Studio
- **New classes.** The export now saves `VehicleSeat`, `Weld`, `WeldConstraint` and `UIGradient`. Before this change the backup `backups/venue-2026-11-18-200744.json` skipped 6 `VehicleSeat`, 12 `Weld` and 97 `UIGradient` (115 instances). The 6 `VehicleSeat` hid their 6 `CarWeld` children. So the bumper rink cars were missing.
- **Instance references.** `Weld.Part0`, `Weld.Part1`, `WeldConstraint.Part0` and `.Part1` and `Model.PrimaryPart` are saved as `["I", <record id>]`. The restore sets them in a second pass, after all instances exist. A target outside the venue counts as `unencoded`. The bumper cars need both (`CarWeld`, and `PrimaryPart` = `Puck`).
- **Physics.** `CustomPhysicalProperties` is saved for parts (the car `Puck` uses density, friction and elasticity). An unset value (nil) is left out.
- **`RBX_` attributes.** The Studio assistant puts `RBX_AI_GENERATED`, `RBX_AI_GENERATION_ID`, `RBX_AI_GENERATION_TYPE` and `RBX_AI_MODEL_FLOW` on 120 parts each. A script cannot set them ("CoreScript permission required"), and this stopped every restore. The export still keeps them in the JSON. The restore skips each attribute that starts with `RBX_` and counts it in its message. The fingerprint ignores them. Any other attribute that fails to set now counts as one failure, and the restore goes on.
- **Fingerprint.** The numbers in the old reports (for example `6959` and hash `261628037`) do not match the new code, because new classes and properties are in. Make a new export and use its fingerprint. A reference is compared by the path of its target.
- **Restore message.** It now adds `references set: N of M` and `reserved RBX_ attributes skipped: K`. `N` must equal `M`.

Round trip on a scratch copy (a Studio session does this, not the venue itself):
1. Take the Studio lock. Open a copy of the place, not the live one. Start `python scripts/studio/backup-receiver.py`.
2. Export: `execute_luau` (Edit) with `"export"`. Note the instance count, `skipped` (must be 0 or only classes you accept) and `unencoded` (must be 0).
3. Restore: `"restore"`. Read the message: `0 failed`, `mesh failures: 0`, `references set: N of N`.
4. Compare: `"hash"` and `"hash", "VenueRestored"` must give the same fingerprint. If they differ, run `"diff"`.
5. Check the rink: `Workspace.VenueRestored` must hold 6 cars, each with a `VehicleSeat` named `Seat`, three `CarWeld` and `PrimaryPart` = `Puck`.
6. Delete `Workspace.VenueRestored`. Release the lock.

### Change of 2026-11-24 (nice-tools): `CollisionFidelity` in the second pass, not yet run in Studio
- **Fault (LS7, `docs/reviews/launch-ls7-backup.md`, "The drift"):** the restore set `CollisionFidelity` before the part had a parent. The engine dropped the value on 50 of 1056 `MeshPart` (live `Box`, restored `Default`). The fingerprints differed by this one property.
- **Change:** the restore now keeps each `CollisionFidelity` value apart. It sets the value after `VenueRestored` is in `Workspace`, reads it back, and counts each value that did not stay as one failure.
- **Restore message:** it now adds `CollisionFidelity set: N of M (records: R)`. `N`, `M` and `R` must be equal.
- **Round trip step 3 and 4 change:** `0 failed` now also covers this pass, and `"hash"` against `"hash", "VenueRestored"` must now give the same fingerprint. A Studio session must prove this. The encoder has no Lune coverage (it needs the engine), so no spec exists.

Not yet proved (wave LS7): the whole round trip above. A restored `Weld` can move an unanchored part by a tiny amount when its `Part0` is set, so the fingerprint can differ on a `CFrame` even when the structure is right. Two siblings with the same name make a reference path ambiguous: the fingerprint would not notice a swap.

## Backing up the venue and the place
The venue exists only in the saved place, not in git. Saving a file from Studio needs a person (the Studio MCP can't write files), so Daniel does the Studio steps; Claude can run the rest.
1. In Studio (not playing): note the venue fingerprint by running `venue-fingerprint.luau` with `execute_luau` (Edit). Example result: `1918 parts=1600 stations=29 hash=1877479528` (the live venue on 2026-11-01).
2. Venue only: select `Workspace.Venue` in the Explorer, right-click, **Save to File...**, keep `.rbxm`.
3. Whole place: **File > Save to File As...**, keep `.rbxl`. Then **File > Save to Roblox** only if the place itself should change; a backup never needs publishing.
4. File both: `scripts/backup-place.sh venue <Venue.rbxm>` and `scripts/backup-place.sh place <Arcade Cafe.rbxl>`. They land in `backups/` (git-ignored) with a timestamp; the newest 10 of each are kept. Copy `backups/` to a second drive or cloud folder now and then.
5. Roblox also keeps cloud version history for the place: Creator Hub > Experience > Places > the place's `...` menu > **Version History**, where an old version can be reverted.

Restore test: open a copy of the `.rbxl` (or **Insert from File...** the `.rbxm` into an empty baseplate), run `venue-fingerprint.luau` again and compare it with step 1. Equal fingerprints mean the backup holds the whole venue. To restore into the live place, insert the `.rbxm`, delete the broken `Workspace.Venue` first, then save; do this on a copy of the place first.

## A UI check in four calls (keep Studio stretches short; each call costs a pass over the whole session context)
1. `python scripts/studio/studio-lock.py acquire <owner> --wait 600 "<purpose>"` (one blocking call; never a polling loop), then `list_roblox_studios`.
2. One `execute_luau` (Edit): set the device and orientation (see "Measuring UI on devices"), then `start_stop_play` to start.
3. One `execute_luau` (Server) that does everything to reach the screen: `DevCommands:Invoke("resetProfile")`, `("tickets", n)`, `("menu", "<name>")`, a `task.wait`; in the same message call `screen_capture` for it, and run an `execute_luau` (Client) that returns the measured centres and rects as one string. Prefer the numbers; take one screenshot per state, not one per tweak.
4. Stop the playtest, `StopSimulationAsync()`, `studio-lock.py release <owner>`.
Do all code edits first and restart the playtest once to verify; do not restart per edit. Hold the lock for one stretch of at most 5 minutes.

## Published-place sync check (no Studio)

Use it when a live bug needs the answer to one question: does the published place run the code that is in git? Roblox Studio is not needed.

1. Make an Open Cloud API key in Creator Hub with the permission Luau Execution (write) for the experience. Put it in the environment variable `ROBLOX_OPEN_CLOUD_KEY`. Never write the key in a file, a chat or a report.
2. Find the Universe ID of the experience in Creator Hub. The default place id is 138310403112781.
3. Run `python scripts/studio/published-sync.py --universe <universeId>`. Add `--save hashes.txt` to keep the hash list.
4. Read the answer. Exit 0 and `0 differ` mean the published place matches git. Exit 1 lists each script that differs. Exit 2 means the check could not run, and the message says why (no key, HTTP error, task failed, timeout).
5. If scripts differ, ask Daniel to publish from a Studio that holds the current Rojo sync. Run the check again after the publish.

Status: the script and its offline self-test are done. The live proof run is not done. It waits for card 228 (the key). The request shapes follow the Roblox documentation and are not yet proved against the live service. The first live run must confirm the task path, the `state` words and the `output.results` list. Fix `create_task` and `read_task` in the script if the service answers in another shape.

## Before you trust a playtest: sync check
1. `list_roblox_studios` (a restart gives a new `studio_id`).
2. Is Rojo running? `tasklist | grep -i rojo`. If not: `rojo serve` in the background; the plugin needs a manual Connect click.
3. Run `studio-hashes.luau` with `execute_luau` (Edit), save the output to a file, then `python scripts/studio/compare-hashes.py <file>`. Expect `0 differ`.
4. **Verifier standing rule (2026-11-19): `python scripts/studio/sync-to-head.py <hashes file>`** (a dry run: the scripts that differ from git HEAD and the commands to re-check), then, with the receiver running (`python scripts/studio/backup-receiver.py`), the same with `--apply`, which checks that `/src/<path>` serves HEAD's bytes and prints a Luau snippet; run it with `execute_luau` (Edit). The snippet checks each script's hash before it assigns `Source`, touches nothing else and prints `ok` per script; then repeat step 3 (expect `0 differ`) and say in the report that Studio was brought to HEAD by a script push. The script refuses (exit 2) when a script exists only in Studio or only in git, a line is not under `shared/`, `server/` or `client/` (a venue or part line), more than `--max` (default 12) scripts differ, or a working copy is not HEAD (the receiver serves the working tree): those need the PO. `python scripts/studio/sync-to-head.py selftest` checks it offline; only a verifier run proves the push into a real place. Nothing is saved or published.
5. If scripts differ and Rojo can't be reconnected, `python scripts/studio/push-scripts.py` (background, with `--seconds 300`), run the snippet it prints with `execute_luau` (Edit), then repeat step 3.

## Measuring UI on devices
1. In the Edit datamodel: `StudioDeviceSimulatorService`: find the device by name in `GetDeviceListAsync()` / `GetDeviceInfoAsync(id).Name`, `SetDeviceAsync(id)`, wait 0.4 s, then `SetOrientationAsync(...)` (orientation only works after a device is set and only on phones and tablets).
   - Phone landscape: "iPhone 17 Pro", `LandscapeLeft`, viewport 750x381.
   - Phone portrait: same device, `Portrait`, viewport 401x778.
   - Tablet: "iPad Pro M5 (13in)", viewport 1375x1032.
2. Start the playtest (setters fail while playing).
3. Server datamodel: `game.ServerStorage.DevCommands:Invoke("seat", "RunEscape_1")` (or open a menu from the Client datamodel), wait for the screen.
4. Client datamodel: run `measure-ui.luau` and `overlap-audit.luau` (once per playtest, install its kit from the Server datamodel with the snippet in its header; the report receiver `python tools/rbxtest/python/report-receiver.py` must run). Do it for every state of every screen. Take at most one screenshot per device class.
5. Stop the playtest, then `StopSimulationAsync()` and reset the orientation to `LandscapeLeft`.

## Known console noise
- `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (about 3 times per start) comes from the Rojo Studio plugin, not the place: its bundled `Sounds.Notification` id is a sound requested as an image. Nothing in the place references it (scanned all properties, attributes and script sources). Ignore it; it may go away with a newer Rojo plugin.
