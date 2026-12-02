## Code review: hit-feel-haptics, commit 19ccb79 (review)
Lane: UI · Risk: normal · Trends brief: current (review by 2026-12-31); no trend changed the checks.
**Verdict: ready** (0 Blocker, 0 Major, 3 Minor). `scripts/check.sh --summary`: 272308 checks, 0 failed, all passed.

Findings
1. Minor, `src/client/Haptics.luau:50-62`. The HapticEffect path returns on `ok` even if the effect does nothing on the device, so the SetMotor fallback runs only when Instance.new or Play throws. If `Parent` is set and `Play` then throws, the effect stays on LocalPlayer (the Destroy delay is not reached). Fix: destroy the effect in the failure branch. Needs Studio/device to confirm `HapticEffectType.Custom` and `Waveform` exist (the code is pcall-safe either way).
2. Minor, `Haptics.luau:64-72`. SetMotor fallback holds up to 0.15 s but the gap is 0.12 s. A second tap can start before the first reset, and the first reset then cuts it short. Fix: keep a token and skip the reset if a newer tap started.
3. Minor, `GameFx.luau:~255-290`. `PunchHomeSize` is captured once. If a game resizes the body mid-punch (window resize), the settle writes the old size. Short window (under 0.3 s). Fix: not needed unless seen in Studio.

Checks you asked for
- Restore on every path: met. Interrupted punch: the new punch reuses `NudgeHome` and `PunchHomeSize` and takes a new token, so the old timer returns and the new one restores. Nudge during a punch: nudge restores Position and, through `PunchHomeSize`, Size (`GameFx.luau` nudge timer). Destroyed GUI: every wait loop checks `IsDescendantOf(game)` and returns.
- Leaks: none. The flash frame is destroyed by `task.delay` with an alive check. The only connection-free timers are `task.spawn`/`task.delay`. The punch never yields the caller.
- Haptics: every engine call is in pcall. It is gated by `hapticGate` in order: off, touch, supported (or Studio force), gap. Support is not queried with the switch off or on desktop. Caps come from `hapticPlan` (spec checks 0.6 and 0.15).
- Calm motion: `punch` returns first under calm motion. Pop digits and sounds stay. The claw reduced path taps "crack" with no punch. The win tap is not muted by calm motion (stated in the header and the card).
- Sound pack intact: `ArcadeShell:score` still calls `GameFx.sound(events.score)`. WheelMenu keeps every `Sfx.play(cue.sound, ...)` and only adds taps. The `ClawReveal.cues` change adds only `name`. Results keeps its ResultSounds calls.
- Callers: only the four "big" events pass `big` (MoleMallet 283, BasketToss 339, BottleSplash 315, TowerStack 262). A pal's score (BottleSplash, SpellVolley) passes `other`, so no tap and no hold.

Acceptance criteria
| Criterion | Status | Where |
| 1a-1f | met | GameFxRules.punchPlan, hitfeel.spec, the call sites above |
| 1g no yield | met | punch body runs without waits (waits are in task.spawn) |
| 1h field inside panel at 750x381 | needs Studio | |
| 2 calm motion | met | GameFx.punch first line |
| 3 calmMotion table | met | UI.reducedMotion, spec |
| 4a-4d | met (4a, 4b spec; 4c by call sites; 4d one tap for "crack") | Haptics.tap, WheelMenu |
| 4 real vibration | needs Studio / device | |
| 5 claw punch once, no flash/hold | met | WheelMenu cue "crack": `flash = false`, small strength |
| 6 no CurrentCamera | met | none in GameFx or Haptics |

Missing or untestable: the feel of the punch, the real HapticEffect on a phone, and one-tap-per-win if `Results.show` is called twice (not seen).
Test plan: hitfeel.spec exists and passes. L3/L4 rows are for the Studio agents.
Outstanding items: Studio device check of haptics (check: DevHapticsForce plus DevHapticCount), motion strip of the punch.
