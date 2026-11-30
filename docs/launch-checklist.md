# Soft-launch checklist and readiness pack (cards LC1 and P0-2)

Written 2026-11-01. Documents only: nothing here is built, tested in Studio or written to Trello. The game is not published yet.

**Re-check by:** the day of publishing, and again before the first ad spend. Roblox rules move: the Select page already carries a note about a refund glitch, and the Q2 brief found three rule changes in six months. Every row says where it came from and how sure it is, and the table in section 8 lists what to look at again on the day.

**Confidence** (same scale as `docs/trends.md`): **H** Roblox's own page, filing or DevForum post, or this repo's code and docs. **M** credible third party, or my reading of an H source (an inference). **L** blog, tracker or my own estimate, a hypothesis to test.

**How I checked.** On 2026-11-01 I read these pages with a fetch tool that returns a summary of the page, not the raw text: Select (`kids-and-select`), content maturity, experience guidelines, paid random items, publishing basics, Ads Manager and the advertising-policy DevForum post. A summary can drop a clause, so treat "H (page)" as "read once, on 2026-11-01". The advertising-standards page (`.../promotion/advertising-standards`) returns 404 again; I did not find another copy.

## 0. What matters most (read this first)

1. **Until Select approves the game, 13-15 year olds cannot play it.** The publish page says a game goes to age-checked 16+ players first, and only reaches Kids and Select after a Minimal/Mild/Moderate label, account verification, 2-step verification, the fee or two months of Plus/Premium, and the Kids and Select evaluation (H, page). So the plan's "13-15 lead" audience and the stage-1 ad test with "age targeting 13-17" (`docs/arcade-plan.md` section 7) only reach 16-17 year olds and adults until Select passes. That also colours every soft-launch number: the first cohort is older than the target (M, my inference from the page).
2. **The Select route has lead time.** The subscription route needs two consecutive months before it counts; the fee route does not (section 2).
3. **The word "Hangout" must stay out** of the title, description and icon text. Roblox classifies a game as a social hangout from the title or description, and hangouts are 16+ only (H, guidelines page). `docs/design.md` line 233 says "answer No in the questionnaire". Be careful: the publish flow also asks a separate "does it contain age-restricted content?" question where **No** gives a "Content May Vary" label and 16+ only (H, publish page). To reach Select we must take the full questionnaire. "No" in the design doc means "No, not a social hangout".
4. **Selling ticket packs has its own gate.** `ShopService` keeps packs closed in live servers while any ticket-wheel item is a `test` placeholder, and the minimum launch catalog is 30 items (`docs/design.md`; `docs/arcade-plan.md` counted about 15 real items). The game can publish with the shop closed; it must not sell packs with a thin or placeholder wheel (H, repo).
5. **Plan numbers (fixed in card 76c422, 2026-11-23).** `Config.MaxPlayers` is now 12, the arcade plan's soft-launch cap. `docs/design.md` now says 8 funnel steps. Daniel still sets Max Players to 12 in the place settings (card 108). The two-client test is card 107.

## 1. Gate table

Classes: **Blocker** = do not publish publicly without it. **Before ads** = fine for a quiet soft launch, but no ad spend until done. **Nice** = improves the launch, safe to defer.

### 1a. Maturity and Compliance questionnaire: drafted answers per feature

These are drafts for Daniel to enter. Roblox decides the final label from the answers, and the dashboard shows the label it suggests; that result is the real test. Answer with the most intense thing a player can see (H, `docs/trends.md` Policy watch; content-maturity page: the label follows the highest content).

| # | Feature | Question | Draft answer | Reasoning | Source | Conf. | If Roblox disagrees |
|---|---|---|---|---|---|---|---|
| Q1 | Cartoon mog: the loser's stunt-double clone is shot from a cannon (boing, whoosh, confetti), NPCs can be mogged | Is violence depicted? Maximum intensity? Frequency? | **Yes. Mild. Repeated.** | Mild covers repeated mild violence. For visible violence the level follows the consequence: unrealistic is Mild, any realistic consequence, even once, is Moderate or Restricted. A launched clone with no damage, health, blood, impact sound or limp pose is unrealistic. Conditions are in `docs/review-policy-mog.md` finding 1 (no hit or injury effects, real avatar never moved, cartoon sounds only). The page never uses the word "cartoon", so this is my reading | [Content maturity](https://create.roblox.com/docs/en-us/production/promotion/content-maturity) H; `docs/review-policy-mog.md` H (repo) | **M** | If the dashboard says Moderate: swap the launch for the confetti pop (`docs/arcade-plan.md` 3b). Moderate still reaches Select, but loses Kids (5-8) |
| Q2 | Same | Blood or gore | **None** | No blood in any mog or game effect. Check the Run and Escape "blast bots" effect and any Brick Buddies explosion on the day: bots and bricks must not read as bloody | Content maturity H | M | Re-answer as unrealistic blood only if an effect needs it |
| Q3 | Venue, mog stage | Fear-based content | **None** | Neon arcade, daytime tone. Closing-time setting in Run and Escape is the only dark scene; check it is not frightening | Content maturity H | M | Mild fear if a reviewer disagrees |
| Q4 | Emotes, Goofy/Disrespect moves, NPC lines | Crude humour | **None, after the emote vet** | Mild lists "mild crude humor". Every emote in the three move families must be playful, no toilet or rude gestures, nothing aimed at who a person is (`docs/review-policy-mog.md` finding 2) | Content maturity H; policy review H (repo) | M | Answer Mild if any emote cannot be replaced |
| Q5 | Prize wheels | Gambling content | **No gambling content. Wheels are disclosed as paid random items (Q6)** | The page lists "unplayable gambling content" as a Moderate/Restricted descriptor, and the Community Standards ban gambling (cited in `docs/review-policy-mog.md` finding 5). Our wheels pay out cosmetics only, with nothing cashed out and nothing staked on a mog. Keep wheels from looking like a casino: no slot, roulette-wheel or "jackpot" styling | Content maturity H; Community Standards via repo review H | M | If a reviewer reads the wheel as gambling content, restyle it (no casino cues), do not hide the odds |
| Q6 | Prize wheels (Basic, Epic, Super Epic; tickets are sold for Robux) | Paid random items | **Yes. Disclose.** Items: three ticket wheels (Robux buys tickets, which counts as indirect). Paid item trading: **No** (no trading exists). | Roblox counts spin tickets bought with Robux. Odds for every outcome before purchase, rounded to 4+ places past the first non-zero digit with a disclaimer, clickable list with a descriptive label (not a bare (i)), remaining odds updated for once-only prizes, and a treatment for players where `ArePaidRandomItemsRestricted` is true. All built (`docs/review-policy-odds.md`) | [Paid random items](https://create.roblox.com/docs/en-us/production/monetization/paid-random-items) H; `docs/review-policy-odds.md` H (repo) | **H** | n/a. Re-read the page on the day |
| Q7 | Whole game | Social hangout | **No** | A hangout's primary activity is talking or interacting by chat or voice. Ours is ten games, a prize loop and a mog arena; talk is optional. Title and description must not say hangout (section 3). Roleplay is not a hangout unless central, so jobs and party booths stay optional and secondary | [Experience guidelines](https://create.roblox.com/docs/en-us/production/promotion/experience-guidelines) H; trends brief | **M** (Roblox decides, and the arena is player-to-player) | Page says to fix the title/description and retake the questionnaire. If still a hangout the cost is 16+ only, so Select is gone |
| Q8 | Karaoke rooms, party booths (R7), photo booth | Private spaces (only matters if Q7 is classified as a hangout) | **Keep them open-fronted and large** | A hangout with private spaces is 18+ age-verified only. The page defines private spaces as enclosed spaces for one or a very small number of people (bathroom stall, bedroom, small tent). Small closed rooms for a party could match. My reading | Experience guidelines H; reading M | **M** | Defer R7 until the label is known (open question 3 in the trends brief) |
| Q9 | Chat, voice, text input | Communication | **No game-made free text.** `src/` has no `TextBox` (grep 2026-11-01); mog callouts and reports are presets; Roblox's own chat stays on; announcer lines are system messages. Strong language: **No** | Chat needs an age check since 2026-01 and works within nearby age groups, so the game must read without chat. Text and voice chat are not a sensitive-issues descriptor | Content maturity H; Business Wire 2026-01-07 H (via trends) | M | n/a |
| Q10 | Place voice setting | Spatial voice | **Open: check the place setting.** `Venue.luau` is laid out so voice does not carry between zones, but nothing in `src/` shows whether voice is switched on | Voice is an extra communication channel and exposure. Leave it off for the soft launch unless Daniel wants it (section 7) | Repo (H); exposure reasoning is mine | L | n/a |
| Q11 | Whole game | Alcohol, drugs, romance, online dating, sensitive issues, strong language | **No** | Sweep before publishing: snack names (e.g. Fizzy Cola, Rainbow Slush are fine), signs, emote names, NPC lines, the cafe | Content maturity H | M | Fix the offending word or asset |
| Q12 | Publish flow | "Does it contain age-restricted content?" | **Yes, and complete the full questionnaire** | **No** gives "Content May Vary" and 16+ only. Select needs a Minimal/Mild/Moderate label, which needs the questionnaire | [Publishing basics](https://create.roblox.com/docs/en-us/production/publishing/publish-experiences-and-places) H | H | n/a |

An unrated game is restricted for everyone (content maturity page, H), so finishing the questionnaire is a blocker.

### 1b. All gates

| ID | Gate | Class | Why | Source | Conf. | Verify |
|---|---|---|---|---|---|---|
| G1 | Questionnaire finished; label shown and recorded in this file | Blocker | Unrated = restricted for all | Content maturity | H | Dashboard shows a label; screenshot to `docs/reviews/` |
| G2 | Title, description, icon text, thumbnails contain no "hangout", "hang out", "vibe room", "social" | Blocker | Title or description alone classifies the game | Guidelines | H | Read the final strings aloud against section 3 |
| G3 | Private-publish check: after the first publish, open the dashboard and see the label, the audience and whether it says social hangout | Blocker | The classification is Roblox's call | `docs/review-policy-mog.md` open question 2 | M | Keep the game on Playtest/Friends until it passes |
| G4 | Publishing account: age-checked, in good standing, at least 2 days old | Blocker | Needed to release to 16+ | Publishing basics | H | Daniel checks the account |
| G5 | Paid random items: odds list, rounding note, restricted-player treatment (done); Studio test with `("restricted", true)` | Blocker | Policy requirement | Paid random items; `docs/review-policy-odds.md` | H | `scripts/check.sh` plus the Studio run in ST-12 |
| G6 | Shop gate: no `test` prizes in the ticket pool; 30 items minimum, a Lune spec that every rarity has an item in every pool | Blocker for selling packs only | Packs sell prizes that must exist | `docs/design.md` Cosmetics, `ShopService` | H | `lune run tests/run catalog`; count items on the day (not counted in this session) |
| G7 | Generated meshes, icons and animations load in the live place. Animations must be owned by the group; `generate_mesh` assets sit under Daniel's user | Blocker | A cosmetic that fails to load is a broken prize | `docs/design.md` open question "Art pipeline", memory note | M (unverified live) | ST-13 on the private publish |
| G8 | Venue backup exists, restore test passed, place version history noted | Blocker | The venue is not in git | `scripts/studio/README.md` | H | ST-9 |
| G9 | Real two-client test of mogs, tournaments, board games, Duels off, block list | Blocker | The Studio MCP cannot run two real players | `docs/arcade-plan.md` 2 #8, 9; policy review checklist | H | ST-6, ST-7 |
| G10 | First session works on phone landscape, phone portrait and tablet; no console errors | Blocker | Cohort is young and mobile | `CLAUDE.md`, `docs/trends.md` | H | ST-1 to ST-4 |
| G11 | Purchases: `ProcessReceipt` grants once, redelivers on failure, fake-receipt dev command passes; a live test purchase is a Daniel decision | Blocker for selling packs | Lost or doubled Robux grants | `docs/design.md` Monetization | H | ST-11 |
| G12 | Save data: `DataService` lock, `UseLiveStoreInStudio = false` in the published build, no `schemaVersion` bump in the soft-launch window | Blocker | An older build never loads or overwrites a newer-version save, so a rollback after a bump would lock players out | `docs/design.md` Tech | H | ST-10, section 6 |
| G13 | Emotes and animations vetted; no licensed dances, logos or brands; "Disrespect" fallback name ready | Blocker | Harassment and IP rules | `docs/review-policy-mog.md` findings 2, 7 | M | Daniel reviews the list |
| G14 | Mog safety list: opt-in every time, Duels off, block list, cooldowns, rate limits, preset callouts only, report path, wagering and trading absent | Blocker | Harassment rules | `docs/review-policy-mog.md` checklist | H | ST-6 |
| G15 | Final public name checked on Roblox search, app stores and trademarks | Before ads (blocker for the name itself) | A name clash costs the icon and any ad creative | `docs/design.md` Legal and IP | M | Search the shortlist on the day |
| G16 | Select route chosen and started (section 2) | Before ads aimed at 13-15 | No 13-15 players without it | Publishing basics, Select page | H | Section 2 |
| G17 | Analytics live: events appear in Creator Hub (Studio never sends them) | Before ads | No data, no gates | `docs/design.md` Measurement | H | Section 5 |
| G18 | Ad standards read; "mog" copy and imagery checked | Before ads | The page was unreachable in P0-5 and again now | `docs/review-policy-mog.md` finding 6 | L (not read) | Daniel or a later session re-reads |
| G19 | Ad payment source decided and permissions in place (group ad credit needs "Manage and spend group revenue"; personal credit conversion is permanent) | Before ads | Payment method cannot change after a campaign is published | [Ads Manager](https://create.roblox.com/docs/en-us/production/promotion/ads-manager) | H | Section 7 |
| G20 | At least three thumbnails and the icon approved by moderation | Before ads | Campaigns take up to 24 h to moderate, library uploads up to 48 h | Ads Manager | H | Upload a week early |
| G21 | Mog reports are readable: `server/ReportLog` saves each filed report to the DataStore `PlayerReports` (Studio: `PlayerReports_studio`), one key per UTC day | Before ads | Reports must be seen and answered at launch volume | `src/server/ReportLog.luau` | H | Daniel reads it each day: Creator Hub, Data Stores Manager, store `PlayerReports`, key `YYYY-MM-DD`. Each row has `reporter`, `reported` (user ids), `reason`, `at`, `endedMog` |
| G22 | Server size decided (`Config.MaxPlayers` is 12 in code; the place setting is Daniel's, card 108) | Before ads | Empty servers hurt co-play and first-minute feel | Config; `docs/arcade-plan.md` 3c | H | Section 7 |
| G23 | First update planned (Season 1 after 3-4 weeks, catalog drop around day 35) | Before ads | Players need a reason to return on separate days | `docs/design.md` | H | Roadmap |
| G24 | Thumbnails from the current venue will date after the venue redesign cutover | Nice | Icon and thumbnails should match the first minute | `docs/arcade-redesign.md` | M | Re-shoot after VR cutover |
| G25 | Captures API test, Creator Rewards 10-minute target, in-game feedback route | Nice | Clip and retention upside | `docs/trends.md` | M | Later |

## 2. Roblox Select: route options and lead time

What Select requires, from the Select page (H, read 2026-11-01):
- Label Minimal, Mild or Moderate. Creator account age-checked and verified, with 2-step verification on.
- **Either** a one-time refundable per-game fee, **or** an active Roblox Plus/Premium subscription held for two consecutive months. Expiry does not unpublish a game, but the requirement applies again for a new game or an update.
- A **trial phase**: first the game goes only to age-checked players 16 and over.
- A **threshold of 250 unique plays** from highly engaged, age-checked players in a rolling 60 days, tracked hourly on the Audience Reach dashboard. Roblox says the engagement criteria will change.
- An optional **expedited review**: 50,000 Robux per game for creators who have not yet met the threshold, refundable.
- Refunds come 90 days after the game becomes eligible, or 90 days after payment if it never does.

The publish page adds numbers that differ from the Select page: a **publishing fee of 1,000 Robux** refunded if the game keeps **25** highly engaged players for 60 days without moderation, and an expedited fee of 50,000 Robux refundable after 90 days with 25 highly engaged players (H, page summary). Those two pages do not agree on 25 versus 250, and `docs/trends.md` quotes a recap that the 250 drops to 100 in November 2026, which I could not verify (L). **Check all three numbers on the day.**

Neither page says a social hangout is excluded from Select; the trends brief took that from the April newsroom post. The effect is the same: a hangout is 16+ only and Select is 9-15 (M, inference).

| Option | What it costs (from the pages, no advice) | Lead time before 13-15 can play | What I am unsure of |
|---|---|---|---|
| **A. Subscription route** | A Plus or Premium subscription held for two consecutive months on the creator account. Price not on the pages I read | **About two months** from the day the subscription starts (started 2026-11-02 means about 2027-01-02), then the trial and threshold | Whether it must be the account that owns the group place, and whether a free Plus offer counts: the Select page mentions a delayed free-Plus rollout that made some creators pay the fee by mistake (L, group ownership unknown) |
| **B. Fee route** | One-time per-game fee (1,000 Robux on the publish page), refundable under the conditions above | No waiting for the fee itself. Then the trial and threshold | Fee amount and refund condition (25 vs 250 players) |
| **C. Fee plus expedited review** | B plus 50,000 Robux, refundable after 90 days if the game stays in good standing with 25 engaged players | Shorter review. Roblox gives no time | Who counts as "qualified creators"; time saved |
| **D. No Select** | Nothing | Never. The game is 16+ (Moderate or lower still releases only to age-checked 16+ without Select) | Gives up the 13-15 lead audience |

Common to A to C: the game must still earn about 250 unique engaged plays from age-checked **16+** players in the trial before Select opens. Ads can supply those plays, but only 16+ traffic counts in the trial, so the first ad test has two jobs: read the gates and fill the trial threshold. Whether paid plays count as "highly engaged" is not stated (L, check).

## 3. Public store page pack

### 3a. Title options (none contain "Hangout")

**Decided by Daniel, 2026-11-29 (R-0064): the experience is called "Aura Arcade".** No public text says "mog". Rename the place in Creator Hub at publish, then run G15 on this name. The text and table below are history.

**Earlier, 2026-11-01: the experience is called "The Mog Arcade"** (open to suggestions). The table below was written before that and recommends keeping "mog" out of the first publish; treat its risks as checks to run on the day: ad moderation of the title and thumbnail, search clashes, and the tagline A/B with "Flex" as the fallback word. Nothing here is a blocker for the name itself except G15.

Roblox's name guidance: keep it consistent, avoid repeated words, use decorations sparingly (H, publish page). The internal place is called "Arcade Cafe". "Arcade", "Cafe" and "Neon" are crowded words on Roblox search; check uniqueness on the day.

| Option | For | Against |
|---|---|---|
| **Arcade Cafe** | Matches the place, plain and searchable | Generic; weakest on originality, and Roblox down-ranks close copies |
| **Neon Arcade Cafe** | Names the look (neon 80s) and keeps the search words | Longer; "neon" is common |
| **Ticket Arcade** | Leads with the loop (play, win tickets, spend them) | The mascot is a ticket, but it says nothing about the cafe |
| **Cafe Arcade: Win Tickets** | Promise in the title | Decoration and a colon, which the guidance asks us to use sparingly; "win" can read as gambling next to wheels |
| **Mog Arcade** | Ties to the duel pitch | Slang from looks-ranking culture (trends: watch), tagline is still an A/B test, and ad moderation is unchecked. Not for the first publish |
| **Flex Arcade** | The safe fallback word if "mog" is dropped | "Flex" alone is vague |

Check each against: no brand names or close variants ("Connect Four", "Pong", "Breakout", "Block Blast" and "Fable" per `docs/design.md`), no "hangout".

### 3b. Description draft (about 800 characters; the Roblox limit was not on any page I read, so check the dashboard)

> Play arcade games, win tickets and show off your style.
>
> Walk into a neon arcade full of quick games: Snake, Snack Drop, Basket Toss, Run and Escape, Mountain Racers, Bagel Tennis, Brick Buddies, plus Checkers, Mancala and Four in a Row. Play on your own or sit down with a friend. Most rounds take about a minute.
>
> Earn tickets, spin the prize wheels and wear what you win: pets, hats, back items, animations and emotes. Every wheel lists every prize and its odds before you spin. Everything can be earned by playing. Robux is an optional shortcut and never helps you win a game.
>
> Ready for a duel? Step into the arena for a quick best-of-3 aura battle against a friend or one of the arcade regulars. It is a silly, cartoon skill game played with emotes, so no chat is needed.
>
> Fresh goals every day.

Notes:
- First sentence says what the game is, as the publish page asks (H).
- "Everything can be earned by playing" is true only while nothing is sold only for Robux (`docs/design.md`). Re-check if direct sales (DS1) ship.
- The odds line doubles as the paid-random disclosure.
- "Fresh goals every day" matches the built quest board (X2). Remove anything not shipped on the day (no seasons, jobs or phone).
- The wording avoids "hang out", "chill", "vibe", "social" and "roleplay".

### 3c. Icon brief (for Studio or the 3D modeler; no image made here)

- **Purpose:** be readable at about 64 px in search and Home, and say "arcade + prizes" before any text is read.
- **Subject:** the friendly ticket mascot (planned in `docs/arcade-plan.md` section 3) in front of one glowing arcade cabinet, with a single won cosmetic (a pet or a hat) as the hero accent. High contrast, one focal point, neon rim light on dark.
- **Text:** none, or at most one short word. No "Hangout", no Robux symbol.
- **Spec:** 512x512, square, no transparency tricks. Confirm the size and format in the dashboard; no page I read gave them (L).
- **Production:** Studio camera capture of a clean staging scene, or a hero model from the 3D modeler (`/new-model board-game-hangout ...`). Must come from the group's assets or be uploaded by the owner so moderation and ownership match (memory: place owner and asset pipeline).
- **Must not:** show a real person, a brand, a casino cue (slot, chips, roulette), a character being flung like an attack, or a claim like "free Robux".

### 3d. Thumbnail briefs (16:9; Ads Manager shows thumbnails at 16:9 and allows up to 10 per campaign, H)

Make at least three for the ad test so Ads Manager can split them (arcade-plan stage 1). Use real in-game captures, not mock art, so the page matches the first minute (`roblox-publishing-discovery`: icon and thumbnails must match the first 30 seconds).

| # | Shot | Show | Avoid |
|---|---|---|---|
| T1 | The arcade floor at night from the entrance | Neon cabinets in rows, 2-3 players mid-game, tickets popping | Empty room; chat text; player names |
| T2 | Prize wheel reveal | A Rare or Epic pet being unveiled with confetti, ticket count visible | Odds shown as "lucky", Robux icons, countdowns, a Legendary shown as typical |
| T3 | Aura arena moment | Spotlight on the winner, confetti, crowd of regulars, the emote reveal | The loser mid-launch in a way that looks like an attack (`docs/review-policy-mog.md` finding 6) |
| T4 | Game collage (optional) | Three cabinet screens: Snake, Basket Toss, Mountain Racers | Third-party game UIs |
| T5 | Friends at a table (optional) | Two avatars playing Checkers or Four in a Row | Any text in chat bubbles |

### 3e. Tags and genre (L)

I found no tag field documented on the pages I read. Search relevance comes from the title and the first description sentence (H, publish page). Pick the closest entry in the dashboard's genre and optional subgenre lists on the day; I expect something like party/casual or arcade-style games, but I could not read the list. If tags are offered, use: arcade, minigames, tickets, prizes, cosmetics, friends, duels, board games. Do not use: hangout, roleplay, chat, vibe, social, gambling terms.

### 3f. What must not appear anywhere on the page

- "Hangout" or "hang out" as the pitch, "vibe", "chill room", "roleplay" (title, description, tags, icon, thumbnails).
- Brand names and close variants (`docs/design.md` Legal and IP), and real people.
- "Free Robux", "jackpot", "casino", "bet", "lucky", "limited time" or any countdown on a paid item, odds claims that are not the real odds.
- Any claim that Robux gives an advantage, or that cosmetics change who wins a duel (false, and a policy risk).
- Rating of looks or bodies, "most mogged" or rank lists (rejected in the trends brief).
- A Select, Roblox Kids or "featured" badge before it is true.
- Off-platform links (Discord and similar) until their rule is read; `roblox-policy-compliance` lists them as a high-risk area and I did not read the current rule (L).
- Screenshots with other players' names or chat text.

## 4. Pre-publish smoke tests

From `.claude/agents/playtester.md`, `scripts/studio/README.md`, `docs/review-policy-mog.md`, `docs/review-policy-odds.md`, `docs/mog-cutscene.md` section 7 and the `CLAUDE.md` Studio rules. Claude cannot save or publish the place; Daniel does the publish steps.

**Before a publish, run the visual release gate and open the page** (`docs/releases/README.md`, R-0055). It captures the 24 golden shots, compares them with the last baseline, runs the measured and the judged lines on the changed shots and writes `docs/releases/<label>/review.html`. Daniel looks at that page before he publishes the place.

### 4a. Before any Studio step

| ID | Check | Pass |
|---|---|---|
| ST-0a | `scripts/check.sh` (type check, lint, format, Lune tests incl. economy spec with `ENFORCE_FAIR_FIRST = true`) | Clean |
| ST-0b | `list_roblox_studios`; Rojo running (`tasklist`); sync check: `studio-hashes.luau` then `compare-hashes.py` | `0 differ` |
| ST-0c | Studio lock taken: `python scripts/studio/studio-lock.py acquire <owner> <purpose>`; released after | One Studio user only |
| ST-0d | Place is "Arcade Cafe" (placeId 138310403112781); `Config.Data.UseLiveStoreInStudio = false` in the build to publish | Both true |

### 4b. Studio checks (need the engine)

| ID | Check | How | Pass | Source |
|---|---|---|---|---|
| ST-1 | **First session**, brand-new player (`("resetProfile")`): spawn to first sit, to first finished match, to first mog, to first spin | `OnboardingTime` events via `("events")`; hint, beam and arrow appear | First sit well under 60 s; first win or mog inside 180 s; a first Basic spin around 14 minutes by the simulator; no console errors | playtester agent; `docs/trends.md`; `docs/design.md` |
| ST-2 | **Phone landscape** 750x381 (323 usable height) | Device simulator, set device then orientation before play; run `measure-ui.luau` on every screen: HUD, Goals panel, shop, wheel, results, mog, tournament banner | No button under 44 px, no text under 16 px, nothing outside the panel | `CLAUDE.md` UI rule; X2 pack |
| ST-3 | **Phone portrait** 401x778 | same | same | same |
| ST-4 | **Tablet** 1375x1032 | same | same | same |
| ST-5 | **No-chat player**: play the first 3 minutes without reading chat; every cue (mog, emote, callout, result) works by icon, colour, motion and sound | By hand | A new player can say what the game is after about 3 minutes | trends playtester block; `docs/arcade-plan.md` 3c |
| ST-8 | Console and performance: parts and lights count, mid-phone frame rate | `#venue:GetDescendants()`, device simulator | No errors; the known `rbxassetid://203785492` line from the Rojo plugin is noise | README "Known console noise"; arcade-plan section 9 |
| ST-12 | Odds and restricted player: `("restricted", true)`; open every wheel; check packs hidden and spins use earned tickets only | Dev commands | Odds list, rounding note and "Prizes & odds" label present; no "+" chip | `docs/review-policy-odds.md` |
| ST-14 | Mog camera modes (Full, Calm, Off), reduced motion, nothing flashes faster than 3 Hz | `("shot", ...)` | As in the `docs/mog-cutscene.md` table | mog-cutscene section 7 |

Studio rules that make or break these tests (`CLAUDE.md`, memory notes): every call takes `studio_id`; `execute_luau` returns only its first value; **never `require` `Shared.Net` from the server** (remotes hang); playtests copy the edit scripts at start, so restart after a sync; mouse input uses GUI coordinates; screenshots are blank when Studio is minimised; a Studio restart gives a new `studio_id` and ends `rojo serve`; keep the test data store (`PlayerData_studio`) and never set the live flag.

### 4c. Two clients and the private publish (cannot be done through the MCP)

Local: Studio's Test tab with 2 or more players on a local server (Daniel). Live: the private publish (Playtest tab, up to 10 early testers, H publish page) with a second account.

| ID | Check | Pass | Source |
|---|---|---|---|
| ST-6 | Two real players: challenge and accept; decline cooldown for that pair; per-player rate limit; **Duels off**; the Roblox block list (no challenge to or from a blocked user); a report ends the mog with no result; Leave works at any time; two players who block each other cannot share a bracket | All hold, the refusal never says why | `docs/review-policy-mog.md` checklist; TN1 notes |
| ST-7 | Tournament with one real player plus regulars, then two real players; board games with two real seats; Brick Buddies co-op; a player leaving mid-match is a forfeit | No stuck state, correct payouts, one payout per result | arcade-plan 3c; `CLAUDE.md` stations |
| ST-9 | **Restore test of the venue backup.** Start `scripts/studio/backup-receiver.py`; export with `venue-backup.luau` (`"export"`); `"restore"` builds `Workspace.VenueRestored`; `"hash"` on both must match; `"diff"` empty; delete `VenueRestored`. Then Daniel files an `.rbxl` and `.rbxm` with `scripts/backup-place.sh` and opens a copy of the `.rbxl` to compare `venue-fingerprint.luau` | Fingerprints equal (last run 2026-11-01: 2144 instances, 0 differences). Backups do not cover lighting, terrain or non-venue scripts | `scripts/studio/README.md` |
| ST-10 | Data: join, earn, leave, rejoin: tickets, inventory, equipped items and `quests` persist; a second server joining while the lock is held waits and then takes over | No loss; `DataSession` events as expected (acquired, tookOver) | `docs/design.md` Tech |
| ST-11 | Purchases: `("receipt", "TicketsSmall", "test-1")` twice grants once; a failed save is not confirmed; restricted players still get a granted receipt. **A real live purchase of the Small pack is Daniel's decision** (section 7) | One grant; second delivery returns granted without a second grant | `docs/design.md` Monetization |
| ST-13 | **Live asset load:** every cosmetic (meshes, icons, animations, sounds) renders for a second account in the live place, not just in Studio | Nothing blank or silent; group-owned animations play | `docs/design.md` Art pipeline watch |
| ST-15 | Live differences: `DevCommands` does not exist in live servers; shop gate shows packs only when no placeholder prize exists; `PolicyService` answers for the test account | As stated | `DevCommands.luau`, `ShopService.luau` |

## 5. Analytics and the soft-launch gates

### 5a. What is already instrumented (`src/server/AnalyticsEvents.luau`, H)

Sent from live servers only; Studio keeps the last 50 for `("events")`. Fields never hold names, UserIds or item ids.

- **Funnel, 8 steps, in order:** Joined, FirstSit, FirstMatchStarted, FirstMatchFinished, CanAffordSpin, FirstSpin, FirstEquip, FirstMogFinished. (`docs/design.md` Measurement still says 7; update it.)
- **Custom events (10):** MatchStarted, MatchFinished, MatchScore, SeatWaited, PayoutLimited (reasons dailyCap, repeatOpponent, versusCap), WheelPrize, CosmeticEquipped, OnboardingTime, DataSession (acquired, tookOver, kicked, tempProfile, lostLock), QuestDone. Playtime buckets: under20m, under1h, under5h, 5hPlus.
- **Economy:** resource Tickets; sources and sinks by SKU: `Play_<game>` (including `MountainRacersPractice`), `Quest_Daily`, `Quest_Weekly`, purchases (`TicketsSmall`, `TicketsMedium`), `Refund_<rarity>`, `Wheel_<id>`, `Snack_<id>`. Dev grants are never logged.

### 5b. What must be switched on and checked before ads

| ID | Item | Check |
|---|---|---|
| AN-1 | Events reach Creator Hub (funnel, custom events, economy) | After the private publish, play one scripted session with a second account; confirm each funnel step and `MatchFinished` appear in Analytics (they can lag; a day is normal) |
| AN-2 | `DataSession` counts: `tempProfile`, `kicked`, `lostLock` near zero | Watch from the first hour |
| AN-3 | Platform metrics Roblox gives without our code: D1, D7, D30, median session, first-play bounce bands (under 60 s, 61-180 s), age mix, Audience Reach (Select progress) | Know where each lives in Creator Hub. Creator Analytics measurement changed on 2026-10-12 (L, secondary summary): read the DevForum post before comparing numbers across that date |
| AN-4 | Ads Manager reporting: Spent, Impressions, Clicks, Plays, cost per play, Playtime, Earnings and (Earnings campaigns) ROAS, shown as Estimated while earnings accrue. Plays and earnings can lag 48 hours and include events up to 30 days after an ad is served | Plan the read-out for 3 days and again at day 7 or later (H, Ads Manager page) |
| AN-5 | **Gaps worth a card (not built):** there are no events for mogs or tournaments (duel started, accepted, declined, Duels-off share, tournament sign-up rate, share of NPC-filled brackets, report count by reason), and none for the daily gift (B1b is not built). The arcade plan names sign-up rate and report rate as launch KPIs, and `GAME_TYPES` comes from `Config.GameNames`, which has the ten games and no mog | Built in card 76c422 (2026-11-23): `TournamentSignup`, `MogStarted`, `MogFinished`, `MogRematch`, `MogMoveSet`, `ArenaVisit`. Still not built: duel declined, Duels-off share, report count by reason, share of NPC-filled brackets |

### 5c. Soft-launch gates (numbers)

Benchmark source: GameAnalytics Roblox report page, Aug 2025 to Jul 2026, 500+ games: median D1 **10.3%**, D7 **1.6%**, D30 **0.5%**, top 1% D1 **22.2%**, median game session **9.8 min** (**M**, read as a page summary in the trends brief; there is no arcade or minigame breakdown). Prefer the Creator Dashboard's own similar-game benchmark when it appears (H).

| Gate | Pass line | Stretch / note | Source | Conf. |
|---|---|---|---|---|
| D1 retention | **At least 10.3%** (the platform median) | Top 1% is 22.2%. "Double digits" in the arcade plan is the same line | trends brief; arcade-plan section 7 | **M** for the benchmark, **L** that our genre looks like the median |
| D7 retention | At least 1.6% | D30 median 0.5% | trends brief | M |
| Median session | At least 10 minutes (above the 9.8 platform median and the 10-minute Creator Rewards day) | Plan target 15-19 min; sessions under 6 min went with about 6% D1 in the older 2025 report (M, not re-checked) | trends brief; arcade-plan #5 | M / L |
| First-play bounce | Falling week on week; seconds to first sit well under 60 | No numeric benchmark found. Our own line: share reaching a first mog before 180 s (the band end) | trends brief | L (own target) |
| Ad payback | Robux earned per Robux spent (Ads Manager ROAS) | The pass line is Daniel's call; fair-first pricing makes high ROAS unlikely (trends: do not plan on big spenders) | arcade-plan section 7 | L |
| Select progress | Unique engaged 16+ plays against 250 (or the number the page then shows) | Audience Reach dashboard | Select page | H |
| Health | Purchase/grant failures 0, save failures near 0, error spikes none, quest share of daily tickets under 30%, `versusCap` hits watched (design says tighten only on farming data), mog report rate near zero | Thresholds are tripwires from the repo | `docs/design.md`, X2 pack, arcade-plan KPIs | H (repo) |

**Sample size matters.** My arithmetic, not a source: at a true D1 of 10.3%, 300 new players give a 95% interval of about plus or minus 3.4 points, 1,000 give about plus or minus 1.9. Do not call a D1 gate before about 1,000 new players, and read ad-acquired and organic players separately: ranking ignores ad-acquired players' engagement (arcade-plan note), and they usually retain differently (L). Before Select, the cohort is 16+ only (section 0).

## 6. Rollback and live-issue plan (`roblox-release-operations`)

### 6a. Levers that exist today

| Lever | What it does | Source |
|---|---|---|
| Revert the place to an earlier published version | Creator Hub, Experience, Places, the place's menu, **Version History** | `scripts/studio/README.md` (H) |
| Shut down all servers / publish with "Migrate to latest update" | Gets players onto the new build; needed when the save format changes, **and for the R-0048 P2 arcade pool**: while an older and a newer server share a save an account can still earn up to 90 more tickets in a day (the code seals and mirrors the old caps but cannot reach an old server that keeps running past UTC midnight); roll back only with a full shutdown | `docs/design.md` Tech, `docs/reviews/progression-p2-economy.md` |
| Venue backup (JSON in `backups/`, `.rbxm` and `.rbxl` filed by Daniel) | Rebuilds `Workspace.Venue` if the world is damaged | README |
| `ShopService` closed gate and `PolicyService` restriction | Sells no packs, or hides Robux products per player | Repo (H) |
| Turn a developer product off sale in the dashboard | Stops purchases without a publish. I did not read this page; check it | L |
| `Config` values that switch features (e.g. `Config.Mog.WarpEnabled`, `Config.Analytics.Enabled`) | A publish flips them. There is no live remote flag service (I found none in `src/`) | Repo |

### 6b. Data rules for the soft launch

- **No `schemaVersion` bump** in the launch window. A save with a newer version is never loaded or overwritten by an older build, so a rollback after a bump would leave those players locked out. New profile fields stay additive (`quests`, `mogSlots` already are).
- Ship small. Each update says what changed in the update notes (template below) and goes out while the team can watch.
- Purchases are granted only after a successful save that holds the PurchaseId; unprocessed receipts are redelivered. After a data-store outage the toast says existing tickets are safe.

### 6c. Severity and first response

| Sev | Example | First 30 minutes | Then |
|---|---|---|---|
| 1. Lost or duplicated value | Receipts not granting; ticket dupe; saves failing | Close the shop (the gate or off-sale), stop ads, shut down servers or revert the version | Read `DataSession` and `PayoutLimited` events; plan a manual make-good (below) |
| 2. Economy exploit | A cap bypass or farming pair | Revert or hot-fix caps; stop ads | Review `PayoutLimited` reasons; remember the quest ceilings (10 a day, 30 a week) |
| 3. Policy or moderation | A flagged emote, the label changed, a takedown notice | Remove the asset or feature by publish; keep the game on its current audience | Retake the questionnaire if the content changed |
| 4. Crash or performance | Errors on join, mobile frame rate | Revert the version | Fix, sync check, re-test |
| 5. Player-safety reports | Mog harassment reports | Read the DataStore `PlayerReports` (G21) and the server log lines (`[Mog] report: ...`), turn the arena off by a publish if needed | Daily read |

**Manual make-good.** A live admin tool does not exist: `DevCommands` is Studio-only and Studio uses a separate test store. Options for a grant or data fix, none rehearsed: Open Cloud Data Stores from outside, or a one-off publish carrying a server script (L; needs a card and a drill before ads).

### 6d. Release notes template

New content, balance changes, bug fixes, known issues (only when needed), return hook (the next event or season). Keep it free of countdowns or loss framing, and of "hangout".

### 6e. Post-release watch (first 6 hours, day 1, day 3, day 7)

Error spikes; purchase and grant failures; `DataSession` tempProfile, kicked and lostLock; funnel drop-off between steps; economy (tickets earned per player, quest share, `PayoutLimited` counts, wheel spins per player); mog report log; Select progress; player comments on the game page. **Pause ads** on any Sev 1 or Sev 3 event and when a campaign is rejected.

## 7. Decisions only Daniel can make

1. **Public name** (section 3a) and **icon and thumbnail direction** (3c to 3d), and who makes them: Studio captures by Claude, or the 3D modeler for a hero model.
2. **Select route:** A, B, C or D (section 2). Route A needs a start date because of the two-month wait; B and C are paid in Robux, refundable on the page's terms. Also: which account holds the subscription or pays, given the place belongs to the group Aether Sim Studio.
3. **Whose Robux** pay for ads and fees: group (needs "Manage and spend group revenue" and group ad credit) or personal ad credits (conversion is permanent, 13+); the payment method cannot change after publishing a campaign. **Daniel's answer (2026-11-01): "Oblivonize's" Robux pay for ads and fees.** Oblivonize is Brandon, the owner of the group Aether Sim Studio (Daniel, 2026-11-01). So the payer is the group owner's own account. Still to confirm on the day (not stated on the pages I read, L): (a) whether Brandon pays from personal Robux (converted to personal ad credits, permanent) or from group revenue (group ad credit; the owner has the "Manage and spend group revenue" permission); (b) whether the Select fee or Plus/Premium subscription must be on Brandon's account as the group owner, in which case the age check, verification and 2-step verification in gates G4 and section 2 apply to Brandon's account, not only Daniel's; (c) who clicks Publish. **Brandon has no Plus or Premium subscription at the moment (Daniel, 2026-11-01)**, so the subscription route would start a two-month wait from zero; the fee route (B) is the one that avoids it.
4. **Ad budget stage 1.** The plan's draft is about 5-8% of the 2M Robux over 7 days (100-160k), then gated stages (`docs/arcade-plan.md` section 7). The figure is yours. Note the stage-1 reach issue in section 0.
5. **Audience before Select:** (a) soft launch with a quiet 16+ audience to learn and fill the 250 trial plays, with no ads until gates read; (b) wait for Select before any ads; (c) ads to 16-17 and 18+ as the trial and a retention read. This changes what the gates mean. **Daniel's answer (2026-11-01): (c) ads to 16-17 and adults.** So the stage-1 gates read a 16+ cohort, not the 13-15 target. Set the campaign's age targeting to 16 and over, read D1/D7 and session as "16+ results", and treat any pass as a pass for that cohort only. Those plays also count toward the Select trial. Start the Select route (decision 2) in parallel so 13-15 players are not waiting on it.
6. **Soft-launch server size:** `Config.MaxPlayers` is now 12 (arcade plan). Daniel sets the same number in the place settings (card 108), or says to use 24.
7. **Voice and private-feeling rooms:** spatial voice on or off; keep karaoke rooms, party booths and the photo booth in the soft launch or defer (trends open question 3).
8. **"Mog" in public copy: closed.** Daniel removed it on 2026-11-29 (R-0064). Still open: whether the live Small-pack purchase test (ST-11) is done and by whom.

## 8. Re-check on the day

| Item | What to look at | Where |
|---|---|---|
| Select fee amount, refund condition (25 or 250), 250 vs 100 threshold, subscription rule | Both Select and publishing pages | Creator Hub |
| Whether hangouts are explicitly excluded from Select | Select page, newsroom post | Creator Hub, about.roblox.com |
| Label suggested for the cartoon launch | Dashboard after the questionnaire | Creator Hub |
| Social-hangout classification | Dashboard after the private publish | Creator Hub |
| Paid random items rules, restricted regions | Paid random items page | Creator Hub |
| Advertising standards (never read) and ad creative rules | Advertising standards page; DevForum policy post | Creator Hub, DevForum |
| Ad cost per credit (263 vs 285 Robux per credit) | Ads Manager at purchase | Creator Hub |
| Description length, icon and thumbnail specs, genre list, tags | Game settings in the dashboard | Creator Hub |
| Off-platform link rule | Community Standards | about.roblox.com |
| Creator Analytics measurement change on 2026-10-12 | DevForum post | DevForum |
| A rumoured Roblox Wallet from December 2026 (L) | Roblox announcements | DevForum |
| Catalog item count and `test` flags | `Catalog.luau`, `lune run tests/run catalog` | Repo |

## 9. Sources

- Select: https://create.roblox.com/docs/en-us/production/publishing/kids-and-select (H, read 2026-11-01, page summary)
- Publishing basics, audience, age gate: https://create.roblox.com/docs/en-us/production/publishing/publish-experiences-and-places (H, same)
- Content maturity and questionnaire: https://create.roblox.com/docs/en-us/production/promotion/content-maturity (H, same)
- Experience guidelines, social hangout: https://create.roblox.com/docs/en-us/production/promotion/experience-guidelines (H, same)
- Paid random items: https://create.roblox.com/docs/en-us/production/monetization/paid-random-items (H, same)
- Ads Manager: https://create.roblox.com/docs/en-us/production/promotion/ads-manager (H, same)
- Advertising policies DevForum post: https://devforum.roblox.com/t/new-advertising-policies-standards/4527365 (H, same; self-serve ads to all ages from 2026-05-04, under-13 ads contextual and sold directly, no rewarded formats for under-13s)
- Advertising standards page (404, not read): https://create.roblox.com/docs/en-us/production/promotion/advertising-standards
- Market brief with benchmarks and the other sources it cites: `docs/trends.md` (2026-11-01)
- Repo: `docs/design.md`, `docs/arcade-plan.md`, `docs/review-policy-mog.md`, `docs/review-policy-odds.md`, `docs/cards/x2-quest-board.md`, `docs/mog-cutscene.md`, `scripts/studio/README.md`, `.claude/agents/playtester.md`, `src/server/AnalyticsEvents.luau`, `src/server/ShopService.luau`, `src/server/MogService.luau`, `src/shared/Config.luau`
