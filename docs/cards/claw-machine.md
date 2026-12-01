# Card pack: Turn the prize wheels into prize claws
Slug: claw-machine · Trends brief: current (review by 2026-12-31) · Date: 2026-11-30
Requirement: R-0074 · Ticket: T8
Lane: UI
Risk: normal (client, Config text and venue build code only; if `WheelService`, `WheelRules` or a `Net` remote changes, the card becomes Risk high)

## Status
| Step | Done |
|---|---|
| Designed (this pack) | [x] |
| Approved by Daniel | [ ] |
| Built | [x] slices A, B and C built (T8). Slice C: six claw cabinets and the hero claw in the saved venue (place v774, backup venue-2026-12-01-020948.json, hash 1972333858). Not published. |
| Code review (docs/reviews/claw-machine-code.md) | [x] Blocker (format) and Major (instances) fixed |
| Fixes re-reviewed | [ ] |
| UI checked, if UI lane | [ ] not checked: Studio 3D view blank. Mockup opened at 750x381, 1024x768, 1920x1080: no console errors (static snapshot, solo hash not verified). Skip sits in the LEFT half of the column on phone landscape (clear of the jump button, brief risk 3). |
| Economy checked after build, if Economy lane (n/a: no economy change) | [ ] |
| Playtested, if player-facing (motion capture with the `playtest-rig` skill) | [ ] |
| Close-out: every outstanding item is its own Backlog card (`docs/workflow.md`) | [ ] |

## Acceptance criteria
Slice A, the reveal (client only)
- [ ] [spec] A1. A play shows, in order: the claw moves over the pile, drops, closes on one capsule, lifts it. The capsule lights in the rarity colour, cracks open, the won pet pops out with confetti and a rarity flash, then the card shows.
- [ ] [spec] A2. The timeline has no drop, slip, swing-back or release step. The claw always lifts the capsule out.
- [ ] [spec] A3. Capsule colour equals `Config.RarityColors[rarity]` of the server result. The pet shown equals `result.itemId`.
- [ ] [spec] A4. Common, Rare and Epic: claw steps plus `RevealGuardSeconds` take 5.0 s or less at perk factor 1.
- [ ] [spec] A5. Claw steps have the same length for all rarities. The Legendary extra starts after the capsule shows gold. Legendary total is 6.5 s or less.
- [ ] [spec] A6. Skip shows 1.0 s after the reveal starts. One tap shows the card with the same pet, rarity, name and duplicate line. Skip is never on Space.
- [ ] [spec] A7. Reduced Motion on: no claw travel, crack, flash or confetti. One still frame of the claw holding the lit capsule, then the card.
- [ ] [spec] A8. Flash has 3 or fewer peaks in any 1 s window and stays inside the claw box.
- [ ] [spec] A9. A duplicate still opens the capsule. The card shows the refund from `result.refund`. The wallet stub shows the pre-refund balance until the card.
- [ ] [spec] A10. `fastReveal` shortens only the claw steps.
- [ ] [spec] A11. At 750x381, 1024x768 and 1920x1080 the claw box, Skip and card fit in the window with no overlap or clipping.
- [ ] [spec] A12. Close button off during claw steps, on at the card. An error in the reveal leaves the window not busy.
- [ ] [spec] A13. No play-again button and no shop link on the reveal.
- [ ] [spec] A14. Every new sound goes through `Sfx.play`; each new id has a comment naming Pro Sound Effects or Daily Sounds.
- [ ] [ui] U1. Claw box 200 px (landscape), 280 px (portrait), 440 px (wide). Panel 594x288 on landscape, 864x528 on wide. Skip 161x44, bottom-right of the column.
- [ ] [ui] U2. The pile has 12 equal capsules, at most 220 instances. Capsule halves are clipped, not rotated. All art is `UI.make` frames, no PNG.
- [ ] [ui] U3. Storyboard times hold: move 0.6, drop 0.55, grab 0.3 (squash, BrickPop), lift 0.65 (capsule lights from 1.55 s), carry 0.35, crack 0.35 (0.12 s anticipation), pop 0.45 (Collect). Card at 3.25 s, Done armed at 3.75 s. Legendary ends at 5.35 s.
- [ ] [ui] U4. Every glyph is centred in its circle and no HUD widget leaves the grid (lesson 2026-11-25). The Claw! door keeps its 108x122 size and shared baseline.
- [ ] [ui] U5. Skip does not overlap the touch jump button (check `Config.ArcadeHud.Jump`).
Slice B, words and list
- [ ] [spec] B1. Names are "Basic Claw", "Epic Claw", "Super Epic Claw", "Season 1 Claw". Window title "Prize Claws" ("Claws" when narrow). No player-facing text says "wheel".
- [ ] [spec] B2. `Config.Doors.Words.spin` is "Claw!" with a drawn claw icon.
- [ ] [spec] B3. Every server refusal shows through `messageVariants`; no variant contains "wheel".
- [ ] [spec] B4. Each list cabinet shows claw art in its tier look, cost, prize chips, Play and "Prizes & odds". Odds content is unchanged. Landscape chips cannot show percent (no room); odds stays one tap away and percent shows on portrait and wide [ui].
- [ ] [spec] B5. While `Config.Season.Open` is false the season cabinet shows "Coming soon", a dim empty cabinet and the lock badge. Its odds list still opens.
- [ ] [spec] B6. Ids, costs and odds in `Config.Wheels`, `Net` remote names, `WheelService.luau` and `WheelRules.luau` do not change.
Slice C, the venue
- [ ] [spec] C1. Six claw cabinets in the six `Reserved_Claw` slots, two per tier look, fronts to the dais. The six benches go. Clearances (4 front, 4 back) hold.
- [ ] [spec] C2. Wheel disc, pointer, back plate, back ring and posts are gone. One hero claw on the dais with the `VenueWheel` tag (count 1). Four showcase pedestals keep their prizes.
- [ ] [spec] C3. All 7 claws have an enabled prompt "Play / Prize Claws". Firing each opens the Prize Claws list.
- [ ] [spec] C4. `VenueWheelSpin` makes the hero claw dip and lift a capsule with no name and no prize, at most once per `Config.VenueWheel.MinSeconds`, not under Reduced Motion. `VenueWheelWin` flashes it gold and shows the winner on the sign for `CelebrateSeconds`.
- [ ] [spec] C5. Sign "PRIZE CLAWS", plinth "ODDS SHOWN BEFORE EVERY PLAY", neon plates in the `prizeHall` look, colours from `VenuePalette`.
- [ ] [spec] C6. Prize Hall stays within `PartBudget`, `LightBudget`, `GuiBudget`.
- [ ] [spec] C7. The `Venue.ensure` step changes the venue on boot one and nothing on boot two. A venue backup JSON exists after the Studio stretch.
- [ ] [spec] C8. Regulars' wheel spots look at the dais and never stand on a cabinet front.

## Test plan
| Acceptance criterion | Layer | Test id or command | Evidence path | Status |
|---|---|---|---|---|
| A1 reveal order | L1 + L4 | `lune run tests/run clawreveal`; `playtest-rig` motion capture via `dev:Invoke("wheelresult","Epic","ClawCrab",false,0)` | `reports/<date>-claw-machine/reveal-epic.mp4` | todo |
| A2 no drop, slip, release step | L1 | `clawreveal` on `ClawReveal.timeline` | check output | todo |
| A3 colour and pet match result | L1 + L4 | `clawreveal` (`capsuleColor`); `wheelresult` per rarity | check output; 4 stills | todo |
| A4 non-Legendary 5.0 s or less | L1 | `clawreveal` (sums, factor 1) | check output | todo |
| A5 equal claw steps, Legendary 6.5 s or less | L1 | `clawreveal` | check output | todo |
| A6 Skip at 1.0 s, same card | L1 + L4 | `clawreveal` (skip state); Studio tap at 1.1 s | rect and text dump | todo |
| A7 Reduced Motion frame | L1 + L4 | `clawreveal` (reduced timeline); Studio with Reduced Motion on | still frame | todo |
| A8 flash 3 Hz or less, inside box | L1 | `clawreveal` (peaks per second, like `prizeshimmer`) | check output | todo |
| A9 duplicate refund line | L4 | `wheelresult` Rare duplicate, refund 15 | text dump | todo |
| A10 perk shortens claw steps only | L1 | `clawreveal` | check output | todo |
| A11, U1 three devices, no overlap | L1 + L4 | `wheellayout` audit with claw rects (`ClawLayout`); `measure-ui.luau` at 750x381, 1024x768, 1920x1080 | measure JSON | todo |
| A12 close button state, never stuck busy | L4 | Studio run with a forced error in the reveal | console and state dump | todo |
| A13 no play-again, no shop | L1 | `wheellayout` (reveal rect names) | check output | todo |
| A14 sound sources | L1 | `sfxsource` spec | check output | todo |
| U2, U3 pile, timings, drawing | L1 | `clawreveal`, `clawlayout` (`ClawTimeline`, `ClawLayout`) | check output | todo |
| U4, U5 centring, HUD grid, jump overlap | L4 | `measure-ui.luau` centre and rect dump of door, Skip, jump button | measure JSON | todo |
| B1 claw names, no "wheel" text | L1 + L4 | `clawwords` spec; `measure-ui` text scan of list, reveal, HUD, results | check output; text dump | todo |
| B2 HUD word and icon | L1 | `doorlayout`, `drawnicons` | check output | todo |
| B3 refusals mapped | L1 | `clawwords` | check output | todo |
| B4 cabinet shows cost, chips, odds | L1 + L4 | `wheel`, `wheellayout`; list capture at 3 sizes | captures | todo |
| B5 season Coming soon | L2 + L4 | `seasonwheel` scenario; list capture | check output; capture | todo |
| B6 server untouched | L1 | `wheel` spec unchanged; `git diff --stat` has no `WheelService`, `WheelRules`, `Net` | diff stat in the pack | todo |
| C1 six cabinets, clearances | L1 + L3 | `prizehall`, `venuelayout`; rehearsal | `reports/<date>-claw-machine/rehearsal.json` | todo |
| C2 hero claw, tag, pedestals | L1 + L3 | `prizehall`, `wheelshowcase`; rehearsal rows `wheel`, `wheel_client` | rehearsal JSON | todo |
| C3 7 prompts open the list | L3 | new rehearsal row `claws_prompts` | rehearsal JSON | todo |
| C4 dip, throttle, gold flash | L1 + L3 | `venuewheel`; Studio fires both events | console and stills | todo |
| C5 sign words and look | L1 + L3 | `zoneaesthetics`, `venuepalette`, `prizehall`; one hall screenshot | screenshot | todo |
| C6 budgets | L1 | `prizehall` | check output | todo |
| C7 ensure idempotent, backup | L3 | two boots, equal part count; `venue-backup.luau` fingerprint | backup JSON name | todo |
| C8 walker spots | L1 | `aislewalkplan` | check output | todo |
| Visual gate (UI lane) | L4 | mockup versus build compare images; reviewer contact sheet at 3 sizes | `docs/reviews/claw-machine-ui.md` | todo |
Economy simulator: not needed. No source, sink, price or odds change.

## Verdict
Needs decisions: the spec and the UI brief are complete and agree on all numbers, but 7 open questions need the PO, and the mockup was never rendered.
1. The server, prices and odds do not change. The card is client, Config text and venue build only, so Risk is normal.
2. The claw always grabs and lifts. The pile is neutral (all capsules equal), so it shows no false odds. No claw step is longer for a rare prize.
3. Build in three commits: A the reveal, B the words, C the venue. Ship A and B together. The venue wheel stays until C ships.

PO 5 answers (2026-11-30, PO decisions; the plan keeps server rules, prices and odds):
- Q1 door word "Claw!". Q2 neutral capsule pile (true shares, no coloured bait). Q3 generated shell with a hand-built claw. Q4 hero claw on the dais: yes.
- Q5 no new Net remote and no skip telemetry in this card (it stays Risk normal). Q6 stand-in sounds (BrickPop, Collect, LevelUp) from `Sfx`; no new clip.
- Q7 pity rule: not in this card; a Backlog card for Daniel later. Q8 no confirm step before a spend (the odds list shows before each play). Q9 fixed 864x528 window on 1920x1080.
- Build order: slice A (reveal) and B (words and list) first, then slice C (venue: 6 cabinets and the hero claw, idempotent `Venue.ensure`). T8 starts after T4 `pet-book` commits (both change `Menus.luau`). The builder renders the mockup first and compares the build to it.

## Daniel to approve
- [ ] Q1. HUD door word: "Claw!" (recommended) or "Prizes". Both agents recommend "Claw!".
- [ ] Q2. Capsule pile: neutral (recommended, fair) or coloured in true shares (needs policy review).
- [ ] Q3. World art: generated shell with hand-built claw (recommended) or all hand-built.
- [ ] Q4. Dais: hero claw (recommended) or showcase pedestals only.
- [ ] Q5. Skip-rate data: use the sampled telemetry with no `Net` change (recommended), or playtests only. A new remote makes the card Risk high.
- [ ] Q6. Sound: ship with Daily Sounds stand-ins (BrickPop, Collect, LevelUp) and a light-on chime, no motor whirr, unless a Pro Sound Effects clip is approved.
- [ ] Q7. Pity rule: none. Propose a separate card after launch.
- [ ] Q8. Should Play ask for a confirm before it spends tickets? Today it does not. Recommendation: no, keep one tap.
- [ ] Q9. Should the 864x528 window scale up on 1920x1080? Recommendation: keep it fixed, as the other windows.

## Conflicts for Daniel
Resolved in this pack (the builder follows the UI brief):
1. Spec says the card shows a pet. The ui-designer keeps the pet in the claw box and the card has text only, because a second pet duplicates the hero. Resolution: the UI brief wins. The spec criterion A1 is met by the pet in the box.
2. Epic pink equals `UI.Colors.Season` (Magenta). Resolution: Season 1 uses a thin cyan line with a violet shell.
3. Chrome and gold shells sit close to the Common grey and Legendary gold lights. Resolution: darker shells. The white core, halo and pips keep rarity readable.
4. The Legendary extra 1.6 s sits between crack and pop (UI brief). The spec was open on this. Resolution: between crack and pop.
5. `HoldSeconds` has no value for the reduced-motion frame. Resolution: 0.8 s.
Still open: none. The mockup was not rendered (the agent had no browser). The main session must render `docs/ui/claw-machine.html` at 750x381, 1024x768 and 1920x1080 and check for JS errors before Daniel sees it.

## Card spec
(game-designer output, `claw-machine`; the full criteria and test rows are in the sections above.)

**Summary.** The prize wheels become prize claws. In the menu a claw drops, grabs a capsule, lifts it, the capsule shows the rarity colour, cracks open, and the won pet pops out with confetti and a rarity flash. In the Prize Hall, six claw cabinets and one hero claw take the wheel's place. Server rules, prices, odds and pools do not change. The server decides the prize before the animation.

**Player goal and MDA.** Mechanic: spend earned tickets at a claw cabinet and watch one honest reveal of a pet the server already picked. Dynamic: save tickets toward a tier, play, see the pet hatch, show it off. The hero claw dips when anyone plays, with no name and no prize. Aesthetic: discovery and delight, with fellowship in the hall. Weakest need is relatedness, kept at today's level.

**Trend fit.** Cosmetics and pets rules (one mythic per pool, no variants, no trading) followed. Paid-random-items watch followed: odds show before each play. No new purchase surface, no urgency words, and "gacha" never shows to a player.

**Decisions.**
1. Three slices, three commits: A reveal (client), B words and list art (client and Config text), C venue (shared plan, venue server code, Studio stretch). Ship A and B together.
2. The server is not touched: `WheelService`, `WheelRules`, `Net`, `Config.Wheels` ids, costs and odds, `DuplicateRefunds`, `AnnounceRarities`. Remote names `SpinWheel`, `WheelResult`, `VenueWheelSpin`, `VenueWheelWin`, the `VenueWheel` tag, analytics names and module names stay internal, like `SpellVolley`.
3. The venue wheel is replaced by a hero claw on the same dais, keeping the `VenueWheel` tag and `PrizeCorner` model name. The four showcase pedestals stay.
4. Six cabinets in the `Reserved_Claw` slots, three tier looks (Basic chrome, Epic pink, Super Epic double gold and pink), two each. Benches go. No world cabinet for the season tier. Each prompt opens the Prize Claws list with its tier ringed.
5. The pile is neutral: all capsules look the same. Only the grabbed one lights in the rarity colour.
6. No near-miss: the claw goes straight down, closes, always lifts. No slip, drop, swing back or wobble.
7. Timing (`Config.ClawReveal`): move 0.6, drop 0.55, grab 0.3, lift 0.65, carry 0.35, crack 0.35, pop 0.45 = 3.25 s. Buttons arm after `RevealGuardSeconds` 0.5, so 3.75 s to a usable Done. Legendary adds 1.6 s after the capsule shows gold, total 5.35 s (limit 6.5). `fastReveal` (0.6) multiplies claw steps only.
8. Skip shows at 1.0 s and goes straight to the card. Skip never changes the result.
9. Reduced motion (`UI.reducedMotion()`): one still frame for `HoldSeconds`, then the card.
10. Flash safety: inside the claw box, at most 3 peaks a second, no full-screen white flash.
11. Duplicates: the capsule still opens; the card shows the refund line; never "lost".
12. Exit stays as today: Done and a back button to the list. No play-again, no shop link.
13. Words: every player-facing "Wheel" becomes "Claw" (names, "Prize Claws", back button "Claws", message variants, venue prompt "Play / Prize Claws", sign "PRIZE CLAWS", plinth "ODDS SHOWN BEFORE EVERY PLAY", HUD "Claw!"). The verb is Play. Server refusal sentences stay and are always mapped by `messageVariants`. The legacy `Menus.spin` toast path goes through the same map or is deleted if unused.
14. World art: generated cabinet shell plus hand-built moving claw, gantry and capsule pile. Publish meshes to the group (asset-owner risk).
15. Prize Hall look: `prizeHall` entry in `docs/venue-aesthetic-map.md`, `VenuePalette` colours only.
16. Venue change goes through an idempotent `Venue.ensure` step (the `addSnackDropCabinets` pattern), then a venue backup.

**Config.** New `Config.ClawReveal`: `MoveSeconds 0.6`, `DropSeconds 0.55`, `GrabSeconds 0.3`, `LiftSeconds 0.65`, `CarrySeconds 0.35`, `CrackSeconds 0.35`, `PopSeconds 0.45`, `LegendaryExtraSeconds 1.6`, `SkipAfterSeconds 1.0`, `MaxSeconds 5.0`, `LegendaryMaxSeconds 6.5`, `MaxFlashesPerSecond 3`, `FlashPulses {Common 1, Rare 1, Epic 2, Legendary 3}`, `PileCapsules 12`, `Sounds {Grab BrickPop, Crack BrickPop, Pop Collect, Legendary LevelUp}`. New `Config.VenueClaw`: `DipSeconds 2.4`, `DipDepth` (builder sets), `GoldPulses 3`. Text only: Wheels names, `Season.name` "Season 1 Claw", `Doors.Words.spin` "Claw!". Optional switch `Config.Venue.PrizeClaws = true`. `HoldSeconds` 0.8 (UI brief). Old wheel keys (`Pegs`, `WindUp*`, `SpinSeconds`, `QuietDegrees`, `EdgeDegrees`, `WedgeDegrees`, `ChipMinDegrees`, `VenueWheel.Turns/SpinSeconds/FaceDecal`) become unused. A later clean-up card removes them.

**Art requests.** generate_mesh: claw cabinet shell (about 5x5x9, three finishes, no text on marquee), hero claw (same family, 1.8x, 16 tall or less). Hand-built: gantry, three-prong claw head (open and closed), neutral capsule pile mesh. 2D (UI brief: all drawn in code): claw head, capsule halves, cabinet fronts, HUD claw icon. Audio: light-on chime or motor whirr (Pro Sound Effects, PO approves).

**Metrics.** M1 skip rate by play number (if over 60% after a player's 5th play, cut claw steps to about 2.5 s). M2 reveal errors, target 0. M3 where a Prize Claws open comes from (world prompt versus HUD door; under 10% from the world means cabinets do not read as playable). M4 `WheelPrize` events per ticket player per day against the previous 7 days (up more than 25% with flat earnings: review the reveal for pull).

**Ethics check.** All PASS: no loss framing, no grinding change, purchases separate from play, no pay-to-win, paid random items (odds before each play, no boosts, server decides before the animation, claw always grabs and lifts, neutral pile), positive social pressure (only Legendary announced), works for a 9-year-old with no Robux.

**How to test.** Pure module `src/shared/ClawReveal.luau` (`timeline`, `capsuleColor`, `flashPeaks`, `skipState`) plus `tests/specs/clawreveal.spec.luau` and `clawwords.spec.luau`; extend `wheellayout`, `doorlayout`, `drawnicons`, `prizehall`, `venuewheel`, `aislewalkplan`. The UI brief adds `ClawTimeline` and `ClawLayout` pure modules (same content, one set of modules: the builder merges `ClawReveal` and `ClawTimeline`). Studio stretch of 5 minutes or less: compare Studio with git first (`studio-hashes.luau`), run `dev:Invoke("wheelresult", ...)` for Common, Epic, Legendary and a Rare duplicate, capture with `playtest-rig`, tap Skip at 1.1 s, run once with Reduced Motion, `measure-ui.luau` at 3 sizes. Slice C: boot twice, rehearsal rows `wheel`, `wheel_client`, `claws_prompts`, fire both venue events, one hall screenshot, venue backup.

*Original request:* "... you to replace the spinning wheel with a claw machine. The spinning animation should be replaced with an animation of a claw grabbing a gacha ball with the won pet inside. Make the animation flashy, clean, and engagin."

Lessons applied: 2026-11-01 top-games bar; 2026-11-02 visible prizes and true shares, zone look; 2026-11-13 Skip never on Space; 2026-11-14 Studio versus git check; 2026-11-25 gate shots and centring.

## UI brief
Files: `docs/ui/claw-machine.md` and `docs/ui/claw-machine.html` (animated, with scrubber, tier, prize, device and reduced-motion switches; native-pixel shot with `#solo=reveal&dev=short&tier=epic&r=Epic&t=3.6`). Storyboard: move 0.6, drop 0.55, grab 0.3 (squash, BrickPop), lift 0.65 (capsule lights from 1.55 s), carry 0.35, crack 0.35 (0.12 s anticipation, flash, halves part), pop 0.45 (pet, ring, confetti, Collect), card at 3.25 s, Done armed at 3.75 s. Legendary adds 1.6 s of gold rays and inward sparks between crack and pop, ends at 5.35 s. Skip at 1.0 s. Reduced motion: one still frame for 0.8 s. Claw box 200 / 280 / 440 px. Drawn with `UI.make` frames only; glows are stacked discs, so the mockup's smooth glows differ from the build. Quality score 41 of 50 (nothing under 4), scored from code, not from a render.

## Economy check
No economy change. Prices, odds, refunds and pools are untouched; `economy-analyst` did not run.

## Proposed docs/design.md changes
- Overview, Pillar 3, Core loop: "wheel spin" becomes "claw play".
- "Prize wheels" section becomes "Prize claws (internally: wheels)": claw names, reveal order, neutral pile rule, no-near-miss rule, Skip, six cabinets plus hero claw. Ids, remotes, tags and Config keys keep "Wheel".
- Economy rules, Ethics line: remove the wheel's "interleaved wedges" exception. Add: the claw always grabs and lifts, claw steps have one length for every rarity, the pile never shows odds.
- Big wins: "flashes the venue wheel gold" becomes "flashes the hero claw gold".
- Hub world, Lobby row: remove "prize wheel" (it is in the Prize Hall).
- UI/UX, HUD: door "Spin!" becomes "Claw!".
- Arcade redesign: the reserved CLAW1 zone is now filled by the prize claws, sharing the wheels' pools.

## Trello description (paste-ready, under 15 lines)
T8 claw-machine (R-0074). Replace the prize wheels with prize claws. Lane UI, Risk normal.
Reveal: claw drops, grabs a capsule, lifts it, capsule lights in the rarity colour, cracks, pet pops with confetti. Under 5 s (Legendary 5.35 s). Skip at 1 s.
Server, prices and odds do not change. No near-miss. Neutral capsule pile. Odds list before every play.
Words: Wheel becomes Claw. Door "Claw!".
Slices: A reveal, B words and list, C venue (6 cabinets and a hero claw).
Accept: criteria A1-A14, B1-B6, C1-C8, U1-U5 in the pack.
Pack: docs/cards/claw-machine.md. UI: docs/ui/claw-machine.md and docs/ui/claw-machine.html.
