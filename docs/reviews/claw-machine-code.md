## Code review: claw-machine slices A and B (R-0074, T8) (review)
Lane: UI · Risk: normal · Trends brief: current (review by 2026-12-31). No trend changed what I checked.
Lessons applied: dense, varied cabinet looks (tier looks in ClawArt), visible prizes (strip and card keep real prize discs), centred glyphs (Door redraw).

**Verdict** — fix first (1 Blocker, 1 Major, 6 Minor).

**Checks** — `scripts/check.sh --summary`: 233837 checks, 0 failed, 208 spec files, but the format step fails: `tests/specs/clawwords.spec.luau:46` and `:50` are not StyLua formatted. The commit hook will block. `git diff --stat -- src/server src/shared/Net.luau src/shared/WheelRules.luau` is empty: server authority, prices and odds are untouched (B6 met; only `name` fields changed in `Config.Wheels` and `Config.Season`).

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Blocker | tests/specs/clawwords.spec.luau:46,50 | StyLua format fails | The commit hook rejects the commit | `scripts/check.sh --fix` |
| Major | src/client/ClawArt.luau:177-190 (confetti pool), `Config.WheelSpin.Burst` = 40 Legendary, 28 Epic | By my count the box holds about 260 instances for Legendary (pile 108, held 22, rays 20, claw 14, confetti 40 pieces plus corners 53, bulbs 18, pet about 12, rest about 15) and about 222 for Epic. `Config.ClawReveal.MaxInstances` is 220 and U2 says "at most 220". `warn` fires on every Epic and Legendary reveal. | U2 not met; extra Instances on a mid phone during the richest reveal | Cap confetti at about 24 in ClawArt (for example `math.min(count, C.MaxConfetti)`) or round only half the pieces; check `api.count` in Studio |
| Minor | src/shared/WheelLayout.luau:144, src/client/WheelMenu.luau:1022 | Skip sits left in "short" mode; U1 says bottom-right of the column | Differs from the pack. The reason (jump button) is sound but U5 is not checked | Get the PO to record the change in the pack; check against `Config.ArcadeHud.Jump` with `measure-ui.luau` |
| Minor | src/client/Door.luau:267-272, 481-483 | A resize that changes `px` destroys and redraws the drawn sticker. The new one has no fade | If the door is disabled when the device size changes, the claw shows at full strength | Call `UI.fadeIcon(sticker, if enabled then 0 else 0.55)` after `makeSticker` |
| Minor | src/client/WheelMenu.luau:1236-1241, 1034 | After an error, `showSpin` clears busy but the Close button stays disabled (`setArcadeEnabled(false)`) | Window cannot be closed with the X after a reveal error (A12 says "not busy", so the criterion is met) | In the pcall failure branch re-enable `parts.close` |
| Minor | src/client/ClawArt.luau:290-320 (`apply`) | Per-frame table creation (`{2.2,1.8,1.45}` twice per halo, `GetChildren()` for pips, 9 bulb colour writes) | Small garbage load each frame for about 3 s on a phone | Hoist the constants; write bulbs and pips only when `bulbsLit` or `pips` change |
| Minor | src/client/ClawArt.luau (100, 70, 150, 52, 22 and so on) | Drawing geometry is inline; `100` repeats `C.Grid / 2` | Convention "numbers in Config" | Use `C.Grid / 2`; the rest can stay as art dimensions |
| Minor | src/client/WheelMenu.luau:757 | The list button reads "Odds"; B4 says "Prizes & odds" | Wording differs from the criterion | Confirm intent with the PO |

**Acceptance criteria** (by reading; Studio is not available)
| Criterion | Status | Where |
|---|---|---|
| A1, A2 order, no drop/slip/release | met | `ClawReveal.StepNames`, `stateAt` (no drop step) |
| A3 colour and pet | met | `ClawReveal.capsuleColor`; `ClawArt.box` makePet uses `item` |
| A4 5.0 s or less | met | 3.25 s steps + guard; armed 3.75 s |
| A5 equal steps, Legendary 5.35 s | met | `plan` (extra unscaled, starts after `lightFrom`) |
| A6 Skip at 1.0 s, one tap, no Space | met | `WheelMenu.luau:1018-1067`; no key bound |
| A7 reduced motion | met | `WheelMenu.luau:1046-1051` (the still is `stateAt(lift.to)`, no flash) |
| A8 flash 3 or fewer per second, inside box | met | `flashTimes` gaps at least 0.34 s; flash frame is the box |
| A9 duplicate refund and stub | met | `parts.stub.set(... - refund)`, `shelfLine` unchanged |
| A10 perk shortens claw steps only | met | `factor` scales steps; extra and guard fixed |
| A11, U1, U3, U4, U5 | needs Studio | layout rects and Door redraw; U5 open (see Skip) |
| A12 close off, busy never stuck | met (see Minor) | `showSpin` pcall; `not panel.Parent` path |
| A13 no play-again or shop link | met | `WheelMenu.luau:1180-1225` |
| A14 sounds | met | `Config.ClawReveal.Sounds` re-use `Sfx` names; no new id |
| U2 instance cap | not met (probable) | Major above |
| B1, B2, B3 | met | `Config` names, `Doors.Words.spin`, `messageVariants` covers all 9 server strings in `WheelService` (unknown ones fall to "Can't play now") |
| B4, B5 | met / needs Studio | `listCabinet`, `ClawArt.cabinet(shut)`, veil and lock badge |
| B6 | met | empty diff stat for server files |

**Missing or untestable criteria** — Nothing checks the instance count (no Lune spec can build `ClawArt`); add an L3 row that reads `api.count` per rarity. The Z-order of the sibling parts under `ZIndexBehavior.Global` (halo, held, claw, pet, flash) needs a Studio look. The claw is made after the held capsule, so it draws over it (the comment says under).

**Runtime checks run by reading** — no nil access found (`pickIndex` always exists because `pickXs` comes from the pile). Loop ends on `alive`, `skipped` or `cardAt`. Skip cannot race the loop (flag read at the top of each frame; the row is destroyed after the loop in one step). No tween outlives the panel (only a card `UIScale` tween). `panel.Destroying` clears `alive` and busy. Reduced motion shows no Skip. `Perks.revealFactor` is 1 or the perk value.

**Risk checks** — Risk normal: not run.

**Missing tests** — Spec for confetti cap and instance estimate once the Major is fixed.

**Test plan** — pack rows A1 to B6 list `clawreveal` and `clawwords`; both exist and pass (suite 0 failed). L3 and L4 rows are left to the Studio agents.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Skip left on phone (U1, U5) | needs measuring against the jump button | docs/cards/claw-machine.md | `measure-ui.luau` at 750x381 |
| Instance count per rarity | needs the engine | docs/cards/claw-machine.md | L3 row reading `api.count` |
| Z-order of claw parts | needs the engine | docs/cards/claw-machine.md | Contact sheet at 3 sizes |
