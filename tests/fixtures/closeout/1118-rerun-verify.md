<!-- Fixture for scripts/po/closeout-drafts.py selftest: sections copied verbatim from docs/reviews/1118-rerun-verify.md (2026-11-19); Method and evidence tables left out. -->

# Verification rerun: R-0026 annex, R-0044 bumper cars, R-0051 commons (wave 1118-rerun)

## Result

| Requirement | Result | Ledger |
|---|---|---|
| R-0026 annex | Engine rows pass again (world 22 of 22 including `budgets` 36 of 36, `reachability` 110 of 110, `west_sealed`, `old_names`, `sky_door_open`, `contract`; stations; consoles). The three budget rows the last run left open now pass. **Not verified**: "published equals git" (nothing published since 662; Daniel's publish, Backlog 300), Daniel's walk (Backlog 282). | stays `built` |
| R-0044 bumper cars | Probe fix confirmed in the engine; idle release by position only confirmed; console clean. **Not verified**: the `bumper_bounce` rehearsal row still FAILS in the stations phase (finding 1), car-to-car spectator sparks not seen (finding 2), the safety net's occupied branch not exercised and a sitter in a free bay is never released (finding 3), real keyboard/gamepad/touch, the bump sound (stand-in), two real players, Daniel's look. | stays `built` |
| R-0051 commons | 15.0 fps strip recorded after 3cd07e0. Common is a little more visible than before but still the faintest; whether it reads is a PO and Daniel call (Backlog 298). Flash-safety source still not cited; specs unchanged. | stays `built` |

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
