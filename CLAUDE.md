# Board Game Hangout — notes for Claude

A Roblox social hangout: a large arcade venue with board games, arcade
cabinets, a snack bar and prize wheels. Code is Luau in `src/`, synced into
Studio by Rojo. The Studio place is "Arcade Cafe" (placeId 138310403112781).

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

## Skills

Project skills live in `.claude/skills/` (see `SOURCES.md` there for where each came from). Roblox's own `rbx-*` skills load through the Studio MCP `skill` tool. Use the skill that fits the task:

| Task | Skills |
| --- | --- |
| Wheel prizes and cosmetics | `cosmetic-catalog` |
| Save data, purchases, exploits | `roblox-datastore-persistence`, `roblox-security-economy` |
| Publishing and release | `roblox-release-operations`, `roblox-publishing-discovery`, `roblox-policy-compliance` |
| Any UI: screens, HUD, shop, wheel, toasts | `hangout-ui-style` first, then `roblox-ui` and `game-ui-ux` for layout, `roblox-game-ux` for flow and onboarding, `roblox-ui-implementation` for building, and `rbx-device-simulator-lua` to check phone, tablet and desktop |
| Rewards, payouts, wheels, streaks, daily goals, shop offers | `player-motivation` first, then `roblox-economy-balancing`, `roblox-retention-monetization`, `roblox-quest-progression-systems`, `roblox-social-systems`, and `roblox-policy-compliance` for anything random or paid |
| Feel and juice: hits, wins, reward moments, sound | `game-feel`, `roblox-animation-audio-feedback`, `audio-design` |
| Venue layout and new areas | `roblox-world-level-design`, `level-design` |
| 3D assets | Custom meshes come from the 3D modeler agent (`C:\Users\danie\dev\agents\3d-modeler`, `/new-model board-game-hangout …`). `roblox-asset-pipeline` covers Creator Store assets and imports. |
| Engine and API facts, monetization APIs, Studio MCP limits | `roblox-dev-skill` (read its routing table); code review uses the `roblox-dev` plugin's `roblox-reviewer` agent, if it's installed |
| Measuring and tuning | `rbx-instrument-analytics`, `rbx-configs-experimentation`; for performance, `rbx-perf-profiling` and `rbx-scene-analysis` |
| Playtesting | `roblox-playtest-qa`, `roblox-mobile-playtest` |

**This repo's rules win over a skill's rules:**
- **File headers:** files start with `--!nonstrict`, not the `--!strict` that `roblox-dev-skill` requires. Match the surrounding style.
- **UI is built in code** with `UI.make`. Rojo doesn't sync `StarterGui`, so don't author UI as Instances in Studio as `roblox-ui` suggests. Follow its layout and quality rules in code.
- **UI briefs go in the Trello card,** not in `design/features/…/design.md`. `hangout-ui-style` is the global `design/DESIGN.md`.
- **Planning and tracking** use the Trello workflow below. Ignore references to `roblox-to-issues`, `roblox-triage`, `ROADMAP.md` and `roblox-liveops-roadmap`.
- **Skills that are referenced but not installed:**
  - for `roblox-performance-optimization`, use `rbx-perf-profiling` and `roblox-dev-skill`
  - for `roblox-analytics-instrumentation`, use `rbx-instrument-analytics`
  - for `roblox-debugging-bugfix`, use `rbx-debug`
  - ignore `roblox-community-ops` and `roblox-growth-marketing`
- **Tunable values** still go in `Config`. `roblox-dev-skill`'s knowledge-update routine only runs when the user asks.

## Workflow

**Sources of truth:**
- `docs/design.md`: the living design doc. Update it when a decision changes.
- `docs/review-*.md`: the latest review backlog, written as ready-to-paste cards.
- the Trello board: the work in flight

**Subagents** live in `.claude/agents/`. Run them with the Agent tool. Verification agents can run in parallel.

**Model and effort.** Each agent file sets a default `model` and `effort` in its frontmatter. Override it per card when the Agent call is made:
- **Opus, high** for `code-reviewer` on cards that touch save data, receipts or Robux purchases (`DataService`, `ShopService`, `ProcessReceipt`).
- **Haiku, low** for mechanical work such as copying specs to Trello or moving files.
- Agents write long output to a file and return a short summary, so it doesn't fill the main session's context.

| Agent | Runs when | Output |
| --- | --- | --- |
| `game-designer` | Before building anything new: turns a request or finding into a card spec | A card spec, plus `docs/design.md` updates |
| `economy-analyst` | Before and after any change to payouts, caps, boosts, wheels, refunds, snack prices or products | An economy report from the simulator |
| `code-reviewer` | Every card, before In Review | Review table plus the `scripts/check.sh` result |
| `ui-reviewer` | Cards that touch UI | Issues by device, checked against `hangout-ui-style` |
| `playtester` | Player-facing cards, plus a first-session pass each sprint | Pass/fail by acceptance criterion, timings, bugs |

**The loop:**
1. **Discover.** Take findings from a periodic review (`docs/review-<date>.md`), playtests and, after launch, analytics. Each finding becomes a Backlog card with an area label: Rewards, Economy, UI, Art, Social, Onboarding, Tech/Data or Launch.
2. **Design.** `game-designer` writes the card spec, using the card template in its agent file.
   - Economy cards also get an `economy-analyst` report.
   - Art needs become 3D modeler briefs (`/new-model board-game-hangout …`) or follow `cosmetic-catalog`.
   - Daniel approves before the card moves to Current Sprint.
   - Only write to Trello when Daniel asks.
3. **Build.** Use "let's roll" (below) in the main session, following Conventions and Skills.
4. **Verify,** in parallel:
   - `code-reviewer` on every card
   - `ui-reviewer` when the card touches UI
   - `economy-analyst` when it touches the economy
   - `playtester` when it's player-facing

   Fix what they find, then put their summaries in the card comment. A project hook (`.claude/settings.json` → `scripts/hooks/check-before-commit.sh`) runs `scripts/check.sh` before every `git commit` and blocks the commit if it fails.
5. **Ship.** Before publishing, run `roblox-release-operations` and `roblox-policy-compliance`.
6. **Measure.** `rbx-instrument-analytics` events and `rbx-configs-experimentation` feed the next Discover.

**Economy guard:** `tests/specs/economy.spec.luau` prints the simulator report on every check run. The fair-first targets are warnings until the rebalance card lands. After that, set `ENFORCE_FAIR_FIRST = true` so they fail the checks.

## Trello sprint workflow ("let's roll")

The board is "Roblox Agile Sprint Board" in the Roblox Arcade Game workspace:
Backlog → Current Sprint → In Progress → In Review → Done. When the user says
**"let's roll"**:

1. Read every card in **Current Sprint**.
2. Ask follow-up questions, batched, before building. Flag anything that conflicts with the design doc, copies an existing game or brand, or breaks the ticket economy.
3. Rewrite each card with a summary, decisions, acceptance criteria, How to test, and the original request quoted at the bottom.
4. For each card: move it to In Progress, build, run checks, test in Studio, commit.
5. Comment on each card (what changed, what was tested, what wasn't), then move it to **In Review**. Never move cards to Done.
