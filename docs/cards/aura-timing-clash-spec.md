# Card spec (game-designer, verbatim): Aura battle Timing Clash
Pack: `docs/cards/aura-timing-clash.md`. Where the pack's Conflicts section differs (perk display on the raw score, lock lamp timing, passive up to 120), the pack wins.

## Replace rock-paper-scissors aura battles with the Timing Clash
Label: Rewards

Requirement: **R-0043** (clarified 2026-11-12; folds in **R-0025**). Lane game-design, Risk high (AuraService, AuraLedger, MogService payout path). Trends brief: header `Review again by 2026-12-31`, not past.

**Summary** — An aura battle becomes a best-of-3 **Timing Clash** of about 20 s. In each round a marker sweeps across a bar and both players tap STOP as near the centre as they can. The closer stop wins the round, so skill decides the match instead of a hidden rock-paper-scissors guess. Cosmetics are the payoff: every equipped emote, hat, back item and pet adds its own entrance, finisher and crowd reaction, and wearing a full themed set earns a little more aura per battle, always inside today's caps. None of this changes who wins.

**Player goal & MDA**
- Mechanic: watch one sweeping marker and tap once per round; the closer stop wins; 2 round wins take the match.
- Dynamic: rounds get faster (1.0, 0.85, 0.75 s per sweep). A perfect stop gets a big flex from your gear. Friends rematch to beat a near miss, and players chase a full themed outfit.
- Aesthetic: challenge, expression (cosmetics as spectacle), fellowship (rematch, watchable tournaments).
- Needs: competence strong; autonomy OK (the Battle menu lists flourish slots and set progress); relatedness OK (the loser's gear still gets its entrance, a "Perfect" badge for the loser too).

**Trend fit** — Follows `docs/trends/game-designer.md`: "Keep every new mog or duel idea skill-based, opt-in and free of looks-rating". Same challenge, accept and Battles-off flow. Nobody rates outfits; the crowd reacts to gear variety and perfect stops. A battle needs one tap and callouts are presets. Sets carry no "limited" labels, no trading, no merging, and themes are spread out (no robot, dinosaur or hover theme). Trend that changed the spec: "skill-based, free of looks-rating" produced D1: the perfect-window perk is presentation-only by default.

---

### Decisions

#### 1. Rules (pure module `src/shared/ClashRules.luau`, shared so the client draws the same meter the server scores)

- **Meter.** Normalised position `x` in [-1, 1], centre 0. A **triangle wave** (linear ping-pong, constant speed) starting at x = -1 moving right at sweep start time `S`. `H` is the half-period (one end-to-end pass), speed `2/H` half-bars per second.
  - Rounds 1, 2 and 3+ use `H = 1.0`, `0.85`, `0.75` s (`Config.AuraClash.HalfPeriods`).
  - First centre crossing at `S + H/2`. The stop window runs from `S` for `StopWindowSeconds = 3.0`.
- **Score.** `off = round(|x(stop)| * 100)`, integer 0 to 100, lower is better. A missing stop scores `100`.
- **Windows** (points off): **Perfect** `off <= PerfectWindow = 3` (about 15 ms at round 1 speed; an average player, timing SD about 55 ms, hits it about 24 percent of rounds 1 and 18 percent of round 3). **Centre band** `off <= 15` drawn as the gold band, display only.
- **Round winner.** Lower `off` wins. **Exact tie** (same integer, or both missed) is a **wash**: no point, round replayed at the same speed index (about 5.6 percent of rounds between two average players).
- **Replay cap.** At most `MaxRounds = 5` rounds including washes; then the leader wins, level is a draw.
- **What a perfect does.** A bigger flex only: perfect sign, pet reaction, crowd or ring roar on the reveal. **No aura, no point, no tiebreak.** Two perfects are still compared by `off`.
- **Simultaneous, hidden stops.** Both stop independently in the same window against the same meter phase. The opponent sees only that the other has **locked**, never where. Both stops are revealed together.
- **Round and match length.**

  | Beat | Seconds |
  |---|---|
  | Get-ready | 0.8 |
  | Sweep until both stopped (early close 0.4 s after the second stop), at most 3.0 | ~1.6 typical |
  | Reveal (both markers, closer glows, round-win flourish `MoveSeconds` 1.5) | 1.6 |
  | Back to ready | 0.6 |

  About 4.6 s a round; best of 3 averages 2.5 rounds, about 11.5 s, plus intro 1.5, winner moment 2.5 and cannon 1.8: **about 17 to 20 s**. The first full intro of the session adds about 5 s. Ceiling: 5 rounds with no early close about 30 s plus full intro and end about 40 s, under `CeilingSeconds = 53`; `mogtimeline.spec` recomputes it.

#### 2. Server authority

- **Remote.** `MogPick` already exists; no new remote. Payload `MogPick:FireServer(round)`, a single integer. Net.luau gets a comment change only. Extra arguments are ignored. A client never sends a time, position or score.
- **Schedule.** At round open the server fixes `S = now + GetReady` on its own clock and sends `{ kind = "round", round, sweepAt = stamp(S), halfPeriod = H, closesAt = stamp(S + StopWindow) }` on `MogState` (and `MogShow` in tournaments). The client draws `x(workspace:GetServerTimeNow() - sweepAt)`. The phase comes only from the server start time.
- **Judging a stop.** `stopTime = serverReceive - comp`, `comp = clamp(player:GetNetworkPing() / 2, 0, MaxCompensationSeconds = 0.12)`, sampled at round open and held for the round.
  - Why compensate: a player on 100 ms round trip lands 50 ms late, 10 points off at round 1 speed, three times the perfect window.
  - Why server-measured half-RTT and not a client time: any client-reported time lets a cheater claim the exact centre crossing. A server-measured latency cannot be forged into a better stop; inflating your own ping only shifts an offset you must aim through, clamped at 0.12 s.
  - Residual unfairness: jitter 10 to 30 ms (2 to 6 points), the same for everyone, smaller than the skill gap between levels.
  - Studio check: confirm server-side `Player:GetNetworkPing()` returns the round trip in seconds (the Lune fake returns 0.05).
- **Inputs** (`ClashRules.stop(id, serverNow, comp)` returns ok or a reason):

  | Case | Server rule | Player sees |
  |---|---|---|
  | Early: `stopTime < S` | Rejected `TooEarly`, not spent (button disabled until `sweepAt`) | nothing |
  | Late: `stopTime > S + StopWindow` | Rejected `TooLate`; scores 100 at resolve | "Missed" |
  | Duplicate | Ignored `Already`; first stands | nothing |
  | Wrong round | Rejected `NoRound` (today's `read ~= readsPlayed + 1` pattern) | nothing |
  | Missing | Scores 100 | "Missed" |
  | Both missing | Wash, replayed inside MaxRounds | "Again!" |
  | Bad types (non-integer, NaN, table) | Dropped before the rules | nothing |
  | Throttle | `flow:allow(id, "stop", StopGapSeconds = 0.1)` | nothing |

- **Anti-exploit review.**
  - Autoclicker spam: useless, only the first in-window stop counts.
  - Macro or screen-reading bot: can hit perfects, as in any timing game. Controls: daily caps (100 battle, 200 combined); casual takes friends-only, 50 a take, 3 a day; tournaments never transfer; telemetry `AuraClashRound {off, perfect, comp}` with a flag for `perfect rate > 80% over 30 rounds`, reviewed by Daniel, **no automatic penalty**.
  - Replay of an old packet: stopped by the round number.
  - Forged time: impossible, the payload has no time field. A spec fails if `ClashRules.stop` or the handler reads any client-supplied number other than `round`.
  - Speed hack or clock skew: the client clock only draws the picture.
  - Leaving to dodge a loss: a forfeit as today, no base aura, no take, no cannon.

#### 3. NPC regulars at set skill levels (no cheating, no peeking)

- At round open, before any human input, the NPC commits a stop from a seeded RNG (`seed = match seed, round, npc id`): picks a centre crossing (1st 70 percent, 2nd 30 percent), adds error `e ~ Normal(bias, sd)` seconds, or misses with probability `miss`. Scored by the same `ClashRules` function with `comp = 0`. It never sees the player's stop. `RegularRules.choose` is replaced by `RegularRules.stopPlan(level, round, rng)`.
- **Levels** (`Config.AuraClash.Levels`, mean off at round 1 speed):

  | Level | sd (ms) | bias (ms) | miss | ~mean off | ~round win vs average human (sd 55) |
  |---|---|---|---|---|---|
  | Rookie | 85 | +15 (a bit late) | 4% | 14 | 35% |
  | Regular | 55 | 0 | 2% | 9 | 50% |
  | Sharp | 38 | 0 | 1% | 6 | 61% |
  | Ace | 26 | 0 | 0.5% | 4 | 72% |

- **Per regular** (`Regulars.luau`: `level` and `bias` replace `habit` and `signatureOn`; `tell` lines rewritten):

  | Regular | Level | Tell |
  |---|---|---|
  | Pixel Pete (tutorial, -101) | Rookie | "Takes his time." |
  | Ticket Tess (-103) | Rookie | "Stops a little late." |
  | Joystick Jo (-102) | Regular (bias -20, early) | "Quick on the button." |
  | Retro Rae (-105) | Regular | "Steady." |
  | Bonus Benny (-106) | Sharp | "Hard to beat." |
  | Combo Carl (-104) | Ace | "The one to beat." |
  | Extras -201 to -218 | by position: Rookie, Regular, Rookie | "Just here to play." |

- **Tournament fill** (`Config.AuraClash.TournamentFill`; Ace never fills a bracket seat):

  | Humans signed up | NPC seats | Levels used |
  |---|---|---|
  | 1 | 3 | the human's semi: Regular; other semi: Regular vs Sharp |
  | 2 | 2 | Regular, Sharp |
  | 3 | 1 | Sharp |
  | 4 | 0 | none |

  NPC vs NPC semis: `TournamentRules.simulate` becomes a seeded clash between the two levels.

#### 4. Cosmetics: look, payoff and the capped perk

**Presentation table** (pure data, `src/shared/ClashShowcase.luau`; the client builds the effect, the server never reads it):

| Kind (slot) | Moment | Common | Rare | Epic | Legendary |
|---|---|---|---|---|---|
| Back item | Entrance | spotlight on the back item | + theme sparkle (CosmeticFx Rare cap 3/s) | + flare (wings spread or cape sweep, scale 1.0 to 1.15 and back) | + neon floor ring burst under the mark |
| Pet | Entrance | hops in beside you | hop + short trail | its trick (existing Twirl or Nuzzle) | runs one lap round you |
| Hat | Entrance (name plaque) | hat glint | glint + rarity-colour plaque edge | rarity frame on the plaque | gold frame + small crown pop |
| Emote, flourish slots (saved keys `Aura`, `Disrespect`, `Goofy` = round 1, 2, 3 win) | Round-win finisher | the emote (free default if empty) | + sparkle burst | + rarity-colour confetti | + spotlight sweep |
| Emote, `Signature` slot | Match finisher (before the cannon) | the emote (free default) | + sparkle | + confetti | + spotlight and a confetti-trail colour on the cannon double |
| Variety (filled kinds 0 to 4) | Crowd reaction on a round win (tournament: arena fans; private ring: no people, the neon rim pulses) | 0-1: clap | 2: cheer | 3: cheer + sign wave | 4: roar + flash pops |
| Highest worn rarity | Crowd colour | glowsticks take the rarity colour | | | |
| Perfect stop (anyone) | Reveal | "Perfect" sign + worn pet reacts + crowd or rim roar, same for every player | | | |
| Worn complete set | Entrance | the set's name sign and theme trim on your mark; same size for every set | | | |
| Cannon | Match end | kept: the loser's stunt double (MaxClones 6, confetti at the cap); the winner's Back rarity colours the confetti | | | |

- **Fairness of presentation:** every effect fits fixed-length beats (intro close-ups 1.4 s, `MoveSeconds` 1.5, winner moment 2.5); richer gear never lengthens a beat or changes the opponent's camera. Nothing plays during the sweep (effects dim on both screens). CosmeticFx caps, the 3 Hz flash limit, Calm and Off camera modes and reduced motion apply. A private ring has no crowd.
- **Arena crowd mix:** unchanged; `crowd.spec` keeps the 35 percent split and even skin tones; fans stay within 3 degrees of the stage-mark midpoint; reactions animate in place.

**Themed sets: no set data exists today** (no set, theme or collection field in `Catalog.luau` or any shared module). Proposal: new `src/shared/CosmeticSets.luau`. Shape `{ id, name, hats = {ids}, backs = {ids}, pets = {ids} }`.
- **Complete means worn** (D3): one Hat, one Back and one Pet from the same set. The Customize card shows "2/3".
- Rules: only Common and Rare items; at least 2 options per slot once the catalog grows (today some have 1); no item in two sets; no theme over 3 of 10; no "limited" words; no Epic or Legendary required.
- **Starter table** (ids checked against the Catalog; the builder re-checks `season == nil` and the ticket-wheel pool):

  | Set | Hat | Back | Pet |
  |---|---|---|---|
  | Snack Attack | PizzaSliceHat, SnackBarCap | GiantPretzel, PopcornPack | SnackPanda, PopcornBee |
  | Coffee Break | EspressoBeanie | GiantCoffeeCup | BobaFrog |
  | Ticket Rush | PixelHeadband | TicketRollPack, TokenSack | TicketMouse |
  | Retro Tunes | CatEarHeadset | Boombox, RetroCassette | PulseWolf |
  | Space Trip | AstroBubbleHelmet | StarryCape | SpaceCorgi, CandyUfo |
  | Beach Day | SunVisor | PoolFloatRing | BathDuck |
  | Cosy Nap | SnowBeanie | BlanketCape | SleepySloth, CloudPuff |
  | Pinball Party | NeonTopHat | PinballPack | PinballHedgehog |

**Set bonus** (`AuraRules.setBonusMilli(base, wornSetComplete)`):
- Wearing a complete set when a casual battle ends adds `SetBonus = 0.25` of that battle's base, **after the repeat factor** (0 stays 0): +2.5 for a win, +0.75 for a draw, +0.5 for a finished loss.
- Never on tournament placings (fixed 25/15/10) or a forfeit.
- **Where it goes (D2):** the **passive ledger** (milli-aura, never taken, never on the hall of fame, never the floor), while it **counts against the battle daily cap (100)**. Battle-earned aura a day stays at most 100; combined ceiling 200; tournament sub-cap 60 unaffected.
- Gradient: flat for every set, sets hold only Common and Rare, so the Legendary/Common ratio is 1.0 and the 2.2x passive gradient (PA-3.6) is untouched.
- One worn set at a time.

**Perk: the perfect window** (`Config.AuraClash.Perk`, **`PerksLive = false`**):
- `widen = PerkCap * meanRank / 3`, `PerkCap = 0.05` (relative), rank from the worn Hat, Back, Pet: Common 0, Rare 1, Epic 2, Legendary 3. An all-Legendary outfit moves the perfect window from 3.00 to 3.15.
- **D1 (recommended A):** the perk changes only what counts as "Perfect" for the flex (sign, pet reaction, roar). Rounds are decided by raw `off`, so the perk cannot change a result. A top-skill player with no cosmetics beats an average all-Legendary player about 81 percent of matches; the spec still runs 10,000 seeded matches.
- **B (not recommended):** a perfect counts as `off = 0`. A paid-random item can then change a duel; fails "No pay-to-win"; conflicts with `docs/design.md` lines 82 and 108 and `Config.Perks.NeverContexts` (`mog`, `tournament`).
- The perk is not a `Config.Perks` kind.
- **Gate:** the flag stays false until `docs/review-policy-aura.md` has a signed re-review covering the perk, the set-bonus disclosure (PA-3 footnote "Wearing a matching set adds a little battle aura"), and that no paid-random input feeds the battle ledger.

#### 5. Retire rock-paper-scissors (P8, after the new path is live)

| File | What goes |
|---|---|
| `MogRules.luau` | the RPS match (`commit`, `resolve`, `lowerErrorWins`, signature-clash logic); `canSpawnClone` moves to `ClashRules`, file deleted |
| `MogFlow.luau` | `readLines` RPS callouts and `flourishWinner` |
| `MogMoves.luau` | `beats`, `Order` as a cycle, `isMove` as a pick check, RPS callouts |
| `RegularRules.luau` | `choose` and `counterOf` |
| `Regulars.luau` | `habit` and `signatureOn` |
| `MogStage` | the three pick pedestals and signature star (Rematch and Done pedestals stay) |
| `client/Mog.luau` | the legacy tournament pick panel |
| `Config.MogCutscene` | `LegacyPanelForStage` |
| `Config.Mog` | `PickSeconds`, `PickGraceSeconds`, `KeyPoseSeconds` |
| tests | RPS cases in `mogrules.spec` and `regulars.spec`, rewritten |

**Stays:** MogFlow challenge rules (friends, block, Battles off, cooldowns, rate limits, report); AuraRooms, stand-ins, warp, way home; MogTimeline intro, end, rematch and skip votes; the cannon and clone cap; AuraService and AuraLedger (take, floor, caps, titles, tags); the `MogShow` spectator path; the remotes (comments only).

**Saved keys unchanged:** `profile.mogSlots` keys `Aura`, `Disrespect`, `Goofy`, `Signature` (labelled "Round 1/2/3 flourish" and "Finisher"); `Catalog.moveFamily` stays as data but no longer restricts a slot (`fitsSlot` loosens, saved equips stay valid); `flex`, the passive ledger, `auraBest`, `auraBestBattle`, `auraPairs`, `auraLost`, `auraTourneyToday`; `ProfileSchema` VERSION unchanged. Player-facing name "aura battle"; ids, remotes, tags and Config keys keep "mog" and "Aura".

**Transition:** `Config.AuraClash.Enabled` (false until P6 and P7 land). While false the server runs today's RPS loop. P8 deletes RPS and the switch.

#### 6. Build phases (one commit each)

| # | Phase | Files | Model / review |
|---|---|---|---|
| P1 | Rules and spec | new `ClashRules.luau` (meter `x(t)`, `off`, stop validation, round resolve, washes, MaxRounds, perfect, `canSpawnClone`), `Config.AuraClash`, new `clashrules.spec` | Sonnet |
| P2 | Server flow and remote | `MogService.luau` (round loop behind `Enabled`, `onPick` to stop handler, ping sample, `round`/`stopped`/`opponentStopped`/`roundResult` messages), `MogTimeline.luau`, `Net.luau` (comment), new `clash.scenario`, updated `mog.scenario`, `aura.scenario`, `aurarooms.scenario` | Opus + Opus code review |
| P3 | NPC levels | `Regulars`, `RegularRules` (`stopPlan`), `TournamentRules` (`simulate`), `MogService.runNpc`, specs `regulars`, `tournamentrules`, new `clashnpc.spec` | Sonnet |
| P4 | Presentation data | new `ClashShowcase.luau`, `clashshowcase.spec` | Sonnet |
| P5 | Sets, set bonus, perk flag | new `CosmeticSets.luau`, `AuraRules.luau` (`setBonusMilli`, `perfectWiden`), `AuraLedger.luau`, `AuraService.luau` (worn-set lookup in `settlePlayers`/`settleRegular`), `Config.AuraClash`; specs `cosmeticsets`, `aurarules`, `auraledger`; economy run | Opus + Opus review + economy-analyst |
| P6 | Client screen | ui brief `docs/ui/aura-timing-clash.md`; new `ClashMeter.luau`; `MogCutscene.luau`; `Mog.luau` (menu: flourish slots, set progress) | Sonnet, ui-reviewer, L4 |
| P7 | Cutscene staging | `MogCutscene`, `MogShots`, `MogStage` (end pedestals only), arena crowd reaction hook; rehearsal rows | Sonnet, playtester |
| G | Policy gate | `docs/review-policy-aura.md` re-review section; Daniel signs | blocks `PerksLive = true` and publish |
| P8 | Retire RPS | the deletions in section 5; `Enabled` removed; `auranames.spec` word scan | Opus review of the whole MogService diff |

Claims: `.agent-claims.json` listed no active claims (read 2026-11-12). Not run: `agent-claims.py status`, `git log` (no shell). Uncommitted edits in `scripts/studio/*` and `docs/reviews/wheel-engaging-code.md` are not build files of this card; P7 touches `tests/adapters/rehearsal.luau`, check it is unclaimed. Verified against `src/`: no `ClashRules`, `CosmeticSets` or `ClashShowcase`; RPS live in `MogRules.luau` and `RegularRules.choose`; tournaments still use the legacy pick panel (`LegacyPanelForStage = true`).

#### 7. Proposed `docs/design.md` changes (not made)
- Line 109 (Loop): "An aura battle is a best-of-3 Timing Clash: both players stop a sweeping meter as close to the centre as they can; the closer stop wins the round (exact ties replayed, at most 5 rounds). Equipped emotes, hats, back items and pets give the entrance, finishers and crowd reaction; a worn themed set adds a little battle aura inside the caps."
- Line 108: add "A cosmetic may change how a stop is celebrated, never how it is scored."
- Lines 112 (MG1) and 113 (cutscene): pedestal picks become one Stop button over a sweeping meter (end pedestals Rematch and Done stay); seeded-draw tie-break becomes "exact ties are replayed".
- New economy bullet: the set bonus (25 percent of base, passive ledger, counted on the battle cap, Common and Rare sets only).

**Open questions for Daniel:** D1 perk effect (A recommended: presentation only), D2 where the set bonus lands (A recommended: passive ledger counted on the battle cap), D3 what completing a set means (A recommended: wearing one Hat, Back and Pet, no stacking). Detail in the pack.

### Acceptance criteria (R-0043 criterion number in brackets)
AC1 to AC16 are listed in the pack with their tags and test rows; wording is unchanged from the designer's list.

### Art requests
Meter bar frame and marker in the shared arcade game style (`docs/ui/arcade-game-style.md`), code-drawn, no new asset. "Perfect" world sign reuses the MogSigns callout plate. Eight set name signs on the existing sign plate. Crowd reaction animations (clap, cheer, sign wave, roar), Claude-made, for CrowdFanA and CrowdFanB. Back-item flare and pet lap are code tweens.

### Config (new `Config.AuraClash`; nothing existing changes until P8)

| Key | Default | Meaning |
|---|---|---|
| `Enabled` | `false` | Timing Clash replaces RPS (true from P7; removed in P8) |
| `RoundsToWin` | `2` | best of 3 |
| `MaxRounds` | `5` | washes included |
| `HalfPeriods` | `{ 1.0, 0.85, 0.75 }` | seconds per pass for rounds 1, 2, 3+ |
| `GetReadySeconds` | `0.8` | round open to sweep start |
| `StopWindowSeconds` | `3.0` | sweep start to window close |
| `EarlyCloseSeconds` | `0.4` | reuse `Config.MogCutscene.EarlyCloseSeconds` |
| `RevealSeconds` | `1.6` | round result beat |
| `BackToReadySeconds` | `0.6` | |
| `MissedOff` | `100` | score of a missing or late stop |
| `PerfectWindow` | `3` | points off that count as Perfect (flex only) |
| `CentreBand` | `15` | gold band (display only) |
| `MaxCompensationSeconds` | `0.12` | most latency compensation |
| `StopGapSeconds` | `0.1` | remote throttle |
| `Levels` | Rookie {sd 0.085, bias 0.015, miss 0.04}, Regular {0.055, 0, 0.02}, Sharp {0.038, 0, 0.01}, Ace {0.026, 0, 0.005} | NPC error in seconds |
| `CrossingWeights` | `{ 0.7, 0.3 }` | NPC crossing choice |
| `TournamentFill` | `{ [1] = {"Regular","Regular","Sharp"}, [2] = {"Regular","Sharp"}, [3] = {"Sharp"} }` | Ace never |
| `SetBonus` | `0.25` | share of base for a worn complete set |
| `Perk.PerksLive` | `false` | true only after the signed policy section |
| `Perk.PerkCap` | `0.05` | most the perfect window widens (relative) |
| `Perk.RarityRank` | `{ Common = 0, Rare = 1, Epic = 2, Legendary = 3 }` | mean / 3 x cap |
| `FlagPerfectRate` | `0.8` | telemetry review flag, no auto penalty |
| `FlagRounds` | `30` | |

Added by the pack after the economy check: `SetBonusCountsOnBattleCap`, `Perk.ScoresOutcome = false`, `Perk.DisplayCompare = "raw"`. Retired in P8: `Config.Mog.PickSeconds`, `PickGraceSeconds`, `KeyPoseSeconds`, `Config.MogCutscene.LegacyPanelForStage`, `ClashSeconds`, `SuspenseSeconds`.

### Metrics
- Rematch rate after a casual battle (baseline vs clash): target up; if not, tune speeds or add round variety.
- Round `off` distribution and perfect rate by level: if the average human perfect rate is under 10 or over 35 percent, retune `PerfectWindow` or `HalfPeriods`.
- Human win rate against each NPC level: under 25 percent against Sharp or over 85 percent against Regular means retune `Levels`.
- Share of battles in a complete set and days to a first set, non-payers vs payers: if non-payers take over 2x as long, add set options per slot, never a Robux path.

### Ethics check
| Line | Verdict | Note |
|---|---|---|
| No loss-framed pressure | Pass | no streaks, no item timers; loser sees "You kept N", never red |
| No grinding to exhaustion | Pass | caps unchanged; "done for today" toast unchanged |
| Purchases separate from play | Pass | no buy prompt in or after a battle |
| No pay-to-win | Pass with D1 = A; Fail with D1 = B | |
| Paid random items | Pass with gate | PA-3 odds footnote gains a set line; policy re-review before the perk or publish |
| Social pressure positive | Pass | crowd reacts to variety and perfects, never looks |
| Works for a 9-year-old with no Robux | Pass | skill decides; all 8 sets Common and Rare; Rookie and Regular beatable; Ace out of brackets |
| Collection pressure on paid-random wheels | Pass with D3 = A | worn and non-stacking |

### How to test
Offline: `lune run tests/run clashrules`, `clashnpc`, `clashshowcase`, `cosmeticsets`, `aurarules`, `auraledger`, `mogtimeline`; `lune run tests/run --layer L2` for `clash.scenario`, `mog.scenario`, `aura.scenario`, `aurarooms.scenario`; economy-analyst re-run before and after P5. Studio: the `studio-rehearsal` skill (casual battle vs a regular, ring present and arena empty, return home, tournament to champion), `measure-ui.luau` on four devices per state, one capture of an entrance and a finisher per rarity, Full and Calm camera.

*Original request:* "the aura minigame is feeling very lackluster. The rock-paper-scissors minigame feels inconsequential with absolutely no skill involved and that feels like the biggest thing that's missing from a comprehensive gameplay loop. Could you come up with a simple game to replace the existing aura battles that heavily incentivizes players to collect cosmetics?"
