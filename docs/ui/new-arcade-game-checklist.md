# New arcade game: checklist

Card arcade-kit (slice K1), requirement R-0029 ("every arcade game now, and every one made later, has appropriate UI elements"). A new arcade game starts from `src/client/Games/_Template.luau` and is not done until every row below is ticked. Rows marked **spec** are checked by `tests/specs/gamekit.spec.luau` (run `lune run tests/run gamekit`): a new game that misses one fails the build. The existing seven games (Snake, Snack Drop, Basket Toss, Run and Escape, Mountain Racers, Bagel Tennis, Brick Buddies) sat on a ratchet in that spec (`ALLOW`); it is EMPTY since card arcade-replay-3d (slice G5, decision D7): every game meets every item. A new game never gets a row. Since the art moved to the retro sheets, four items read the retro way too (see A7, A10, A11, A12).

The rows are also rubric line **R11 "Arcade kit"** of `.claude/agents/ui-reviewer.md`: the reviewer ticks this list on the contact sheet and marks the non-spec rows by hand.

Read with: `docs/ui/arcade-game-style.md` (the look), `docs/ui/games-ui-overhaul.md` (the layout), `hangout-ui-style` (tokens), `docs/testing.md`.

## A. Registration (spec items; the id in code font is what the spec reports)

| # | Item | Where | Spec id |
| --- | --- | --- | --- |
| A1 | Server module file exists. The spec checks only that the file exists; the shape (`new(ctx)`, `start`, `input`, `leave`, `destroy`, and `arcadeInput` for live games) is checked by hand in the code review | `src/server/Games/<GameType>.luau` | `server-module` |
| A2 | Client screen file exists. The spec checks only that the file exists; `mount(shell, ctx)` returning `onState` and `destroy` is checked by hand in the code review | `src/client/Games/<GameType>.luau` (copy `_Template.luau`) | `client-module` |
| A3 | Registered with the stations | `StationService.GameModules` | `station-table` |
| A4 | Registered with the screens | `GameUIs` in `src/client/Main.client.luau` | `screen-table` |
| A5 | Config rows: name, seats, payout | `Config.GameNames`, `Config.SeatsRequired`, `Config.Payouts` | `config-rows` |
| A6 | How-to-play guide (goal, steps, win, controls, tickets) | `src/client/HowToPlay.luau` | `how-to-play` |
| A7 | Copy entry with the intro card's words (an `intro` line, or the captions `GameCopy.pictos` gives the retro intro card) and at least one flash word (budgets in `gamecopy.spec`) | `GameCopy.<gameType>` (first letter lower case) | `game-copy` |
| A8 | Identity colour, a token of the palette; it is also the cabinet marquee | `VenuePalette.GameColors[<GameType>]` (`UI.GameColors` reads it) | `identity-colour` |
| A9 | Layout family (not `board`) and the play minimum on short, narrow and wide | `GameLayout` (`GAMES` row and `MinPlay`) | `layout-row` |
| A10 | The game's own asset sheet: its retro sheet (`rsnake`, `rsnacks`, `rtoss`, `rrunner`, `rracers`, `rbricks`, `rbagel`, at least 8 sprites; the table `RETRO_SHEETS` in the spec), or a sheet named like the game with a lower-case first letter holding the rects `hero`, `target`, `hazard` and `effect` | `art/games/manifest.json`, drawn by `scripts/art`, ids in `GameAssetData` | `asset-sheet` |
| A11 | Every sprite the file names exists, and the file draws from its own sheet. The sheet may be a string literal or a `local SHEET = "<sheet>"` constant (the spec resolves it); any other form is a miss | `GameArt.sprite`, `GameHud.sprite`, `GameHud.setSprite` or `GameAssets.*(..., "<sheet>", "<rect>")` | `sprites-exist` |
| A12 | Sounds: at least three different sounds: `Sfx.play("<Name>")` and `GameFx.sound("<Name>")` events in the file (every name one that `Sfx.luau` has or `Config.ArcadeHud.NewSounds` stands in for), plus the sound the shell plays for each of `shell:score`, `shell:nearMiss` and `shell:streak` the file calls | `src/client/Sfx.luau` (new sounds: Pro Sound Effects or Daily Sounds only) | `sfx-names` |

**Game registry (AR1).** `src/shared/GameRegistry.luau` has one row for each game (its kind and how it pays). `tests/specs/gameregistry.spec.luau` fails when a game has no row or when the row disagrees with Config.

A new solo cabinet needs three files. The first is a server module that extends `src/server/SoloReplay.luau`. The base gives `finish`, `leave` and `destroy`. You write `plan`, `accept` and `result`. The other two files are a client screen and a Sim module. It also needs a registry row with payout `pooled` and an entry in `src/server/GamePayouts.luau`. `StationService` needs no new payout branch.

A game file in `src/client/Games` or `src/server/Games` whose name is not in `Config.GameNames` also fails the spec.

## B. Source rules (spec items, read from the client file; comments are ignored)

| # | Rule | Spec id |
| --- | --- | --- |
| B1 | No `UI.button`: use `UI.chunkyButton` (labelled, with an icon and a word) | `no-ui-button` |
| B2 | No raw colours (`Color3.fromRGB`, `Color3.new`, `Color3.fromHSV`) outside one `local COLORS = { ... }` table of object colours; stage, text and bezel use `UI.Colors` tokens | `no-raw-colours` |
| B3 | No `TweenService`: motion goes through `GameFx.tween` (it jumps to the end under reduced motion) | `no-tweenservice` |
| B4 | No emoji or text glyphs: ASCII, the middle dot and the ellipsis only; icons are `DrawnIcons` or sprites | `no-emoji` |
| B5 | No text under `Config.UIKit.MinText` (16 px): every literal `MinTextSize` and `TextSize` | `text-size` |
| B6 | No blink above `Config.GameShell.MaxFlashHz` (3 Hz): every literal rate given to `GameFx.blink` | `blink-rate` |

## C. Looks and feel (reviewed by hand: `ui-reviewer` R11 and the style score)

- [ ] **Stage:** a far and a near layer, one idle motion that never flashes (`arcade-game-style.md` P3, D6: no sky gradient required).
- [ ] **Hero art:** the thing the player controls and the main target are composed sprites, not one rectangle (P4, P1 outline, P2 depth).
- [ ] **Every scoring event** answers with a burst (`GameArt.burst`), a score pop (`GameArt.scorePop`), a named `Sfx` and, where it suits the game, a combo. A streak display and a near-miss word only where they suit the game (Daniel, 2026-11-04).
- [ ] **HUD:** score and time through `shell:addPill` or `shell:setStat` into the strips of the retro frame (add the game's row to `ArcadeLayout.Games`: frame, stat slots, pads), never over the field; the station frame, strips, Leave and pad keycaps come from `ArcadeShell` and are not redrawn; one text size (`GameHud.text`, digit strip for numbers), no round shape, no `UICorner` or `UIStroke`.
- [ ] **Retro rubric (R-0033):** the 15 lines A1 to A15 of `docs/product/arcade-retro-rubric.md` are 8 or more on the game (a judge scores the built screen; `ui-reviewer` R12). `lune run tests/run arcadelayout` and `arcadescreens` pass.
- [ ] **Objective in five seconds:** the intro card shows the goal; the contact sheet of all arcade screens side by side is read by someone who has not seen the game (lesson row 58).
- [ ] **Reduced motion:** nothing needed beyond `GameFx`; check with the setting on.
- [ ] **Messages:** `ctx.send` for events, `ctx.sendArcade` for live input at no more than 30 per second; the client never sends a score the server cannot recompute.
- [ ] **Client-run games** (the server replays the game from a seed): the Sim module is shared, a replay-contract entry is added to `tests/specs/replaycontract.spec.luau`, and the change is reviewed at Risk high.

## D. Venue and docs (by hand, not in the spec)

- [ ] Cabinet in the venue: sign, marquee glow (A8), `FurniturePlan.CabinetGames`, an attract scene in `AttractPlan`, `Venue.ensure()` adds it to an existing place.
- [ ] A tutorial line and a Guide entry (A6); the quest board and best-score lists if the game earns tickets (`Config.BestScores`, quest pools).
- [ ] The game-designer card spec lists these rows, and the card pack's test plan names `gamekit` and the device matrix.

## E. Review gates, in this order

1. `scripts/check.sh` (runs `gamekit` and the other specs).
2. The device matrix: 750x381, 401x778 and 1375x1032 with `scripts/studio/measure-ui.luau` and `scripts/studio/overlap-audit.luau` on every state.
3. The style score on `docs/ui/arcade-game-style.md` section 8: at least 12 of 16 and no zero line.
4. The five-second test on the contact sheet of all arcade screens side by side.
5. `ui-reviewer` (rubric R1 to R11), then `code-reviewer` (Opus, and `roblox-dev:roblox-reviewer`, when the game is client-run), `economy-analyst` for its payout, and a playtest.

## F. Deleting a row from the ratchet

When a slice brings a game up to the kit, delete that game's `ALLOW` row in `tests/specs/gamekit.spec.luau` in the same commit. The spec fails when a listed item now passes, so the list shrinks; when a game misses an item that is not listed, so it cannot regress; and when a row holds an item that the frozen `BASELINE` table (the rows of 2026-11-04) does not, so the list cannot grow. Never edit `BASELINE` to make a spec pass.
