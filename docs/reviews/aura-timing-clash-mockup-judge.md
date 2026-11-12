# Mockup judge, round 2: aura Timing Clash (R-0043)

Designer pass on the judge v2 round 1 results (750x381 frames, 3 judgments each). Audit after the edits: exit 0, 44 frames, 0 FAIL, 8 UNKNOWN-only (match-win and match-keep on four devices: M6 contrast over the confetti, unchanged), 36 PASS, 0 WARN. Judges not re-run.

## Fixes (most frequent first)

| # | Finding (frames, votes) | What it was | Fix | Frames touched |
| --- | --- | --- | --- | --- |
| 1 | H4/H9/H10 empty dark bar in a magenta outline at 74,113,602,36 (all 11 frames; H10 3/3 on 9 frames) | The world backdrop's back-wall sign in `scene()` (a rect with a cyan inner rect). It is not in the brief (the brief says the world is the stage, no second stage; the real arena is 3D) and has no function: not the opponent's hidden track (the brief says the opponent shows only a lock lamp) and not a score. | Removed (no function, so no label). The two spotlight cones now start under the top row. | all 11 states, 4 devices |
| 2 | H5/H4 flat dark plates (missed 3/3 H5, round 3/3, perfect 1/3) and flat console (ready H4 2/3) | `.plate` was a flat gradient at 80 percent opacity; the console had no lip or gloss; the track was a dark tube with a thin ring. | Plates take the button bevel (top gloss, shine strip, inner rim, 4 px lip) at full opacity, quiet violet face, winner gold face with gold lip and glow. Console gets a 5 px lip, inner top highlight, lower shade and a 3 px trim. Track gets a glass gloss and a stronger cyan ring (also answers round H7 'hero dark'). | round, missed, perfect, ready, all console frames |
| 3 | H5/H6/H11/H12 grey Stop looks disabled, lock unclear (waiting, ready 2-3/3) | `.btn.off` flat grey. | Stop in waiting and ready is `.btn.off.lockd`: violet face with a Peach hazard stripe, a Peach padlock, thick lip, `cursor:not-allowed`; the stripe reads as wait, not as a coral go button. The three Peach start lamps (the reason, per the brief) now also show unlit in waiting, and in ready they are 12 px on the bulb strip (they were 16 px and hidden behind the track ring). Rematch's 'Waiting...' state is untouched. | waiting, ready |
| 4 | H6 icon-only controls: lock lamps, unlock circle (locked 3/3), bottom-left cluster (menu 3/3, menu-set H12 2/3) | The lamps and the crowd strip are icon-only by the pack's design; the copy list ends with 'No other words'. | Lamps: added a rim, gloss and lip so the unlit lamp reads as a lamp (locked H5). No word added. Crowd strip and the 2/3 counters unchanged: reported below. | all battle frames (lamps) |
| 5 | H7/H9 result frames: match-win 2/3, match-keep 3/3, locked H9 2/3 (order-sensitive) | The plaque title was 34 px next to a 48 px aura number and a duplicate shield (plaque and aura line); the locked console had glowing frozen bulbs, 12 ticks and lamps. | Plaque title 26 px and icon 40 px, so the aura number is the one hero; the duplicate shield in the Kept line removed (the plaque carries it). Locked: frozen bulbs no longer glow, ticks at 45 percent. | match-win, match-keep, locked |
| 6 | menu H9 3/3: Wear button overlaps the Snack Attack bar's edge | The set detail row was 44 high with 6 px of border, so the 44 px Wear button overflowed it by 6 px. | Row 54 high, 6 px right padding; Wear stays 84x44 and sits inside. | menu, menu-set (all devices) |
| 7 | menu H7 3/3 lit tile and pink title compete | Selected tile glow 12 px at .6. | Glow 8 px at .45 (gold border and tilt keep it selected). The tilted pink title is the window-family tab and stays. | menu, menu-set |

## Not fixed, and why
- **H12 'no word says what to do' on the timing bar (locked, missed, round, sweep, waiting), the 2/3 counters and the crowd/gear icon strip (menu 3/3, menu-set 2/3), the Missed plate 'nothing to tap' (H6/H12):** a word or tooltip would be new copy; the pack's exact-copy list ends 'No other words' and the brief's cover-the-words test says lamps, band and needle teach it. The result frames have no action by design (auto 1.6 s). Needs a decision from Daniel.
- **Tilted title tab / lit tile competition (menu H7)** only softened; the tab shape is the window family's.
- **Top-left 30x30 square, 'words N' label, empty black top band:** the Roblox top-bar stand-in (`data-skip`), ignored as instructed.

## Question for Daniel
Allow one short persistent word on the gear panel's icon strip (for example 'Crowd') and a one-word caption under the lock lamps? Not added without a copy change.

## Round 1
Judge aggregate, copied from `scripts/mockjudge/out/aura-timing-clash-judges/aggregate.txt`.

aggregate: warning: judge 3/anchor-first/menu-l H3: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted
aggregate: warning: judge 2/anchor-first/menu-set-l H3: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted
aggregate: warning: judge 2/anchor-first/menu-set-l H7: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted
aggregate: warning: judge 2/anchor-first/menu-set-l H9: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted
aggregate: warning: judge 2/anchor-first/menu-set-l H12: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted

## locked-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 74,113,602,36: empty dark bar in pink outline nested inside stage, plain rectangle in rectangle |
| H5 | 6 | 7 | 6 | 1/3 | pass | judge 3/frame-first: 694,271,32,34: unlock circle icon is flat dark with no bevel or shine |
| H6 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 692,270,32,32: small unlock icon with no word, unclear meaning |
| H7 | 8 | 8 | 8 | 0/3 | pass |  |
| H9 | 6 | 6 | 8 | 2/3 | DEFECT (order-sensitive) | judge 1/frame-first: 14,246,722,124: bottom console crowded, timing bar, dots, lock icons and button packed tight |
| H10 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 74,113,602,36: empty bar looks like a placeholder box |
| H11 | 6 | 7 | 6 | 1/3 | pass | judge 3/frame-first: 14,246,722,124: thin neon outline and darker flat fills versus chunky glossy reference panels |
| H12 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 64,268,622,36: timing bar with no word explaining what to do |

## match-keep-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 6 | 6 | 6 | 2/3 | DEFECT | judge 3/anchor-first: 75,113,602,38: plain dark bar nested in a pink-outlined rectangle, flat and empty, unlike glossy b |
| H5 | 8 | 8 | 7 | 0/3 | pass |  |
| H6 | 8 | 8 | 8 | 0/3 | pass |  |
| H7 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 299,265,182,56: Kept, 28 and +0.5 compete with Good match title for first look |
| H9 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 75,112,600,38: empty dark bar with no content looks like a missing element |
| H10 | 6 | 6 | 5 | 3/3 | DEFECT | judge 2/anchor-first: 75,112,600,38: empty placeholder bar, no timing marker or content shown |
| H11 | 6 | 6 | 7 | 0/3 | pass |  |
| H12 | 8 | 8 | 7 | 0/3 | pass |  |

## match-win-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 8 | 8 | 6 | 1/3 | pass (order-sensitive) | judge 2/anchor-first: 15,246,720,122: result panel is a thin-outline dark rectangle, flatter than the chunky reference w |
| H5 | 8 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H6 | 8 | 8 | 8 | 0/3 | pass |  |
| H7 | 6 | 6 | 6 | 2/3 | DEFECT | judge 2/anchor-first: 299,265,50,56: +1 competes with You win! (68,314,128,40) and the duel stage for first look |
| H9 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 75,113,600,36: empty dark bar on the stage looks like a missing track or placeholder |
| H10 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 75,113,600,36: empty bar placeholder with no content inside |
| H11 | 8 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H12 | 8 | 8 | 8 | 0/3 | pass |  |

## menu-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 6 | 8 | 6 | 1/3 | pass (order-sensitive) | judge 2/anchor-first: 353,147,84,71: selected tile slightly larger and tilted vs 82x68 siblings; Wear 619,298 sits over  |
| H4 | 8 | 8 | 8 | 0/3 | pass |  |
| H5 | 8 | 6 | 8 | 0/3 | pass (order-sensitive) |  |
| H6 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 45,296,296,52: bottom-left icon cluster has no word; unclear purpose |
| H7 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 351,146,84,71: lit selected tile and pink title 48,97,198,40 compete; no single hero |
| H9 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 351,298,354,46: Snack Attack bar crowded, Wear button overlaps its right edge |
| H10 | 8 | 8 | 8 | 0/3 | pass |  |
| H11 | 8 | 8 | 8 | 0/3 | pass |  |
| H12 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 351,146,354,146: grid of 2/3 counters unexplained without reading; purpose unclear to a child |

## menu-set-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H4 | 6 | 6 | 8 | 0/3 | pass (order-sensitive) |  |
| H5 | 6 | 6 | 6 | 0/3 | pass |  |
| H6 | 8 | 8 | 8 | 0/3 | pass |  |
| H7 | 6 | 6 | 6 | 1/3 | pass | judge 1/frame-first: 353,147,352,144: eight equal gear tiles and the left slots compete; no single hero |
| H9 | 8 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H10 | 8 | 8 | 8 | 0/3 | pass |  |
| H11 | 6 | 6 | 6 | 0/3 | pass |  |
| H12 | 6 | 6 | 6 | 2/3 | DEFECT | judge 1/frame-first: 45,297,296,46: group icon row with greyed paw chip is unexplained without reading |

## missed-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 6 | 6 | 7 | 2/3 | DEFECT | judge 3/anchor-first: 25,318,343,44: Missed plate is flat dark, no gloss, unlike glossy gold score plate beside it |
| H5 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 25,317,343,46: Missed plate is a flat dark rectangle with no bevel or shine. |
| H6 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 380,314,347,52: no button or main action visible; score plate is not a clear tap target. |
| H7 | 6 | 6 | 7 | 1/3 | pass | judge 1/frame-first: 379,314,348,52: 7 score bar competes with the fighters and timing bar for first look |
| H9 | 8 | 8 | 7 | 1/3 | pass | judge 2/anchor-first: 74,113,602,36: empty dark bar looks like missing content between the fighters. |
| H10 | 6 | 6 | 5 | 3/3 | DEFECT | judge 2/anchor-first: 74,113,602,36: blank empty bar reads as a placeholder; top-left 14,14,30,30 is a bare dark box. |
| H11 | 8 | 8 | 8 | 0/3 | pass |  |
| H12 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 25,317,343,46: Missed with a diamond is unclear to a child; nothing obvious to tap. |

## perfect-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 8 | 6 | 8 | 1/3 | pass (order-sensitive) | judge 1/frame-first: 74,113,602,36: plain dark bar nested in pink outlined rectangle, flat empty panel unlike glossy ref |
| H5 | 6 | 6 | 7 | 1/3 | pass | judge 1/frame-first: 380,315,346,46: right score tile is a flat dark rectangle with no shine or bevel |
| H6 | 8 | 8 | 7 | 0/3 | pass |  |
| H7 | 6 | 6 | 7 | 0/3 | pass |  |
| H9 | 8 | 8 | 7 | 1/3 | pass | judge 3/anchor-first: 75,113,600,36: empty dark bar under the Round pill looks like a placeholder |
| H10 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 75,113,600,38: empty dark bar above stage looks like placeholder with no content |
| H11 | 6 | 6 | 6 | 0/3 | pass |  |
| H12 | 6 | 6 | 6 | 1/3 | pass | judge 1/frame-first: 64,268,622,38: timing track with tiny ticks and marker; unclear what a child should tap |

## ready-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 6 | 6 | 6 | 2/3 | DEFECT | judge 3/anchor-first: 15,246,720,124: panel with nested bars and track rectangles, thin outlines unlike chunky reference |
| H5 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 23,314,704,48: Stop bar is grey and muted, looks disabled, low pop versus reference's bright actio |
| H6 | 6 | 6 | 7 | 2/3 | DEFECT | judge 2/anchor-first: 23,314,704,48: main Stop action is grey with lock icon, not unmistakable as the lit action |
| H7 | 8 | 8 | 7 | 1/3 | pass | judge 3/anchor-first: 26,318,700,46: grey Stop bar is dull; the hero meter at 64,268,622,36 is dark and weak |
| H9 | 8 | 8 | 7 | 1/3 | pass | judge 2/anchor-first: 0,0,750,57: empty black top band with dark square and tiny text, looks unfinished |
| H10 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 74,113,602,36: empty dark bar with no content; reads as placeholder |
| H11 | 6 | 6 | 6 | 2/3 | DEFECT | judge 3/anchor-first: 26,318,700,46: flat grey Stop button lacks the chunky saturated gloss of the reference buttons |
| H12 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 23,314,704,48: locked grey Stop button leaves a child unsure whether to tap it |

## round-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 74,113,662,36: plain dark bar nested in outlined rectangle, flat compared with glossy reference wi |
| H5 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 25,317,343,56: left score tile is a flat dark rectangle with no bevel or shine |
| H6 | 6 | 7 | 6 | 2/3 | DEFECT | judge 2/anchor-first: 74,113,662,36: empty bar with no label; purpose unclear. No tap or main action button is visible |
| H7 | 6 | 6 | 8 | 2/3 | DEFECT (order-sensitive) | judge 1/frame-first: 65,268,622,40: timing bar hero is dark and low-contrast; fighters at 150,125,450,105 compete for fi |
| H9 | 8 | 8 | 6 | 1/3 | pass (order-sensitive) | judge 2/anchor-first: 0,0,750,57: empty black band at top with dim box; wasted space while the middle is dense |
| H10 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 14,14,30,30: dark placeholder square at top left, unlabelled grey block |
| H11 | 6 | 7 | 6 | 0/3 | pass |  |
| H12 | 6 | 5 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 330,270,90,36: timing bar with tiny markers; a child would not know what to tap |

## sweep-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 75,113,600,36: plain dark bar nested in a pink-outlined rectangle, looks like an empty placeholder |
| H5 | 6 | 6 | 6 | 2/3 | DEFECT | judge 1/frame-first: 74,113,602,36: opponent bar is a flat dark rectangle with no depth |
| H6 | 8 | 7 | 8 | 1/3 | pass | judge 1/frame-first: 557,84,24,28: padlock icons unexplained, no word; lock meaning unclear to child |
| H7 | 8 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H9 | 6 | 7 | 6 | 2/3 | DEFECT | judge 2/anchor-first: 75,113,600,36: empty bar above the stage; stage characters look sparse and small |
| H10 | 6 | 6 | 4 | 3/3 | DEFECT (order-sensitive) | judge 2/anchor-first: 75,113,600,36: empty dark bar with no content reads as a placeholder |
| H11 | 6 | 6 | 6 | 1/3 | pass | judge 1/frame-first: 26,317,698,42: Stop button gloss and thin outline differ from chunky reference buttons |
| H12 | 6 | 7 | 6 | 2/3 | DEFECT | judge 2/anchor-first: 63,268,624,40: timing track with gold zone and marker unexplained without reading |

## waiting-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 74,113,602,36: plain dark bar in pink outline nested rectangle, flatter than other glossy elements |
| H5 | 6 | 6 | 5 | 3/3 | DEFECT | judge 2/anchor-first: 23,314,704,48: grey Stop bar looks flat and disabled, little pop |
| H6 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 23,314,704,48: Stop is greyed with a lock, main action not unmistakable |
| H7 | 8 | 8 | 7 | 0/3 | pass |  |
| H9 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 74,113,602,36: empty bar above the stage; top strip 0,0,750,57 is empty black |
| H10 | 6 | 6 | 5 | 3/3 | DEFECT | judge 2/anchor-first: 74,113,602,36: empty placeholder-like bar with no content |
| H11 | 6 | 6 | 6 | 1/3 | pass | judge 3/anchor-first: 23,314,704,48: grey flat Stop lacks the chunky saturated gloss of reference buttons |
| H12 | 6 | 6 | 5 | 3/3 | DEFECT | judge 2/anchor-first: 74,113,602,36: empty bar unexplained; locked Stop and lock icons at 25,275,700,90 unclear |

## Round 2 aggregate (3-judgment mode, 11 frames at 750x381, run by the PO after the round 2 fixes)

Defect lines 46 (round 1) to 17 (round 2); mean line median 6.75 to 7.34; lines under 8: 62 to 33. No frame was judged on 401x778, 1375x1032 or 1032x1375 (judge cost); the 6 UNKNOWN match frames on those devices are settled by eye only. Remaining DEFECT rows are mostly H12 (no word: the pack's copy list ends 'No other words'), grey result plates (H5, 'never a loss colour') and the locked Stop (H5/H6).

aggregate: warning: judge 1/frame-first/match-keep-l H3: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted
aggregate: warning: judge 1/frame-first/match-keep-l H9: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted
aggregate: warning: judge 1/frame-first/match-keep-l H12: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted
aggregate: warning: judge 2/anchor-first/ready-l H5: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted
aggregate: warning: judge 2/anchor-first/ready-l H6: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted
aggregate: warning: judge 2/anchor-first/ready-l H12: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted
aggregate: warning: judge 1/frame-first/ready-l H5: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted
aggregate: warning: judge 1/frame-first/ready-l H6: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted
aggregate: warning: judge 1/frame-first/waiting-l H5: defect claimed without a pixel box (x,y,w,h) in the evidence: not counted

## locked-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 8 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H5 | 8 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H6 | 8 | 8 | 8 | 0/3 | pass |  |
| H7 | 8 | 7 | 8 | 0/3 | pass |  |
| H9 | 8 | 7 | 8 | 1/3 | pass | judge 3/frame-first: 15,266,720,50: timing bar and dots strip cramped; lock icons nearly touch bar edges |
| H10 | 8 | 8 | 6 | 1/3 | pass (order-sensitive) | judge 2/anchor-first: 329,268,92,36: timing bar zone is a muddy brown block, looks placeholder-like |
| H11 | 8 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H12 | 6 | 6 | 6 | 2/3 | DEFECT | judge 2/anchor-first: 690,268,40,40: small unlocked padlock chip unexplained without reading |

## match-keep-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 6 | 6 | 7 | 0/3 | pass |  |
| H4 | 8 | 8 | 7 | 0/3 | pass |  |
| H5 | 8 | 8 | 8 | 0/3 | pass |  |
| H6 | 8 | 8 | 8 | 0/3 | pass |  |
| H7 | 8 | 8 | 8 | 0/3 | pass |  |
| H9 | 6 | 6 | 7 | 1/3 | pass | judge 3/anchor-first: 15,246,720,122: result panel is dense, Kept row and Rematch sit tight in the lower band |
| H10 | 8 | 8 | 8 | 0/3 | pass |  |
| H11 | 8 | 8 | 7 | 0/3 | pass |  |
| H12 | 8 | 6 | 8 | 0/3 | pass (order-sensitive) |  |

## match-win-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 8 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H5 | 8 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H6 | 8 | 8 | 8 | 0/3 | pass |  |
| H7 | 8 | 7 | 8 | 1/3 | pass | judge 1/frame-first: 299,265,140,56: +2 sparkle and +1.2 chip are small; hero unclear versus Rematch and fighters |
| H9 | 8 | 7 | 8 | 1/3 | pass | judge 3/frame-first: 559,256,168,104: Rematch and Done buttons stacked with 8px gap and 12px edge; right cluster feels t |
| H10 | 8 | 8 | 8 | 0/3 | pass |  |
| H11 | 6 | 7 | 6 | 0/3 | pass |  |
| H12 | 8 | 8 | 8 | 0/3 | pass |  |

## menu-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 6 | 8 | 1/3 | pass (order-sensitive) | judge 1/frame-first: 351,143,85,71: first gear tile is 84x71 vs 82x68 mates; Round 3 slot at 45,218 dashed differs from  |
| H4 | 8 | 8 | 8 | 0/3 | pass |  |
| H5 | 8 | 8 | 7 | 0/3 | pass |  |
| H6 | 6 | 6 | 7 | 1/3 | pass | judge 1/frame-first: 263,303,78,40: dark paw slot chip in bottom-left and right rows has no word, unclear meaning |
| H7 | 6 | 6 | 6 | 1/3 | pass | judge 3/anchor-first: 351,143,354,146: gear grid and loadout tiles compete; no single hero draws the eye first. |
| H9 | 8 | 8 | 8 | 0/3 | pass |  |
| H10 | 8 | 8 | 8 | 0/3 | pass |  |
| H11 | 8 | 8 | 8 | 0/3 | pass |  |
| H12 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 45,296,296,52: unlabelled group of tiny icons and a locked paw slot; child cannot tell what it mea |

## menu-set-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 7 | 7 | 7 | 2/3 | DEFECT | judge 2/anchor-first: 531,143,84.3,70.8: selected tile is larger than its 82x68 group mates |
| H4 | 8 | 8 | 8 | 0/3 | pass |  |
| H5 | 6 | 7 | 6 | 0/3 | pass |  |
| H6 | 8 | 8 | 8 | 0/3 | pass |  |
| H7 | 6 | 6 | 6 | 1/3 | pass | judge 1/frame-first: 353,144,352,144: 8 equal gear tiles and 4 slots, no clear hero; eye has no single focus |
| H9 | 8 | 7 | 8 | 1/3 | pass | judge 1/frame-first: 45,144,660,200: dense grid of tiles with tight 8px gaps, crowded |
| H10 | 8 | 8 | 8 | 0/3 | pass |  |
| H11 | 8 | 8 | 8 | 0/3 | pass |  |
| H12 | 6 | 6 | 6 | 2/3 | DEFECT | judge 1/frame-first: 45,296,296,48: row of person and small icons with no word; child cannot tell purpose |

## missed-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 8 | 8 | 8 | 0/3 | pass |  |
| H5 | 6 | 6 | 6 | 2/3 | DEFECT | judge 3/anchor-first: 26,317,342,52: Missed plate is a dull grey slab, little gloss versus reference buttons |
| H6 | 6 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H7 | 8 | 6 | 8 | 1/3 | pass (order-sensitive) | judge 1/frame-first: 330,270,92,34: timing bar hit zone is dim and small, hero does not pop |
| H9 | 8 | 8 | 8 | 0/3 | pass |  |
| H10 | 6 | 6 | 7 | 2/3 | DEFECT | judge 3/anchor-first: 63,268,624,38: timing track mostly empty dark bar with small band, looks sparse |
| H11 | 6 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H12 | 6 | 6 | 6 | 2/3 | DEFECT | judge 2/anchor-first: 15,245,720,125: lock icons and timing bar unexplained without reading; no clear tap action |

## perfect-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 8 | 8 | 7 | 0/3 | pass |  |
| H5 | 8 | 8 | 7 | 1/3 | pass | judge 2/anchor-first: 381,316,344,46: right score bar is flat grey-purple, little gloss or bevel |
| H6 | 8 | 8 | 8 | 0/3 | pass |  |
| H7 | 8 | 8 | 8 | 0/3 | pass |  |
| H9 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 14,246,722,122: bottom console crowded, bar and score tiles nearly touching |
| H10 | 8 | 8 | 8 | 0/3 | pass |  |
| H11 | 6 | 8 | 6 | 0/3 | pass (order-sensitive) |  |
| H12 | 6 | 6 | 7 | 2/3 | DEFECT | judge 2/anchor-first: 62,268,626,38: timing bar with tiny markers unexplained to a child |

## ready-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 8 | 8 | 7 | 0/3 | pass |  |
| H5 | 6 | 6 | 6 | 1/3 | pass | judge 3/anchor-first: 25,316,700,46: Stop button is a striped grey slab, looks disabled/flat, not a lit main action |
| H6 | 6 | 6 | 6 | 1/3 | pass | judge 3/anchor-first: 25,316,700,46: main Stop action is dull grey with a padlock; not unmistakable |
| H7 | 8 | 8 | 8 | 0/3 | pass |  |
| H9 | 8 | 8 | 8 | 0/3 | pass |  |
| H10 | 8 | 8 | 8 | 0/3 | pass |  |
| H11 | 8 | 8 | 7 | 0/3 | pass |  |
| H12 | 6 | 6 | 6 | 2/3 | DEFECT | judge 3/anchor-first: 63,268,624,40: timing bar with tiny ticks and gold zone is unexplained without reading |

## round-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 6 | 6 | 6 | 1/3 | pass | judge 3/frame-first: 25,316,345,46: score plate is flat grey-lilac with thin outline, weaker gloss than the glossy neon  |
| H5 | 6 | 6 | 6 | 2/3 | DEFECT | judge 1/frame-first: 26,317,342,44: score plate looks flat grey with little bevel or shine |
| H6 | 8 | 8 | 8 | 0/3 | pass |  |
| H7 | 8 | 7 | 8 | 1/3 | pass | judge 3/frame-first: 60,268,628,40: timing bar hero is dark and the sliver is tiny; characters and score plates compete |
| H9 | 8 | 8 | 8 | 0/3 | pass |  |
| H10 | 8 | 8 | 6 | 1/3 | pass (order-sensitive) | judge 2/anchor-first: 62,268,626,38: timing bar track is mostly empty dark strip with tiny hit zone, reads unfinished |
| H11 | 6 | 6 | 6 | 1/3 | pass | judge 3/frame-first: 25,316,345,46: muted grey plate and thin outlines lack the chunky gloss of the wheel reveal referen |
| H12 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 22,268,684,38: lock icons and timing bar unexplained without words; child unsure what to tap |

## sweep-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 8 | 8 | 8 | 0/3 | pass |  |
| H5 | 8 | 7 | 8 | 0/3 | pass |  |
| H6 | 8 | 8 | 8 | 0/3 | pass |  |
| H7 | 8 | 8 | 8 | 0/3 | pass |  |
| H9 | 6 | 7 | 6 | 2/3 | DEFECT | judge 2/anchor-first: 320,100,110,80: empty purple gap between round pill and stage; lock icon at 556,84,26,28 floats un |
| H10 | 8 | 8 | 8 | 0/3 | pass |  |
| H11 | 8 | 7 | 8 | 0/3 | pass |  |
| H12 | 8 | 8 | 6 | 1/3 | pass (order-sensitive) | judge 2/anchor-first: 556,84,26,28: floating pink lock icon unexplained to a child; small lock icons at 692,270,34,34 al |

## waiting-l (3 judgments)

| Line | Median | Frame first | Anchor first | Defect votes | Result | Evidence | 
| --- | --- | --- | --- | --- | --- | --- |
| H3 | 8 | 8 | 8 | 0/3 | pass |  |
| H4 | 6 | 6 | 7 | 0/3 | pass |  |
| H5 | 6 | 6 | 6 | 2/3 | DEFECT | judge 2/anchor-first: 26,318,698,44: Stop bar is a dim striped slab, reads flat and disabled, low pop |
| H6 | 6 | 6 | 7 | 2/3 | DEFECT | judge 3/anchor-first: 25,318,700,44: Stop is locked and greyed, main action not unmistakable |
| H7 | 8 | 8 | 8 | 0/3 | pass |  |
| H9 | 8 | 8 | 8 | 0/3 | pass |  |
| H10 | 6 | 6 | 7 | 2/3 | DEFECT | judge 2/anchor-first: 345,125,60,40: VS text alone between figures; 330,270,90,34 timing strip looks like muddy brown pl |
| H11 | 6 | 6 | 7 | 0/3 | pass |  |
| H12 | 6 | 6 | 6 | 3/3 | DEFECT | judge 2/anchor-first: 22,268,50,50: small lock circles with no words, unclear to a child |
