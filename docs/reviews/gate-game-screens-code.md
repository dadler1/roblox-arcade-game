## Code review: gate-game-screens, commit 025c73b (review)
Lane: UI · Risk: normal · Trends brief: current (review again by 2026-12-31). No trend changed the checks.

**Verdict**: ready. There is no Blocker and no Major. There are 6 Minor findings.

**Checks**: `scripts/check.sh --summary` passed (229712 checks, 0 failed, 199 spec files). The run included uncommitted HUD files from other work. Studio was not used.

| Severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | `src/client/TableShell.luau:153` | The hint colour is still `P.mix("Steel", "Paper", 0.7)`. The brief says `P.Paper`. | The brief type line is not built. The text stays readable in the captures. | Use `P.Paper` for the hint. |
| Minor | `src/client/TableShell.luau:256-268` | `kinds` is `{ "dice", "dice" }`, so 2 free gaps get dice. The brief says Four in a Row draws dice in the first gap that fits. | The tablet Checkers capture shows 2 equal dice pairs (1 and 3). | Draw 1 pair, or change the brief. |
| Minor | `src/shared/TableLayout.luau:191-197` | The plaque fallback puts a 66 px tally in a 60 px plaque. With no plaque it returns nil. | On an upright size with no free gap, the tally goes 3 px past the plaque, or it is hidden. The brief says "Do not hide the tally". No sampled size reached this path. No spec covers it. | Add a spec for this path, or state that it cannot occur. |
| Minor | `src/client/GameStage.luau:24` with `src/shared/ArcadeLayout.luau:203` | In `wide` mode there is no backdrop. The panel is now inset, so a ring of 6 to 20 px shows the world. | On a tablet or desktop, a tap or drag in the ring goes to the world during a match. Before this commit the panel filled almost all of the screen. | Add an input sink or backdrop for the game shells in all modes, or accept it. |
| Minor | `src/client/TableArt.luau:328` | `CapturedTally` sets `IntendedOverlap` with no `IntendedScope = "inside"`. | The Studio overlap audit can hide a real overlap of the tally with a key or a word. The brief says the tally overlaps nothing. | Set `IntendedScope` to `inside`. |
| Minor | `docs/cards/gate-game-screens.md:59` | The A3 row names a `checkers` spec. No such spec file exists. The case is in `tests/specs/tablelayout.spec.luau`. The Test plan, Status and Hand-off are not filled. | The verifier cannot find the named test. | Name `tablelayout`, then fill the evidence paths. |

### Stage larger than the design (the question in the request)
- **Input mapping**: no defect found. The games use `AbsolutePosition` of the field, panel and pads. These values include the offset and the scale.
- **Panel coordinates**: pops, words, bursts and the tournament chip are children of the panel. `_panelPoint` stays correct.
- **Results and Waiting panels**: they call `GameStage.make` with no `design`. They do not change.
- **Layout input**: both shells give `design`, not the larger stage, to `compute`.
- **Touch zones**: the inset moves items toward the centre. Items move away from the corner zones.
- **Swipes**: a swipe that starts in the margin does not reach `panel.InputBegan`. This is part of the ring finding above.

### Sweep (Lune, 28 screen sizes, not only the 3 devices)
- The tally got a free gap at every size. It had no overlap with the board, items, chip or touch zones.
- On the 3 brief devices, the margin is 8.5 px or more.
- On some other sizes, the margin is less than 8 px (667x317: 7.8, 1280x662: 6.0, 320x510: 6.1). The brief sets no limit for these sizes.
- Checkers hit size at 750x381 is 47 design px on a 36 px cell. Diagonal hit areas overlap by 11 px at the corners. No hit area covers a neighbour centre at this size. At 568x262 (60 px), the overlap is 24 px and the centres stay clear.

**Acceptance criteria**
| Criterion | Result | Where |
|---|---|---|
| A1: frames inside the screen at 750x381, bottom border visible | met (spec and builder captures). The UI reviewer must confirm in Studio. | `ArcadeLayout.stageFor`, both shells, `arcadelayout.spec` |
| A2: help text readable, not capitals only | met. All help strings have 2 words or fewer, in sentence case. Size is 22.7 px at 750x381. | `GameCopy.table`, `tablelayout.spec` |
| A3: the box shows what each side took, 0 at the start | met. Seat order is correct. A king counts once. | `TableLayout.taken`, `Games/Checkers.luau:274`, `TableArt.tally` |

**Missing or untestable criteria**: no criterion covers these items. They are the tray removal in the other 2 board games, the dice count and the Checkers hit size.

**Risk checks**: not applicable (Risk normal). The diff changes no remote, save or purchase.

**Missing tests**: the plaque fallback of `TableLayout.tally`. The Checkers `MIN_HIT` value against the stage scale. The shell wiring has only source-string checks.

**Test plan**
| Row | Layer | Exists | Passes |
|---|---|---|---|
| A1 | L1 `arcadelayout`, `tablelayout` | yes | yes |
| A2 | L4 type line and G1 capture | captures are in `docs/reviews/gate-game-screens-shots/` | for the UI reviewer |
| A3 | L1 "`checkers` spec" | the case is in `tablelayout`, not in a `checkers` spec | yes |

**Quality lessons applied**: 2026-11-09 layer order (the tally is on the panel above the scenery and clear of the board). 2026-11-25 eyes-on (I opened the 3 G1 captures and the G2 phone capture). The `ui-reviewer` will do the design review lens.

**Outstanding items**
| Item | Why not closed | Pack path | Check that closes it |
|---|---|---|---|
| Hint colour and dice count differ from the brief | Minor findings | `docs/cards/gate-game-screens.md` | code change and `tablelayout` spec |
| Plaque fallback and tally audit scope | Minor findings | same | new spec case, Studio audit |
| Margin ring in wide mode | needs a design decision | same | Studio tap test on a tablet size |
| Test plan, Status and Hand-off not filled | builder step | same | pack review |

## Re-review: fix commit adc53dd (re-review pass 1 of 2)
Lane: UI. Risk: normal. Trends brief: current (review again by 2026-12-31). No trend changed the checks.

**Verdict**: ready for the code. There is no Blocker and no Major. The UI visual gate stays open because Studio was not used.

**Checks**: `scripts/check.sh --summary` passed (229713 checks, 0 failed, 199 spec files).

| Previous finding | Result | file:line |
|---|---|---|
| UI: opponent name cut upright | fixed. "PRACTICE BOT" shows in full. A spec covers it. | `src/shared/TableLayout.luau:215-219`, `tests/specs/tablelayout.spec.luau:219` |
| UI: tally off-centre | fixed for the usual counts. The margins differ by 1 px at most. See new findings. | `src/client/TableArt.luau:347-365` |
| UI and code: spare dice | fixed. Checkers has no props. Four in a Row has one dice pair. Mancala has a dish and dice. | `src/client/TableShell.luau:247-258` |
| UI: open tablet corners | fixed in the tablet capture. A closed apron fills each notch. The layers are below the board. | `src/client/TableShell.luau:200-210` |
| Code: hint colour | not fixed (Minor) | `src/client/TableShell.luau:153` |
| Code: plaque fallback | not fixed (Minor, not in this diff) | `src/shared/TableLayout.luau:192-196` |
| Code: ring round the panel in wide mode | not fixed (Minor, not in this diff) | `src/client/GameStage.luau:24` |
| Code: tally audit scope | not fixed (Minor, not in this diff) | `src/client/TableArt.luau:328` |
| Code: test name in the card pack | not checked (the pack is not in this diff) | `docs/cards/gate-game-screens.md:59` |
| UI: landscape bottom border | not proven. The 750x381 capture shows no bottom border. Studio must measure it. | `docs/reviews/gate-game-screens-shots/g1-checkers-750x381.jpg` |

| New severity | file:line | Problem | Failure scenario | Fix |
|---|---|---|---|---|
| Minor | `src/client/TableArt.luau:354-363` | With two counts of 10 or more, the wide row is 156 px in a 156 px well. The margins are 0. | Each side has 2 pieces or less. The tally covers the 3 px shadow and lip of the well. | Use a 12 px space between the pairs, or make the well wider. |
| Minor | `src/client/TableArt.luau:356-357` | Some positions are off the 3 px grid (x 13 and y 34 in the tall shape). | The pixel edges do not align with the well. | Snap to 3 px. |

**Acceptance criteria**: A1 needs Studio. A2 and A3 stay met.

**Missing tests**: no spec covers the tally positions or the notch apron.
