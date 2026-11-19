# Verification rerun: R-0026 annex, R-0044 bumper cars, R-0051 commons (wave 1118-rerun)

Verifier `verifier-1118-rerun`, 2026-11-18, git HEAD `ee82817` (includes 3cd07e0, 3bc4a7c, 445360a, c9cd78b). Studio place "The Mog Arcade", saved version 662 before, **665 after** my save (see Stretch 1; I did not publish). No computer-use input, no `user_mouse_input` / `user_keyboard_input`, Studio at BelowNormal, the lock taken for each of 6 stretches (none passed 5 minutes except the first rehearsal run by 8 seconds, see below). Nothing pushed. No game code, Config or spec was changed.

**Studio was brought to HEAD by a script push, not a Rojo accept.** The first sync check said `7 differ` (client/PrizeShimmerDriver, server/BumperCarService, server/BumperRinkDress, shared/BumperRules, shared/Config, shared/PrizeShimmer, shared/WestWingPlan); Rojo was not running. I stopped and asked the PO, who answered "push": those 7 files went from git HEAD through the receiver's `/src/<path>` route into the open place (nothing else touched), and the next check said `0 differ (268 scripts)`. Every later restore and final check also said `0 differ`.

Evidence: `docs/reviews/1118-rerun-verify/` (`stretch1-sync-padinsets.txt`, `rehearsal.txt`, `bumper-creep-race.txt`, `spectator-sparks.txt`, `motion/`). The PNGs were opened (strip, sheet, crop sheet, frame 1).

## Result

| Requirement | Result | Ledger |
|---|---|---|
| R-0026 annex | Engine rows pass again (world 22 of 22 including `budgets` 36 of 36, `reachability` 110 of 110, `west_sealed`, `old_names`, `sky_door_open`, `contract`; stations; consoles). The three budget rows the last run left open now pass. **Not verified**: "published equals git" (nothing published since 662; Daniel's publish, Backlog 300), Daniel's walk (Backlog 282). | stays `built` |
| R-0044 bumper cars | Probe fix confirmed in the engine; idle release by position only confirmed; console clean. **Not verified**: the `bumper_bounce` rehearsal row still FAILS in the stations phase (finding 1), car-to-car spectator sparks not seen (finding 2), the safety net's occupied branch not exercised and a sitter in a free bay is never released (finding 3), real keyboard/gamepad/touch, the bump sound (stand-in), two real players, Daniel's look. | stays `built` |
| R-0051 commons | 15.0 fps strip recorded after 3cd07e0. Common is a little more visible than before but still the faintest; whether it reads is a PO and Daniel call (Backlog 298). Flash-safety source still not cited; specs unchanged. | stays `built` |

## Method

- **Offline first:** `scripts/check.sh --summary` 221,101 checks, 0 failed, 169 spec files. `bumperrules` 20,140, `bumpernoreward` 2,636, `bumperrink` 836, `prizeshimmer` 26,240, `wheel` 1,235, `economy` 411, `bumpercars` (scenario) 408: 0 failed.
- **Stretch 1 (Edit, about 1 minute):** sync check, the 7-script push, re-check `0 differ`; `scripts/studio/pad-insets-folder.luau` ("created the empty Folder Workspace.Venue.Arcade.PadInsets"; venue fingerprint 7079:895125479 -> 7080:1928315745, parts 4556 and stations 64 unchanged); `save_place` ("Saved to Roblox", version 665; it is a save, not a publish); venue backup `backups/venue-2026-11-18-200744.json` (6959 instances, hash 261628037; `hash` mode right after gave the same). Evidence `stretch1-sync-padinsets.txt`.
- **Stretches 2 and 3 (rehearsal):** run `2026-11-19-030806` (prepare, boot, world, client_world, stations, mog_start, aura_checks, aura_return; stopped at the 5-minute limit, 5 min 8 s) and run `2026-11-19-031347` (prepare, boot, a fresh-playtest bounce, mog_start, aura_return, tournament_start, tournament_wait, server_console, client_console). The playtest cannot post its parts (HTTP not configured), so rows are copied from the phase answers into `rehearsal.txt`. Both runs ended with `restore` 3 of 3 and `0 differ`.
- **Stretch 4:** the creep and the unseat race (below). **Stretch 5:** the playtest rig motion suite (`reports/2026-11-18/2026-11-18-202024/report.md`, copied to `motion/rig-motion-report.md`; 24 calls, about 3 of 5 minutes of the rig clock). **Stretch 6:** spectator sparks.

## Rehearsal table (the two runs together)

| Row | Result | Numbers |
|---|---|---|
| prepare, boot | ok, ok | sync equal the repo; live Venue 7080:1928315745; 64 stations, 94 of 94 seats, 24 regulars |
| world (22 rows) | 22 of 22 ok | `contract`, `budgets` "36 budgets within limits", `reachability` all 110, `west_sealed`, `old_names` (230 texts), `sky_door_open`, regulars rows |
| **budgets numbers** (Edit, the kit's `Budgets.evaluate`, 36 rows, all ok) | ok | `padinsets_parts` 0 (max 30), `streamed_spawn_r96` 38,422 (baseline 38,422, cap 250,000), `streamed_showlounge_r160` 195,408 (baseline 195,408), `streamed_skyfloor_r160` 223,498, `venue_parts` 4,556, `venue_guis` 111 |
| client_world | 8 of 8 ok | assets 345, perf worst p95 18.9 ms |
| stations | 13 of 14 | the 10 station types, `bumper_prompts`, `bumper_avatar`, `bumper_park` ok; **`bumper_bounce` FAIL** |
| mog_start, aura_checks, aura_return | ok | ring 62 of 70 parts, 2 lights, 0 guis; back 0.0 studs, 0 stand-ins, 0 rings held |
| **mog_beats** | **not filed** | the Client call timed out three times (two runs); not covered |
| tournament_start, tournament_wait | ok | 3 matches, 3 decided, champion after 26 s, +10 Flex |
| **console** | server 2 of 2 ok, client 1 of 1 ok | each "0 errors and 1 warnings, all on the allowlist (1 line)" after a mog battle and a tournament; no Mog `ContentId` warning |
| restore | 3 of 3 ok (both runs) | place unchanged, Config layout redesign, scripts equal the repo |

## R-0044 checks

| Check | Result | Detail | Evidence |
|---|---|---|---|
| `bumper_bounce` probe fix (445360a) | **row still FAILS**, probe fault gone | By hand through `DevCommands ("bumper","bounce")`: 8 of 9 runs reversed 0.00 to 0.05 s after contact (contact 0.1833 s, reversal 0.185 to 0.234 s), both cars upright (UpVector.Y 0.997 to 0.9997), speed cap 12.0 held. In a fresh playtest the first two bounces (before any stations phase) both passed (reversed at 0.200 and 0.233 s). The FIRST bounce after the stations phase had no contact (endA 12, endB -12) in the phase's own run and in my run 1 (2 of 2); a rebuild of car 3 does not cause it | `rehearsal.txt` |
| 61 s creep, position only (3bc4a7c) | **pass** | car 3 under a steady fake throttle 0.05 and steer 0.5 crept 1.73 studs; seat clear at t = 60.2 s, notice `idle`, car home, driver on the deck | `bumper-creep-race.txt` |
| quick-unseat race, safety net never parks an occupied car | **not shown** | the 5 s net never fired (the normal glide parked in 3.6 s); no "was still returning" warning. Leads in finding 3 | `bumper-creep-race.txt` |
| spectator sparks, two server-owned cars and one watching client | car-car **not seen**; rail seen | 3 head-on bounces: 0 `Touched` events on any puck on the client, 0 `BumperSparks` parts; a server-owned car sent at the rail made a `BumperSparks` part (1) | `spectator-sparks.txt` |

## R-0051 commons (motion at 15 fps after 3cd07e0)

Recorded 8.08 s at 750x381 (iPhone 17 Pro landscape, Wheels list open): 121 frames, **15.0 fps**, longest gap 0.077 s (`motion/shimmer-commons-750.strip.png`, `.sheet.png`, `chips-750-basic.png`: the Basic wheel's four chips, 24 frames every 0.33 s, 3x).

- **Rare (blue robot chip): reads.** A white plus at the chip's top-right appears and fades; clear in about 10 of 24 crop frames.
- **Common (grey cloud chip): better, still faint.** The plus is larger than in the last run (peak 0.5, 25 percent bigger) and is the same shape as the other tiers, but it sits on a pale chip: faint to clear in about 14 of 24 crop frames, a crisp plus in only 2 to 3 (t 0.00, 0.33, 4.67 s). In frame 1 at 1x (opened) the plus on the cloud chip can be seen if you look for it; in the strip's thumbnails it cannot. So "every prize tile shimmers" holds for all tiers in code and in the crops; whether Common is *noticeable* is the PO and Daniel's call, together with their own look (Backlog 298).
- Epic and Legendary stars read clearly in the same strip. Odds, costs and payouts: `wheel` and `economy` unchanged.
- Not re-run: the overlap audit (it passed at three sizes last run and 3cd07e0 changes only star size) and the 604x744 window; flash-safety source not cited.

## Findings (nothing fixed; the PO routes each)

| # | Req | What was seen | Where |
|---|---|---|---|
| 1 | R-0044 | `bumper_bounce` still fails right after the stations phase: the first bounce shows no contact (cars at endA 12, endB -12, speed 12). Fresh playtest and every later hand run pass. Cause unknown; the phases that run before it (`bumper_prompts`, `bumper_avatar`, `bumper_park`) leave something behind (a car's network owner or a leftover weld are leads). | `rehearsal.txt`, `tests/adapters/rehearsal.luau:274-289` |
| 2 | R-0044 | Car-to-car spectator sparks depend on `Touched` (`BumperDrive.luau:177-217`), which a client does not get for cars it does not simulate (0 events in 3 head-on bounces); only the rail path (position based) made sparks. Needs a real two-client test; the fix is probably the position check the rail path already uses. | `spectator-sparks.txt` |
| 3 | R-0044 | A player seated in a bay whose state is `free` is never released (idle and strikes run only for `taken`; the `VehicleSeat` has `Disabled = false`). In my test a server `Seat:Sit` mid-glide dragged the car 10 studs and left the sitter parked inside it 12+ s; the safety net's occupied branch was not exercised. Whether a real avatar can touch-sit past the keep-out was not tried. | `bumper-creep-race.txt` |
| 4 | process | `mog_beats` (Client) times out; no row can be filed. Previous runs never reached it. | `rehearsal.txt` |
| 5 | process | The first rehearsal stretch ran 5 min 8 s (the mog phases are long); the console and tournament rows needed a second prepare run. | `rehearsal.txt` |

## Outstanding items (for the PO to log as Backlog cards)

- Daniel publishes the place so published equals git, then `compare-hashes.py` 0 differ (R-0026 AC15; Backlog 300). The open place is saved as version 665 with the 7 scripts at HEAD and the PadInsets folder.
- Daniel's walk of the annex (Backlog 282) and his look at the spin menu motion (Backlog 298); decide whether the Common star at peak 0.5 is enough.
- `bumper_bounce` first-run-after-stations no-contact (finding 1): investigate and fix the leftover state, or move the row ahead of the other bumper rows.
- Spectator car-car sparks: make them position based (finding 2) and test with two real clients (Test tab).
- Sitter in a free bay (finding 3): release or block it, and a spec for it; cover the net's occupied branch in the engine if it can be forced.
- `mog_beats` times out from the Client call (finding 4): run it in its own stretch right after `mog_start`, or give it a shorter wait.
- Real keyboard, gamepad and touch input, the X, B and Exit-button presses, the audible bump sound (stand-in), two real players: a human on the Test tab.
- Flash-safety source for R-0051 (policy note non-final).

## Hand-off

- Done: sync put right by script push, PadInsets created, place saved (665), venue backup, rehearsal rows (two runs), the creep and unseat race, a 15 fps strip of the Wheels list, spectator probe.
- Unverified: see the Result table; no requirement reached `verified`.
- Files held: `docs/product/ledger.json` (notes only) and `docs/reviews/1118-rerun-verify*`; released after the commit.
- Next session needs: this file, `docs/reviews/1118-rerun-verify/rehearsal.txt`, the findings table.
- Outstanding items: the list above.
