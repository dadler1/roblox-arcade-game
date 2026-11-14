# Card spec (game-designer): aura-moves-loadout (R-0046, slice A of Trello 196 "Aura Battle Revamp")
Status: draft, needs Daniel's answers to DM1 to DM5 (below) before `ui-designer` and `economy-analyst` run. `docs/design.md` is NOT edited (proposed edits under Decisions, section 9). Trends brief: `Review again by 2026-12-31`, not past.

## Give aura battles a three-move loadout performed at the clash's fixed beats
Label: Social

Requirement: **R-0046** (clarified 2026-11-13), slice A only. Lane game-design, Risk high (ProfileSchema fields, two remotes, a small MogService hook). Builds after R-0043 gate G; the MogService phase after P8.

**Summary** — A player collects battle moves (meme-flavoured, original names, six rarities as a look only) and equips three: one for their entrance, one for each round they win, one for the match finisher. Their real avatar performs them inside the Timing Clash's fixed beats, so a battle shows off who you are without changing who wins. New players get three free starter moves, one per beat, from a disclosed Common and Uncommon roll, once.

**Player goal & MDA**
- Mechanic: pick one move per beat from your collection; claim three free starter moves once.
- Dynamic: you see an opponent's move you do not own, you check your collection, you swap your loadout between battles to show a different side; friends compare loadouts (moves never decide anything, so comparing is safe).
- Aesthetic: expression first, discovery second, fellowship (both players always perform their entrance, the loser included).
- Needs: autonomy strong (three free choices, any combination, swap any time between battles); relatedness OK (moves are what the other player sees and remembers); competence unchanged (the clash's skill decides; moves add no power, by design).

**Trend fit** — Follows `docs/trends/game-designer.md`: "Keep every new mog or duel idea skill-based, opt-in and free of looks-rating" (no score effect, the two appearance-ridicule names dropped); "one mythic per pool, no variants that merge or mutate, no trading, no 'limited' labels" (exactly one Mythic, duplicates become a display-only mastery number instead of a merge, moves are not tradeable, no limited wording); "Design for no chat" (a move is a world name plaque plus an animation, no text input). The trend that changed the spec: "one mythic per pool ... no merging" produced the mastery counter and the single Mythic.

---

### Decisions

#### 1. What a move is, and the beats (DM1)
**Recommendation A: a move is an entry in a new battle-move registry; owned catalog Emotes are linked into the same registry so they count as moves. One collection, one loadout of three beat slots.**

| Option | What it is | For | Against |
|---|---|---|---|
| **A (recommended)** | New registry `BattleMoves` (16 original moves) plus link entries for the 3 catalog Emotes (`BigWave`, `VictorySpin`, `ArcadeChampion`). Loadout = 3 slots: **Entrance, Round, Finisher**. Wheel-won emotes still show off in battles. P6's four flourish slots (Round 1/2/3, Finisher) become these three | one collection, one screen, Brandon's "3 slots", catalog rarity ladder and wheel odds untouched, moves never become wheel prizes | reshapes P6's Battle gear panel (4 slots to 3); round 1/2/3 can no longer differ (one Round move plays on every round you win) |
| B | A move is a catalog Emote with battle attributes | reuses Customize | catalog has 4 rarities tied to wheel odds (`Config.Rarities`); Uncommon and Mythic would break wheels; every new move becomes a paid-random wheel prize; starter rolls would hand out wheel items |
| C | Separate move collection beside P6's flourish slots, a catalog emote wins where both are set | no P6 rework | two loadouts for one battle, a hidden precedence rule: a child equips a move and never sees it |

**Beat map** (lengths are the clash's existing fixed beats; a move never lengthens a beat):

| Slot | Plays when | Who | Length | Empty slot plays |
|---|---|---|---|---|
| Entrance | intro close-up, every battle | both players, always (the loser's move always shows once) | intro close-up 1.4 s | today's stock intro pose (`MogMoves.StageAnimations.IntroPose`, stock fallback) |
| Round | the reveal of each round you win | round winner | `Config.Mog.MoveSeconds` 1.5 | `MogMoves.Moves.<family>.defaultAnimation` (free default) |
| Finisher | match finisher before the cannon | match winner (draw: both, as the clash does) | the clash's finisher beat | `MogMoves.DefaultSignatureAnimation` |

Rules: a move belongs to one beat (its `beat` field) and fits only that slot (entrance struts and victory dances read right; 5 to 7 choices a slot). Animations longer than the beat are cut, shorter ones end in the idle. Nothing plays during the sweep. Calm and Off camera modes, reduced motion and the 3 Hz flash limit apply. Only `kind = "Emote"` catalog items link in (idle and walk loops do not).

Migration from P6 (one time, pure): Round takes the first filled of `mogSlots.Aura`, `Disrespect`, `Goofy`; Finisher takes `mogSlots.Signature`. `mogSlots` stays saved and untouched (no rename, no deletion); after slice A the server stops reading it for clash beats. `MogSlot` remote stays registered (no remote removed in this slice); its handler keeps working but no client fires it; a later cleanup card removes it.

#### 2. Registry shape and rarity (new module, not MogMoves)
**Recommendation: new `src/shared/BattleMoves.luau`** (pure data plus pure rules). Not MogMoves: its "move" ids (`Aura`, `Disrespect`, `Goofy`) are rock-paper-scissors families and saved slot keys, and P8 deletes half of it; mixing the two meanings of "move" in one file invites a key collision.

```
Move = { id, name, rarity, beat, type, description, animationId, source, catalogId? }
  rarity: "Common"|"Uncommon"|"Rare"|"Epic"|"Legendary"|"Mythic"
  beat:   "Entrance"|"Round"|"Finisher"
  type:   "Hype"|"Chill"|"Silly"   -- flavour: plaque accent and crowd cheer pick; reserved for slice C combos; no effect
  source: "move" (registry move, owned via profile.moveOwned) | "catalog" (owned via profile.inventory[catalogId])
  animationId: "" allowed until art lands (falls back to the beat's free default)
```
- **Ids:** PascalCase, stable forever (saved in profiles), never removed; never equal to `Aura`, `Disrespect`, `Goofy`, `Signature`, nor to a Catalog id unless `source = "catalog"` (then id = catalogId). A frozen-id list in the spec catches renames.
- **Functions:** `get(id)`, `list(beat?)`, `fits(beat, id)`, `owns(profile, id)`, `animationFor(beat, loadoutSnapshot)`, `grant(owned, id)`, `starterOdds(beat)`, `rollStarter(userId)`, `seedFromMogSlots(mogSlots, inventory)`, `validateEquip(profile, beat, id)`.
- **Rarity is presentation only.** It sets the tile edge colour, the world plaque frame at the beat, and the `ClashShowcase` effect tier. It never changes `off`, a round, a result, aura, tickets, NPC difficulty, beat length, camera time or the crowd's size. A filled move slot counts as the "emote" kind for the clash's variety crowd reaction, the same as a catalog emote today; every player has three starter moves, so this is equal for everyone.
- **Six-step ladder** lives in `Config.Moves.Rarities`; `Config.Rarities` (wheel ladder, 4 steps) is not touched. Common, Rare, Epic, Legendary reuse `Config.RarityColors`; Uncommon and Mythic get `VenuePalette` tokens chosen by the ui-designer (no raw colours).
- **Seam for P4 `ClashShowcase`** (ask the P4 builder now, the PO's "cheap hook"): key effects as `ClashShowcase.effectFor(kind, rarity, beat, id?)` with an empty `ById` override table, and treat unknown rarities by rank. Slice A then adds `kind = "Move"` rows for all six rarities (Uncommon = Common plus a rarity-colour plaque edge; Mythic = Legendary plus its own colour, same length and caps).

#### 3. Score effect (DM2)
**Recommendation A: no score effect in slice A.** `Config.Moves.EffectsLive = false`, `EffectCap = 0`. No scoring, NPC or aura function may read a move. The flag exists only as the gate R-0046 criterion 4 asks for.
- B: a celebration-only effect like D1 (a higher-rarity move widens what is *shown* as Perfect, capped so move plus perk stays at most 5 percent). Adds nothing a child can feel and stacks a second rarity-to-celebration link; not recommended.
- C: any effect on `off` or rounds: **fails** "No pay-to-win" (catalog Emotes are paid-random wheel prizes and are moves under A) and `docs/design.md` line 109 ("A cosmetic may change how a stop is celebrated, never how it is scored"). Rejected.
- Even with `EffectsLive = true` (after a signed "Battle moves" section in `docs/review-policy-aura.md`), only B-type effects are allowed; a spec fails above 0.05.

#### 4. Starter rolls (DM5)
| Rule | Value |
|---|---|
| Count | `Config.Moves.StarterRolls = 3`, clamped to 2..4 |
| Pool | Common and Uncommon registry moves only (9 moves); catalog links never |
| Shape (recommended) | one roll per beat in `StarterBeatOrder = { "Entrance", "Round", "Finisher", "Any" }` (2 rolls: Entrance, Round; 4th roll: any beat), **without replacement**, so a new player's loadout is full at once (endowed progress) and no starter roll is a duplicate |
| Odds | rarity weights `Common 70 / Uncommon 30` per roll, uniform within a rarity inside that beat's pool; percent per move from `starterOdds(beat)`, rounded with `Config.OddsPlaces`, shown before the claim |
| Seed | `Random.new(hash(userId, Config.Moves.StarterSeedSalt))`: the same account always gets the same roll, so rejoining or a data rollback cannot reroll; seed and result stored for audit |
| Once | `profile.moveStarter.claimed`; a second claim is a no-op that just re-pushes the profile |
| Cost and sources | free; no tickets, no Robux, no aura, no ticket or aura gained; not a paid random item, so `ArePaidRandomItemsRestricted` is not consulted (the policy pass confirms) |
| Auto-equip | rolled moves fill empty slots of their beat; filled slots stay |
| Duplicates | none from starter rolls (without replacement). `grant()` still handles them for later slices and the dev command: `moveOwned[id] += 1`, mastery = copies - 1, capped at `MasteryCap = 99`, shown as a number on the tile only |

Starter pool odds with the 16-move list below (3 rolls):

| Beat | Moves in pool | Per-move odds |
|---|---|---|
| Entrance | Sigma Stare (C), Starter Shuffle (C), Spotlight Glide (U) | 35 / 35 / 30 percent |
| Round | Brain Freeze (C), Snack Tax (C), Double Take (U) | 35 / 35 / 30 percent |
| Finisher | Hype Overload (C), Name in Lights (U), Slow-Mo Turn (U) | 70 / 15 / 15 percent |

Option B (not recommended): three fully random draws from the whole pool with duplicates; a child can open with two copies of one Entrance move and an empty Finisher.

#### 5. Saved fields and remotes
**Profile (additive; `ProfileSchema.VERSION` stays 2,** per the file header: a new field with a default needs no bump; older servers keep it as an extra):

| Field | Default | Sanitize in `reconcile` |
|---|---|---|
| `moveOwned: { [id]: number }` | `{}` | string keys up to 40 chars, whole 1..`MasteryCap + 1`; unknown ids kept (a newer build may add moves), at most `MaxOwnedRecords = 200` |
| `moveLoadout: { Entrance?, Round?, Finisher? }` | `{}` | only the three keys, string values; ownership is checked at use, not here |
| `moveStarter: { claimed, migrated, t, seed, rolled }` | `{ claimed = false, migrated = false, t = 0, seed = 0, rolled = {} }` | booleans, `t` not in the future, `rolled` at most 4 strings |

`DataService.push` adds `moveOwned`, `moveLoadout`, `moveStarter` (claimed and rolled only).

**Remotes** (two new reliable events in `Net.Events`; a new server module `src/server/MoveService.luau` owns them, so MogService does not grow a handler):

| Remote | Payload | Server checks | Throttle |
|---|---|---|---|
| `MoveEquip` | `(beat: string, id: string?)` | beat in `Config.Moves.Beats`; id nil (empty the slot) or a string of 40 chars or less that `BattleMoves.fits(beat, id)` and the player owns; profile loaded; `Config.Moves.Enabled`; **refused while `MogService.matchOf(player)` is set** (accept to end of result, rematch included); extra args ignored | `EquipGapSeconds = 0.25` per player via the `MogFlow`-style `flow:allow` |
| `MoveClaim` | none (any args ignored) | profile loaded; `Enabled`; not claimed; roll, grant, auto-equip, set claimed in one step; push; telemetry | `ClaimGapSeconds = 2` |

**Battle lock, belt and braces:** the server snapshots both loadouts (player or regular) at match start into the match record and only ever plays the snapshot; an equip that slips through a race changes nothing until the next battle. The snapshot travels in the match start message so each client plays its own Entrance and spectators (tournaments, `MogShow`) see the same names.

#### 6. Screens and where they open
Opens from the **Battle door** (`Config.HUD.Words.mog = "Battle"`, `Mog.openMenu`), inside the P6 **Battle gear** panel. Not from the aura plate (the plate is a public status display; a tap target on it overlaps with other players' plates in the world).

| Screen | Player need |
|---|---|
| Loadout (in Battle gear) | see my three beat slots and what fills each, pick a move for a slot from my collection, see each move's rarity and mastery number; collection grouped by beat in a vertical list (no sideways scrolling, lesson 2026-11-04) |
| Starter reveal (first open, while unclaimed) | understand I get three free moves, see every possible move and its odds before I claim, then watch them arrive one per beat into my slots |
| In battle | see the name and rarity of each move as it is performed (world plaque, the MogSigns callout plate, no panel) |
| Match result | see which moves both players used, so I discover moves by watching |
| Discoverability | a player who never opens the menu learns moves exist after their first battle, without a popup or a nag |

Copy: the ui-designer writes it under the text budget (the brief does not list strings). Labels must say what they do (lesson 2026-11-04, lens Q12).

**UI brief line:** "Battle gear gains a Moves loadout (three beat slots: entrance, round win, finisher) and a vertical collection; a one-time starter reveal shows every possible move and its odds before the claim, then fills the three slots; during a battle each move's name and rarity show in the world at its beat; the match result shows the moves both players used. Phone landscape 750x381 first. No price, no wheel link, no 'limited', no near-miss in the reveal, no rarity comparison between players." **UI brief: run `ui-designer`** (`docs/ui/aura-moves-loadout.md`; judge v2 on real captures, as the overlay was).

#### 7. Move list (16 registry moves plus 3 catalog links)
Rarity spread: Common 5, Uncommon 4, Rare 3, Epic 2, Legendary 1, Mythic 1 (one Mythic per pool, trends). Rare to Mythic have no source in slice A (see DM3).

| # | id | Name | Rarity | Beat | Type | Description (one line, about the mover, never the opponent) |
|---|---|---|---|---|---|---|
| 1 | `SigmaStare` | Sigma Stare | Common | Entrance | Chill | Folds arms and gives the camera a slow, cool stare. **Flag: slang, policy pass** |
| 2 | `StarterShuffle` | Starter Shuffle | Common | Entrance | Silly | A simple side-to-side shuffle onto the mark. |
| 3 | `SpotlightGlide` | Spotlight Glide | Uncommon | Entrance | Chill | Slides in sideways as if on ice and strikes a pose. |
| 4 | `RubberChickenRodeo` | Rubber Chicken Rodeo | Rare | Entrance | Silly | Gallops in on an invisible bouncy horse, waving a hat. |
| 5 | `TicketStorm` | Ticket Storm | Epic | Entrance | Hype | Strides in tossing handfuls of pretend tickets. |
| 6 | `BrainFreeze` | Brain Freeze | Common | Round | Silly | Clutches head from a too-cold slushie, shivers, grins. |
| 7 | `SnackTax` | Snack Tax | Common | Round | Silly | Pulls a pretend snack from thin air and munches happily. |
| 8 | `DoubleTake` | Double Take | Uncommon | Round | Silly | Looks at the result, looks away, looks back, jaw drops. |
| 9 | `MilkshakeWobble` | Milkshake Wobble | Rare | Round | Silly | Wobbles like jelly while sipping a pretend shake. |
| 10 | `ThunderStomp` | Thunder Stomp | Epic | Round | Hype | Three big stomps; the floor ring pulses. |
| 11 | `CosmicCalm` | Cosmic Calm | Mythic | Round | Chill | Floats cross-legged a stud off the floor, eyes closed. |
| 12 | `HypeOverload` | Hype Overload | Common | Finisher | Hype | Jumps and shakes both fists in pure excitement. |
| 13 | `NameInLights` | Name in Lights | Uncommon | Finisher | Hype | Points up as if their name just lit a marquee. |
| 14 | `SlowMoTurn` | Slow-Mo Turn | Uncommon | Finisher | Chill | Turns away in slow motion like an action hero. |
| 15 | `EncoreBow` | Encore Bow | Rare | Finisher | Chill | A deep theatre bow, then a wave to the crowd. |
| 16 | `CrownCatch` | Crown Catch | Legendary | Finisher | Hype | Catches a pretend falling crown and puts it on. |
| L1 | `BigWave` | Big Wave (catalog) | Common | Entrance | Chill | Link to the catalog emote. |
| L2 | `VictorySpin` | Victory Spin (catalog) | Epic | Round | Hype | Link to the catalog emote. |
| L3 | `ArcadeChampion` | Arcade Champion (catalog) | Legendary | Finisher | Hype | Link to the catalog emote. |

**Brandon's samples replaced (10; the PO estimated about 8):**

| Brandon's name | Problem | Replaced by |
|---|---|---|
| Kai Cenat Rage | real streamer (likeness) | Hype Overload |
| Quandale Dingle | real person's meme | Name in Lights |
| Grimace Shake | brand mascot and product | Milkshake Wobble (no purple, no mascot) |
| Chicken Jockey | specific game and film reference | Rubber Chicken Rodeo |
| Balkan Rage | regional or ethnic stereotype | Thunder Stomp |
| Lobotomy Technique | medical harm | Brain Freeze |
| Looksmaxxing | appearance-rating | Spotlight Glide |
| Negative Canthal Tilt | appearance ridicule | Slow-Mo Turn |
| Default Dance | the name of a specific game's stock emote (same problem as Chicken Jockey) | Starter Shuffle (**DM4**) |
| Fanum Tax | "Fanum" is a real streamer's name | Snack Tax (**DM4**) |

Kept and flagged for the policy pass: **Sigma Stare** (generic slang). Watch list for the pass: "Snack Tax" (keeps the meme's shape, teases nobody), "Ticket Storm" (gold and tickets mean the economy; it is a pretend gesture only).

#### 8. Later slices (parked, not designed)
| Slice | Content | Constraint already decided |
|---|---|---|
| B Progression | how Rare to Mythic moves are earned (play milestones, title rungs), XP, ranks reconciled with the 10-rung `AuraTitles`; mastery uses | tickets and the title ladder only; no Aura Coins, no 8-rank ladder (Daniel 2026-11-13) |
| C Crowd Favor, combos, counters | a second "entertaining" score, move `type` combos | never decides a match; no looks-rating |
| D Matchmaking, leaderboards, events | needs population | after B and C ship with play data |
| AI "from your moves" | regulars wear moves | difficulty stays the skill level (P3); slice A already gives regulars loadouts |

#### 9. Open questions for Daniel (recommendation first) and proposed design.md edits
- **DM1** One collection and a 3-slot beat loadout replacing P6's four flourish slots (A, rec) / moves as catalog emotes (B) / two loadouts with emote precedence (C).
- **DM2** No score effect, flag at 0 (A, rec) / celebration-only effect (B).
- **DM3** Rare to Mythic moves stay hidden in the collection until slice B gives them a source (A, rec: `ShowUnobtainable = false`; a child never stares at a locked Mythic with no way to get it, and nothing hints at a future paid path) / shown as silhouettes (B).
- **DM4** Also rename Default Dance and Fanum Tax (rec yes: same IP problem as the eight the PO listed).
- **DM5** Starter rolls one per beat, without replacement (A, rec) / fully random with duplicates (B).

Proposed `docs/design.md` edits (not made; apply after approval at build start):
- Line 110 (Loop), after "...crowd reaction;": "Each player equips three battle moves (entrance, round win, finisher), performed by their avatar at those fixed beats; moves have six rarities as a look only and never change a stop, a round or aura."
- Line 113 (Mog flow): replace "Equipped emotes are saved in `profile.mogSlots` (emotes only; move slots take their own family)" with "The battle loadout is saved in `profile.moveLoadout` (three beat slots; registry moves from `BattleMoves` and linked catalog emotes); `profile.mogSlots` is kept but no longer read for the clash."
- New bullet after 113: "**Battle moves (R-0046 slice A):** a collection separate from the wheel catalog: never a wheel prize, never sold, never traded; new players claim three free starter moves once (Common and Uncommon, one per beat, odds shown); a duplicate adds a display-only mastery number."

---

### Acceptance criteria (R-0046 criterion number after the tag)
- [ ] AC1 [spec, 1] `BattleMoves` holds the 16 registry moves and 3 catalog links of section 7; every entry has `id`, `name`, `rarity` (one of six), `beat`, `type`, `description` (at most 60 characters), `animationId` (string) and `source`; a catalog link's id is a Catalog `Emote` with the same rarity.
- [ ] AC2 [spec, 1] Ids are unique, PascalCase, not `Aura`/`Disrespect`/`Goofy`/`Signature`, not a Catalog id unless `source = "catalog"`; the spec's frozen-id list fails on a removed or renamed id; exactly one Mythic.
- [ ] AC3 [spec, 1] Adding a move is data only: a source scan fails if `MogService`, `ClashRules`, `AuraRules`, `AuraService`, `AuraLedger` or `RegularRules` names a move id or a move rarity.
- [ ] AC4 [spec, 2] `MoveEquip` accepts only a known beat and an owned move of that beat (catalog links only while in `inventory`); nil empties the slot; bad types, long strings, unknown ids and wrong-beat ids change nothing.
- [ ] AC5 [spec, 2] `MoveEquip` is refused while the player is in a match (accept to end of result, rematch included); the match plays the loadout snapshotted at start even if the profile changes mid-battle.
- [ ] AC6 [spec, 2] A duplicate grant raises `moveOwned[id]` (mastery = copies - 1, capped at 99); no scoring, NPC, aura or beat function reads it.
- [ ] AC7 [spec, 2] `moveOwned`, `moveLoadout`, `moveStarter` are additive; `VERSION` stays 2; `reconcile` cleans bad values and caps records; an old profile loads with defaults; `mogSlots` is unchanged.
- [ ] AC8 [spec, 2] The one-time seed fills Round from the first filled flourish slot and Finisher from `Signature`, only while `moveStarter.migrated` is false, and only with emotes still owned.
- [ ] AC9 [spec, 3] A claim rolls `StarterRolls` (3; clamped 2 to 4) distinct moves, Common and Uncommon only, beats in `StarterBeatOrder`, from a seed of user id and salt; the same user id always gets the same roll.
- [ ] AC10 [spec, 3] A second claim, a claim with forged arguments, a claim before the profile loads and a claim while `Enabled` is false grant nothing.
- [ ] AC11 [spec, 3] Rolled moves fill only empty slots of their beat.
- [ ] AC12 [spec+ui, 3] `starterOdds(beat)` lists every possible move with its percent from the same Config the roll uses (sums to 100 within rounding); the reveal shows them before the claim can be pressed.
- [ ] AC13 [spec, 4] Across 1,000 seeded clashes with random loadouts (Mythic included), turning moves on or off changes no `off`, round, match result or aura amount; NPC `stopPlan` output is identical.
- [ ] AC14 [spec, 4] `EffectsLive = false` and `EffectCap = 0`; the spec fails if `EffectsLive` is true while `docs/review-policy-aura.md` has no signed "Battle moves" section, or if `EffectCap` exceeds 0.05.
- [ ] AC15 [spec, 4] Each move plays only in its beat and within its fixed length; an empty slot plays the free default of the same length; nothing plays during the sweep; the Studio rehearsal sees the equipped move ids at the entrance, a round win and the finisher.
- [ ] AC16 [spec, 4] Every regular has a loadout of moves a player can own (starter pool or catalog emotes); its skill level is unchanged.
- [ ] AC17 [ui, 5] Loadout and collection in Battle gear: three beat slots, a vertical collection, one tap to equip; on 750x381 first, then 401x778, 1375x1032, 1032x1375; targets at least 44 px, text at least 16 px; no sideways scrolling.
- [ ] AC18 [ui, 5] The starter reveal is one moment that fills three slots; it never shows a rarity the player cannot get passing by (no near-miss); reduced motion gives a still version.
- [ ] AC19 [ui, 5] In a battle each move's name and rarity show in the world at its beat (no new panel); the match result shows the moves both players used.
- [ ] AC20 [ui, 5] The mockup is judged with judge v2 on real captures and passes the ui-reviewer.
- [ ] AC21 [spec, 6] A name scan fails on any move name or description containing a blocked term (real people and streamers named in Brandon's list, brands and mascots, game and film titles, medical terms such as "lobotomy", appearance terms such as "looksmax", "canthal", "jawline", "mewing", "ugly").
- [ ] AC22 [spec, 6] `docs/review-policy-aura.md` has a signed "Battle moves" section (names, free roll, effects flag) before `Config.Moves.Enabled` is true; a doc-scan case enforces it.
- [ ] AC23 [spec+economy, 7] A source scan finds no `addTickets`, aura grant, product id or currency field in `BattleMoves`, `MoveService` or `Config.Moves`; the claim path touches no ticket or aura field.
- [ ] AC24 [economy, 7] `economy-analyst` signs that slice A adds no source and no sink.
- [ ] AC25 [spec, 8] Phases M1 to M5 run serially after gate G, M3 after P8; M2 and M3 get an Opus review and a re-review (`docs/product/progress.md` order, review reports).

### Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| AC1, AC2 registry fields, ids, one Mythic | L1 | `lune run tests/run battlemoves` | check output | todo |
| AC3 data-only (source scan) | L1 | `battlemoves.spec` scan case | check output | todo |
| AC4 equip validation | L1 + L2 | `battlemoves.spec` (`validateEquip`); `tests/scenarios/moves.scenario.luau` | check output | todo |
| AC5 locked during battle, snapshot | L2 | `moves.scenario` (equip mid-match refused; profile edited mid-match, snapshot plays) | check output | todo |
| AC6 mastery display-only | L1 + L2 | `battlemoves.spec` (`grant`); `moves.scenario` via dev grant | check output | todo |
| AC7 profile fields additive | L1 | `lune run tests/run profileschema` | check output | todo |
| AC8 one-time seed | L1 | `battlemoves.spec` (`seedFromMogSlots`) and `profileschema` | check output | todo |
| AC9 roll rules, seed stable | L1 | `battlemoves.spec` (every user id 1..10,000: distinct, pool, beats, same result twice) | check output | todo |
| AC10 claim once, forged, early, disabled | L2 | `moves.scenario` | check output | todo |
| AC11 auto-equip empty only | L2 | `moves.scenario` | check output | todo |
| AC12 odds disclosed from Config | L1 + L4 | `battlemoves.spec` (`starterOdds` sums, matches roll frequencies over 100,000 seeds within 1 point); `measure-ui.luau` on the reveal | check output; reports/<date>-aura-moves-loadout/ | todo |
| AC13 moves never change results | L1 + L2 | `clashrules` outfit-and-move fuzz (1,000 seeds); `clash.scenario` with moves on and off | check output | todo |
| AC14 effects flag gated | L1 | `battlemoves.spec` doc-scan case | check output | todo |
| AC15 beats and lengths | L1 + L3 | `clashshowcase.spec` (Move rows fit beats); `studio-rehearsal` row `mog_beats` extended with move ids | rehearsal report | todo |
| AC16 regulars' loadouts | L1 | `regulars.spec` | check output | todo |
| AC17 loadout layout on 4 devices | L4 | `measure-ui.luau` per state on 750x381, 401x778, 1375x1032, 1032x1375 | reports/<date>-aura-moves-loadout/ | todo |
| AC18 reveal, no near-miss, reduced motion | L4 | reveal frames on 4 devices; reviewer rubric | docs/reviews/aura-moves-loadout-ui.md | todo |
| AC19 world plaque, result moves | L3 + L4 | rehearsal capture of each beat; result frame | rehearsal report | todo |
| AC20 judge v2, ui-reviewer | L4 | judge v2 on the mockup; ui-reviewer | docs/reviews/aura-moves-loadout-ui.md | todo |
| AC21 name scan | L1 | `battlemoves.spec` blocklist case | check output | todo |
| AC22 policy section before Enabled | L1 | `battlemoves.spec` doc-scan case | check output; docs/review-policy-aura.md | todo |
| AC23 no currency, no ticket path | L1 | `battlemoves.spec` source scan of `MoveService`, `BattleMoves`, `Config.Moves` | check output | todo |
| AC24 economy sign-off | economy | economy-analyst note | docs/reviews/aura-moves-loadout-economy.md | todo |
| AC25 order and Opus reviews | n/a (process) | `docs/product/progress.md`; review files | docs/reviews/aura-moves-loadout-code.md | todo |

### Build phases (serial, one commit each)
| # | Phase | Files | Touches wave files? | Model / review |
|---|---|---|---|---|
| M1 | Registry and rules | new `src/shared/BattleMoves.luau`, `Config.luau` (`Config.Moves`), new `tests/specs/battlemoves.spec.luau` | no | Sonnet; can start right after gate G |
| M2 | Profile, remotes, service | `ProfileSchema.luau`, `DataService.luau` (push fields), `Net.luau` (2 events), new `src/server/MoveService.luau` (reads `MogService.matchOf` only), `Main.server.luau` (start), `DevCommands.luau` (`moves grant <id>`, `moves reset`), `profileschema.spec`, new `tests/scenarios/moves.scenario.luau` | no (MogService read-only) | Opus build, Opus review, re-review |
| M3 | Battle hook | `MogService.luau` (snapshot both loadouts at match start; `animationOf` calls `BattleMoves.animationFor`; snapshot in the start message and `MogShow`), `Regulars.luau` (loadouts), `ClashShowcase.luau` (Move rows), specs `regulars`, `clashshowcase`, `clashrules` fuzz, `clash.scenario`, `mog.scenario` | **MogService only; never AuraService or AuraLedger**; after P8 | Opus review of the MogService diff, re-review |
| M4 | Client | ui brief `docs/ui/aura-moves-loadout.md` first; `src/client/Mog.luau` (Battle gear Moves section), new `src/client/MoveReveal.luau`, `MogCutscene.luau` (entrance and finisher plaques), result strip; `Icons.luau` | no | Sonnet, ui-reviewer, L4 |
| M5 | Art and switch-on | 9 starter animations (Claude-made, group-owned), `BattleMoves` animation ids, `tests/adapters/rehearsal.luau` (`mog_beats` move ids), policy section signed, `Config.Moves.Enabled = true` | no | playtester, rehearsal |

### Art requests
- 9 starter animations (Common and Uncommon, rows 1, 2, 3, 6, 7, 8, 12, 13, 14), R15, each at most its beat length (1.4 or 1.5 s), Claude-made and owned by the group; blocks `Enabled`.
- 7 Rare to Mythic animations (rows 4, 5, 9, 10, 11, 15, 16), for slice B; not needed to ship slice A.
- No props or meshes; "pretend" items (tickets, shake, crown) are mimed, so no new hat or back-item clipping.
- Move tile icons drawn in code by beat (entrance arrow, round star, finisher trophy) plus rarity edge; no per-move image.

### Config (new `Config.Moves`; nothing existing changes)
| Key | Default | Meaning |
|---|---|---|
| `Enabled` | `false` | kill switch; true after M5 and the signed policy section |
| `Rarities` | `{ "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic" }` | move ladder, presentation only (`Config.Rarities` untouched) |
| `RarityRank` | `{ Common = 0, Uncommon = 1, Rare = 2, Epic = 3, Legendary = 4, Mythic = 5 }` | effect tier lookup |
| `Beats` | `{ "Entrance", "Round", "Finisher" }` | the three slots |
| `StarterRolls` | `3` | clamped to `StarterRollsMin` 2 .. `StarterRollsMax` 4 |
| `StarterBeatOrder` | `{ "Entrance", "Round", "Finisher", "Any" }` | one roll per beat |
| `StarterRarityWeights` | `{ Common = 70, Uncommon = 30 }` | the only rarities in the pool |
| `StarterSeedSalt` | `46046` | per-account seed |
| `EquipGapSeconds` | `0.25` | `MoveEquip` throttle |
| `ClaimGapSeconds` | `2` | `MoveClaim` throttle |
| `MasteryCap` | `99` | most mastery shown |
| `MaxOwnedRecords` | `200` | reconcile cap |
| `ShowUnobtainable` | `false` | DM3: Rare to Mythic hidden until a source exists |
| `EffectsLive` | `false` | DM2: no move effect until a signed policy section |
| `EffectCap` | `0` | most celebration widening if ever live (hard limit 0.05) |

### Metrics
| Metric | Change the design if |
|---|---|
| Starter claim rate among players who finished one battle | under 60 percent: surface the claim in the first battle result |
| Share of battles where a player shows at least one move they chose (not the auto-equip), and swaps per player in week 1 | near zero: the collection is too small or the slots unclear; bring slice B forward |
| Rematch rate and battles per session, before and after | down: beats feel longer or names confuse; trim plaque time |
| Collection opens after facing a move the player does not own | high while slice B is unbuilt: players want a path; prioritise B, never a paid one |

### Ethics check
| Line | Verdict | Note |
|---|---|---|
| No loss-framed pressure | Pass | no timers, no expiring moves, no "limited" |
| No grinding to exhaustion | Pass | no new source to grind; caps untouched |
| Purchases separate from play | Pass | no price, product or wheel link on any move screen |
| No pay-to-win | Pass with DM2 = A; C fails | moves change no score; catalog emotes (paid-random) stay outcome-neutral |
| Paid random items | Pass | starter roll is free and earned by nothing, odds shown anyway; moves never enter a wheel; no trading |
| Social pressure positive | Pass | names about the mover, never the opponent; no rarity comparison shown; appearance names removed |
| Works for a 9-year-old with no Robux | Pass with DM3 = A | three free moves fill every slot on day one; nothing locked is dangled |
| Random reward presentation (extra line for kids) | Pass with AC18 | one reveal, no near-miss, no re-roll, no repeat roll |

### Risk note
Risk high: profile fields, two remotes, the MogService beat hook. Main risks: (1) DM1 reshapes P6's approved-in-principle Battle gear panel; (2) art volume: 9 animations gate the switch; (3) names: the policy pass may still reject Sigma Stare; (4) the snapshot must live in the match record or a mid-battle equip race shows the wrong move (AC5); (5) AuraService and AuraLedger are untouched by design; MogService is touched in M3 only, after P8.

### How to test
Offline: `lune run tests/run battlemoves`, `profileschema`, `regulars`, `clashshowcase`, `clashrules`; `lune run tests/run --layer L2` for `moves.scenario`, `clash.scenario`, `mog.scenario`. Studio (after M3 and M5): dev `moves reset`, open Battle, claim, check three slots filled; battle a regular and capture entrance, a round win and the finisher (rehearsal `mog_beats`); try an equip during the battle (refused); `measure-ui.luau` on four devices for loadout, reveal and result.

*Original request:* "Players collect meme-inspired battle moves, build custom movesets, battle AI or real players, earn rewards, increase their competitive rank, and unlock increasingly rare moves." (Brandon, Trello card 196; scope: R-0046 slice A, Daniel 2026-11-13)
