# Verifier report: audit-wave (2026-12-02, owner verifier-audit-wave, card 495)

Studio place "Aura Arcade" (placeId 138310403112781), place version 785 plus a script push. Nothing was saved or published. Evidence folder: `docs/reviews/audit-wave-verify/`.

## Setup

- Offline: `scripts/check.sh --summary`: 275184 checks, 0 failed. Touched specs all pass: firsthint 36, economy 508, mastery 1397, quests 1227, bestscores 75, coop 174, toast 47, ui 193, settings 245, profileschema 317, results 386, stations 230, petbook 1911, pity 464, petmilestones 209, invite 1073, resultsounds 26, soundmix 70, clawreveal 568.
- Sync check: Studio differed in 2 scripts (`client/Menus`, `shared/StyleMenuLayout`; the card 496 commit was after the place save). Rojo was not running. Studio was brought to HEAD by a script push of 2 scripts (`sync-to-head.py --apply`, receiver `/src` route; only Source was assigned; re-check: 0 differ, 323 scripts, repeated after each stretch). The place is not saved or published. Hash list: `studio-hashes-before.txt` (repo hashes with the 2 Studio values taken from the sync-check output).
- Rehearsal runs 2026-12-02-193607 (boot 8 of 8, world 26 of 27, client_world 8 of 8, restore ok) and 2026-12-02-194405 (living 6 of 6). The venue fingerprint stayed 8270:1150974131. The playtest cannot post parts (HTTP not configured), so the answers are the evidence (`rehearsal-and-750x381.txt`).

## Requirements

| Id | Criterion | Check run | Result | Evidence |
| --- | --- | --- | --- | --- |
| R-0076 | Hint points to the claw after the first match | firsthint spec 36 checks | pass | this report |
| R-0076 | First claw before minute 8 | economy spec (new-player profiles, 0.5x skill) | pass | this report |
| R-0077 | 5 games give Mastery XP, count for the quest, keep a personal best | mastery, quests, bestscores specs | pass | this report |
| R-0078 | Solo player starts at once with the bot | coop spec; Studio: seated alone at TowerStack_1, real tap on "Play with bot" (200x48), Game screen shown, no 20 s wait | pass | `coop-bot-button-750x381.jpg` |
| R-0079 | Pet Book card text and 148 pet names not cut | measure rows at 750x381, 401x778, 1032x1375 | pass (1375x1032 landscape not run) | `rehearsal-and-750x381.txt`, `petbook-401x778.jpg` |
| R-0079 | Toast 16 px or more, queue | toast spec; measure: 20 px, fits, box 334x40 | pass | `rehearsal-and-750x381.txt` |
| R-0079 | UI.label minimum size | ui spec | pass | this report |
| R-0079 | Claw Skip in reach | measure at 750x381: 161x44, gap 151 px | pass | `rehearsal-and-750x381.txt` |
| R-0080 | 8 to 10 sounds, ids approved by Daniel | Sfx spec; Daniel listens | blocked (Daniel has not listened, card 481) | none |
| R-0080 | Results win, loss and count-up sounds | results spec; Studio win beat | pass | `sound-check.txt` |
| R-0080 | Claw grab, motor, rarity sounds | Studio Epic reveal, real Skip tap | pass for order and Skip; close at 1.5 s and the 0.15 s limit not measured | `sound-check.txt` |
| R-0080 | Pitch varies | Sfx spec; Studio log | pass | `sound-check.txt` |
| R-0081 | Shared hit punch | GameFx spec; motion capture | blocked (no motion run) | none |
| R-0081 | Phone vibration | device check | blocked (real phone, card 482) | none |
| R-0082 | Invite after results | SocialService check | blocked (real prompt, card 484) | none |
| R-0082 | Both players choose Play again | stations spec; L5 two-player | spec pass, L5 not run | none |
| R-0083 | Volume panel through SoundGroups (music, sound, ambience) | settings spec; measure | fail on wording: three SoundGroups exist, Effects and Ambience rows show, the Music row is hidden by pack decision D3 | `settings-750x381.jpg` |
| R-0083 | Calm motion and camera mode | settings spec; screenshot | pass | `settings-750x381.jpg` |
| R-0083 | Settings stay after rejoin | profileschema spec | pass | this report |
| R-0084 | Milestones, one-time claim, no 147 | petmilestones, petbook specs | pass | this report |
| R-0084 | Header shows next milestone and progress | measure at 750x381, 401x778, 1032x1375 | FAIL at 750x381 and 1032x1375 | `petbook-750x381-chip-offscreen.jpg`, `petbook-1032x1375-title-hidden.jpg`; 401x778 clean: `petbook-401x778.jpg` |
| R-0084 | Rewards through addTickets, flags saved | profileschema spec | pass | this report |
| R-0048 | Criteria 1, 2, 4 pass earlier; criterion 3 pity | pity specs pass; Studio checks of the fair-claws pack not run | blocked | none |

Ledger: R-0076, R-0077, R-0078, R-0079 set to `verified`. R-0048, R-0080, R-0081, R-0082, R-0083, R-0084 stay `built` with notes.

## Tiny fixes

| Card | Result | Detail |
| --- | --- | --- |
| 479 | pass | Rehearsal `stations_by_type` (75, contract 75) and `contract` pass. `budgets` measures `venue_guis` = 119 (max 125) and `arcade_lights` 40 (max 40). The only budget failures are `arena_parts`, `arena_lights` and `crowd_parts` (-1, root `Arcade/MogArena` missing). Known stale adapter (R-0066, R-0068), not a requirement failure. |
| 496 | FAIL | Pet Book at 750x381 (10 and 30 pets, settled): the count pill is 644x44 and covers the title tab; the Hide aura chip (44x44) is at x -25, off screen. Same at 1032x1375 (pill 744x44, chip at x -40, title tab hidden). The cause is the pill growing to fill `HeaderRight` (width 696). The chip no longer overlaps the tab only because it is off screen. |
| 497 | pass | `living/audio_beds` ok: 2 beds in the Mix SoundGroups, MallMurmur 0.026, ArcadeHum 0.019. |
| 498 | FAIL | measure-ui still prints no `SETTINGS panel` or `SETTINGS card` rows. Two ScreenGuis are named `Menus`; `pg:FindFirstChild("Menus")` returns the empty first one. Measured by hand on the second one: panel 690x284 at 30.0,19.5, gui 750x323, centre off by 0.0, 0.0, 6 rows inside the panel. |
| 499 | partial | Win order WinJingle, UiTap x3, Collect: pass. Epic claw order pass. Skip tap at 1.78 s: 0 motors 0.4 s later. Not done: close at 1.5 s, the 0.15 s limit, the menus beat. `volumesOk=false` was not seen (max 0.55). Details: `sound-check.txt`. |

## Failures (findings, not fixed)

| Id | Seen | Evidence |
| --- | --- | --- |
| R-0084, card 496 | The Pet Book count pill fills the title row on 750x381 and 1032x1375: title tab hidden, Hide aura chip off screen. | `petbook-750x381-chip-offscreen.jpg`, `petbook-1032x1375-title-hidden.jpg` |
| card 498 | measure-ui picks the first (empty) `Menus` ScreenGui, so SETTINGS rows never print. | this report |
| R-0083 | Criterion 1 names music volume; the panel has no Music row (D3). | `settings-750x381.jpg` |

## Not tested

Stations phase and regulars rows of the rehearsal, 1375x1032 landscape, claw reveal at other devices, motion strips, haptics, invite, L5 two-player, fair-claws UI checks, menus sound beat, close-X motor stop.

## Hand-off

- Done: offline suite and 19 specs; sync by script push; rehearsal world, client_world, living; Pet Book on three devices; Settings and claw Skip at 750x381; solo bot start with a real tap; sound beats for results and claw.
- Unverified: R-0048 (fair-claws Studio checks), R-0080 (Daniel listens, close X), R-0081, R-0082, R-0083 (Music row), R-0084 (header layout).
- Files held: none after the commit (claims released).
- Next session needs: a fix for the Pet Book header pill width (card 496 reopened), a fix of the `Menus` lookup in `scripts/studio/measure-ui.luau` (card 498 reopened), a PO ruling on the Music row, then a new Studio pass.
- Outstanding items: reopen 496 and 498 (Backlog: "Pet Book pill covers title tab", "measure-ui Menus lookup"); keep cards 481, 482, 484; new card "close-X motor stop and menus beat (sound-check)"; new card "mask arena rows in rehearsal budgets and contract" (stale adapter).
