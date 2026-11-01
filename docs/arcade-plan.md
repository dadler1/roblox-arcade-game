# Arcade plan v2 (approved 2026-11-01)

Status: **approved by Daniel, 2026-11-01** as the direction. Nothing in it is built yet; cards are in the Trello Backlog. Decisions made while writing it: soft launch early; **persistent arcade with optional periodic mog tournaments in a central arena (section 3c)**; 13-15 lead audience (younger welcome); direct fixed-price cosmetic sales are OK; the "mog / flex" vocabulary (opt-in skill duels, scored in Flex points earned by play, never by cosmetics); versus cap stays at 60; cabinet boards keep 5 rows; venue plan sections 1-2 approved with the Arcade provisional until this plan lands.



Evidence quality is flagged **H** (Roblox or SEC primary), **M** (credible third party), **L** (blog or vendor; treat as a hypothesis to test).

## 1. Evidence base (what the numbers say)

| # | Statistic | Source | Conf. |
|---|---|---|---|
| 1 | Age-checked DAU: **35% under 13, 38% 13–17, 27% 18+** (7 days to 31 Jan 2026). Applies to age-checked users only | Roblox Q4 2025 shareholder letter | H |
| 2 | Q4 2025: DAU 144M (+69%), hours +88%, FY bookings $6.8B (+55%). Growth is led by 13+ (Newzoo: 13+ up 54% vs under-13 up 22% in Q2 2025) | Shareholder letter; Newzoo summary | H/M |
| 3 | **Ads are not served to under-13s.** 1 ad credit = 263 Robux (RDC 2025; docs still say 285). Third-party estimate 4–12 Robux per visit (Roblox claims much cheaper) | Roblox ad standards, Ads Manager docs, RDC recap, Rowatcher | H/L |
| 4 | **Recommendation ranking signals:** play-through rate (heaviest), qualified play sessions per user, **retention D1, D2–7, D8–28**, **first-play bounce rate**, **co-play days with friends**. Playtime counted to **60 min per user per game per day**. Only users who arrive via Recommended count for ranking. Experiences that closely resemble existing ones are de-prioritised | Roblox discovery docs | H |
| 5 | Median session length fell **36 → 26 min** (2023→2025). Games with median session **under 6 min: ~6% D1 retention, ARPPU under $1**; **19+ min sessions: double-digit D1**. Low-engagement titles: under 5% D1, under 2% D7. Top-tier ARPPU above $6, average transaction $3–4. Nearly **40% of players alternate PC and mobile** | InvestGame/GameAnalytics 2025 Roblox benchmark | M |
| 6 | Roleplay and simulator are roughly 28–35% of concurrent players; the average simulator has ~50 CCU vs ~133 for roleplay; arcade-style single titles are modest in concurrency. Escape/obby and "brainrot" styles are surging | RoLearn, RoWatcher, creation.dev | L |
| 7 | Engagement-Based Payouts pay creators by Premium users' time in the experience, on top of other income | Roblox docs, 10-K | H |
| 8 | Real arcades: redemption games are about **38–65% of game revenue** (sources conflict); typical **payout/prize cost 20–30%** (range 15–35% by game); the most entertaining games (skee-style lanes) should carry the **lowest** payout; spend per visit about $12–92 depending on venue | Betson, RePlay, IAAPA-adjacent, aggregators | M/L |
| 9 | Real arcade layout: group similar games, open free-flow floor, the entrance sets the tone, keep well-lit machines near the front, prize centre close but separate (a cited paper used ~12 ft), revisit the layout about every 3 months | Group Pinnacle, Betson, Wahlap, RePlay | M |
| 10 | **No reliable numbers exist** for: daily-login uplift (one case study +5.8 pts / ~12% relative D7; "30–50%" claim unverified), friends effect ("3x D1 / 5x D30", unverified), leaderboard effect (unquantified vendor claim) | various | L |

Consequence: design with the H items, and **A/B test every L item** (holdout groups) rather than trusting it.

## 2. Teardown v2 (ranked, each tied to evidence)

| # | Risk | Evidence | Mitigation | KPI to watch |
|---|---|---|---|---|
| 1 | **Cold-start tables.** 5 of 10 games need a second human; at low CCU they sit empty | Co-play and retention are ranking signals (#4); solo cabinets are fine | **Bot opponent** for board games and Bagel Tennis (reuse each Rules module's `randomMove`, then add a light heuristic); "waiting" invite prompt | Median seat wait; share of board matches vs bot |
| 2 | **Sessions too short.** Our rounds are 45–90 s; sessions under 6 min mean ~6% D1 | #5 | Design the session, not just the round: ticket goal (first Basic spin at 14 min), challenge chain, boards, daily goal, many different machines so "one more try" has somewhere to go. Aim for a median session of 19+ min | Median session, D1/D7/D8–28 |
| 3 | **Audience and rating.** "Hangout" in the title/description = social hangout = 16+; ads only reach 13+ | #1, #3 | Public title and description without "Hangout"; lead with games and the arcade; 13–15 lead | Age mix in dashboard; CTR |
| 4 | **Revenue gate.** Catalog ~15 real items vs 30 minimum; shop gate closed until real; sessions drive ARPPU | #5 | Finish catalog waves (cards A4e–A4g); direct cosmetic sales; ticket sinks (prize counter, season wheel) | Payer conversion, ARPPU, avg transaction |
| 5 | **Scope vs launch.** Rebuild + many games before first player data | #2, #5 | Soft launch on the current 7 games plus 2–3 quick new ones; expand from retention data | Time to first public build |
| 6 | **Originality de-prioritisation** | #4 | Original names/mechanics and our own theme; avoid cloning big Roblox arcades | Impression share |
| 7 | **Economy inflation if games multiply.** Per-game caps (20 each) would multiply the 90/day ceiling | Economy-analyst report | One **shared arcade cap** (section 6) | Share of players at cap |
| 8 | **Tech/ops:** no real 2-player test through the MCP, venue only in the place file (not git), mobile performance (40% cross-device), Rojo plugin dependence | #5 | Back up the place file; budget parts and lights; a real two-client test before launch | Crash/error rate, FPS on mid phone |
| 9 | **Compliance:** paid random items (odds 4-decimal rounding flagged earlier), Brazil under-18 restriction, ad review rules | Policy review | Re-check before publish; direct sales help restricted accounts | Policy checklist |

## 3. Audience and branding (decided: 13–15 lead, younger welcome)

- **Why:** 73% of age-checked DAU is under 18, growth is in 13+, and paid ads can only reach 13+. Our loop (play, win, show off) suits the tween/young-teen friend group.
- **Public name/tagline:** drop "Hangout"; lead with the place and the games ("Arcade Cafe" direction; check trademarks). Promise: "Play games. Win tickets. Show off your style."
- **Look:** keep the neon-arcade look (dark venue, neon accents, chunky UI); add a friendly ticket mascot for warmth; replace emoji with the painted icon set (A4d); less text; cosmetics as the hero in the icon and thumbnail; shareable moments (photo booth, win celebrations, Show Time).
- **Guardrails:** no casino styling, odds always shown, no pressure copy, kid-safe tone.
- **Validate:** after the soft launch read the dashboard age breakdown; test ad creatives with age targeting 13–17 vs 18–24.

## 3b. Brand hook and clippable moments (Daniel's direction: "Flex", opt-in duels, built to be clipped)

**Decision recorded (Daniel):** the vocabulary is **"mog / flex"**. **"Mog"** is the verb for winning a duel ("mog your friends at the arcade"); **"Flex"** is the score (replaces "rizz"). "Rizz" is dropped (flirt connotation). Guardrails that keep "mog" safe for a young audience: it always means *outplaying someone in a skill duel*, never outshining their looks or cosmetics; no equipped-item power and no Robux-bought advantage; opt-in only; no public rank list. Working tagline: "Mog your friends at the arcade", to be A/B tested against "Win it. Flex it." in the soft launch and checked against Roblox's ad and thumbnail moderation and trademarks before any ad spend (the slang's origin is looks-ranking culture, so we watch report rates and parent feedback, and can fall back to "Flex" alone).

**Flex score (earned by play, never bought):** Flex points come from skill and participation: duel wins, high scores and personal bests, streaks, showing up (daily), Show Time spotlights. **Equipped cosmetics change how a flex looks, never the score.** No Robux-bought or random item adds power, so there is no pay-to-win and no paid-random-item exposure. Shown as a personal meter and a profile badge; no public rank list.

**Flex Duel, where you "mog" a friend (opt-in, head-to-head, skill-based):**
- Two players both accept a duel at a Duel Pad (in the Party Pit and next to the Show Time stage). A short skill round decides it (reuse the cheapest engines: Mole Mallet or Target Gallery run as a two-player race on the same seed, validated like every other score).
- **Clippable payoff ("MOGGED!"):** the loser's avatar does a cartoon **pop into confetti and ticket-shaped stars** (no gore, no damage, instant respawn at the pad), the winner gets a spotlight, a camera push-in, a short announcer line and a victory emote; the loser gets a consolation emote and a one-tap rematch. Crowd reacts with hearts and claps (no counts, no ranks).
- **Safety rails:** both sides must opt in every time; a "Duels off" toggle; cooldown; no duels outside the pad zone; no text insults (preset lines only); pays no tickets (no farming or collusion); nothing carries between rounds.
- **Policy check before building:** a cartoon confetti pop is not realistic violence, but confirm with the policy review and the Maturity and Compliance questionnaire (violence answers) and keep the effect tame.

**Clippable-moment kit (cheap, reusable, helps streamers and short-form video):**

| Moment | Trigger | Why it clips |
|---|---|---|
| Flex Duel pop | Duel result | Short, loud, readable in 3 seconds |
| Board takeover | Beating the all-time #1 on a cabinet board | Lights, confetti cannon and announcer; name goes on the Top Scores wall |
| Legendary reveal | Wheel Legendary (already announced server-wide) | Existing spectacle; add camera shot |
| Show Time runway | Scheduled every 15 minutes (R1) | Built-in event streamers can plan around |
| Perfect run | Max-score or no-miss round on a cabinet | Slow-mo replay card |

**Streamer and creator enablement:** a spectate/replay camera for the last duel and big wins, a **streamer mode** (hides personal UI), a join-friend code and a "Show Time" schedule, plus a creator kit (key art, mascot, press page). Evidence is directional only: trend reports claim one mega-creator video can bring 50k–500k visits in days and that well under 1% of new games pass 100k visits organically (both unverified); Roblox says developers carry most marketing themselves. Treat creator seeding as a measured experiment inside the soft-launch budget (Robux spend can include creator sponsorship only where Roblox's ad and disclosure rules allow it).

**Cost and fit:** Flex Duel is size M on top of a two-player Mole Mallet/Target Gallery race, clip kit S, spectate camera S; they slot into Phase 2 beside the arcade rebuild. KPIs: duels per session, rematch rate, shares or clips per 1,000 sessions (via Roblox's share tools and creator reports), visits from creator links, and complaint/report rate on duels (must stay near zero).

## 3c. Loop decision (Daniel, revised 2026-11-01): persistent arcade with optional periodic mog tournaments

Decided: the venue stays a **persistent arcade** where players play, chill, use the board tables and spend tickets as they do today. A **Mog Arena in the middle of the arcade** runs **optional mog tournaments** at a regular interval. Nobody is ever forced into a round. (This replaces the earlier fully round-based loop. The reasons: no pressure on people who just want to play, the venue's identity stays, the tournament can always run because NPCs fill it, and it is much cheaper to build.)

**One identity.** Pitch used everywhere (title, icon, thumbnail, tutorial): **"Play arcade games, win style, mog your friends in the arena."** The coupling that keeps it one game:
- What you win in the arcade (tickets, cosmetics, emotes) is what you flex in the arena; the first mog shows something you just earned.
- The arena sits in the middle of the arcade, visible from every aisle; its big screen shows live arcade highlights (top scores, rare wins) between matches.
- One cast: NPC regulars play cabinets around the arcade and compete in the arena.
- One visual language and announcer voice.
- Check: in the first-session playtest and soft launch, can a new player describe the game in one sentence after about three minutes?

**Mog tournament (optional):**
- **Cadence:** every 10-15 minutes a bell and announcer open a **2-minute sign-up window** at the arena podium (a calm timer, no alarm styling).
- **Format:** a 4-player single-elimination bracket on the main stage (two semi-finals and a final, about 60 seconds each, so about 3-4 minutes in total). Real players sign up; **NPC regulars fill empty spots**, so the tournament always runs, even for one player. Eliminated players spectate and cheer with hearts and claps (no counts, no ranks). A bracket can be 4 players of any mix.
- **Spectators:** NPC regulars fill the bleachers (about 10 animated NPCs on a cheap rig plus a flat silhouette backdrop, to stay inside performance budgets); real players join the crowd.
- **Rewards:** Flex points, a champion banner on the arena screen, and cosmetic drops within caps. No tickets from a mog, no wagering.
- **Casual challenges stay:** a player can challenge any other player outside a game at any time; the target accepts in one tap (declined mid-game or with Duels off). A challenge pad next to the stage is the cinematic spot. NPC regulars always accept.
- Mog rules, emotes and the launch are in section 3d.
- **Built (TN1, 2026-11-01):** `TournamentRules` (pure state machine, Lune spec), `TournamentService` (podium prompt, stage, big screen, announcer lines in chat) and a client banner (`Tournament`). Values in `Config.Tournament`: first sign-up 120 s after server start, then every 600-900 s; 2-minute window (closes 10 s after four players are in); a played match is the ordinary best-of-3 mog; two regulars are settled by a seeded simulation and shown on the screen. Signing up moves you to the stage marks for your matches; Leave works at any time. Block list, Duels off and reports are respected (two players who block each other can't share a bracket; the refusal never says why).
- **Rewards as built:** fixed Flex points by placing (champion 25, finalist 15, semi-finalist 10), capped at 100 a day, on the profile (`flex`, `flexToday`); the champion's name goes on the big screen. **No cosmetic drop yet** (a fixed named banner or emote needs a catalog item; deferred, see the TN1 card). **Not built:** bleacher crowd of NPC regulars (CL1) and a spectator camera.

**What this changes:**
- **Layout:** the Mog Arena (raised pit, main stage, sign-up podium, big screen, bleachers, key lights, camera spots) is the central landmark; one stage is enough for the soft launch (side booths can come later). No Rush gating, no 16-station Rush floor and no board-game demotion are needed; board games stay as the calm option.
- **Economy:** unchanged. Arcade play keeps its daily caps; no per-round ticket cap. Flex belongs to mogs.
- **Server size:** launch cap of 12 (one config value), raise to 16 when average fill stays above 75-80% for two weeks and there are no performance complaints; no reserved social slots at first.
- **Cold start:** tournaments always run (NPCs), casual mogs always have an opponent (NPCs); board-game bots are no longer a launch blocker.
- **Risks:** fewer forced peaks than rounds, so the soft launch measures sign-up rate and whether NPC-filled brackets feel real (label NPCs as named regulars, never as players); watch whether arcade players ever visit the arena (the identity check above).

**Revised soft-launch priorities (supersede the phase order in section 7):**
1. Policy review (P0-5), name and icon (P0-2), odds rounding (P0-3), place backup (P0-4).
2. **Mog rules and emote skins (MG2)** and **mog flow (MG1)**: challenge and accept, booth cutscene, best of 3 reads, cannon launch with a stunt double.
3. **Tournament manager (TN1)** and the **Mog Arena** in the venue (AR3).
4. **NPC regulars (NPC1)**: arcade wandering, bracket filler, bleacher crowd, tutorial mog.
5. First-minute flow (ONB1), clip polish (CL1), launch checklist and a real two-client test (LC1); emotes per move family (A4f) in parallel.
6. After the soft launch, in this order: direct sales (DS1), mog finishers (MG3), quest board tied to mogs (X2), new games (G5-G7, X3), registry and arcade cap (AR1, AR2), seasons and the deferred hangout features.

## 3d. The mog mini-game: rock-paper-scissors reads (Daniel, 2026-11-01)

Supersedes the pose-timing score in sections 3b and 3c. A mog is **best of 3 reads**:
- Each player secretly picks one of three moves within about 3 seconds; the server holds both picks and reveals them at the same moment (freeze-frame, "super effective!" callout, crowd reaction).
- **Cycle:** Aura Farm beats Disrespect (calm presence can't be rattled), Disrespect beats Goofy (the taunt shuts the clown down), Goofy beats Aura Farm (silliness breaks the vibe). Move names, callouts and animations live in a data table so they can be swapped without code changes.
- **Ties (a clash):** broken by a short timing flourish, not a re-roll.
- **Cosmetics:** items add no score. Each player gets one **signature move** per match from an equipped emote, which wins ties. A small capped theme bonus is an optional later addition. Nothing paid for adds power.
- **Emotes are the moves' skins (Daniel, 2026-11-01).** Each move (Aura Farm, Disrespect, Goofy) is a slot, and the emote you equip in that slot is the animation you play when you pick it. Each emote in the catalog has a `moveFamily` (Aura, Disrespect or Goofy) and can be equipped only in its family's slot; everyone gets free default animations so no one is locked out. A **signature** slot takes one equipped emote of any family; it is the animation and reveal flourish for your tie-break win. The emote also sets the reveal VFX and crowd reaction, and three equipped emotes from one theme trigger a "combo reveal" cinematic (visual only). **Fairness rule:** emotes never change who wins. The server controls reveal time and every move animation is cut to the same fixed length, so no emote gives a timing or information advantage; paid and free emotes behave identically. Existing emotes are tagged into families (the mapping is part of MG2) and card A4f makes new ones per family.
- **NPC regulars** have learnable habits (one opens with Disrespect, another loves Aura Farm), so reading them is a real skill; against players it is psychology.
- **Server-authoritative:** picks are committed to the server and revealed together, so there is no timing input to cheat.
- **Art:** three move animations plus reveal VFX; original animations only (no licensed dances).
- **Categories (Daniel, 2026-11-01):** Disrespect, Aura Farm and a third; the third is **Goofy** (a proposal, renamable in the data table; alternatives Clown or Hype). This replaces Mew and L Dance.
- **Open for policy review (P0-5):** "Disrespect" is a taunt category, so its animations must be playful, preset emotes only: no text insults, no gestures with real-world offensive meanings, nothing aimed at who a player is; it is a move against a friend who accepted the mog. Fall back to a milder name such as "Sass" if flagged.

**Decided (2026-11-01):** the loop is the persistent arcade with optional mog tournaments (section 3c).

## 4. Mechanics, each reinforced by evidence

| Mechanic | Why | Evidence | How we test it |
|---|---|---|---|
| 45–90 s rounds plus a visible ticket goal and personal best | "One more run" loops raise sessions toward 19+ min | #5 | Session-length histogram; compare players with and without boards (holdout) |
| Many different machines (variety) | Real arcades cluster genres; variety extends sessions inside the 60-min counted playtime | #4, #9 | Distinct games per session |
| Co-play: bots to fill tables, party invites, Show Time | Co-play days with friends is a ranking signal | #4 | Co-play days, friend joins |
| First 60 s: hint and a seat within 15 s | First-play bounce is a signal | #4 | OnboardingTime; first-play bounce |
| Boards and personal bests (X1) | Leaderboards are a widely used retention lever but unquantified | #10 | Holdout test |
| Daily gift (B1b, sprint 4) | Direction positive, effect size unknown | #10 | 50/50 holdout on claim UI |
| Payout tiers: lowest ticket rate on the most entertaining games | Real arcades do this (skee-style) | #8 | Economy simulator |
| Caps, not rates, bind (sim: solo caps hit within ~20 min) | Easy balancing: tune the cap and variety, not 15 payout curves | Economy report | Share at cap |
| Mobile-first controls and part/light budgets | ~40% alternate PC and mobile | #5 | Mid-phone FPS |
| Direct cosmetic prices around $3–4 average transaction (about 250–500 Robux; confirm current Robux-per-dollar) | Matches top-tier transaction values | #5 | Transaction value, conversion |
| Layout rotation about every quarter | Real operators refresh floors | #9 | Seasonal cabinet swaps |

## 5. The Arcade: layout and game roadmap

### 5a. Floor plan (140 x 260 studs, centre 130,-30; x 60..200, z -160..100)

Existing (from code): Snake arc around (100,70); RunEscape x 120–148 at z 35; Racers (186,45) and (186,18); hoops (150,-135), (160,-135), (190,80); Bagel Tennis air hockey (120,-70), (140,-95), (150,15); BrickBuddies (185, -40..-72); SnackDrop x 84–112 at z -104; claws (79–100, -20) and roller lanes (78–103, -140) are decoration only. Openings: south x 105..145 (from lobby), west x=60 at z 40..64 and z -100..-76.

Proposed clusters (real-arcade principles: attractors at the entrance, genre clusters, a main loop with islands, redemption close but separate, quiet rest nook):

| Cluster | Band (x, z) | Contents |
|---|---|---|
| Entrance Plaza | x 90–170, z 55–100 | Attractor machines facing the lobby opening (Snake arc stays, brightest signage), ticket-eater mascot kiosk at (130,88), "Top Scores" wall over the entrance, welcome attract screen |
| Skill Lanes | x 70–110, z 5–50 (by the west opening z 40..64) | Ramp Roll lanes (convert the decorative roller lanes into 6 playable lanes), ring-style lane games |
| Racing Row | x 170–195, z 0–70 | Existing 2 rigs plus 2 more along the east wall (seated row) |
| Reflex and Aim Gallery | x 100–160, z -45–5 (island, 12-stud aisles) | Mole Mallet, Light Chase, Target Gallery, Bottle Splash cabinets back to back. **Taken by the Mog Arena (AR3, built 2026-11-01, x 106–158, z -46–2); these cabinets need another spot in the arcade when they are built.** |
| Sports Court | x 110–170, z -115–-55 | Hoops (Basket Toss) and Bagel Tennis tables |
| Retro Corner | x 75–115, z -115–-90 | SnackDrop plus Tower Stack and quick score cabinets |
| Party Pit | x 160–195, z -85–-30 | BrickBuddies and 2-seat games (Shuffle Slide) |
| Prize hand-off | south-east exit toward the Prize Counter zone (counter at x 180, z 108..152) | Clear sightline and a lit path to the counter |
| Rest nook | x 180–200, z 80–100 | Benches, snack vending tie-in, a Top Scores screen |

Aisles: main loop 14 studs (matches the current 14-stud cabinet pitch), secondary 10 studs; no dead ends.

"Alive": attract-mode screens on cabinets (animated SurfaceGui text/colour), floor LED strips tracing the main loop, ceiling rings, ambient sound zones (Roblox-approved audio only), win flair (ticket pops from the machine), the mascot, seasonal swaps. Budgets: the arcade is about 430 parts and about 32 point lights today (E3 plans a venue-wide cap of 30; **the arcade alone exceeds it**, so the E3 budget must be re-cut before building).

### 5b. Game roadmap (shared engines, so balance stays easy)

All solo games use the existing **seed plus replayed inputs** validation (RunEscape pattern); versus games use `TurnGame`. Each has at most 3 tunables.

| Engine | Games (original names) | Seats | Round | Balance risk | Size |
|---|---|---|---|---|---|
| Lane roll (X3) | **Ramp Roll**, Moon Lanes (low gravity skin) | 1 | 60 s | Low | M, S |
| Reflex grid | **Mole Mallet**, Light Chase, Pattern Pop (memory) | 1 | 45–60 s | Low | M, S, S |
| Aim and fire | **Target Gallery**, Bottle Splash, Dart Pop | 1 | 60 s | Low–Med | M, S, S |
| Timing and stack | **Tower Stack**, Crane Drop (score only, no prizes) | 1 | 45–75 s | Low | S, S |
| Table slide (TurnGame) | **Shuffle Slide** | 2 | ~3 min | Low | S |
| Rhythm pad | Beat Pad (needs approved music) | 1 | 90 s | High | L |
| Cut | Coin pusher and prize-claw (gambling look-alikes), pinball (heavy server physics) | | | | |

Waves: **Wave 1 (soft launch window):** Ramp Roll, Mole Mallet, Target Gallery (10 games live). **Wave 1b (first month):** Light Chase, Bottle Splash, Tower Stack, Shuffle Slide (14 games). **Wave 2 (about 3 months):** Pattern Pop, Dart Pop, Crane Drop, Moon Lanes (18), Beat Pad only if music is cleared.

Engineering enablers (do first, they cut per-game cost): a **game registry/descriptor** (today registering a game touches about 10 files and `payout()` is an if/elseif per game), a shared **SoloReplay server base** (the `{tick, bits}` intake and time-slack code is copied between games), and a data-driven payout descriptor.

## 6. Economy and monetization

- **Shared arcade cap:** `ArcadeDailyCap` = 90 (today's solo ceiling) across all solo games, per-game soft cap stays 20, via `PayoutRules.takeCapped` layered in `TicketService.payCapped` (the same pattern as the versus cap), new `arcade` profile field and a `PayoutLimited` reason. Mirror it in `tests/lib/economy.luau` and extend `ASSUMPTIONS`, `capFor`, `basePayout`, `soloDailyCapTotal`. UI line: "Arcade tickets today: 34/90".
- **Payout tiers:** lowest ticket rate on the most engaging games; the economy-analyst re-runs before each wave.
- **Sinks before more faucets:** prize counter (R4), seasonal wheel (A3c), a pool of about 40 cosmetics; faucets (play, quests, daily gift) otherwise outrun sinks.
- **Robux (fair-first):** keep ticket packs; **add direct fixed-price cosmetics** (no randomness; works for restricted accounts such as under-18s in Brazil); wheels keep odds shown; no Robux-only random items, no loss framing, no pressure prompts; engagement-based payouts reward long sessions for free.

## 7. Launch path and the Robux

**Phase 0 (blockers, about 1–2 weeks):** bot opponent for board games and Bagel Tennis; public title/description and icon without "Hangout"; odds-rounding and policy re-check; catalog to 30; place-file backup; analytics dashboards (A5 events exist).
**Phase 1 (soft launch):** current games plus Wave 1; ads in test mode; read D1/D7, session, first-play bounce, age mix.
**Phase 2:** E2–E4 arcade rebuild with the clusters above (needs Daniel's CC0 imports and icon uploads), Wave 1b, direct cosmetic sales, daily gift (holdout), Flex Duel and the clip kit (section 3b, after a policy check).
**Phase 3:** scale ads only on passing gates; Wave 2.

Soft-launch gates (targets are rules of thumb from #5; calibrate against the Creator Dashboard's similar-game benchmarks): median session at or above 15–19 min, D1 in double digits, first-play bounce falling, payback of ad spend (Robux earned per Robux spent).

**2M Robux (about 7,600 ad credits at 263 each; at 4–12 Robux per visit about 170k–500k visits, unverified):**

| Stage | Budget | Use |
|---|---|---|
| 0 | 0 | Fix title/icon/bots/content first |
| 1 | ~5–8% (100–160k) over 7 days | Test 3 thumbnails, search vs Home placements, age targeting 13–17; measure cost per visit, D1/D7, session, payback |
| 2 | up to ~30% (600k) in 60 days, weekly steps | Only if gates pass |
| Reserve | at least 50% | Future projects, post-update pushes |

Note: Roblox ranking ignores the engagement of ad-acquired users, but ads speed consideration; the product must retain organically. Confirm whose Robux (group vs personal funds), current ad minimums and the ad-integration review rules before spending.

## 8. Files the implementation will touch (representative)

`src/server/StationService.luau` (GameModules, `payout`), `src/server/TicketService.luau`, `src/server/PayoutRules.luau`, `src/server/ProfileSchema.luau`, `src/shared/Config.luau`, `src/server/Venue.luau` (cabinet builders, `ensure` hooks), `src/client/Main.client.luau` (GameUIs), `src/client/GameShell.luau` (ARCADE), `src/client/HowToPlay.luau`, `src/shared/Sim/*` (new Sims, SeedMix reuse), `src/server/Games/*`, `tests/lib/economy.luau`, `tests/specs/*.spec.luau`, `docs/design.md`, `docs/venue-plan.md`. Reuse: `PayoutRules.takeCapped`, `BoardService`/`Boards` (new cabinets join via `Config.BestScores.Games`), `Rules.*.randomMove` for bots, `TurnGame`, `Sim/SeedMix`.

## 9. Verification

- Lune specs per new Sim (determinism, fairness bot solver, server replay equals client score, as in `basket.spec.luau`); `scripts/check.sh`.
- economy-analyst run before each wave (cap and tier checks, `ENFORCE_FAIR_FIRST` stays true).
- Studio: blockout the clusters at +1000 X first, walk test, parts/lights count with `#arcade:GetDescendants()`, device measurements (`measure-ui.luau`), `ui-reviewer` and `playtester` passes; one real two-client test before soft launch.
- Post-launch: dashboard retention, session, age mix, payer conversion; holdout tests for daily gift and boards; weekly spend review against the gates.

## 10. Open items for Daniel after approval

1. Public game name and icon (needed before any ad spend).
2. Whose Robux (group or personal) and the soft-launch budget stage 1 amount.
3. Who supplies the CC0 imports and icon uploads (blocks E2 and the new cabinets).

## Sources

- Roblox Q4 2025 Shareholder Letter: https://s27.q4cdn.com/984876518/files/doc_financials/2025/q4/Q4-2025-Shareholder-Letter.pdf
- Roblox discovery docs: https://create.roblox.com/docs/discovery
- Roblox Ads Manager docs: https://create.roblox.com/docs/production/promotion/ads-manager
- RDC 2025 ads recap: https://devforum.roblox.com/t/ads-for-creators-rdc-recap-and-what%E2%80%99s-next/3929106
- New Advertising Policies and Standards: https://devforum.roblox.com/t/new-advertising-policies-standards/4527365
- 2025 Roblox Benchmark Report (InvestGame/GameAnalytics): https://gameindustrylibrary.com/documents/the-2025-roblox-benchmark-report
- Engagement-based payouts: https://create.roblox.com/docs/production/monetization/engagement-based-payouts
- Newzoo, Roblox as a platform in 2025: https://gamedevreports.substack.com/p/newzoo-roblox-as-a-platform-in-2025
- Arcade floor strategies (Group Pinnacle): https://grouppinnacle.com/amusement-game-floor-strategies/
- Arcade game room design (Betson): https://www.betson.com/arcade-game-room-design-basics/
- Arcade layout planning (Wahlap): https://www.wahlap.com/en/news/How-to-Start-an-Arcade-Business.html
- Redemption payout benchmarks (Betson): https://www.betson.com/how-to-make-more-money-in-your-arcade-game-room/
- Ad cost estimate (Rowatcher, low confidence): https://rowatcher.com/news/roblox-ads-in-2026-the-minimum-budget-that-actually-works
