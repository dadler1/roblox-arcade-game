# Workflow, agents and the Trello sprint (moved from CLAUDE.md)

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
