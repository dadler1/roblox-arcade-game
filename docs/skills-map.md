# Skills map (moved from CLAUDE.md)

## Skills

Project skills live in `.claude/skills/` (see `SOURCES.md` there for where each came from). Roblox's own `rbx-*` skills load through the Studio MCP `skill` tool. Use the skill that fits the task:

| Task | Skills |
| --- | --- |
| Daniel's feedback, requirements, tickets, waves (the product-owner session only) | `po-intake`, `po-tickets`, `po-dispatch`, `po-closeout`; the charter is `.claude/agents/product-owner.md`, the files `docs/product/` |
| Wheel prizes and cosmetics | `cosmetic-catalog` |
| Save data, purchases, exploits | `roblox-datastore-persistence`, `roblox-security-economy` |
| Publishing and release | `roblox-release-operations`, `roblox-publishing-discovery`, `roblox-policy-compliance` |
| Any UI: screens, HUD, shop, wheel, toasts | `hangout-ui-style` first (the brief needs its sibling table, numbers that must hold and the rule ids of `docs/ui/principles.md`; the review is the rubric R1 to R10 in `.claude/agents/ui-reviewer.md`), then `roblox-ui` and `game-ui-ux` for layout, `roblox-game-ux` for flow and onboarding, `roblox-ui-implementation` for building, and `rbx-device-simulator-lua` to check phone, tablet and desktop |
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
- **UI briefs:** `ui-designer` writes the full brief and an HTML mockup to `docs/ui/<slug>.md` and `.html`, never into the Trello card (which gets a short summary and the paths) and not `design/features/…/design.md`. `hangout-ui-style` is the global `design/DESIGN.md`. Game screens: `docs/ui/arcade-game-style.md` (frame, palette per game, poppy elements P1-P8, mesh-vs-primitive rule, per-game audit). Venue doors, glass, floors, props: `docs/venue-visual-guide.md`. The final visual gate is `ui-reviewer` with a contact sheet (`docs/workflow.md`, "Visual gate").
- **Planning and tracking** use the Trello workflow below. Ignore references to `roblox-to-issues`, `roblox-triage`, `ROADMAP.md` and `roblox-liveops-roadmap`.
- **Skills that are referenced but not installed:**
  - for `roblox-performance-optimization`, use `rbx-perf-profiling` and `roblox-dev-skill`
  - for `roblox-analytics-instrumentation`, use `rbx-instrument-analytics`
  - for `roblox-debugging-bugfix`, use `rbx-debug`
  - ignore `roblox-community-ops` and `roblox-growth-marketing`
- **Tunable values** still go in `Config`. `roblox-dev-skill`'s knowledge-update routine only runs when the user asks.

