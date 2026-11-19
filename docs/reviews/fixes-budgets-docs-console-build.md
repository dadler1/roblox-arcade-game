# Build note: fixes-budgets-docs-console (Backlog cards 305, 308, 311)

Tiny-fix lane, offline, no Studio, no Trello writes. Requirement R-0026 stays `built`; no criterion changed. Owner id `fixes-budgets-docs-console`.

| Card | Commit | Proof |
| --- | --- | --- |
| 305 budgets | 085bb7f | `lune run tests/run adapters` 655 checks, 0 failed |
| 308 annex docs and stale data | a2949a5 | `westannex` 194, `westwing` 4,354, `bumperrink` 836, `seatplan` 25, `audiobeds` 3,398: all 0 failed |
| 311 console ContentIds | (this commit) | `adapters` 655 checks, 0 failed |

## 305 Budgets

`streamed_showlounge_r160` baseline 185,820 -> **195,408** (the rink's 9,588 counted triangles; cap 250,000 keeps 54,592 of room). The two known failing rows are left failing on purpose:

- `padinsets_parts` measures parts under `Arcade/PadInsets` (cap 30, baseline 0). The rehearsal reports "root Arcade/PadInsets missing" (known; the folder is not in the saved place, cause not traced here), so the row cannot measure anything. **Daniel owes a decision:** delete the row, or give it an `optional` root. Not hidden.
- `streamed_spawn_r96` measures mesh triangles within 96 studs of spawn (100, 5, 170): 38,422 against a baseline of 32,442 (cap 250,000 is fine; the ratchet fails on growth over 5 %). **Daniel owes a decision:** accept the growth and re-baseline to 38,422, or find what added about 6,000 triangles near spawn.

## 308 Annex docs and stale data

- `docs/venue-audio.md`: dropped the four rows (`LoungeAudience`, `RoomTone`, `LoungeMusic`, `JamMusic`) and replaced the Music section with a short retired note; the Equalizer clause is gone from the budget line. `audiobeds.spec` still passes (every remaining Sfx bed is listed).
- `docs/venue-layout-v2.md` (zone table rows and a banner at section 20) and `docs/design.md` (decision 2026-11-04 marked done, landmarks line) say the Show Lounge, Jam rooms and dance floor are removed (R-0026, 2026-11-18), with the annex and the bumper rink (R-0044, Sky Climb atrium) in their place. The old section 20 room table is kept as history under that banner.
- `WestWingPlan.Lanes`: removed `FoodDoorToLounge`, `JamDoor`, `StageApproach`, `JamHall`. `bumperrink.spec` now asserts exactly four lanes are checked (was a boolean "seen any").
- `seatplan.spec`: the couch check could not fail; kept as a guard and added an assertion that `WestAnnexPlan.Props` has its two benches, so it can fail.
- **Left:** moving the `westannex.spec` dead-symbol list under a data file so a plain grep of `tests` finds zero. A data file would still contain the names (a grep of `tests` would hit it) unless they were stored split or encoded, which hides them from the tool the AC16 grep is meant to be. `audiobeds.spec` also names the four deleted Sfx ids on purpose (it asserts they are gone). Left as is.

## 311 Console ContentIds

The three ids are the generated body textures of three pet cosmetics, not aura or cutscene art: 89360513202528 RoboPup (Rare), 117261247016003 LanternKoi (Epic), 121610670969084 RedPanda (Rare) (`scripts/cosmetic-asset-ids.json`, `docs/cosmetics-waves.md`). Nothing in `src/` names them; the pet models sit in the place file, so the use cannot be replaced from code. Added three precise `Warning` entries to `tests/adapters/console-allowlist.json` with the reason. **For Daniel:** confirm those three textures load in the published game (a second account in the group's experience), else re-roll the pets; the path that pulls the pets in around Mog battles was not traced offline.

## Leftovers (one line each, for the PO)

- Daniel: decide `padinsets_parts` (delete row or optional root).
- Daniel: decide `streamed_spawn_r96` (accept 38,422 or investigate +6,000 triangles).
- Daniel: confirm the RoboPup, LanternKoi and RedPanda textures load live, or re-roll them (allow-list is a stop-gap).
- Optional: a literal zero-grep of `tests` for the dead names needs the list stored encoded; not worth it.
