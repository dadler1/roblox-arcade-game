## UI review: aura Timing Clash overlay (R-0043 P6, commit 6ed1cac)
**Verdict: FIX FIRST** (and part NOT VERIFIED, see the end). The overlay itself is clean and matches the mockup numbers; the world scene around it fails on tablet landscape and on both portrait devices (avatars cut or missing). Blocker 2, Major 3, Minor 4.

Sync check: Studio's ClashLayout, ClashScript, ClashMeter, MogCutscene, Mog and Config have the same line counts as git (382, 221, 1010, 898, 1228, 2062). Hashes were NOT compared (no shell in this run, so `compare-hashes.py` could not run) and no Studio lock could be taken (no shell). No other lock file existed. The clash flag was patched true in Studio's Config copy for the run and put back (verified false, 2062 lines).

| Severity | Type | Issue | Where | Rule | Suggested fix |
| --- | --- | --- | --- | --- | --- |
| Blocker | style (world scene) | Left avatar almost fully out of frame, right avatar cut at the edge, big empty wall; same in sweep, round and match shots | 1375x1032, sweep + match panel (L3-sweep, L3-match) | brief "both avatars on screen", R10 world scene | P4 pair fit per aspect (MogShots): frame both avatars by their bounds at the viewport aspect |
| Blocker | style (world scene) | Match-panel shot looks at empty floor, no avatar visible; the verdict panel has nothing to celebrate | 401x778 (L2-match2) and 1032x1375 (L4-match) | same | winner/cannon shot must target the avatars at portrait |
| Major | overlap/clip | 401x778 sweep: left avatar about half out of the left edge (L2-sweep); at 750x381 the left avatar's popcorn back item and pet are clipped by the left edge (L1-sweep) | 401x778, 750x381 sweep | "both avatars fully visible" | move the sweep shot's pair fit inward, or widen the FOV a little |
| Major | style | The "Aura battle!" toast bar sits over the left avatar's hat for the whole intro; the brief says remove the toast bar (MogService:590, out of P6 scope, builder already noted) | 750x381 intro (L1-intro) | brief "what the real build changes" | stop the server notice in clash matches (P7 card) |
| Major | usability | Round plates show bare numbers ("17", "11", "2") beside a disc or diamond; a first-time player cannot tell they are distances and lower wins | all devices, round/perfect (L2-match, preview) | U1, U10 | add "closer wins" cue (a tiny gauge mark) or show the winner by gold only and drop the number |
| Minor | style | Score pill still says "Round 2" with filled stars after the match is over | match panel, all devices | U1 | show a "Final" or hide the round label |
| Minor | style | Stop icon reads as a plain black dot at 26 px, not a stop sign | all devices, sweep | R3 icon weight | thicker octagon or add a square mark |
| Minor | style | Disclosure line has no backing, sits 3 px above the verdict ribbon (gap under 8), cream on a bright scene is faint | tablet portrait, match-win with set worn (L4-disclosure) | R4 gap, S7 | give the line a dark pill or move it into the aura strip |
| Minor | usability | At the studio window's 749x360 viewport the block is 26.4 percent of the height with margin (24.9 at a true 381) | 750x381 window | brief number 2 | none needed on a real phone; note only |

**Contact sheet** (capture ids; the screenshot tool cannot save to `docs/`, the files sit in the session `tool-results` folder as `mcp-Roblox_Studio-blob-*.jpg`)
| Device | State | Capture | What it shows |
| --- | --- | --- | --- |
| 750x381 (749x360) | intro | L1-intro | Leave and Skip, toast over the left hat, avatars at the sides |
| 750x381 | sweep | L1-sweep | Leave, pill, meter, orange Stop, both avatars in frame (left back item cut) |
| 750x381 | match panel | L1-match | ribbon, Kept 86 strip, Rematch/Done, both avatars posing, nothing overlapping |
| 750x381 | perfect (preview over HUD) | L1-pv-perfect | gold Perfect ribbon above meter, gold winner plate with star |
| 401x778 (400x757) | sweep | L2-sweep | block at the bottom, pill under Leave, left avatar half cut |
| 401x778 | round result | L2-match | Missed (violet) and 17 (gold, star) plates |
| 401x778 | match panel | L2-match2 | ribbon, Kept 90, Rematch/Done, no avatar in view |
| 1375x1032 (1374x1011) | sweep | L3-sweep | meter and Stop centred, left avatar out of frame, right cut |
| 1375x1032 | match panel | L3-match | ribbon and strip fine, avatars cut by edges |
| 1032x1375 (1031x1354) | sweep | L4-sweep | both avatars fully in frame, block at the bottom |
| 1032x1375 | match panel | L4-match | no avatar in view |
| 1032x1375 | match-win + disclosure | L4-disclosure | the line "Worn set bonus +25% aura, never taken." above You win! (over the lobby, preview) |
Locked (green) was captured in preview only (L1-pv-locked, over the HUD): live tapping failed because the click tool did not land on Stop in time. Waiting, ready, locked, missed, perfect, match-keep were measured in all four devices through the nine preview states.

**Mockup against build** (compared to `docs/ui/aura-timing-clash-overlay.md` numbers and the builder's seven listed deviations; the mockup render PNGs were not opened)
| Device | Difference | Accepted? |
| --- | --- | --- |
| all | Leave and Report are PanelLight secondary, not flat quiet | builder deviation 1, acceptable |
| all | Overlay hidden during the intro, appears at the end (waiting) | builder deviation 2, acceptable |
| all | Own lock lamp dark after a miss | builder deviation 3, acceptable |
| 401x778, tablets | Avatars cropped or absent (the mockup shows both at the edges) | NOT accepted (Blocker above) |
| all | Stop dot icon reads as a dot | not accepted (Minor) |
| all | Battle gear panel (Wear button, crowd card) absent | builder deviation 7, a separate card |

**Rubric**
| Line | Pass/fail | Measured | Evidence |
| --- | --- | --- | --- |
| R1 sibling parity | pass | Leave 140x55 vs pill 392x55 vs Rematch/Done 232x70 equal halves (tablet portrait) | measured |
| R2 label parity | pass | one word per control, same baseline in Rematch/Done | L1-match |
| R3 icon weight | fail (Minor) | Stop octagon reads as a dot | L1-sweep |
| R4 centring/negative space | pass with Minor | block centre off 0.0 to -0.8 px; disclosure gap 3 px | audit |
| R5 safe placement | pass | block 8 px above bottom, ribbons above the block | all |
| R6 dismiss | pass | Leave present in battle, absent in match panel by design | L1-match |
| R7 same game | pass for the overlay | candy faces, outlines match the HUD (tournament pill with X in L1 reference) | L1-sweep vs HUD |
| R8 mockup match | fail | see list above | |
| R9 numbers | pass | block 380x87 (750), 376x108 (401), 475x135 (tablets); Stop >= 44 (380x44, 376x56, 475x70); no text under 16; controls 18 to 24 percent of the area per builder | preview measure, all nine states clean on all four devices |
| R10 words/immersion | fail (Blocker) at tablet landscape and portraits: the scene is the hero and the avatars are missing | | |
| R11, R12 | n/a (not an arcade game) | | |

U/S lines: U1 fails on bare plate numbers (Major); S7 faint disclosure (Minor). Reference compared: the HUD at rest (L1 reference after the battle, tournament pill with Join and X) for outline weight, radii and palette; consistent.

**Overlap audit** (own equivalent of overlap-audit.luau over the nine preview states, tagged boxes, on 4 devices): overlaps 0, off-screen 0, text under 16 px 0, TextFits false 0, taps under 44 px 0, block centred within 1 px. Meter and Stop did not move during the sweep or the camera drift (same box in L1-sweep frames). Live overlap between overlay and avatars: none seen.

**Text census**: 750x381 sweep: "Leave", "Round 1", "Stop" = 3 words (budget 20); match: "Good match", "Kept 86", "414 to go", "Rematch", "Done" = 8 words (budget 20); with disclosure 14. Pass.

**Brief and criteria**: Stop at least 44 met; text at least 16 met (disclosure TextBounds 16); controls at most a quarter of view height met at the spec size; both avatars fully visible NOT met (tablet landscape, portraits); set-bonus disclosure readable met (16 px) with Minor; no sweep motion of meter met.

**Outstanding items**
| Item | Why not closed | Pack | Check that closes it |
| --- | --- | --- | --- |
| Avatar framing at 401x778, 1375x1032, 1032x1375 | P4 camera fit, not overlay | aura-timing-clash | MogShots fit per aspect, re-run this sheet |
| Calm and Off camera modes | not driven (numbers by the builder only) | same | `mog_beats` rehearsal with each mode |
| Report button live, Locked live, round result Perfect live | click tool could not hit Stop; NPC opponent | same | multi-client run or a scripted tap |
| Filmstrip, measure-ui.luau, overlap-audit.luau, hash compare, studio lock | no shell tool in this run | same | rerun with shell access |
| Mockup render PNGs vs build compare | not opened | same | image compare pass |

**Screens not opened**: Battle gear panel, tournament clash match, Report live, Calm and Off camera, HUD regression (seen only as reference).
**Checked on**: Part 2 in Studio (Edit patch of the flag, restored; custom devices 750x381, 401x778, 1375x1032 landscape and portrait, removed; simulator stopped, playtest stopped). Part 1 not done in code beyond the build note and the brief (no shell to run lune). **Lessons applied**: whole-screen capture, measured numbers, avatars as the hero.
