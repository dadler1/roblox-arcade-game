# Board Game Hangout — notes for Claude

A Roblox social hangout: a large arcade venue with board games, arcade
cabinets, a snack bar and prize wheels. Code is Luau in `src/`, synced into
Studio by Rojo. The Studio place is "Lawnmower RNG!" (placeId 138310403112781).

## Commands

```bash
scripts/check.sh          # type check + lint + format check + tests (run before every commit)
scripts/check.sh --fix    # same, but formats with StyLua first
lune run tests/run        # tests only; add a word to filter, e.g. `lune run tests/run snake`
rojo serve                # live sync to Studio (run in the background; user clicks Connect)
```

Tools come from `rokit.toml` (`rokit install`). They live in `~/.rokit/bin`;
add it to PATH in shell commands.

## Layout

| Path | In Studio | Contents |
| --- | --- | --- |
| `src/shared` | `ReplicatedStorage.Shared` | `Config` (every tunable number), `Catalog`, `Snacks`, `Net` (all remotes), `Rules/` (board games), `Sim/` (arcade physics/rules shared by client and server) |
| `src/server` | `ServerScriptService.Server` | `Main.server` (starts services), services, `Games/<GameType>.luau` (server side of each game), `Venue.luau` (builds the world), `DevCommands` |
| `src/client` | `StarterPlayer.StarterPlayerScripts.Client` | `Main.client` (HUD, results, routing), `GameShell`, `Games/<GameType>.luau` (screens), `Menus`, `UI` helpers, `Sfx`, `Sprint` |
| `tests/` | not synced | Lune test runner, loader shim and `specs/*.spec.luau` |

## How things fit together

- **Stations:** a station is a Model tagged `GameStation` with a `GameType` attribute and `Seat1`/`Seat2`. `StationService` handles sit prompts, starting matches, results and payouts.
- **Game modules:** every server game module has `new(ctx)`, `start`, `input`, `leave` and `destroy`, and optionally `arcadeInput`. `ctx` provides `send`, `frame` and `finish`.
- **Adding a game:** register it in `StationService.GameModules`, the client `GameUIs` table in `Main.client`, `Config` (`GameNames`, `SeatsRequired`, `Payouts`) and `HowToPlay`.
- **The server is the authority:** clients send inputs only.
  - **Turn-based games** go through `Games/TurnGame`.
  - **Arcade games** predict on the client with the same `Sim/` module the server runs.
  - **Snake and Snack Drop** run on the client; the server replays them from a seed to decide the payout.
- **Tickets:** all ticket changes go through `DataService.addTickets`. Payout math lives in `PayoutRules` and `TicketService`.
- **Venue:** the venue is saved in the place file, not git. `Venue.ensure()` builds it if it's missing and adds stations introduced later (see `addSnackDropCabinets`).
- **Internal names:** Bagel Tennis is still `SpellVolley` internally, so stations and saved data keep working.

## Conventions

- Files start with `--!nonstrict`. The type check must pass clean; strict mode produced mostly noise.
- Match the surrounding style: tabs, `UI.make` for UI, short header comment per file.
- Put tunable values in `Config`, never inline.
- Pure game logic goes in `src/shared` (Rules/Sim) or a pure server module, so Lune can test it. Add a spec for new logic.
- Sounds: use `Sfx.play(name)`; IDs live in `Sfx.luau` (Pro Sound Effects and Daily Sounds only — no random user uploads).
- No real brand names; games must be original (no recreations of specific existing games).
- One commit per ticket, imperative subject, with the Co-Authored-By line.

## Testing in Studio (Roblox Studio MCP)

- **Run offline checks first.** Run `scripts/check.sh` before anything in Studio; use Studio only for what needs the engine (UI, physics, playtests).
- **Dev commands:** during a playtest, call `game.ServerStorage.DevCommands:Invoke(...)`, e.g. `("tickets", 500)`, `("seat", "SnackDrop_1")`, `("stand")`, `("teleport", "SnackBar")` or `("state")`.
- **Prefer text checks.** Read properties with `execute_luau` instead of taking screenshots; screenshot only for visual review.
- **Playtests copy the edit scripts at start.** After syncing changes, stop and restart the playtest.
- **Plugin-context `require` caches modules.** For a fresh copy, clone the module (or the whole `Shared` folder) into a temp Folder before requiring it.
- **Mouse input uses GUI coordinates** (`AbsolutePosition`), not screenshot pixels.
- **Blank screenshots:** Studio stops drawing the 3D view when its window is minimized or hidden, so screenshots come back blank.
- **Rojo crashes when a synced folder is deleted.** Restart `rojo serve`, and ask the user to click Connect again.
- **Playtests use the real data store.**

## Trello sprint workflow ("let's roll")

The board is "Roblox Agile Sprint Board" in the Roblox Arcade Game workspace:
Backlog → Current Sprint → In Progress → In Review → Done. When the user says
**"let's roll"**:

1. Read every card in **Current Sprint**.
2. Ask follow-up questions, batched, before building. Flag anything that conflicts with the design doc, copies an existing game or brand, or breaks the ticket economy.
3. Rewrite each card with a summary, decisions, acceptance criteria, How to test, and the original request quoted at the bottom.
4. For each card: move it to In Progress, build, run checks, test in Studio, commit.
5. Comment on each card (what changed, what was tested, what wasn't), then move it to **In Review**. Never move cards to Done.
