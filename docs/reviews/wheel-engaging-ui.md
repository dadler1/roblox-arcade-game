## UI review: wheel-engaging cards A (menu wheels) and B (Prize Hall floor wheel and pedestals) - Part 1 (offline)

Reviewer: ui-reviewer, 2026-11-02. Part 1 only: no Studio tool was called. Part 2 (measurement) is the main session's, table at the end.
Trends: `docs/trends.md` header read, `Review again by` 2026-12-31 (not past). The ui-designer guidance (no "new" tags, neutral pet backgrounds, no casino imagery, reduced motion) was used to judge the reveal and chips; it changed no verdict. `hangout-ui-style` wins where they differ; no conflict found.
frontend-design skill: **it loaded for this subagent.** Its text arrived in context with the task (the slash-command block) and a later `Skill: frontend-design:frontend-design` call also succeeded ("Launching skill") and returned the same text. So the `skills:` entry works for a subagent. What it told me: ground in the subject (arcade wheel: pegs, flapper, marquee), one memorable hero, deliberate type scale, structure must carry meaning, motion only on the one reveal moment, copy that guides on error/empty, and the AI-cliche list (cream plus terracotta, identical rounded cards, eyebrow labels). Applied in the lens table below.
Quality lessons applied: overlap (no-overlap rules, declared layers), usability and style match, wheel row (show what can be won, classic wheel not a chart, true arc shares), icon style (emoji glyph placeholders), sign-fits-mesh and flaw review (pedestal pips), Prize Hall neon (no cream, no red with gold), "bar of top Roblox games", ask approvals in chat.

**Verdict: fix first.** 2 Blockers, 14 Major, 9 Minor from code alone. Several more are "needs Studio" (listed in the Part 2 table).

### Findings
| Sev | Type | Issue | Where | Rule | Suggested fix |
|---|---|---|---|---|---|
| Blocker | overlap | Epic and Legendary reveals call `UI.rays(fx, colour)`. `Arcade.rays` makes 8 bars the full width of FxLayer (the whole Body, 666 px on landscape), rotated about the Body centre, with no bounds. The 90 and 67.5 degree bars reach about 330 px up and down from a 204 px tall Body: across the plate, Close, title and out of the panel. `raise(fx, 20)` then lifts them above the card and the Done/Wheels buttons for 1.2 s. The brief says rays are centred on the art and capped at twice the shortest distance to the Body edge. | WheelMenu.luau:1089-1092; UIArcade.luau:702-744 (Size 1,0 at 719) | No overlap; brief "Intended overlaps" scope = Body | Give `UI.rays` a `bounds`/diameter option (min distance from the wheel centre to the Body edges x 2), centre it on the wheel, keep it behind the card and buttons (do not `raise` it), and add a spec for it |
| Blocker | overlap/usability | PlateMessage is only a text swap on the 30 px high one-line Title (`TextScaled`, min 16). It does not wrap to 2 lines and does not hide the stub on portrait (brief A6/A7). On portrait list the title box is about 153 px wide (stub shown): "Wait for the wheel to stop." (27 chars) or "Couldn't spin. Try again." need about 200 px at 16 px, so the text runs under the stub and Close. Worse, the error path shows the **raw server text** (`message or ...`): "Saving is down right now, so the wheels are paused. Try again later." (13 words) and "Only tickets you earn by playing can be spun here. Play a game to earn more!" (16 words) cannot fit at all, and break the 6-word message budget. | WheelMenu.luau:495-511, 756; WheelService.luau:100,113; UIArcade.luau:538-547 | U5, U9, no clipped text; brief copy ("no raw server text") | Map server reasons to the 3 short client strings (plus "Finish your game first."); make the message a 2-line wrapped label (44 px) and hide the stub while it shows on narrow; add each string to the layout spec |
| Major | usability/trust | The wheel prints a specific prize on every wedge (cycled from the pool, the featured item only first) but the stop is random inside the arc and the awarded item is `result.itemId`. The wedge under the pointer will usually show a different prize than the card reveals (a Dragon under the pointer, a hat awarded). On a paid-random surface that reads as misleading. | WheelMenu.luau:409-431 vs 961-965, 1005 | U11, policy: shown result matches the server | After picking the landing, set the chip of the landed wedge to the awarded item (or choose the landing wedge by the awarded item's slot); spec that the landed wedge's item id equals `result.itemId` |
| Major | overlap | Burst pieces fly 70-140 px from the wheel centre with no bound. On landscape the wheel centre is 102 px from the top and bottom of the Body, so pieces leave the Body by up to 38 px into the plate (title, marquee, Close). Brief: ellipse capped to the Body, "anything in FxLayer and the Plate: never enters". Becomes a Blocker if the A12 capture lists the Plate. | WheelMenu.luau:807-833 | Declared layer scope (Body) | Cap `dist` per piece to the ellipse `rx/ry` from the brief |
| Major | overlap | The reveal card pops from 0.6 to 1 with `Back` Out: overshoot to about 1.1 on a 446 px card is about 22 px per side, into the 8 px gap and onto the wheel. The brief designed this out (card Quad Out 0.9 to 1, only the art disc does Back Out). | WheelMenu.luau:1086-1088 | No overlap; brief "Motion that changes a size" | Card: Quad Out 0.9 to 1; Back Out on `ArtDisc` only |
| Major | style/overlap | Prize chips on the wheel face overlap each other where wedges are under about 20 degrees. Chip centre radius 0.31, chip 0.11 of the wheel, plus a 2 px ring: neighbour spacing is `0.62 x size x sin(wedge/2)`. Super Epic Common (2 wedges of 18 degrees) is 0.097 x size against a chip of about 0.11 x size plus ring: the chips overlap by about 3 px at 204 px (about 9 px on tablet). Rare on Super Epic (20.6 degrees) just touches; Basic Common (22.9 degrees) has 0 gap. Inside the "wheel art" layer so the audit will not flag it. | WheelMenu.luau:406-431, 464-470; Config.luau:842-843 | S4/S5, readable prizes | Chip size = min(0.11, 0.55 x chord) or skip a chip when the chord is under its size; add a chord check to `wheelart.spec` |
| Major | usability | A goal bar says "250 more" at fixed 20 px (`TextScaled=false`, `TextSize=20`), ticket icon 20 plus 6 gap. Needs about 106-122 px; the landscape slot is 216.67-16-84-8 = 108.67 px. The brief assumed 16 px (97 px). Likely clipped or touching the rounded ends for Super Epic with few tickets. | WheelMenu.luau:564-580 | Text overflow = Blocker if confirmed | Use 16 px on short mode as the brief says; add "250 more" to the layout spec |
| Major | usability | The reveal item name is a fixed 32 px box (40 on wide) with `TextScaled`. On portrait the name column is about 225 px; "Bunny Ear Headband" / "Ice Cream Cone Hat" need about 257 px at 26 px, so it wraps to 2 lines and shrinks to the 16 px floor; 2 lines of 16 px are about 38 px, so it overflows into the 4 px gap and the shelf line. Brief: Name 28-56 px (2 lines). On tablet the 34 px name shrinks to about 18 px, flattening the hierarchy. | WheelMenu.luau:1061-1071; WheelLayout.luau:227 | U5, text overflow | Name height 56 for 2 lines on narrow/wide; card height from the same number in `WheelLayout`; spec the longest Catalog name |
| Major | usability | Big numbers: `UI.formatShort` does not exist (grep finds no "100K"/"1.2M"). The title stub is 112 x 36 and "1,234,567" at 22 px needs about 119 px. "99,999" needs about 79 of 78 px (the value starts at x = 34). Brief A10 and decision C ("100K", "1.2M") unmet. | UIArcade.luau:353-423; Config.luau:180-184; WheelMenu.luau:516 | U10, text overflow | Add `UI.formatShort` and use it on the wheel plates from 100,000 |
| Major | style | Text sizes: list surface uses 26 (title, Spin), 22 (title stub), 20 (names, goal bar), 18 (mini stub), 16 (chip %), about 3 more from scaled button text = 5 or more distinct sizes. Rule: at most 3 per surface. The brief counted 26/20/16 and ignored the stubs. | WheelMenu.luau; Config.luau:180-184 | Text scale, text budget | Mini stub 16 and title stub 20 (or 26 and 16 for both), or document the exception in the brief and the spec |
| Major | style | Emoji are the final art in several kit places because the Icons have no PNG ids: `paw`, `hat`, `wings`, `list`, `emote`, `footprints`, `gift` are emoji glyphs; the Odds button reads "(clipboard emoji) Odds" and the Wheels button "< Wheels"; the chips' loading/failure/no-icon art is a paw/hat/butterfly emoji, and an empty-rarity chip shows a gift emoji. The style guide and memory `ui-bar-top-roblox-games` call emoji as final art a prototype tell. | Icons.luau:11,34-51; WheelMenu.luau:37-38,154,570-577 | S4, S8 | Upload the 3 kind glyphs, `list` and `back` PNGs (card's art request 3); empty chip = dashed ring, no glyph |
| Major | usability | `Net.func("SpinWheel"):InvokeServer` has no pcall and no timeout. If the call errors or the server hangs, `busy` stays true, every Spin stays disabled or spinning, and the player can only close the panel. The brief asks for a 10 s timeout and the error state. | WheelMenu.luau:750-760 | U6, U7, U8 | `pcall` plus a 10 s guard, then `setLoading(nil)` and the message |
| Major | usability/overlap | Prizes & odds is still the old `window()` screen: fixed 18/34 px note heights, "‹ Back" text button, `UI.button` default look, "(ticket emoji)" in the button text, the Spin error and busy messages go through the global toast (`Menus.setToast(toast)` is the direct toast, not the held one), so a toast can still land on the panel's title and Close (the exact bug Daniel saw). The rarity argument is ignored (`_rarity`), so a chip tap does not scroll to that rarity. Brief changes 1-4 and A9/A18 (Prizes path) are unmet. The pack's order defers this to `menus-kit-pass` K2; the card cannot claim A18 or the Prizes states until then. | Menus.luau:112-124,159-333; Main.client.luau:223 | No overlap, S2, S3 | Either pull K2 into this card or mark A9/A18/A19/A20 as not done and route the Prizes toasts through the plate/hold |
| Major | usability | Two panels can stack: `Modal` asks other panels to close when one opens, but `Menus.close` is a no-op while a wheel is turning. On tablet/desktop (HUD stays visible) opening Quests or the Gift during the 3.4 s spin leaves both panels on screen. | Modal.luau:38-50; Menus.luau:43-48 | One modal at a time | Disable doors while `Menus` is busy (or queue the open until the spin ends) |
| Major | style | Message colour: the PlateMessage uses `UI.Colors.Bad` (#E65050) on the PanelLight plate: about 3.8:1, under 4.5:1 for text below 24 px (on portrait the message scales to 16-20 px). Good on the plate is fine. | WheelMenu.luau:504 | S7 | Lighten the text (Bad lerped to White) and keep a Bad badge |
| Major | process | Tests do not prove the brief. `wheellayout.spec` runs 5 views, not A1-A20; no worst-case content (longest Catalog name, "99,999", "250 more", plate messages, "Coming soon"), no Prizes view, no motion-fits-gap, no burst/rays bounds, no chip chord check; `menulayout.spec` no longer models the wheels. The spec compares a rect model that the code only approximates by `UIListLayout` (names, goal bar, messages are sized in WheelMenu with literals 22/24/30/32/40). A15/A16/A17 are not met. | tests/specs/wheellayout.spec.luau:15-21,74-170 | Tests required | Extend the spec per A15/A16; move the literals into `WheelLayout` so the code and the spec share them |
| Major | perf | The classic wheel makes about 17 wedges (Basic and Super Epic), so the spin wheel is about 220 instances (about 19 gradient layers with corner and gradient, 24 pegs, 17 dividers, up to 16 chips of about 5 instances) against the pack's 110 limit, and `setRotation` recolours up to 19 layers and moves 16 chips every RenderStepped for 3.4 s. `wheelart.spec` limits "at most 5 layers" on arcs only, not on wedges. | WheelMenu.luau:360-431,323-343 | A10/criteria (110) | Measure in Part 2; if it holds, record Daniel's classic-wheel decision as the new limit; recolour only layers whose rarity or lit state changed (only `edge` changes with rotation) |
| Major | process | Declared intended-overlap strings do not match the brief word for word (A14): "odds pie: arcs painted..." (brief: "wheel art: parts of one object"), "wheel art: the face, pegs, prizes, hub and pointer are one object", "wheel art: the pointer on the rim", "rarity pips badge on the chip corner" (brief: "pips badge on the chip corner"). The pips sit at the disc's bottom centre, not the top-right corner the brief names. | WheelMenu.luau:197,259,358; WheelLayout.luau:77,193-194 | Intended overlaps list | Change the brief or the code (one source) and pin it in the spec |
| Minor | style | Epic and Super Epic cabinets have the same trim (`TIER_TRIM` pink for both); brief: Super Epic gets an inner gold line. Cabinets are flat PanelLight cards with a 2 px stroke; no bezel or glow of the neon-arcade kit. Judge in screenshots. | WheelMenu.luau:39,614-620 | S5 | Gold inner line for Super; consider `UI.bezel` |
| Minor | usability | Restricted: the stub keeps the ticket glyph (no "earned" controller glyph). Coming soon: plain Muted text, not the dashed plate; only the cabinet background goes to 50%, not the pie, chips and meta (brief 45%). | WheelMenu.luau:718-739,790-793 | U7 | Add the `earned` icon and the dashed plate |
| Minor | style | Tunables live in `WheelLayout.Sizes` (pie 240 on wide, odds 84/90/96, card padding 8, gaps always 8) rather than `Config.UIKit.Wheels`, and differ from the brief (pie 200, odds 88, gaps 16/12 on tablet, padding 12). `Config.WheelSpin.ChipMinDegrees` is 14 (card said 24). | WheelLayout.luau:18-31; Config.luau:843 | Conventions | Move to Config; update the brief where Daniel's classic wheel changed it |
| Minor | usability | No gamepad/keyboard focus order or entry selection (`GuiService.SelectedObject`) on the list or the reveal. | WheelMenu.luau | U8 | Select Spin/Wheels on open |
| Minor | style | Pegs are 4 px on the 204 px wheel and the rarity pips are 5 px dots, the weakest cue for "colour is never the only signal". Pips overlap the disc bottom 4 px and leave 2 px to the % label. | WheelMenu.luau:186-210,372 | S7 | Pips 6-8 px or a numeral; check on a phone in Part 2 |
| Minor | feel | The ease `1 - (1-t)^2` crawls the last 0.3 s through about 16 degrees. It stays inside the 20 degree quiet zone, so it is honest, but it reads as a creep. | WheelArt.luau:149-152 | game feel | Optional: cubic ease; the spec "no pause of 0.1 s" still holds |
| Minor | art | Floor pedestals: the outer pips of a 4-pip row sit at x = +-0.63 on a 1.6 wide round drum whose surface there is at z = 0.49, but the pips are placed at z = 0.85 (back face 0.79): about 0.3 stud floating off the drum. Pips are 10 extra neon parts (1+2+3+4) plus the models; check they fit `Config` budget B4 (code-reviewer). | WheelShowcaseService.luau:150-163 | B9 flaw review, sign-fits-mesh | Place each pip at `sqrt(r^2 - dx^2)`, or use a short flat plate |
| Minor | style | Sound placeholders: tick = `BrickPop` pitch 1.4, reveal = `Collect` (known, per the pack). | WheelMenu.luau:988,1096 | S6 | Pick `WheelTick` and `PrizeReveal` |
| Minor | process | `Modal` and held toasts: only the latest held notice shows after the panel closes (comment says so); the brief said "queued". Acceptable, record in the pack. | Main.client.luau:206-222 | A18 wording | Update the pack |

### Text census (from code)
| Surface and device | Words seen | Budget | Verdict |
|---|---|---|---|
| Wheels list, default (72 tickets), all devices | about 14: "Prize Wheels" 2, Basic/Epic/Super Epic 4, Spin 1, "N more" x2 = 4, Odds x3 = 3 | 20 | pass |
| Wheels list, coming soon | about 15-16 | 20 | pass |
| Wheels list, server error shown in the title | 14 + up to 16 (raw "Only tickets you earn..."): about 28 | 20 (message 6) | **Major** (see Blocker 2) |
| Plate messages | "Spins use earned tickets" 4, "Couldn't spin. Try again." 4, "Wait for the wheel to stop." 6; raw server strings 5-16 | 6 | pass for the three, fail for raw text |
| Spin screen, spinning | 3 (title) plus percentages | 20 | pass |
| Reveal | 6-8: title 2-3, rarity 1, shelf 1 ("Pets 13/58") or "Duplicate" 1, Done, Wheels | 20 | pass |
| Prizes & odds (old screen) | well over 20 (rounding note 12, refunds line 11, headers); policy exception, but also "Perks" legend and "Owned" words | policy | justified for the odds text; the title is still "<Wheel> Wheel" (3 words) |

### Immersion (from code; screenshots are Part 2)
- Wheels list: hero is the three odds pies with real prize chips, cost on a ticket stub, marquee plate with a bulb lap on open. Risk: flat PanelLight cards with a 2 px stroke; Epic and Super Epic identical. Cover-the-words: passes on paper (pies, discs with pips, gold Spin or filling bar). Needs a screenshot.
- Spin: classic segmented wheel (banded shades, dividers, 24 pegs, cream flapper that kicks, gold hub, lit arc on landing) with real prizes riding it: the hero is clearly the wheel. Weakness: the printed prizes do not match the award (Major above), and chips overlap on 18 degree wedges.
- Reveal: prize art on a ring, pips, burst by rarity, rays for Epic/Legendary (broken, Blocker), flying refund stub, shelf count. Motion and sound exist at every step; reduced motion skips wind-up, tween, ticks, burst, rays, hold.
- Floor wheel (card B): printed dark neon face decal (`scripts/studio/wheel-face.py`: navy, coral/teal wedges, peach/honey ornaments, teal pegs), chrome rim, teal pointer, gold Neon flash on Legendary; four pedestals with neon rings in rarity colours and 1-4 neon pips, models turn only within 60 studs and never under reduced motion (`VenueWheel.startShowcase`). No red with gold. The PNG itself was not viewed (no copy in the repo): Part 2.

### Brief and criteria
| Item | Status |
|---|---|
| A1 arcs match odds (spec) | met by spec for the list pies and spin base; wedge cut keeps shares (spec) |
| A2 equal chips with % and icon or fallback glyph | met in code; glyphs are emoji (Major); live icon load needs Studio |
| A3/A4 landing inside arc, no near miss, 20 degree margin | met (spec `wheelart`); Super Epic Common window about 12 degrees per pack |
| A5 monotonic slow-down | met (spec); 0.3 s crawl noted |
| A6 one tick per peg, capped | met (`Sfx.MIN_GAP` 0.05; `ticksBetween`) |
| A7 reveal sound, burst by rarity, reduced motion | sound is a placeholder; burst unbounded; rays broken (Blocker); reduced motion met |
| A8 reveal offers only Wheels and Done | met (spec) |
| A9 Prizes & odds intact | policy text intact; screen not migrated (Major) |
| A10 sizes, instance limits, words | needs Studio; wheel instance limit likely missed (Major) |
| A11 unknown id error card, loading state | gift/"Saved to Customize" card present; loading present; no timeout (Major) |
| A12 layout by construction | mostly met (all cabinets, rows, card and buttons are list items, no `Position` on list children); plate and cabinetPanel title/stub/Close are free-positioned in `UIArcade`; chip internals and goal-bar fill use offsets |
| A13/A14 audit and intended overlaps | needs Studio; strings differ from the brief (Major) |
| A15/A16/A17 layout spec | not met (spec scope, see Major) |
| A18 no toast over the open panel | met on list/spin/reveal; not met on Prizes (old toast) |
| B1 tag, names, prompt, Sign, WHEEL_VERSION | met in `Venue.buildPrizeWheel` (version 3, tag, Hub primary part, prompt "Open"/"Prize Wheels") |
| B2 one face with one Decal | met: `FaceDecal` set, 16 wedges not built, `Face = Left` toward +Z; rotation about Hub X axis; looks right on paper, needs Studio |
| B3 four pedestals, deterministic pick, no timer | met in code (`WheelShowcase.pick`, `round`, `quiet`) |
| B4 budgets | `WheelParts` 6 with decal; pip parts (10) and models (<=6 each) need the budget check |
| B5 footprints, reachability | needs Studio/specs (`prizehall`) |
| B6 turning range, reduced motion, cleanup | met in code; the Heartbeat in `startShowcase` is never disconnected (it lives for the session and iterates only tagged models; fine, but state it) |
| B7 Legendary flash, rim contrast, no sound | met: chrome (205,212,224) at rest vs gold Neon; teal pointer |
| B8 phone fps | needs Studio |
| B9 art flaw review | not done (needs Studio screenshots); pip floating noted |

### Rubric (Part 1, by construction; scores for the device matrix finish in Part 2)
| Screen and state | Failed lines (severity) | Notes |
|---|---|---|
| List, default | U9 no; S1 text sizes (Major), S4 emoji art (Major), S5 flat cabinets (Minor) | references to compare: Shop (cabinetPanel), HUD doors, Results; same kit parts used (cabinetPanel, chunkyButton, ticketStub) so S2 passes |
| List, error/restricted | U5, U9 (Blocker), S7 (Major), U7 restricted glyph (Minor) | |
| List, loading | U6 partial: spinner via `setButtonState`; no timeout (Major) | |
| Spin | U11 (chip does not match the award, Major), S4 | Close disabled while turning (good, U8 ok) |
| Reveal | U5 (name box, rays, burst, overshoot) | one primary (Wheels) plus quiet Done: U2 passes |
| Prizes & odds | S2/S3/S4 (not on the kit), A18 | deferred to menus-kit-pass K2 |
| Floor wheel and pedestals | B9 pending | |

### Design review lens (docs/design-review-lens.md)
| # | Result | File |
|---|---|---|
| 1 Grounded in the subject | pass (wheel, pegs, flapper, marquee, ticket stubs); finding: emoji glyph placeholders | Icons.luau, WheelMenu.luau:37 |
| 2 One hero | pass: the wheel / the pies; the floor wheel is the hall's focal point | WheelMenu.luau:355 |
| 3 Typography | finding (Minor): 5+ sizes per surface; two families FredokaOne + Gotham are clearly distinct | Config.luau:180 |
| 4 Structure carries meaning | finding (Major in the lens, Minor here): rarity pips are 5 px; Epic and Super Epic trims identical | WheelMenu.luau:39,186 |
| 5 Motion | finding: rays and burst are unbounded; whole-card Back overshoot; the rest (wind-up, tick, one reveal) is the single orchestrated moment; reduced motion respected | WheelMenu.luau:807,1086 |
| 6 Copy | finding: raw server sentences in the plate; "Spin", "Odds", "Done", "Wheels", "{n} more", "Coming soon" are short and consistent | WheelMenu.luau:756 |
| 7 Process | pass (brief with token set and layout map exists); the code then drifted from the brief in several numbers | docs/ui/wheel-engaging.md |
| 8 Quality floor | finding: overflow risks (messages, names, goal bar, big numbers), no gamepad focus | see table |
| 9 Generic defaults | pass: no cream, no terracotta, no eyebrow labels, no identical SaaS cards (cabinets are three on purpose); no red with gold on the floor wheel | Venue.luau:537,564 |

### What Part 2 must check (Studio: phone landscape 750x381, portrait 401x778, tablet 1375x1032)
| # | Surface and state | Check | Why (finding) |
|---|---|---|---|
| 1 | Reveal Epic/Legendary (A12, A15) on all devices | `overlap-audit` with `ONLY = nil`: Rays and burst vs Plate, Close, Done, Wheels; screenshot | Blocker 1, burst Major |
| 2 | Plate messages, portrait list (A6, A7, busy): each of the 3 strings and a forced raw server string ("Saving is down...", the restricted sentence) | TextBounds vs label, overlap with stub and Close; contrast | Blocker 2, S7 |
| 3 | Spin, stopped (A13/A15) | landed wedge's chip item vs `result.itemId` for 20 spins; screenshot of the chips on Super Epic Common (18 degree) and Basic | trust Major, chip overlap Major |
| 4 | List A1-A3, A8, A10 on short | "250 more" and "Odds" and "Coming soon" TextBounds in a 108.67 px slot; mini and title stub with 99,999 and 1,234,567 | goal bar, big numbers |
| 5 | Reveal A16 portrait and tablet | longest names ("Bunny Ear Headband", "Ice Cream Cone Hat"): lines, font size, overflow into Shelf | name box Major |
| 6 | Reveal at 0.17 s (peak overshoot) | card rect vs wheel rect | overshoot Major |
| 7 | Text sizes per surface | distinct `TextSize` values on list, spin, reveal | style Major |
| 8 | `#wheel:GetDescendants()` on the spin wheel (target 110, expected about 220); frame time during the spin on a phone profile | perf | perf Major; mini pie <= 40 |
| 9 | Icon loading: do the 145 `icon` ids load in a live server; chip glyph fallback look | A2 | emoji Major |
| 10 | Loading state: delayed server (A5) and a thrown error | buttons recover | no pcall Major |
| 11 | Open Quests/Gift/Shop during a spin on tablet | one panel only | Modal Major |
| 12 | Prizes & odds A19/A20, toast on Spin error/busy | toast vs panel, fixed notes with wrapped text | unmigrated Major |
| 13 | Reduced motion (A18): rects equal A13, final rotation inside the arc, no burst, rays, flapper kick, hold | reduced-motion toggle |
| 14 | Screenshots of every surface on each device, compared side by side with Shop, HUD doors, Results | S3, S5, S8; describe one sentence per image |
| 15 | Floor wheel B9 flaw table: decal fills the rim (no square corners, no mirror on the back, no z-fighting with Outline), hub clears, pointer teal, rim contrast vs Legendary flash; four pedestals at 10 and 30 studs; pips floating on 4-pip drums; model facing, 6 parts max, turning inside 60 studs only | front/back/side/3-4 screenshots | B2, B7, B9 |
| 16 | Regression pass (UIKit changed): HUD, shop, results, quests, prize wheel list/spin/reveal on 3 devices | `overlap-audit` plus `measure-ui` | UI kit code touched |
| 17 | B4/B8: parts and lights budget (pip parts included), Prize Hall fps on phone | rehearsal `perf` and budgets | B4, B8 |

**Screens not opened:** all (Part 1 only; no Studio call).
**Checked on:** Part 1 only, by reading code, the brief and the specs (`wheellayout`, `wheelart`, `menulayout`, `wheelshowcase`, `prizehall` were read for scope, not run). Not tested: any device size, any screenshot, any audit, the decal image.

## Part 2: Studio measurement (main session, `ui-stream`, 2026-11-02)
Method: Studio playtest, the real `Menus` driven by `DevCommands("menu", ...)` and `("wheelresult", ...)`, `scripts/studio/overlap-audit.luau` on every enabled gui, three device simulators (iPhone 17 Pro landscape 750x381, portrait 401x778, iPad Pro 13in 1375x1032), plus one real Spin click through the server on phone landscape.

| State | Phone landscape | Phone portrait | Tablet 1375x1032 |
| --- | --- | --- | --- |
| Wheels list | 0 unintended overlaps, 0 clipped, 0 off-screen, 0 overflow | same | wheel parts clean; 3 overlaps and 1 off-screen from elsewhere (engine thumbstick, the HUD Spin door's sticker over its meter tag and badge) |
| Classic spin, mid-turn | same | same | same |
| Reveal (new prize) | same | same | same |
| Reduced motion (the card is up at 0.8 s) | same | same | same |
| Reveal, unknown prize id | same (message changed afterwards) | not run | not run |
| Duplicate reveal | not run on this device | not run | not run |
| Real spin through the server | spin, then Boombox landed in the Common band, ticket cost taken, reveal ok | not run | not run |

Instance counts: mini pie 19-22, spin wheel about 220 (the card's cap of 110 is exceeded: the classic wheel has about 20 prize chips; a measured cost per frame is still owed), list about 470.
Findings fixed after Part 1 (commit 18eb9f3): rays dropped, burst clipped to the body, plate messages shortened, awarded prize under the pointer, chips shrunk, no divider beside the 1.8 degree sliver (confirmed visible), pips curved onto the drum.
Not measured: gamepad focus, the Prizes & odds screen (kit pass K2), loading and refusal states by sight, "Coming soon" (needs an empty rarity), the 600 s swap.
Design lens (frontend-design, run by the `ui-reviewer` subagent for Part 1, which loaded the skill): the hero is the wheel; neon trim from the wheel's place colour; real prize art. Open: emoji glyph placeholders until icon art is uploaded (Daniel chose to wait for the art before the kit pass ships).
