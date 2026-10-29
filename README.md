# Board Game Hangout

A social Roblox hangout: a big entertainment arcade with board games, arcade
cabinets, a snack bar, lounges, karaoke rooms and a jumping puzzle, plus prize
wheels that turn tickets into cosmetics. Built from
`Board Game Hangout — Game Design Document.docx`.

Games: Checkers, Mancala and Four in a Row (café); Snake, Bagel Tennis, Brick
Buddies and Snack Drop (arcade).

## Working on it

The code lives in `src/` and syncs into Studio with [Rojo](https://rojo.space).

```bash
rokit install
rojo serve
```

Then in Studio, open **Plugins → Rojo** and click **Connect**.

| Folder | Lands in Studio as | What's in it |
| --- | --- | --- |
| `src/shared` | `ReplicatedStorage.Shared` | `Config` (all tunable numbers), `Catalog` (wheel prizes), `Snacks` (snack bar menu), `Net` (remotes), `Rules/` (board game rules), `Sim/` (arcade game physics and rules shared by client and server) |
| `src/server` | `ServerScriptService.Server` | Data saving, tickets, seats and matches, the games, wheels, cosmetics, shop, snack bar, venue builder |
| `src/client` | `StarterPlayer.StarterPlayerScripts.Client` | HUD, game screens, wheel / Customize / Emotes / Shop / Snack Bar / How to Play menus, sprint, sound effects |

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

## Checks and tests

```bash
scripts/check.sh          # type check (luau-lsp), lint (selene), format check (StyLua), tests (Lune)
scripts/check.sh --fix    # formats the code first
lune run tests/run snake  # only specs whose name contains "snake"
```

The Lune tests in `tests/specs` run the real game modules from `src/`
outside Studio (rules, payouts, arcade physics, server score replays), in
about a second.

## Testing in Studio

Two-player games need two players: use **Test → Clients and Servers** with
2 players. During a playtest, shortcuts are available from the server
command bar:

```lua
local dev = game.ServerStorage.DevCommands
dev:Invoke("tickets", 500)          -- give yourself tickets
dev:Invoke("seat", "SnackDrop_1")   -- sit at a station
dev:Invoke("teleport", "SnackBar")  -- jump to a venue zone
dev:Invoke("state")                 -- tickets, game and seat status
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
- Snake and Snack Drop run on the player's own device for instant controls;
  the server replays each game from its seed to decide the payout.
- Snack Drop pays 1 ticket per 100 points, capped at 20 tickets a day.
- Snack bar items cost 5–12 tickets and are just for fun.

## Sound credits

Sound effects come from the Roblox Creator Store: the licensed **Pro Sound
Effects** library and the free, self-made **Daily Sounds** set. Asset IDs are
listed in `src/client/Sfx.luau`.
