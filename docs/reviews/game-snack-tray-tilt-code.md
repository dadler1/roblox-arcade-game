## Code review: game-snack-tray-tilt (review)
Lane: game + UI · Risk: normal · Trends brief: current (review by 2026-12-31). No trend changed the checks.
Quality lessons applied: none touch this diff beyond the interaction rule (the scenario fires arcadeInput, payout and leave paths).

**Verdict** - ready for the code side, with 1 Minor. Not reviewed: art and Studio criteria (L3/L4).

**Checks** - `scripts/check.sh --summary` fails, but not because of this card. Failing: gamekit.spec, towerstack.spec, towerstack.scenario and type errors in TowerStack files (another agent's TowerStack work is missing Config/GameCopy keys). traytilt.spec (8916 checks) and snacktray.scenario (53 checks) pass. StyLua is clean on the 6 new files.

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | src/client/Games/SnackTray.luau:200-210 with src/server/Games/SnackTray.luau:122 | The server drops a tilt sent before `startAt`, but the client sets `sentDir` and sends it anyway. | A player holds a pad through the 3 s intro. The client thinks tilt = 1, the server has 0, and no resend happens until release. The snacks rubber-band at the first frame. | Resend `sentDir` once when `startAt` passes (reset `sentDir = 0` at start), or accept the tilt before `startAt` and apply it. |
| Minor | tests/ (check.sh) | Suite red from TowerStack, so the commit hook will block the pack. | Commit hook runs the whole tree. | Wait for the TowerStack agent, then commit this card by path. |

**Focus checks (all fine)**
- Server authority: `Sim.setTilt` accepts only -1, 0, 1 (rejects NaN, strings, other numbers) and only player 1 or 2. The server uses the roster index, never a client-sent index. Clients send `{dir}` only. Fits, falls, clears and lives are server-only. Pack and unpack check type, length and NaN.
- Idle gate: `arcadeInput` returns true only for a change to -1 or 1. A release, a repeat, a pre-start tilt and a dead round return false. StationService counts true returns into `station.inputs`, and `payCoopSeat` uses `CoopRules.hasInput`.
- Practice: seat 2 is refused when `practice`; the helper steers axis 2 on the server only. Pay comes from `payCoopPractice` (half, CoopPractice key), with no pair record.
- Payout (StationService "trays" branch): `recordPair` runs only with two players. The leaver gets 0 and "forfeit". The stayer is paid for the trays served. It uses `payCoopSeat` and `TicketService`, so tickets go through `DataService.addTickets`. The max is MaxTrays (20) x 1 = 20 per seat, with CoopSteps and the pool taper applied.
- Round end: over, MaxTrays, idle (45 s) and MaxSeconds (600 s) all call `finish`. `finish` is idempotent, `destroy` and `finish` disconnect Heartbeat, and the step loop checks `alive` after a finish. dt is capped at 0.1, so at most 3 steps a frame.
- Determinism: Park-Miller products stay under 2^53, with no math.random, os.clock or pairs order in the Sim. The tray is rebuilt from (seed, tray). The client only calls `Sim.move` and never decides a fit or a fall. The server calls `Sim.step` at a fixed Step. Client and server need not match exactly, because server frames replace the client's snack positions every 1/15 s.
- Client cleanup: RenderStepped and all input connections are disconnected in `destroy`. The `alive` flag guards the loop. A malformed frame changes nothing.
- Repo rules: `--!nonstrict`, tabs, tunables in `Config.SnackTray` and `Config.Payouts.SnackTray`, pure logic in `Shared/Sim`, specs exist. No brand names. Registered in StationService.GameModules, Main.client, GameRegistry, `Config.GameNames`, `SeatsRequired` and `CoopPractice.Games`.

**Acceptance criteria** - the card pack criteria were not itemised in this pass. The code paths above (server decides fits, falls and payout; practice half pay; leaver 0; idle gate) are met and covered by snacktray.scenario. Visual, shell, pad-size and phone-landscape criteria: needs Studio.

**Missing or untestable criteria** - the pre-start held-pad case (Minor above) has no spec.

**Risk checks** - Risk normal; not run.

**Missing tests** - none required; add a scenario row for "tilt before startAt is refused" if the Minor is fixed.

**Test plan** - section exists at docs/cards/game-snack-tray-tilt.md:34.
| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| traytilt.spec | L1 | yes | yes (8916 checks) |
| snacktray.scenario | L2 | yes | yes (53 checks) |
| check.sh (L0) | L0 | yes | no, TowerStack files only |

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Studio view of the tray screen (pads, edges, 750x381) | needs the engine | docs/cards/game-snack-tray-tilt.md | measure-ui.luau and the rehearsal |
| Table placement `addSnackTrayTables` and sign look | Venue edit, Studio only | docs/cards/game-snack-tray-tilt.md | L3 rehearsal `stations_register` |
