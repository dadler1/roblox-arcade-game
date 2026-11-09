# Judge v2 on ui-art-and-content (R-0039, T6)

Mockup `docs/ui/ui-art-and-content.html`, rubric `docs/product/hangout-ui-rubric.md`, protocol `docs/product/judge-v2.md`. The Haiku scores in `docs/reviews/ui-art-and-content-mockup-judge.md` are void for the pass gate; its "Pack changes needed" and "Not drawn" lists were the design record. Chrome 157, `run.mjs` output in `scripts/mockjudge/out/ui-art-and-content/` (PNGs not committed), judges' files in `judges-r1/` and `judges-r2/` there.

## 1. Audit (measured lines, every frame)

**Result: 20 frames, 0 FAIL, 0 UNKNOWN, 0 WARN, exit 0** (was 12 of 14 frames failing before the first fix). The page's own old audit line also reports no FAIL.

| Rule | Before | What was wrong | Fix |
| --- | --- | --- | --- |
| M1 overlap | 0 (only after sprites were tagged `data-icon`: coin stack, text and icon in one button) | The two coins of the Medium pack overlap by design; the Buy button had text on both sides of the coin | Second coin carries `data-layer`; button words wrapped in their own spans |
| M2 centring | 0 (after tagging: Style tabs and Buy buttons) | The audit leaves a control's own bare text out of "content", so an icon-and-word control was measured by its icon alone (see tool bugs) | Words wrapped in a span in every icon-and-word control (More games, Back to top, Buy, tabs) |
| M3 clipping | 6 to 12 frames | Scrolled-out rows and chips are fully cut by `overflow:hidden` parents | `data-scroll` on the three list viewports and the chip row (declared, listed under Exemptions) |
| M4 text 16 px | 1 frame | The pressed tile was drawn at `scale(.96)`, so its text measured 15.4 px | Pressed state drawn with a deeper inset, a sun ring and no scale |
| M5 taps 44 | 0 | all 44 or more | Close X got `aria-label` (stops the X1 hint) |
| M6 contrast | 0, no UNKNOWN | no text sits on a sprite | none |
| M7 gap scale 4/8/12/16/24 | 14 of 14 frames | Gaps of 2, 3, 6, 10 px (tile art to text 6, name to sub line 2, cabinet rows 6, row gaps 10, rail 6, card 2) | All moved onto the scale: 8, 4, 8, 12, 8, 4. Landscape wheel cabinet widened from 690 to 714 so the odds chips (70% Common) keep room after the 8 px gap |
| M8 | n/a | no screen or field | none |

Exemptions listed by the audit (no `data-skip` anywhere): `data-scroll` on 3 elements (How to Play viewport, Snack Bar viewport, Style chip row), `data-layer` on 1 (the second coin of the Medium pack). Marks added: `data-frame` on all 20 frames, `data-icon` on every sprite, wheel and the padlock (the audit does not count a CSS-sprite `<i>` as an icon otherwise).

## 2. States drawn for this run (from the old "Not drawn" list)

Six frames added, all pass the audit: `f-snack-port`, `f-snack-wide`, `f-aura-port`, `f-aura-wide`, `f-shop-port`, `f-shop-wide` (the 1375x1032 ones shown at half size, audited at true size). Portrait Snack Bar is reduced: four rows (the mockup has four snacks), no scroll thumb, Buy button 108 wide, caption on two lines. Portrait Shop stacks each pack's Buy button under the name (the 150 px button cannot sit beside "Ticket Pack (Medium)" in 377). The wide frames reuse the landscape windows, centred. Not drawn (the pack does not ask): Odds detail panel, Emotes and Backs tab states, How to Play at 1032x1375, Style on 1375x1032. The twelve frames `f-htp-land2`, `f-htp-wide`, `f-wl-port`, `f-snack`, `f-snack2`, `f-snack-wide`, `f-aura-port`, `f-aura-wide`, `f-style`, `f-shop2`, `f-shop-port` and `f-shop-wide` were audited but never judged (see section 3).

## 3. Judged lines

Sample (`sample.mjs` printed the first 8 frames in file order because every frame had 0 findings, which left out Aura, Style and Shop; I chose 8 by hand): `f-htp-land`, `f-htp-port`, `f-wl-land`, `f-wl-wide`, `f-snack-port`, `f-aura`, `f-style2`, `f-shop`. Two anchors per frame as the protocol says: H4 H5 H11 against the built wheel reveal (`wheel-reveal-750x381.jpg`, `-1375x1032.jpg` for the tablet frame), H3 H6 H7 H9 H10 H12 against `top-game-3.png`. Three `mockjudge` judgments per frame and anchor (judge 1 frame first, judge 2 anchor first, judge 3 alternating by frame), fresh agents each round. Round 1: 48 judgments. Round 2 (after fixes, the last allowed): `f-style2`, `f-wl-land`, `f-shop` on both anchors and `f-wl-wide` on the wheel-reveal anchor only (its cabinet look changed; its other lines did not), 21 judgments. Frames not changed after round 1 keep their round-1 numbers.

Aggregate (median of the judgments; defect votes in brackets when 1 or more; `*` = round-2 value; `<` marks a median of 6, i.e. below the anchor):

| Frame | H3 | H4 | H5 | H6 | H7 | H9 | H10 | H11 | H12 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| f-htp-land | 8 | 8 | 8 | 8 | 6 < | 6 < (1/3) | 6 < | 6 < | 8 |
| f-htp-port | 8 | 8 (1/3, order 6/8) | 8 (order 6/8) | 8 (order 6/8) | 6 < | 8 | 8 | 6 < (1/3) | 8 (order 6/8) |
| f-wl-land* | 8 | 6 < (2/3) | 8 | 8 (order 7/9) | 6 < (1/3) | 6 < (2/3) | 8 | 6 < (1/3) | 8 |
| f-wl-wide* (H4 H5 H11 round 2, rest round 1) | 8 | 6 < (3/3) | 6 < (3/3) | 6 < | 6 < | 6 < (3/3, round 1) | 6 < | 6 < | 8 |
| f-snack-port | 8 | 6 < | 6 < | 8 | 8 | 6 < (1/3) | 8 | 6 < (1/3) | 8 |
| f-aura | 8 | 6 < | 6 < | 8 (order 6/8) | 6 < | 9 | 8 | 6 < | 8 (1/3, order 6/8) |
| f-style2* | 6 < | 6 < (2/3) | 6 < (3/3) | 8 | 6 < | 6 < (3/3) | 6 < (2/3) | 6 < (1/3) | 8 |
| f-shop* | 8 | 8 | 8 | 8 | 8 | 9 | 6 < (anchor-first 7) | 6 < | 8 |

Every median is 6 or more in both orders (the lowest per-order median is 5 in round 1 for `f-shop` H10, fixed: round 2 gives 6 and 7).

**Pass verdict: not clean.** `aggregate.mjs` marks every line "pass" because it confirms a defect at 4 votes, which three judgments can never reach (see tool bugs). Read with the strict majority the protocol describes (2 of 3), these defects stand after round 2, each with the judges' box:

| Frame | Line | Votes | Box (x,y,w,h in the PNG) and what the judges said |
| --- | --- | --- | --- |
| f-style2 | H5 | 3/3 | 137,79,111,44: the unselected chip is a flat dark plate with little lip or gloss |
| f-style2 | H9 | 3/3 | 127,133,250,270: cards and chips tightly packed, little air (every gap is on the 4/8 scale) |
| f-style2 | H4 | 2/3 | 127,133,121,131: cards read as plain rectangles in the panel, thinner outline than the reference |
| f-style2 | H10 | 2/3 | 256,79,110,44: the chip row still reads as cut off (it scrolls by design) |
| f-wl-land | H4 | 2/3 | 126,120,120,28: odds chips are nested dark rectangles inside the card |
| f-wl-land | H9 | 2/3 | 126,120,120,24: four odds chips stacked tight beside the pie |
| f-wl-wide | H4, H5 | 3/3 each | 162,585,235,160 and 162,640,235,50: cards and odds chips flatter and thinner than the reveal |
| f-wl-wide | H9 | 3/3 (round 1, not rejudged) | 0,0,1375,1032: a modal in the middle of a huge empty floor |

Effect of the round-1 fixes (round 1 to round 2 defect votes): `f-shop` H10 had a 5 in anchor-first order and 1/3 votes, now 6 and 7 with 0 votes; `f-style2` H4 3/3 to 2/3, H11 2/3 to 1/3, H10 3/3 to 2/3; `f-wl-land` H4 2/3 to 2/3 and H11 2/3 to 1/3 (the cabinet look did not clear H4); `f-wl-wide` H4 and H5 went from 1/3 to 3/3 (the judges' evidence is the same nested, thin-edged cards: not cleared, perhaps worse).

### Gap to the anchor (median 6 or 7, no defect confirmed by the tool's rule)

| Line | Frames at 6 or 7 | Evidence from the judges |
| --- | --- | --- |
| H11 Same game | every judged frame | windows and cards have a thinner outline and softer gloss than the reveal; the mockup's palette is a lighter navy and a bright pink window edge against the reveal's near-black body (0,0,750,323; 37,125,327,570; 12,186,378,406) |
| H4 One family | f-wl-land, f-wl-wide, f-snack-port, f-aura, f-style2 | rectangle in rectangle (window, cabinet, chip); chips and rows have a thinner edge than buttons |
| H5 Pop | f-wl-wide, f-snack-port, f-aura, f-style2 | odds chips, Style chips and Snack rows quieter than the Spin and Buy buttons |
| H7 Hierarchy | f-htp-land, f-htp-port, f-wl-land, f-wl-wide, f-aura, f-style2 | equal tiles or three equal cabinets, no single hero (29,79,684,214 on the wheel list) |
| H9 Negative space | f-htp-land, f-wl-land, f-wl-wide, f-snack-port, f-style2 | tight tile and chip gaps; a large empty floor under a small window (0,600,401,178; 0,0,1375,1032) |
| H10 Complete | f-htp-land, f-wl-wide, f-style2, f-shop | tab and chip rows look cut off; Shop art thin beside the reference's rich cards |
| H3, H6, H12 | f-style2 (H3 6), f-wl-wide (H6 6) | chip widths differ with their words; odds chips are small without a key at tablet scale |

## 4. What changed after the judges (round 1 evidence boxes)

- Style chips: chips 111 wide with 8 px padding, inset 10 px from the edges, so the row shows whole chips and a 10 px fade strip no longer covers a chip. When Epic is on, the row scrolls to Rare and Epic (the old row cut the selected chip under the fade).
- Wheel cabinets (all three layouts): dark fill like the reveal's card, 3 px edge in the wheel's tier colour (blue, purple, gold, the reveal's rarity edge), a top gloss band; odds chips 4 px apart (was 3); landscape window 714 wide (was 690).
- Shop: art plate 56 and rows 72 high (was 48 and 64), coins 44 and 34 (was 36 and 30).
- Not changed because the evidence is the design or a question for Daniel: the odds chips' size on the landscape cabinet, the empty floor on the tablet frames, rows quieter than buttons.

## 5. Questions for Daniel (no copy invented)

1. **Landscape wheel list pie at 80 px against 96 px.** The reveal-sized look needs the pie at 96 or more, which needs the odds chips off the cabinet (behind the Odds button). That is an art and design decision; the product owner asked for an odds key, so the mockup keeps the chips on the card and the pie at 80. The judges' H7 on this frame (no hero, 6) and H9 (chips stacked tight, 6) come from it.
2. **"Odds"** and **"Auto (Full)"** are existing game copy. Rename "Odds" to "Chances" or add an icon, and "Auto (Full)" to "Auto"? Left as is.
3. **Tablet windows float in a big floor** (`f-wl-wide` H9 3/3 in round 1, Snack, Aura and Shop wide frames not judged). A UIScale of about 1.4 on the big screens would fill the floor; it is a pack change.
4. "R$" on the Shop buttons is unexplained for a 10-year-old; the pack text stays.
5. Portrait Snack caption leaves the single word "it." on its second line; the copy is existing, so no change.

## 6. Final pack changes needed

| Pack row | Pack says | Mockup now does | Why |
| --- | --- | --- | --- |
| Criterion 1, tile text | name 15, sub line 11, "Cafe, 2 players" | name 16, sub line 16, "2 players" or "1 player"; names wrap to two lines in an 80 px column; art to text gap 8, name to sub line 4 | 16 px rule and the 4/8/12/16/24 gap scale |
| Criterion 1, narrow art | plate 40, sprite 28 | plate 52, sprite 40 over name and count; tile 160x110 | sprite 40 or more |
| Layout, How to Play landscape | panel 520, dots hint | panel 518, 44 px "More games" or "Back to top" button 8 px under the viewport | dots are not a 44 px target |
| Layout, How to Play wide | 3 columns, 4 rows | 4 columns, 3 rows, window 686, no More button | tablet presence |
| Pressed tile | pop 0.94 | pressed state drawn without a scale (inset, sun ring, darker gradient); the real pop may scale for 0.2 s | a scaled pressed tile measured 15.4 px text |
| Criterion 2, wheel cabinet landscape | pie 68, chips as built | window 714 (was 690), pie 80, name and cost on top, odds column of four chips 4 px apart, Spin 109x44 beside Odds 84x44; dark card with tier-coloured 3 px edge and top gloss | text 16 px, chip room, reveal family look |
| Criterion 2, portrait and wide | pie 92, 240 | unchanged; four two-line chips (percent over rarity word); gap 8 (portrait) and 12 (wide) between cabinets | 16 px text, scale |
| Wheel can't-afford state | none | cost in red, Spin greyed "Need 400" | disabled state needs a reason |
| Odds chips | chips as built | tier-coloured dark chips with a bar, with the rarity word | a key a child can read |
| Criterion 3, Snack Bar | viewport 2 rows = 136, caption 22 | unchanged; row gap 12, Buy 124 wide (108 portrait), "Buy <coin> 10", can't-afford row; portrait: four rows, caption on two lines, no thumb | rule and states |
| Criterion 4, Aura Battles | two switches in 2 columns | same on landscape; portrait and wide: one column; label "Show aura" (was "Hide aura", the builder inverts the flag); state words Off and On; switch 68x36 | double negative |
| Criterion 5, Style | chips 44 high, one row, fade 28 px | chips 111x44 with 16 px text, inset 10 px, fade strips 10 px at the edge that has hidden chips; rail four tabs, gaps 8; empty state Spin 120 | no chip under a fade |
| Criterion 6, Shop | footer under 12 words, 14 px, coral buttons | footer 16 px; rows 72 high with a 56 px art plate; Medium pack is the hero ("Best value"); portrait stacks the Buy button under the name; unavailable state | one hero, art size |
| Colours | white on coral and purple | ink text on coral; darker purple under white; arcade tile green deepened | 4.5:1 |
| Close X | 30 | drawn 44x44 | 44 px |
| Copy added or changed (PO decides) | | "More games", "Back to top", "Buy", "Need 400", "Common/Rare/Epic/Legend", "Best value", "Unavailable", "Not available right now.", "Need 5 more tickets", snack descriptions, "Off/On", "Show aura", Style card names, "2 players", "1 player" | unchanged from the earlier log |

## 7. Tool bugs and observations (for the judge-v2 owner)

1. **`aggregate.mjs` cannot confirm a defect in the 3-judgment mode.** `defectVotes` is a fixed 4, so with 3 judgments every line "passes" however many judges report a defect (here 3 of 3 on six lines). The threshold should be a strict majority of the judgments in the directory.
2. **M2 leaves a control's own bare text out of its content** (`b.el !== c` in `run.mjs`), so an icon-and-word button is centred by its icon alone and reports 50 px off centre; a text node on each side of an icon also produces one union text box that overlaps the icon (false M1). Worked around by wrapping words in spans.
3. **M3 "spills out of" checks a partly visible scrolled text box against its raw rect**, so a half-visible chip in a `data-scroll` row fails against the panel. Worked around with whole-chip layout; the visible part (`b.v`) is the right box to compare.
4. **A CSS sprite (`<i>` with a background image) is not an icon** unless it carries `data-icon`; without it M1, M2 and X1 never see the game art.
5. **`sample.mjs` ties**: with every frame at 0 findings it printed the first 8 in file order (no Aura, Style or Shop). It should spread by surface when the counts tie.
6. The `mockjudge` concurrency limit (20 subagents, shared with other operators) refused 8 and then 11 launches in one message; waves of 7 to 10 worked.
7. Another operator overwrote my scratch file `edit2.py` in the shared scratchpad folder (not my out folder); use a unique file name.

## 8. Cost observed

69 judgments (48 + 21), each 15.5k to 18.0k subagent tokens as reported (mean about 16.9k), about 1.17M tokens in judges; the two-anchor rule doubles the usual per-frame cost (6 judgments per frame in 3-judgment mode, about 100k per frame). The orchestrator's own work (audit fixes, 6 new frames, two scripts, this log) is on top and is not in that number.
