# Studio notes (moved from CLAUDE.md)

Also see `scripts/studio/README.md` (sync check, device simulator, the four-call UI check).

## Testing in Studio (Roblox Studio MCP)

- **Run offline checks first.** Run `scripts/check.sh` before anything in Studio; use Studio only for what needs the engine (UI, physics, playtests).
- **Dev commands:** during a playtest, call `game.ServerStorage.DevCommands:Invoke(...)`, e.g. `("tickets", 500)`, `("seat", "SnackDrop_1")`, `("stand")`, `("teleport", "SnackBar")` or `("state")`. A casual aura battle (`("mog", "win")`) is played in a private ring thousands of studs east of the venue (`Workspace.AuraRooms`, built on first use) while a stand-in idles in `Workspace.AuraStandIns`; `("aura", "state")` (JSON), `("aura", "where")` and `("aura", "budget")` read it, and the Studio camera will show empty space if you look at the arcade from the ring. If a playtest ever leaves you in a ring, `("stand")` does not help: wait 3 s (the sweep sends you home) or reset your character.
- **Prefer text checks.** Read properties with `execute_luau` instead of taking screenshots; screenshot only for visual review.
- **Playtests copy the edit scripts at start.** After syncing changes, stop and restart the playtest.
- **Plugin-context `require` caches modules.** For a fresh copy, clone the module (or the whole `Shared` folder) into a temp Folder before requiring it.
- **Mouse input uses GUI coordinates** (`AbsolutePosition`), not screenshot pixels.
- **Blank screenshots:** Studio stops drawing the 3D view when its window is minimized or hidden, so screenshots come back blank.
- **Rojo crashes when a synced folder is deleted.** Restart `rojo serve`, and ask the user to click Connect again.
- **Playtests use the test data store.** In Studio `DataService` uses `PlayerData_studio` (`Config.Data.UseLiveStoreInStudio = false`), so granting tickets never touches the live save. `("resetProfile")` puts the test profile back to a new player. Never set the live flag for a normal playtest.

**Studio MCP gotchas** (learned in sprint 2):
- **Parameters:** every call takes `studio_id`. `execute_luau` also takes `datamodel_type` (`Edit`, `Client` or `Server`), `start_stop_play` takes `is_start`, `screen_capture` takes `capture_id`. The Edit datamodel is unavailable while playing.
- **`execute_luau` returns only its first return value.** Return one concatenated string. Attributes set from the Client datamodel are not visible on the Server one.
- **Never `require` `Shared.Net` from the server.** It destroys and recreates `ReplicatedStorage.Remotes`, so every later remote call hangs until the playtest restarts. Use `game.ReplicatedStorage.Remotes.<Name>` directly.
- **One Studio user at a time, across sessions.** Don't run a Studio-using subagent (`playtester`, `ui-reviewer`) while the main session, another agent or another session is in Studio, and don't run several in parallel. Take the lock before using Studio and release it after: `python scripts/studio/studio-lock.py acquire <owner> <purpose>` (exit 1 means someone holds it; `status` shows who; a lock older than 2 hours counts as free), then `release <owner>`. `status` also shows the purpose, the age and the queue; `acquire --wait N` joins the queue (first come, first served); a hold past 5 minutes is flagged OVERLONG, not killed, and the PO tells Daniel when one passes 15 minutes.
- **A Studio restart gives a new `studio_id` and ends `rojo serve`.** Before any playtest, run `list_roblox_studios`, check Rojo is running (`tasklist`) and run the sync check in `scripts/studio/README.md`. If Rojo is down, `scripts/studio/push-scripts.py` pushes changed files without it; Daniel clicks Connect again later.
- **Device simulator:** set the device first, then the orientation, both before entering play (setters fail in play). End with `StopSimulationAsync()`.
- **UI is only done when it has been measured on phone landscape (750x381, 323 usable height), phone portrait (401x778) and a tablet (1375x1032),** with `scripts/studio/measure-ui.luau`.

## Playtesting the redesigned venue before the cutover (VR8)

A normal playtest spawns in the OLD venue until the VR9 cutover. To walk the redesigned one without touching the place:
1. In Edit mode, set the place attribute `ReplicatedStorage.PreviewRedesign = true` (run `scripts/studio/preview-redesign.luau` with MODE "on", or set the attribute in the Properties panel > Attributes > add a boolean).
2. Press **Play**. The game reads the layout as `"redesign"` (Studio only), and `server/DevCommands` cuts `Workspace.VenueV2` over in the playtest copy as soon as you have joined (about 6 seconds, the console says `[DevCommands] preview of the redesigned venue: cutover: ...`), then gives you a fresh character at the new spawn and points the tournament and the regulars at the new world. The attract screens, the ceiling drift, the light shafts and the sound beds only run in this mode.
3. Stop the playtest: everything it did vanishes; the saved place is unchanged. The attribute can stay on (a published game is never in Studio, so it does nothing there), but turn it off (MODE "off", or delete the attribute) before the studio-rehearsal, which does its own cutover.
Notes: the playtest runs in Studio's day lighting until you stand inside the Arcade (the dark look follows the player); for the night look set `Lighting.ClockTime = 0` in the Client datamodel. Walk to the Lobby spawn first: that is the first impression.
