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
- **Backups:** the venue is not in git. After any session that changed it, Claude exports `Workspace.Venue` to `backups/` as JSON (start `scripts/studio/backup-receiver.py`, then run `venue-backup.luau` with `execute_luau`; steps in `scripts/studio/README.md`) and checks the fingerprint. Daniel still saves the place (.rbxl) or `Workspace.Venue` (.rbxm) from Studio and files them with `scripts/backup-place.sh` now and then. Claude can save the open place with the Studio MCP `save_place` (it never publishes); publishing is Daniel's, and nothing built is live until he does it, so every digest says what is built, pushed and published.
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

Before using Studio read `docs/studio-gotchas.md` (parameters, `execute_luau` limits, the one-user lock, sync check, device simulator, dev commands). Run `scripts/check.sh` before anything in Studio; use Studio only for what needs the engine. Take the lock with `python scripts/studio/studio-lock.py acquire <owner> --wait 600 "<purpose>"` and release it after one stretch of at most 5 minutes.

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

## Product owner

Daniel's feedback goes through a PO session (`docs/product/README.md`; ledger `docs/product/ledger.json`; preferences `docs/product/preferences/<lane>.md`). A brief from the PO cites requirement ids; cite them in your pack and report. Only the verifier lane sets a requirement `verified`, with evidence; your "done" is `built`.

**Process decisions go to the active PO, not to Daniel (2026-11-24).** `docs/product/active-po.json` names the active PO session (the SessionStart hook prints it). Send it your process decisions with `SendMessage`. Ask Daniel only for a push, a publish, a live venue design edit, spend outside the plan or a product choice only he can make. Rules: `docs/agent-coordination.md`, "Route process decisions to the active PO".

## Skills

Project skills live in `.claude/skills/` and load through the Skill tool. The task-to-skill table and "this repo's rules win over a skill's rules" are in `docs/skills-map.md`; read it when you pick skills. The short version: UI work starts with `hangout-ui-style` (UI is built in code with `UI.make`, files start `--!nonstrict`); rewards and the economy start with `player-motivation`; Roblox facts come from `roblox-dev-skill`.

## Workflow

The card loop (Discover, Design, Build, Verify by lane, Ship, Measure), the agent table, model and effort rules, the quality-lessons rule, the economy guard and the Trello "let's roll" sprint workflow are in `docs/workflow.md`; read it when you plan, review or move a card. Always: one card, one commit; stage by path; `scripts/check.sh` runs in the commit hook (do not run it separately before committing); only write to Trello when Daniel asks, except the standing close-out rule: when a task finishes, log every outstanding item as its own Backlog card (`docs/workflow.md`, "Close-out rule"; tasks only a human can do are cards with the label `Needs Human` and a plain title; and at session start search the board for the label `For Game Project`: handoffs from Dev Pulse, see `docs/workflow.md`, "Handoffs from Dev Pulse").

**Visual work:** before choosing colours, sign plates, materials or lighting for a venue zone, look the zone up in `docs/venue-aesthetic-map.md` (data in `src/shared/ZoneAesthetics.luau`); every visual change is also reviewed with `docs/design-review-lens.md` and the `frontend-design` skill. UI work builds against `docs/ui/references/README.md` and `docs/quality-lessons.md`.

## Token care (read this every session)

A session's cost is its context length times its number of turns; a day-long session re-reads 500k tokens a thousand times.
- **Start a fresh session after each commit milestone or at about 250k tokens** (`get_usage`); hand over through the card pack's status table and a short note in the shared notes folder. Propose it instead of carrying on.
- **Fewer turns:** batch tool calls in one message; one `execute_luau` that does the whole set-up; do all edits, then restart the playtest once; one blocking `studio-lock.py acquire --wait`, never a polling loop or `wait_job_finished` loop; do not wait on background notifications.
- **Smaller results:** Grep or a line range, never a whole big file (`src/shared/Config.luau` is 64 KB, briefs 40 to 70 KB); `head`, `--stat`, `--summary`. One screenshot per state, only when numbers cannot answer (measure centres and rects with `execute_luau`). The two required exceptions are the reviewer's whole-screen contact sheet and the mockup-versus-build compare images (`docs/workflow.md`, "Visual gate"); never skip those to save tokens.
- **Checks:** run the touched spec (`lune run tests/run <name>`) while working; the commit hook runs the full suite once.
- **Subagents:** each loads CLAUDE.md and its skills. Give a brief that names files, not pasted text; ask for 15 lines back with the report in a file; Sonnet unless the pack says Risk high; one review per diff.
- Scripts with quotes go through the Write tool, not a bash heredoc.

## Writing for Daniel (ASD-STE100)

Daniel asked on 2026-11-23 for all text he reads in Simplified Technical English (ASD-STE100). This covers chat updates, the final report of every session (the PO relays it), Trello text, and the prose of reports, progress notes and card packs. The rules are in `docs/ste-style.md`. Short version: one idea in a sentence (at most 20 words in a step, 25 in other sentences); active voice; simple tenses only; "can", "must", "will" (no "should" or "may"); no contractions, no "e.g.", no semicolons; the same word for the same thing; keep code, commands, paths and identifiers exact; put the result first. Before you commit a report, run `python scripts/ste-lint.py <report.md>` and fix each flag. No official dictionary is available, so do not claim certification.
