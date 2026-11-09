# Judge v2 log: docs/ui/ui-arcade-followups.html (R-0041)

Operator: judge-v2 operator, 2026-11-08. Protocol: `docs/product/judge-v2.md`, `scripts/mockjudge/README.md`. Outputs: `scripts/mockjudge/out/ui-arcade-followups/` (audit, PNGs, `judges-r1/`, `judges-r2/`, `v9/` anchors; not committed).

**Calibration status.** The arcade rubric (`docs/product/arcade-retro-rubric.md`, A1 to A15) and its anchors are NOT calibrated for judge v2. `docs/reviews/judge-v2-calibration.md` covers the window-family fixture only. The [M] audit is the hard gate; the [J] numbers below are indicative. The old Haiku scores in `ui-arcade-followups-mockup-judge.md` are void for the pass gate; only its "Pack changes needed" table and "inherited from v9" list are used as the design record.

**Verdict: audit PASS (8 of 8 audited frames, every rule); judge FAIL. 20 of 104 [J] cells (8 frames x 13 lines) have a confirmed defect or a median/order score under 6 after the 2 allowed rounds. None can be closed by a local mockup fix; see "What is left".**

## 1. Mockup tagging (done first)

- `<meta name="mockjudge-gap-scale" content="3,6,9,12,15,18,24">`.
- Each audited frame is a `data-frame` view (750x325 or 401x720: the safe area under the Roblox bar, as the verify-2 share table measures it) holding the lit screen (`data-screen`, 708x311 or 387x684) at (21,7) or (7,18). The view is a plain dark bezel stand-in with no text. `data-field` is on the play-field box of each frame, so M8 measures screen share and field fill.
- `data-skip` only on placeholder labels inside the field and scenery boxes ("field 453x270 (unchanged)", "6 sprites (art)", "gauge (art)", "coin door (art)", "side scenery"): 12 distinct elements, so the tool raises a WARN (more than 5). No UI text is skipped.
- `data-min-fill="82"` on the Run and Escape 750x381 field (82 percent; the pack's allow-list accepts 82.5; WARN listed). No `data-layer` or `data-scroll` was needed.
- The 9 "Before" frames are today's build, kept for comparison, and carry no `data-frame`: they are not audited or judged. The "states" sheet (708x414, pads and keys up, hover, pressed) is a `data-frame` without a screen (M8 N/A).
- Frame names follow `<game>-<device>-<state>` so `sample.mjs` can parse them.

## 2. Audit ([M], `run.mjs`)

First run: 10 frames, 10 FAIL. M6 contrast: the cream "X" on the Leave key face (3.4:1) in all 8 screens and the states sheet, and BLAST/JUMP/LEFT/RIGHT on the teal pads (3.5:1, 2.4:1 on hover). M2: pad icon-and-word block 1.5 px low (the label's line box was 21 px, its text box 27 px). Everything else (M1, M3, M4, M5, M7, M8) passed at once.

Fixes (real, no exemptions): key face #FF2E3E to #C8202F (hover #D81E2E, pressed #A8121F); pad face #1B8F9A to #136F79 (hover #177A85, pressed #0E5A63); pad label line-height 21 to 27 px.

| Rule | Final result (all 8 screens + states sheet) |
| --- | --- |
| M1 overlap | ok on every frame |
| M2 centring | ok (the 1.5 px pad finding is fixed) |
| M3 clipping | ok |
| M4 text under 16 px | ok (all type is 24 px) |
| M5 taps under 44 px | ok (Leave key hit area 45 px; pads 105 to 183 px) |
| M6 contrast | ok, no UNKNOWN anywhere |
| M7 gaps | ok on the 3 px scale |
| M8 shares | ok (Run and Escape 750 field fill 82 percent declared) |

Exemptions listed by the audit: 12 data-skip (placeholder labels), 1 data-min-fill 82, `.hit` areas. WARNs: more than 5 data-skip elements; data-min-fill 82 lowers the limit (Daniel's allow-list, R-0041 (2)).

## 3. Judging

Sample (`sample.mjs --max 8`): 7 frames (worst of each surface). I added `run-escape-750x381-after` as the 8th: the sample's tie-break (larger area) picked the 401 frames, leaving the landscape pad layout (the UI-38 change) unjudged. 3-judgment mode (judge 1 frame-first, judge 2 anchor-first, judge 3 alternating by frame), `brief.mjs --rubric arcade`, `mockjudge` agents (about 17.2k tokens each).

Anchors (clean 1:1 v9 frames exported from `docs/ui/arcade-hud-juice.html` with `--frames .dev` into `out/ui-arcade-followups/v9/`): Snake 401 and Basket Toss 401 use `anchors/arcade-snake-401x778.png`; Run 401 and Mountain Racers 401 use v9 Run 401 (no v9 Racers or Basket portrait exists); Bagel 401 uses v9 Bagel 401; Run 750 and the states sheet use v9 Run 750; Brick 750 uses v9 Brick 750.

**Deviation from the built prompt (documented).** I appended one note to every prompt: "the reference is the approved v9; report a defect only if the frame is WORSE than the reference on that line; ignore the placeholder boxes labelled (unchanged) or (art)". The built prompt cannot say that, and the mockup's play fields are placeholders while v9's are real art. Judges still flagged placeholder regions (below).

Rounds: round 1 judged 8 frames (24 judgments). Fixes at the evidence boxes, then round 2 re-judged the 6 frames that changed or were order-sensitive, with fresh judges (18 judgments). Two rounds is the limit; the last state is reported. Total 42 judgments, about 0.72M subagent tokens (about 17.2k each), plus the orchestration.

### Changes made after round 1 (round 2 = fresh judges)

| Change | Why (round-1 evidence) | Effect in round 2 |
| --- | --- | --- |
| Basket 401 and Run 401 top bar: TIME shows hourglass plus number without the word, centred between SCORE and the Leave tab (x 228) | A13 confirmed 3/3 on Basket 401 ("top strip crowded, score and time tight against the close button", 7,20,387,38); Run 401 A13 6 | Basket 401 A13 8 (0 of 3 defects). Run 401 A13 still 6 in the anchor-first order, 0 defects |
| Title plate (all 401 frames): 3 px cyan rules (was 6), cream text (was cyan), 48 px line | A7 3/3 Basket 401 and 2/3 Snake 401 and Bagel 401 ("cyan title banner pulls the eye from the field", 16,94,369,52) | Basket 401 A7 6 (no defect), Snake 401 A7 8; Bagel 401 and Run 401 A7 still 2/3 |
| Bagel 401 YOU/THEM plaques: 180x120 at y 498 (was 180x96 at y 531), content lower | A5 3/3 ("empty blue gap between field and score plates", 8,490,384,60) | The gap moved: A5 still 3/3, now "empty band below the plates" (8,636,384,60). Not fixed |
| Brick 750 and Racers 401: no change; rerun with fresh judges (Brick order-sensitive 4 vs 7; Racers re-judged because the plate style changed) | | Brick A5 6 (5/6) 1/3, A7 3/3 (new vote, was 1/3). Racers went from 0 defect votes on every line to 3/3 on A5 and A6 with only the plate restyle: round-to-round judge noise |

## 4. Final aggregate per frame and line

Cell: median (frame-first / anchor-first), defect votes of 3. **D** = confirmed (strict majority, 2 or more of 3). **low** = median or an order under 6. Round shown in the header. Run 750 and the states sheet were not changed, so their round-1 result stands.

| Line | basket 401 (r2) | run 401 (r2) | snake 401 (r2) | bagel 401 (r2) | racers 401 (r2) | run 750 (r1) | brick 750 (r2) | states (r1) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A1 | 8 (7/8) 0/3 | 6 (6/6) 1/3 | 6 (6/8) 0/3 | 6 (4/7) 1/3 **low** | 8 (8/7) 0/3 | 6 (6/6) 0/3 | 6 (6/8) 0/3 | 8 (8/8) 0/3 |
| A2 | 8 (8/6) 1/3 | 6 (8/6) 2/3 **D** | 8 (8/6) 0/3 | 6 (6/6) 3/3 **D** | 6 (6/7) 2/3 **D** | 8 (8/8) 0/3 | 6 (5/8) 2/3 **D** | 8 (8/8) 0/3 |
| A3 | 6 (6/6) 0/3 | 8 (8/8) 0/3 | 6 (6/8) 1/3 | 8 (6/8) 1/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 9 (8.5/9) 0/3 |
| A4 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 |
| A5 | 6 (7/6) 0/3 | 6 (6/6) 3/3 **D** | 6 (6/8) 2/3 **D** | 6 (4/6) 3/3 **D** | 6 (6/6) 3/3 **D** | 6 (6/6) 0/3 | 6 (5/6) 1/3 **low** | 8 (8/8) 0/3 |
| A6 | 8 (8/8) 0/3 | 6 (6/7) 1/3 | 8 (8/8) 0/3 | 6 (6/7) 1/3 | 6 (6/6) 3/3 **D** | 8 (8/7) 0/3 | 8 (7/8) 0/3 | 8 (8/8) 0/3 |
| A7 | 6 (7/6) 0/3 | 6 (8/6) 2/3 **D** | 8 (7/8) 1/3 | 6 (4/6) 2/3 **D** | 6 (6/6) 1/3 | 8 (8/8) 0/3 | 6 (5/6) 3/3 **D** | 8 (8/8) 0/3 |
| A9 | 8 (8/6) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/7) 1/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 |
| A10 | 8 (8/8) 0/3 | 6 (6/6) 3/3 **D** | 6 (6/6) 2/3 **D** | 6 (6/7) 2/3 **D** | 6 (6/7) 2/3 **D** | 6 (6/6) 3/3 **D** | 8 (8/8) 0/3 | 8 (8/8) 0/3 |
| A11 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 |
| A13 | 8 (8/6) 1/3 | 6 (8/6) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 | 6 (8/6) 1/3 | 8 (8/8) 0/3 | 8 (8/8) 0/3 |
| A14 | 8 (8/6) 0/3 | 6 (6/6) 1/3 | 8 (7/8) 1/3 | 6 (4/6) 2/3 **D** | 6 (6/7) 1/3 | 6 (8/6) 0/3 | 6 (6/8) 0/3 | 8 (8/8) 0/3 |
| A15 | 8 (7/8) 0/3 | 8 (8/7) 0/3 | 8 (7/8) 0/3 | 6 (6/7) 1/3 | 8 (8/7) 0/3 | 6 (6/6) 0/3 | 8 (7/8) 0/3 | 8 (8/6) 0/3 |

Lowest score per line across frames (either order): A1 4 (Bagel 401, one frame-first judgment), A2 5 (Brick 750), A3 6, A4 8, A5 4 (Bagel 401), A6 6, A7 4 (Bagel 401), A9 6, A10 6, A11 8, A13 6, A14 4 (Bagel 401), A15 6. Lines A8 and A12 are [M] and passed.

Pass rule applied: every [M] rule passes (true) and every [J] line has a median of 6 or more in both orders with no confirmed defect (false for the 20 cells marked **D** or **low**).

## 5. Confirmed defects and what they are (round 2, final)

| Line | Frame | Votes | Evidence box (frame PNG px) | This mockup or v9? |
| --- | --- | --- | --- | --- |
| A10 Purpose | Run 401 | 3/3 | 16,149,369,56 "REACH THE DOOR" plate repeats the objective | This mockup, by design (UI-37 how-to row). Decision for the PO |
| A10 | Run 750 | 3/3 | 27,248,90,27 COMBO and BEST labels "duplicate the icons" | This mockup, by design (UI-38 words on icons). Decision for the PO |
| A10 | Snake 401, Bagel 401, Racers 401 | 2/3 each | 16,582,369,60 SWIPE/EAT/AVOID; 104,160,190,58 FIRST TO 3; 16,142,369,58 FINISH FIRST | This mockup, by design (UI-37 bands with a purpose) |
| A5 Reference layout | Run 401, Racers 401 | 3/3 | 10,450,380,90 and 10,470,380,70 "empty region with only placeholder text" | Placeholder artifact: the coin-door and gauge art boxes are labelled "(art)" in the mockup and drawn in the build (v9 Run 401 has them) |
| A6 Complete | Racers 401 | 3/3 | 10,470,380,70 "gauge art area empty" | same placeholder artifact |
| A5 | Bagel 401 | 3/3 | 8,636,384,60 empty band below the YOU/THEM plaques | This mockup (the deck band was refilled but the plates do not fill it); v9 Bagel had corner scores on the table |
| A5 | Snake 401 | 2/3 | 16,75,369,53 SNAKE plate plus art strip "crowd the top" | Mixed: plate is this mockup, fruit strip is inherited art |
| A7 Focus | Run 401, Bagel 401 | 2/3 | 16,82,369,52 title plate "pulls the eye" | This mockup (the marquee plate has no v9 counterpart; the plate was already thinned in round 2) |
| A7 | Brick 750 | 3/3 | 36,88,120,144 four plaques (LEVEL, LIVES left; BRICKS, COMBO right) pull the eye | This mockup (v9 has two plaques; LIVES and COMBO were added) |
| A2 Silhouettes | Run 401, Bagel 401, Racers 401, Brick 750 | 2/3 to 3/3 | 16,149,369,56; 16,516,180,120; 16,75,369,54; 36,88,120,66 "rectangle in a rectangle" | Mixed: plaque and plate style is v9's (the Brick plaque, same 114x66 shape); plates are this mockup's |
| A14 One arcade | Bagel 401 | 2/3 | 8,20,384,680 wood frame and stacked plates | Inherited (the wood rim and blue table are v9) plus the stacked plates |

Judges flagged the placeholder boxes despite the note. The mockup's play fields are flat placeholders, so any [J] line that reads field art (A1, A5, A6, A14) is pulled down. That is a property of this mockup's structure, not of the HUD.

## 6. Gap to the anchor (median 6 or 7, no confirmed defect): where Daniel should look

| Line | Frame (median, orders) | Evidence |
| --- | --- | --- |
| A1 Retro read | Run 401 6, Snake 401 6, Run 750 6, Brick 750 6 | "smooth flat teal buttons and smooth fonts, less pixel-chunky" (Run 401 16,549,180,102); pad glyphs are smooth-edged polygons (inherited from v9 pads) |
| A3 Pop | Basket 401 6, Snake 401 6 | AIM/HOLD/SHOOT and SWIPE/EAT/AVOID cells "look flat, no bevel or pressed state" (Basket 401 16,160,117,58; Snake 401 16,582,117,60): the cells have a 3 px lip but no pad bevel; they are labels, not controls |
| A5 Reference layout | Basket 401 6, Run 750 6 | side columns hold only plaques, "empty" lower-left and lower-right (inherited from v9) |
| A6 Complete | Run 401 6, Bagel 401 6 | 10,447,380,100 empty region below the field (placeholder); empty band under the plaques |
| A7 Focus | Basket 401 6, Racers 401 6 | 16,76,370,52 title plate and keys "pull the eye" |
| A13 Breathing room | Run 401 6 (8/6), Run 750 6 (8/6) | order-sensitive; Run 750: BLAST pad, COMBO label and counter stacked (27,156,111,120) |
| A14 One arcade | Run 401, Racers 401, Run 750, Brick 750 at 6 | plates and plaques versus strips: the stat treatment differs by layout (inherited split: strip on Basket and Run, plaques on Snake and Brick) |
| A15 Child test | Bagel 401 6, Run 750 6 | FIRST TO 3 "needs reading"; Run 750 has words next to icons |

## 7. Tokens and tool observations

- Judging: 42 judgments at about 17.2k tokens each (17.0k to 17.4k measured), about 0.72M, in line with the 0.53M-per-loop estimate for about 8 frames plus one repeat round. Operator context on top.
- **Tool bug 1 (`aggregate.mjs`):** `defectVotes` is fixed at 4 (the 6-judgment rule), so in the documented 3-judgment mode a defect can never be "confirmed": a line with 3 of 3 defect votes prints "pass". I used a strict majority (2 of 3) and said so. Needs `ceil((n+1)/2)`.
- **Tool bug 2 (`sample.mjs`):** the tie-break (larger frame area) drops landscape frames of the same surface; Basket, Run and Snake 750 were not sampled although they carry the UI-38 layout.
- **Tool gap 3 (`brief.mjs`):** no way to add a per-review note (placeholders, "same game v9 as reference"); I appended text to the generated prompts.
- **Tool gap 4:** the concurrency limit (20 subagents) is shared with other operators; batches of 9 or fewer were needed. Judge `tasks-*.json` has no batching.
- **Noise:** with 3 judgments a median moves with one vote (Racers 401 A5 and A6 went from 0 to 3 defect votes after a plate restyle that touched neither). The aggregate's order-sensitive flag fired on 22 of 104 cells. Treat single-order ("low") cells as unconfirmed.
- The v9 anchor frames the earlier review used (`ui-arcade-followups-mockup-frames/v9/`) are page captures with captions; the clean ones come from `run.mjs --frames .dev`.

## 8. What is left (not fixable by a local fix, rounds exhausted)

1. **A10 versus R-0041:** the words next to icons (UI-38), the marquee how-to row and objective plates (UI-37) are what R-0041 asks for; judges read them as filler because v9 has none. The rubric line A10 or the requirement has to give. PO decision.
2. **A5 and A6 on Run 401 and Racers 401** are the "(art)" placeholders; they clear when the mockup shows the coin door and gauges (or when the build is judged from a Studio capture).
3. **Bagel 401** (A5, A7, A14) and **Brick 750** (A7, A2) are open: a deck band that fills, and four plaques versus two.
4. Inherited from v9, listed not fixed: smooth pad glyphs (A1), side-plaque versus strip split (A14), landscape side columns (A5), wood rim and blue table (A14).

## 9. Pack changes needed (the mockup now does; the PO updates the pack)

Rows from the old table that still stand: UI-40 key in its own 48x48 tab; one-cell objective (REACH THE DOOR, FINISH FIRST); label inside the pad; pad and key states; decals in stat cream; Snake 750 plaques; plaques 120x66 with cream labels; shared edges x 9 to 378; title bar without a nested rectangle; Snake 401 plate y 57; Bagel title in the plate; POWER meter 24x30 segments. New or changed in this pass:

| Pack row | Pack says | Mockup now does | Why |
| --- | --- | --- | --- |
| Leave key colour | face #FF2E3E, cream X | face #C8202F (hover #D81E2E, pressed #A8121F), bevel shadow #7A0C18 | M6: cream on the old red was 3.4:1 (4.5 needed) |
| Pad colour | face #1B8F9A | face #136F79 (hover #177A85, pressed #0E5A63), shadow #0B4A53; label line box 27 px | M6 3.5:1 (2.4:1 on hover); M2 1.5 px off centre |
| Stats on 401 (Basket, Run) top bar | icon + word + value everywhere | TIME is hourglass + number, no word (x 228); SCORE keeps star + word; bottom COMBO and BEST keep words | A13 confirmed 3/3: the strip holds two words and the Leave tab with 9 to 12 px gaps. Needs the PO to accept one wordless stat |
| Title plate (marquee) | 6 px cyan rules, cyan text | 3 px cyan rules, cream text, 54 px high (line 48) | A7 "pulls the eye"; one text colour (A9) |
| Bagel Tennis 401 plaques | 180x96 at y 531 | 180x120 at y 498, content from y 24 | A5 gap above the plaques (the band below is now the gap) |
| Audit marks | none | `data-frame` per audited frame inside a 750x325 or 401x720 view, `data-screen`, `data-field`, `data-skip` on 12 placeholder labels, gap scale 3/6/9/12/15/18/24 | judge v2 tagging; M8 needs the view |
| Allow-list | Run and Escape 750x381 at 82.5 percent | declared as `data-min-fill="82"` (WARN) | Daniel's allow-list entry (R-0041 (2)) |
