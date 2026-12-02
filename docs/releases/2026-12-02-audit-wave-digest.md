# Audit wave digest: Aura Arcade, 2026-12-02 (PO 12)

Claude built the 10 requirements of the audit wave. Claude saved the place as version 785. Nobody pushed or published this wave.

## Built (on `main`, not pushed, not published)

| Req | Pack | Commits | Status |
| --- | --- | --- | --- |
| R-0076 | P1 first claw sooner (StartingTickets 40) | `7dc34c4`, `92f564a` | ticketed to built |
| R-0077 | P2 new games in mastery quests | `8f964b9`, `e802fec` | ticketed to built |
| R-0078 | P3 bot partner at once | `f8ba4d3`, `8fdcbe8` | ticketed to built |
| R-0079 | P4 readable text | `73553dc`, `8fa2847` | ticketed to built |
| R-0080 | P5 sound pack (10 new sounds) | `51c70cd`, `4c504a5` | ticketed to built |
| R-0081 | P6 hit feel and haptics | `19ccb79`, `5d5dcf0` | ticketed to built |
| R-0082 | P8 play with friends | `1c3694d`, `d5143ff` | ticketed to built |
| R-0083 | P9 settings panel | `a464c64`, `4888833`, `1869b92` | ticketed to built |
| R-0048 | P7 fair claws (pick meter 4,000) | `94551c3`, `cfa6cb3`, `20ae62d` | ticketed to built |
| R-0084 | P10 Pet Book milestones | `73f80fa`, `e7b0133` | ticketed to built (`e27f331`) |

Code reviews pass for each pack. The Opus re-review of `e7b0133` passes with 0 new findings (`docs/reviews/pet-book-milestones-code.md`). No verifier checked these requirements. Card 495 is the verifier pass.

## Studio close-out (report `reports/2026-12-02-audit-wave/closeout-studio.md`)

- Studio was at git HEAD before the run: 0 of 323 scripts differ.
- The rehearsal has 33 pass groups and 4 FAIL rows. 3 rows are the stale budget numbers of card 479. The fourth row is `living/audio_beds`: 2 ambience beds are in no SoundGroup (card 497).
- P1 passes: a new profile has 40 tickets and the Basic claw costs 50. P3 passes: a solo Tower Stack seat starts the round within 1.5 s.
- Pet Book milestones: AC14 and AC15 pass. A real tap on Claim paid 30 tickets (140 to 170).
- Sound check: the groups mode passes. The run played only the loss beat (card 499). Daniel did not hear the sounds yet (card 481).
- The venue did not change (fingerprint 1150974131 before and after). No backup is necessary.

## Screens at 750x381 (the PO looked at each capture)

- Settings panel: five rows fit and read clearly. measure-ui did not find the window, so centring is not measured (card 498).
- Pet Book milestones: the goal column (10, 25, 50, 100) reads clearly. The Hide aura pill covers the Pet Book title tab (card 496).
- Claw pick meter: "0 / 4,000" and the Pick button show above the 4 claws. measure-ui shows 0 flags.
- Results card: the score, the ticket plate, the claw "Ready!" mark and Again, Leave, Invite fit.

## Not verified

- No verifier ran. Every requirement stays `built`.
- Real phone haptics (card 482), the invite with two real accounts (card 484) and the sounds by ear (card 481) need Daniel.
- R-0048 criteria 2, 18, 19 and 20 and the UI checks of the fair-claws pack were not run in Studio.

## Live state

- Built: all of the above, 38 commits ahead of `origin/main`.
- Pushed: no. Daniel pushes.
- Published: no. The live place is the one Daniel published on 2026-12-02 before this wave. Place version 785 holds this wave and is not published.

## Backlog cards (2026-12-02)

Needs Human: 481 listen to the sounds, 482 phone haptics, 483 MatchScore medians, 484 two-account invite test.
Other cards:

| Card | Item |
| --- | --- |
| 485 | sound-pack doc |
| 486 | hit feel follow-ups |
| 487 | settings follow-ups |
| 488 | play with friends follow-ups |
| 489 | fair claws follow-ups |
| 490 | new Legendary pets before 2027-12 |
| 491 | Pet Book milestones follow-ups |
| 492 | PetBook_m10 median day |
| 493 | shorter toast copy |
| 494 | co-op pair-id board and leaver scenarios |
| 495 | verifier pass |
| 496 | Hide aura pill overlap |
| 497 | ambience SoundGroup |
| 498 | measure-ui Settings lookup |
| 499 | win sound order |

Comments: 452 (publish), 479 (rehearsal budgets), 480 (design.md lines).

## Stale

R-0025 and R-0053 have no ticket for more than 3 days.
