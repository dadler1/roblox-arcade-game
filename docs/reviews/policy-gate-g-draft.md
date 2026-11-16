# Policy re-review, Gate G: aura perks going live (DRAFT, UNSIGNED)

**Status: DRAFT. Not signed. Nothing in this file switches anything on.** Written 2026-11-15 overnight by a docs-only Claude session with the `roblox-policy-compliance` skill. Daniel reads it, edits if he disagrees, and signs at the bottom. Then, and only then, the signed section is copied into `docs/review-policy-aura.md` (see "Signing and what it unlocks").

Inputs read: `docs/review-policy-odds.md`, `docs/review-policy-aura.md` (round 3 review, PA-3 and PA-2), `docs/cards/aura-timing-clash.md` (+ spec section 4, "Perk"), `docs/cards/aura-moves-loadout.md`, `src/shared/Config.luau` (`AuraClash.Perk`, `SetBonus`, `Passive`), `src/shared/AuraRules.luau`, `src/shared/ClashRules.luau`, `src/shared/ClashLayout.luau`, `tests/specs/cosmeticsets.spec.luau`.

## 1. Sources and how far to trust them

The Roblox pages could not be opened from this session (`create.roblox.com` and `about.roblox.com` are not on its network allowlist, so a page fetch failed with a DNS error). Every rule below comes from **web-search result summaries, not from reading the pages**. Treat each as "second-hand, check before signing". The quotes are the wording the search summaries returned.

| # | Source | Used for | Trust |
|---|---|---|---|
| S1 | [Paid random items policy guidelines](https://create.roblox.com/docs/production/monetization/paid-random-items) (Creator Hub) | definition, indirect purchases, odds disclosure, once-only prizes, `ArePaidRandomItemsRestricted` | Official page, read through a search summary |
| S2 | [Clarifying Requirements for Paid Random Items](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622) (DevForum announcement, reported as 26 May 2026) | odds before purchase for every outcome, "every outcome must provide some benefit", percentages sum to 100 | Official post, summary only; the date is from a third-party write-up |
| S3 | [Roblox Community Standards](https://about.roblox.com/community-standards) | "there cannot be a possible outcome which results in the user simply losing their payment"; probability modifiers and enhancement items count as paid random items | Official, summary only |
| S4 | [Question about the Paid Random Items policy](https://devforum.roblox.com/t/question-about-the-paid-random-items-policy/3495508) and [Update on paid random items restriction for UK users under 18](https://devforum.roblox.com/t/update-on-paid-random-items-restriction-for-uk-users-under-18/3072183) | the restriction is by `PolicyService`; an experience that declares paid random items and does not use the API becomes unavailable to UK users under 18 | Staff and community posts, summary only |
| S5 | Earlier reads recorded in `docs/review-policy-odds.md` (2026-11-01) and `docs/review-policy-aura.md` (2026-11-03) | the baseline this draft extends | Same fetch-summary limits, said there |

Rules as the summaries gave them:
- Paid random items include a wheel paid with Robux **and** a currency bought with Robux and spent at the wheel (S1, S3). Ours: tickets bought with Robux, spent on wheels. So **the wheels are paid random items**.
- "Developers must show the actual numerical odds" before purchase; shared odds may be stated once at the top of a list; odds of the remaining outcomes must be updated when an item can be won only once (S1).
- Items that change the odds of other random outcomes must be explained before purchase and the shown odds must update while active (S1, S3).
- Every outcome must give some benefit (S2, S3). Restricted players must not reach paid random item generators, and outcomes of restricted purchases may not be traded (S1, S4).
- **Not found in any source I could reach:** a rule about a status or gameplay effect carried by an item won from a paid random item, other than odds boosters. `docs/review-policy-aura.md` reached the same conclusion on 2026-11-03.

## 2. What is going live

Gate G (`docs/cards/aura-timing-clash.md`, AC14) blocks `Config.AuraClash.Perk.PerksLive = true` until a signed "Timing Clash perk" section exists in `docs/review-policy-aura.md`. Two companions ride with it:

| Item | What it does | Config today | Gate |
|---|---|---|---|
| **A. The perfect-window perk** | A worn Hat, Back item and Pet widen how much of a stop is *celebrated* as "Perfect" (sign, pet reaction, roar). Never a point, never a tiebreak, never a result. | `PerksLive = false`, `PerkCap = 0.05`, `ScoresOutcome = false`, `DisplayCompare = "raw"` | **Gate G, this review** |
| **B. The set bonus** | A worn complete themed set (Hat + Back + Pet, Common and Rare items only) adds 25 percent of a casual battle's base aura to the *passive* ledger, charged to the 100 battle cap in exact milli-aura. Never on placings or forfeits. Never taken. | Live behind `AuraClash.Enabled`; disclosure built (`DisclosureShown = true`) | Disclosure of paid-random exposure, PA-3; part of the Gate G text in the spec ("PA-3 footnote") |
| **C. Battle moves, starter roll** (R-0046 slice A) | One free roll of three starter moves per player, odds shown. No score effect. | `Moves.Enabled` not built yet | Own signed "Battle moves" section (AC22). Covered here as section 7 so the owner signs once. |

How the perk reaches a player (code facts, checked 2026-11-15): `AuraRules.perfectWiden` returns 0 while `PerksLive ~= true` and never more than `PerkCap`. Its only caller is `ClashLayout` (line ~297, display). `ClashRules.perfectShown` and `perfectShownLimit` are used for the flourish only and the file header says so (line 17). `PerkCap 0.05` moves the shown limit from 3.5 to at most 3.675 points off centre. The economy review put it at about +1.1 points of Perfects shown (21.9 to 23.0 percent).

## 3. Pass / fail table against our design

Legend: PASS = the design meets the rule as read; PASS* = passes on the design, an item is not yet verified in code or UI; OPEN = needs Daniel or a Roblox answer; FAIL = a change is needed before signing.

| # | Rule (source) | Our design | Result |
|---|---|---|---|
| 1 | Odds of every outcome shown before a paid spin, with every outcome listed (S1, S2) | "Prizes & odds" on each wheel, per-prize list, 4+ places past the first non-zero digit, rounding note (`docs/review-policy-odds.md`) | PASS |
| 2 | Every outcome gives some benefit (S2, S3) | A duplicate refunds tickets (5/15/40/100); no wheel outcome is empty | PASS |
| 3 | Items that change the *odds* of random outcomes must be explained and shown (S1, S3) | Perk and set bonus do not touch any wheel odds, battle result or pairing. `ScoresOutcome = false`; AC10 outfit fuzz (1,000 seeds) and AC13 simulation pin it | PASS (the rule is not triggered) |
| 4 | Restricted players (`ArePaidRandomItemsRestricted`) cannot reach paid random generators (S1, S4) | `ShopRules.restrictedFrom` fails closed; restricted players spin earned tickets only. The perk and set bonus read worn items only and never call `PolicyService` | PASS |
| 5 | Outcomes of restricted purchases not traded (S1) | No trading in the game | PASS (re-check on any trading card) |
| 6 | Paid random item exposure of a *side effect* (status or perk carried by a won item) is not covered by a rule I could find | Disclosure placed in Customize ("Adds aura" badge, `Config.Aura.HintSlots`), on the battle challenge cards and result (set bonus line) | PASS* on rules; see risk R1 on the odds-popup footnote |
| 7 | The perk must not be sold or boosted with Robux (ethics line, `docs/review-policy-aura.md` PA-3.5) | No product mentions aura or perks; Products grant tickets only (`Config.Products`) | PASS (source scan is a closing check, section 6) |
| 8 | Perk cannot make a paid-random item win battles (ethics and `docs/design.md` lines 82 and 108) | Daniel chose D1 = A on 2026-11-12: celebrate only. Option B (a perfect counts as 0 off) is **rejected** | PASS, with a standing condition: any change that lets the perk touch `off`, a round or aura is a new review |
| 9 | Set bonus must not push the passive ledger into the take, the floor or the hall of fame (PA-3.1, PA-4.4) | Passive ledger only; counted on the battle cap; never taken | PASS* (specs `aurarules`, `auraledger` exist; re-run before signing) |
| 10 | Gradient: sets hold Common and Rare only so the 2.2x passive gradient is untouched (PA-3.6) | `CosmeticSets` 8 sets, Common and Rare only (AC12) | PASS |
| 11 | No misleading claims about the perk (Community Standards, misleading content) | UI says the Perfect flourish only; the set bonus line says "never taken" | PASS* (copy in section 5) |
| 12 | Wheel and Customize surfaces do not *sell* aura (PA-3.4) | Aura text appears in Customize, the Aura Battles menu and the odds popup only; none on the spin button, shop, ticket packs, receipts | OPEN: the odds-popup footnote was **not found in `src/client`** (searched for "Worn pets" and "adds aura"). Verify it exists or decide to drop it (R1) |
| 13 | Kids and Select reach (Minimal or Mild label) | Perk is a visual flourish; no new violence or monetary element | PASS |
| 14 | Questionnaire answers stay true | "Paid random items: yes" already; no new topic | PASS (re-answer on the day) |

**Result: PASS with conditions. No FAIL.** Conditions are in section 4 (open risks) and section 6 (exact changes).

## 4. Open risks

| Id | Risk | Level | Why | Control now | Residual |
|---|---|---|---|---|---|
| R1 | Paid-random side effect not disclosed where the buying decision is made | Medium-low | A child buys tickets, wins a Legendary pet and does not know it adds aura or widens the Perfect flourish. No Roblox rule found, but misleading-content norms point to saying so at the wheel (PA-3 recommended an odds-popup footnote; Daniel's yes was pending) | Customize badge; set bonus line on battle surfaces | The wheel's odds popup has no aura line in `src/client` as far as I found |
| R2 | Perk perceived as pay-to-win | Medium-low | A bigger "Perfect" window sounds like an advantage even if it is only a flourish | Presentation only; `ScoresOutcome = false`; cap 5 percent; economy sim: top skill with no cosmetics beats an average all-Legendary player 80.97 percent (AC13) | Players may still believe it; copy must say "Perfect flourish only" |
| R3 | The perk is invisible to the wearer most of the time | Low (design) | +0.175 points on a 3.5 limit is hard to feel, so it may read as a hidden number | Honest copy; a spec fails if the threshold is rounded up (`ceil(3.15) = 4`) | A "perk that does nothing visible" is a trust issue, not a policy one |
| R4 | Doc-scan gate is a text check, not a legal one | Low | `cosmeticsets.spec` only needs the word "signed" in the section | Daniel's signature line below | Do not paste "signed" into the repo copy until he has signed |
| R5 | Set bonus wording drift (economy B2) | Low | The passive ledger can reach 120 a day with the bonus; "passive at most 100" refers to the tick record only | E2 documentation line in the card | One sentence in the disclosure must match `Config` (PA-3.3) |
| R6 | Rules changed on 26 May 2026 and may change again | Medium | Sources S2 to S4 are summaries; the rule on "benefit in every outcome" was clarified recently | Re-read the live pages the day of signing | Unknown until read |
| R7 | Classification as "social hangout" (16+) | Medium (not new) | Presence-earned status number | `docs/review-policy-aura.md` open item 2 | Check the dashboard after the private publish |

## 5. What the player sees (exact copy to approve)

Everything player-facing for the perk and set bonus, to be matched by a spec (PA-3.3: one source of numbers). Strings already in the repo are marked **(built)**.

| Where | Text | State |
|---|---|---|
| Aura Battles menu and both challenge cards, before Send and Accept | `Worn set bonus +25% aura, never taken.` and `Wear one Hat, Back item and Pet of the same set.` | **(built)** `ClashLayout.Copy.SetBonusLine`, `SetBonusHow` |
| Match result | The set bonus line with the amount, shown only when a set was worn | **(built)** |
| Customize cards for Pet, Hat, Back | `Adds aura` badge and the hourly rate | **(built)** `Config.Aura.HintSlots` |
| Perk: the Perfect sign in a battle | Same sign as today, shown for a slightly wider stop | needs no new text |
| Perk: Battle gear panel, one line under the worn Hat, Back and Pet | **Proposed:** `Rarer gear makes more of your stops shine as Perfect. It never changes who wins.` | NEW, Daniel to approve or change |
| Wheel "Prizes & odds" popup, one static footnote under the list, same words on every wheel | **Proposed (PA-3):** `Worn pets, hats and backs add aura: Common +x, Rare +y, Epic +z, Legendary +w an hour, up to 100 a day. Aura can't be bought and doesn't change who wins.` Numbers from `Config.Aura.Passive` | **NOT FOUND in `src/client`.** Decide (R1) |
| Nowhere else | No aura or perk text on the spin button, wheel banner, shop, ticket packs, Robux prompts, receipts, daily deals or any ad | rule PA-3.4 |

Words that must not appear near the perk: bonus odds, luck, boost, "better chance", "win more".

## 6. Exact changes needed

Before signing (docs and copy, no code in this review):
1. **Decide R1:** either build the odds-popup footnote above (and add it to the `mount-list` spec PA-3.4) or record in the signed section that the Customize badge and battle surfaces are the whole disclosure and why that is enough. Recommendation: build it; it is one static line and it keeps the buying decision honest.
2. **Approve the Battle gear panel line** in section 5 or replace it. Add it to `ClashLayout.Copy` (data) so a string spec can scan it for the banned words.
3. **Re-read S1 and S2 on the live Roblox pages** on the day of signing and note the date next to the signature. The search summaries are not a substitute.
4. **Re-run** `lune run tests/run aurarules auraledger cosmeticsets clashrules` and the economy simulator (`economy.spec`) on the commit that flips the flag. They must be green and `ScoresOutcome` must still be `false`.

When signed (the switch-on commit, a separate small commit by whoever builds it):
5. Copy the signed text (below) into `docs/review-policy-aura.md` under a heading that contains `Timing Clash perk`. The doc-scan reads that file, not this one.
6. Set `Config.AuraClash.Perk.PerksLive = true` in its own commit with the economy and clash specs green. Keep `PerkCap` at or under 0.05 and `ScoresOutcome = false`. Four specs currently assert the perk is **not** live: `clashlayout.spec` (line 245), `clashrules.spec` (line 78), `aurarules.spec` (line 592) and `cosmeticsets.spec` (line 83, an unconditional check beside its doc-scan case), and `tests/scenarios/aura.scenario.luau` (line 926) does too. Those cases change to "false unless the signed section exists" in the same commit, or the suite goes red.
7. Kill switch: `PerksLive = false` turns the perk off with no data change. Name it in the launch checklist.
8. Closing checks to add to `docs/launch-checklist.md`: source scan that no product, pass or prompt mentions aura or the perk; `ArePaidRandomItemsRestricted` treated player sees the same perk and spins earned tickets only; the live questionnaire re-answered.

## 7. Companion: Battle moves starter roll (R-0046 slice A), for the same signature

`docs/cards/aura-moves-loadout.md` AC22 needs a signed "Battle moves" section before `Config.Moves.Enabled = true`. It is not paid random: the roll is free, once per player, no Robux touches it, and nothing sells it.

| Rule | Design | Result |
|---|---|---|
| Paid random item rules apply to a roll bought with Robux or Robux currency (S1) | Roll costs nothing, once per player, granted by the server (`MoveClaim`), no ticket or Robux path (AC23) | PASS: not a paid random item. Odds are still shown |
| Show odds anyway (good practice and the 2026-11-02 lesson) | `starterOdds(beat)` lists every possible move and its percent from the same Config the roll uses; Entrance 35/35/30, Round 35/35/30, Finisher 70/15/15; the reveal shows them before Claim | PASS* (AC12; not built) |
| Every outcome gives some benefit | Every roll fills a loadout slot with a move that animates | PASS |
| No near-miss pressure on children | Face-down cards show no rarity; no re-roll | PASS |
| Move names: no real people, brands, mascots, game or film references, medical or appearance ridicule | Ten renames done in the card; **Sigma Stare** kept and flagged | OPEN: Daniel decides on "Sigma Stare" (slang, borderline; the safe option is a rename to "Cool Stare") |
| A move changes nothing about a stop, round or aura | `EffectsLive = false`, `EffectCap = 0`, AC13 | PASS |
| Add a "free starter roll" row to `docs/review-policy-odds.md` (economy E6) | not yet written | Change needed (docs only) |

Changes needed: decide "Sigma Stare"; add the free-roll row to `docs/review-policy-odds.md`; copy the signed "Battle moves" section into `docs/review-policy-aura.md`.

## 8. Signature

```
Gate G (Timing Clash perk, set bonus disclosure, Battle moves starter roll)
Reviewed by: ______________________   Date: ____-__-__
Live Roblox pages re-read on: ____-__-__   (S1, S2)
Decisions: R1 odds-popup footnote  [ ] build   [ ] record as not needed
           Battle gear line        [ ] approve  [ ] changed to: ______________________
           "Sigma Stare"           [ ] keep     [ ] rename to: ______________________
Signed (PerksLive may be set true):  [ ] yes   [ ] no
```

**DRAFT: unsigned. `PerksLive` stays `false` and `Config.Moves.Enabled` stays unbuilt until this block is signed and copied.**
