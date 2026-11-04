# Card pack: Make every arcade game exciting, consistent and ready for the next one (arcade-games-refresh)
Slug: arcade-games-refresh · Trends brief: current (review by 2026-12-31) · Date: 2026-11-04
Lane: UI (with Design and Tech slices) · Risk: normal for the shared kit and the live arcade slice; **Risk high for the five client-replay games** (Snake, Snack Drop, Basket Toss, Run and Escape, Mountain Racers) and for any slice that changes a rule, score or payout

Why this card exists (Daniel, 2026-11-04, after playtesting): "the arcade games' UI, look and feel, and even the objectives of some games feel bland and not exciting, and because the art style is so inconsistent between games it looks unprofessional." He wants a plan that makes sure every arcade game now, and every one made later, has appropriate UI elements. **This card is a plan. Nothing in it is built until Daniel approves the decisions in section 5.** It replaces "carry on with GS4 and GS5" of `docs/cards/games-ui-overhaul.md`: that card's remaining slices are re-cut below so the juice, the art and the objectives are done once, together.

Out of scope: the aura battle screens. Daniel will take the aura battle UI (messy interface and buttons, confusing for children, lesson row 59 in `docs/quality-lessons.md`) as the **next card after the cabinets**; see section 6.

Quality lessons applied: row 58 (one art system for all arcade games, objectives clear in five seconds, a distinct hero visual; it already exists, added today by the session that took Daniel's note, so no duplicate row is added: this card's kit slice adds `gamekit.spec` to that row's Check column); the bar-of-top-Roblox-games row; the overlap, usability and icon rows; mobile landscape first (750x381); ask-for-approvals-in-chat; generated-assets owner risk (memory). The `game-feel` and `player-motivation` skills drive section 2; `frontend-design` and `hangout-ui-style` drive section 3.

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] 2026-11-04 (written by `games-ui-assets` from the code, the games' own `HowToPlay` copy and the Studio checks of GS2 and GS3; the card-pipeline agents were not run, see Verdict) |
| Approved by Daniel | [x] 2026-11-04: D1 to D10 as recommended; build held until Daniel says go |
| Built | [ ] |
| Code review | [ ] Risk high slices on Opus plus `roblox-dev:roblox-reviewer` |
| UI checked | [ ] `ui-reviewer` per slice, contact sheet of all games side by side |
| Economy checked | [ ] `economy-analyst` before any slice marked **E** |
| Playtested | [ ] |

### Next steps for a fresh session (build is HELD until Daniel says "go")
Approved as recommended, 2026-11-04 (chat): D1 presentation first (objective and score changes only as separate E cards), D2 Snake golden fruit and Run and Escape perfect run proposed first as E cards, D3 one bulk import of the images to the group after the last sheet is drawn, D4 keep the sticker style, D5 billboard sprites for Snack Drop and Mountain Racers, D6 keep P3 reduced (far and near layer, no sky gradient required), D7 `gamekit.spec` hard-fails new games with a shrinking allow-list for the existing seven, D8 Risk-high review for the five client-replay games, D9 a small set (about 6) of new sounds listed for Daniel to approve, D10 cabinets first and then the aura battle UI.

| Order | Slice | State | Needs Daniel | First action for the session that starts it |
|---|---|---|---|---|
| 1 (the "A1" start) | **K1 Kit** | not started | no | `git ls-files` for `_Template` and `gamekit` names, claim the files, write `src/client/Games/_Template.luau`, `docs/ui/new-arcade-game-checklist.md`, `tests/specs/gamekit.spec.luau` with the allow-list, and `tests/specs/replaycontract.spec.luau` (markers and checksums only); wire the R11 line into `.claude/agents/ui-reviewer.md` and `docs/workflow.md` once those files are free (another session had them modified on 2026-11-04) |
| 1 (parallel) | **ART2 New sprites** | not started | **yes: show Daniel each new contact sheet before use; then the one bulk import (D3), steps in `docs/ui/games-asset-list.md`** | add the ~40 sprites listed in section 3 to `scripts/art/arcade_sprites.py`, run `make_sheets.py` (Pillow venv, see `docs/ui/games-asset-list.md`), upload with `upload_image` under the Studio lock, update `art/games/ids.json`, run `gen_gameassets.py` |
| 2 | **K2 Shared HUD and juice** | not started | no | `GameHud` from the `plate` image, `GameFx` additions, intro pictograms and turn-ring bulbs as sprites, `Config` streak thresholds; needs Studio |
| 3 | **G3 finish** | Bagel Tennis and Brick Buddies on sprites (`7f63839`); rail drag zones, pips, level pill, juice not done | no | after K2 |
| 4 | **G4** Snake, Basket Toss, Run and Escape | not started | no | after K2 and the replay-contract spec; Risk high |
| 4 | **G5** Mountain Racers, Snack Drop | not started | no | same; Risk high |
| later | **E-cards** (D2) | not started | yes, one approval each | `economy-analyst` first |
| next card | **Aura battle UI** | not started | no | after G3 to G5; lesson row 59 |

Also open, not built: the group import of the 15 existing uploads (AR-h), a live two-account check of the board and duel screens, and the portrait and tablet Studio measurements of the five screens already on sprites (GS2, GS3).

What exists already (so the plan builds on it): the shell with cards, turn ring, two-tap Leave, rails and Results (GS0 and GS1, `d9103bb` `981ac0e` `941fc95`); **image art**: seven sprite sheets and eight frames drawn in one sticker style and uploaded (`5e4a088`, `docs/ui/games-asset-list.md`), read only through `GameAssets` and `GameArt`; the cabinet frame (plastic bezel with a neon line, or the wood band) and rail skins drawn by the shell; Checkers, Four in a Row, Mancala, Bagel Tennis and Brick Buddies already on the sprites (`5e4a088`, `7f63839`). Snake, Snack Drop, Basket Toss, Run and Escape and Mountain Racers still carry their old look; that is why they feel like other games.

## 1. Audit of every arcade game today
Arcade games are the seven that run on a cabinet and are not turn-based board games: the table lists all of them. `src/client/Games/Arcade.luau` is an input helper, not a game. Sky Climb is a world obby, not a game screen, and is out of scope. "Clear in 5 s" = a child who has never played reads the intro card (no sentences) and knows what to do. Scores below are my judgement from the code, the `HowToPlay` text and the Studio checks; Daniel's own playtest overrides them. **E** marks a fix that changes a score or a payout and must go through the economy-analyst and Daniel.

| Game (internal name) | Objective, one sentence | Clear in 5 s? | Moment-to-moment loop and the wow beats today | Art today | What is bland | Concrete fix |
|---|---|---|---|---|---|---|
| **Snake** | Eat fruit, don't hit a wall or your tail; it speeds up every few fruit. | Yes (a snake and a fruit are universal) | Steer, eat, grow, faster. Wow beats: none beyond "faster"; sparks on eating | Flat green squares on a checker grid, one background layer, raw green frame | Nothing happens between fruit; no reason to take a risk; the death is silent | **Art:** sprite snake (head with eyes and tongue, two body tones, tail) and six fruits, night stage. **Juice:** head bob and a squash on each bite, a combo ring when fruit is eaten in quick succession, a speed-up flash on the stage edge (steady, not a blink), a near-miss "Close!" whisker flash when the head passes one cell from a wall or the tail (client-only, read from the same state), "New best!" star burst. **Risk and reward (E, optional):** a golden fruit that lasts 4 s and is worth 3, so a risky detour pays. |
| **Snack Drop** | Catch falling snacks in your basket for 55 s; bowling balls and mowers stun you. | Mostly (shadows show where snacks land); the three kinds of danger need pictograms | Run under shadows, catch, dodge rings. Wow beats: the golden snack, "5 in a row!" | Cylinders and balls built from Parts, a gold hard-coded intro card, emoji "Stunned!", a daylight floor: **looks like another game** | Catching is the same every time; stuns are only a penalty; no streak payoff | **Art:** snack sprites as billboards on the existing parts (donut, cookie, cupcake, pizza, ice cream, golden donut), bowling ball and mower sprites, a night stage like the other cabinets, HUD from `GameLayout` (family world) in the shared plates. **Juice:** a catch streak meter that grows the basket's glow and plays rising pitches, a "Whoosh!" near-miss when a bowling ball lands within one stud (client-only), a "Frenzy" 3 s moment on the golden snack (snacks fall faster for 3 s, each worth 15: **E**), stun shown by a drawn star ring and a wobble, not an emoji. |
| **Basket Toss** | Sink as many baskets as you can in the time; far spots count 3, three in a row catches fire. | Yes once the arrow and the meter are shown as pictograms (Aim, Hold, Shoot) | Aim, hold, release at the right moment, watch the arc. Wow beats: swish, on fire, moving hoop, wind | Layered court (good), 28 raw colours, thin strokes, a pale backboard | The shot itself has no payoff; "on fire" is a text banner; the crowd is absent | **Art:** sprite ball, hoop with net and backboard (sheet `balls`), a night court, a crowd silhouette strip. **Juice:** the net swish animation, a flame trail on the ball while on fire, a camera-nudge on the field frame on a swish (not on the sim), the score pop escalating in size and colour with the streak, a rim-out "So close!" shake when the ball touches the rim and misses (client-only). |
| **Run and Escape** | It's closing time: run to the exit doors before they lock, grab tokens on the way. | Yes (run, door, clock) | Auto-run, jump gaps, blast bots, dodge crushers, tokens on risky routes. Wow beats: the crusher dash, risky gold tokens. The best premise of the seven | Layered scenery (good), boxy runner, raw colours, a 6 Hz safe-time blink (over the 3 Hz limit) | The doors closing is only a number; no feeling of being chased; tokens are a pickup, not a chain | **Art:** sprite runner (stand, run, jump, bonk poses), tokens, crusher, drones, door and checkpoint (sheet `runner`). **Juice:** a closing-doors visual that narrows with the clock and turns the stage edge red in the last 10 s (steady glow, no blink), a token chain counter and rising chime, a "Phew!" near-miss when you pass a crusher with under 0.2 s to spare (client-only), a dust puff on landing. **Objective (E, optional):** a "perfect run" bonus for reaching the doors without a stun. |
| **Mountain Racers** | Race your car down the mountain and cross the finish line first (1 to 4 players, or practice). | Yes for the race, but "your car drives itself, you only steer" needs one pictogram (Steer) | Steer left and right around rocks and logs, grab boost strips. Wow beats: boost, the ramp, the finish | 3D Part primitives (wedges, cylinders for trees), a daylight sky, no outlines, thin HUD | Only two buttons; no sense of speed; the other racers are see-through ghosts; the race is flat | **Art:** sprite cars (four colours, outlined), pine and rock sprites as billboards, kerb lights, a dusk stage (dark road, Cyan thin line only, per the palette). **Juice:** speed lines and a FOV push on boost (visual only), drift sparks at the wheels in tight steering, a place banner with "Overtake!" when your place improves, a finish confetti burst for everyone, a rubber-band "Almost!" ghost halo when a rival is within 5 studs. |
| **Brick Buddies** | Two players share one ball and one life and break every brick, level after level. | Yes (it is a known idea with a twist: shared life) | Rally, break, special bricks (multi-ball, wide paddle, boom). Wow beats: boom, multi-ball, level clear | Rainbow bricks, a raw orange frame, emoji and glyph power-up icons (fixed in `7f63839`: the bricks are pictured) | The partners never interact; the ball is a white dot; no combo | **Art:** done in `7f63839`. **Juice:** a shared combo counter that grows with consecutive bricks without a paddle miss, a "High five!" flash when both paddles hit the ball in a row (the co-op beat), the ball trail colour by combo, the level intro card ("Level 3: new pattern"), a heartbeat glow when the last ball is low. |
| **Bagel Tennis** (`SpellVolley`) | Get the bagel past your opponent's paddle; first to 3 wins. | Yes (air hockey) | Rally that speeds up; angle from the hit position. Wow beats: the speed-up, a point | A pale blue-white court on a dark venue (fixed in `7f63839`: night court, sprite bagel and paddles) | Points feel the same; no rally story; the serve is silent | **Art:** done in `7f63839`. **Juice:** a rally counter that escalates ("5! 10! 15!") with a brighter bagel trail, a "Smash!" flash and a squash when the bagel leaves a paddle's edge at high speed, a serve countdown, the point burst, a match-point glow when someone has 2. |

**Common problems found in the audit:** (1) no shared HUD plate: every game draws its own score and time labels; (2) effects are written separately per game (burst, popup, trail) and half of them ignore reduced motion; (3) no consistent near-miss, combo or streak language, so the games do not teach the player what "good" looks like; (4) objectives are explained by a paragraph in the Guide, not by the intro card; (5) five games carry old raw colours and a frame of their own; (6) a new game would start from a blank file and look like those five.

**Economy rule for this card.** Everything marked **E** changes a score, so changes the points-per-ticket payout. No **E** item is built without `economy-analyst` (simulation of the new score distribution, daily cap and diminishing-returns check) and Daniel's approval; each is its own slice with Risk high, because the server replays these games from a seed and a client change that the replay does not know would zero the payout. Every other fix in the table is presentation only and reads the same state the game already has.

## 2. Game feel: the shared juice rules that every game uses
From the `game-feel` and `player-motivation` skills, kept to what is safe on a kid-focused arcade with 30 Hz client-replay games:
- **Every scoring or breaking event** gets a burst of 6 to 12 shards (`GameArt.burst`), a "+N" score pop (`GameArt.scorePop`), a named `Sfx` and a 0.08 s scale pop on the object. One helper each, so no game carries its own copy (done in `5e4a088`).
- **Streaks and combos** use one language: a meter or counter in the HUD (new `GameHud` plate), a rising pitch on each step, a colour step at 3, 6 and 10, and a clear drop when it ends. The streak thresholds live in `Config`, not inline.
- **Near-miss feedback** ("Close!", "Phew!", "So close!", "Whoosh!"): client-only, read from state the game already has, one short word in outlined type, a small `Sfx`. It makes a failure feel fair and keeps the player trying.
- **Screen shake and hit-stop:** a small nudge of the field frame (not the sim) on big events. **No hit-stop in any game that runs a sim or a replay** (it would desync the visual from the replay); the nudge is a 0.1 s offset of the frame.
- **Escalation:** the stage reacts as the round goes on (edge glow, bulb chase speed, music layer if audio allows), steady colours only.
- **Limits that stay:** nothing blinks faster than 3 Hz (`GameFx.blink`), reduced motion keeps the colour and sound change but skips the motion, at most 3 text sizes per surface, tap targets 44 px, no overlap, no loss-framed pressure and no pay-to-win. Rewards stay fair-first: no payout inflation (see the economy rule above).
- **Objectives in the intro card:** each game's intro shows its objective as up to 3 pictograms and no more than 8 words (`GameCopy`, shell `intro`); the Guide paragraph stays for details.

## 3. One shared art and UI system for all arcade games
The goal: put any two game screens side by side and they are visibly the same arcade. Real image assets carry the objects and the frame; code carries layout, text and motion. (Daniel decided on 2026-11-04 that real image assets are wanted, not only drawn shapes: D10 of the games card is reversed.)

| Part | Image asset (uploaded) or code | Today |
|---|---|---|
| Cabinet bezel: dark plastic surround with a lit seam and inner shadow | **Image** `bezelPlastic` (9-slice) | done, drawn by the shell |
| Neon line in the game's identity colour | **Image** `bezelNeon` (9-slice, tinted) | done |
| Cafe table wood band (board games) | **Image** `woodBand` | done |
| Side rails (phone landscape) | **Image** `railSkin` | done |
| HUD plates (SCORE, TIME, LEVEL as chunky coloured plates with an outline and a big outlined number) | **Image** `plate` (9-slice, tinted) for the plate; number is code (Fredoka, 3 px dark stroke) | image exists; a `GameHud` module that uses it is new (slice K2) |
| Buttons (Leave, Done, Again, Jump, Blast) | code (`UI.chunkyButton`) with a drawn glyph; the button face stays code so it can be restyled in one place | done |
| Icons and pictograms (star, timer, flame, bolt, swipe, crown, chevrons, flag, coin, heart, pips, wind arrow) | **Image** sheet `common` (plus `DrawnIcons` only for plain glyphs on buttons) | sheet done; the shell's intro pictograms still use `DrawnIcons` (slice K2 swaps them) |
| Bulbs (turn ring, marquee) | **Image** `bulbOn` and `bulbOff` in `common` | sprites exist; `UI.bulbs` still draws them (swap in K2) |
| Hero objects: pieces, discs, stones, bagel, paddles, bricks, balls, snake, fruit, snacks, runner, tokens, crusher, drones, cars | **Image** sheets `boards`, `balls`, `snake`, `snacks`, `runner`, `racers` | all drawn and uploaded; applied in the five slices below |
| Backgrounds: a far and a near layer per game (stage), no horizon gradient required | **Image** `backdropNight`, `floorGrid`, plus per-game stage art (see asset list) | two shared images done; per-game stage art new |
| Effects: burst shards, puffs, confetti, glow ring | **Image** (`common`) driven by code (`GameArt.burst`) | done |
| Fonts | code: Fredoka for titles and numbers, Gotham body; 3 px dark outline on every in-field word | done in `UI.luau` |
| Outline weight | in the images: a 4.5 px Ink outline at 128 px on every object; in code: 3 px Ink strokes | done in the sprite style |
| Palette | `VenuePalette` tokens only; identity colour per game from `UI.GameColors` | done; five games still carry raw colours (removed as each is rebuilt) |

**Per-game asset list.** The full list with sprite names and ids is `docs/ui/games-asset-list.md`. What is missing and must be drawn (all in `scripts/art`, original, no brands): Snake: a tail curve and a head turn set (4 headings), a golden-fruit glow; Snack Drop: the basket and the catcher's stun ring, a night stage backdrop, a red warning ring; Basket Toss: net swish frames, a crowd silhouette strip, a flame trail; Run and Escape: a closing-door set (open, half, shut), a dust puff, a stage backdrop; Mountain Racers: dusk sky, a road strip, speed lines, boost chevrons, a finish banner; Brick Buddies: a ball trail dot per combo colour, a level card plate; Bagel Tennis: a smash star; shared: the HUD plate set (SCORE, TIME, LEVEL, COMBO faces) and bulb art for the turn ring. About 40 new sprites in the same style.

**Pipeline.** Draw with `scripts/art/make_sheets.py` (Pillow, one sticker style), review the contact sheet (`art/games/*_preview.jpg`), **show Daniel the contact sheet of each new set before it is used** (arcade-game-style, section 9), upload with the Studio MCP `upload_image` (needs the Studio lock and a local http server), put ids in `art/games/ids.json`, run `scripts/art/gen_gameassets.py`, `gameassets.spec` checks every id and rect. Uploaded images pass Roblox moderation (all 15 so far loaded).

**Ownership (what Daniel must click).** The Studio MCP cannot choose a group: all 15 uploads belong to Daniel's user (BiggestBoy20001), not to the group **Aether Sim Studio** that owns the place. Steps, about 5 minutes, written plainly in `docs/ui/games-asset-list.md`: open Roblox Studio on the place, View, Asset Manager, Images, Bulk Import, pick the files in `art/games/` (`common.png`, `boards.png`, `balls.png`, `snake.png`, `snacks.png`, `runner.png`, `racers.png` and the eight `img_*.png`), make sure the group Aether Sim Studio is the owner shown, then tell Claude the new ids. Do it once, after the last sheet is drawn, so it is one import and not three. Images are not permission-locked the way meshes are and a user-owned image will most likely load in the group's published game, but no second account has seen it yet; the import removes the doubt. A "Daniel: move game art to the group" Trello card is created only if Daniel asks for it.

## 4. A new-arcade-game kit, so the next game arrives consistent
Today a new game starts from a blank file. After this card it starts from a template that already is an arcade game, and a spec fails if it is not.

**The kit (slice K1):**
1. **Template module** `src/client/Games/_Template.luau` (not registered, never shipped; a spec keeps it compiling): `mount(shell, ctx)` with the HUD slots filled in (`shell:addPill` score and time, `GameHud` plates), the intro captions (`GameCopy` entry), the stage (far and near layers from `GameArt`), a hero sprite, one scoring event wired to burst, score pop, `Sfx` and combo, near-miss hook, reduced-motion path, and the `ctx.send` shape with the 30 Hz limit commented. A matching server stub `src/server/Games/_Template.luau` and a `Sim/` stub with a replay seed contract where the game is client-run.
2. **Registration checklist** `docs/ui/new-arcade-game-checklist.md`: add to `StationService.GameModules`, client `GameUIs`, `Config` (`GameNames`, `SeatsRequired`, `Payouts`), `HowToPlay` (goal, steps, win, controls, tickets), `GameCopy` (intro, flashes), `UI.GameColors`, `VenueStyle` cabinet glow, `GameLayout` family and Play minimum, an asset sheet in `scripts/art` with at least hero, target, hazard and effect sprites, `Sfx` events (hit, score, combo, fail, win, near-miss) mapped to existing names, a tutorial line, a Guide entry, the cabinet sign.
3. **The spec** `tests/specs/gamekit.spec.luau`: for every game in `Config.GameNames` that is an arcade game it asserts the registration list above exists (module, `GameUIs`, `HowToPlay`, `GameCopy`, `GameColors`, `GameLayout` row, an asset sheet in the manifest, every sprite the file names exists), plus the source rules (no `UI.button`, no raw colours outside `COLORS`, no `TweenService`, no emoji, `MinTextSize` 16, no blink above 3 Hz). Existing games that are not yet converted sit on a **ratchet allow-list that only shrinks**, like the palette ratchet; a game leaves the list in its own slice.
4. **Review gates** every new game must pass, in this order: `scripts/check.sh`, `gamekit.spec`, the L4 device matrix (750x381, 401x778, 1375x1032, `measure-ui.luau`, `overlap-audit.luau` per state), the style-guide score of at least 12 of 16 on `docs/ui/arcade-game-style.md` section 8 with no zero line, the five-second test on the contact sheet of all arcade screens side by side, `ui-reviewer`, `code-reviewer` (Opus plus `roblox-dev:roblox-reviewer` if the game is client-replay), `economy-analyst` for its payout, a playtest.
5. **Wiring:** the checklist is linked from `docs/workflow.md` (card loop, Build step) and from `docs/ui/arcade-game-style.md` (section 7), and its rows are the new **R11 "arcade kit"** line of the `ui-reviewer` rubric (`.claude/agents/ui-reviewer.md`) and a line in `game-designer`'s card spec template, so a card for a new game cannot be written without the kit rows. Those files are modified in the working tree by another session today, so this card does not touch them; slice K1 does the wiring when they are free.

## 5. Build order, slices and decisions
Slices are cut so each is one commit, one reviewer pass and one Studio stretch of at most 5 minutes. Size: S under 2 h, M 2 to 4 h, L a day.

| Slice | What | Size | Risk and review | Needs Studio | Depends on | Parallel with |
|---|---|---|---|---|---|---|
| **A0 Approve** | Daniel answers D1 to D10 | n/a | n/a | no | | |
| **K1 Kit** | `_Template`, checklist, `gamekit.spec` with the allow-list, the R11 rubric line, workflow wiring, the `tests/specs/replaycontract.spec.luau` that GS4/GS5 need (markers and checksums for the five client-replay files, no behaviour change) | M | normal; the replay-contract part is reviewed at Risk high | no | A0 | K2 art, G3 |
| **ART2 New sprites** | the ~40 sprites in section 3 and the contact sheets for Daniel to approve; upload; one group bulk import by Daniel at the end | M | normal | upload only (one stretch) | A0 | K1, G3 |
| **K2 Shared HUD and juice** | `GameHud` (score, time, level, combo plates from the `plate` image), `GameFx` additions (field nudge, near-miss word, streak meter), shell intro pictograms and turn-ring bulbs as sprites, `Config` streak thresholds | M | normal | yes (one stretch per device set) | K1 | ART2 |
| **G3 Live arcade finish** | Bagel Tennis and Brick Buddies: rail drag zones, point pips and level pill, rally and combo juice, "High five!", serve countdown (`sendArcade` payload and 30 Hz unchanged) | M | normal | yes | K2 | G4 prep |
| **G4 Replay arcade 2D** | Snake, Basket Toss, Run and Escape on the shared look and juice (presentation only; replay-contract markers untouched, score equality checked) | L | **Risk high**: Opus code review, `roblox-dev:roblox-reviewer`, re-review, checksum spec, score-equality check | yes | K2, K1's replay spec | G5 (different files; one Studio user at a time) |
| **G5 Replay arcade 3D** | Mountain Racers, Snack Drop: billboard sprites, dusk and night stages, HUD from `GameLayout`, Snack Drop to the shared look (the one that feels like another game) | L | **Risk high** as above | yes | K2, K1's replay spec | G4 |
| **X-cards (E)** | one card per accepted objective change (golden fruit, Frenzy, perfect-run bonus, others Daniel picks in D2); each changes `Sim/` and the server replay together | S to M each | **Risk high**, `economy-analyst` first | yes | the game's own slice | none |
| **AURA-UI (next card)** | aura battle screens: one decision at a time (lesson row 59); a separate card started after the cabinets | M | normal | yes | G3 to G5 | |

What can run in parallel: K1, ART2 and the G3 preparation share no files; G4 and G5 touch different game files but share `GameHud`, so they start after K2 and run one after the other in Studio (one Studio user at a time). What needs Studio: every L4 row, the sprite uploads, the screenshots. What needs no Studio: K1, the spec, the art drawing.

**Decisions for Daniel (each with my recommendation):**
1. **D1 Scope.** (a) presentation first: juice, art, near-miss, combos in this card; objective and score changes only as separate **E** cards you approve one by one; (b) also change objectives and scores now. **Recommend (a):** a silent score change in a replay game zeroes payouts, so rule changes need their own review.
2. **D2 Objective tweaks to propose as E cards.** From the audit: Snake golden fruit (3 points, 4 s); Snack Drop golden "Frenzy" (3 s, each 15); Run and Escape perfect-run bonus; Basket Toss rim-out second chance is *not* proposed (it would change the shot sim). Pick which, if any. **Recommend:** Snake golden fruit and Run and Escape perfect run first (smallest, clearest risk and reward); skip the others until the juice is judged.
3. **D3 Art ownership.** (a) one bulk import to the group Aether Sim Studio after the last sheet is drawn; (b) leave images user-owned and test in a published version first. **Recommend (a):** one five-minute click session removes the doubt, and the ids go in one JSON file.
4. **D4 Art direction.** Keep the current sticker style (thick Ink outline, glossy gradient, palette tokens; see `art/games/*_preview.jpg`) for the whole arcade, or choose another direction now. **Recommend keep:** it is already on five games and the venue; you approve each new contact sheet before it ships.
5. **D5 3D games.** Snack Drop and Mountain Racers use billboard sprites on the existing parts (fast, consistent, no owner risk) or generated meshes (richer, slower, user-owned mesh risk). **Recommend sprites now,** meshes only for the racers' cars later if the billboards look flat in your playtest.
6. **D6 Background rule.** Rule 4 (layered saturated art with a horizon gradient) is removed from the style guide as you asked. Rule P3 (a far layer, a near layer and one idle motion) is separate: keep it as "a far and a near layer, no sky gradient required", or drop it too. **Recommend keep P3 reduced** so a stage never reads as one flat colour.
7. **D7 Kit strictness.** `gamekit.spec` fails the build for any new arcade game that misses an item, while the existing seven are on a shrinking allow-list. **Recommend yes.**
8. **D8 Review level.** Risk-high review (Opus code review, `roblox-dev:roblox-reviewer`, re-review, checksum and score-equality checks) for Snake, Snack Drop, Basket Toss, Run and Escape and Mountain Racers. **Recommend yes.**
9. **D9 Sound.** A small set of new sounds for combo, near-miss and level-up (Pro Sound Effects or Daily Sounds only, picked by Claude, listed for you to approve) or reuse the existing `Sfx` names only. **Recommend a small new set** (about 6) so combos and near-misses are heard.
10. **D10 Order.** Cabinets first (this card), then the aura battle UI card. **Recommend yes**, as you said.

## 6. Follow-up cards (not built here)
- **Aura battle UI** (next card): the pick, reveal and result screens, one decision per state, no stacked panels, words only on the action; uses the kit and the shared plates from K2, so it is cheaper after this card. Lesson row 59.
- **X-cards** from D2.
- **Daniel: move game art to the group** (only if he asks for the Trello card).
- **A live two-account check of the board and duel screens** (B4 of the games card; L5 does not exist yet).

## Acceptance criteria
Devices: 750x381 (safe 750x323), 401x778, 1375x1032. Every arcade game, every state it has.
- [ ] AR-a [spec] `gamekit.spec` passes for the seven arcade games with an empty allow-list (K1 to G5 done), and fails for a game missing any registration item.
- [ ] AR-b [spec] No arcade game screen holds an asset id, a raw colour outside its `COLORS`, a `UI.button`, `TweenService`, an emoji or a text arrow (`gameassets`, `gamescreens`).
- [ ] AR-c [ui] The contact sheet of all seven arcade screens side by side reads as one arcade: the same frame, plate, outline weight and type; scored by `ui-reviewer` at 12 or more of 16 per game with no zero line (arcade-game-style section 8).
- [ ] AR-d [ui] Every game's intro card shows its objective in up to 3 pictograms and 8 words; a child passes the five-second test on each.
- [ ] AR-e [ui] Each game has at least one streak or combo display, one near-miss word and a burst, a score pop and a named `Sfx` on every scoring event; nothing blinks above 3 Hz; reduced motion keeps colour and sound and skips motion.
- [ ] AR-f [spec] Play minimums and 0 unintended overlaps hold in every state on the three devices (`gamelayout`, `overlap-audit`).
- [ ] AR-g [spec] For the five client-replay games the replay-contract checksums are unchanged and the score on the Results card equals the game's own final score for one round of each.
- [ ] AR-h [ops] All game images are owned by the group (Daniel's bulk import) and load in a published test version seen from a second account.
- [ ] AR-i [spec] No payout, cap or points-per-ticket value changes in this card; each **E** item has an `economy-analyst` report and Daniel's approval first.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AR-a kit spec | L0 and L1 | `lune run tests/run gamekit` | check output | todo |
| AR-b source and asset scans | L1 | `lune run tests/run gameassets`, `gamescreens` | check output | todo |
| AR-c one arcade look | L4 | contact sheet of 7 games x 3 states at 750x381; `ui-reviewer` score table | `docs/reviews/arcade-games-refresh-ui.md` | todo |
| AR-d five-second test | L4 | intro card per game, a child or the reviewer reading only the pictograms | same report | todo |
| AR-e juice and limits | L1 and L4 | `GameFx` clamp test; `DevReducedMotion` run; console list of `Sfx` calls per event | check output; screenshots | todo |
| AR-f layout | L1 and L4 | `gamelayout`; `scripts/studio/overlap-audit.luau`, `measure-ui.luau` | `reports/<date>-arcade-games-refresh/` | todo |
| AR-g replay safety | L1 and L4 | `replaycontract`, `snake`, `basket`, `runescape`, `racers`, `snackdrop`; one round each, compare scores | check output; notes | todo |
| AR-h ownership | L6 | bulk import by Daniel; second-account check in a published version | `docs/launch-checklist.md` row | blocked on Daniel |
| AR-i economy | L1 | `economy` spec and the economy-analyst report for each E slice | `docs/reviews/<slice>-economy.md` | todo |

Required layers: Lane UI (L4 device matrix) plus Risk high on G4 and G5 (L2 data tests are not needed: no save or remote change; the replay re-run after fixes is).

## Verdict
Needs decisions (D1 to D10). The plan is concrete and buildable in six slices after approval; presentation changes carry no economy risk; four objective ideas are held back as **E** cards.
1. The five games that still look like other games (Snake, Snack Drop, Basket Toss, Run and Escape, Mountain Racers) are restyled once, on the same sprites, frame, plates and juice rules as the two already done; Snack Drop in particular.
2. A kit (template, checklist, spec, rubric line) makes the next game consistent by construction.
3. Nothing here changes a payout; anything that would goes through the economy-analyst and Daniel first.
The `card-pipeline`, `game-designer`, `ui-designer` and `economy-analyst` agents were not run for this plan: the audit comes from the code and Studio checks of the session that built GS0 to GS3. If Daniel wants the designer's pass (UI briefs and mockups per game), the first step after approval is `card-pipeline` per slice (K2 first).

## Economy check
No economy change in this card. Items marked **E** (Snake golden fruit, Snack Drop Frenzy, Run and Escape perfect-run bonus) change scores and are separate cards; each needs `economy-analyst` (`tests/lib/economy.luau`, daily cap and diminishing-returns check) and Daniel's approval before build.

## Trello description (paste-ready)
Arcade games refresh (plan card, UI lane; Risk high on the five client-replay games): one shared look (cabinet frame, plates, image sprites, outline weight, type) and one set of juice rules (burst, score pop, combos, near-miss) for Snake, Snack Drop, Basket Toss, Run and Escape, Mountain Racers, Brick Buddies and Bagel Tennis, plus a new-game kit (template, checklist, `gamekit.spec`, reviewer rule) so future games arrive consistent.
Slices: K1 kit, ART2 sprites, K2 shared HUD and juice, G3 live arcade finish, G4 replay arcade 2D, G5 replay arcade 3D; E-cards for objective changes. Aura battle UI is the next card after this.
Decisions D1 to D10 in the pack; art ownership needs one five-minute bulk import by Daniel.
Pack: docs/cards/arcade-games-refresh.md
