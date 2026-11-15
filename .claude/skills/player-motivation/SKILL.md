---
name: player-motivation
description: Design and review gameplay loops, rewards, progression and the ticket economy in Board Game Hangout using research on player motivation (Self-Determination Theory, flow, MDA, reinforcement schedules, goal gradient), with an ethics check for a young audience and Roblox's paid-random-item rules. Use when adding or changing payouts, prize wheels, daily goals, streaks, boosts, collections, leaderboards, celebrations or shop offers, or when asked why something isn't fun or why players don't come back.
---

# Player motivation

Use this skill to make loops satisfying and players want to come back **because the game is good**, not because it has hooked them. About 40% of Roblox players are under 13, so every reward mechanic gets the ethics check in step 5 before it ships.

Related skills: tune the numbers with `roblox-economy-balancing`, plan the first week with `roblox-retention-monetization` and `roblox-quest-progression-systems`, and handle policy with `roblox-policy-compliance`. Juice comes from `game-feel` and `roblox-animation-audio-feedback`. Measure everything with Roblox's `rbx-instrument-analytics`, and A/B test with `rbx-configs-experimentation`.

## The game's reward system today
Read these before proposing changes. Numbers live in `src/shared/Config.luau`.
- **Earning tickets:**
  - games pay tickets (`Config.Payouts`): wins and draws in board games, points converted to tickets in arcade games
  - arcade games share one daily pool of 90 tickets (`Config.Payouts.ArcadePool`; full rate for a game's first 20, then half)
  - repeat matches against the same opponent within 24 hours pay less (`Config.DiminishingReturns`)
- **Spending tickets:** prize wheels (`Config.Wheels`: Basic 50, Epic 100, Super Epic 250 tickets) with published rarity odds, and cosmetics from `Catalog.luau`. Epic and Legendary wins are announced to the server (`Config.AnnounceRarities`).
- **Robux:**
  - ticket packs (`Config.Products`)
  - a Seasonal Wheel paid in Robux
  - a 2× boost lasting 7 days (`Config.BoostMultiplier` and `Config.BoostSeconds`)

  Tickets can be bought with Robux, so **ticket wheel spins are paid random items**. `ShopService.luau` already applies `PolicyService.ArePaidRandomItemsRestricted`. Keep that path intact for every new random reward.

## Workflow
1. **Name the loop** using MDA (Hunicke, LeBlanc & Zubek, 2004). The MDA framework describes a game as three layers:
   - the **mechanic**: what the player does
   - the **dynamic**: what happens over repeated play
   - the **aesthetic**: the feeling it should produce, such as challenge, fellowship, discovery or expression

   Design backwards from the aesthetic. A hangout's main aesthetic is **fellowship**, with challenge second.
2. **Check the three needs** from Self-Determination Theory (Ryan, Rigby & Przybylski, 2006). Players keep playing, and enjoy it more, when the game meets these three needs:
   - **Competence:** clear goals, feedback the player can read, and a visible improvement curve. Examples: a personal best, a "you beat 70% of players" result, a ladder of skill tiers.
   - **Autonomy:** meaningful choices. Which game to play, which cosmetic to aim for and how to show it off. No forced paths, and rewards that don't dictate how to play.
   - **Relatedness:** friends matter. Co-op goals, shared celebrations, spectating, rematch buttons, and showing off cosmetics in the venue.

   For each need, score the loop weak, OK or strong, and fix the weakest first.
3. **Check difficulty and flow** (Csikszentmihalyi; Chen, 2007). Challenge should rise with skill: the arcade games' `Stages` tables are this curve. Look for spikes that are too hard (people quit) and flat stretches that are too easy (people get bored). Give every session an early win, and let players pick their difficulty where possible.
4. **Shape the reward schedule.** Use the following, and say which ones a design relies on:
   - **Fixed rewards for effort.** Every match pays something predictable. This builds trust and supports competence.
   - **Goal gradient** (Kivetz, Urminsky & Zheng, 2006). Effort speeds up as a goal gets close, so show progress bars toward the next cosmetic or wheel spin ("38 / 50 tickets").
   - **Endowed progress** (Nunes & Drèze, 2006). A goal that starts partly filled gets completed more often. For example, a new player's first collection starts at 1/5.
   - **Variable rewards** (Skinner's variable-ratio schedule) are the strongest driver of repeat play and the most open to abuse. Use them for **cosmetic surprise only**, never for progression power. Always show the odds. Add a pity guarantee ("a Rare or better within 10 spins") so bad luck has a ceiling.
   - **Rare-moment celebrations.** Make them big for the person who wins, and modest for everyone else. Server-wide announcements turn one person's rare win into a nudge to gamble for everyone watching, so keep them for genuinely rare moments.
   - **Collections and completion.** Sets with a visible "4 / 6" pull players towards finishing a set, a self-driven goal that's healthier than pressure from a timer.
5. **Run the ethics check.** A design must pass every line below, or get changed. These rules come from the UK Age Appropriate Design Code standard 13 (nudge techniques), the FTC's 2022 case against Epic Games over Fortnite (dark patterns in purchases), and Roblox's paid-random-items policy.
   - [ ] **No loss-framed pressure.** No "your streak dies tonight", no expiring tickets, no fear-of-missing-out countdowns on paid items. Streaks should **pause, not reset**: missing a day keeps the best streak and simply stops it growing.
   - [ ] **No grinding to the point of exhaustion.** The daily caps and diminishing returns are a feature. Keep them, and give players a clear "you're done for today" moment.
   - [ ] **Purchases are separate from play.** No buy prompts in the middle of a match or straight after a loss, no tricks that confuse the price, no decoy pricing on ticket packs, and no accidental-purchase layouts. A purchase button must never sit where a play button usually is.
   - [ ] **No pay-to-win.** Robux and boosts speed up cosmetics only. They never touch match outcomes, skill ratings or leaderboards.
   - [ ] **Paid random items:**
     - show every possible outcome and its odds before the spin
     - show odds changes from any boosts
     - respect `ArePaidRandomItemsRestricted`
     - don't allow trading of paid random results where the policy forbids it
   - [ ] **Social pressure must be positive.** Celebrate taking part. No public shaming, no "your friend spent X" messages, and gifting has to be opt-in.
   - [ ] **The design works for a 9-year-old with no Robux.** If a non-paying child would feel excluded or tricked, redesign it.
6. **Measure it.** Name 2–4 metrics before building:
   - first-session matches played
   - day-1 and day-7 return
   - average wheel spins per player
   - share of players reaching their first cosmetic
   - share of spending in the first 10 minutes, which should be low

   Use `rbx-instrument-analytics` for funnel and economy events. Put new tunables in `Config.luau`, or in ConfigService through `rbx-configs-experimentation` when they need A/B testing.

## Output
For a design or review, return the following:
1. **Loop:** the MDA layers in one line each.
2. **Needs:** competence, autonomy and relatedness, each scored with one fix.
3. **Rewards:** fixed or variable, the goal-gradient and collection hooks used, and the pity rule if there's any randomness.
4. **Ethics checklist:** pass or fail for each line, with the change for any failure.
5. **Config changes:** keys and values in `Config.luau`, plus how each can be tested in Lune.
6. **Metrics:** what to measure, and the result that would change the design.

## Sources
- Hunicke, LeBlanc & Zubek (2004). *MDA: A Formal Approach to Game Design and Game Research.* AAAI Workshop on Challenges in Game AI.
- Ryan, Rigby & Przybylski (2006). *The Motivational Pull of Video Games: A Self-Determination Theory Approach.* Motivation and Emotion 30.
- Csikszentmihalyi (1990). *Flow.* Chen (2007). *Flow in Games (and Everything Else).* Communications of the ACM 50(4).
- Kivetz, Urminsky & Zheng (2006). *The Goal-Gradient Hypothesis Resurrected.* Journal of Marketing Research 43.
- Nunes & Drèze (2006). *The Endowed Progress Effect.* Journal of Consumer Research 32.
- UK ICO, *Age Appropriate Design Code*, standard 13: Nudge techniques.
- US FTC v. Epic Games (2022): $245M refund order over dark patterns in Fortnite purchases.
- Roblox Creator Hub, *Paid random items*: https://create.roblox.com/docs/production/monetization/paid-random-items
