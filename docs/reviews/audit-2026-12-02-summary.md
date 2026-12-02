# Game audit summary, 2026-12-02 (PO 9)

Four Sonnet agents audited the live game against the opengame skills and the project skills. They read code, docs and older captures only. They did not use Studio. This page merges their 46 findings into 10 proposals and ranks them by player impact over effort.

Area reports:
- Features and depth: `docs/reviews/audit-2026-12-02-features.md` (12 findings)
- UI, mobile and accessibility: `docs/reviews/audit-2026-12-02-ui.md` (11 findings)
- Economy: `docs/reviews/audit-2026-12-02-economy.md` (10 findings, simulator tables)
- Game feel, audio, look and loading: `docs/reviews/audit-2026-12-02-feel.md` (13 findings)

## Main result

The first 10 minutes and the long game are the weak parts. A new player gets no hint after the first match. The first claw prize comes at about 13 to 14 minutes, but the median session is 9.8 minutes. A casual player owns 5 pets at day 7. No free player completes the 147-pet Pet Book in 400 days. The game has only 11 sounds, and wins and losses sound almost the same.

## Proposals

| # | Proposal | Sources | Impact | Effort | Risk |
| --- | --- | --- | --- | --- | --- |
| P1 | First claw in the first session: a hint points to the claw after match 1, and the first claw play comes before minute 8 | features 1, 2 | H | S | normal |
| P2 | The 5 newest games join Mastery XP, the daily arcade quest and personal bests | features 5, 8, economy 3 | M-H | S | normal |
| P3 | Co-op games offer the bot partner at once, not after 20 s | features 6 | M-H | S | normal |
| P4 | Text that players can read: Pet Book card text not cut, toasts at 16 px or more and queued, `UI.label` minimum size, claw Skip on phone | ui 1, 2, 3, 6 | H | S | normal |
| P5 | Sound pack: 8 to 10 new sounds (Pro Sound Effects or Daily Sounds), win and loss results sounds, claw reveal layers, pitch change on repeats | feel 1, 2, 4, 6, 7 | H | M | normal |
| P6 | Hit feel in the arcade games: a shared punch (shake, squash, short pause) and phone haptics | feel 3, 8 | H | M | normal |
| P7 | Fair claws: the pity rule R-0048, "tickets for a Legendary" on each claw card, announce only rare wins | economy 1, 4, 5, features 3 | H | M | **high** (WheelService, Opus) |
| P8 | Play with friends: invite after results and "Play again together" | features 7, ui 11 | H | M | normal |
| P9 | Settings panel: music, sound and ambience volume, calm motion, camera mode | ui 4, feel 5 | M | M | normal |
| P10 | Pet Book goals: set milestones with ticket rewards between pet 5 and the first Epic | economy 6, features 9 | M-H | M | **high** (DataService) |

## PO decisions (no approval needed)

- The economy simulator counts 57 pets, not 147. The PO makes a tiny-fix ticket for it before P7 and P10 (economy 2).
- Measure first, then decide: Basket Toss pays 13 tickets a minute (economy 7), and Tower Stack pays half of its siblings (economy 8).
- These items come after the next wave:
  - loading screen and Sfx preload (feel 9)
  - venue lighting (feel 10)
  - phone frame budget (feel 11)
  - game music (feel 12)
  - gamepad focus (ui 5)
  - welcome-back summary (features 12)
  - co-op difficulty (features 11)
- `docs/design.md` is from 2026-11-01 and is out of date. The PO adds a Backlog card.
