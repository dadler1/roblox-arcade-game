# Policy re-review: Wishlist meter and pity rule (DRAFT, UNSIGNED)

**Status: DRAFT. Not signed.** Written 2026-11-15 overnight by a docs-only Claude session with the `roblox-policy-compliance` skill. This is the "P0 policy gate" of `docs/cards/progression-without-a-wall.md`: P5 (the Wishlist meter) may not start until a Wishlist row exists in `docs/review-policy-odds.md` (AC17), and Daniel approves the odds wording. Nothing here changes code or the odds file; the exact row to paste is in section 6.

Inputs: `docs/cards/progression-without-a-wall.md` (spec, "Mechanics and numbers" 5, AC13 to AC17, AC19, Decisions 6 to 8 and 11), `docs/reviews/progression-without-a-wall-economy.md` (section 4, the meter), `docs/review-policy-odds.md`, `docs/review-policy-aura.md` (PA-3), `src/server/ShopService.luau`, `src/server/WheelService.luau`, `src/shared/WheelRules.luau`, `src/shared/Config.luau` (`Wheels`, `DuplicateRefunds`, `Products`). `WishRules` and `Config.Wishlist` do not exist yet; this reviews the design.

## 1. Sources and how far to trust them

Roblox's own pages could not be opened from this session (`create.roblox.com` and `about.roblox.com` are not on its network allowlist). Rules below come from **web-search summaries, not page reads**; treat each as second-hand and re-read the live pages before signing.

| # | Source | What it gave |
|---|---|---|
| S1 | [Paid random items policy guidelines](https://create.roblox.com/docs/production/monetization/paid-random-items) | scope incl. currency bought with Robux; numerical odds before purchase; shared odds may be stated once ("Odds for each item listed below: X%"); odds of remaining outcomes updated when an outcome can be obtained once; `ArePaidRandomItemsRestricted`; no trading of restricted outcomes |
| S2 | [Clarifying Requirements for Paid Random Items](https://devforum.roblox.com/t/clarifying-requirements-for-paid-random-items/4654622) (DevForum announcement) | odds of every outcome before purchase as percentages summing to 100; every outcome must give some benefit. Date reported as 26 May 2026 by a third party |
| S3 | [Roblox Community Standards](https://about.roblox.com/community-standards) | "there cannot be a possible outcome which results in the user simply losing their payment"; items that change odds ("Probability Modifier") and enhancement items count as paid random items |
| S4 | [Question about the Paid Random Items policy](https://devforum.roblox.com/t/question-about-the-paid-random-items-policy/3495508), [Guidelines around users paying for random virtual items](https://devforum.roblox.com/t/guidelines-around-users-paying-for-random-virtual-items/307189) | staff and community reading of pity and enhancement items |
| S5 | `docs/review-policy-odds.md` (2026-11-01), `docs/review-policy-aura.md` (2026-11-03) | the baseline, same fetch-summary limits |

Rules as summarised:
- "Items that change the odds of other random outcomes" must be **explained before purchase**, and the odds shown must **update while the item is active** to show the user's true odds (S1, S3).
- One search summary says "pity systems are listed among enhancement items". **I could not confirm that sentence on a Roblox page.** I found no Roblox text that defines or names pity rules specifically. Treat the meter as in scope until Roblox says otherwise.
- The disclosure moment for an indirect purchase is when the currency is spent on the random item, not when the Robux is spent (S1's seed example: odds before the player "plants the seed"). For us that is the spin screen; the ticket pack screen is the earlier touchpoint.
- **Not found:** any rule against pity or guarantee mechanics as such, any rule on a "wishlist" of target items, any rule on children and meters. No source on a minimum odds precision beyond what `docs/review-policy-odds.md` already recorded (4 places past the first non-zero digit, 2026-11-01).

## 2. What is being reviewed

From the card, as approved in chat on 2026-11-13 (Decisions recorded in its Status row; Decision 7 and 11 are recommendations, not recorded as decided):
- The player picks one **unowned, ticket-pool** item as a target and can change it any time; points are kept.
- **Spins fill 1 point per 50 tickets of wheel cost** (Basic 1, Epic 2, Super Epic 5), same rate on every wheel. **Play fills 1 point per counted finish, at most 1 a UTC day.**
- The bar is full at **Common 10, Rare 20, Epic 40, Legendary 80** points (500 / 1,000 / 2,000 / 4,000 tickets of spins).
- A full bar **grants the target outright**, once, saved before it is shown. This is a separate grant, **not a rigged spin**, so no wheel odds change. Overflow carries; a spin that wins the target naturally keeps the points and the player picks again.
- Robux: tickets bought with Robux fill the meter exactly like earned tickets. **No extra for Robux.** Tickets cost a flat **0.5 R$ each** (`TicketsSmall` 100 for 50 R$, `TicketsMedium` 300 for 150 R$). No product sells points, fills, targets, XP or levels (AC19).
- Season items cannot be targets during their season. The meter never links to the shop. Restricted players spin earned tickets only (unchanged).
- Economy, from the analyst's model (not telemetry): with 1 play point a day a casual reaches a named Common / Rare / Epic / Legendary in 4.6 / 9.2 / 18 / 37 days against 72 / 189 / 297 / 528 days naturally. A named item at published odds costs 4,286 / 11,200 / 17,600 / 31,250 tickets; the meter costs 500 / 1,000 / 2,000 / 4,000 tickets of spins.

## 3. Pass / fail table against our design

PASS = meets the rule as read; PASS* = passes on the design, not built or not verified; OPEN = needs Daniel or a Roblox answer; FAIL = change needed before the build.

| # | Rule or principle (source) | Our design | Result |
|---|---|---|---|
| 1 | Odds of every outcome before a paid spin, with every outcome listed (S1, S2) | Existing "Prizes & odds" screen per wheel, unchanged. The meter does not alter it (AC15, 10,000-seed comparison with and without a meter) | PASS |
| 2 | Odds must reflect the user's true odds when an odds-changing item is active (S1, S3) | The meter grants a **separate** item; wheel odds are the same with it on, off, full or empty. Therefore the "true odds" never move | PASS, but see risk R1: this is the argument that keeps us out of the "Probability Modifier" definition, and it only holds if AC15 holds |
| 3 | Items that change odds must be explained before purchase (S1, S3) | The rule, target, fill and odds list are on the wheel screen before every spin (AC16). Spin! stays unobstructed | PASS* (not built) |
| 4 | Every outcome gives some benefit (S2, S3) | Every spin fills the meter and gives a prize or a duplicate refund (5/15/40/100); no empty outcome | PASS |
| 5 | A guarantee must be exactly as stated | A full bar grants the target once, idempotent, saved before it is shown (AC14); the target must be unowned and in the ticket pool so it is never a duplicate | PASS* (spec rows exist; verify scenario) |
| 6 | Restricted players cannot reach paid random generators (S1, S4) | They spin earned tickets only. The meter grant itself has **no random element**, so for them it is an earned reward; play fills it too | PASS |
| 7 | Convenience, not advantage: Robux may buy convenience only | Robux buys tickets at a flat 0.5 R$ each; the meter fills at the same rate from earned and bought tickets; nothing is Robux-only; no product touches the meter (AC19). Spinning is not required to fill it (1 play point a day) | PASS |
| 8 | No hidden or deceptive pricing | One flat price per ticket, no decoy pack, no bundle that hides the cost; the "cost to a named item" is stated in tickets and could be stated in R$ (see R3) | PASS |
| 9 | Child-safe design: no loss framing, no countdown, no streak, no fake urgency (our `player-motivation` rules and the ethics line of the card) | Points never expire; no countdown; no buy control on the meter; no shop link on the wheel result (WheelMenu.luau line 1249 already has "no spin-again and no shop link") | PASS* (copy not written; section 5) |
| 10 | No near-miss pressure at the end of the bar | Nothing in the spec stops the strip showing "79/80". A bar that is nearly full is the classic prompt to buy one more spin | OPEN: add a rule, section 6 change 3 |
| 11 | Season items and limited items not used as targets | `SeasonTargets = false` | PASS |
| 12 | No trading of outcomes | No trading in the game | PASS (any trading card re-checks `IsPaidItemTradingAllowed`) |
| 13 | Ages 5 to 15 and the Minimal or Mild label (S5) | The meter adds no violence or monetary element. A guarantee is, if anything, a safeguard against runaway spending | PASS |
| 14 | Wording: plain words a child can read | The card's Decision 11 (words "Earned today", "Your pick", "Half", "XP" instead of pool, wishlist, taper) is still open; the rule needs two sentences and the 8-word UI budget does not fit them | OPEN: Daniel decides the words; the rule sentence stays on the screen either way |
| 15 | Data handling | New saved field `wish = { target, points, playDay, playToday }`: an item id and numbers, no personal data, additive, `VERSION` unchanged | PASS |

**Result: PASS with conditions. No FAIL.** The conditions are R1 (keep the grant separate from the roll), R2 (no near-miss prompts), and the OPEN rows 10 and 14.

## 4. Open risks

| Id | Risk | Level | Why | Control | Residual |
|---|---|---|---|---|---|
| R1 | A reviewer calls the meter a "Probability Modifier" and asks for dynamic odds | Medium-low | Some summaries list pity under enhancement items (unconfirmed). Our meter changes nothing in the roll, but a fill is "an effect of spending tickets" | Separate grant; AC15 proves odds identical; the rule is shown before every spin; the odds list states "Wheel odds are the same whether or not your bar is full" | Roblox may still ask for more. Fallback: show a per-spin line for the target, "Chance this spin: X% (your bar fills toward a sure win)" |
| R2 | The bar becomes a spend prompt | Medium | A child who sees 79/80 may buy tickets to finish it, which would be dark-pattern spend pressure on a young audience | No shop control on the meter or result; no "almost there" copy; no push or toast about the bar (section 6 change 3) | The next-spin result screen shows the bar; acceptable only because it never links to the shop |
| R3 | Players mis-read the guarantee as a cheap price for items | Low | 4,000 tickets of spins for a Legendary sounds like a price. It is 0.5 R$ x 4,000 = 2,000 R$ if bought, against 15,625 R$ at published odds (31,250 tickets) | The rule states the cost in spins, not Robux. Do not quote R$ anywhere near the meter (the shop is a different screen) | Parents see a big number either way; honest |
| R4 | Public perception that "play fills the bar" is a hidden cost | Low | 1 play point a day is small | Say so on the screen, once, in the rule | None |
| R5 | A rule change at Roblox (the odds rules were clarified in May 2026 per S2) | Medium | The pages are summaries here | Re-read before signing and again before publish; kill switch below | Unknown |
| R6 | Economy side effect: the meter lowers the need to buy tickets | n/a (not policy) | 80 points = 4,000 tickets for a named Legendary versus about 31,250 expected | Daniel's economy decision, recorded in the card (Decision 6) | Note only: the guarantee is far cheaper than the odds, so revenue from Legendary chasing falls |
| R7 | Collusion or farming of the play point | Low | 1 a day, counted finishes only | Server-side, counted finish rule | None |

## 5. What the player sees (copy to approve)

Placeholders for approval; the words follow Decision 11 once Daniel chooses. All text static, the same on every wheel.

| Where | Proposed text | Note |
|---|---|---|
| Wheel screen strip, before every spin, beside "Prizes & odds" | `Your pick: [item]. Fill the bar to get it for sure. Each spin and your first game of the day fill it.` | two sentences, the rule itself (AC16); fits only if the strip may hold two lines at 16 px |
| Strip, no target | `Pick one prize and fill the bar to win it for sure.` | no timer, no arrow to the shop |
| Prizes & odds screen, one line | `The chance of each prize is the same whether or not your bar is full.` | supports R1; true by AC15 |
| Meter full, result | `Your pick is yours!` | one celebration, no upsell |
| Meter details, on tap | `Spins fill the bar: Basic wheel 1, Epic 2, Super Epic 5. Your bar: Common 10, Rare 20, Epic 40, Legendary 80. Your points never run out.` | numbers from `Config.Wishlist` (one source of numbers) |
| **Never** | "only N more", "so close", a countdown, "buy" or the Robux symbol on the bar or on the result screen | R2 |

## 6. Exact changes needed

**Before P5 starts (docs):**
1. Paste the row below into `docs/review-policy-odds.md` (AC17; `wishlist.spec` scans for it) once this file is signed:

   > | Wishlist meter (R-0048.3) | Spins fill 1 point per 50 tickets of wheel cost; the first counted game of the UTC day fills 1; a full bar (Common 10, Rare 20, Epic 40, Legendary 80) grants the chosen unowned ticket-pool item once. The grant is separate from the roll: wheel odds are identical with and without a meter (10,000-seed spec). The rule, target and fill are shown before every spin. Tickets bought with Robux fill like earned ones; no product sells points, fills or targets; flat 0.5 R$ a ticket. Restricted players earn the bar by playing and by spinning earned tickets. Signed: YYYY-MM-DD. | Done after P5 |

2. Re-read S1 to S3 on the live pages and record the date at the signature. If a page says pity or guarantee items require dynamic odds, change the design to the fallback in R1 before building.
3. Add three rules to the card's acceptance list as a doc change by the card owner (not done here): **AC21** no string near the meter contains "only", "more to go", "so close", a timer or a currency symbol (word scan like `auranames`); **AC22** the meter and the result never mount a shop or buy control (mount-list spec like PA-3.4); **AC23** a unit test proves the grant is not a roll and no roll function reads `wish`.
4. Decide Decision 11 (words). The rule sentence of section 5 must stay on the screen in either vocabulary.

**At build and switch-on (for the builder, from the card):** keep `Config.Wishlist.SeasonTargets = false`; `PlayPointsDaily = 1`; no `Config.Products` entry mentions points (AC19 source scan). The kill switch is `Config.Wishlist.Enabled = false` (add the flag, it is not in the card's Config draft): the strip and the fill disappear, saved points stay, no migration.

**Before publish:** the launch checklist gets one line: "Wishlist rule visible before every spin on all three wheels; odds list unchanged; no buy control on the bar; live pages re-read".

## 7. Signature

```
Wishlist meter and pity rule
Reviewed by: ______________________   Date: ____-__-__
Live Roblox pages re-read on: ____-__-__   (S1, S2, S3)
Decisions: words (Decision 11)  [ ] plain words   [ ] system words
           near-miss rule (change 3)  [ ] add AC21 to AC23   [ ] not needed
Signed (P5 may start):  [ ] yes   [ ] no
```

**DRAFT: unsigned. P5 stays blocked until this is signed and the odds-file row exists.**
