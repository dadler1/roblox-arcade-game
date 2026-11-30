# Launch scope (2026-11-23)

Result: 4 offline builders and 7 Studio items block the launch. You do 8 tasks yourself. Everything else waits.

Status: Daniel approved on 2026-11-23, in chat: all LAUNCH-BLOCKER rows, the order, builders B1 to B4 and wave A. He chose rule (a) for the tablet device class (touch plus screen size, card `6b04e3bb`). No session has started yet. Dispatch is next. No push, no save and no publish without a new word from Daniel. Author: PO session `po-launch`, child of session `local_7697a3cd-f421-4b5c-8bc4-26f795918d4e`.

Status 2026-11-30 (PO 3): LB1 to LB4 done. LS2, LS3, LS5 and LS6 pass. LS1, LS4 and LS7 mostly pass. None of the Daniel-only tasks started. Launch mode replaces this plan for the last 48 hours: see `docs/product/progress.md`, section "Launch mode".

Sources:

- `docs/launch-checklist.md` (gates G1 to G25) and `docs/product/progress.md`.
- `python scripts/ledger.py summary`: 54 requirements, 12 verified, 31 built, 9 ticketed, 2 clarified.
- The triage files `triage1.json` to `triage6.json`: 250 cards (90 DONE, 61 HUMAN, 57 DO, 42 STUDIO).
- `docs/reviews/studio-run-2026-11-23.md` and `docs/reviews/studio-run-2-2026-11-23.md`.

## 1. The rule used to sort

LAUNCH-BLOCKER: without it, the game is not playable, not fun or not safe for a new player. A new player is a child on a phone.

LAUNCH-NICE: it improves the launch. It can ship one day later.

AFTER-LAUNCH: new features, art that needs `generate_mesh`, tools and polish with no effect on a first session.

Two facts set the line. First, builders finished and reviewers cleared the code. The risk is what no one has run in the engine. So the blockers are mostly proof runs. Second, `Config.PerksLive` is `false` and `Config.Telemetry.ClientReports` is `false`. So the two unsigned policy drafts do not block launch.

## 2. LAUNCH-BLOCKER list

Class "offline" means a Sonnet builder session with no Studio. Class "Studio" means one Studio stretch of at most 5 minutes under the lock. No blocker touches `DataService`, `ShopService` or `ProcessReceipt`, so every model is Sonnet. Risk high items get a code review by the `code-reviewer` agent.

| Id | Item | Cards or source | Class | Files | Model | Why it blocks |
| --- | --- | --- | --- | --- | --- | --- |
| LB1 | B1: bot seat for solo board games | run 2 plan | offline | `src/server/DevCommands.luau`, one spec | Sonnet | Board games need two seats. The Studio tests of Checkers, Four in a Row, Mancala, Odds tap and THEIR TURN cannot run alone without it. |
| LB2 | B2: UI fixes from run 2 | `6af5dc0e` (thumbstick fail at 750x381), run 2 report | offline | `src/shared/Config.luau` (ArcadeHud pads), `ArcadeLayout.luau`, `GameLayout.luau`, `src/client/GameShell.luau`, `WheelMenu.luau`, `Progress.luau`, `Results.luau` | Sonnet | The arcade pads sit inside the engine thumbstick on a phone in landscape. A child cannot control the game. The same pass fixes `Leave` wrap, the wheels row, the `EarnedTodayBar` label and AURA text at 13 px. |
| LB3 | B3: venue backup encoders | `6afe339c`, `6afcd345` | offline | `scripts/studio/venue-backup.luau` (it already has an uncommitted diff from another session: run `agent-claims.py check` first), `scripts/studio/README.md` | Sonnet | The venue is not in git. The backup cannot hold `VehicleSeat`, `Weld` and `UIGradient`, so the rink is missing. The restore fails on `RBX_AI_GENERATED`. Gate G8. |
| LB4 | Remote rate limits and the report exploit | `6afa36c6`, `6af5dc70` | offline | `src/server/StationService.luau`, `CosmeticService.luau`, `MogService.luau`, `src/shared/Config.luau`, specs | Sonnet, then `code-reviewer` (Risk high) | `MatchInput`, `ArcadeInput` and `Equip` have no limit. One report voids a battle. These are exploit holes for tickets and for harassment. Gates G14 and G11 intent. |
| LS1 | Rehearsal in 4 stretches, plus `door-clearance`, `hat-audit`, `measure-ui` on aura plate, HUD, Style menu, scoreboards | `6aeacd0b`, `6aeacd1a`, `6b04a0c7` | Studio (4 stretches) | none | Sonnet | One run proves the stations, seats, wheel, contract, budgets, reachability, assets, console, a casual mog and a tournament to its champion. It also proves the ball pit builds without errors. If the console or budget row fails, set `Config.BallPit.Enabled = false`. Gates G10 and ST-8. |
| LS2 | Clash overlay on 4 devices (R-0043) | `6af8e9c5`, `6afb635a` | Studio (2 stretches) | none | Sonnet | The Timing Clash is the mog duel, the main pitch. No one has seen its win panel and set bonus panel in the engine. |
| LS3 | Real-input arcade at 1375x1032: HUD score equals Results score, past-day pool roll | `6af5dc07`, `6af5dc8e`, `6afbd1b5` | Studio (1 stretch) | none | Sonnet | The score a child sees must equal the payout. This is the fairness check for tickets. |
| LS4 | Press `E` on every mogging NPC on 4 devices (R-0021) | `6af7b481` | Studio (2 stretches) | none | Sonnet | The fix is built but never seen in the engine. It is the way into the arena. |
| LS5 | Per-device sweeps: thumbstick (needs LB2), game screens on phone portrait and tablet, Prizes tiles, Gift panel and Goals door | `6af5dc0e`, `6aead2ec`, `6af5dca1`, `6af5dc03` | Studio (3 stretches) | none | Sonnet | These screens are on every first session. Gate G10 (phone landscape, phone portrait, tablet). |
| LS6 | Odds tap, two-tap `Leave`, Done lit, THEIR TURN (needs LB1) | `6af5dc06` | Studio (1 stretch) | none | Sonnet | The odds list is a Roblox rule for paid random items. Gate G5. |
| LS7 | Backup round trip on a scratch copy, final backup, `save_place` | `6afe339c`, `6afcd345`, `6afb6355` | Studio (2 stretches) | `backups/` | Sonnet | Gate G8. Needs LB3. Claude saves the place but never publishes it. |

## 3. Order and dependencies

Daniel starts his tasks (section 4) first. They run in parallel with everything below.

1. **Now, in parallel (4 offline sessions):** LB1, LB2, LB3. Each touches different files. LB4 starts after LB2 ends, because both change `Config.luau`.
2. **At the same time, one Studio user:** LS1, LS2, LS3 and LS4. They need no new code. First step in Studio: the `/sync` check. Rojo is down. If scripts differ, run `python scripts/studio/sync-to-head.py`.
3. **After LB1, LB2 and LB4 land:** run `sync-to-head.py` again, then LS5 and LS6.
4. **After LB3 lands and you say yes to venue edits on a scratch copy:** LS7.
5. **After LS7:** Claude saves the place and writes the digest. You publish it as private. You do the two-player test.

Stop rule: a failed row becomes a fix card. A fix card is a blocker only if a new player hits it in the first 5 minutes. The rest waits.

## 4. Daniel-only tasks (in order)

Each task needs you. Claude cannot do it. Each task will become a Backlog card with the label `Needs Human` and these steps.

1. **Questionnaire (gate G1).** Open Creator Hub, Experience, Maturity. Answer with the draft answers in `docs/launch-checklist.md` section 1a. Answer "Yes" to the age-restricted question and finish the full questionnaire. Write the label that Roblox shows into the checklist.
2. **Name, description, icon, thumbnails (gates G2 and G20, cards `6af8cdb1`, `6ae6ca22`).** Use the copy in `docs/cards/store-page.md` and the art in `art/store/`. Make sure the words "hangout", "vibe" and "social" do not appear on the page. Press Save.
3. **Max Players (card 108).** Set Max Players to 12 in Game Settings. The code value is 12.
4. **Audience Reach steps (card `6af8c9dd`).** Do step 1 (card 239). Step 2 needs real players, so it waits.
5. **Save and publish as private.** Wait for the LS7 digest. Open the place, save it, and publish it to Playtest or Friends only. Card `6b04a0d1` holds the four cleanup scripts.
6. **Two-player test (gate G9, cards `6ae83e23`, `6afe944b`).** Open Studio, Test tab, 2 players. In a mog, test challenge, accept, decline, block, report and Leave. Play one board game with 2 seats. Drive the bumper cars with 2 players.
7. **Live asset check (gate G7).** Join the private game with a second account. Make sure every prize, icon, animation and sound shows and plays. Open the dashboard and write the audience label and the hangout flag into the checklist (gate G3).
8. **Go public.** If steps 1 to 7 pass, change the game from private to public in Creator Hub. Keep the shop closed. Packs sell only when the wheel has the 30 items and no `test` item (gate G6).

Decisions only you can make, none of them blocks the launch (defaults ship if you do not answer):

- Tablet device class rule (card `6b04e3bb`). It changes telemetry only. Options: (a) touch plus screen size (recommended), (b) keep the current rule.
- Back-item limit: you set 1.49 torso heights on 2026-11-23. Four items measured over a proposed limit. Ask again after LS1.
- Other decision cards:

- `6af7b441`: Jump unseats a bumper rider.
- `6afa36bc`: four progression numbers.
- `6afcd340`: annex looks dark.
- `6afb634d`: Fizz Float GUI budget.
- `6afe3391`: bump sound.
- Sign the three policy drafts (card `6afa36c3`). They gate `PerksLive`, the Wishlist meter and `ClientReports`, all off at launch.

Looks that can wait one day:

- `6af5dc00`: arcade screens at 401x778.
- `6af5dc02`: tablet HUD.
- `6afd56bb`: prize shimmer.
- `6afe338e`: bumper cars on real input.
- `6af5dc9c`: Racers and Snack Drop 3D arenas.

## 5. LAUNCH-NICE (ship one day later)

Builders, each one commit, Sonnet:

- B4: annex layout version bump (needed before `6afe33a5`, annex leftovers).
- Results card drops the XP line on 1032x1375 (`6afbd1a6`), tournament banner over Results (`6afd43c7`, `6afbd1b7`), Goal done toast black tile (`6afce4e6`), Mastery sockets order (`6afbd1a8`).
- Snack Drop server checks (`6af5dc6c`, `6af5dc79`). The server already clamps and replays from the seed, so this is extra safety.
- Rehearsal tool fixes: `6afbd1af`, `6afbd1b2`.
- Telemetry cards `6af8c395`, `6afa36bf`, `6af8c396`. Commit 184c154 holds P2, so the PO moves these cards to In Review after a check.

Studio stretches:

- Clash world filmstrips (`6af96cd7`).
- Heart and flame, chip restore, stage image count, Gift stamp and UIKitGallery.
- Centring passes and three `ui-reviewer` passes (`6af5dca6`, `6af5dca8`, `6af5dcaa`).
- Arcade art mix (`6af7b46d`).
- Ball pit build and verify (`6af7b44f`, `6afb6357`).
- Fizz Float bank (`6af7b447`).

Requirements: R-0043 (verify through LS2), R-0021 (LS4), R-0041 (LS3), R-0037 (LS5), R-0045 ball pit, R-0049 windows and game-screen passes. A verifier session sets `verified`. Until then these stay `built`.

## 6. AFTER-LAUNCH

- New games and machines: Mole Mallet, Target Gallery, Wave 1b, roll-ball lane, Fizz Float bank, `AR1` registry, Snake golden fruit, Run and Escape perfect run.
- Aura moves (R-0046), Aura P4 to P7 and the Wishlist meter (R-0048 P5).
- Seasonal wheel and 9 season prizes (`6ae517bd`, `6ae5183d`, `6ae5183e`), wave 2 emotes (`6ae51815`).
- Arena crowd (R-0013) and bumper corner pad: both need `generate_mesh`.
- Full roof (R-0018).
- Lounge guests (R-0023): the builders deleted the lounge.
- Hangout-style features: Show Time, jobs, Hangout Phone, prop counter, snack gifts. The checklist says they stay out of the title and the first release.
- Boost cleanup in `DataService` (`6ae517d4`). It touches the save schema. The checklist forbids schema work in the launch window.
- R-0025 and R-0053 (both `clarified`, no ticket): ask Daniel to park them.
- Ads and Select: Robux budget, ad plan, Select route, Open Cloud key, genre change on 2026-12-03.
- Tool and spec polish, mockup fixes, judge v2 calibration, rig tooling.

## 7. Check list for the PO

- Approve rows: LB1 to LB4, LS1 to LS7, wave A (LS1 to LS4), builders B1 to B4, the tablet rule.
- After approval, `po-dispatch` starts the sessions. Until then no session starts.
- At each dispatch and close-out, update `docs/product/progress.md`.

## Appendix: every open card, sorted

Source: the DO and STUDIO cards of the triage files. An id is the first 8 characters of the Trello card id.

Count: 99 open cards. 19 launch blocker, 34 launch nice, 46 after launch.

Launch blocker, by item:

- LB4: `6afa36c6`, `6af5dc70`
- LS1: `6aeacd0b`, `6aeacd1a`, `6b04a0c7`
- LS2: `6af8e9c5`, `6afb635a`
- LS3: `6af5dc07`, `6af5dc8e`, `6afbd1b5`
- LS4: `6af7b481`
- LS5: `6af5dc0e`, `6aead2ec`, `6af5dca1`, `6af5dc03`
- LS6: `6af5dc06`
- LS7: `6afe339c`, `6afcd345`, `6afb6355`

Launch nice:

- `6afbd1a6`, `6afce4e6`, `6afbd1a8`, `6afd43c7`, `6afbd1b7`, `6af5dc6c`, `6af5dc79`, `6af96cd7`, `6af5dc92`, `6af5dc97`, `6af5dc86`, `6af5dc44`
- `6af5dc46`, `6af5dc48`, `6af5dc32`, `6af5dc3a`, `6afd4a46`, `6af5dca6`, `6af5dca8`, `6af5dcaa`, `6af7b46d`, `6af5dc0a`, `6afe33a5`, `6af7b44f`
- `6afb6357`, `6af7b447`, `6af8c395`, `6afa36bf`, `6af8c396`, `6af8c9de`, `6afbd1af`, `6afbd1b2`, `6af5dc10`, `6af5dc12`

After launch:

- `6ae517bd`, `6ae517d4`, `6ae51815`, `6ae5183d`, `6ae5183e`, `6ae6ca29`, `6ae6f61b`, `6aeacd08`, `6aeacd18`, `6af5dc0c`, `6af5dc15`, `6af5dc17`
- `6af5dc19`, `6af5dc1a`, `6af5dc28`, `6af5dc35`, `6af5dc3f`, `6af5dc41`, `6af5dc54`, `6af5dc5e`, `6af5dc7c`, `6af5dc81`, `6af5dc89`, `6af5dc8b`
- `6af5dc99`, `6af5dc9f`, `6af7b463`, `6af7b467`, `6af7b46a`, `6af7b46e`, `6af7b477`, `6af7b47a`, `6af7b484`, `6af8c11c`, `6af8c124`, `6af8c126`
- `6af8d563`, `6af96cdc`, `6afbf294`, `6afcd33f`, `6afd43c6`, `6afd4a45`, `6afe339e`, `6afe33a8`, `6afe33ac`, `6b04a0cc`
