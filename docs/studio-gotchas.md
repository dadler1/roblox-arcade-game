# Studio notes (moved from CLAUDE.md)

Also see `scripts/studio/README.md` (sync check, device simulator, the four-call UI check).

## Testing in Studio (Roblox Studio MCP)

- **Run offline checks first.** Run `scripts/check.sh` before anything in Studio; use Studio only for what needs the engine (UI, physics, playtests).
- **Dev commands:** during a playtest, call `game.ServerStorage.DevCommands:Invoke(...)`, e.g. `("tickets", 500)`, `("seat", "SnackDrop_1")`, `("stand")`, `("teleport", "SnackBar")` or `("state")`. `("pool", amount, dayOffset, games)` sets your shared arcade pool without paying tickets: `("pool", 90)` fills it (the Earned today card shows Mastery), `("pool", 20, 0, "Snake")` uses Snake's full-rate share (its next payout is half rate), `("pool", 90, -1)` is yesterday's pool (the next payout starts a new day). A casual aura battle (`("mog", "win")`) is played in a private ring thousands of studs east of the venue (`Workspace.AuraRooms`, built on first use) while a stand-in idles in `Workspace.AuraStandIns`; `("aura", "state")` (JSON), `("aura", "where")` and `("aura", "budget")` read it, and the Studio camera will show empty space if you look at the arcade from the ring. If a playtest ever leaves you in a ring, `("stand")` does not help: wait 3 s (the sweep sends you home) or reset your character.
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

## Filmstrip timing facts (measured 2026-11-14)

Used by `scripts/studio/filmstrip.luau` and `filmstrip-sheet.mjs`; the procedure is in `docs/testing.md`, "Filmstrips".
- **`screen_capture` works during a playtest** (the game camera, the whole 3D view and the HUD) and returns a JPG the size of the Studio viewport (1566x753 here). The result names the file on disk: `source: ...\tool-results\mcp-Roblox_Studio-blob-<epochMs>-<id>.jpg`; the number is the capture time in epoch milliseconds (the same clock as `DateTime.now().UnixTimestampMillis` in Studio). The picture is about **0.58 s older** than that stamp.
- **Capture rate: one frame per 0.5 to 1.1 s, mean 0.84 s** (two runs of 10 frames; an idle burst of 4 gave 0.41 to 0.67 s; calls sent together in one message still run one after the other). Plan 0.8 s between frames, 12 frames per beat at most. The first frame of a beat is at least 0.7 s after it started.
- **`execute_luau` and `screen_capture` do not overlap.** Captures sent in the same message as a long (yielding) `execute_luau` waited behind it and 3 of 4 timed out; the one that ran came after the script ended. A recorder that must run while screenshots are taken therefore runs in a thread started with `task.spawn` (the thread keeps running after the `execute_luau` call returns) and keeps its result in an instance, such as a client-side `StringValue` under `ReplicatedStorage`, which a later `execute_luau` in the same datamodel reads. Two captures out of six timed out in the first message after a recorder started once (0 of 23 in the three later runs): send a frame or two more than you need.
- **Trace sampling:** `task.wait(0.1)` in the recorder gives 0.110 s per sample (longest gap 0.12 s, also while screenshots were being taken). A 9 s recording is 83 samples.
- **Two calls in a row are about 1.3 s apart** (recorder start, then the dev command that starts the beat): the beat starts at about t = 1.3 s on the trace clock.
- **`AbsolutePosition` leaves out the top-bar inset** (58 to 61 px) for a ScreenGui with `IgnoreGuiInset = false`: a window at `y = 147` is at about `y = 208` in the screenshot.
- **A stopped playtest loses the recorder** (its thread and its `StringValue` live in the playtest's Client datamodel).

## Motion capture timing facts (measured 2026-11-17, rig phase P1)

Used by `scripts/studio/motion.luau`, `scripts/rig/motion-collect.py` and `scripts/studio/motion-sheet.mjs`; the procedure is in `docs/testing.md`, "Motion capture".
- **`CaptureService:CaptureScreenshot(callback)` works in a playtest Client** (`execute_luau`, datamodel Client) and returns the game view (3D scene and every ScreenGui) as an `rbxtemp://N` content id. One call at a time: 23 frames in 3.1 s, 133 ms each (7.5 frames a second). Requests sent without waiting for the one before (one every 0.05 to 0.06 s) overlap: 48 frames in 3.1 s and 76 in 4.95 s, **15 frames a second**, gaps 31 to 76 ms.
- **A script cannot read the picture.** `AssetService:CreateEditableImageAsync(Content.fromUri(id))` fails with "cannot currently create editable image from temporary texture id", so there is no EditableImage route. The engine writes each capture as a PNG (about 465 KB at 626x744) to `%LOCALAPPDATA%\Roblox\tmp-capture-storage\wob-<Studio pid><6-digit counter>`; the counter follows the id by a constant offset inside one session (ids 234 to 256 were files 94 to 116). The recorder keeps the ids and the completion times, the host copies the files (`/motion/finish`, `motion-collect.py`), and checks the newest N files are one contiguous run. A `screen_capture` or another capture during the recording breaks the run: the collector refuses it (the ids are not contiguous).
- **Lag:** the picture is 0.11 s older than the moment the callback runs (an on-screen clock in four frames, constant to 0.01 s). The older `screen_capture` MCP route is 0.58 s late and 1.2 frames a second.
- **A file's modification time equals the callback time** (to the millisecond), so the collector takes each frame's time from the file.
- **The local server with 2 to 4 players cannot be started from the MCP** (spike, 2026-11-17): `start_stop_play` has only `is_start`, `StudioTestService` has `ExecutePlayModeAsync`, `ExecuteRunModeAsync`, `EndTest` and `GetTestArgs` and nothing for clients, and the Test tab's Local Server needs a click (computer-use input is not allowed). `Players:CreateLocalPlayer` exists in Edit; it was not tried (it is not a second client). So the L5 layer is the L2 fakes (many players) plus one real client (`docs/testing.md`, L5).
