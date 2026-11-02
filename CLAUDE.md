# Board Game Hangout — notes for Claude

A Roblox social hangout: a large arcade venue with board games, arcade
cabinets, a snack bar and prize wheels. Code is Luau in `src/`, synced into
Studio by Rojo. The Studio place is "The Mog Arcade" (placeId 138310403112781).

## Commands

```bash
scripts/check.sh          # type check + lint + format check + tests (run before every commit)
scripts/check.sh --fix    # same, but formats with StyLua first
lune run tests/run        # tests only; add a word to filter, e.g. `lune run tests/run snake`
rojo serve                # live sync to Studio (run in the background; user clicks Connect)
```

Tools come from `rokit.toml` (`rokit install`). They live in `~/.rokit/bin`;
add it to PATH in shell commands.

## Testing

Test at the cheapest layer that can see the bug. `docs/testing.md` explains each layer, how to run it, how to add a test and the testability rules; every card pack has a Test plan (`tools/rbxtest/templates/test-plan.md`). `lune run tests/run` takes `--tag`, `--layer`, `--seed N` and a file-name filter; the suite must stay under 90 s.

| Layer | Runs in | Today |
| --- | --- | --- |
| L0 static | `scripts/check.sh` | yes (also types `tests/` and `tools/`) |
| L1 unit / data | Lune | yes |
| L2 server integration | Lune + fakes | yes (`tests/scenarios/`, `lune run tests/run --layer L2`) |
| L3 world and boot audit | Studio, one scripted run | the `studio-rehearsal` skill (about 16 calls, 4 minutes); `tests/adapters/`, `tools/rbxtest/studio/` |
| L4 player simulation, devices | Studio | partly (`measure-ui.luau`) |
| L5 multi-client | Studio Test tab | not yet |
| L6 release smoke | `docs/launch-checklist.md` | manual |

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
- **Backups:** the venue is not in git. After any session that changed it, Claude exports `Workspace.Venue` to `backups/` as JSON (start `scripts/studio/backup-receiver.py`, then run `venue-backup.luau` with `execute_luau`; steps in `scripts/studio/README.md`) and checks the fingerprint. Daniel still saves the place (.rbxl) or `Workspace.Venue` (.rbxm) from Studio and files them with `scripts/backup-place.sh` now and then. Claude can't save or publish the place; ask him.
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
- **Playtests use the test data store.** In Studio `DataService` uses `PlayerData_studio` (`Config.Data.UseLiveStoreInStudio = false`), so granting tickets never touches the live save. `("resetProfile")` puts the test profile back to a new player. Never set the live flag for a normal playtest.

**Studio MCP gotchas** (learned in sprint 2):
- **Parameters:** every call takes `studio_id`. `execute_luau` also takes `datamodel_type` (`Edit`, `Client` or `Server`), `start_stop_play` takes `is_start`, `screen_capture` takes `capture_id`. The Edit datamodel is unavailable while playing.
- **`execute_luau` returns only its first return value.** Return one concatenated string. Attributes set from the Client datamodel are not visible on the Server one.
- **Never `require` `Shared.Net` from the server.** It destroys and recreates `ReplicatedStorage.Remotes`, so every later remote call hangs until the playtest restarts. Use `game.ReplicatedStorage.Remotes.<Name>` directly.
- **One Studio user at a time, across sessions.** Don't run a Studio-using subagent (`playtester`, `ui-reviewer`) while the main session, another agent or another session is in Studio, and don't run several in parallel. Take the lock before using Studio and release it after: `python scripts/studio/studio-lock.py acquire <owner> <purpose>` (exit 1 means someone holds it; `status` shows who; a lock older than 2 hours counts as free), then `release <owner>`.
- **A Studio restart gives a new `studio_id` and ends `rojo serve`.** Before any playtest, run `list_roblox_studios`, check Rojo is running (`tasklist`) and run the sync check in `scripts/studio/README.md`. If Rojo is down, `scripts/studio/push-scripts.py` pushes changed files without it; Daniel clicks Connect again later.
- **Device simulator:** set the device first, then the orientation, both before entering play (setters fail in play). End with `StopSimulationAsync()`.
- **UI is only done when it has been measured on phone landscape (750x381, 323 usable height), phone portrait (401x778) and a tablet (1375x1032),** with `scripts/studio/measure-ui.luau`.

## Git, scripts and Trello (token and time savers)

- **Commits:** one card, one commit, made before the next card starts. Stage by path (`git add <files>`), never `git add -A`; cards share `Config.luau`, spec files and `Icons.luau`, so check `git status` first. The commit hook runs `scripts/check.sh` on the whole working tree, not the index. If a blocked commit shows no reason, run `scripts/check.sh --summary`.
- **Scripts:** write multi-line Python or Luau with the Write tool (scratchpad) and run it. Bash heredocs with quotes break. In Python open files with `encoding="utf-8"` and keep CRLF line endings (the tree is CRLF).
- **Trello:** keep a card-id table in the session notes folder at sprint start. Never call `trelloReadCard` `list_by_board` for a whole board (it returned 212k characters); use `list_by_list` with a small `limit`. Each `move` echoes the card description, so keep descriptions short and put detail in comments.
- **Subagents:** reviewers write long output to a file and return a table. If an agent has no write tool it returns the report inline. Give Opus only to cards that touch `DataService`, `ShopService` or `ProcessReceipt`.

**Working together** (several agents and sessions share this one working tree; the full protocol is `docs/agent-coordination.md`):
- **Name yourself.** Pick an owner id (`main`, `sign-agent`) and use it everywhere below.
- **Claim before you edit.** `python scripts/agent-claims.py claim <owner> <paths or globs> --purpose "..."`; `check <owner> <paths>` before you stage; `release <owner>` right after you commit. Exit 1 prints the holder: wait or message them, never edit their file.
- **Commit with the lock.** Hold `.commit-lock` only around check + commit: `python scripts/commit-lock.py run <owner> -- -m "..." -- <your paths>` (or `acquire`, `git commit`, `release`). Name your files after the second `--` so other agents' staged files stay out of your commit.
- **Stage only what you claimed**, by path, and not ahead of time: whatever is staged goes into the next commit anyone makes (it already swept a new file into another agent's commit). `run` adds new files with `git add -N`. Never `git commit --amend`, `git stash`, `git reset`, `git checkout -- <file>`, `git rebase` or `git push`. Fix a bad commit with a new one.
- **A red check from another agent's claimed file is theirs to fix.** The hook names the holder; wait a minute and retry.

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
- **UI briefs:** `ui-designer` writes the full brief and an HTML mockup to `docs/ui/<slug>.md` and `.html` (not `design/features/…/design.md`); the Trello card gets a short summary and the paths. `hangout-ui-style` is the global `design/DESIGN.md`.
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
- `docs/trends.md`: the market-research brief. Every agent reads its header and its own guidance block first (a spec checks this), and it has a `Review again by` date.
- `docs/cards/<slug>.md`: the card pack (spec, UI brief summary, economy check, acceptance criteria, Lane, Risk and a status table). It travels with the card from design to In Review.
- `docs/reviews/<slug>-<kind>.md`: the reviewers' reports (`-code`, `-ui`, `-economy`, `-playtest`).
- the Trello board: the work in flight

**Subagents** live in `.claude/agents/`. Run them with the Agent tool. Verification agents can run in parallel.

**Quality lessons:** `docs/quality-lessons.md` is what Daniel has asked to be fixed so it does not recur. Every agent reads it, and every brief to a new agent names the lessons that apply. When Daniel flags something, add a row there in the same session as the fix. Before choosing colours, sign plates, materials or lighting for anything in a venue zone, look up the zone in `docs/venue-aesthetic-map.md` (data in `src/shared/ZoneAesthetics.luau`). Every visual change is also reviewed with `docs/design-review-lens.md` and the `frontend-design` skill when it is available.

**Model and effort.** Each agent file sets a default `model` and `effort` in its frontmatter. Override it per card when the Agent call is made:
- **Opus, high** for `code-reviewer` on cards whose pack says `Risk: high` (save data, receipts, Robux purchases, remotes, payout paths: `DataService`, `ShopService`, `ProcessReceipt`, `ProfileSchema`). On those cards also run `roblox-dev:roblox-reviewer` as a read-only second opinion.
- **Haiku, low** for mechanical work such as copying specs to Trello or moving files.
- Agents write long output to a file and return a short summary, so it doesn't fill the main session's context.

| Agent | Runs when | Output |
| --- | --- | --- |
| `market-researcher` | On demand: before a sprint or a new game, or when `docs/trends.md` is past its review date | `docs/trends.md`: trends, rejected trends and guidance for each agent |
| `card-pipeline` | Start of a new card: runs `game-designer`, then `ui-designer` and `economy-analyst` where needed, and checks they agree. Run it in the foreground. The only agent allowed to start other agents | `docs/cards/<slug>.md`, the card pack for Daniel to approve |
| `game-designer` | Before building anything new: turns a request or finding into a card spec | A card spec, plus `docs/design.md` updates |
| `ui-designer` | After `game-designer`, on any card that adds or changes a screen, HUD, menu, results or reward moment | A UI brief and an HTML mockup in `docs/ui/` |
| `economy-analyst` | Before and after any change to payouts, caps, boosts, wheels, refunds, snack prices or products | An economy report from the simulator, in `docs/reviews/<slug>-economy.md` |
| `code-reviewer` | Every card with code, before In Review, and again on the fixes (re-review, at most two passes) | `docs/reviews/<slug>-code.md`: findings by severity, acceptance-criteria table, the `scripts/check.sh` result |
| `ui-reviewer` | Cards that touch UI. Part 1 (code and brief) is offline; Part 2 (measuring) needs Studio | `docs/reviews/<slug>-ui.md`: issues by device, checked against the `ui-designer` brief and `hangout-ui-style` |
| `playtester` | Player-facing cards, plus a first-session pass each sprint | `docs/reviews/<slug>-playtest.md`: pass/fail by acceptance criterion, timings, bugs |

**The loop:**
1. **Discover.** Take findings from a periodic review (`docs/review-<date>.md`), `docs/trends.md` (run `market-researcher` first if it is past its review date), playtests and, after launch, analytics. Each finding becomes a Backlog card with an area label: Rewards, Economy, UI, Art, Social, Onboarding, Tech/Data or Launch.
2. **Design.** Run `card-pipeline` for a new card; it calls the design agents below in order and writes the card pack. Or run them by hand. `game-designer` writes the card spec, using the card template in its agent file; the spec says which trend it follows, tests or ignores.
   - UI cards also get a `ui-designer` brief and mockup; Daniel approves the mockup with the spec.
   - Economy cards also get an `economy-analyst` report.
   - Art needs become 3D modeler briefs (`/new-model board-game-hangout …`) or follow `cosmetic-catalog`.
   - Daniel approves before the card moves to Current Sprint.
   - Only write to Trello when Daniel asks.
3. **Build.** Use "let's roll" (below) in the main session, following Conventions and Skills.
4. **Verify,** by the card's **lane** (the pack sets Lane and Risk; a small fix or tweak is the Fix lane and has no pack):

   | Lane | When | Agents |
   | --- | --- | --- |
   | Fix | bug, tweak, copy, about one file | `code-reviewer`, one pass |
   | Standard | new logic, no UI, economy or save data | `code-reviewer` (checks the pack's acceptance criteria) |
   | UI | screen, HUD, menu, reward moment | + `ui-reviewer` Part 1 offline, then Part 2 in Studio |
   | Economy | payouts, caps, wheels, prices, round length | + `economy-analyst` after the build |
   | Risk high | save data, receipts, purchases, remotes, `ProfileSchema` | any lane above, with `code-reviewer` on Opus plus `roblox-dev:roblox-reviewer`, and a re-review |

   **Order:** the offline agents (`code-reviewer`, `economy-analyst`, `ui-reviewer` Part 1) run in parallel. Then the Studio agents run one at a time under the Studio lock: `ui-reviewer` Part 2, then `playtester` when the card is player-facing. Run `ui-reviewer` right after the screen change (not batched at sprint end), with measurements for phone landscape, phone portrait and tablet.

   **Fix loop:** fix what they find, then run `code-reviewer` in re-review mode on the fix diff. It does at most two passes; anything still open after the second goes to Daniel. Tick the pack's status table as each step finishes, then put the summaries and the pack and report paths in the card comment. A project hook (`.claude/settings.json` → `scripts/hooks/check-before-commit.sh`) runs `scripts/check.sh` before every `git commit` and blocks the commit if it fails.
5. **Ship.** Before publishing, run `roblox-release-operations` and `roblox-policy-compliance`.
6. **Measure.** `rbx-instrument-analytics` events and `rbx-configs-experimentation` feed the next Discover.

**Economy guard:** `tests/specs/economy.spec.luau` prints the simulator report on every check run. The fair-first targets are warnings until the rebalance card lands. After that, set `ENFORCE_FAIR_FIRST = true` so they fail the checks.

## Trello sprint workflow ("let's roll")

The board is "Roblox Agile Sprint Board" in the Roblox Arcade Game workspace:
Backlog → Current Sprint → In Progress → In Review → Done. When the user says
**"let's roll"**:

1. Read every card in **Current Sprint**.
2. Ask follow-up questions, batched, before building. Flag anything that conflicts with the design doc, copies an existing game or brand, or breaks the ticket economy. Also check each spec against the code before building:
   - names, formats and line numbers it mentions still exist (specs drift)
   - acceptance criteria that need an asset import (Kenney or Quaternius packs, uploaded PNGs) are marked blocked, not built around silently
   - anything that changes round length, payouts or caps gets an `economy-analyst` run
3. Rewrite each card with a summary, decisions, acceptance criteria, How to test, and the original request quoted at the bottom.
4. For each card: move it to In Progress, build, run checks, test in Studio, commit.
5. Comment on each card (what changed, what was tested, what wasn't), then move it to **In Review**. Never move cards to Done.
