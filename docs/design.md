# Board Game Hangout: game design

Living design doc. Last updated 2026-10-30. It started as a copy of the 2026-10-28 doc (`OneDrive\Desktop\Board Game Hangout — Game Design Document.docx`) and was updated to match the game as built.

**This file is the source of truth.** Agents read it before designing and update it when a decision changes. The `.docx` is an export for collaborators. Every number lives in `src/shared/Config.luau`, so this doc describes intent and links to the Config key instead of copying values.

## Overview
Board Game Hangout is a social Roblox space. Players roam a big entertainment arcade and café, sit down at tables or machines to play quick games, and earn tickets to spend on cosmetic prize wheels.

### Pillars
1. **Hang out first.** The venue is a place to socialise. Games give people a reason to sit together and talk.
2. **Instantly familiar games.** Every game is a classic or a well-known genre, so nobody needs a long tutorial. The "How to Play" menu covers each game in a few lines.
3. **Cosmetics as the reward.** Tickets buy wheel spins for pets, wearables, animations and emotes that players show off in the hub.
4. **Fair to everyone** (added 2026-10-30). See "Economy rules" below.

**Audience:** everyone. A large share of Roblox players are under 13, so content, chat and monetization must suit young players as well as teens and adults.

## Core loop
Players play a game and earn tickets. They spend the tickets on a wheel spin, win a cosmetic, show it off, and head to the next table. Robux can buy ticket packs, a 2× ticket boost or seasonal spins, as an optional shortcut.

## Hub world
- **Server size:** `Config.MaxPlayers` = 24.
- **The building is the menu.** There are no menus for picking a game: players walk up to a station and press the sit prompt.
- **Venue:** 400 × 320 studs, built by `src/server/Venue.luau` and saved in the place file. The zones are spread out so proximity voice doesn't carry from one to the next.

| Zone | Contents |
|---|---|
| Lobby (spawn) | Spawn point, prize wheel, prize display walls, directory signs |
| Board game café (west) | 9 tables for Checkers, Mancala and Four in a Row |
| Karaoke rooms and lounge pit 1 (south-west) | Social seating |
| Snack bar (middle) | Counter stools. Snacks are bought with tickets (`Snacks.luau`) and are just for fun |
| Lounge pit 2 (middle) | Social seating |
| Sky Climb (south-middle) | Jumping puzzle up to the Sky Perch |
| Arcade floor (east) | Cabinets and machines: Snake, Brick Buddies, Snack Drop, Run and Escape, Basket Toss hoops, Mountain Racers rigs, 3 air hockey tables for Bagel Tennis |

**Seating and stations:**
- A player sits through a station's prompt.
- Two-player games start when the second seat fills.
- Mountain Racers starts after a join countdown (`Config.LobbySeconds`).
- Solo games start immediately.
- When a match ends, players see a results panel and stand up.
- Leaving the seat or the server counts as a forfeit.
- Players can hold Shift to sprint around the venue.

## Games (10)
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
| Mountain Racers | 1–4 | A downhill race where you only steer. Tickets by finishing place. A solo practice run pays a little, up to a daily cap. |

## Economy rules (decided 2026-10-30: fair-first)
The original doc made ticket earning slow on purpose, so that Robux packs and boosts would feel worthwhile. **That rule is replaced.**
- **A new player gets their first Basic Wheel spin in their first session.** The economy simulator (`tests/specs/economy.spec.luau`) asserts this.
- **Free play gives steady progress.** A casual player who plays a few games a day reaches a basic spin every day or two. Big wheels are longer-term goals.
- **Robux is a convenience, never a requirement.** It speeds up cosmetics only and never affects match outcomes. No pay-to-win.
- **Anti-farming:**
  - daily caps on solo games
  - diminishing returns against the same opponent within 24 hours (`Config.DiminishingReturns`), counted per game
  - the 2× boost applies after diminishing returns, so it never revives a 0 payout
- **Ethics:** every reward change passes the `player-motivation` skill's checklist. No loss-framed pressure, no purchase prompts mid-match or after a loss, no near-miss wheel animations, and the odds are always shown.

## Prize wheels
- **Ticket wheels** (`Config.Wheels`): Basic, Epic and Super Epic. Pricier wheels weight rarer tiers more heavily.
- **Seasonal wheel** (`Config.Season`): Robux only, rotates about every 3 months, with exclusive items.
- **Rolls happen on the server.** The server rolls a rarity by the odds, then an item within that rarity. The client only animates to the result.
- **Duplicates** refund tickets by rarity (`Config.DuplicateRefunds`).
- **Big wins:** Epic and Legendary wins are announced to the server (`Config.AnnounceRarities`).
- **Paid random items:** tickets can be bought with Robux, so every wheel counts as a paid random item. The odds are shown before every spin, and `ShopService` hides all Robux products where `PolicyService` restricts paid random items.

## Cosmetics
- **Kinds** (`src/shared/Catalog.luau`):
  - pets that follow the player
  - hats and back items worn as accessories
  - animations that replace idle, walk or sit
  - emotes played from the Emotes menu (disabled while seated)
- **Equipping** is done in the Customize menu and persists between sessions.
- **Cosmetic only:** nothing gives an advantage in any game.
- **Status: the catalog is still placeholders.** Every item is `test = true`. Making a real launch set is the top priority (see `docs/review-2026-10-30.md`). The `cosmetic-catalog` skill describes how items are made and added.

## UI/UX
The style guide is the `hangout-ui-style` skill.

**HUD:** the ticket counter (which opens the shop), and a column of menu buttons at the bottom left: Spin!, Customize, Emotes and How to Play.

**Game screens:**
- **Board games:** turn display, timer, Forfeit.
- **Arcade games:** score and Forfeit.
- HUD buttons hide while a game is open.

**Results panel:** winner, tickets earned, and a note when diminishing returns reduced the payout.

## Monetization
These are developer products (`Config.Products`). **Prices and product IDs are not set yet.**

| Product | Effect |
|---|---|
| Ticket packs (small, medium, large) | Fixed tickets |
| 2× Tickets | 7 days, extends if bought again |
| Seasonal Wheel spin | One spin on the current seasonal wheel |

Products are granted only through `ProcessReceipt`, which removes duplicate receipts and saves before confirming.

## Tech and anti-exploit
- **The server decides everything that touches tickets.**
  - Clients send inputs only.
  - Arcade games predict on the client with the shared `Sim/` code.
  - Snake and Snack Drop are replayed on the server from a seed.
- **Save data** is in `DataService`: retries and autosave. **Known gap:** there's no session locking yet, which is a launch blocker.
- **Offline checks:** `scripts/check.sh` runs the type check, lint, formatting check and Lune tests.

## Legal and IP
Every game uses public-domain rules or generic mechanics with original names and art. Avoid "Connect Four", "Pong" and close variants, "Breakout", "Brick Breaker", "Block Blast" and "Fable". Check the final names on Roblox and the app stores before launch.

## Open questions
- [ ] Launch cosmetic catalog: how many items per kind and rarity, and the visual language for each rarity.
- [ ] Robux prices for the packs, boost and seasonal spins.
- [ ] Progression beyond cosmetics: collections, personal bests, daily goals, badges?
- [ ] Social features: rematch, spectating, shared goals?
- [ ] Copies per game for 24 players (`Config.CopiesPerGame` = 3).
- [ ] Final name for Brick Buddies.

**Decided:**
- Snake has a daily cap.
- Epic and Legendary wins are announced.
- Spell Volley is now Bagel Tennis.
- The economy is fair-first.
