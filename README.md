# Board Game Hangout

A social Roblox hangout: a café lounge with board games, an arcade wing with
cabinet games, and prize wheels that turn tickets into cosmetics. Built from
`Board Game Hangout — Game Design Document.docx`.

## Working on it

The code lives in `src/` and syncs into Studio with [Rojo](https://rojo.space).

```bash
rokit install
rojo serve
```

Then in Studio, open **Plugins → Rojo** and click **Connect**.

| Folder | Lands in Studio as | What's in it |
| --- | --- | --- |
| `src/shared` | `ReplicatedStorage.Shared` | `Config` (all tunable numbers), `Catalog` (wheel prizes), `Net` (remotes), `Rules/` (board game rules) |
| `src/server` | `ServerScriptService.Server` | Data saving, tickets, seats and matches, the six games, wheels, cosmetics, shop, venue builder |
| `src/client` | `StarterPlayer.StarterPlayerScripts.Client` | HUD, game screens, wheel / Customize / Emotes / Shop menus |

The venue (`Workspace.Venue`) is built by `src/server/Venue.luau`. Rojo doesn't
sync Workspace, so the venue is saved in the place file. If `Workspace.Venue`
is missing when the server starts, it is rebuilt from code, so you can edit
the venue freely in Studio. Delete it to get a fresh copy.

## Before launch

- **Robux products:** create the five developer products on the Creator
  Dashboard and paste their IDs into `Config.Products`. Until then their shop
  buttons show "Coming soon".
- **Cosmetics:** the catalog only has placeholder test items. Add real items to
  `src/shared/Catalog.luau` and delete the `TEST ITEMS` block.
- **Final name** for Brick Buddies: change `Config.GameNames`. (Bagel Tennis
  is still `SpellVolley` in code, so saved data and station names don't change.)
- **Studio API access** must be on (Game Settings → Security) for saving to
  work in Studio playtests. Playtests write to the real data store.

## Testing in Studio

Two-player games need two players: use **Test → Clients and Servers** with
2 players. To give yourself tickets in a Studio playtest, run this in the
server command bar:

```lua
game.ServerStorage.DevCommands:Invoke("tickets", game.Players:GetPlayers()[1], 500)
```

Automated tests for the payout rules live in `src/server/Tests`. Run them
from the command bar in edit mode:

```lua
print(require(game.ServerScriptService.Server.Tests["PayoutRules.spec"])())
```

## Decisions not in the design doc

- A board game player's **first** turn timeout plays a random legal move for
  them; the **second** forfeits.
- Brick Buddies pays 2 tickets per level **cleared**, so losing on level 1
  pays nothing.
- Snake is capped at 20 tickets per player per 24 hours. Leaving a Snake game
  early still pays for fruit eaten.
- Where PolicyService restricts paid random items, every Robux product is
  hidden, so the ticket wheels there only use earned tickets.
- Epic and Legendary wheel wins are announced in chat.
