# sc4 report: Studio checks of 4 new games (2026-12-01)

Setup: check.sh --summary passed (270760 checks, 0 failed). Studio synced (0 differ, 309 scripts). Phone landscape 750x381 (iPhone 17 Pro). Solo player, dev command `seat`. No commits, no venue change.

| Game | Check | Result | Evidence |
|---|---|---|---|
| All 4 | Stations exist in playtest (tag, GameType, Seat1/Seat2) | pass | 11 stations: MoleMallet x3 (Seat1 only, 1 seat), BottleSplash x2, SnackTray x3, TowerStack x3, all with Seat1 (and Seat2 where 2-seat) and a ProximityPrompt |
| All 4 | Saved place has no stations of these games | note | Edit-mode `Workspace.Venue` had 0 of them. `Venue.ensure()` adds them when the server starts (only in the playtest copy). The place file needs a save for them to persist |
| All 4 | Reachable, not clipped | pass | Only overlap: Bottle Splash back corner touches `Wall_SportsWest_24` (Body part, cosmetic). Seats at open floor |
| Mole Mallet | Game screen at 750x381 | pass | 12 active elements, none under 44 px, none off screen, no text under 15.5 px; screenshot ok |
| Bottle Splash | Game screen | pass | practice starts after the 20 s wait ("Starts in 11"); 5 active elements >= 44 px, none off screen. Cosmetic: "YOU" and "P2" labels sit on the field's bottom edge |
| Snack Tray | Game screen | pass | 5 active elements >= 44 px, pads LEFT/RIGHT about 72 px, none off screen |
| Snack Tray | Seat 2 turned view | not verified | A lone player in practice gets role 1 (SIDES) whatever the seat; seat 2 role needs 2 clients (L5). Logic covered by `traytilt.spec` |
| Tower Stack | Game screen | pass | 4 active elements >= 44 px (DROP pad), none off screen |
| Tower Stack | Long name header | n/a | The screen shows no player name by design ("nothing names a person") |
| All 4 | Sfx names | pass | BrickPop, Point, WallBounce, Collect, LevelUp, Stun all exist in `Sfx.luau` IDS. Actual audio not heard (no ears) |
| All 4 | Console | pass | No errors or warnings from these games. Known noise only: `ContentId rbxassetid://203785492 ... Asset type does not match` x3 |

## Open items (not fixed)
1. Snack Tray seat 2 (ENDS, turned tray) needs a 2-client check.
2. Bottle Splash: "YOU" / "P2" labels touch the field bottom edge; cabinet back corner pokes the west wall.
3. Cabinet sign text for "Bottle Splash" wraps over 2 lines and looks cramped (screenshot).
4. Two-player flows (pairing, results, name headers elsewhere) untested.
5. Place needs a save/publish so the new stations are in the saved venue (Venue.ensure builds them at runtime anyway).
