# Card spec: Fizz Float (working file for ui-designer and economy-analyst; the pack docs/cards/idea-robloxian-slingshot.md embeds it)
Source: game-designer, updated 2026-11-13. Requirement R-0027. Do not edit docs/design.md. Label: Economy (also UI, Tech/Data, Art, Launch).

**Summary.** Players tap to shake a cartoon soda can, pop off in a bubble, hold to float, steer left or right and land on snack plates worth points, with jelly pads as a second chance. A 1-seat side-on cabinet of three launches, about a minute, replayed on the server from a seed like Run and Escape. Three cabinets stand on the Sports Court's west wall across Door B's lane from the Basket Toss bank, each with a bank sign and a score board.

**Player goal and MDA.** Mechanic: tap to charge, hold one bubble for lift, steer on one axis, pick plates that pay once per run. Dynamic: a three-launch route plan and "one more go" at the top plate. Aesthetic: challenge first, silly delight second. Needs: competence strong (visible arc, score board); autonomy OK (which plate, how hard to shake); relatedness weak (side-by-side cabinets and boards; a "launch together" 1-4 seat follow-up only if metrics justify).

**Trend fit.** Follows the originality rule ("close copies of existing experiences are de-prioritised": drove the rewrite), the first-10-seconds and phone-first guidance (side-on view, one-axis steering) and design for no chat. Ignores return-day mechanics. Cited from the 2026-11-02 draft; not re-read in `docs/trends.md` today. Trends brief current (review by 2026-12-31).

**Design rules carried from the draft.** No slingshot, umbrella, trampoline, bullseye or concentric rings. One bubble per launch: releasing it pops it (removes the open/close lift exploit, no cooldown needed). Tap rate capped; the top plate needs well under full power. 3 launches, round 55 s or less. "Robloxian" survives only as the player's own avatar headshot in the bubble (plain mascot if the thumbnail fails); "Roblox" is not in the name. Jelly pads at most 2. Policy: no projectile, damage or creature target; failed landing is a soft fizz puff and comic bob (no thuds, no limp pose); no glass bottle, cork, foil or spraying-bottle pose (alcohol read); no stake, wheel or slot shape; nothing flashes over 3 per second; boards show top scores only.

**Originality verdict.** Vetted as the rewritten Fizz Float only (pitch: charge by alternate presses, slingshot, umbrella lift, four-way air steering, point targets, trampolines, shared rounds, avatar in same pose). Moved: theme, names, props, camera, control scheme, charge goal, scoring layout and rule, session structure, character presentation. Not moved: the abstract order charge, launch, lift, steer, land (a generic loop; someone who knows the source may see a family resemblance, hence D1). Distinct twists: one-way bubble, pays-once plates (route choice), overshoot as charge risk. The source's name never appears in game, code, assets or marketing. A design judgement against the repo rule, not legal advice. "Fizz Float" is a working name not yet checked on Roblox or app stores ("Fizz Hop" was avoided: a "Fizzy Hop" exists).

**Shape.** Cabinet, 1 seat, own Sim, seed replay (recommended, medium cost). A 1-4 seat rig on the Mountain Racers pattern is a follow-up. A real-avatar arena is not now: up to 24 physics-driven avatars cannot be replayed from a seed, the server cannot trust the positions, and it exceeds the venue's part and light budgets. `Config.MaxPlayers` is 24; this card does not deliver "everyone launches together".

**Placement (yaw convention: facing = (sin yaw, cos yaw)).** Basket Toss stands at x -31, z -98 to -77, yaw 60, facing east-north-east; from the court mouth looking west, and from in front of the Basket Toss cabinets, "left" is +z, so the open floor is north of the Door B aisle (x -40..24, z -63..-53; gate at x -40, z -58, width 12). What is there: two reserved BottleSplash holds at (-36,-44) and (-36,-34) (invisible markers), pockets `SC_Score` (-37,-6), `SC_Lounge` (-16,16), `SC_Bench` (6,-34), `SC_Snack` (-22,41); the floor x -30..10, z -50..-22 is empty. Proposal: a wall bank on the west wall, leaving the open floor free to walk.

| Station | x | z | yaw | Footprint (w5, back 2, front 7) | Seat1 |
|---|---|---|---|---|---|
| FizzFloat_1 | -37.5 | -46.5 | 90 | x -39.5..-30.5, z -49..-44 | (-32.3, -46.5) |
| FizzFloat_2 | -37.5 | -37.5 | 90 | z -40..-35 | (-32.3, -37.5) |
| FizzFloat_3 | -37.5 | -28.5 | 90 | z -31..-26 | (-32.3, -28.5) |

Fit checks: pitch 9 (as the Snake wall bank); back 2.5 off the x -40 wall (as Escape Alley); Door B gate edge z -52, so 3 studs clearance (aisle edge z -53: 4); FizzFloat_3 is 17 from the `SC_Score` pocket, over 20 from Basket Toss_3, 60 from the Loop's west leg (x 16..32); DoorClearance 8.5 applies to the sign only. Zone `sportsCourt` (cyan grade); the new `GameColors` token is `Magenta` so neighbours differ. Displaced: the two BottleSplash holds sit on this wall; recommended keep one at (-37.5, -19.5), yaw 90 (z -22..-17, 4 clear of FizzFloat_3), reserved count 28 to 27 in `venuelayout.spec` and `arcadefloor.spec`. Only other open floor: x -28..8 east of the bank (no wall, backs would face the loop; rejected). Three distinct looks via `VenueKit.variantFor` with `KIT_SHIFT.FizzFloat = 0`: CabinetUpright, CabinetUpright_pastel, CabinetB for n = 1 to 3 ("Fighter" skipped: does not suit a soda theme). R-0026 (Show Lounge removal) borders this wall: if its wall moves, re-check the bank's back.

**How the stations reach the SAVED place.** `Config.Venue.Layout` is "redesign" (live since the VR9 cutover); `Venue.ensure()` returns early for it, so `addSnackDropCabinets`-style steps never run (the CLAUDE.md line is stale for this layout). `VenueV2.buildStation` is local and errors on a game it has no shell for; `CABINET_GAMES` there must gain `FizzFloat`. Recommended: export `VenueV2.addStation(root, slot)` (idempotent by name, tags `GameStation`), plus one Edit-mode Studio script `scripts/studio/add-fizzfloat-bank.luau` in the style of `arcade-floor.luau` that runs `VenueKit.dress`, the seat skin and the bank sign and removes the BottleSplash marker (`DressStations` is false in Config, so a runtime build would give grey boxes). Then export `Workspace.Venue` to `backups/`, check the fingerprint; Daniel saves the place. Counts: `tests/adapters/contract.json` 59 to 62 with `"FizzFloat": 3`; `venuelayout.spec` lines ~435-436 and the `expected`/`original` tables (FizzFloat 3); rehearsal `stations_register` floor 59 to 62; `FurniturePlan` seats 69 to 72. Do not add the stations to the layout before `Config.GameNames.FizzFloat` exists (the layout spec requires a game for every station).

**Cap options.**
| Option | What | Ceiling | Verdict |
|---|---|---|---|
| (a) own cap 20 | `payFizzFloat`, new `fizzFloat` field in `ProfileSchema` | 110 a day | Recommended |
| (b) share the `basketToss` record | no schema change; the Basket Toss limit note names the wrong game | 90 | Confusing; still edits `TicketService` |
| (c) wait for `ArcadeDailyCap` | unbuilt (no hit in `src`, verified); AR1/AR2 still planned | 90 | Delays R-0027 |

A defaulted `ProfileSchema` field needs no version bump (per the file header). `economy.spec` prints the solo total but does not enforce it: extend `ASSUMPTIONS`, `capFor`, `basePayout`, `soloDailyCapTotal` and assert the ceiling.

**Build cost: medium.** Reuse `StationService` seats, `matchSeed`, results, Play Again, quest hook; `MatchInput`/`MatchState` (no new remote); `SeedMix`, `{tick, bits}` intake, the `Sim.replay` pattern; `GameShell`, UI kit, `Sfx`, `HowToPlay`; `PayoutRules`, `BoardService`, Analytics `play` key; cabinet shells in `VenueKit`. New: `Sim/FizzFloat.luau` (tick-based flight, plates, score, replay), server module (about 90 lines, copy `RunEscape`), client screen (Basket Toss's is 630 lines), `payFizzFloat`, a `fizzFloat` cap record, a Config table, registration in about 10 files, specs and an L2 scenario. Anti-exploit: the client sends timed inputs only, never position, charge, landing or score; the server drops bad, out-of-order or future events, caps event count, replays up to elapsed time; tap counting and rate cap live in the Sim. Known remaining risk: the seed reaches the client so a cheater could compute perfect inputs; payout is bounded by the score ceiling and cap as in every solo game; only boards could be polluted.

**Timing.** FF-1 the game through the kit (Risk high). FF-2 the venue bank, sign, board and backup; it ships after FF-1's approval and economy sign-off.

**UI brief (designer).** New game screen, not the HUD. Goal: the player sees where they could land and feels their charge and float. Information: charge level against the arc it would give, bubble left, plate values, which plates are used, launch number, run score, results with a per-launch breakdown. Actions: tap to shake, hold to float, steer left or right, leave. A first launch teaches by doing; no instruction panel; no flight timer pressure unless testing shows it is needed.

**Art requests.** Retro sheet `rfizz` (8+ sprites: can, bubble, plate x3, jelly pad, counter, burst). Three cabinet looks from the existing pool with one marquee name. A bank sign with a new shape ("bubble", `ArcadeSignPlan.Shapes` 7 to 8, so `arcadedress.spec` lines ~32-35 and ~115 change) and a pixel icon ("can"), Magenta accent, at (-39, 16, -37.5), width 24, yaw 90. Sounds from existing `Sfx` names (fizz, pop, boing, chime). An `AttractPlan` loop.

**Config (all provisional until the economy run).**
```lua
Config.GameNames.FizzFloat = "Fizz Float"
Config.SeatsRequired.FizzFloat = 1
Config.Payouts.FizzFloat = { pointsPerTicket = 8, dailyCap = 20 }
Config.BestScores.Games += "FizzFloat"; Config.BestScores.Units.FizzFloat = "points"
Config.FizzFloat = { Launches = 3, IntroSeconds = 3, ShakeSeconds = 3, StopGapSeconds = 0.7, FlightMaxSeconds = 12, ScoreSeconds = 1.5,
	PowerPerTap = 0.05, MaxTapsPerSecond = 7, BubbleSeconds = 1.6, BounceBubbleSeconds = 0.6, MaxBounces = 2,
	PlateValues = { 5, 5, 10, 20, 30, 50 }, FullTableBonus = 10, MaxEvents = 600, TickRate = 60 } -- plus world, gravity, lift, drag, steer
VenuePalette.GameColors.FizzFloat = "Magenta"
ProfileSchema.fizzFloat = { t = 0, earned = 0 } -- type line and default
```
Also `Config.Quests.Arcade`, `FurniturePlan.CabinetGames`, `ArcadeLayout.Games`, `GameLayout`, `AttractPlan`.

**Metrics.** Second-run rate at the cabinets (well below Basket Toss: the loop is not landing, do not build the follow-up); share of first runs scoring 0 (over 25%: widen low plates) and top-plate hit rate; tap rate in Sim replays; share at the cap and `PayoutLimited` count (pinned early: raise `pointsPerTicket`); seats taken at the bank versus Basket Toss.

**Ethics check.** No loss-framed pressure: pass. No grinding, the cap stays: pass. Purchases separate from play: pass. No pay-to-win (Sim reads only seed and inputs): pass. No paid random items: pass. Social pressure positive, top scores only: pass. Works for a 9-year-old with no Robux: pass. Reward fixed by skill; the cap raises the solo ceiling by 20, which the economy-analyst must sign off.

**Acceptance criteria:** see the pack docs/cards/idea-robloxian-slingshot.md (the working base keeps the draft's list: determinism over 200 seeds, bot reaches every plate at 4 taps a second, tap cap, one bubble per launch, MaxBounces, pays-once plates, 110 point maximum, round ends within IntroSeconds + 3 launches + 1 s, malformed input harmless, tickets only from the replayed score, 20 a day cap, perks do not change score, three devices, 4 of 5 testers land on a plate, no purchases on screens).
