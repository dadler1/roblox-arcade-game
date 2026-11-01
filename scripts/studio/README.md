# Studio helpers

Used from a Claude session with the Studio MCP (`execute_luau`, `start_stop_play`). Playtests run the scripts as they are in the Edit datamodel when play starts, so Studio must hold the same code as the repo.

| File | Use |
| --- | --- |
| `studio-hashes.luau` | Run in the Edit datamodel; lists a hash per script |
| `compare-hashes.py` | Compares that list with `src/`; prints the scripts that differ |
| `push-scripts.py` | Pushes changed files into Studio when Rojo is down |
| `venue-fingerprint.luau` | Run in the Edit datamodel; read-only count and hash of `Workspace.Venue` for backup checks |
| `measure-ui.luau` | Run in the Client datamodel during a playtest; measures buttons, text, overlaps |

## Backing up the venue and the place
The venue exists only in the saved place, not in git. Saving a file from Studio needs a person (the Studio MCP can't write files), so Daniel does the Studio steps; Claude can run the rest.
1. In Studio (not playing): note the venue fingerprint by running `venue-fingerprint.luau` with `execute_luau` (Edit). Example result: `1918 parts=1600 stations=29 hash=1877479528` (the live venue on 2026-11-01).
2. Venue only: select `Workspace.Venue` in the Explorer, right-click, **Save to File...**, keep `.rbxm`.
3. Whole place: **File > Save to File As...**, keep `.rbxl`. Then **File > Save to Roblox** only if the place itself should change; a backup never needs publishing.
4. File both: `scripts/backup-place.sh venue <Venue.rbxm>` and `scripts/backup-place.sh place <Arcade Cafe.rbxl>`. They land in `backups/` (git-ignored) with a timestamp; the newest 10 of each are kept. Copy `backups/` to a second drive or cloud folder now and then.
5. Roblox also keeps cloud version history for the place: Creator Hub > Experience > Places > the place's `...` menu > **Version History**, where an old version can be reverted.

Restore test: open a copy of the `.rbxl` (or **Insert from File...** the `.rbxm` into an empty baseplate), run `venue-fingerprint.luau` again and compare it with step 1. Equal fingerprints mean the backup holds the whole venue. To restore into the live place, insert the `.rbxm`, delete the broken `Workspace.Venue` first, then save; do this on a copy of the place first.

## Before you trust a playtest: sync check
1. `list_roblox_studios` (a restart gives a new `studio_id`).
2. Is Rojo running? `tasklist | grep -i rojo`. If not: `rojo serve` in the background; the plugin needs a manual Connect click.
3. Run `studio-hashes.luau` with `execute_luau` (Edit), save the output to a file, then `python scripts/studio/compare-hashes.py <file>`. Expect `0 differ`.
4. If scripts differ and Rojo can't be reconnected, `python scripts/studio/push-scripts.py` (background, with `--seconds 300`), run the snippet it prints with `execute_luau` (Edit), then repeat step 3.

## Measuring UI on devices
1. In the Edit datamodel: `StudioDeviceSimulatorService`: find the device by name in `GetDeviceListAsync()` / `GetDeviceInfoAsync(id).Name`, `SetDeviceAsync(id)`, wait 0.4 s, then `SetOrientationAsync(...)` (orientation only works after a device is set and only on phones and tablets).
   - Phone landscape: "iPhone 17 Pro", `LandscapeLeft`, viewport 750x381.
   - Phone portrait: same device, `Portrait`, viewport 401x778.
   - Tablet: "iPad Pro M5 (13in)", viewport 1375x1032.
2. Start the playtest (setters fail while playing).
3. Server datamodel: `game.ServerStorage.DevCommands:Invoke("seat", "RunEscape_1")` (or open a menu from the Client datamodel), wait for the screen.
4. Client datamodel: run `measure-ui.luau`. Take at most one screenshot per device class.
5. Stop the playtest, then `StopSimulationAsync()` and reset the orientation to `LandscapeLeft`.

## Known console noise
- `ContentId: rbxassetid://203785492 failed due to: Asset type does not match requested type` (about 3 times per start) comes from the Rojo Studio plugin, not the place: its bundled `Sounds.Notification` id is a sound requested as an image. Nothing in the place references it (scanned all properties, attributes and script sources). Ignore it; it may go away with a newer Rojo plugin.
