# settings-panel: roblox-dev:roblox-reviewer audit (a464c64, 4888833)

No Critical or High findings. The server checks every SaveSettings payload, and old saves load safely.

1. Low. `src/server/SettingsService.luau:92-95` with `src/server/DataService.luau:527`: `PlayerRemoving` deletes `state[player]`, but a SaveSettings call that runs in the next 0.5 s makes it again and nothing deletes it. Fix: in `onSave`, return when `player.Parent == nil`, or keep a `left[player]` set.
2. Low. `src/client/PlayerSettings.luau:68-72` and `126`: a change sent before the server loaded the profile is dropped (`SettingsService.luau:55`), and the first push puts the saved value back. Fix: `queueSend` waits for `isReady` and keeps `unsent` until then.
3. Low. `src/client/PlayerSettings.luau:135`: the `State.changed` connection stays connected after `isReady`. Fix: disconnect it after the first successful load.

Clean: SettingsRules validation (non-table, unknown keys, key count, NaN and infinity, clamp, camera whitelist), RemoteGuard 4/s burst 8, write at most every 0.5 s, ProfileSchema sanitizes on load, client connections removed on Destroying.
Not checked: the Hide aura row fires `MogSetting`; the server check is in `MogService`.
