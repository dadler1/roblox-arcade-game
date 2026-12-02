## UI brief: Sound pack feedback map (no screen change)
Card: sound-pack (R-0080) · Trends brief: current (review by 2026-12-31; not re-read, no trend changed this map) · Mockup: none (no layout, copy or motion change; audio only)

Lessons applied: 2026-11-01 (sound at the bar of top Roblox games: one pop for tap, grab and crack is prototype quality); 2026-11-14 (a motion beat is not proved by one screenshot, so claw checks use timed `Sfx.play` logs); 2026-11-25 (eyes-on review of the one UI change, the close sound). Reference patterns (`docs/ui/references/README.md`): this map follows pattern 2 (chunky: every tap answers with sound and bounce) and pattern 4 (the reward is shown, not explained). Hangout rules: S6 (shared `Sfx` language, reduced motion), U6 (answer within 0.1 s). Principles named: P01 real state, P15 true claim (no "near miss" sound).

**Player goal and moment.** A 9 to 15 year old on a phone, often with no chat. They want to hear that a result is good, a loss is mild and a reveal is rare, without reading. Phone speakers are small: low rumble is lost, so short bright sounds win.

## Trend and benchmark
Not fetched from the web this run (WebSearch not used); rated from general practice. Treat every row as a hypothesis until Daniel listens.
| Pattern | What best-in-class does | Rating | What we do better |
|---|---|---|---|
| Rising-pitch count ticks on a payout | Each tick a little higher than the last, ends on a bright catch; makes a number feel earned | M (common in mobile reward screens) | Ticks only every 3rd step (at most about 11 a second, no machine-gun), pitch rise capped at 1.2, calm motion drops ticks but keeps the open and catch |
| Rarity-tiered reveal stingers (capsule, chest, card pack) | Common is quiet, rare gets a stinger, top tier gets the longest and a build-up | M | Stingers are short (3 s or less), local, at or under base volume; Common and Rare get no "almost" sound; nothing plays for a loss of rarity |
| Soft lose sound that does not punish | A gentle falling tone, short, never a buzzer on a kid game | L (design judgement) | LoseSting only for a real zero, 0.35 volume; a spent pool is silent ("Done for today" is not a loss) |
| Mechanical toy-crane motor with a clean stop | Motor loop under the movement, snap on grab, ends instantly on skip | L | Motor fades out in 0.15 s on skip and close; no motor Sound left in SoundService |

## Existing sounds the new ones must stay distinct from (sibling table)
Existing 11: PaddleHit, WallBounce, BumperBump (wood ping), BrickPop (cartoon pop), Explosion (deep boom), Crunch, Point (coin pickup), Collect (retro coin), Stun (power down), LevelUp (platformer jump), Denied (error buzz). Beds: MallMurmur, ArcadeHum, PrizeChatter, FoodCourt, TowerWind, UtilityHum.
| New | Role | Distinct from | How it stays apart | Risk |
|---|---|---|---|---|
| UiTap | tick and choice tap | BrickPop (round, low pop), Point and Collect (metal coin) | very short dry click, 0.2 s, no pitch glide, quieter (0.25 as tick) | Tick and coin catch must not blur: tick is dry, catch is the Collect coin |
| UiBack | close, take-off | BrickPop (today's close sound), PaddleHit | soft toggle or whoosh, falling feel, no pop | Replaces BrickPop on `closeButton`; `CloseLayout` and style guide text name BrickPop today (see conflicts) |
| RewardBig | Epic | Collect, LevelUp, Point | soft chiming cluster, 2.1 s, no coin or jump character | Plays with Collect at the same instant: keep 0.55 against 0.5 |
| LegendaryStinger | Legendary | RewardBig, Explosion | longer chime cluster; plays at `extra.from`, before Pop, so it does not stack on RewardBig | Candidate B is 3.9 s: pick A (2.9 s) |
| WinJingle | results win | LevelUp, Collect, Point | needs a short musical phrase, not a coin or jump | Stand-in LevelUp is a jump sound: it is not distinct, so Daniel should pick a real one |
| LoseSting | results zero | Stun, Denied | soft, short, falling; not a buzzer | Stand-in Stun is the same file used by games; not distinct until picked |
| ClawMotor | crane moves | ArcadeHum, UtilityHum (beds) | buzzing bursts, 0.35 volume, fades out; plays only during the reveal | May sound like a drill on a phone speaker |
| ClawGrab | prongs close | BrickPop, Crunch | ratchet click, 0.9 s or 1.4 s | None known |
| CapsuleCrack | capsule opens | BrickPop, Crunch | plastic crack, cut by the 0.15 s fade at step end | A is 3.9 s: cut at step end |
| Equip | pet put on | BrickPop, Collect | soft pop or charge, 1 s | A "mouth pop" may be close to BrickPop: audition beside it |

## Feedback map
Volumes are per call and at or under 0.6. Pitch rule: "jitter" is the default `1 +/- 0.06` from `SoundMix.pitch`; "rise" adds 0.02 per repeat to 10 steps with no jitter and resets after 0.8 s; "exact" is a caller pitch left alone. Calm motion = `UI.reducedMotion()`; the pack's rule is that calm motion keeps sounds and drops motion.

### Results (`Results.show`)
| Event | Sound | Volume | Pitch rule | Motion cue that exists | Calm-motion behaviour |
|---|---|---|---|---|---|
| Open, win (tickets > 0) | WinJingle (stand-in LevelUp) | 0.5 | jitter | Card opens about 0.15 s, count-up starts | Plays; card shows without tween |
| Open, loss (0 tickets, pool not spent) | LoseSting (stand-in Stun) | 0.35 | jitter | Card opens, meter shows no gain | Plays |
| Open, pool spent ("Done for today") | none | 0 | none | Stub reads "Done for today", no count | None (not a loss) |
| Count tick (win) | UiTap | 0.25 | rise from 1.0, +0.02 per tick, max 1.2 | Stub number counts up, one step every 0.03 s, `min(tickets, 20)` steps (`Results.luau` 267 to 276) | Dropped (one step, no count-up) |
| Catch | Collect | 0.5 | jitter | Tickets fly from the stub and land (`UI.flyTickets`, `onLand` at the last ticket, line 300) | Plays once when the count ends (no flight) |

Notes: the tick fires on steps where `k % 3 == 0` and `k < steps`, so at most 6 ticks (k = 3, 6, 9, 12, 15, 18) in about 0.6 s, one every 0.09 s, with `MinGap` 0.05 s above it. A win under 3 tickets has no tick. The catch replaces the `Point` at line 279; today it plays at count end, about 0.4 s before the tickets land, so the build moves it to the landing.

### Claw reveal (`WheelMenu`, `ClawReveal.cues`)
| Beat | Sound | Volume | Pitch rule | Motion cue that exists | Calm-motion behaviour |
|---|---|---|---|---|---|
| Move (claw travels to pick x) | ClawMotor run 1, stops at grab | 0.35 | exact 1.0 | Claw moves, `claw.apply(stateAt)` | Reveal is skipped to the card: motor not played |
| Grab (prongs close) | ClawGrab at `grab.from + 0.13*factor` | 0.5 | jitter | Prongs close | Not played |
| Lift (and carry) | ClawMotor run 2, stops at carry end | 0.35 | exact | Claw rises with capsule | Not played |
| Crack | CapsuleCrack at `crack.from + anticipation` | 0.5 | jitter | Capsule cracks; the existing claw flash stays at 3 a second or fewer | Not played |
| Pop (card appears) | Collect | 0.5 | jitter | Prize card pops in | Plays |
| Epic | RewardBig at `pop.from`, with Pop | 0.55 | exact | Epic card burst | Plays (silent today) |
| Legendary | LegendaryStinger at `extra.from`, before Pop | 0.6 | exact | Legendary extra beat | Plays |
| Common, Rare | no stinger, no "miss" sound | 0 | none | Plain pop | Plain Pop |
| Skip | motor fades 0.15 s; Pop (plus stinger for Epic or Legendary) | as above | as above | Jump to the card | Same as Skip |
| Close during reveal | motor fades 0.15 s; no new sound | none | none | Panel closes | Same |

Order check per rarity (acceptance criterion 3): ClawMotor, ClawGrab, ClawMotor, CapsuleCrack, Collect. Epic adds RewardBig; Legendary adds LegendaryStinger. Long clips are cut by the 0.15 s fade at the step end. Today the loop at `WheelMenu.luau` 1066 and 1076 plays every cue at a hard-coded 0.6; the build must use the per-cue volumes above.

### Close and pets
| Event | Sound | Volume | Pitch rule | Motion cue that exists | Calm-motion behaviour |
|---|---|---|---|---|---|
| `UI.closeButton` press | UiBack | 0.5 | jitter | Kit press pop 0.94 over 0.08 s | Sound plays; pop is the kit's own, unchanged |
| Pet equip (wear) | Equip | 0.5 | jitter | None new (hop and sparkle are a later card) | Plays |
| Pet take-off | UiBack | 0.5 | jitter | None new | Plays |

Close at 0.5 is my proposal; the pack gives no volume for UiBack. The 0.5 matches Equip so a close is not louder than a reward.

## Numbers that must hold
1. Every new `Sfx.play` call and every Config volume is 0.6 or less (`Config.Sound.BaseVolume` 0.6; Epic 0.55, Legendary 0.6, others 0.5 or less). Tolerance: none.
2. Tick rate: ticks on `k % 3 == 0` and `k < steps`; at most 6 per result; gap about 0.09 s and never under `MinGap` 0.05 s. Rise caps at 1.2 and resets after 0.8 s.
3. Default pitch is in [0.94, 1.06]; 100 rolls give 10 or more distinct values; a caller pitch (`BumperBump` 0.6) is unchanged.
4. Motor fade is 0.15 s (tolerance 0.02 s) on Skip and on close; after 0.3 s no ClawMotor Sound exists in SoundService.
5. No visual flash is added; the claw flash stays at 3 a second or fewer. No layout change: `measure-ui.luau` at 750x381 matches before and after.
6. Results: win plays WinJingle, 0 tickets with pool left plays LoseSting, spent pool plays nothing; one catch only when tickets > 0.
7. Reduced motion: Results still plays the open sound and the catch; the claw plays Pop plus the stinger (Epic, Legendary).
8. Every Legendary and Epic stinger is 3 s or shorter and plays only for the player who won it.

## States, dismissal, copy, text budget
No new copy. No new text on screen: text budget is 0 words added on every device. Dismissal: no surface added; `UI.closeButton` only gains a sound. Layout map, spacing, new overlaps: none (no visual change).

## Checks
- Accessibility: every cue has a sight equivalent that exists (count-up, card pop, flash); a deaf or muted player loses no information. No-chat: pass. Calm motion: sounds kept, motion dropped.
- Ethics (`player-motivation`): pass. No near-miss sound, no loss framing, no countdown, soft lose only for a real zero, no sound for a spent pool, rare sounds are local.
- U6 answer within 0.1 s: close and equip play on press; tick and catch fire with the number they match. S6 matches the shared `Sfx` language. U1 to U12 and S1 to S8 that touch visuals: not applicable, no visual change; S6 pass.
- Flash safety: no flash added.

## Quality score (10 lines, 1 to 5)
1 Clarity 4. 2 Feedback 4 (every input answers by sound; not yet heard). 3 Reward moments 4 (tick, catch, tiered stinger; "next goal" is the existing screen's job). 4 Visual consistency n/a, scored 4 (no change). 5 Motivation without manipulation 5. 6 Mobile and access 4 (calm motion keeps sounds; phone speaker unheard). 7 Polish and cost 4 (one Sound clone per play, motor cleaned up). 8 Immersion 4. 9 Text load 5 (0 words). 10 Fun and delight 4 (rising tick, grab ratchet, stingers; not heard).
Total 42 of 50. Immersion, Text load and Fun are 4 or more. Caution: all sounds are unheard (see risks), and two stand-ins are not distinct.

## New tokens and components
Config only, as in the pack (`Config.Sound`, `Config.ClawReveal.Sounds`, `MotorFadeSeconds`, `MotorVolume`, `StingerVolume`), plus a `Config.Sound.CloseVolume` 0.5 (my proposal) so the close volume is not inline. No change to `UI.luau` tokens, `Icons` or `DrawnIcons`.

## Acceptance criteria
- [ ] Numbers 1 to 8 above hold in `soundmix`, `resultsounds`, `clawreveal` specs and `sound-check.luau`.
- [ ] Daniel has listened on a phone speaker to each pick, including ClawMotor, and the stand-ins have been replaced or accepted.
- [ ] `measure-ui.luau` at 750x381, 401x778 and 1375x1032 shows no layout change.
