## UI review: HUD round 2 (ticket readout + shop plus, bottom doors, Spin! halo, tick, door names)

**Verdict: NOT VERIFIED (code and specs only; fix first on the Major items below).** Studio was off limits (window minimised), so there is no contact sheet, no mockup-against-build compare, no overlap audit and no measure-ui run. I also had no shell: I could not run `lune run tests/run`, `git diff` or the claim and commit scripts, so I read the current files and compared them with the brief (`docs/ui/hud-doors.md`) and `hangout-ui-style`. Counts: Blocker 0, Major 4, Minor 5. Trend file: `Review again by 2026-12-31`, not yet due.

| Severity | Type | Issue | Where | Rule | Suggested fix |
| --- | --- | --- | --- | --- | --- |
| Major | style / policy | Spin! now pulses on a loop. The guide says "a prize wheel never pulses" and "HUD icons hop only on an event, never as a loop". The brief says "no repeating pulse on the paid-random door" (hud-doors.md lines 93, 165, 190). Spin! is a paid random item, so this is also an ethics point for ages 9-15. I treat Daniel's request as the approval, but it is not recorded. | Door.luau:426-471, Main.client.luau:172-175, Config.lua:416-422 | hangout-ui-style "Look"; player-motivation | Record Daniel's approval in the pack, then amend the guide and the brief (calm halo, only while affordable, off with reduced motion, 0.6 Hz). Until then `hangout-ui-style` wins. |
| Major | usability | `refreshPulse` runs on every `State.changed` and every `Modal.changed`, and `setPulse(true)` restarts the animation each time (token bump, halo snapped to PulseSmall, a new loop spawned while the old one still sleeps). Any profile update makes the halo jump, and two loops briefly tween one frame. | Door.luau:426-470, Main.client.luau:172-196 | leaked or fighting tween; U6 | Keep an `isPulsing` flag: do nothing when the state is unchanged; start a loop only on off to on. |
| Major | style | The halo ignores the ring's meaning. It fires on total tickets >= cost, but the ring counts earned tickets only (`spinLit`). A player with bought tickets sees an empty ring and a pulsing wheel, and the pulse nudges spending bought tickets on a random prize. | Main.client.luau:173 vs :160 | U1, U11; D5 in the brief | Decide with Daniel: pulse on the same earned/affordable rule as the ring, or declare the difference in the brief. |
| Major | style / icon weight | The shop "+" is a text glyph (heavy-font "+", 34 px) that replaces the drawn `plus` icon. The code comment says it is text "so the audit sees it". A lone mark needs a stroke of at least 0.2 of the square; a Fredoka plus is roughly 0.12-0.15 (white fill) before the 3 px outline. Glyph centring is also unmeasured (R4). | Main.client.luau:105-122, Config.lua:441-442 | R3, R4, S4; "never a text glyph" | Draw the plus in `DrawnIcons` (two bars, stroke at least 4/20, dark outline like the tick) and keep it a drawn icon. Fix the audit to see the icon instead. |
| Minor | overlap | Readout and "+" gap is 10 px at rest. The readout swells 12% (136 px to about 152, so 8 px each side), leaving about 2 px to the "+" for 0.18 s. This is a transient, intended near-touch, but it is under the 8 px rule. | Config.lua:439-440, UIArcade.luau:473-478 | R4 | Accept, or widen PlusGap to 12 (then LeftBound 206 needs a check: "+" ends at 204). |
| Minor | style | Config comments say 12,450 "shortens to 12.4K" on the HUD chip. By my arithmetic the HUD chip (box 76, clear 74) shows "12,450" whole at 22 px; "12.4K" only appears on the smaller chips. The brief item 1 wording is off, not the code. | Config.lua:289, UIArcade.luau:455 | accuracy | Reword the comments. |
| Minor | usability | The chip fallback drops to MinText (16) when even the short form misses 20 px (UIArcade.luau:463). "Never below 20" holds for the HUD chip with every spec value; it does not hold for the title and mini chips. | UIArcade.luau:462-467 | brief item 1 | State that the floor applies to the HUD chip, or shorten harder first. |
| Minor | style | The tick's sparkle sits at (3.4, 3.6) with 6-unit bars, which almost touches the check's outline (gap about 0.3 of 20 units, about 0.5 px at 34 px). It may merge into the arm. The outlined check reaches about 1.4 units past the 20-unit square, so at 34 px the tick pokes about 2 px past its holder. Check clipping and neighbours. | DrawnIcons.luau:84-95, Gift.luau:162, :318 | R4, S4 | Move the sparkle to about (2.6, 3) or shrink it; confirm the holder does not clip. |
| Minor | usability | The name pill is now dead code (Labels empty). On first show, `pill.AbsoluteSize.X` can be 0 inside `task.defer`, so the clamp may be off by half the pill width the first time. Harmless today. | Door.luau:210-223 | - | Fix when a label is first added. |

**Contact sheet:** NOT VERIFIED. No captures taken (Studio not used). No images saved.

**Mockup against build:** NOT VERIFIED. No built-image capture exists. The old mockup `docs/ui/hud-doors.html` predates round 2 (Spin! at the top right, 96x112); it needs the designer's update (see Brief and criteria).

**Rubric (code only; every measured number is from the Config and the specs)**
| Line | Result | Number | Evidence |
| --- | --- | --- | --- |
| R1 sibling parity | Pass (code) | Phone big 72x86 vs top 56x64 = 1.29x/1.34x; Spin! 108x122 = 1.5x/1.42x of big; tablet 1.30x/1.35x, 1.44x/1.32x. Readout 136x44 = "+" 44x44, aura chip same size. | Config.Doors, siblingparity.spec (1.4x declared, 1.5x Spin!) already updated. Gift and Goals identical (72x86). |
| R2 label parity and baseline | Pass (code) | Gift and Spin! share the bottom edge (spec). Goals is a column over Gift, same left edge. | doorlayout.spec lines 80-93. Spin! has 10 px slack between art (90) and word (22) in 122; Gift has 4 px. Possible larger gap above the word, check by eye. |
| R3 icon weight | Fail | Tick: stroke 4.4/20 = 0.22, passes. "+" is a text glyph: fail. | See Major above. |
| R4 centring / space | Not measured | Gaps 8/12/10; "+" at x 158-202, LeftBound 206. | Needs `execute_luau` centres; the "+" glyph centring is unknown. |
| R5 safe placement | Pass (code) | Bottom-left column 12 px above the bottom (phone), 190 px reserve in portrait; groups sit at 200 px inset. | Spec lines 108-124. Goals stack height 180 px on a 323 px landscape screen (y 131-311). |
| R6 dismiss | Not in scope | No new dismissible surface in this diff. | Door-opened panels unchanged. |
| R7 same game | Not verified | - | Needs the contact sheet. |
| R8 mockup match | Not verified | - | No build capture. |
| R9 numbers that must hold | Partly | Pulse period 1.6 s (0.6 Hz), transparency 0.88-0.68, none with reduced motion (Door.luau:429): code pass. Ticket number floor 20: pass for 12,450 (22 px), 99,999 (20 px at the title chip), 123,456 (shortens to "123K" at 26 px) by the spec's width estimate (estimates, not TextService). | arcadekit.spec lines 87-126. Real-font widths unmeasured. |
| R10 words | Pass | Words are unchanged: 7 doors, 7 words, no tooltips. | Config.Doors.Words; Labels = {}. |

**U/S lines:** U5/U10 unverified on device. S3 (side-by-side with the shop, results) not done. S1 note: the `White` token is used for the plus and tick, fine if it is in `UI.Colors`. Nothing else failed in code.

**Overlap audit:** NOT RUN (no Studio). Intended overlaps are marked: the halo carries `IntendedOverlap` ("the halo breathes behind the wheel"). Risk I could not test: the halo (up to 1.18x the 90 px art) extends about 8 px above the hit box top and may clip or sit over the dock; at a Goals-over-Gift column, the Gift/Goals panels may now open over the Goals door.

**Text census:** unchanged from round 1; 7 door words, no sentences. Pass.

**Brief and criteria**
| Item | Status |
| --- | --- |
| Ticket "+" 10 px right, no overlap (static) | met in code (transient swell only) |
| Number floor 20 px, spec at 750x381 | met by the spec arithmetic; needs Studio to confirm real fit |
| Goals above Gift | met (doorlayout.spec) |
| Spin! bigger with calm halo | built; conflicts with brief lines 93/165 and the guide (Major) |
| Tick chunky, sparkle on Gift | built; sparkle near-touch to check |
| Tooltips removed | met; dead pill code remains |
| Brief and mockup updated for round 2 (Spin! now bottom-right, Goals stack, tooltips) | not met: `hud-doors.md` still describes Spin! top-right, 96x112 and labels like "Prize wheels"; `ui-designer` should update it |

**Screens not opened:** all (no Studio): HUD at 750x381, 401x778, 1375x1032; Gift tile and status; Goals done-ticks; Spin! halo; the "+" button.

**Checked on:** Part 1 only (code and specs, by reading). Not run: `lune run tests/run`, `git diff`, any Studio tool, `agent-claims`/`commit-lock` (no shell); this report file is not committed. Anything else, including real font widths, cannot be signed off.

**Lessons applied:** the bar of top Roblox games; Daniel's "every door labelled, one baseline, sizes in proportion, thin check mark" (hud set rules); the rule that the guide wins over a request until it is amended.
