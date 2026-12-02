## UI brief: Hit feel and haptics (feedback map)
Card: `docs/cards/hit-feel-haptics.md` (R-0081) · Trends brief: current (review by 2026-12-31) · No mockup: no screen, layout or copy changes. Motion only.

**Player goal and moment.** A 9 to 15 year old on a phone scores in an arcade game. In the next 0.1 s the hit must feel like it landed: the field moves, the pixels squash, the phone taps. A rare big hit must feel bigger than a normal hit, and a quiet player must lose nothing.

**Trend and benchmark.**
| Pattern (the mechanic) | What it does well | Source rating | What ours does |
|---|---|---|---|
| Layered feedback on one event: sound, shake, flash, number together inside 100 ms (arcade and indie "juice" practice, talks on screen shake and hit-stop) | Small and cheap parts add up to "impact" | H (long-standing craft; not re-fetched today) | We add shake, squash, flash and haptic to the sound, pop digits and burst we already have, on one shared plan |
| Hit-stop of 30 to 60 ms only on the heavy hit (fighting and action games; `opengame-game-feel`) | The rare hit feels heavy because routine hits have none | H | Hold on 4 events in 4 games, never a timing game, never stops the sim |
| Light phone haptics on good moments, with a settings switch (platform haptics guidance for mobile apps) | Touch adds a channel that does not cover the screen | M (guidance known; Roblox `HapticService` support on phones unproven, see risk) | Three light kinds, own off switch, no buzz on a loss |
| Flash safety: at most 3 flashes a second (WCAG 2.3.1) | Protects players with photosensitivity | H | Flash is 0.18 alpha, 35 ms, at most 3 a second, never white |

Reference patterns used (`docs/ui/references/README.md`): this card has no screen. It follows the "score pop and burst on every point" pattern of the Mini-game row (pending Daniel, so no screenshot exists) and the "buttons answer with motion and sound" rule of `hangout-ui-style`. Where ours is better: one shared plan makes all 11 games feel the same. The other games' feel comes from per-game code.

**Pixel rule.** `docs/product/preferences/ui.md`: arcade UI is one pixel grid. 1 AP (art pixel) = 3 px. Shake is 1 or 2 AP. Squash changes the height by whole AP. No smooth scale and no gradient flash.

**Sibling table** (the existing feedback on a score; the punch sits beside it)
| Element | Size or distance | Timing | Moves in steps? | Source |
|---|---|---|---|---|
| Nudge (`GameFx.nudge`) | body frame 3 px (`NudgePx`) towards (dx, dy) | back at 0.12 s (`NudgeSeconds`) | one jump, one return | `GameFx.luau:201` |
| Pop digits (`GameFx.pop`) | rise 27 px (`PopRise`), 4 digits at most, 18x24 each | 6 steps, 0.6 s (`ArcadeHud.PopSeconds`) | yes, 3 px grid | `GameFx.luau:125` |
| Burst (`GameFx.burst`) | 62 px sprite, sparkle 21 px after 0.2 s | gone at 0.4 s of 0.6 s | yes, 3 px grid | `GameFx.luau:154` |
| New punch, small | shake 3 px, squash 1 AP | pose at 0 ms, 2 steps back over 0.08 s | yes | `GameFx.punch` |
| New punch, big | shake 6 px, squash 2 AP, flash | pose, hold 45 ms (4 games), 2 steps over 0.08 s | yes | `GameFx.punch` |

Differences and reasons:
- The small punch replaces the nudge on `score`. Same 3 px, same direction, but it ends at 0.08 s, 0.04 s before the nudge. Reason: the same 2 steps for small and big. A call must not run both, because both own the body position (`NudgeHome`). The builder removes the nudge from `ArcadeShell:score` and keeps the direct `GameFx.nudge` calls.
- Pop digits and burst run at the same moment and do not change. The punch is 0.125 s at most (45 ms hold plus 0.08 s settle), so it ends before the first pop step moves again at 0.1 s steps. It does not hide the digits: it moves the body, and the pop digits sit on the panel.
- The flash overlay is one frame in `ArcadePalette.Sun`, the same gold as the pop digits, so the digits stay readable.

**Numbers that must hold** (the reviewer turns each into a check; the pure ones live in `GameFxRules`/`Config.HitFeel`)
1. Shake is 3 px (small) or 6 px (big), always a whole number of AP (multiple of 3).
2. Squash is 1 AP (small) or 2 AP (big) of height, always a whole number of AP (3 or 6 px). The field never grows.
3. Flash at most 3 a second (`1 / MaxFlashHz` s apart, 0.34 s). Alpha is 0.18 and never above 0.25. The colour is `ArcadePalette.Sun`, never white, never a raw colour. It lasts 0.035 s.
4. Hold is 30 to 60 ms (45 ms planned). It occurs only on the four big events in MoleMallet, BasketToss, BottleSplash and TowerStack. It never occurs in the other 7 games.
5. At most one hold in 0.6 s. A hold never stops sim, input, rendering or `ctx.sendArcade`.
6. `GameFx.punch` returns in under 1 ms and does not yield.
7. Under calm motion: no shake, squash, hold or flash. Pop digits, burst (held frame) and sound stay.
8. Haptic strength 0.6 at most and length 0.15 s at most. At least 0.12 s between two taps. No tap on a loss, a near-miss, a menu or a pal's score.
9. At 750x381 the field stays inside its panel through a big punch (needs a margin of at least 6 px round the body, or the squash must pull the edges inward).

**Layout.** None changes. The punch moves the arcade `body` frame only. Bumper Drive keeps "no camera shake" and gets no punch. `GameFx` and `Haptics` never read `CurrentCamera`.

**Feedback map: scoring events** (all shake and squash are down, vertical, unless a direction is named; sounds are the names that exist today in `Config.ArcadeHud.Events`, the sound-pack card may rename them; "calm" = `GameFxRules.calmMotion` true)
| Game | Event (code) | Kind | Shake px | Squash AP | Hold ms | Flash alpha | Sound | Haptic | Calm behaviour |
|---|---|---|---|---|---|---|---|---|---|
| Mole Mallet | normal mole hit (`MoleMallet:283`) | small | 3 | 1 | 0 | 0 | Collect | hit | none of the motion; digits, burst, sound, haptic stay |
| Mole Mallet | gold mole (`:283`, gold) | big | 6 | 2 | 45 | 0.18 | Collect | big | same: motion off, haptic stays |
| Basket Toss | basket (`BasketToss:339`) | small | 3 | 1 | 0 | 0 | Point | hit | as above |
| Basket Toss | bonus shot, `shot.points > C.Points` | big | 6 | 2 | 45 | 0.18 | Point | big | as above |
| Bottle Splash | one bottle (`BottleSplash:296`, mine) | small | 3 | 1 | 0 | 0 | Collect | hit | as above |
| Bottle Splash | double (`:315`) | big | 6 | 2 | 45 | 0.18 | Collect | big | as above |
| Bottle Splash | a pal's bottle (`:296`, not mine) | small, `other` | 3 | 1 | 0 | 0 | Collect | none | as above |
| Tower Stack | block placed (`TowerStack:267`, `:271`) | small | 3 | 1 | 0 | 0 | Collect | hit | as above |
| Tower Stack | perfect (`:262`) | big | 6 | 2 | 45 (30 allowed, see conflict 3) | 0.18 | Collect | big | as above |
| Fizz Float | pickup (`FizzFloat:524`) | small | 3 | 1 | 0 | 0 | Collect | hit | as above |
| Runner (RunEscape) | token (`RunEscape:255`) | small | 3 | 1 | 0 | 0 | Collect | hit | as above |
| Runner | hurt nudge (`:273`, direct call, unchanged) | nudge only | 3 sideways | 0 | 0 | 0 | unchanged | none | already skipped by `nudge` |
| Racer (MountainRacers) | no `shell:score` call today | none | - | - | - | - | - | - | nothing to build (see conflict 1) |
| SpellVolley | own goal (`SpellVolley:287`, `scorer == 1`) | small | 3 sideways, towards the goal | 1 | 0 | 0 | PaddleHit | hit | as above |
| SpellVolley | opponent goal (`:287`, `other`) | small, `other` | 3 sideways | 1 | 0 | 0 | PaddleHit | none | as above |
| SpellVolley | paddle nudge (`:184`, direct, unchanged) | nudge only | 3 sideways | 0 | 0 | 0 | unchanged | none | already skipped |
| Snake | food (`Snake:188`) | small | 3 | 1 | 0 | 0 | Crunch | hit | as above |
| Snack Drop | snack or golden (`SnackDrop:575`) | small | 3 | 1 | 0 | 0 | Collect | hit | as above |
| Brick Buddies | bricks broken (`BrickBuddies:531`) | small (any count) | 3 | 1 | 0 | 0 | BrickPop | hit | as above |
| Brick Buddies | paddle nudge (`:253`, direct, unchanged) | nudge only | 3 down | 0 | 0 | 0 | unchanged | none | already skipped |

Every row: pop digits and burst run as today, and a pop never shows for a pal's score unless the game already shows it. Rare events (a gold mole, a double, a perfect) are the only ones that gain a flash.

**Feedback map: other surfaces**
| Surface | Event | Shake px | Squash AP | Hold ms | Flash alpha | Sound | Haptic | Calm behaviour |
|---|---|---|---|---|---|---|---|---|
| Results win | `won` (`msg.tickets > 0`, `Results.luau:278`) | 0 | 0 | 0 | 0 | Point (0.6 volume, pitch 1.2), unchanged | win, once, 0.5 for 0.12 s | count-up and ticket fly stay as they are (already skipped); the haptic still fires: it is not on-screen motion |
| Results loss or "Done" | `tickets <= 0` | 0 | 0 | 0 | 0 | unchanged | none | unchanged |
| Claw crack | cue with `name = "crack"` (`WheelMenu.luau:1065`) | 3 (claw box, once) | 1 | 0 | 0 (`flash = false`) | the cue's own sound at 0.6, unchanged | crack, 0.4 for 0.06 s, the same for every rarity | no punch; sound and haptic stay |
| Claw other cues, pop, deny | any other cue | 0 | 0 | 0 | 0 | unchanged | none | unchanged |

Sound and haptic arrive within the same frame as the visual (under 0.1 s). A haptic is skipped when `HapticsOff` is true, there is no touch, the device does not support it, or the last tap was under 0.12 s ago.

**States.**
- Default: the plan above. Calm: sound, digits, burst and haptics only. Haptics off: visuals only.
- Rapid hits: a second hit moves from the current pose, restores the exact home position at the end (token like `nudge`). Holds and flashes inside their gaps are dropped, not queued.
- Loading, empty, error, locked: none. No screen changes.

**Dismissal.** No surface opens, so no X is needed.

**Reward moment.** No change to payoff, next goal or timing. The big events add weight to a rare hit only. No tap or punch on a loss, near-miss, shop or wheel spend.

**Copy and text budget.** No new text. 0 words added on every surface.

**Immersion.** The cabinet itself reacts: the body frame jolts and squashes like a pixel sprite, with a gold frame of light on a rare hit. Everything stays on the one pixel grid. Cover-the-words: the hit still reads.

**Checks.**
- Accessibility: calm motion drops all motion, flash is under the 3 a second cap, no flash is white, colour is not the only signal (the digits still show). Pass.
- No chat needed: a pal's score gets the visual only. Pass.
- Ethics: no loss framing, no pressure, no paid item touched, the claw crack buzz is the same for every rarity. Pass.
- Rubric: U6 (answers inside 0.1 s) pass. U7 states listed. S1 only tokens (`Sun`, `Config.HitFeel`). S6 shared motion language, reduced motion kept. S3 is not applicable (no screen). U1 to U5, U8 to U12 not applicable.
- Reviewer: A1 (retro read) and R7 (same game) judged on one motion strip per beat. A strip shows about 1 frame a second in the first 0.7 s, so the trace and timing file prove the 35 ms flash and 45 ms hold. Nothing proves how it feels: Daniel plays it.

**Quality score** (ten lines; there is no screen, so the pixel-grid and calm rules carry the score)
1 Clarity 4: one plan, two strengths. 2 Feedback 5: sight, sound and touch inside one frame, calm and off states defined. 3 Reward moments 4: big events only on rare hits, no inflation. 4 Visual consistency 4: whole AP, same gold as the digits, one shared plan for 11 games. 5 Motivation 5: no loss framing, no tap on a loss. 6 Mobile and access 5: calm flag, flash cap, own haptic switch. 7 Polish and cost 4: one overlay and one resize, pool them if p95 rises by 1 ms. 8 Immersion 4: the cabinet moves like a sprite. 9 Text load 5: zero words. 10 Fun 4: a rare gold hit gets a flash and a pause. Immersion, Text load and Fun are all 4 or more. Not scored above 4 on lines 1, 3, 7, 8, 10 because nobody has felt it on a phone.

**New tokens and components.** `Config.HitFeel` (as the card lists it), `GameFxRules.punchPlan/calmMotion/hapticPlan`, `GameFx.punch`, `Haptics.tap`. No new colour: the flash uses `ArcadePalette.Sun`. No new icon or `Sfx` name.

**Acceptance criteria.** The card's criteria 1 to 6 plus the nine numbers above, measured at 750x381, 401x778 and 1375x1032.

**Mockup.** None, by agreement with the card.
