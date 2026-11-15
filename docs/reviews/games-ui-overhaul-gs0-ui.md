## UI review: games-ui-overhaul GS0 (game shell) and K0 kit fixes - Part 1 (offline)

Reviewer: ui-reviewer, 2026-11-02. **Part 1 only: no Studio tool was called** (another session holds the Studio lock). No shell or Bash tool was available either, so I did not run `scripts/check.sh` or `lune run tests/run gamelayout`; the pure-layout arithmetic below is hand-checked against `GameLayout.luau`. **Part 2 is pending the Studio lock.**
Trends: `docs/trends.md` header read; `Review again by` is 2026-12-31 (not past). The ui-designer guidance used was "design for no chat, first 3 minutes legible without reading, results readable in 3 seconds". It changed what I checked in one way: every turn, side and urgency cue was tested for a non-colour twin (ring + words + number + sound). It created no conflict with `hangout-ui-style`.
frontend-design skill: loaded. Applied as the design-review lens (table below); what it changed in my checks: I judged the shell's cards against the "identical rounded cards" default and the ring against "does structure carry meaning".
Quality lessons applied (`docs/quality-lessons.md`): no overlap (2026-11-02, declared `IntendedOverlap`), usability and style match, bar of top Roblox games, frame contrasts with what it holds (rim/ring), plus-button row (none in the shell: pass), drawn icons never text glyphs, ask approvals in chat (nothing new to ask), palette row (no raw colour in the shell: pass).
Files read: `src/client/GameShell.luau`, `GameFx.luau`, `DrawnIcons.luau`, `UI.luau` (chunkyButton, ROLES, setButtonState, bezel, pill), `UIArcade.luau` (ticketStub, bulbs), `src/shared/GameLayout.luau`, `GameCopy.luau`, `GameFxRules.luau`, `LeaveConfirm.luau`, `ArcadeKit.stubFontSize/formatShort`, `Config.GameShell`, `tests/specs/gamelayout.spec.luau` (head) and `drawnicons.spec.luau`, the pack `docs/cards/games-ui-overhaul.md`, the brief `docs/ui/games-ui-overhaul.md` (the HTML mockup was not opened: no browser step offline).

**Verdict: fix first.** 3 Blockers, 7 Major, 13 Minor from code alone. The pure layout, the two-tap Leave and the contrast of the shell's text are sound. What blocks it is the live frame tree: the shell builds the brief's intended overlaps without declaring them, one live parenting differs from what the spec models, and the old long footers now land in small Hint boxes.

**Quality score** (Clarity / Feedback / Reward / Visual appeal / Motivation / Mobile / Polish / Immersion / Text load; target 4 or more everywhere): Shell as built **4 / 4 / n.a. (3) / 3 / 5 / 3 / 3 / 3 / 4**. Visual appeal, Mobile, Polish and Immersion are under the bar. Reasons: stand-in icons and flat identical cards (Va); fixed-pixel rects for exactly three devices, no resize (Ma); undeclared layers and an unconverted-game status pill (Pc); the hero (the board) is not converted yet, so the shell is only a frame (Im).

### Findings
| Sev | Type | Issue | Where | Rule broken | Suggested fix |
|---|---|---|---|---|---|
| **Blocker** | overlap | The shell builds five of the brief's intended overlaps and **declares none of them**. Only `StatusPill` carries `IntendedOverlap`. The audit reads the attribute on the element or an ancestor, so these will fail Part 2: (1) the `TurnRing` holder's bulbs vs the `Avatar` (siblings in the card; the bulbs' rects reach into the avatar's 44 px square at the diagonals); (2) `Seconds` badge vs the ring bulbs and avatar; (3) `SideChip` vs the ring and avatar; (4) `DrainBar` (white, ZIndex 5) vs the `Leave` button while armed; (5) the layout's `Bezel` is a stroke, so it is fine. `GameLayout.Reasons` already holds the exact strings and the spec whitelists them, but the Instances never get them | GameShell.luau:221-257 (ring, badge, chip), 307-311 (drain) | No overlap; brief "Intended overlaps" (reasons must match word for word) | `holder:SetAttribute("IntendedOverlap", GameLayout.Reasons.ring)` on `TurnRing` (its bulbs are descendants, so one mark covers them); `Reasons.seconds` on the `Seconds` badge; `Reasons.sideChip` on `SideChip`; `Reasons.drain` on `DrainBar`. Add a spec that reads GameShell.luau and asserts each created part name has a SetAttribute with a `GameLayout.Reasons` value |
| **Blocker** | overlap | Portrait solo games (Basket Toss, Run and Escape) put their two pills **inside** the card in `GameLayout` (`soloP`: pill rects have `parent = Card`), but `addPill` parents the `UI.pill` to `self.panel`. In the live tree the pill is a painting sibling of the painting `Card`, and the audit counts sibling overlap, so Card vs Pill fails on 401x720 although the spec (which models them as children) passes | GameShell.luau:376-387; GameLayout.luau:377-392 | No overlap (live tree must equal the spec's tree) | When `rect.parent` is a card, parent the pill to that card's frame and position it relative to the card (`placeIn(pill.frame, rect, cardRect)`), the same way `_card` does for its parts |
| **Blocker** | overlap/usability | `setFooter` writes the **games' old long strings** into the new small `Hint` boxes on phone landscape. Mancala ("Most stones in your store wins. Ending in your store gives you another turn.", 14 words, 77 characters) goes into a 132x44 box: about 15 characters a line at 16 px, so about 6 lines (about 114 px) in 44 px. Four in a Row ("You are red. Connect four in any direction.", 44 characters) goes into 180x52: 3 lines, about 57 px, over by about 5 px, and it says "Connect four", which `design.md` forbids. The hint label is `TextScaled` with a 16 px floor, so it cannot shrink: it overflows (audit: text overflow, a Blocker) and over-runs the text budget (brief: 5 words) | GameShell.luau:165-174, 430-434; Games/Mancala.luau:365; Games/FourInRow.luau:212 | Text overflow = Blocker; text budget; `design.md` | Until GS2 converts the boards, ignore the game's string: `setFooter` shows `GameCopy.boardHint(self.start.gameType)` (5 words, already in `GameCopy`) and drops the rest. Add the two worst strings to the layout spec as text-fit cases |
| Major | usability | Layout is fixed pixel rectangles for exactly three devices and is computed once. `narrowLayout` hard-codes Play at 385 wide and a column that totals 665 px for Checkers; `shortLayout` places Play at `8 + rail + 8` and the right rail at `safe.w - 8 - rail`. On a 375x667 phone in portrait (safe 375x609): the column is 56 px too tall and starts at y = -28, so the Bar and **Leave sit off the top of the screen**; Play (385) is wider than the content (359) and clips about 13 px each side. On 667x375 landscape (safe 667x317) rails + Play = 718 > 651, so the right rail (and Leave) overlaps Play. On a wide phone (932x430, safe 932x372) the gap between Play and the right rail grows to about 190 px, so Leave floats far from the board. `GameShell.new` reads `AbsoluteSize` once and never listens: rotating a phone or resizing a window mid-game leaves a stale layout | GameLayout.luau:542-556, 625-731; GameShell.luau:88-93 | `hangout-ui-style` "scale and constraints", U5 (off-screen), safe area | Aspect-fit Play to the width and the height left after the fixed rows, and centre the rail + Play + rail group on short mode; rebuild on `AbsoluteSize` change (debounced). Add 667x317, 932x372 and 360x582 safe areas to `gamelayout.spec` as "must not leave the safe area" cases |
| Major | usability | **Mountain Racers has no player display** while the shell is open. The race family's rects are `Chip1..4` and no `Card1/2`, and `GameShell.new` only builds cards for `Card<i>` or `Card`, so racers' names and faces vanish (the old shell showed plates). Interim, but it is a loss of information until GS5 | GameShell.luau:157-162; GameLayout.luau:606-618, 671-678 | U1, relatedness (brief: racer chips) | Build the chips from the `Chip` rects now (place, avatar, short name; `GameLayout` already returns the parts), or keep the old plates for the race family until GS5 |
| Major | usability/overlap | The interim **StatusPill** covers the top of Play: 36 px high, 6 px from the top, centred, over the game's own art (Brick Buddies "Level 2" over the top brick row; Bagel Tennis "0 - 0" over the court's top; Mountain Racers "Time 12.3s" over the 3D view; Snake "Fruit: 3 - Best 9" over the field). It is declared, but its reason string ("status line over the top of the play area") is **not in the brief's intended-overlap list**, and the brief names "a hint line over the board" as designed out. Also: its text sits 4 px high (UIPadding 10 around a 20 px label in a 36 px pill) and it has no width cap | GameShell.luau:391-427 | No overlap (intended list); gameplay not obscured | Use the layout's own pill rects instead: the shell already collects `pillRects`; map `setStatus` to the family's pill (`FruitPill`/`BestPill`, `TargetPill`, `LevelPill`, `ModePill`/`SpeedPill`) so nothing sits on Play. If kept, add the reason to the brief and to `ALLOWED_REASONS`, and centre the label (padding 8 sides, `Size = (0, 20)`, pill height 36 via UIListLayout alignment) |
| Major | style | **The drawn `star` does not read as a star.** Five bars through the centre, 36 degrees apart, make **ten** spokes of equal length: an asterisk or sun burst with a solid blob where 5 bars cross (3 px bars, spoke tips only 5.3 px apart at radius 8.5 on a 20 px icon). It will stand for "Stunned!", "New best!" and the score pill | DrawnIcons.luau:74-78 | S4 (mixed icon meanings), cover-the-words | Draw a pentagram from five chord bars: for `i = 0..4`, `a = -90 + 72i` degrees, centre `(10 + 2.78 cos a, 10 + 2.78 sin a)`, length 17.1, rotation `a + 90`, thickness 2.4. Or keep the glyph fallback until the B1 PNG is uploaded |
| Major | style | **The turn ring has no visible track.** `UI.bulbs` paints unlit bulbs `Ink` and the shell passes `stroke = false`, so an unlit bulb on a `PanelLight` card is about 1.4:1 and on the dimmed card it vanishes. A timer that "goes dark one step at a time" then reads as a few scattered cream dots, not a ring, and the 5 px bulbs are the whole hero of the shell. The brief also says the urgent badge turns Badge-red; the code leaves the `Seconds` badge Ink with a Muted rim in every state | GameShell.luau:223-235, 246; UIArcade.luau:92,150-153 | S5, S7 (non-text 3:1), brief state table | Drop `stroke = false` (the default Muted 1 px rim on unlit bulbs gives the track at about 6:1) or pass `unlitColor = UI.Colors.Border`; set the badge `BackgroundColor3` to `UI.Colors.Badge` and its text to white when urgent (white on Badge is 5.3:1) |
| Major | style | The tablet header, portrait rows and rails put **identical flat `PanelLight` cards** (Violet 2 px stroke) around two people; the only things that tell them apart are position, a 18 px chip and a tag. The marquee has bulbs but the cards, Leave and bezel are plain. Lens Q10 (identical cards) and Q1 (a cabinet, not a form) are findings, not a pass. `UI.bezel` is a 4 px stroke on the panel; the brief wanted `neonTrim` (cabinet) and the wood lip (café) | GameShell.luau:107-111, 198-296 | S5, S8, lens Q1/Q10 | Give the active card a lit treatment beyond the stroke (a bulb-row top edge or the identity colour as a 2 px inner line), use `UI.neonTrim` for cabinet games and the WoodRim lip for boards, and judge in screenshots in Part 2 |
| Minor | usability | `Leave`: after the confirming tap the button stays "Sure?" with no loading state until Results arrives (U6); no `B`/`Esc` gamepad or keyboard arm (brief: "B or Esc arms Leave"); no initial gamepad focus (U8) | GameShell.luau:335-338 | U6, U8 | `UI.setButtonState(button, "loading")` on fire; bind `ContextActionService` for B/Esc while the shell is open (unbind in `destroy`) |
| Minor | style | `Leave` text is `TextScaled` up to 26 in a 44 px button (content 32 px high), so it renders at about 24-26 px (22-24 in the 112 px portrait button) and the size differs per device; the brief says 20. Names are 20, status 16: the surface then uses 26/20/16 plus a device-dependent number | GameShell.luau:302 | S1 text scale, GG-d | Pass `maxTextSize = 20` in `chunkyButton` opts |
| Minor | style | Reduced motion: `GameFx.tween` sets the drain bar to **width 0 at once**, so a reduced-motion player sees "Sure?" with no expiry cue and the bar is gone. Brief: static full bar, then revert | GameShell.luau:328-329; GameFx.luau:15-19 | S6, U6 | If `UI.reducedMotion()`, leave the bar full and hide it on revert |
| Minor | style | Turn emphasis is weak in two places: "Your turn" uses `Muted` like "Their turn" (6.1:1, passes, but yours should be the louder); the active stroke is `UI.Colors.Frame` (Magenta, 3 px) where the brief says an Accent 2 px stroke; the inactive dim is `0.45` where the brief says `0.30`, and it dims only the card background (name, avatar and tag stay full), so on a wood board panel the blend is a muddy violet-brown (about 56,40,52) | GameShell.luau:285-294, 351-354 | Brief state table; S5 | `Text` colour for your own status; decide Magenta or Accent and update the brief to match; dim the card's contents with it (`GroupTransparency` if the card becomes a `CanvasGroup`, which is fine because it does not rotate) |
| Minor | usability | The side chip is the only carrier of "red vs blue" for the seat, with no letter or shape. Position (opponent top, you bottom) and the "You" tag are the other signals, so it passes, but a player who cannot tell the two colours has only position | GameShell.luau:249-257 | S7 | A 1-letter or shape mark inside the chip is not needed; keep position as the stated twin and note it in the brief |
| Minor | usability | `UI.pill` text stays 22 px (off the 16/20/26 scale), no `MinTextSize`, and `addPill` fixes the pill at 124 wide: "99,999" needs about 73 px against 72 in the value box, so it spills past the rounded end. The brief's 26 stepping to 20 (`fitSize`) is not in | UI.luau:429-438; GameShell.luau:383 | S1, U10 | 26 with a step to 20 using `ArcadeKit.textWidth`, `MinTextSize` 16 |
| Minor | style | `chunkyButton` loading state still builds text from `Icons.spinner.glyph .. " ..."` (a text glyph in a button) | UI.luau:375 | GG-f, drawn-icon lesson | A small spinner child (drawn ring segment) or the plain word "..." |
| Minor | style | `chunkyButton` icon sits at the left padding while the text centres in the remaining box, so on a wide button (Again, 200 px) the icon and the word drift apart. `iconPx` ignores a `Scale` height and falls back to 52 | UI.luau:285-327 | S3 | Centre icon + text as one group (a horizontal `UIListLayout` in a holder), or limit icons to buttons under 160 px |
| Minor | style | The chevron art is not optically centred: `left/right/up/down` draw the arms at x = 4.8..11.2 of a 20 unit box (about 2 units left of centre), then rotate the whole frame, so each direction sits 2 units off-centre; the `bolt` is three bars (two slanted strokes and a crossbar) and will read as a "Z" or zig-zag with no point | DrawnIcons.luau:55-59, 70-73 | S4 | Shift the arms by +2 units (x = 10) so the tip is centred; try a lightning bolt from two rotated triangles' worth of bars or wait for the B1 PNG. Confirm both in Part 2 screenshots at 20, 24 and 32 px |
| Minor | perf | `tick` runs every `RenderStepped` and repaints all 10 bulbs twice (`set(lit)` then `setColor`), writing seconds text and the stroke colour each frame for the whole turn | GameShell.luau:436-460 | rbx-perf-profiling | Write only when `lit`, `urgent` or `whole` change |
| Minor | process | Smaller spec/brief drift: `Config.GameShell` holds the keys the card puts in `Config.UIKit`; `TrailDots` is 8 (card: 6); the comment on `GameLayout.mode` says the viewport is "under CompactHeight 381" while `CompactHeight` is 500 (so short means safe height under 442); `DrawnIcons.Kinds` lacks crown, door, wind arrow, pip, multi-ball, wide paddle, boom, star ring, arrow keys and limit (due in GS2 to GS5) | Config.luau:861-868; GameLayout.luau:249-256 | Conventions | Fix the comment and update the card; the icon kinds can wait for their slices |
| Minor | process | GS0 criteria with no code in the slice files I was given: **GS0-g** (shared intro and countdown: no `introLayer` consumer, `UI.countdown` not restyled), **GS0-h** (no `GameScreenHarness`, nothing reads `DevGameScreen`), **GG-b/f/h/i** scans (no `tests/specs/gamescreens.spec.luau`). Mark the pack rows "not built" so Part 2 does not expect them | cards pack | Status table | Tick only what exists |
| Minor | style | `ticketStub` fit is a heuristic: widths are `ArcadeKit.textWidth` (digits 0.6 em), exact fits land at 0 px slack (the HUD stub with the plus shows 1,234,567 at 16 px in an 80 px box; the unplugged stub at 20 px in 96 of 96). The `big` stub steps 1,234,567 down from 48 to about 19 px because `opts.grow`/`maxWidth` from the brief are not implemented, so the Results hero will shrink the number until GS1 adds growth. Shortened values truncate (12,999 shows "12K"), which can only understate a balance | UIArcade.luau:420-434; ArcadeKit.luau:66-85 | U10 | Part 2: measure each stub with `TextService` at 99,999 / 123,456 / 1,234,567 on all three; GS1: add `grow` before Results uses it |

**Reviewed and passed (no finding):** tap targets (Leave 120x44 / 112x44, `UISizeConstraint` 44 floor on every chunky button; the pop scales the visual only); every shell label has `MinTextSize` 16 (`Config.UIKit.MinText`): names fixed at 20 with `TextTruncate AtEnd`, status 16, tag 16, badge 16, marquee up to 26; contrast numbers below; two-tap logic (`LeaveConfirm`: guard 0.4 s, window 3 s, fires once, tested pure); `GameFxRules.ring` (never rounds up, full ring means a full turn; urgent at 5 s) and `blinkHz` clamp at 3 Hz; no raw colour or emoji or text arrow in `GameShell`, `GameFx`, `DrawnIcons`; no `TweenService` outside `GameFx`; no shop link, plus or Robux icon anywhere in the shell (plus lesson holds); copy comes from `GameCopy` ("You", "Your turn", "Their turn", "Leave", "Sure?" are as the brief); no "(you)" appended.

### Contrast and signals (computed from the palette; WCAG relative luminance)
| Pair | Ratio | Needs | Result |
|---|---|---|---|
| "You" tag text OnAccent (Ink) on Accent | 12.5:1 | 4.5 | pass |
| Cream ring bulbs (Text) on PanelLight | 12.7:1 | 3 (graphic) | pass |
| Urgent ring Bad (#E65050) on PanelLight | 3.9:1 | 3 (graphic) | pass (the number and the tick sound are the non-colour twins) |
| Active stroke Magenta on PanelLight | 4.7:1 | 3 | pass |
| Status "Their turn" Muted on PanelLight | 6.1:1 | 4.5 | pass |
| Name Text on the 0.45-dimmed card (over Ink or over Wood) | about 12-15:1 | 4.5 | pass: the dim lowers the card, not the text |
| Armed Leave: white on Badge | 5.3:1 (gradient only darkens the bottom) | 4.5 | pass |
| Unlit bulb Ink on PanelLight, no stroke | about 1.4:1 | 3 | **fail** (finding above, track invisible) |
Colour is never the only signal: turn = ring + "Your turn/Their turn" + magenta stroke + dim; urgent = red + counting number + tick (your turn only); armed = "Sure?" + draining bar; side = chip colour + position + "You" tag.

### Drawn icons: does each read at 20 to 32 px?
| Icon | Reads as | Note |
|---|---|---|
| back | a back arrow | yes; shaft 14 units, 3 unit bars, clear at 20 px |
| list | a list | yes; 2.5 unit gaps are tight at 20 px (2.5 px), fine at 24+ |
| flag | a flag (and so "forfeit") | yes; square-cornered pennant on a rounded pole; a door/exit would be more universal for "Leave", but the word sits beside it |
| left/right/up/down | chevrons | yes, but 2 units off-centre (Minor); needs the Part 2 look at pivot after `AnchorPoint` is set |
| cross | a close X | yes |
| tick | a check | yes; joint is crude at 20 px but rounded caps hide it |
| timer | a stopwatch | yes; the border stroke grows outwards so the ring touches the box edge (y = 20 of 20) |
| bolt | a Z / zig-zag | **weak**: no point, three overlapping bars (Minor; B1 PNG planned) |
| star | an asterisk / sun | **no** (Major above) |

### Intended overlaps declared by the shell
| Part | Brief reason | Declared in GameShell? |
|---|---|---|
| StatusPill | not in the brief | yes ("status line over the top of the play area"); brief must add it |
| TurnRing | turn ring bulbs around the avatar | **no** |
| Seconds | seconds badge on the turn ring | **no** |
| SideChip | side chip on the avatar ring | **no** |
| DrainBar | confirm drain bar on the Leave button | **no** |
| Marquee bulbs | marquee bulbs on the plate edge | not needed: the bulbs sit below the text bounds (label 26 px centred vs bulbs at y 38-43 of 52, 58-63 of 72) |
| Bezel / Play | neon trim on the screen edge, game art inside the play area | not needed in the shell: bezel is a stroke; the game declares `Field` when converted |

### Brief and criteria
| Item | Status |
|---|---|
| GS0-a pure layout used, `CompactHeight` read only via `GameLayout.mode` | met in code (`GameLayout.mode`); comment wrong; `gamelayout.spec` not run by me |
| GS0-b card: avatar, one-line name with "..." truncation, side chip, "You" tag, no "(you)" | met in code; name box fixed 20 px `TextTruncate`; needs Studio with a 20-character name |
| GS0-c ring and seconds on the active card; red + WallBounce tick at `UrgentSeconds`; PaddleHit once; static under reduced motion | met in code; ring track invisible and badge colour missing (findings) |
| GS0-d Leave two taps, `ConfirmSeconds`, `ConfirmGuard`, fires once | met in code (logic pure and sound); drain bar and loading state gaps |
| GS0-e `UI.GameColors` has all 7 arcade games = cabinet glow; boards use `tableBezel` | boards use `tableBezel` (met); table equality checked by `venuepalette.spec` (not run) |
| GS0-f toasts queue and TouchGui off | Modal.watch/TouchGui matches exist in `Main.client`, `Modal`, `Sprint`; not in my files, needs Studio |
| GS0-g shared intro and countdown | not built in the shell |
| GS0-h `DevGameScreen` harness | not built |
| GS0-i old shell API still works | met in code (`setTurn`, `addPill`, `setStatus`, `setFooter`, `body`, `panel`, `destroy`); interim regressions: Hint overflow, status pill over Play, Racers have no people |
| GG-a taps >= 44 | Leave met in code; board and pad hit boxes belong to later slices |
| GG-b labels >= 16 | met in code for the shell; `TextFits` needs Studio |
| GG-c no unintended overlap | **not met** (undeclared layers, pill parenting) |
| GG-d at most 3 text sizes | shell met on paper (26/20/16) once Leave is capped at 20; pills 22 are off |
| GG-e copy from `GameCopy`, budgets | shell strings met; interim game strings (14-word Mancala footer, "Connect four") break it |
| GG-f no emoji, arrows, glyphs | `GameShell`, `DrawnIcons`, `GameFx` clean; `UI.luau` loading state still builds a glyph string |
| GG-g icons uploaded | blocked (B1), not judged |
| GG-h no `UI.button`/`UI.panel`/raw TextButton | met in the shell (Leave is `chunkyButton`) |
| GG-i colour tokens | met in the shell (no `Color3.fromRGB`) |
| GG-j motion via `GameFx`, reduced motion, 3 Hz | met in the shell; drain bar under reduced motion differs from the brief |
| GG-k rects from `GameLayout`, Play minimum, `LayoutRegion` | rects come from `GameLayout`; `LayoutRegion` is set on regions, but the audit tool never reads that attribute (grep finds no use in `tools/` or `scripts/`), so it is documentation only, harmless because empty wrappers do not paint |
| GG-l regression of Results, wheel list, spin, reveal, HUD after kit change | needs Studio (see Part 2 list) |

### Design review lens
| Question | Result |
|---|---|
| Q1 grounded in the subject | finding: bulbs, marquee and bezel stroke are arcade; the cards, Leave and Play frame are plain (Major row above) |
| Q2 one hero | pending: the board/court is the hero and is not converted yet; the shell is only the frame |
| Q3 typography | finding (Minor): Leave scaled to a device-dependent size, pills at 22 |
| Q4 structure carries meaning | pass: ring = turn and time, chip = side, tag = you, rail side = paddle side; the VS badge is gone |
| Q5 motion | pass: nothing loops at rest; the only motion is the ring step, the drain bar and the Leave pop; the per-frame repaint is a perf Minor |
| Q6 copy | pass for the shell strings; finding for the interim hint strings |
| Q7 tokens first | pass: no raw colour in the shell; palette tokens only |
| Q8 palette | pass: Magenta (`Frame`), Badge, Border, Text, Muted, Ink, Accent are tokens; the Magenta-vs-Accent choice needs a one-line decision |
| Q9 quality floor | finding: fixed rects for three devices, undeclared layers, Hint overflow |
| Q10 generic defaults | watch: both people are the same flat card; position and tag carry the difference |

### Text census (from code; names and numbers excluded)
| Surface and device | words seen | budget (brief) | verdict |
|---|---|---|---|
| Board, your turn, any device, shell only | You, Your turn, Their turn, Leave = 6 (4 on one card) | 4 | pass (the two cards together show the 4 words of the brief plus "Their turn") |
| Checkers L, with the old footer | 6 + 8 ("You are red - Taken: you 3 - them 2") = 14 | 10 | Major-ish (+40%): fixed by showing `boardHint` only |
| Four in a Row L, with the old footer | 6 + 8 = 14, includes "Connect four" | 9 | over by more than 25%; fix with the same change |
| Mancala L, with the old footer | 6 + 14 = 20 | 9 | over by more than 25%; also overflows its 132x44 box (Blocker above) |
| Snake / Brick Buddies / Bagel Tennis with the status pill | pill 2 to 4 words ("Fruit: 3 - Best 9", "Level 2", "0 - 0", "Get ready...") | 0 on the play area | the pill is extra text over Play; moves to the pills |
| Armed Leave | 1 word ("Sure?") | 1 | pass |

### Immersion (Part 1 view; screenshots are Part 2)
- Shell: hero visual is the Play area, not yet converted, so for now a dark frame with bulbs. Moves: the ring steps every 3 s, the drain bar, the Leave pop. Sound: PaddleHit once when your turn starts, WallBounce each urgent second. Cover-the-words: you would see two faces, a ring of dots, a flag and a button, which works only if the ring has a visible track (finding). Arcade materials present: bulbs, bezel stroke; missing: neon trim object and wood lip, lit active card.
- Screenshots: none taken (offline). Part 2 will take one per game per device and describe each.

### Overlap audit (Part 2 pending)
| Screen | State | Device | Overlaps | Clipped | Off-screen | Text overflow | Style findings | Result |
|---|---|---|---|---|---|---|---|---|
| Shell (10 games) | play / your turn / their turn / urgent / confirm / ended | L 750x323, P 401x720, T 1375x974 | expected from the code: ring, badge, chip, drain (undeclared); portrait solo pill vs card | - | - | expected: Mancala and Four in a Row Hint on L | - | **pending Studio** |

### Rubric (U1-U12, S1-S8) from code; to be confirmed in Part 2
| Screen and state | Device | Failed lines | Reference screens compared |
|---|---|---|---|
| Shell, any state | all | **U5** (pill parenting, Hint overflow, small-phone layout) Blocker; **S3/S5/S8** (flat identical cards, no neon trim object) Major; **S7** unlit-bulb track Major; **U6, U8** Minor; **S1** (pill 22, Leave size) Minor | to compare in Part 2: wheel list (`WheelMenu.luau`), Results, HUD counter |
| Leave, armed | all | none on contrast; U6 (no loading) Minor | menus' Close position (top right: matches) |

### Regression pass owed in Part 2 (UI kit code changed: `UI.luau`, `UIArcade.luau`, `Icons.luau` area)
Open on all three devices: prize wheel list, spin and reveal (these use `chunkyButton` and the stub); shop; Results (ticket stub fit and the "Done"/"Again" buttons, the `destructive` role colour change from Bad to Badge); quests; HUD counter with the plus (80 px value box, "1,234,567" at 16 px). Also check every `role = "destructive"` button on screen for the new Badge fill.

### Screens not opened
All of them: this is Part 1 (offline). Part 2 must open each of the ten games with the shell on the three devices (harness is not built, so seat at each cabinet with `DevCommands("seat", ...)`), the waiting panel (GS1, not built yet) and the regression list above.

### Checked on
Part 1 only: code, pack, brief and palette arithmetic. Not run: `scripts/check.sh`, `lune run tests/run gamelayout` and `drawnicons` (no shell tool). Not opened: the HTML mockup, Studio. Could not be tested: real glyph widths (the `0.6 em` heuristic), chevron rotation pivot, ring visibility, the audit's actual overlap output, screenshots.
