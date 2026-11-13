# PO review: Brandon's "Aura Battle Revamp" (Trello card 196, Game Ideas list)
Date: 2026-11-13 · Reviewer: PO session · Status: Daniel answered the four questions and approved the read-back on 2026-11-13; ledger entry R-0046 (clarified).

Source: https://trello.com/c/tPHlVaE7/196-aura-battle-revamp (Brandon, the owner of the group Aether Sim Studio). Normal route for a Game Ideas card is the scheduled `game-ideas-intake` run, then Daniel decides (`docs/ideas/README.md`). Daniel asked the PO to review it by hand because it touches the aura battle he has just redesigned.

## What the ticket asks for
Twelve sections in four phases: starter rolls (3, Common and Uncommon only); a move collection of meme moves in six rarities with 3 equipped slots; AI battles (generated from your moves, five difficulty tiers, no stat cheating) and player battles with matchmaking; combos and counters; **Crowd Favor** (a second score for how entertaining you were, separate from winning); rewards (XP, **Aura Coins**, performance rating); an 8-step ranked ladder (Rookie to Legendary, rank points, loss deducts at high ranks); move unlocking by Aura Coin rolls, rank milestones, achievements and events; saved progression; arcade integration; server-side validation. Phase 1 is onboarding, the Common/Uncommon pool, inventory and equip, AI battles, basic effects, results and persistence.

## Where it collides with what is decided or built
| # | Ticket says | What the repo and Daniel's decisions say | Effect |
|---|---|---|---|
| 1 | "Evaluate rock-paper-scissors as the foundation, do not automatically replace it" | 2026-11-12: Daniel chose the **Timing Clash** to replace RPS (R-0043; P1 to P3 built and reviewed, P4 to P8 queued, P8 retires RPS). The aura battle is a world scene of the players' real avatars and cosmetics | Moves must sit on top of the clash, or the clash decision is reopened. This is the first decision |
| 2 | HP and damage, combos, counters | The clash has no health bar: five rounds of a stop-the-meter score, exact ties replayed, server-authoritative | A damage model is a second battle system. Either moves dress and lightly modify rounds, or it is a new game |
| 3 | New currency "Aura Coins", XP, an 8-rank ladder | "Aura" already is the battle ledger (win 10, draw 3, loss 2, a 10% take gated by publish gate G1) with a **10-rung title ladder to Aura God** (`AuraTitles`); tickets are the only spend currency and every change goes through `DataService.addTickets` | A third currency and a second ladder next to two that exist. Needs the economy-analyst and a naming fix ("Aura Coins" next to "aura") |
| 4 | Coin rolls for moves | Random draws: `docs/review-policy-odds.md` (odds shown), `docs/review-policy-aura.md` (paid random items, gate for `PerksLive`). Earned-currency rolls are lower risk than Robux ones but still need disclosed odds and a re-review | Policy gate before any roll is built |
| 5 | Move names such as Kai Cenat Rage, Quandale Dingle, Grimace Shake, Chicken Jockey, Balkan Rage, Lobotomy Technique, Looksmaxxing, Negative Canthal Tilt | `CLAUDE.md`: no real brand names, originals only. A real streamer, a real person's meme, a brand mascot and a game/film reference are IP and likeness risks; "Lobotomy" and appearance-ridicule moves are poor fits for a 13 to 15 audience (design judgement, not legal advice; Roblox's rules decide) | Rename or drop about 8 of the ~20 sample moves. Generic internet-slang names (Sigma Stare, Default Dance, Fanum Tax) are lower risk and can stay pending the policy pass |
| 6 | "AI generated from the player's equipped moves and rank" | P3 built NPC regulars at fixed skill levels (Rookie, Regular, Sharp, Ace) that stop the meter by a seeded plan; no information advantage | Reconcile: skill level stays the AI's difficulty; moves only change what it wears and performs |
| 7 | Moves with their own animation and effect | Daniel's rule: the battle shows off real cosmetics and emotes; cosmetics catalog already has emotes and animation replacements; P4 builds presentation data by cosmetic kind and rarity | Overlap: a "move" could be a catalog emote with battle attributes rather than a second collection. Decide before art starts |
| 8 | Persistence, matchmaking, leaderboards, events | `ProfileSchema` and a remote change = Risk high (Opus review, re-review); matchmaking needs a population the venue does not yet have | Late phases; build only if players ask |
| 9 | One ticket | Four phases is months of work | Must be sliced; Brandon's own Phase 1 is itself large |

What fits without friction: server-side authority, configurable data tables and a central registry (`MogMoves.luau` already holds the three moves as data), starter-roll anti-farm rules, repeat-opponent diminishing returns (the ledger already uses repeat factors 1, 0.5, 0), AFK protection.

## Proposed plan (needs Daniel's answers below first)
0. **Now: no build.** Daniel decides the four questions. The aura wave (P4 to P8) keeps running unchanged; nothing here edits `MogService` or the clash.
1. **Read-back and ledger (po-intake):** one requirement per slice, status `clarified`, Brandon's words verbatim with the card link.
2. **Slice A, "Moves on the clash" (Brandon's Phase 1 reshaped):** a move registry (data, extends `MogMoves`/the catalog), three equipped slots, six rarities as a presentation ladder, starter rolls (3, Common/Uncommon, once), a loadout screen, moves performed as emotes at the clash's fixed beats, results show the move used. No new currency; no damage model; any score effect small, capped and kept outside who wins until policy clears it (same rule as the set perk, D1). Run `card-pipeline` (designer, ui-designer, economy-analyst) and judge the mockup with judge v2 on real captures, as the overlay was.
3. **Policy and economy gates:** re-review of odds and aura policy for rolls; economy-analyst on any new sink or source; name pass on every move.
4. **Build after R-0043 gate G** (so `MogService`, `AuraLedger`, `AuraService` are not edited by two waves): serial phases, Opus review on the phases touching `ProfileSchema`, remotes or payouts.
5. **Slice B (progression: XP, ranks reconciled with the title ladder), Slice C (Crowd Favor, combos), Slice D (matchmaking, leaderboards, events):** separate packs, each only after the previous one has shipped and shown play data.
6. **Cheap hook now:** ask the P4 builder (not yet started) to key `ClashShowcase` so a move id can be added later. No other change to the wave.
7. **Reply to Brandon** (Daniel's call, not sent by the PO): a short note that moves layer onto the Timing Clash, which names change and why.

## Daniel's answers (chat, 2026-11-13) and result
1. Moves layer on the Timing Clash (not replace, not park).
2. Reuse tickets and the aura title ladder; no Aura Coins, no 8-rank ladder.
3. Rename about 8 names to originals; a policy pass checks the final list.
4. Slice A only, after the aura wave.
Read-back approved: requirement **R-0046** (clarified). Next: card-pipeline design run for slice A.
