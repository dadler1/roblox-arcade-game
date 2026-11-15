## Code review: R-0043 P7, commit 38544d6 (review)
Lane: build · Risk: normal · Trends brief: current (review by 2026-12-31; the "emitters at or under rarity cap, distance culling, off switch" and "pet motion client-only, cleaned on leave" lines shaped checks 2 and the ClashTrick handshake)
Quality lessons applied: signs that fit their mesh (plaque dressing keeps size), packed animated crowd (glow cost).

**Verdict: NEEDS FIXES** (0 Blocker, 3 Major, 4 Minor). Flag `Config.AuraClash.Enabled = false` confirmed in git (Config.luau:1487).

**Checks:** `lune run tests/run clash` 7 files, 17131 checks, 0 failed; `lune run tests/run mogshots` 2466 checks, 0 failed. Full suite and Studio not run, as asked.

### Server authority (point 1): clean
- `MogService.lua:1999`: the extra `fitsSlot("Signature", item)` is gated by `Config.AuraClash.Enabled`; `item == nil` returns false in `fitsSlot` (MogMoves.luau:107), and `p.inventory[itemId] ~= true` is still checked (line 1998 test), so an unowned emote cannot be equipped. The family rule is unchanged while Enabled is false.
- Toast skip (line 590) is gated by `Enabled`. `ItemId` attributes are public catalog ids on a visible accessory and pet; nothing private leaks. Client code decides no outcome, ticket or aura.

### Findings
| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Major | src/client/ClashStage.luau:527-542, 555-582 and ClashScript.luau resultPlan (perfect + crowd both at `showAt`) | In a private ring, `perfect()` calls `reactCrowd` and then the `crowd` action calls it again at the same moment. `_rimPulse` reads `base = neon.Color` each call, so the second call takes the first call's pulse colour as "base". | The ring's RingNeon ends the pulse tinted gold, and `destroy()` undoes in order (original, then pulse colour), so the permanent room neon stays gold after the match, for every later match. | Cache the original once per neon (`self.rimBase`) and always tween/undo to that; or skip the pulse when one is running. |
| Major | src/client/ClashStage.luau:585-604 with ClashFx.luau:112-118 | The 3 flashes a second cap is only tested per showcase entry (clashfx.spec.luau:30-33). `_flashPops` adds 3 pops in 0.8 s at the same `showAt` as the round-result entries (SparkleBurst, ring burst, confetti, each counted as a flash). | A variety-4 round win gives about 5 or more flashes in the first second, over the 3 Hz limit the file header promises (photosensitivity). | Count pops in `flashesOf` for the beat and test the sum, or stagger/trim the pops (one pop per second when entry flashes are present). |
| Major | src/client/ClashStage.luau:79-95, 269 and PetAnimator.client.luau:52-60 | `trickCounter` restarts at 0 for every new ClashStage, but the `ClashTrick` attribute stays on the character's `PetAnchor` between matches (never cleared in `destroy`). | Match 2's first trick sets `"Hop#1"`, equal to match 1's last-played string if that was also `Hop#1`; PetAnimator sees `ask == lastClashTrick` and skips it, so the pet does not hop at the second entrance. | Start the counter from `os.clock()`/a module-level counter, or clear the attribute in `destroy()` and reset `lastClashTrick` when it is nil. |
| Minor | src/client/ClashStage.luau:121-158, 606-617 | Burst and sustained emitters are parented to avatar handles, pets and the root, not to `self.folder`; `destroy()` only clears the folder. | Skip or leave mid-cutscene: back-item sparkle and pet trail keep emitting until `Debris` (about `seconds + 3`). | Track emitters in `self.undo` (`Enabled = false` / `Destroy`). |
| Minor | src/client/ClashStage.luau:215-233 | BackFlare's second tween and the first are not cancelled on destroy; the delayed shrink checks `handle.Parent` only. | Skip mid-flare: `undo` resets the size, then the running tween drives it to 1.15 again and back; it converges but is not clean. Keep the tween objects and `Cancel()` them in undo. | Store tweens, cancel on destroy. |
| Minor | src/client/ArenaCrowd.luau:94-107 | While a glow lasts (a few seconds) the code writes `Color` on every crowd part every frame. | On a mid phone with a large crowd that is hundreds of property writes per frame during the roar. | Throttle to about 15 Hz, or only write members in range (as `step` does). |
| Minor | src/client/ClashStage.luau:62-72 | `characterAt` for a non-player opponent takes the first Humanoid model within 6 studs of the mark (own character excluded only). | In the tournament stage a spectator standing at the mark is read as the opponent's outfit (cosmetic only). | Filter to the regular's rig by an attribute or tag. |

### Other items checked, no finding
- Cleanup: `SpotlightSweep` Heartbeat connection is disconnected on `u>=1`, part removal and `undo`; lights and ring parts are folder children plus `Debris`; delayed callbacks check `Parent` or `dead`. Nil avatars are guarded (`root(nil)`, `handleOf`, `petBody`, `anim` pcall). Calm/Reduced Motion paths skip tweens, halve bursts and drop the sweep and flash pops. Burst count capped by `ClashFx.countFor`, sustained rate by `CosmeticFx.maxRate`.
- `PetAnimator`: only the owner's client sets/reads `ClashTrick` (`c.seat ~= self.seat` returns); unknown trick names return false in `PetMotion.startTrick`. Only the stale-counter case above.
- `MogSigns.plaqueStyle` is per sign set; `resetMatch` destroys and recreates `r.signs`, so style does not carry across matches. `ArenaCrowd.react` allocates one small table per reaction, nothing per frame.
- `MogShots.petBounds`/`fits`: `near = max(distance - depth, 0.5)`, so no divide by zero; angle falls monotonically with distance, so the bisection is valid; `petBounds` falls back to `Vector3.new(3,1,2)` if `Config.PetMotion.Home` is missing.
- Tutorial: `FirstSteps.arenaLine` uses `clashTell` only when Enabled and non-empty, otherwise `tell`; firststeps spec updated for both.
- Conventions: all new files `--!nonstrict`; tunables in Config; `UI.make`/`UI.Colors` used; no brand names. Inline literals remain in ClashStage (light Angle/Range/Brightness, ring sizes, 6-stud radius), Minor and not listed above as a convention miss beyond this note.

### Acceptance criteria
Not scored against the pack in detail (no per-criterion pass was requested); world effects, set sign, Perfect sign, pet bounds and crowd reaction are present in the diff. Behaviour only visible in the engine (rim pulse, crowd colour, light look) is **needs Studio**; build note `docs/reviews/aura-timing-clash-p7-build.md` and `docs/reviews/aura-timing-clash-p7-playtest/README.md` hold the trace.

### Missing tests
- No Lune spec for the sum of flash sources in one beat (see Major 2).
- ClashStage is client-only and untested; the rim base restore and `trickCounter` handshake are pure enough for a small spec (counter vs attribute) or an L3 check.
- `clashfx.spec.luau` assertions are real checks (caps, rates, variety tables), not tautologies; `mogshots` pet fit is exercised on the four frames.

### Outstanding items
| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Fix the three Majors above | found in review | docs/cards/aura-timing-clash.md | re-review pass 2 plus a rim-colour and 2-match pet-hop trace in Studio L3 |
| Emitter tracking and tween cancel on destroy | Minor | same | Studio skip-mid-cutscene check |

## Re-review (pass 1 of 2) of fix c5a8424
**Verdict: READY** (0 Blocker, 0 Major open). `lune run tests/run clashfx`: 377 checks, 0 failed. Full suite not run, as asked.

| Previous finding | Status | file:line |
| --- | --- | --- |
| Major 1: rim pulse base colour | fixed: `rimBase` read once, undo registered once and restores it, tween cancelled | ClashStage.luau `_rimPulse` (~605-632) |
| Major 2: 3 Hz limit across sources | fixed: one per-stage limiter (`ClashFx.newFlashLimiter` in `new`, so it resets every match); entry layers, Perfect burst and roar pops all go through `_flash`; a skipped flash never skips the beat. Spec covers the limiter | ClashStage.luau:106, 129, 496-499, 562, 640-642; ClashFx.luau:120-147 |
| Major 3: trick serial | fixed: module-level `trickSerial` never repeats; `destroy` clears `ClashTrick`; PetAnimator resets `lastClashTrick` on nil | ClashStage.luau:28, 306-308, 663-668; PetAnimator.client.luau:57-59 |
| Minor 4: emitters not cleaned | fixed: `_track` in undo (Enabled=false, Destroy; Parent check avoids Debris double-destroy) | ClashStage.luau:134-143, 166, 190 |
| Minor 5: BackFlare tweens | fixed: both tweens cancelled in undo, delayed shrink checks `self.dead` | ClashStage.luau:253-268 |
| Minor 6: crowd glow writes | fixed: 15 Hz throttle, restore path on glow end unchanged | ArenaCrowd.luau:88-107 |
| Minor 7: characterAt picks a spectator | fixed: skips player characters, prefers the model named for the opponent, else nearest | ClashStage.luau:69-87; MogCutscene.luau:684 |

New problems: none blocking. Checked: limiter is per stage (no state carried between matches); `Effects[id].flashes` exists for every effect; serial wrap not an issue (a Lua number, far under 2^53); `_track` closures accumulate in `self.undo` per burst, which is small and cleared in `destroy`. Studio still needed for a 2-match pet-hop and rim-colour trace (L3).
