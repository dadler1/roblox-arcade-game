# Cloud run report: bumper cars P1 + P2 (R-0044)
Branch `claude/amazing-pascal-dlujto`, pushed; main untouched. Ledger, Trello, Dev Pulse, the place and the card pack are not edited; no requirement is set to `verified`.

## Commits (each one green on `scripts/check.sh`)
- `a6b7fed` P1: `BumperRules`, `BumperRinkPlan`, `Config.BumperCars` (one additive block, no payout/ticket/aura key, exit key X), the `bumperRink` Room in `ZoneAesthetics` + `docs/venue-aesthetic-map.md`, specs `bumperrules`, `bumperrink`, `bumpernoreward`, `zoneaesthetics`.
- `73ca317` P2: `BumperCarService`, `Main.server` start, DevCommands `bumper` (audit JSON, `drive n`), L2 `bumpercars.scenario`, 4 mutations, fake-kit additions (VehicleSeat, network owner, vehicle PrimaryPart in Model:PivotTo, Clone keeps Instance refs).
- `10ef06a` review fixes (M1 seat checked 1 s after Sit, M2 only Workspace cars/posts wired, loop pcall, ownership-failure set-down, `stop()` cleanup, new mutation).
- Last commit: this report + the review report.

## Review
`docs/reviews/bumper-cars-p1p2-code.md`: pass 1 fix-first (no Blocker, 2 Major), both fixed; pass 2 ready, no new Blocker or Major. Open Minors: idle jiggle can hold a car, a rammed victim can take strikes, stranger/avatar sweep band y -3..+40 may catch a mezzanine, no notice on an ownership failure, no test for the loop pcall or stop/start.

## Design notes
- No Net remote: the set-down notice is an attribute (`BumperNotice` = "idle" or "strikes") on the Player; the car carries `BumperDriver`. P4 client must read both.
- Cars park inside the rail at each bay; the post with the Drive prompt and the exit spot are on the deck. The venue must tag cars `BumperCar` and posts `BumperBay` (attribute `Bay` 1..6), a car needs a `VehicleSeat` "Seat" and a part "Puck"; a `BumperCarTemplate` in ServerStorage rebuilds destroyed cars.
- Added `SitCheckSeconds = 1` to the Config block beyond the card's list. The WestWingPlan lane `SkyToStart` is listed as superseded (the retired tower's).

## Needs Studio (not done)
P0 (retire the tower, re-baseline budgets), P3 (rink and mesh build, `Venue.addBumperRink`, contract tags, budgets rows, rehearsal rows, backup), P4 (BumperDrive, HUD, Sfx `BumperBump` ID, LinearVelocity MaxForce, UI.keyCap, icons), P5 (4-device playtest). Engine facts to confirm in the rehearsal `bumper_prompts` row: seat timing after `Sit()`, `SetNetworkOwner` hand-off, `PivotTo` on a seated avatar, the avatar-sweep band.

## Skipped
Analytics metrics (rides, idle/strike share), card pack status/hand-off tables, AC10/AC14 to AC20 (Studio, UI, approval).

## Environment
`rokit` was missing: the five pinned tools were fetched from GitHub releases by hand. Selene could not generate its Roblox std over the proxy's TLS, so a patched selene build (local API dump) generated the gitignored `roblox.yml`; linting itself ran with the pinned selene. The commit trailer uses an ASCII `@` in the Co-Authored-By address.
