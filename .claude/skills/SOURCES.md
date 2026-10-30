# Skill sources

Each third-party skill was copied from its upstream repo at the commit below, after its instructions were read. The vendored files are unchanged. Where they clash with this repo's conventions, the "Skills" section of `CLAUDE.md` decides. To update a skill, re-clone at a newer commit, read the diff, then replace the folder.

| Skill folder | Upstream | Commit | License |
|---|---|---|---|
| `roblox-game-ux`, `roblox-ui-implementation`, `roblox-animation-audio-feedback`, `roblox-economy-balancing`, `roblox-retention-monetization`, `roblox-quest-progression-systems`, `roblox-social-systems`, `roblox-world-level-design`, `roblox-asset-pipeline`, `roblox-policy-compliance`, `roblox-mobile-playtest`, `roblox-playtest-qa`, and (added 2026-10-30) `roblox-datastore-persistence`, `roblox-security-economy`, `roblox-release-operations`, `roblox-publishing-discovery` | [AshExplained/roblox-skills](https://github.com/AshExplained/roblox-skills) | `a3a7b940` (2026-07-01) | MIT, see `_licenses/` |
| `roblox-dev-skill` (SKILL.md, references/, metadata.json) | [MSayib/roblox-dev-skill](https://github.com/msayib/roblox-dev-skill) v2.20.0 | `8076c2aa` (2026-10-29) | MIT, in the folder |
| `game-feel`, `game-ui-ux`, `audio-design`, `level-design`, `roblox-ui` (without `agents/openai.yaml`) | [gamedev-skills/awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills) | `19d93f97` (2026-10-28) | Apache-2.0, see `_licenses/` (LICENSE and NOTICE) |
| `player-motivation`, `hangout-ui-style`, `cosmetic-catalog` | Written for this repo | — | — |

The Roblox Studio MCP also supplies Roblox's own first-party skills (`rbx-*`, loaded with the MCP `skill` tool). Those aren't stored here.
