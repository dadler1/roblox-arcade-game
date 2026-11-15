# R-0043 P7 build note: cutscene staging (aura-clash-p7, 2026-11-14)

Pack `docs/cards/aura-timing-clash.md`, spec `docs/cards/aura-timing-clash-spec.md` (section 4, phase row P7), overlay `docs/ui/aura-timing-clash-overlay.md`. `Config.AuraClash.Enabled` is **false** in git (never committed true). Built on Sonnet 5.5. Studio: `Enabled` was patched true in the Studio copy of `Config` only, then put back (Studio hash of `Config` equals git, checked after).

## What changed
| File | Change |
|---|---|
| `src/shared/ClashFx.luau` (new, pure) | What every effect id of `ClashShowcase` is built as (light, burst, sustained emitter, ring, pet trick, plaque frame, emote, sweep, cannon colour), the rarity colour, the caps (sustained emitters at most `CosmeticFx.maxRate` for the item's rarity, bursts at most `Showcase.MaxBurst`, at most 3 flashes a second per entry), `crowdFor(look)` (variety 0 to 1 clap, 2 cheer, 3 cheer and sign, 4 roar and flash pops; glowsticks take the top worn rarity colour). |
| `src/client/ClashStage.luau` (new) | Builds the effects in the world on this client only: back spotlight, theme sparkle, back flare, floor ring burst, pet hop, trick, lap and trail (the pet owner's client sets `ClashTrick` on its `PetAnchor`), hat glint and crown pop, plaque edge, frame and gold frame, the worn emote's own animation, sparkle burst, rarity confetti, spotlight sweep, the set name sign and trim (a worn complete set), the Perfect sign and the crowd reaction (tournament: `ArenaCrowd.react`; private ring: the neon rim pulses). Reads an opponent's gear off their avatar. Calm and Reduced Motion keep lights and signs, drop movement and halve bursts. |
| `src/client/MogCutscene.luau` | Creates the stage for a clash; `showcase`, `showcaseLate` (the opponent's entrance, resolved when their close-up plays), `perfect` and `crowd` actions run it; `wornGear` now includes the opponent; pair-fit context carries the pet bounds. |
| `src/shared/ClashScript.luau` | `showcaseLate` per opponent close-up, `perfect` and `crowd` actions in the result plan, the worn piece carried on each showcase action. |
| `src/shared/MogShots.luau`, `Config.AuraClash.UI` | Pet extents in the pair bounds (`petBounds`, `pairDistance(..., pet)`, `Context.pet`); landscape sweep looks lower (`SweepLookY`) so avatars and pet clear the meter block. |
| `src/client/ArenaCrowd.luau`, `src/shared/CrowdMotion.luau` | `ArenaCrowd.react` (clap, cheer, roar from `CrowdMotion.Cheers`, fans take the glow colour for the cheer). |
| `src/client/MogSigns.luau` | Per-seat plaque style (hat frame colour, thickness, gold inner frame). |
| `src/shared/PetMotion.luau`, `src/client/PetAnimator.client.luau` | `PetMotion.startTrick`; the animator plays a trick when the anchor's `ClashTrick` attribute changes. |
| `src/server/CosmeticService.luau` | Worn accessories and the pet carry `ItemId` (public catalog id; `NpcRig` already did this), so the entrance can read an opponent's gear. No data or economy path touched. |
| `src/server/MogService.luau` | (1) the "Aura battle!" toast is skipped for a clash (it sat over the left avatar's hat for the whole entrance; the plaques and round pill say it already); (2) the ping comment: units (below); (3) `onSlot`: with the clash on, any emote with an animation fits any flourish slot (found in the playtest: the family rule refused a Goofy emote in the Aura slot while the menu says "Round 1 win"). Not in the brief's two-item MogService scope; it is cosmetics-only and `Enabled`-gated (P8 removes the test). |
| `src/shared/FirstSteps.luau`, `src/client/FirstHint.luau` | The tutorial's arena line uses `clashTell` ("Pixel Pete takes his time.") while the clash is on. |
| Specs | `clashfx.spec` (new, 347), `mogshots.spec` (+ pet bounds), `mogshotsaspect.spec` (avatar, hat, back item and pet box on the four test frames plus 16:9), `clashscript.spec`, `firststeps.spec`, `petmotion.spec`, `clash.scenario` (no toast; any emote in any slot while the clash is on). |
| `scripts/studio/clash-fx-trace.luau` | Client trace of the world effects (what is built, when, colour and rate), for where screenshots are blank. |

`MogStage` was not changed: a clash has no pedestals (Rematch and Done are on the overlay), so there are no end pedestals to stage.

## The five open items
1. **Toast** gone for a clash (MogService, `clash.scenario` pins it).
2. **Pet in the pair bounds**: the fit now holds the pet's outer reach (home Z 2 + half width 1.5 + wander 0.9 = 4.4 studs) at its nearer depth (3 studs toward the camera). Pure and tested for 750x381, 401x778, 1375x1032, 1032x1375 and 16:9 through sweep, reveal, wash and end shots. Live (client, projecting every part of avatar and pet): 750x381 avatar+pet x 46..185 of 750 in the sweep (block starts at 185), 1032x1375 x 95..235 of 1032; the pet was never out of frame in 24 samples.
3. **Tutorial**: `clashTell` used while the clash is on; `tell` stays for rock-paper-scissors until P8.
4. **`ClashShowcase.effectFor`** drives entrance, round result and finisher (`ClashScript.showcaseEntries` -> `ClashStage`); the sweep builds nothing (spec checks every effect action stays out of the sweep).
5. **`Player:GetNetworkPing` units: seconds.** Server read in a Studio playtest: 0.0002 to 0.0005 (0.2 to 0.5 ms on a local server; as milliseconds it would be under a microsecond). The compensation in `MogService.stopCompensation` already treats it as seconds (half the lower of open and stop ping, clamped 0 to 0.12): no code change, comment added. Studio's local server cannot show a real internet ping; the Roblox docs also say seconds.

## Studio results
Lock taken `aura-clash-p7` 2026-11-14, released after the last stop (several stretches, longer than the 5 minute guideline: the filmstrip images were blank, see below).

| Check | Result |
|---|---|
| Sync | 16 changed scripts equal git before the first playtest (Rojo live); `Config` hash equal after the restore |
| Casual battle vs a regular, clash on | Pixel Pete: intro, 3 rounds, win panel, rematch window, home. No console errors; every beat within 34 ms of its plan (the 25 ms rows are the held sweep at round open, +32 to +34 as in P6) |
| Win panel | "Final", "You win!", "+10", set chip "+2.5", "455 to go", Rematch, Done and the disclosure line "Worn set bonus +25% aura, never taken." (full Space Trip set: Astro Bubble Helmet, Starry Cape, Space Corgi; server message `gained 10, setBonus 2.5`) |
| Set name sign and trim | built on the entrance of a worn full set (Snack Attack, Space Trip) |
| Calm ("Still shots") | sweep camera still at Y 8.97 from the sweep start, no drift; the cut at +1.0 s is most likely the reveal shot (both players stop by then) |
| Off ("My camera") | camera stayed at the player's own spot (99.2, 9.1, 184.2) through 3 rounds, no errors |
| Tournament to champion | `("tournament","auto")`: bracket of 4 (me, Retro Rae, Joystick Jo, Bonus Benny), both semis and the final played, champion Retro Rae; my semi ran through the clash cutscene and the cannon on the stage, no errors |
| Overlay on the four devices (`P7Check` = the preview states of `clash-overlay-check.luau`, 9 states each) | 750x381 block 380x87, 22.8 percent of the height, controls 21.0 to 28.7 percent of the area; 401x778 block 377x108, 13.9 percent, 20.1 to 26.7; 1375x1032 block 475x135, 13.1 percent, 6.8 to 9.0; 1032x1375 475x135, 9.8 percent, 6.7 to 8.9. **0 overlaps, 0 taps under 44, 0 texts under 16 px in all 36 states**; centre off by at most 1.0 px |
| Effects per rarity (traces in `aura-timing-clash-p7-playtest/README.md`) | Common: spotlight, hat glint, gold default plaque, no sparkle (cap 0); Rare: spotlight, sparkle rate 3.0, pet trail rate 3.0 and hop, hat glint, blue plaque x4; Epic: spotlight, sparkle 3.0, pet Nuzzle, glint, purple plaque x6; Legendary: spotlight, sparkle, floor ring burst, pet Orbit lap, glint and crown pop, gold plaque x7. Perfect stops pulse the rim, round wins pulse it in the winner's top rarity colour |

## Not done or not verified
- **Contact sheets (filmstrips) are missing.** Studio's 3D view came back white in every `screen_capture` (Studio not drawn: window hidden), only the UI showed; the request to bring Studio forward (computer use) was declined and the user was away. So no `filmstrip-sheet` PNGs: the effects are evidenced by text traces and numbers, not pictures. Their look (spotlight cone, ring burst size, confetti, crown size, plaque frames) is **unreviewed by eye**. A pass with Studio in front of the screen is needed.
- **The scripted rehearsal kit could not run**: Studio's Assistant HTTP allowlist refused `127.0.0.1:34891` (`HttpService request denied`), so `prepare`/`boot`/`mog_beats`... and the kit-based `overlap-audit.luau` could not install. The rehearsal rows were done by hand through `DevCommands`: casual battle vs a regular (above), tournament to champion (above), the beat lateness from the console. **Not run by script**: `arena_empty`, `standin_present`, `ring_budget`, `mog_return` (the player was seen home, no row read), the console budget, and `measure-ui.luau`/`overlap-audit.luau` (the preview-state check above stands in for the overlay only).
- **Report** was not exercised (an NPC opponent has no Report; Studio cannot host a second player). Measured in preview in P6.
- **The opponent's emote effects** are not shown: the client does not know an opponent's equipped emotes (their Common default plays). Their hat, back item and pet are read off their avatar. A server field with the equipped emote rarity would complete it (MogService, P8 or a follow-up).
- **Round-win emote effects** (sparkle burst, confetti, spotlight sweep): the flourish emote was an Epic one in the Aura slot only after the slot fix; the trace run with it had the bot win. Built and spec-checked, not seen in a trace. **Cannon trail colour** is stored (`ClashStage.cannonColor`) but the cannon double is a server clone; nothing recolours it yet.
- **Pet tricks of other players** play on their own clients only (a pet's physics belong to its owner); the local sparkle, trail and glint effects play for everyone.
- The preview checks do not cover the world frame at 1375x1032 live; the pure spec and the live 750x381 and 1032x1375 samples do.
- Playtest profile was reset and re-granted (test data store only); `Config.AuraClash.Enabled` is false in git and in Studio.

## Review fixes (aura-clash-p7, follow-up to docs/reviews/aura-timing-clash-p7-code.md)
| Finding | Fix |
|---|---|
| Major 1: rim pulse base | `ClashStage:_rimPulse` reads the room's `RingNeon` colour once (`self.rimBase`), pulses and tweens back to it; one undo restores it and cancels the tween. A Perfect and a round win at the same moment can no longer leave the neon gold. |
| Major 2: 3 Hz across the stage | `ClashFx.newFlashLimiter` / `takeFlash` (pure, sliding 1 s window, 3 flashes). Every flash source asks it when it would fire: entry layers with `flashes > 0` (skipped as a layer, never the beat), the Perfect hop burst, the roar's pops (`ClashFx.PopTimes`). Spec: the limiter, and every entry plus pops plus a Perfect burst stays at 3 or fewer in any second. |
| Major 3: pet trick counter | The serial is module-wide (`trickSerial`, never restarts), `destroy()` clears `ClashTrick` on every anchor it set, and `PetAnimator` forgets `lastClashTrick` when the attribute is nil. |
| Minor: emitters | Burst and sustained emitters are tracked in `undo` (disabled and destroyed at skip, leave or destroy). |
| Minor: BackFlare | Both tweens are kept and cancelled in the undo before the size is put back. |
| Minor: crowd glow | `ArenaCrowd.applyGlow` writes at most 15 times a second. |
| Minor: `characterAt` | The regular's rig is a humanoid model at the mark that is not a player's avatar; the one named for the opponent wins (`MogCutscene` passes the opponent's name). |
Specs: `clashfx.spec` (limiter and the source checks for the serial, attribute clear, rim base). Not re-run in Studio (the three Majors need a rim-colour and a two-match pet-hop trace, still open for L3).
