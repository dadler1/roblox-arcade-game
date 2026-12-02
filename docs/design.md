# Aura Arcade: game design

Living design doc. Last updated 2026-11-01. It started as a copy of the 2026-10-28 doc (`OneDrive\Desktop\Board Game Hangout — Game Design Document.docx`) and was updated to match the game as built.

**This file is the source of truth.** Agents read it before designing and update it when a decision changes. The `.docx` is an export for collaborators. Every number lives in `src/shared/Config.luau`, so this doc describes intent and links to the Config key instead of copying values.

## Overview
Aura Arcade (the public name, Daniel 2026-11-29, R-0064; "Board Game Hangout" is the internal project name, and public text never uses "Hangout") is a Roblox arcade for quick games with friends. Players roam a big entertainment arcade and café, sit down at tables or machines to play quick games, and earn tickets to spend on cosmetic prize wheels.

### Pillars
1. **Play together first** (reworded 2026-11-01; was "Hang out first"). The arcade is a place to play, and friends make every game better. Games give people a reason to sit, compete or cheer side by side. Talking is something that happens around the games, never the headline or the reason to visit. Every social action works without chat: emotes, hearts and preset lines. Why: Roblox treats a game whose main activity is chat or voice as a social hangout (16+, and excluded from Select accounts, which every 13-15 player is on). See `docs/trends.md`.
2. **Instantly familiar games.** Every game is a classic or a well-known genre, so nobody needs a long tutorial. The "How to Play" menu covers each game in a few lines.
3. **Cosmetics as the reward.** Tickets buy wheel spins for pets, wearables, animations and emotes that players show off in the hub.
4. **Fair to everyone** (added 2026-10-30). See "Economy rules" below.

**Audience:** everyone. A large share of Roblox players are under 13, so content, chat and monetization must suit young players as well as teens and adults.

## Core loop
Players play a game and earn tickets. They spend the tickets on a wheel spin, win a cosmetic, show it off, and head to the next table. Robux can buy ticket packs as an optional shortcut (see Monetization). The 2× boost and Robux seasonal spins are being removed (card A3a).

## Hub world
- **Server size:** `Config.MaxPlayers` = 12 for the soft launch (card 76c422). Raise it after the soft-launch gates pass.
- **The building is the menu.** There are no menus for picking a game: players walk up to a station and press the sit prompt.
- **Venue:** 400 × 320 studs, built by `src/server/Venue.luau` and saved in the place file. The zones are spread out so proximity voice doesn't carry from one to the next.

| Zone | Contents |
|---|---|
| Lobby (spawn) | Spawn point, prize wheel, prize display walls, directory signs, quest board (X2) |
| Board game café (west) | 9 tables for Checkers, Mancala and Four in a Row |
| Karaoke rooms and lounge pit 1 (north-west) | Social seating |
| Snack bar (middle) | Counter stools. Snacks are bought with tickets (`Snacks.luau`) and are just for fun |
| Lounge pit 2 (middle) | Social seating |
| Bumper Cars (north-west, the old Sky Climb atrium) | A free ride: 6 cars, no tickets or rewards (decided 2026-11-13, R-0044, not built). The Sky Climb tower is retired first, as a slice of R-0026 (Daniel, 2026-11-04), see below |
| Arcade floor (east) | Cabinets and machines: Snake, Brick Buddies, Snack Drop, Run and Escape, Basket Toss hoops, Mountain Racers rigs, 3 air hockey tables for Bagel Tennis |
| Party Room | Brick Buddies ring, Buddy Lounge, **ball pit** (jump in, splash, bouncing balls; free play: no tickets, no rewards; decided 2026-11-13, R-0045, not built) |

**Seating and stations:**
- A player sits through a station's prompt.
- Two-player games start when the second seat fills.
- Mountain Racers starts after a join countdown (`Config.LobbySeconds`).
- Solo games start immediately.
- When a match ends, players see a results panel and stand up.
- Leaving the seat or the server counts as a forfeit.
- Players can hold Shift to sprint around the venue.

### Decision 2026-11-04: remove the Show Lounge, the Jam Rooms and Sky Climb
**Done (R-0026, 2026-11-18):** the Show Lounge, the Jam Rooms (and the DJ, dancers, lounge and Jam music) and the Sky Climb tower are removed; a five-station arcade annex (3 Basket Toss, 2 Bagel Tennis) stands in the lounge's east half and the bumper rink (R-0044) in the Sky Climb atrium. The paragraph below is the original decision, kept for the record.

Daniel decided to remove the Show Lounge (stage, DJ, dance floor, couch terrace), the Jam Rooms and Sky Climb from the redesigned venue and to put a small arcade annex in their place, built like the other annexes. It is queued behind the full-roof work and has no card yet. Open: which annexes and which games go there; what happens to the DJ, the 10 dancers, the 67 west-wing seats and the lounge music (`41c4089`, `4c1dc63`); the Sky Climb achievement and its tests; the budgets `showlounge_parts`, `jamrooms_parts` and the Sky Climb rows in `tests/adapters/budgets.json` and the rehearsal. The zone rows above and `docs/arcade-redesign.md` stay as written until the card is approved and built. Needs a `card-pipeline` run and Daniel's approval of the cost first. The Sky Climb's place goes to the bumper rink (R-0044, decided 2026-11-13, not built); the Show Lounge stays the route to it until the annex card.

### Venue and roleplay vision (decided 2026-10-31)
Daniel's playtest found the venue sparse: most attractions are decoration only. The new direction, grounded in `docs/research-2026-10-31.md`, with cards in `docs/cards-2026-10-31.md`:
- **Zones with landmarks.** Every zone is a named venue with one tall landmark visible from spawn: Lobby and Prize Wheel, Arcade floor, Board game café, Snack bar and café, Stage and runway, Lounge with DJ booth and dance floor (removed, R-0026), Jam rooms (the old karaoke rooms; removed, R-0026), Sky Climb (now the bumper rink, R-0044), Photo booth, Prize counter. Card E1 fixes the map and blockout; E2–E4 build it.
- **Roleplay pillars:**
  1. **Props and places, not rules.** Free props and reservable party booths (R7). The ball pit is a place with no rules or rewards (decided 2026-11-13, R-0045).
  2. **Named venues and jobs.** Optional café jobs (R3) that earn no tickets, so roleplay is never a ticket faucet.
  3. **Being seen.** A runway Show Time (R1), photos (R2), high-score boards (X1). Reactions are hearts and claps with no counts, ranks or star votes.
  4. **Predictable shared timers.** Show Time on a fixed server clock. Timers announce free activities only, never paid items.
  5. **Secrets.** Hidden collectibles and secret badges (R4) reward exploring.
- **Social value exchange:** gifting is snacks only, friends only, opt-in, with daily limits (R9). Tickets and cosmetics are never transferable.
- **Music** comes only from Roblox-provided licensed instrumental tracks; no lyrics.
- **First minute (S1 + ONB1, 2026-11-01):** one hint line, beam and arrow. Stage "cabinet" (new player, no match yet) shows the pitch for its first 6 seconds on screen, then points at the nearest free solo cabinet. After the first finished match, stage "arena" points at a tutorial regular (Pixel Pete, whose tell is the line) and gives up after 120 seconds on screen. The arena stage is offered in one session only (`onboarding.seen.ArenaOffered`), the x skips it, and a first mog (`FirstMogFinished`, the last onboarding funnel step) or any prize in the inventory ends it. The arena stage shows only while aura battles are live (`Config.AuraBattles.Live`). Then stage "claw" (R-0076, 2026-12-02) shows "Basic Claw: 50 tickets, you have N." with "Follow the arrow!" (arrow on the nearest Basic claw cabinet) or "Play to earn M more!" (arrow on a guide cabinet); it is offered in one session only (`onboarding.seen.ClawOffered`) and ends at the first claw play (`FirstSpin`). Never forced, never paid, never against a real player, never points at the shop. Values in `Config.FirstSteps`.
- **Superseded review cards:** C2 → E1–E4, C3 → G1–G4, B5 → X1 (personal bests) and X2 (daily goals). B1–B4 are unchanged, except that S1 (first-session cue, 2026-10-31) replaces B2 and its "point them at the wheel" step moves to B3. X2 was re-specced on 2026-11-01 around return days, and its old "paid above 0" rule is replaced by "finished matches, losses included".

## Games (11)
All payouts are in `Config.Payouts`, and each game's tuning is in its own `Config.<Game>` table. Rules shown to players are in `src/client/HowToPlay.luau`.

| Game | Players | Summary |
|---|---|---|
| Checkers | 2 | 8×8 board. Captures and multi-jumps are **optional**, with an "End turn" button. Kings are made on the far row. A draw comes after `CheckersDrawMoves` turns with no capture or crowning. |
| Mancala | 2 | Kalah rules: animated sowing, an extra turn when the last stone lands in your store, and captures. |
| Four in a Row | 2 | 7×6 grid, animated drops. Red and blue discs and an original frame. Never call it "Connect Four". |
| Snake | 1 | 15×15 grid. Speeds up every few fruit, with swipe controls on mobile. |
| Bagel Tennis (`SpellVolley` in code) | 2 | A Pong-style game played at air hockey tables. **First to 3.** Never call it "Pong". |
| Brick Buddies | 2, co-op | Brick-breaker for two players, each with half the paddle zone. Shared balls and one shared life. Special bricks: Multi-Ball, Wide Paddle, Boom Ball. Pays per level cleared. |
| Snack Drop | 1 | Catch falling snacks in 55 s. Dodge bowling balls and mowers. Golden snacks are worth extra. |
| Basket Toss | 1 | Aim, hold to charge, release. 2 or 3 point spots, a "fire" streak, and a hoop that sways and wind later in the round. |
| Run and Escape | 1 | An auto-running side-scroller set at closing time. Jump gaps, blast bots and collect tokens. |
| Mountain Racers | 1–4 | A downhill race where you only steer. Tickets by finishing place. A solo practice run pays a little, from the shared daily arcade pool. |
| Fizz Float | 1 | Original launch-and-float arcade cabinet: 3 launches, about a minute, replayed on the server from a seed. A bank of 3 on the Sports Court west wall north of Door B, with a bank sign and score boards. Decided 2026-11-13, R-0027, not built. It ships with scores and boards only; its ticket payout joins the progression system (R-0048). |

## Economy rules (decided 2026-10-30: fair-first)
The original doc made ticket earning slow on purpose, so that Robux packs and boosts would feel worthwhile. **That rule is replaced.**
- **A new player gets their first Basic Wheel spin in their first session.** The economy simulator (`tests/specs/economy.spec.luau`) asserts this.
- **Free play gives steady progress.** A casual player who plays a few games a day reaches a basic spin every day or two. Big wheels are longer-term goals.
- **Robux is a convenience, never a requirement.** It speeds up cosmetics only and never affects match outcomes. No pay-to-win.
- **Board game wins** (decided 2026-11-13, R-0047): a win pays Checkers 10, Mancala 10, Four in a Row 13, Bagel Tennis 9 tickets (was 7, 7, 9, 6; about 45 percent more) so social games are a viable way to earn. Draws, forfeit wins, every daily cap and the versus cap of 60 are unchanged. A board gamer earns 49.5 tickets a day (was 34.5) and a board-only player reaches the versus cap after about 55 minutes (was about 78). Numbers: `docs/reviews/economy-board-payouts.md`.
- **Anti-farming:**
  - a shared daily arcade pool of 90 tickets for the solo cabinets (UTC days, 7 x 90 = 630 a week, the old sum of the per-game caps): each game pays full rate for its first 20 tickets of the day (practice 10), then half rate, never 0 while the pool has room; the versus cap of 60 stays a separate daily cap outside the pool (R-0048 P2)
  - diminishing returns against the same opponent within 24 hours (`Config.DiminishingReturns`), counted per game
  - any boost applies after diminishing returns and inside the daily caps and the arcade pool, so it never revives a 0 payout or lifts a cap (no boost is sold at launch, see Monetization)
- **Aura set bonus** (decided 2026-11-12, R-0043; pack `docs/cards/aura-timing-clash.md`): wearing one Hat, one Back item and one Pet of the same themed set (Common and Rare sets only, no stacking) when a casual aura battle ends adds 25 percent of that battle's base aura, after the repeat factor. It goes to the passive ledger (never taken, never on the hall of fame), is counted on the battle daily cap in exact milli-aura, and is never paid on tournament placings or a forfeit. It changes no result. Because it lands in the passive ledger, that ledger can grow up to 120 aura a day (100 from ticks plus up to 20 bonus); the passive tick record stays at 100, and at the battle cap a set moves about 20 aura from the battle ledger into the passive one (the combined 200 holds).
- **Robux pricing** (decided 2026-10-30; cards A3a–A3d):
  - Small is 0.5 R$ per ticket. Medium gives 350 tickets for 150 R$, a bonus of 50 tickets (+16.7%, one Basic spin) over that rate (R-0065, decided by Daniel on 2026-11-29: "Give Medium a bonus"; `docs/reviews/r0065-medium-bonus-economy.md`). The Shop tags Medium `+50 bonus`. The tag states a fact: no countdown, no urgency words, no decoy tiers
  - pack sizes are whole Basic spins (multiples of the Basic Wheel cost), so there's no leftover that pushes a second purchase
  - the largest single purchase (350 tickets, R-0065) is about 5.5 days of casual play with quests and the gift (8.0 days of play alone), and 100 tickets is about 1.6 days (2.3 alone); no whale tier (at the casual rate after R-0047, 43.5 tickets a day, or 64.2 with quests and the gift; `docs/reviews/economy-funnel-2026-11-13.md` measured 5.1 / 7.8 and 1.7 / 2.6 days at the old rate of 38.5, and the old "10–12 days" was out of date)
  - nothing a player can win is sold only for Robux
- **Rebalance and daily gift** (decided 2026-10-31, card B1; numbers in `docs/cards-2026-10-31.md#b1-numbers`):
  - new payouts that bring a new player's first Basic spin to about 6 minutes (3 on solo cabinets, 7 at 0.6x skill; R-0076 target: minute 8), a one-time welcome grant (`Config.StartingTickets` = 40 since R-0076, 2026-12-02; it was 20), and a versus daily cap (`Config.Payouts.VersusDailyCap` = 60) against collusion between two accounts
  - a 7-stamp daily gift (`Config.DailyGift.Rewards`, card B1b, built and approved 2026-11-01, pack `docs/cards/daily-gift.md`): 5 tickets a stamp, 15 on stamp 7, 45 per card, at most 15 a day. One counted finished match that UTC day (the quest board's rule: win, loss, draw or done, at least 15 s; no forfeit, leave, dnf or forfeit win; mogs do not count) makes the day's gift ready, and one tap claims it, once a day. The stamp moves only on a claim and never moves back; a missed day never resets it, and an unclaimed gift is simply not offered the next day. Gift tickets sit outside the per-game, versus and arcade caps. Worst cases per account with quests: 165 / 175 / 205 a day and 1,195 a week; a casual player earns a Basic spin every 0.84 days
  - **B1a built (sprint 3), economy-analyst run** (`tests/specs/economy.spec.luau`, `ENFORCE_FAIR_FIRST = true`): a new player's first Basic spin at 14 min (19 min at 0.6× skill, 6 min on the solo-cabinet path); a casual player earns a Basic spin every 1.3 days; solo ceiling 90 a day. The versus cap applies to board games, Mountain Racers races and Brick Buddies. **Decided (Daniel, 2026-11-01): the cap stays at 60.** At 60 it only trims two colluding accounts from 126 to 120 a day, but it stops a hub account, and a tighter cap would cut into the social board games (40 is reached after about 52 minutes of pure versus play, and capped players drift to solo cabinets). The repeat-opponent rule already limits any single pair. Watch the `PayoutLimited` reason `versusCap` after launch (players hitting it, accounts pinned at it) and tighten only if the data shows farming; 40 would hold a pair at 80.
  - B1 is split (decided 2026-10-31): B1a (payouts, welcome grant, versus cap) is built in sprint 3 with the Racers and Run and Escape economy run; B1b (the daily gift) was built ahead of the Hangout Phone (2026-11-01) with its own HUD entry, and becomes a phone app later
- **No tickets from exploring or roleplay** (decided 2026-10-31): secrets, the Sky Climb perch, Show Time and jobs give badges and cosmetics only, and rides pay nothing: the bumper cars grant no tickets, aura or rewards (decided 2026-11-13, R-0044). New ticket sources are play payouts, the X2 quest board (10 a day plus 30 a week, with its own ceiling) the daily gift and the Pet Book milestones.
  - **Pet Book milestones** (R-0084, approved 2026-12-02; pack `docs/cards/pet-book-milestones.md`, numbers from `docs/reviews/pet-book-milestones-economy.md`): one-time ticket rewards at 10, 25, 50 and 100 distinct pets owned (30, 60, 100 and 200 tickets, 390 a lifetime). Claimed with a button per goal in the Pet Book. Never at the full count (the last goal stays at least 10 under the book total). No expiry, no comparison, no announcement. Saved in `petBookClaimed`. The ladder is a fixed, small exception to the rule that rewards never pay for spending or spinning: R-0084 wins, because it pays at most 8.2% of the cheapest possible spend and never per spin.
  - **X2 quest board** (re-specced and approved 2026-11-01; pack `docs/cards/x2-quest-board.md`): three daily slots paying 3, 3 and 4, refilled per slot at UTC midnight, and a weekly goal paying 30 for finishing a daily goal on 3 different days (pays once per UTC week, count resets on payment, unfinished days carry over). Unfinished goals pause and never expire. Finished matches count, losses included, but not forfeits or leaves (`forfeitWin` does not count). Quests never reward exploring, spending or spinning. Quest tickets sit outside the per-game, versus and arcade caps, with their own ceilings of 10 a day and 30 a week per account. **Economy re-run (2026-11-01, `docs/reviews/x2-quest-board-economy.md`):** with quests and the provisional daily gift a casual player earns about 52.8 tickets a day (59.2 with the gift) and a Basic spin every 0.84 days, and 80% of the catalog arrives 12 to 36% sooner. Daniel keeps the weekly at 30. Quests are 8.7 to 24.1% of daily tickets, under the 30% retune trigger. The economy simulator (`tests/lib/economy.luau`) now models quest and gift income and prints the quest share and the days to 50%, 80% and 100% of the 40-item catalog; `economy.spec` enforces the 30% trigger and the quest ceilings.
- **Play attractions are never a ticket or reward source** (decided 2026-11-13, R-0045): the ball pit is free play with no tickets, no quests and no rewards.
- **Ethics:** every reward change passes the `player-motivation` skill's checklist. No loss-framed pressure, no purchase prompts mid-match or after a loss, no near-miss wheel animations (the prize wheel's interleaved wedges are the exception Daniel asked for on 2026-11-02: no effect is added to the slowdown, the stop is decided before the spin and the odds are shown), and the odds are always shown.

## Arcade and launch direction (decided 2026-11-01)

Full plan, evidence and card list: `docs/arcade-plan.md`.
- **Launch path:** soft launch early on the current games plus 2-3 quick new ones; expand the Arcade from real retention, session and age data. Ads are scaled only after the soft-launch gates pass.
- **Public name (Daniel, 2026-11-29, R-0064): "Aura Arcade".** No player-facing text says "mog" (slang from looks-ranking culture). Ids, remotes, tags, `Config` keys, saved keys and module names keep it. Daniel renames the place in Creator Hub at publish. This replaces the two earlier names below. History: **"The Mog Arcade"** (Daniel, 2026-11-01), open to suggestions. **Changed 2026-11-03: the game is "The Aura Arcade" and the duel is an aura battle** (player-facing text only, `a4d0155`; ids, remotes, tags, `Config` keys and saved keys keep "mog"/`Aura`, and the Studio place is still called "The Mog Arcade" until Daniel renames it). The new name is not yet checked on Roblox search, the stores or trademarks, and the ad-moderation note below now applies to "aura" instead of "mog"; the history below is kept as written. Before publishing: check it on Roblox search, the app stores and trademarks, and expect an ad-moderation check on "mog" (docs/launch-checklist.md section 3a; the fallback word is "Flex"). "Arcade Cafe" stays the internal place name.
- **Audience:** 13-15 lead, younger players welcome. The public title and description do not use "Hangout" (that would classify the game as a 16+ social hangout).
- **Arcade:** laid out like a real arcade (entrance attractors, genre clusters, a main loop, a prize hand-off), with a shared daily arcade pool so more games add variety, not income. Eighteen games over three waves, built on a few shared engines.
- **"Mog / flex":** "mog" means outplaying a friend in an opt-in skill duel (a cartoon confetti pop, no damage); "Flex" is a score earned by play, and in a tournament it is paid only to players who finish their matches (decided 2026-11-01: walking out of a played match or letting it time out earns none). Cosmetics never add power, and nothing bought with Robux affects a duel. A cosmetic may change how a stop is celebrated, never how it is scored.
- **Loop (decided 2026-11-01):** a persistent arcade where players play and chill as before, plus a Mog Arena in the middle that runs optional mog tournaments every 10-15 minutes (2-minute sign-up, 4-player brackets filled by NPC regulars, NPC spectators) and casual one-tap challenges, played in a private aura ring far from the venue while others see the player idling (decided 2026-11-03; the arena stage hosts tournaments only, and anyone can watch a tournament but not a private battle). An aura battle is a best-of-3 Timing Clash (R-0043, decided 2026-11-12, replacing rock-paper-scissors): both players stop a sweeping meter as close to the centre as they can; the closer stop wins the round (exact ties replayed, at most 5 rounds). Equipped emotes, hats, back items and pets give the entrance, finishers and crowd reaction; battle moves (R-0046 slice A, decided 2026-11-13, not built) are three equipped moves per player (Entrance, Round, Finisher) performed by their avatar at those fixed beats, with six rarities as a look only that never change a stop, a round or aura; a worn themed set adds a little battle aura inside the caps. The loser is launched by the booth cannon (a cartoon stunt double, no damage). Pitch: "Play arcade games, win style, mog your friends in the arena." See `docs/arcade-plan.md` sections 3c and 3d.

- **Arcade crowd (arcade-life-crowd, built 2026-11-03; Daniel: "more npcs walking around the arcade ... a wider variety of outfits"):** in the redesigned arcade six named regulars (tagged, challengeable to an aura battle) and 18 unlabelled extras walk the aisles (scenery: no prompt, no name tag, never in a list, a bracket or a challenge, so they are not passed off as players). Every walker has a stable, palette-true outfit (`NpcLooks`: colour-blocked sleeves, shorts and shoes, size bands, Common/Rare hats and back items; nobody wears a Legendary, Epic only on the named six), and no two neighbours look alike. They play standing at cabinets and step away when a player sits or comes close, watch the arena screen, sit on the plaza benches, look at the prize wheel and stop to wave at each other, and never stop on seats, doors, the arena mouth, the stage or the wheel's sight line. At most 8 walk and 16 animate at once; at graphics quality 1 to 3 a client hides far extras (`CrowdLod`). Rigs never push players or each other (collision groups `Regulars` and `Players`). Plan and numbers: `AisleWalkPlan.Tuning`, the pack `docs/cards/arcade-life-crowd.md`.
- **Mog flow (MG1, built):** `MogFlow` (pure rules) + `MogService` (server) + `client/Mog.luau`. Challenge and accept every time, Duels off (saved), block list reported by the client (unknown list = blocked), friends-only until an age signal exists, decline cooldown per pair, rate limit and gap, remote throttles, exact ties replayed (at most 5 rounds; the server judges a stop from its own clock and a client sends only the round number), the loser's stunt-double clone from a cartoon cannon (cap 6, confetti at the cap), preset callouts only, report with preset reasons, no tallies, no tickets. Equipped emotes are saved in `profile.mogSlots` (emotes only; move slots take their own family). When slice A is built (decided 2026-11-13) the battle loadout is saved in `profile.moveLoadout` (three beat slots; moves from the `BattleMoves` registry and linked catalog emotes) and `profile.mogSlots` is kept but no longer read for the clash. Studio-only practice bot: `DevCommands("mog", "win"|"lose"|"random")`. Open: reports are only logged, NPC regulars (NPC1) and the arena stage (AR3) plug in later, tie-break flourish input.
- **Battle moves (R-0046 slice A; decided 2026-11-13, not built):** a collection with its own registry (`BattleMoves`), separate from the wheel catalog: never a wheel prize, never sold, never traded. A loadout has 3 beat slots (Entrance, Round, Finisher). Moves have no score effect (the effects flag stays off) and are a look only. A new player claims at most 3 free starter rolls once, one per beat, Common and Uncommon only, odds shown; a duplicate adds a display-only mastery number. Rare to Mythic moves stay hidden until slice B gives them a source. Ten names were replaced with original ones and pass a policy check before the feature is switched on.
- **Mog as a directed cutscene (Daniel, 2026-11-01; plan in draft):** the pick panel, reveal text and end card become a camera-directed scene in a private aura ring (casual, since 2026-11-03; it began on the challenge pad) or on the stage (tournament). Each round is one Stop button over a sweeping meter (R-0043, 2026-11-12; the Rematch and Done pedestals stay at the end), and the opponent sees only that a stop has locked, never where; exact ties are replayed. The round timer is a ring of lights; the score is pips over each head; callouts are world signs. Only a small Leave pill and a Report flag stay on screen. The challenge card, the Mog menu and the report sheet stay as UI. Rules, fairness (every move animation speed-normalised to `MoveSeconds`) and every policy condition are unchanged. Full, Calm and Off camera modes. Storyboard, tech design and cards MC1-MC7: `docs/mog-cutscene.md`.
- **Money:** direct fixed-price cosmetics are allowed alongside ticket packs and the wheels (odds always shown); no pressure or loss framing.
- **Venue redesign (decided 2026-11-01, plan in draft; replaces the AO arcade overhaul):** the whole venue is rebuilt around a much larger Arcade as the main building, about 2.5x today's area, in a 480 x 390 venue. The look is a neon 80s mall arcade at night: a promenade lobby, the Arcade laid out like a real arcade (attractors at the door, genre clusters, a main loop, a Prize Hall for redemption with a reserved claw zone for CLAW1, a party room, a retro corner), and a sunken arena bowl with a stage, thrust, balcony and big screens. The arena is built as a film set for the mog cutscene (`docs/mog-cutscene.md`). The other zones stay as features but move, and some merge (Lounge, Stage and DJ become one Show Lounge). Stations keep their names, `GameType`, tag and seats but move; the layout becomes pure data (`VenueLayout`), from which the regulars' aisles are generated; StreamingEnabled is switched on. Claude makes the assets with Studio's generators (a few heroes may go to the 3D modeler). It is built in 10 stages (VR0-VR9) in a copy of the place, then published over the live place. Plan, budgets and open questions: `docs/arcade-redesign.md`. AO1 (built) stays until the cutover; `docs/arcade-overhaul.md` is superseded.

## Prize wheels
- **Ticket wheels** (`Config.Wheels`): Basic, Epic and Super Epic. Pricier wheels weight rarer tiers more heavily.
- **The wheel list** has four cabinets: Basic, Epic, Super Epic and the season wheel, last. The season cabinet shows "Coming soon" while `Config.Season.Open` is false or its pool misses a rarity (R-0056). The odds list stays open to the player.
- **Seasonal wheel** (`Config.Season`): rotates about every 3 months. *Decided 2026-10-30, built by card A3c:*
  - paid in tickets (`Config.Season.cost`, 150 tickets), never Robux. **Daniel must confirm the price.** The ticket wheels cost 50, 100 and 250 tickets, so the season wheel sits between the Epic and Super Epic wheels. The analysis is in `docs/reviews/season-wheel-price-economy.md`. The fallback price is 125
  - season items are "season-first", not exclusive forever: they debut on the seasonal wheel and join the ticket wheels when the season ends, so nothing can be missed for good
  - no countdown or end date on the wheel. The copy says the prizes join the main wheels later
  - Season 1 opens 3–4 weeks after launch, not at launch
- **Rolls happen on the server.** The server rolls a rarity by the odds, then an item within that rarity. The client only animates to the result.
- **Duplicates** refund tickets by rarity (`Config.DuplicateRefunds`). Refunds and spin costs go through `DataService.addTickets` like every other ticket change (decided; built by card A2).
- **Big wins:** Epic and Legendary wins are announced to the server (`Config.AnnounceRarities`). *Decided 2026-10-30 (card A3b): Legendary only.* Epic wins come up often enough that a server-wide message works as an advert for spinning. *Added 2026-10-31 (card W2):* a Legendary win also flashes the venue wheel gold and shows the winner on its sign. Ordinary spins turn the venue wheel without showing who spun or what they won.
- **Paid random items:** tickets can be bought with Robux, so every wheel counts as a paid random item. The odds are shown before every spin, and `ShopService` hides all Robux products where `PolicyService` restricts paid random items. *Decided 2026-10-30 (card A3b), required by Roblox's policy before launch:*
  - every wheel has a "Prizes & odds" list showing every item it can drop and each item's odds as a percentage
  - a wheel with an empty rarity can't be spun. It shows "Coming soon" rather than quietly moving that rarity's odds onto the others

## Cosmetics
- **Kinds** (`src/shared/Catalog.luau`):
  - pets that follow the player
  - hats and back items worn as accessories
  - animations that replace idle, walk or sit
  - emotes played from the Emotes menu (disabled while seated)
- **Equipping** is done in the Customize menu and persists between sessions.
- **Cosmetic only:** nothing gives an advantage in any game.
- **Status: the catalog is still placeholders.** Every item is `test = true`. Making a real launch set is the top priority (see `docs/review-2026-10-30.md`). The `cosmetic-catalog` skill describes how items are made and added.
- **Launch set** (decided 2026-10-30; cards A4a–A4j, sized by the economy-analyst's 90-day simulation):
  - **Ticket pool: 150 items** (60 Common, 45 Rare, 30 Epic, 15 Legendary; updated 2026-11-02 from the original 40-item plan of 16/12/8/4, see `docs/cosmetics-plan-150.md`), shared by all three ticket wheels. The per-kind table below is the original 40-item split:

    | Kind | Common | Rare | Epic | Legendary | Total |
    |---|---|---|---|---|---|
    | Pets | 3 | 3 | 2 | 1 | 9 |
    | Hats | 5 | 3 | 2 | 1 | 11 |
    | Back items | 4 | 3 | 2 | 1 | 10 |
    | Animations | 2 | 2 | 1 | 0 | 5 |
    | Emotes | 2 | 1 | 1 | 1 | 5 |

  - **The minimum to launch is 30:** 3D waves 1–2 plus both animation waves. If wave 3 isn't ready, it ships in weeks 3–4.
  - **Season 1 pool: 12 items** (4/4/3/1), opening 3–4 weeks after launch.
  - **A drop of about 10 ticket-pool items around day 35** (moved up from day 45 on 2026-11-01 after the X2 re-run: with quests and the gift the heaviest players reach about 80% of the collection by days 30 to 44).
  - **Every rarity has at least one item in every pool.** The ticket pool has at least 2. A Lune spec enforces this.
  - **Rarity look:** the `cosmetic-catalog` table. Common is simple and matte; Rare has a blue Neon trim; Epic has a distinct silhouette, purple accents and one gentle particle effect; Legendary is a gold-accented showpiece with a particle aura or trail. Emote rarity shows in length and choreography, since emotes carry no effects.
  - **Item icons:** a transparent PNG per item. The UI draws the rarity glow behind it, so icons don't need recapturing if the rarity colours change.

## UI/UX
The style guide is the `hangout-ui-style` skill.

**HUD (as built 2026-11-03, `docs/ui/hud-doors.md`):** the ticket counter with the shop plus docked on its end (the number never shrinks below 20 px; 123,456 shortens to 123K), a top-right row of labelled doors (Style, Emotes, Battle, Help), Goals stacked above Gift at the bottom left and a big Spin! at the bottom right. Every door has a word, the door words share a baseline and no door has a tooltip that repeats its word. The door "Arena" is now labelled **Battle** (Daniel, 2026-11-03: "Arena" was ambiguous). **Spin! halo:** a soft halo breathes behind Spin! only while a first wheel is affordable and nothing else is open; this is a recorded exception (Daniel, 2026-11-03) to the earlier rule that a prize wheel never pulses. **Icons:** real image assets for game screens reverse decision D10 of `games-ui-overhaul` (icons drawn in code now, PNGs later): the games UI refresh uses one shared set of images (`docs/ui/games-asset-list.md`); the HUD keeps its drawn icons (a tick is an outlined sticker, not two lines).

**Game screens:**
- **Board games:** turn display, timer, Forfeit.
- **Arcade games:** score and Forfeit.
- HUD buttons hide while a game is open.

**Results panel:** winner, tickets earned, and a note when diminishing returns reduced the payout.

## Monetization
These are developer products (`Config.Products`), owned by the group Aether Sim Studio: Small is id 3724359636, Medium is id 3724360225.

*Launch list (decided 2026-10-30, card A3a).* Prices are set on the Creator Dashboard. Config holds the IDs and the expected price.

| Product | Effect | Price |
|---|---|---|
| Ticket Pack (Small) | 100 tickets | 50 R$ |
| Ticket Pack (Medium) | 300 tickets | 150 R$ |

**Removed for launch (decided 2026-10-30):**
- **The Large pack (800 tickets).** It's about a month of casual play in one purchase, and nothing needs it. It could return later at the same flat rate (800 for 400 R$), but only if analytics show demand.
- **The timed 2× Tickets boost.** It shows a countdown on a paid item, and the same price buys anything from 0 to about 1,000 extra tickets a week depending on play style. A non-expiring "Ticket Doubler" (card A3d) is parked. It's not for launch, and it may not be built at all.
- **The Robux Seasonal Wheel spin.** It was the only route to season items, its odds weren't shown at purchase, and its button sat where the Spin buttons sit. The seasonal wheel becomes a ticket wheel (card A3c).

**Shop access** (decided 2026-10-30):
- The ticket counter's "+" chip, and tapping the counter to open the shop, start after the player's first wheel spin. Before that, tapping the counter opens the Prize Wheels.
- Restricted players never see the "+" chip. For them, the counter always opens the Prize Wheels.
- The shop footer says what tickets are for (prize wheels with random prizes, each listing its prizes and odds) and that everything can be earned by playing.
- **Release gate:** live servers sell no ticket packs while any ticket wheel still holds placeholder (`test`) prizes.

**Paid random items** (built 2026-10-30, cards A3a and A3b, after the `roblox-policy-compliance` review):
- Every wheel has a "Prizes & odds" list: every prize, its rarity's odds and each prize's odds, rounded to 4 places below the first non-zero digit, with the note "Odds are rounded, so the odds shown may not add up to exactly 100%."
- A wheel with an empty rarity can't be spun, so published odds are always the real odds.
- **A menu wheel's face shows its own odds** (decided by Daniel 2026-11-02, card `wheel-engaging`, replacing the old rule that the spin never colours equal slices): one arc per rarity sized by its percentage, so equal slices are never coloured by rarity. The spin stops inside the arc of the rarity the server rolled, and its last 20 degrees never cross a higher rarity (the margin was 30; Daniel lowered it on 2026-11-02 so Common on Super Epic keeps about 12 degrees of landing variety) (no near miss). The floor wheel in the Prize Hall shows no rarity colours; four prize pedestals beside it show one real prize per rarity, the same size, swapped every 10 minutes with no timer shown.
- **The reveal never offers a one-tap respin** (decided 2026-10-31, card S2): it shows a back icon with "Wheels" (the list with odds and costs; one word, changed 2026-11-02 from "Back to wheels") and "Done", so every spin starts from the odds and cost, and it never links to the shop.
- **Bought tickets are tracked** (`paidTickets`, `TicketWallet`). Spends use bought tickets first. Where paid random items are restricted (or the policy lookup hasn't answered), wheel spins may only use tickets earned by playing; bought tickets still buy snacks. A duplicate refund from a spin paid with bought tickets counts as bought.
- Only Legendary wins are announced server-wide.

Products are granted only through `ProcessReceipt`, which removes duplicate receipts. *Decided 2026-10-30 (cards A1, A2):*
- PurchaseGranted is returned only after a successful save that includes the PurchaseId, including for a receipt already seen.
- No purchase is granted to a temporary profile (data store down) or one that has lost its session lock; Roblox redelivers it later.
- Restricted players' receipts are still granted. The restriction blocks prompting only, so nobody pays and gets nothing.
- A policy lookup that fails or is unclear counts as restricted.

## Tech and anti-exploit
- **The server decides everything that touches tickets.**
  - Clients send inputs only.
  - Arcade games predict on the client with the shared `Sim/` code.
  - Snake and Snack Drop are replayed on the server from a seed.
- **Rides** (decided 2026-11-13, R-0044, not built): the driver owns his car's physics; the server checks bounds, speed and tilt at 5 Hz and parks a car that breaks them; ride vehicles never collide with avatars.
- **Save data** is in `DataService`: retries, autosave and a session lock. *Built 2026-10-30 (card A1, hand-rolled rather than ProfileStore):*
  - Same store and key (`PlayerData_v1`, `u_<UserId>`). Each save carries `schemaVersion` (2) and a `session` lock `{ id, job, t }`.
  - Loads and saves use `UpdateAsync` that reads the stored value. A server writes only while it holds the lock.
  - The 60 s autosave is the lock heartbeat. A lock older than 180 s can be taken over. A joining server waits up to 30 s for a held lock, then kicks with a reassuring message.
  - A save with a newer `schemaVersion` is never loaded or overwritten. Additive fields need no version bump: a server on an older build writes back fields it doesn't know unchanged.
  - A purchase is confirmed to Roblox only after a save holding its PurchaseId has succeeded.
  - Publish with "Migrate to latest update" (or shut down all servers) when the save format changes.
  - Data store down: a temporary profile, with spins and purchases paused and a toast saying existing tickets are safe.
  - Players can't sit until their profile has loaded.
  - Lock, schema and receipt rules are pure modules with Lune specs (`SessionLock`, `ProfileSchema`, `ReceiptRules`).
- **Offline checks:** `scripts/check.sh` runs the type check, lint, formatting check and Lune tests. Wheel odds are checked over 50,000 seeded rolls (card A2).

## Measurement
*Built 2026-10-30 (card A5).* Server-side `AnalyticsService` events, never sent from Studio (Studio keeps the last 50 for `DevCommands("events")`). The plan lives in `src/server/AnalyticsEvents.luau`, which `analytics.spec` checks against Roblox's limits:
- **Onboarding funnel, 8 steps:** Joined, FirstSit, FirstMatchStarted, FirstMatchFinished, CanAffordSpin, FirstSpin, FirstEquip, FirstMogFinished. Each is logged once per player and in order, with the playtime when it was reached (`OnboardingTime`). Temporary profiles log no steps. Steps may only be added at the end of the list. There's no purchase step, on purpose.
- **Economy:** one resource, `Tickets`. Every change goes through `DataService.addTickets` with a reason, and is logged as a Gameplay, IAP, Refund or Shop transaction with a per-game, per-pack, per-wheel or per-snack SKU. Dev grants are never logged.
- **Custom events (27, the list is `AnalyticsEvents.CUSTOM_EVENTS`):** MatchStarted, MatchFinished, MatchScore, SeatWaited, PayoutLimited, WheelPrize, CosmeticEquipped, PerkEquipped, OnboardingTime, DataSession, QuestDone, DailyGift, AuraTake, AuraPassiveDay, BallPitVisit, BallPitSeconds, TournamentSignup, MogStarted, MogFinished, MogRematch, MogMoveSet, ArenaVisit, SessionEnd, PerfPing (telemetry P1), DeviceInfo, PerfFps, PerfMemory (telemetry P2, `MatchDevice` is not built). Fields never hold names, UserIds or item ids.
- **Telemetry (card live-telemetry, built behind `Config.Telemetry.Enabled`, off):** a server-chosen sample (`UserId % 100 < SamplePercent`), fixed-word fields, no identifiers or free text. Roblox's own Creator Hub dashboards come first for device frame rate and memory. P1 is server only: the run number in `MatchStarted` field 2, `SessionEnd` and `PerfPing`. P2 is the sampled client report (one remote, off until Daniel signs the policy review).
- **Built with X2 and B1b:** transaction SKUs `Quest_Daily`, `Quest_Weekly` and `Gift_Daily`, and custom events `QuestDone` (goal kind, daily or weekly, playtime bucket) and `DailyGift` (ready or claimed, stamp, playtime bucket). Quest share is defined as quest tickets over total daily tickets including the daily gift, with a retune trigger at 30% for quests alone and 50% for quests plus gift (the casual baseline is 35%). Gift share is `Gift_Daily` over all ticket sources (about 10% for a casual player).
- **Purpose:** replace the economy simulator's guesses (match lengths, scores, win rates, play mixes) with real numbers before B1. The data must never be used to target spending at young players.

## Legal and IP
Every game uses public-domain rules or generic mechanics with original names and art. Avoid "Connect Four", "Pong" and close variants, "Breakout", "Brick Breaker", "Block Blast" and "Fable". Also avoid the name of the pitched slingshot minigame (it stays in the Trello card only; the original game is Fizz Float, decided 2026-11-13, R-0027). Check the final names on Roblox and the app stores before launch.

## Open questions
- [x] Launch cosmetic catalog: how many items per kind and rarity, and the visual language for each rarity. *Decided 2026-10-30:* 40 items in the ticket pool (16/12/8/4), with 30 as the minimum to launch. A 12-item Season 1. The rarity look is the `cosmetic-catalog` table. See Cosmetics.
- [x] Robux prices for the packs, boost and seasonal spins. *Decided 2026-10-30:* 100 tickets for 50 R$ and 300 for 150 R$. *Changed 2026-11-29 (R-0065):* Medium gives 350 tickets for 150 R$. No Large pack, no boost and no Robux seasonal spins at launch. See Monetization.
- [x] Season 1 theme: a winter "Snow Day" set, not tied to any holiday. Season 1 opens 3–4 weeks after launch.
- [x] Art pipeline for the launch set. *Decided 2026-10-30:* Studio `generate_mesh` is the primary pipeline while there are no Tripo credits (the 3D modeler agent is Tripo-only); simple items may be hand-built from parts; no Creator Store free models. Neon trims and one particle emitter are added in Studio per the rarity look. Icons are captured on a green backdrop in Studio, keyed to transparent PNGs and uploaded. Claude drafts the animations; Daniel publishes them, because the place belongs to the group "Aether Sim Studio" and animations must be owned by it. **Watch:** generated meshes, textures and icons are uploaded to Daniel's user account, not the group; check that they load on the live game after the first publish.
- [ ] **Public title before publishing.** Roblox treats an experience whose title or description mentions a social hangout as a social hangout, which limits it to 16+. Either publish under a title without "Hangout" that leads with the games (and answer No in the questionnaire), or accept 16+. The place is already called "Arcade Cafe".
- [x] Free art sources (decided 2026-10-31). Studio AI generators (`generate_mesh`, procedural models, texture and material generators) plus CC0 packs (Kenney, Quaternius) that Daniel downloads and imports with the 3D Importer into `ReplicatedStorage.Assets.Venue`. **No Creator Store free models** (backdoor scripts found in café models). Tripo and Meshy free tiers are unusable: Tripo's free outputs carry no commercial rights, and Meshy's are CC-BY. UI icons: Lucide, Tabler or Phosphor (MIT) or Kenney UI (CC0).
- [ ] Progression beyond cosmetics: collections, personal bests, daily goals, badges? *Proposed 2026-10-31:* X1 (personal bests), X2 (quest board), R4 (secrets and badges), alongside B4 (collections). *X2 re-specced and approved 2026-11-01* around return days (see Economy rules).
- [ ] Social features: rematch, spectating, shared goals? *Proposed 2026-10-31:* the roleplay cards R1–R9; C1 still covers rematch and spectating.
- [x] Prize counter stock (R4). *Decided 2026-10-31:* 9 counter-only items at fixed prices from 100 to 1,000 tickets; the wheel pool is unchanged.
- [x] Hangout Phone (R5) replacing the HUD button column, with Spin! and Shop reached from the phone and the ticket counter. *Decided 2026-10-31:* yes, after R1–R4 give it enough apps.
- [x] Corner radius for the G1 game kit buttons. *Decided 2026-10-31:* 16 (the style guide's general scale stays at 12).
- [ ] Roleplay and the age rating. Jobs, party booths and a phone make the game read more like a social hangout. Keep the public title and description game-led (see "Public title" above) whatever features ship.
- [ ] Copies per game for 24 players (`Config.CopiesPerGame` = 3).
- [ ] Final name for Brick Buddies.

**Decided:**
- Snake pays from the shared daily arcade pool.
- Only Legendary wins are announced server-wide (changed 2026-10-30, card A3b).
- Spell Volley is now Bagel Tennis.
- The economy is fair-first.
