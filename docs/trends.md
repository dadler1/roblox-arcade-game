# Trends brief
Last run: 2026-11-01
Review again by: 2026-12-31
Scope: Roblox discovery, age-account, chat, ads and monetisation changes (Apr-Oct 2026); social-hangout, arcade/minigame and duel loops; emotes and clips for 13-15s; re-check of the evidence in `docs/arcade-plan.md` and `docs/research-2026-10-31.md`. Pages I only saw as search summaries are marked "(summary)".

Ratings: **H** Roblox filing, Creator Hub or DevForum. **M** credible third party. **L** tracker, blog, vendor (a hypothesis to test, not a fact).

## What changed since the last run
First run. The five things that matter most for the soft launch:
- **Roblox Select (ages 9-15) launched 2026-06-16 and excludes social-hangout games by default.** Every 13-15 player is on it. Our "13-15 lead" audience reaches us only through Select's review, so the Select path is now a launch gate (see Policy watch).
- **Recommendation ranking now looks 28 days out** (since the 2026-04 test and the 2026-06-15 rollout). Day-1 and day 2-7 retention gate day 8-28, so the first week decides distribution.
- **Platform tailwind has cooled.** Q2 2026 DAU 123M (+10% YoY) after 144M in Q4 2025; Q3 bookings guided down 14-18% YoY, with soft spending by under-13s in the US and Canada. Fair-first pricing is the right bet; do not plan on big-spender revenue.
- **Ads rules changed 2026-05-04** (self-serve to all ages, contextual-only under 13). The old note "ads are not served to under-13s" is only partly true now.
- **Chat needs an age check** (worldwide from 2026-01) and talks only within nearby age groups. This shapes who a 13-15 can duel and chat with.

**Earlier evidence: does it still hold?**
- Age mix of age-checked DAU 35 / 38 / 27 (under 13 / 13-17 / 18+): **holds**, quoted again for the last 7 days of Q2 2026 (H, [8-K](https://www.sec.gov/Archives/edgar/data/0001315098/000162828026051059/ex991-robloxq22026earnin.htm)). Age checks cover 57% of DAU, so this is an estimate (H, same page).
- Ranking signals (play-through, retention, bounce, co-play, 60-min cap, originality): **holds and extended** (28-day window, QPTR split). Details below.
- "Median session fell 36 to 26 min; under 6 min is about 6% D1": **not re-checked** (the 2025 report is M). Newer data: median game session 9.8 min, median D1 10.3%, D7 1.6%, top 1% D1 22.2% (500+ games, Aug 2025-Jul 2026; M, [GameAnalytics](https://www.gameanalytics.com/cn/reports/2025-roblox-report), summary).
- "Hangout in the title means 16+": **holds, and is stricter than we assumed** (definition below, H).
- "Ads are not served to under-13s": **outdated**; they are, contextually and sold directly (H, [DevForum](https://devforum.roblox.com/t/new-advertising-policies-standards/4527365)).
- Paid random items need shown odds: **holds**; the docs page shows an August 2026 update but I found no new rule (H, [docs](https://create.roblox.com/docs/production/monetization/paid-random-items), summary).
- "No reliable numbers for daily-login, friends or leaderboard uplift": **still true**; I found none either.
- Live-count table (June 2026 snapshot): **updated**; see the first trend row below.

## Trends
| Trend | Evidence (link, rating, date) | What it means for our loop | Pillar fit | Action |
|---|---|---|---|---|
| Ranking now rewards 28-day retention. Signals: play-through rate, first-play bounce (leaving under 60 s or 61-180 s), play days, playtime (60 min/day cap), intentional co-play days (joins, invites, private servers), qualified sessions, spend days | [Discovery docs](https://create.roblox.com/docs/en-us/discovery.md) H; [DevForum](https://devforum.roblox.com/t/recommended-for-you-algorithm-improvements-that-better-value-long-term-retention/4684575) H 2026-06-15 | Reasons to return on distinct days matter more than minutes in one visit. A new game gets no stated cold-start grace. Day 8-28 is unlikely to be strong if days 1 and 2-7 are weak | Fair, hang out | **Adopt** |
| First-minute bounce is scored in two bands (under 60 s, 61-180 s) | Same sources, H | ONB1 (hint, beam, first cabinet) targets exactly this. Measure time to first sit | Instantly familiar | **Adopt** |
| Age accounts: Select (9-15) shows only Minimal/Mild/Moderate games that pass review; social hangouts, free-form drawing and sensitive content are excluded by default | [Newsroom](https://about.roblox.com/newsroom/2026/04/introducing-roblox-kids-and-select-accounts) H 2026-04-13; [Creator Hub](https://create.roblox.com/docs/en-us/production/publishing/kids-and-select) H | The 13-15 audience is only reachable as a game-led, Mild-or-Moderate arcade, not a hangout. Entry has a trial phase and a 250-plays threshold (below) | Hang out first (conflict) | **Adopt** (gate) |
| Social-hangout definition: primary theme or activity is talking or interacting by chat or voice. Without private spaces: 16+. With private spaces: ID-verified 18+ | [Experience guidelines](https://create.roblox.com/docs/en-us/production/promotion/experience-guidelines) H (no date shown) | Reservable party booths (R7), jobs and a phone can pull us toward this label. Keep them optional, open and secondary to the games | Hang out first (conflict) | **Adopt** (guardrail) |
| Chat needs an age check; users chat only with nearby age groups (six groups) | [Business Wire](https://secure.businesswire.com/news/home/20260107986568/en/Roblox-Requires-Users-Worldwide-to-Age-Check-to-Access-Chat) H 2026-01-07 | Unchecked players cannot chat, so the game must read without chat: emotes, preset callouts, hearts and claps already do | Hang out first | **Adopt** |
| Platform growth slowed; monetisation per hour fell for young US/CA players; engagement moved to lower-monetising games | [Q2 8-K](https://www.sec.gov/Archives/edgar/data/0001315098/000162828026051059/ex991-robloxq22026earnin.htm) H 2026-07-30; Q3 2025 DAU 151.5M: [GamesBeat](https://gamesbeat.com/roblox-had-151m-daily-active-users-in-q3-2025/) M. DAU is not strictly comparable (bot filtering, Russia reinstated, age checks) | Do not model on 2025 growth. A cheap, fair economy suits a spend-cautious young audience | Fair | **Watch** |
| Emotes are a main avatar-expression channel: users updated avatars 274M times a day in 2025; "dance" topped Marketplace search in H2 2025; creators can sell emotes | [GamesBeat on Roblox Replay](https://gamesbeat.com/roblox-saw-274m-daily-avatar-updates-in-2025/) M 2025-12-16; [DevForum](https://devforum.roblox.com/t/avatar-creators-can-publish-and-sell-emotes-on-marketplace/3866987) H | Supports emote-as-move-skin (MG2) and emote cosmetics. No reliable emote sales totals exist; the "180% growth" claim is L | Cosmetics as reward | **Adopt** |
| Clips: Roblox Moments (short video feed with a join button) was 13+ and in beta at launch; a Captures API lets players record moments in an experience. One secondary source says Moments is off for under-16s at the Select launch | [DevForum](https://devforum.roblox.com/t/roblox-moments-a-new-era-of-user-generated-discovery-for-experiences-and-gameplay-is-here/3919813) H 2025-09-05 (updated 2026-07-14); conflicting claim: [Endsights](https://endsights.com/roblox-age-based-roblox-kids-and-select-accounts-now-globally-available) L | Do not count on Moments for 13-15s. Clip-worthy beats still help, because players can screen-record anywhere. I found no good data on 13-15s sharing Roblox clips | Hang out first | **Test** (Captures API) |
| "Mog" as a theme: one mog-themed looks/body simulator peaked at 42K CCU on 2026-09-20 and was down 58% over 30 days at the time of the tracker page | [RoWatcher](https://rowatcher.com/games/10764479526/1-mog-evolution/dying) L; [codes page](https://www.pcgamesn.com/roblox/mog-or-die-codes) L 2026-08 | The slang has reach but the looks-based loops spike and fade. Our skill-duel meaning stays safe only if the copy never rates looks. No evidence that "mog" helps ranking or Moderation | Ethics | **Watch**; A/B the tagline as planned |
| Live counts (June 2026 snapshot) are led by roleplay, simulator and idle/RNG formats; the closest minigame/party titles are far smaller (a party-minigame title peaked at 13K CCU in Aug 2026) | [RoWatcher](https://rowatcher.com/news/the-most-popular-roblox-games-right-now-ranked-by-live-players) L; [Make a Party](https://rowatcher.com/games/10517428659/make-a-party) L | An arcade hub is a niche. No reliable numbers for small arcade hubs; plan on organic reach staying modest and ads being a test | Original games | **Watch** |
| Creator Rewards pay 5 Robux per user who spends at least 10 min in the experience that day (first three qualifying experiences count) | [Creator Rewards docs](https://create.roblox.com/docs/en-us/creator-rewards.md) H (framework may change) | A 10-minute floor per day is a useful design target and matches the 15-19 min session target | Fair | **Adopt** (as a target only) |
| Roblox ad rules since 2026-05-04: self-serve ads to all ages; under-13 ads contextual and sold directly; registration and labels for brand integrations; revenue share on brand deals from early 2027 | [DevForum](https://devforum.roblox.com/t/new-advertising-policies-standards/4527365) H 2026-06-17 update | Our soft-launch ad test is allowed. Brand integrations are out of scope. Self-serve cost figures in blogs are L | Fair | **Watch** |
| Retention benchmarks: median D1 10.3%, D7 1.6%, D30 0.5%; top 1% D1 22.2% | [GameAnalytics](https://www.gameanalytics.com/cn/reports/2025-roblox-report) M (summary, Aug 2025-Jul 2026) | Our gate "D1 in double digits" is the median, not a strong result. No minigame/arcade benchmark exists; the genre tables I found cite no data | Fair | **Adopt** (recalibrate gates) |
| Daily or event loops (streaks, calendars, limited-time events) | I found no public uplift numbers (see also arcade-plan #10); Roblox's own signal is "play days" over 28 days | Use the daily gift and quest board to create return days, but test with holdouts. Loss framing is out | Fair | **Test** |

## Gameplay-loop implications
Candidates for cards, not cards.
- **Play-day ladder, not minutes.** Make each day's visit short and complete: a daily goal that takes 5-8 minutes and ends cleanly. Roblox counts return days over 28 days.
- **Co-play invitations.** Invite a friend to a tournament bracket, or "join friend" from the arena. Roblox's co-play signal counts joins and invites.
- **First 3 minutes as a single story.** Cabinet, then first win, then first mog against a tutorial regular. Measure the share who reach a first mog before 3 minutes (the bounce bands end at 180 s).
- **Emote-first expression.** Let non-chatting players say something with emotes in lobbies, queues and the arena. Chat may be off for many players.
- **Clip beats without a clip feature.** Make the mog reveal, the champion banner and a perfect run readable in 3 seconds on a phone-recorded screen. Test the Captures API later.
- **Select path build-out.** Label Mild or Moderate, no social-hangout framing, no free-form drawing, and prepare the publish requirements early so launch is not blocked by review.

## Guidance per agent
**game-designer** — Write the game as "arcade with mogs", with socialising as a by-product, not the headline. Treat anything that looks like reservable private spaces (party booths, rooms) as a hangout risk; make them open, optional and last. Design for no chat: every social action must work with emotes, hearts and preset lines. Favour reasons to return on separate days over longer single sessions. Keep every new mog or duel idea skill-based, opt-in and free of looks-rating.
**ui-designer** — Design for phones first and for no chat: every cue (mog, emote, callout, result) reads through icon, colour, motion and sound, with a reduced-motion version. Make the first 3 minutes legible without reading. Make mog reveals, champion banners and perfect-run results readable in 3 seconds on a phone-recorded screen, since players clip by screen recording. Keep rewards proportionate and honest; no countdown or loss framing around paid items. (Added from the ui-reviewer block and the loop implications above; the next `market-researcher` run replaces it with researched guidance.)
**economy-analyst** — Do not assume a growing, spend-willing young audience: model spending as weak and keep fair-first pricing. When judging daily rewards, count return days over 28 days, not only per-day tickets. Use a 10-minute day as the lower bound of a satisfied visit. Flag any proposed pricing that reads as paid random for restricted accounts.
**ui-reviewer** — Phones first (the Select cohort is young and mobile). Check that every social cue (mog, emote, callout) works with no chat text, and that no screen shows a countdown or loss framing around a paid item. Check that nothing reads as a hangout pitch (e.g. "hang out", "roleplay") in the first screens.
**playtester** — Measure: seconds to first sit (target well under 60), whether a new player reaches a first win or first mog inside 180 seconds, how many separate-day goals feel reachable, and whether a brand-new player with chat unavailable can still understand the arena. Record the median visit length against the 10-minute floor.
**code-reviewer** — Check that duels and tournaments honour block lists, "Duels off" and age-group limits (assume unknown age = restricted). Check no PII or age data is logged in custom events. Check that remote validation also covers any new Captures or share hooks. Check paid-random gating uses `PolicyService` with "unclear" counting as restricted.

## Policy watch
- **Select entry rules (2026-06-16 launch):** Minimal/Mild/Moderate label; developer ID and 2-step verification; a one-time refundable per-game fee or an active Roblox Plus/Premium subscription at least two months old; trial phase for age-checked 16+ users, then about 250 unique plays from highly engaged age-checked users in 60 days; an optional refundable 50,000 Robux expedited review. [Creator Hub](https://create.roblox.com/docs/en-us/production/publishing/kids-and-select) H. A recap claims the 250 threshold drops to 100 in November 2026; I could not verify it (L).
- **Content labels:** unrated games are restricted for everyone. The questionnaire must reflect the most mature content. Violence means intentional force against players or NPCs, and must be disclosed; visible violence with realistic consequences is Moderate or Restricted. The page does not address cartoon launches; keep the confetti stunt-double framing and state it in the questionnaire. [Experience guidelines](https://create.roblox.com/docs/en-us/production/promotion/experience-guidelines) H.
- **Ranking:** QPTR replaced by play-through, bounce and session quality; 28-day retention; Creator Analytics measurement changed on 2026-10-12 (a measurement change, not a ranking change per a secondary summary, L; check the DevForum post before comparing numbers across that date).
- **Ads:** see the table. Registration and labels for brand deals are required since 2026-05-04; revenue share from 2027. H.
- **Paid random items:** odds and every possible outcome must be shown; region and age restrictions via `PolicyService`; UK under-18 restriction known. H (docs, summary).
- **Chat/age:** age-check required for chat since 2026-01. H.
- **Not verified, from a conference recap (L):** a Roblox Wallet from December 2026. Re-check before relying on it.

## Rejected trends
- **Looks, height or body-rating "mog" loops:** rating other players' bodies or looks breaks the ethics check for a young audience. Our mog is a skill duel only.
- **Steal-and-run and meme-chaos loops that take from others:** they fit no pillar (hang out, fair) and rely on loss framing.
- **Hidden-odds or Robux-driven egg and chest loops:** fail the paid-random and nothing-gambling-like rules beyond the odds-shown wheel we already have.
- **Streaks that reset, "limited-time" countdowns on paid items, FOMO events:** loss framing for a young audience.
- **Brand integrations and sponsored in-game items:** need registration and labels, revenue share from 2027, and contextual rules for under-13s. Out of scope for a soft launch.
- **Public leaderboards that rank duel losers, and spite-vote rating:** one of the top complaints in rated-outfit games. Keep reactions low-stakes.
- **Relying on a platform clip feed:** age access is unclear for Select users.

## Open questions for Daniel
1. **Pillar 1 wording.** "Hang out first" collides with the Select hangout exclusion. Should the pillar and `docs/design.md` say "play together first" for external copy, while internal intent stays social?
2. **Select route.** The cost options are a one-time refundable per-game fee or a Plus/Premium subscription held two months. I give no spending advice; this needs your decision before the publish date, because the subscription needs two months of lead time.
3. **Party booths (R7), jobs and the phone.** Do we keep them in the soft launch, given the "private spaces" and hangout-label risk? Option: defer R7 until the questionnaire result is known.
4. **Age signal for duels.** "Friends-only until an age signal exists" was written before the age-group system. Does the platform expose a developer-readable age group? I did not find it; check `PolicyService` and the Creator Hub.
5. **Tagline test.** Is the "mog" tagline worth the risk given that the looks-based theme faded and the slang's origin is looks ranking? Keep the A/B and the fallback to "Flex".

## Sources
- Roblox Q2 2026 8-K (H): https://www.sec.gov/Archives/edgar/data/0001315098/000162828026051059/ex991-robloxq22026earnin.htm
- Recommended For You update (H): https://devforum.roblox.com/t/recommended-for-you-algorithm-improvements-that-better-value-long-term-retention/4684575
- Roblox newsroom, discovery (H): https://about.roblox.com/newsroom/2026/06/optimizing-discovery-great-games-reach-millions-players-roblox
- Discovery docs (H): https://create.roblox.com/docs/en-us/discovery.md
- Kids and Select docs (H): https://create.roblox.com/docs/en-us/production/publishing/kids-and-select
- Kids and Select announcement (H): https://about.roblox.com/newsroom/2026/04/introducing-roblox-kids-and-select-accounts
- Experience guidelines (H): https://create.roblox.com/docs/en-us/production/promotion/experience-guidelines
- Advertising policies (H): https://devforum.roblox.com/t/new-advertising-policies-standards/4527365
- Paid random items (H): https://create.roblox.com/docs/production/monetization/paid-random-items
- Age checks for chat (H): https://secure.businesswire.com/news/home/20260107986568/en/Roblox-Requires-Users-Worldwide-to-Age-Check-to-Access-Chat
- Roblox Moments (H): https://devforum.roblox.com/t/roblox-moments-a-new-era-of-user-generated-discovery-for-experiences-and-gameplay-is-here/3919813
- Creator Rewards (H): https://create.roblox.com/docs/en-us/creator-rewards.md
- Sell emotes on Marketplace (H): https://devforum.roblox.com/t/avatar-creators-can-publish-and-sell-emotes-on-marketplace/3866987
- Roblox Replay 2025 via GamesBeat (M): https://gamesbeat.com/roblox-saw-274m-daily-avatar-updates-in-2025/
- Roblox Q3 2025 DAU via GamesBeat (M): https://gamesbeat.com/roblox-had-151m-daily-active-users-in-q3-2025/
- GameAnalytics Roblox report page (M, summary): https://www.gameanalytics.com/cn/reports/2025-roblox-report
- Endsights on Kids/Select (L, conflicts on Moments): https://endsights.com/roblox-age-based-roblox-kids-and-select-accounts-now-globally-available
- RoWatcher live counts, June 2026 snapshot (L): https://rowatcher.com/news/the-most-popular-roblox-games-right-now-ranked-by-live-players
- RoWatcher mog-themed game tracker (L): https://rowatcher.com/games/10764479526/1-mog-evolution/dying
- RoWatcher party game tracker (L): https://rowatcher.com/games/10517428659/make-a-party
- Mog-themed game codes page (L): https://www.pcgamesn.com/roblox/mog-or-die-codes
- Not used (no cited data): https://rowatcher.com/news/retention-benchmarks-by-roblox-genre-what-good-actually-looks-like
