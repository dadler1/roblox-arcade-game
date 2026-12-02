# Audit 2026-12-02: features, depth and retention (aud-feat)

Scope: what a player does in minute 5, session 1, day 2 and week 1. Read-only. No code, Config, venue or Trello changed. No Studio run. All claims come from code and docs. Items marked "verify" need a Studio or playtest check.

Lenses used: `opengame-depth` (translated to Roblox), `player-motivation`, `docs/design.md`, `docs/trends.md` (retention rows), `docs/product/preferences/game-design.md`.

Already planned (not re-proposed): R-0046 battle moves, R-0043 aura clash, R-0025 aura screen clarity, R-0027 more arcade games, R-0048 progression without a wall (ticketed), R-0053 flashy gift roll. Aura battles are off at launch (`Config.AuraBattles.Live = false`, R-0066), so findings below assume no battle loop.

Rules in use: no real brands, original games, no pay-to-win, kids audience, server authority. Every proposal keeps them.

## Findings (ranked by impact over effort)

### 1. After the first match, nothing points the new player to the claw
- **Player feels now:** The first hint sends a new player to a cabinet. After the first match the stage becomes "arena". With battles off, `FirstHint.luau:71` returns nil. So the guide ends right after match 1. The player holds tickets and does not know the claw is the goal. The prize claw is the core reward (`Config.Wheels` cost 50).
- **Rule:** `opengame-depth` "The first goal is reachable at spawn" (state the goal, from one table, in the player's reach). `player-motivation` step 3 (early win).
- **Proposed change:** Add a new stage "claw" in `FirstSteps.stage`. It points at the nearest prize claw and says the ticket price and the player's count ("Basic Claw: 50 tickets, you have 31"). It stays until the first claw play or one session ends. Reuse the existing beam and arrow in `FirstHint`.
- **Impact:** H. **Effort:** S. **Risk:** none for DataService, ShopService or payouts (client hint and a pure rule in `FirstSteps`, plus a spec).

### 2. The first claw play arrives at about 14 minutes, later than the median session
- **Player feels now:** `StartingTickets = 20` (`Config.luau:762`), the Basic claw costs 50. `docs/design.md` says the first spin comes at about 14 minutes (6 minutes on the solo cabinet path). `docs/trends.md` lists the median session at 9.8 minutes and D1 at 10.3 percent. Many players leave before their first reward.
- **Rule:** `opengame-depth` "Tune the economy through prices: the first purchase fits the first purse". `player-motivation` "endowed progress" and "early win".
- **Proposed change:** Do not raise payouts. Add a one-time free first claw try for a new profile (a starter claw token, once per account, Common and Rare pool only, odds shown). Or show the 20-ticket start as "20 / 50" on the ticket readout so the goal gradient is visible from second one. Ask the economy-analyst to run the first-session model first.
- **Impact:** H. **Effort:** M. **Risk:** yes, touches `WheelService` and `DataService` if a free try is built. The readout-only option has no risk.

### 3. No pity rule on the claws
- **Player feels now:** A search of `src/` finds no pity counter. The Basic claw has random odds with no ceiling on a dry streak. `player-motivation` step 4 asks for a pity guarantee. `docs/trends.md` guidance for the economy analyst says to model any pity rule as a published probability change. Tickets can be bought with Robux, so claws are paid random items.
- **Rule:** `opengame-depth` "Random rewards have tuned odds and a pity timer". `player-motivation` step 4.
- **Proposed change:** Add a published pity rule per claw (for example a Rare or better by the 10th play, shown in the "Prizes and odds" list). Run the 10,000-pull check in `tests/specs/economy.spec.luau`. Count the duplicate refund in the model.
- **Impact:** H (trust and fairness for kids). **Effort:** M. **Risk:** high, touches `WheelService`, `WheelRules` and policy review (`docs/review-policy-odds.md`). Use Opus for review.

### 4. Day-2 reasons to return are small and flat
- **Player feels now:** The return hooks are the daily gift (5 tickets a day, 45 a cycle, `Config.DailyGift`) and the quest board (10 a day, 30 a week, `Config.Quests`). Both are fair and pause, never reset. But there is no change from day to day: same goals pool, same claws, same pets. The Season is closed (`Config.Season.Open = false`). Roblox ranking counts play days over 28 days (`docs/trends.md` row on retention).
- **Rule:** `opengame-depth` "The whole archetype: a reason to come back tomorrow". `docs/trends.md`: "Play-day ladder, not minutes".
- **Proposed change:** Add a "Pet of the day" spotlight on the claw cabinet and the Pet Book. It shows one pet with a small extra weight in its own rarity pool, published in the odds list. No countdown, no "limited" word (banned in `Config.Perks.BannedWords` for perks, and the same rule applies). Rotate daily from the UTC date. Decide with the PO whether this fits the "no limited labels" rule in the game-design brief. The alternative is a "game of the day" quest slot with a cosmetic-only title.
- **Impact:** H. **Effort:** M. **Risk:** high if the pity or weights change in `WheelService`. Low if only a quest-pool slot and a title are used.

### 5. Four new games and Mole Mallet have no personal best or board
- **Player feels now:** `Config.BestScores.Games` lists Snake, SnackDrop, BasketToss, RunEscape, FizzFloat only. Mole Mallet, Bottle Splash, Snack Tray Tilt and Tower Stack have payouts with ceilings (`Config.Payouts`: MoleMallet max 50 boops, BottleSplash max 4 tickets, TowerStack max 6) but no board and no "new best" moment. After the cap, there is no reason to play again.
- **Rule:** `player-motivation` "Competence: a personal best, a visible improvement curve". `opengame-depth` "Mashing does not win" and the run that teaches ("retry with something learned").
- **Proposed change:** Add the four games to `BestScores` (a score per game, a pair score for the co-op ones). Show "New best" on the results card. Boards pay no tickets, so the economy is unchanged. Co-op boards use a pair id, never a public name search.
- **Impact:** M-H. **Effort:** S-M. **Risk:** low (`BoardService` writes a DataStore key, not tickets; keep the write gap). No payout change.

### 6. A solo player in a quiet server cannot play half of the new games
- **Player feels now:** Bottle Splash, Snack Tray Tilt and Tower Stack need 2 seats (`SeatsRequired`). `Config.CoopPractice` gives a bot partner after a 20-second wait (`WaitSeconds = 20`). Practice pays from a smaller share (`Share.CoopPractice = 10`). With `MaxPlayers = 12`, many servers will have 1 to 3 players for the first weeks. Verify: how a player feels the 20-second wait (the launch digest lists the two-player flows as not checked, card 453).
- **Rule:** `opengame-depth` "Rounds never stall". `opengame-multiplayer`: a low-pop server must still play well.
- **Proposed change:** Show the bot partner offer at once as a button ("Play with Buddy Bot") beside "Wait for a friend", so the choice is the player's (autonomy). Keep the wait as the default for human pairs. Keep the practice payout rule.
- **Impact:** M-H. **Effort:** S. **Risk:** low (client and `CoopPractice` rule, no payout change).

### 7. No invite or join-a-friend loop
- **Player feels now:** The only social hooks are the quest "Play 1 game together", `FriendPins` (a perk, `Config.Perks.FriendPins`) and seats. A search of `src/client` finds no `SocialService` invite prompt. Roblox ranks games on intentional co-play (joins, invites, private servers). The game design pillar is "Play together first".
- **Rule:** `opengame-multiplayer` and `player-motivation` "Relatedness: rematch buttons, co-op goals". `docs/trends.md`: co-play days.
- **Proposed change:** After a co-op or versus result, show an "Invite a friend" button that calls `SocialService:PromptGameInvite` (Roblox shows its own safe UI). Add a "Play again together" button on the same card (one tap, same seats). No chat needed. Check age rules in `docs/review-policy-*.md` first.
- **Impact:** H. **Effort:** M. **Risk:** low for economy. Policy check needed.

### 8. The mastery system has no visible goal on the HUD for a new player
- **Player feels now:** `Config.Mastery` has levels, badges (3, 10, 20, 35, 50), titles (Ace at 10, Master at 50) and trails (25, 60, 120). It is deep. But it lives in a window opened from the earned-today card (`src/client/Progress.luau`, "Nothing here sells, links to or mentions the shop"). Mastery tracks list 10 games. The new games (Mole Mallet, Bottle Splash, Snack Tray Tilt, Tower Stack, Fizz Float) are not in `Config.Mastery.Tracks`. So the new games grow no mastery. R-0048 is ticketed, so check with its pack before changing.
- **Rule:** `opengame-depth` "Systems are defined before code" (each system must change a decision). `player-motivation` "goal gradient".
- **Proposed change:** Add the five new games to `Mastery.Tracks`. Show one line on the results card: "Mole Mallet level 2: 40 XP to level 3". Keep the daily XP factor.
- **Impact:** M. **Effort:** S. **Risk:** low (`MasteryService` save keys; `MaxSavedTracks = 24` already allows more).

### 9. The Pet Book shows collection but no set goals
- **Player feels now:** The Pet Book is a pokedex with silhouettes and sources (`Config.PetBook`). With 100+ pets it is a long list. There is no "4 / 6" set, no milestone, no reward for 10, 25 or 50 pets. The aura set bonus (R-0043) rewards matching sets in a battle, and battles are off.
- **Rule:** `player-motivation` "Collections and completion" and "endowed progress" (the starter pet starts the book at 1). `opengame-depth` "A first goal at spawn".
- **Proposed change:** Add collection milestones (5, 15, 30, 60 pets) that give a cosmetic title or a Pet Book frame, never tickets or power. Show the next milestone on the book header ("12 / 15 pets"). Keep the book's no-"limited" rule.
- **Impact:** M-H. **Effort:** M. **Risk:** low if cosmetic only. A title uses `profile.titles` (touches `ProfileSchema`; keep it small).

### 10. The arcade pool caps a happy session at about 10 minutes of paid play
- **Player feels now:** The shared arcade pool is 90 tickets a day (`Config.Payouts`; full rate for 20 per game, then half). A player who loves one cabinet drops to half pay after about 20 tickets. The versus cap is 60. This protects the economy (good), but the "you are done for today" moment is only in the earned-today card. Verify: whether the half-rate drop is explained at the moment it happens.
- **Rule:** `player-motivation` step 5 ("give a clear done-for-today moment"). `opengame-depth` "Tune the economy through prices".
- **Proposed change:** When a game hits half rate, show one calm line on the results card ("Great run. Tickets come slower now. Try a new game for full pay."). It also pushes variety. No timer, no shop link.
- **Impact:** M. **Effort:** S. **Risk:** low (client copy). No payout change.

### 11. Co-op games have no skill ladder or difficulty choice
- **Player feels now:** Tower Stack pays 1 ticket per 10 floors up to 6. Bottle Splash pays per wave, max 4. Snack Tray Tilt pays per tray. The payout ceiling is low and fixed. Arcade games like Snake have `Stages` that raise difficulty; the new co-op games have fixed pacing in the card packs. A good pair hits the cap fast and has nothing to chase. Verify with the card 475 (co-op shared rules) and a bot run over several seeds.
- **Rule:** `opengame-depth` "Pace in the player's own unit" and "Prove a natural win exists": show that novice, average and good pairs each reach a band. `player-motivation` step 3 (flow, let the player pick difficulty).
- **Proposed change:** Add 3 pair difficulty tiers (Easy, Normal, Hard) chosen at the table with no change in tickets (the cap stays). Hard counts for the new board (finding 5) and a title. Run the seeded bot tiers before setting numbers.
- **Impact:** M. **Effort:** M-L. **Risk:** low for payouts if the cap stays. Needs the rig from `playtest-rig`.

### 12. A returning player gets no "welcome back" and no summary
- **Player feels now:** The profile has gifts, quests and a mastery window, but a search of `src/server` finds no return summary. A player back after 3 days sees the same lobby. The gift says "ready" (a badge), and a missed day only pauses, which is good. There is nothing that shows what changed (new pets, new game, quest ready).
- **Rule:** `opengame-front-end` "first run and return" (translate: a calm return screen). `docs/trends.md`: reasons to return on distinct days.
- **Proposed change:** On join, if the last visit was 2 days ago or more, show one toast: "Welcome back. Your gift is ready. 3 goals are waiting." with one button to the goals panel. No guilt wording, no loss framing.
- **Impact:** M. **Effort:** S. **Risk:** low (client toast from existing profile state; adds one `lastSeen` field in `ProfileSchema`, so a DataService review is needed for the field only).

## Top 5

1. **Claw hint after the first match** (finding 1): impact H, effort S.
2. **Solo bot partner offer at once for co-op games** (finding 6): impact M-H, effort S.
3. **Personal bests and boards for the new games** (finding 5): impact M-H, effort S-M.
4. **Invite a friend and Play again together** (finding 7): impact H, effort M.
5. **Pity rule on the claws** (finding 3): impact H, effort M, risk high (WheelService, policy, Opus review).

Close behind: first claw within 10 minutes (finding 2) and Pet Book milestones (finding 9).

## Not checked

- Studio and real play were not run. Feel claims need a playtest.
- Trello was out of scope. Card numbers come from the launch digest (card 453 for two-player flows, card 475 for co-op rules).
- `docs/design.md` was last updated 2026-11-01 and still lists wheels and the ball pit. The code and the launch digest were treated as the truth.
