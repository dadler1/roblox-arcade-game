## Re-review 1 of `docs/reviews/aura-timing-clash-p6-ui.md` (fix commit 4e0b76f)
**Verdict: READY** for the P6 overlay and its world scene, with one Minor (pet) and one carried Major that is a separate card (the server "Aura battle!" toast, MogService, not P6). Nothing from the first review's two Blockers is open. Method: live battles against PixelPete in Studio (Full camera), flag patched true in the Studio copy of Config only and restored to false (verified: `Enabled = false` present, no `= true` left), custom devices 750x381 (viewport 749x360), 401x778 (400x757), 1375x1032 (1374x1011) and 1032x1375 (1031x1354), one battle per device (two on 1032x1375), my own stop auto-fired about every 1.15 s. All battles were lost ("Good match"), so a win panel (and the disclosure line, since the test avatar wears no full set) was not seen live.

| Finding | Status | Device and state | Evidence |
| --- | --- | --- | --- |
| Blocker 1: left avatar out of frame, right cut (tablet landscape) | closed | 1375x1032 sweep (T-e, T-f, T-g), match panel (T-i) | both avatars, hats and popcorn fully inside with margin |
| Blocker 2: match panel on empty floor (401x778, 1032x1375) | closed | 401x778 P-m, 1032x1375 TP-k | both avatars in frame, posing, ribbon, Kept strip, Rematch, Done below; nothing overlaps them |
| Major: left avatar half cut (401x778 sweep) | closed | P-f, P-g, P-i | both whole; small (about 14 percent of the height) but whole |
| Major: back item clipped at 750x381 | closed | R1-b, R1-d, R1-g | popcorn bucket fully in frame in sweep and match panel |
| Major: plates showed bare numbers | closed | all four devices (R1-c, P-g, TP-g) | plates read "93 off" and "5 off" with a gold star on the winner |
| Minor: stale "Round 2" pill after the match | closed | all four match panels | pill reads "Final" |
| Minor: Stop icon reads as a dot | closed | T-e to T-g | dark octagon with a coral bar, reads as a no-entry sign |
| Minor: disclosure line backing and 3 px gap | not verifiable live | needs a worn full set | builder measured in preview only; not seen on screen |
| Major (carried, not P6): "Aura battle!" toast over the left hat in the intro | open | 401x778 P-a/P-c, 1375x1032 T-c, 1032x1375 TP-b/TP-c | MogService:590 notice still drawn over the wizard hat; P7 per the build note, keep on the Backlog |
| New Minor: pet out of frame at moments | open | see below | |

**Pet (builder's known item): Minor.** Avatar, hat and back item are always whole in sweep, round and match shots on all four devices. The bunny hops and is half or fully out at the left edge at 750x381 (R1-c half cut; R1-g/R1-h match panel, not visible at all), at 1375x1032 (T-e half cut, T-i a sliver) and touches the edge at 401x778 (P-i, P-j). Fully in on 1032x1375 in every shot (TP-g, TP-k). Minor because the gear a player came to see is in frame and the hop is brief, but it matters to a player who just won a pet. Cheapest fix: include the pet's extent in the pair bounds or widen the landscape PairMargin. The entrance close-ups (T-c, T-d, TP-b to TP-d) deliberately crop back item and pet; they are hero shots, not the pair shots.

**Re-checks across the four devices.** Overlay block about a quarter of the height at most (750x381 about 22 to 23 percent, 95 of 436 capture px; others 10 to 15 percent, matches the builder's table). Stop at least 44 px (builder table 44, 56, 70, 70; capture consistent); text at least 16 px at design size (not re-measured with measure-ui.luau). Meter and Stop did not move in the sweep (same box in all sweep frames on every device). No overlay element overlaps an avatar in any state. The finisher cannon shot (TP-i) briefly puts the launched avatar at the screen edge, by design.

**Contact sheet** (capture ids; screen_capture returns images but cannot write to docs/, JPGs sit in the session tool-results folder as `mcp-Roblox_Studio-blob-*.jpg`). 750x381: R1-a intro close-up, R1-b sweep ready, R1-c round plates, R1-d Locked, R1-e/f cannon finisher, R1-g/h match panel. 401x778: P-a/b intro wide, P-c intro close-up, P-d/e entrance dolly (Pete hat, then Pete alone), P-f sweep, P-g round plates with Perfect, P-i Round 2, P-m match panel. 1375x1032: T-a/b intro wide, T-c/d intro close-up, T-e/f/g sweep, T-i match panel (T-h timed out). 1032x1375: TP-a intro wide, TP-b/c/d intro close-up, TP-f round plates, TP-i/j cannon finisher, TP-k match panel (first battle's panel timed out in the capture queue).

**Not verified.** A win panel and the set-bonus disclosure live; Report live (NPC opponent); Calm and Off camera modes; overlap-audit.luau and measure-ui.luau not re-run (no shell); no PNGs saved to docs/ (cannot copy files), so the builder's PNGs in `docs/reviews/aura-timing-clash-p6-ui/` were not replaced.

**Outstanding items**
| Item | Why not closed | Pack | Check that closes it |
| --- | --- | --- | --- |
| Pet out of frame at moments on landscape devices | pair fit ignores the pet | aura-timing-clash | pet extents in MogShots pair bounds or wider PairMargin; re-shoot 750x381 and 1375x1032 match panels |
| "Aura battle!" toast over the hat in the intro | MogService notice, P7 | aura-timing-clash | stop the notice in clash matches, re-shoot the intro |
| Disclosure line, win panel, Report live | needs a worn full set, a win, a second player | aura-timing-clash | scripted win with a full set worn, multi-client run |

**Screens not opened**: Battle gear panel, tournament clash match, HUD regression. **Cleanup**: playtest stopped, simulator reset (landscape, no device), custom devices removed, clash flag restored to false in the Edit copy (never saved or committed).
