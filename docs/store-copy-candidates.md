# Store page copy candidates (2026-11-15)

Candidates only: nothing is set in Creator Hub. Daniel picks, edits and pastes (Claude cannot change Creator Hub). Written with the `roblox-publishing-discovery` skill from `docs/cards/store-page.md` (decisions 1 to 3, policy checklist) and `art/store/README.md` (what the captured art actually shows). Every sentence was checked against `src/` on 2026-11-15; the checks are in the table at the end.

## Limits used

- **Name:** at most 50 characters. **Description:** at most 1,000 characters; keep **under 980**, because developers report the page cutting text near the limit.
- Both figures come from web-search summaries (a developer forum thread and third-party guides), not from a Roblox page I could read: the Creator Hub was unreachable from this session. Confirm in the Creator Hub counter, as the card says ("15/50"). Counts below were measured by script on the exact text.
- Rules from the card: no brand names, none of the banned words (hangout, vibe, chill, roleplay, social, lucky, jackpot, casino, bet, free Robux), no Robux prices, no unbuilt feature (Fizz Float, ball pit, bumper cars), under 1,000 characters, first sentence says what the game is.

## 1. Game name

**The Aura Arcade** (15 characters). Recommended and the working title everywhere in the repo. No decoration, no version text, no brand.

Not yet checked, and Daniel's to do before using it (card test plan): search "Aura Arcade" on Roblox, in the app stores and in a trademark search. The earlier worry about the word "mog" in ad moderation may apply to "aura" too.

Alternatives from the card, if the search finds a clash: `Aura Arcade: Games & Battles` (28), `Aura Arcade - Minigames & Prizes` (32; "Prizes" beside wheels can read as gambling, so the least preferred).

## 2. Description

### A. Use now (745 characters): matches the build as it stands

Battles in the build today are the rock-paper-scissors best-of-3 (`Config.AuraClash.Enabled = false`), so this copy says "best-of-3 aura battle" and does not describe a timing meter.

```
The Aura Arcade is a neon arcade packed with quick games you can play on your own or with friends. Try Snake, Snack Drop, Basket Toss, Run and Escape, Mountain Racers, Bagel Tennis and Brick Buddies, or sit down for Checkers, Mancala and Four in a Row.

Games earn tickets. Spend them on the prize wheels to collect pets, hats, back items, animations and emotes, then wear them around the arcade. Every wheel shows each prize and its odds before you spin. Everything can be earned by playing. Robux is an optional shortcut and never helps you win.

Ready to show off your style? Challenge a friend or an arcade regular to a quick best-of-3 aura battle, or watch a tournament in the arena.

New goals every day, plus a daily gift. No chat needed.
```

### B. Swap in the battle paragraph only after the Timing Clash is live in the published place

Replace the third paragraph of A with this (the whole description then measures 905 characters). Do not use it while `Config.AuraClash.Enabled` is false in the version players get.

```
Ready to show off your style? Challenge a friend or an arcade regular to a quick aura battle: stop the sweeping meter as close to the centre as you can, best of 3. Your hat, back item and pet take the stage, and a matching set adds a little battle aura. You can also watch a tournament in the arena.
```

It names the set bonus because that is a visible effect of worn cosmetics. It does **not** mention the perfect-window perk: that perk is still off and policy-gated (`docs/reviews/policy-gate-g-draft.md`), and nothing about it needs advertising.

### C. Short blurb (192 characters), for any short-description field or an ad slot

```
A neon arcade of quick games, prize wheels and aura battles. Play alone or with friends, earn tickets, collect pets, hats and emotes, and show off your style. Odds are shown before every spin.
```

## 3. Three alternative taglines

Short, no brand, no promise beyond the build. For a thumbnail overlay, a trailer card or a social post. Pick one; do not stack them.

| # | Tagline | Characters | Why it is safe |
|---|---|---|---|
| 1 | Play, earn tickets, show off your style. | 40 | The loop in order; "earn", not "win", so it does not lean on gambling words |
| 2 | Neon arcade games, prize wheels and aura battles. | 49 | Plain search words for what is there; "prize wheels" matches the in-game name |
| 3 | Quick games. Big style. Spin, collect, battle. | 46 | Fits a kid's voice; "spin" is the wheels, which show their odds |

## 4. Claim check: every claim against the build

| Claim in the copy | Where it is true in `src/` | Status |
|---|---|---|
| Snake, Snack Drop, Basket Toss, Run and Escape, Mountain Racers, Bagel Tennis, Brick Buddies, Checkers, Mancala, Four in a Row | `src/server/Games/` (Bagel Tennis is `SpellVolley` internally) | true |
| Play on your own or with friends | solo cabinets and two-player stations | true |
| Games earn tickets | `TicketService`, `Config.Payouts` | true |
| Prize wheels give pets, hats, back items, animations, emotes | `Config.Wheels`, `Catalog` kinds | true; check that no placeholder test prize is still in the pool when you publish (the shop stays closed while any is, `ShopService.luau:31-41`) |
| Every wheel shows each prize and its odds before you spin | "Prizes & odds" list per wheel, `docs/review-policy-odds.md` | true |
| Everything can be earned by playing | tickets come from play, quests and the gift; Robux only buys tickets | true **while nothing is Robux-only**; delete the sentence if that changes |
| Robux is an optional shortcut and never helps you win | `Config.Products` sells tickets only; perks are off in games and battles; aura is never sold | true; re-check if the perk goes live (it is outcome-neutral by design) or if any product is added |
| Best-of-3 aura battle with a friend or a regular | `Config.Mog.ReadsToWin = 2`, friends-only casual battles, NPC regulars | true for A |
| Watch a tournament in the arena | `TournamentService`, spectators allowed | true |
| New goals every day, plus a daily gift | `QuestService`, `GiftService` | true |
| No chat needed | no feature requires chat | true |
| Sweeping meter, set bonus (B only) | `ClashRules`, `Config.AuraClash.SetBonus` | **only after** `Enabled = true` ships |

Banned-word and length scan (script): none of the banned words appears in A, B, C or the taglines; no Robux price; no Fizz Float, ball pit or bumper cars; A 745, B 905, C 192 characters.

## 5. Points for Daniel

- **Art matches the copy only partly.** From `art/store/README.md`: the icon ring and the T4 second avatar are staged by the capture script (the game has no floor ring and cannot seat two real players in one Studio window); T4 shows no board, so it does not show Four in a Row; T3 shows silhouettes and NPC names, not two coloured avatars; T1 reads dim and sparse, so "packed with quick games" is a stretch for that frame. Pick the thumbnails that match the sentences, or soften "packed" to "full of" if T1 stays the lead.
- **Sizes:** the captures are 1339x753 and 753x753 crops, below 1920x1080 and above 512x512; the upscaled copies are soft. Recapture on a larger viewport before upload (README "Sizes").
- **Genre:** unchanged from the card (Simulation until 2026-12-03, then Party & Casual). The copy avoids every banned genre word.
- **Name search** (section 1) is still open.
- **Policy:** the live Roblox pages were not readable here; re-read the content-maturity and paid-random-items pages before publish and keep the odds sentence true.
- **Do not add** perk or "lucky" wording, a Robux price, "free Robux", a limited-time claim, or a feature the build lacks.
