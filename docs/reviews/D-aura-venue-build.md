# Builder report: D-aura-venue (owner d-batch, 2026-11-23)

Offline work only. No Studio, no Trello, no push. Each card is one commit made through the commit lock. The check ran on the whole tree for each commit.

| Card | Status | Commit | What changed | Not verified or left over |
| --- | --- | --- | --- | --- |
| d76821 camera warning | DONE | 38d3658 | New allowlist entry (Warning only) and three spec rows in `adapters.spec`. | A rehearsal run in Studio. |
| 888e29 rehearsal reports | DONE | 46927e9 | `rehearsal_core` adds a `PART` line to a Client answer and to a Server answer that could not post. Long lines are split, not cut. `Core.splitLine` and `Core.partLine` have specs. The skill file says to run `run.py ingest`. | A real playtest answer in Studio. |
| 6aa9e5 first bumper spark | PARTIAL | 18fb38d | Cause written in `docs/reviews/bumper-first-spark-cause.md`. The pair book is not at fault (new spec rows). The sparks part is now made before the first burst. | The cause is not confirmed. A verifier must repeat run B in the engine. |
| d8e328 motion collector | DONE | 0167e31 | The collector accepts up to 3 skipped numbers and ignores a capture taken more than 1 s after the recording. Selftest covers a folder with both. | A real recording. |
| efad3a clash seed | DONE | 766df8e | `TournamentRules.new` wraps the seed into 31 bits. `clashRng` already did (ba0e498). Spec rows added. Opus review: ready. | None. |
| e5414d move names policy | DONE | 3deb21f | `docs/reviews/policy-move-names-draft.md`: 18 names pass, "Sigma Stare" needs Daniel (recommended: rename), two watch notes. Unsigned. | The live Roblox pages were not read. |
| 59b1f8 shimmer follow-ups | DONE | a23f74c | The wheel menu passes each tile's index and the tile count. Spec and a one-line decision on 604x744 in the pack. | A strip recording at 604x744. |
| 7a7693 unanchored zone parts | DONE | 81129bc | Rehearsal row `zones_anchored` with `Contract.unanchored` and specs. The cause is recorded as unknown in the W3 note (Studio-only edit between two backups). | The row has not run in the engine. |
| 8ca707 R-0026 Minors | DONE | 18a962c (one test is in 81129bc) | Specs: the annex lanes are needed for the walk, the AC12 fixture can fail, the annex tint equals the Sports Court tint, the annex budget row counts props and stations. | None. |
| 59b1f8, 8ca707 spec rows | see above | | | |
| e11da8 aura P4 to P7 | PARTIAL | 14e5232 | P4: "Adds aura" badge on Pet, Hat and Back cards in Customize, `AuraHint`, `aurahint.spec`. The passive from pets and gear and the NPC pools (P5) were already built. Pack status updated. | Rate on an item detail (no detail view exists). Odds-popup footnote (PA-3.4). Phone measure. P6 rows in `docs/design.md` and `docs/launch-checklist.md` (held by c2-batch). P7: see below. |
| 67a810 P2 minors | DONE | 42e72dc | All three minors were already in code. The pack now names the tests, fixes the AC8 test names, and records the decision on Minor B. `clash` and `mog` pass. | None. |
| 94a379 P7 follow-ups | PARTIAL | eedeb73, then the fix commit "Watch the clone folder" | Item 2: the cannon trail takes the winner's colour (client). Review found a Blocker (wrong folder) and I fixed it. | Item 1 (server field `emoteRarity` in `MogService`) was not done: c2-batch holds the file. The exact attribute on the clone (loser id) also needs `MogService`. |
| Backlog 331 | DONE | e36f2d6 | Snack tooltip dropped, `REVIEWED` entry removed, spec asserts none. | None. |
| Backlog 332 | DONE | ed257fb | Count-block end found by pattern. Two Minors accepted. | None. |
| Backlog 333 | DONE | 1e87dfd | Quick judge audit times out at 60 s. `check.sh --summary` prints `skipped:`. | None. |
| Backlog 334 | DONE | 57e238a | Three decisions recorded. | None. |
| Backlog 335 offline | DONE | 8543e8e | The hall spec reads the adapter's baseline layout and one check ties it to Config. | A place saved with another layout word. |

## P7 hall of fame: a HUMAN card (not built)

Risk high (DataService, OrderedDataStore, stored ids of children). Daniel must answer two questions first.
1. Do players opt in to the hall of fame (default off)?
2. Does the board show display names only?

Then a builder with an Opus review can start. Gates PA-4.1 to PA-4.8 in `docs/review-policy-aura.md` apply.

## Reviews and notes

- Code review (Opus) of 766df8e, eedeb73 and 14e5232: `docs/reviews/d-aura-venue-code.md`.
- Other builders held `Config.luau`, `MogService`, `StationService`, `docs/design.md` and `docs/launch-checklist.md` for the whole session. A red check from their files delayed some commits.
- Open for a verifier or PO: repeat bumper run B (6aa9e5); run `zones_anchored` and the hall row in a rehearsal; check the badge at 750x381.
