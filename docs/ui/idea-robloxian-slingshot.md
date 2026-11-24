## UI brief: Fizz Float arcade screen (retro kit), results and the venue bank
> **2026-11-24 change (Daniel, Dev Pulse card #369):** the SNACK key rack is removed from every frame. The score chip above each snack stays. Landscape left column is SCORE on top and STEER at the bottom; the portrait field grows from 330 to 399 px; the tablet air tube is centred in the freed row. Where this brief below names the rack, the mockup wins.

Card: `idea-robloxian-slingshot` (R-0027.1 game, R-0027.2 venue bank) · Trends brief: current (review by 2026-12-31; last run 2026-11-01) · Updated 2026-11-13 (pixel pass: one grid, one scale per device, see Pixel rule). Replaces the 2026-11-02 brief, which designed a GameShell panel with a gold button, `UI.scoreStrip`, a wide panel and a two-step Forfeit. None of that is built and none of it survives: the retro kit (R-0033, R-0041) now owns frame, strips, Leave key and pads. Verified: `Grep FizzFloat|fizz` over `src/` returns no hit, so the game is unbuilt; `ArcadeLayout.Games`, `GameLayout.GAMES`/`MinPlay`/`PICTOS`, `GameCopy.pictos`, `ArcadeShell` and the retro sheets (`art/games/r*.png`) are the kit as it stands today.

Mockup `docs/ui/idea-robloxian-slingshot.html`: 11 landscape frames, 9 portrait, 9 tablet and one world frame, each a `data-frame` that is the lit screen at 1:1 (708x311, 387x684, 1333x962). Every part is pixel art on one grid (see **Pixel rule**). Audit `node scripts/mockjudge/run.mjs docs/ui/idea-robloxian-slingshot.html`: 30 frames, 0 FAIL, 0 UNKNOWN, 30 PASS (the tablet and landscape field fill is the declared `data-min-fill` WARN). The first of the judged lines (A1-A15, pairwise against the Snake and Basket Toss anchors) is still to run.

**Player goal & moment** — A 9-15 year old sits at one of three cabinets on a phone, no chat, no wish to read. In 5 seconds: "I shake the can, it pops, I float to a snack plate". In the next minute: choose three plates and beat the last score. Cover-the-words: a can under a growing dotted arc, a head in a bubble over numbered plates, a plate with a tick once eaten.

**Trend & benchmark**
- Trend followed (H, `docs/trends/ui-designer.md`): every cue is icon, motion and sound, no chat; legible in 3 s on a phone recording (the result strip is three stamped numbers). Ignored: return-day mechanics.
- Quality lessons applied (`docs/quality-lessons/ui-designer.md`): 2026-11-04 retro direction (no round buttons or pills, a different silhouette per role, nothing flat); no own-name or portrait box (the headshot lives only inside the bubble); finished screen with side areas that are calm (at most 3 bright modules a side); game screen is the biggest part; one text size per type; no overlap or misalignment, judged before Daniel sees it; 2026-11-03 sibling parity and X rule; 2026-11-04 labels say what they do. The 2026-11-12 aura row does not apply: it exempts only the aura battle from the retro look.
- Reference patterns used (`docs/ui/references/README.md`, style): Thin Ice arcade frame (`thin-ice-arcade-ui.jpg`: cabinet around the game, about 90 percent screen), the Snake and Basket Toss built frames (plaques left, keycaps in the side columns, intro cell row), `top-game-3.png` for the results card's depth and stub.

| Pattern elsewhere (the mechanic) | Rating | Does well | We do |
|---|---|---|---|
| One-touch "hold to rise" games teach by making the first obstacle need the action ([one-finger design](https://bitbrain.github.io/2019/05/10/one-finger-to-rule-them-all.html)) | L, hypothesis | Near-zero reading | The intro is three pictogram cells plus a hand on the key; each cue stops once done. Holding is a decision because the bubble is one-way |
| Aim-and-launch games draw a dotted path that responds to power ([Corona tutorial](https://docs.coronalabs.com/tutorial/games/predictTrajectory/index.html)) | L | Cause and effect before committing | Dots grow one tap at a time, so they are also the charge meter; the tube is labelled POWER (charge) or AIR (flight); past the top plate a hatched zone says "too far" without a word |
| Two-thumb landscape: movement left, action right, controls 44 pt or more ([Apple game controls](https://developer.apple.com/design/human-interface-guidelines/game-controls.md)) | M (summary only) | Each thumb owns a job | STEER left, SHAKE/HOLD right, both 84 px tall keycaps, in the side columns clear of the thumbstick and jump zones |

**Design review lens (docs/design-review-lens.md), answered after the mockup.** Token plan written first: colour = kit palette (Void #07060F, Navy #15123A, cream #FFF4DC, cyan trim, gold for stars and stub only) with the identity colour `Pink` (#FF5FC8, decision D6) on marquee, plate rules and the can; type = Courier-style Arcade 24 at 18 px a letter, one size on every game screen; layout = columns on landscape, stack on portrait and tablet; principle = the can and the bubble are the only saturated things on the field.
1 Grounded: pass (can, snack plates, counter, jars, cabinet frame). 2 One hero: pass, the head in its bubble over the plates. 3 Type: pass, one family, one size; all caps is the kit's rule for arcade words, not a style choice of mine (finding: it makes every word the same weight, so hierarchy comes from position and plate). 4 Structure: pass, border colour encodes the plate tier and launch state (magenta active, tier colour stamped, dim empty); hatch means too far. 5 Motion: pass, nothing moves at idle but a 5 s twinkle; the hand cue is the one orchestrated moment. 6 Copy: pass. 7 Tokens first: done above; finding after the build: the pip ladder on the tube is dense at 12 px, kept because it carries the route choice, to check on a phone screenshot. 8 Palette: finding, the mockup uses raw hexes (CSS variables of palette tokens); the build must use `UI.Colors`/`VenuePalette` names, plate tier colours need a palette decision (Cyan, Green, Sun, Orange, Magenta; Sun on the 20 plate competes with the ticket gold, proposed alternative `Pink`). 9 Quality floor: not yet measured. 10 Generic defaults: avoided, no card grid. 11 Same game: matched to Snake and Basket Toss (sibling table). 12 Says what it does: SHAKE, HOLD, STEER, FLOAT, LAND are the verbs. 13 Every object has a reason: plaque = score; rack = launches and result strip; tube = charge then air; counter, jars and twinkle are the only decoration. 14 Populated: n/a on the screen; world frame has the board and sign.

**Sibling table** (game screens, 750x381 landscape; sizes from `ArcadeLayout`/`Config.ArcadeHud`; "mine" is Fizz Float)

| Element | Snake / Basket Toss / Run and Escape | Mine | Reason |
|---|---|---|---|
| Frame | `cab`/`hoop`, screen 708x311 | `cab`, screen 708x311 | same shell (`ArcadeShell`) |
| Field | Basket Toss 454x272 (`MinPlay`) | 450x270 (150x90 AP, 5:3) | 270/311 = 86.8 percent, above the 85 rule; world aspect is Sim-defined, proposed |
| Side columns | 132 each | 129 each | follows from the field; pad 111 stays 9 from both edges |
| Score | plaque 120x66 (Snake short) | plaque 111x66, word SCORE over star and digits | fits the 129 column; one slot, no BEST (best shows in the intro line and on results) |
| Pads | keycap 111x84 (`PadKey`), PadL and PadR | action 111x84; steer = one 111x84 plate with two 54x48 keys and the word STEER | three controls need two thumbs; the steer plate keeps the silhouette family; **kit addition** |
| Leave | 48x48 tab, 42 px key, 45 hit | 48x48 tab, 42 px key, whole tab (48) is the hit area, so every edge sits on the 3 px grid | `ArcadeShell` |
| Cells (intro) | 117x60 | 120x66 / 105x66 / 216x132 | a cell holds a pictogram over the word SHAKE (5 letters, 90 px or 180 px on the tablet); the card is centred in the field |
| Rack | none | 111x126 left column: ONE plate: word SNACK, then three 27 px rows split by 3 px rules (no nested boxes); a row is an outlined plate (empty), a pink outlined plate and ? (next), or the coloured plate with its snack and value (filled); portrait: one panel, SNACK left, three cells; tablet: three separate slot plates | the launches are the objective; also the result strip |
| Tube | Basket Toss POWER meter (wide, deck) | 111x153 tube module, right column | charge then air in one place; wide on portrait and tablet (369x54, 516x84) |

Differences with reason: pads steer/action split because a third control exists; rack and tube because the player must see charge, launches and plate reach without reading.

**Numbers that must hold** (for `ui-reviewer` and a Lune spec in `ArcadeLayout`/`GameLayout` terms)
1. Lit screen 708x311, 387x684 or 1333x962; field 450x270, 369x330 or 1080x648 (landscape and tablet 5:3 within 1 px; portrait is taller than 5:3 on purpose, the 450x270 world stretches in height); fill of the short side at least 85 percent on phones (86.8, 95.4), tablet 67 declared.
2. Landscape: field centred, columns 129 | 450 | 129; every module 9 from its column edge and 9 from the field; left modules x 9, w 111, right x 588, w 111; steer and action both y 219, h 84.
3. Tap targets: SHAKE/HOLD 111x84 (171x84, 390x180 on portrait, tablet); each steer key 54x48 or larger (93x48, 192x108); Leave key 42 inside a 48 px hit area; PLAY AGAIN 48 high; 3 px between the two steer keys, 9 px between every other pair.
4. One text size per device: the Arcade 5x7 pixel font, 24 px on the phones (18 px a letter, 3 px art pixel), 48 px on the tablet (36 px a letter, 6 px art pixel), for every word and digit, in the world frame too (24 px); no text under 16.
5. At most 3 bright modules a side on landscape (left: plaque, rack, steer; right: Leave, tube, action).
6. Plates: exactly 6, labelled with their value (5, 5, 10, 20, 30, 50); at most 2 jelly pads; at most 12 arc dots; at most 3 rack slots.
7. Words visible at most 20 on any frame (intro 8, results 9).
8. Flash: nothing flips brightness more than 3 times a second at any tap rate; the idle twinkle is 0.2 Hz.
9. Results card: 4 chips of equal width, stamped values plus bonus equal the server score; card inside the field on landscape (31..280 of 21..291).
10. World: bank sign width 24 studs; three cabinets with three different silhouettes and body colours; board lists at most 3 top scores.

**Pixel rule** (Daniel, 2026-11-13: the mockup mixed pixelated and smooth parts; arcade games are consistently pixelated)
- **One grid, one scale per device.** Every part of every screen is pixel art on one art-pixel grid (AP): sprites, icons, plates, keys, meters, frames, backdrop, effects and text. AP is **3 px on the phones and on the world frame, 6 px on the tablet**; no part is drawn at another scale (nothing is stretched by a fraction, nothing is rotated or scaled by a transform; a tilt or a squash is its own pixel map, e.g. `R_JELLY_SQ`, `R_PLATE_SQ`, `lean()`). Every size, position and gap is a whole number of AP, so the gap scale is 3/6/9/12/15/18/24 on phones and 6/12/18/24 on the tablet.
- **No smooth shape.** No gradient, blur, glow, opacity fade, `border-radius`, curve, glossy highlight or soft shadow. Outlines are 1 AP. A corner is cut by one AP (`.cr`, a stepped `clip-path`), a depth cue is a 1 AP lip or shade in the next palette step, a shadow is a hard 1 AP offset (`filter: drop-shadow(1 AP 1 AP 0)`), a dim is 1 AP scanlines, the idle twinkle is a stepped colour toggle (5 s, `steps(1)`).
- **Text** is the **Arcade 5x7 pixel font** (a TrueType file built by `scripts/pixelfont.mjs` from a 5x7 bitmap table and embedded in the mockup): 5 AP wide, 7 AP tall, 1 AP between letters, 8 AP line box, so 24 px (phones) or 48 px (tablet). It is real text, so the judge still measures it; every text sits on a solid chip or plate (text over a sprite reads UNKNOWN).
- **Palette** (25 swatches; the kit's 16 plus one-step shades; a sprite uses at most 3 hues, the screen at most 8): Void #07060F, Night #15123A, Plum #2B2468, Dim #3A3380, Lit #5B52C8, Steel #8A86A8, Paper #FFF4DC, Cyan #2EE6F5, Deep cyan #136F79, Lime #4CF06A, Sun #FFE23A, Orange #FF8A1F, Red #FF2E3E, Deep red #C8202F, **Pink #FF5FC8** (identity), Deep pink #B02E85, Violet #9B5CFF, Brown #A8541C, Tan #C98A4A, Wood #5A3414, Peach #FFC49A; world frame only: Mint #BFE9DD, Deep mint #8FC9BB, Plum-violet #4B2A8C, Deep plum #321C63.
- **How sprites are authored.** A sprite is a list of strings, one letter per AP (`K` is the outline, `.` is empty, `~` is the tier colour), drawn as one rect per run of one colour (`spr`, `shape-rendering: crispEdges`, `image-rendering: pixelated`); big backdrop pieces (sign, cabinet bodies, jar wall, counter) are runs of divs so text on them still measures. Rounder shapes are made by integer rings, never by a curve: `bubRows(n)` (outline, ring, fill, highlight), `levels()` (outline 1 AP, edge n AP, body) for the sign and the three cabinet silhouettes, `canRows(w, h)` for any can size. The maps in the mockup are the drawing brief for the `rfizz` retro sheet (card, UI brief): cut them as they are, 8 to 16 AP, 6 px per AP in the sheet like the other retro sheets.
- Sizes of the sprites (AP): can 7x10, bubble 18 (12 and 10 when refilled or on a key), head 10x10 in the game (8x8 on the venue sign), plate 12x4, empty plate outline 12x4, snacks 7x5 to 8x6, jelly pad 12x5, star/crown 7x7, ticket 9x7, chevron 9x11, tick 9x7, hand 8x8, dot 3x3, shard 3x3, cloud 10x5.

**Layout** — Primary action on every state: the SHAKE/HOLD key (bottom right, under the right thumb). The field is the brightest region; sides are calm (frame art and dark plates).
- Phone landscape (binding): `[left col 129] [field 450x270] [right col 129]`. Left: SCORE plaque (y 9-75), rack (84-210), STEER (219-303). Right: Leave tab (0-48), tube (57-210), SHAKE/HOLD (219-303). Field y 21-291. No bottom strip.
- Phone portrait 387x684: Leave and SCORE row (0-48), title plate FIZZ FLOAT (57-111), field 369x330 (120-450), rack panel 369x60 (459-519: SNACK label and three 87 px cells), tube 369x54 (528-582), STEER 189x84 and SHAKE/HOLD 171x84 (591-675; a thin tray, keys have a light top and a dark bottom pixel row, a pressed key sinks one AP and loses the light edge).
- Tablet 1333x962, art pixel 6 px: SCORE row (12, 12, 360x60), title plate 504x84 at x 414, Leave tab 72 at x 1261, field 1080x648 at (126, 108) (108-756), centre column rack 516x84 (y 768, three slot plates 168 wide, 6 apart) and tube 516x84 (y 864), STEER 390x180 (x 12) and SHAKE/HOLD 390x180 (x 930) both y 768-948. The field cannot reach 85 percent on a landscape tablet (67.4): declared `data-min-fill 67` (the same holds for the Basket Toss anchor frame).
- One art pixel (AP) = 3 px on the phones and the world frame, 6 px on the tablet; every size, position and gap is a whole number of AP (see Pixel rule); positions scale with the field, sprites do not.

**Layout map and no-overlap check** (landscape; portrait and tablet follow the same tiling, see HTML)

| Region | Anchor | Size | Parent | Gap to neighbours | Built by |
|---|---|---|---|---|---|
| Field | centre, y 21 | 450x270 | screen | 9 to each column | `ArcadeLayout` rect |
| SCORE plaque | top left | 111x66 | left column | 9 below to rack | rect |
| Rack | left | 111x126, one plate: SNACK word row, three 27 px rows with 3 px rules | left column | 9 to steer | rect + list |
| STEER plate | bottom left | 111x84: keys 54x48 + 3 + 54x48, word row 27 | left column | 9 | rect |
| Leave tab | top right | 48x48 | screen | 9 to tube | `ArcadeShell` |
| Tube | right | 111x153: 10 segments, hatch on the top 2, word label POWER, or a bubble icon plus AIR, no pips | right column | 9 to action | rect |
| SHAKE/HOLD | bottom right | 111x84 | right column | 9 | rect |

States laid out on each device: intro, charge, tap above cap, float, steer, landing, jelly, strip, soft fail, results (no loading frame: the shell's existing waiting state; long text and big numbers: score plaque holds 3 digits, max score 110). Intended overlaps (all `data-layer`): the intro card and its dim layer over the field (reason: a how-to card over the stage, `IntendedOverlap = "intro card"`), the results card and dim layer (`"results card"`), the hand cue over the action key (`"first-launch cue"`). Everything else tiles: no-overlap check landscape: columns 9+111+9 = 129; field right edge 579 + 9 = 588; plaque 9-75, rack 84-210, steer 219-303 (gaps 9, 9, bottom 8); right 0-48, 57-210, 219-303; results card 33-279 inside field 21-291.

**Spacing and centring** — Margins 9 (3 AP) round every module; 9 between modules; 3 inside a plate (18 / 18 / 6 on the tablet, the same counts of AP). Landscape field centre (354, 156) equals the screen centre; the column pairs are mirrored (129 each). Negative space: the Leave corner and the tube carry the right column, the rack carries the left; no region is empty (columns are filled from top to bottom, 9 px gaps only).

**States** — Intro (card, field dimmed by 1 AP scanlines, hand cue on dim key, 8 words); Charge (arc, tube fills, key lit); Cap (key pops, tag TOP SPEED!, nothing else changes); Float (bubble with head, key held, tube shows air in cyan, steer lit); Steer (pressed key sinks 3 px); Landing; Jelly; Strip; Soft fail; Results; Loading: table dim, can outline, shell spinner; Error (thumbnail fails): mascot head, no message; Error (score late): rack stays, results show the existing note; Locked: steer dim during charge and key dim during scoring (grey on #1c1a3a, 4.9:1); Daily cap reached: play unchanged, results show the existing `pay.note`.

**Dismissal** — The kit's Leave key is the X (top right tab, 48 px, 45 hit area); it ends the run as in every arcade game (the existing shell behaviour; a confirm would be a shell-wide change, flagged below). The intro card and results card have no own X: the intro lasts 3 s with the Leave key still available; results has the labelled PLAY AGAIN and the corner key (exception recorded: a surface whose in-card button and shell key are the exits).

**Feedback map** (client Sim answers within 0.1 s; sounds are existing `Sfx` names, `Config.ArcadeHud.NewSounds` stand-ins until Fizz and Boing exist)

| Trigger | Visual | Sound | Motion | Reduced motion |
|---|---|---|---|---|
| Counted tap | can wiggle, one tube segment, one more dot | `BrickPop` pitch rising 0.9 to 1.4 | press pop 0.08 s, wiggle 0.12 s | tube and dots step, no wiggle |
| Tap above cap (7 a second) | key pops; tag TOP SPEED! once per launch | `PaddleHit` vol 0.2 once | tag 1 s | tag static |
| Launch | foam puff (never a spray), can hops, flash word POP! | `BrickPop` pitch 0.8 | puff 0.25 s | puff shown, no swell |
| Hold | key sinks, bubble grows, air segments fall | `LevelUp` vol 0.35 | within one frame | key stays dark, no shrink |
| Release or air out | bubble bursts into 6 dots | `BrickPop` pitch 1.2 | 0.25 s | no dots |
| Steer | key sinks 3 px, head leans 10 degrees | none | 0.1 s | key state only |
| Jelly pad | pad squashes, small bubble, air to 40 percent, BOING! | `WallBounce` pitch 0.6 | 0.18 s `Back`, callout 0.6 s | pad flat 0.2 s |
| Plate 5 to 30 | burst of 10 shards in the tier colour (`GameArt.burst`), plate squash, +N pop (`GameArt.scorePop`), tick, rack slot stamps, plaque counts up 0.4 s | `Collect` pitch 0.9 / 1.0 / 1.1 / 1.2 by value, `Point` on the count | 0.8 s | static +N, stamp set |
| Plate 50 | adds rays and a 4 px field nudge | `Collect` 1.35 then `LevelUp` | 1.2 s | static |
| Full table (3 of 3) | +10 chip stamps last | `LevelUp` | 0.3 s | static |
| Soft fail | cloud puff, head bobs, PUFF! | `BrickPop` vol 0.5 pitch 0.6 | 0.6 s, no thud, no limp pose | callout static |
| Results | 4 chips stamp at 0.1, 0.25, 0.4, 0.55 s, total counts 0.65 to 1.05 s, stub rolls | `Collect` per stamp, `LevelUp` at the total | 1.05 s | final state at once |

Never used: `Denied`, `Stun`, `Explosion`, `Crunch`. Streak or combo: none. There are only three launches, so the Full Table bonus is the combo; no `shell:streak`, no near-miss word (suits no part of the game). Every scoring event (plate landing, bonus) has burst, pop and a named sound.

**Reward moment** — Per plate: anticipation (the descent, label readable, 0.2-0.5 s), payoff (0.06 s freeze, plate squash, burst, +N, count-up 0.4 s, rack stamp `Back` pop), next goal (snack gone, tick, next can returns at 1.5 s; empty rack slots show what is left). End of run: chips stamp in order, then the star total, then the ticket stub (+8 for 70 points at 8 points per ticket) and the existing Spin meter; BEST! shows only when earned. Average run about 40 points for 5 tickets; the burst scales with plate value so a 5 is never as big as a 50.

**Copy** (exact; ASCII only; all caps because the kit draws words in capitals)

| Where | String |
|---|---|
| Intro title and cells | FIZZ FLOAT / SHAKE / FLOAT / LAND (`GameCopy.pictos` returns SHAKE, FLOAT, LAND) |
| Keys | SHAKE then HOLD; STEER |
| Stat | SCORE |
| Flash and callouts | POP! (launch flash word), BOING!, PUFF!, TOP SPEED! |
| Pops | +5 +10 +20 +30 +50 |
| Results titles | FULL TABLE! (3 plates), TASTY RUN! (1-2), GOOD FIZZ! (0), RUN ENDED (left early) |
| Results | BEST!, PLAY AGAIN, ticket stub +N |
| Rate-cap, errors | none beyond TOP SPEED!; "Scoring..." is the shell's existing late-score line |
| How to Play (`HowToPlay.luau`) | unchanged from the 2026-11-02 brief (opt-in, outside play): goal "Float in a bubble onto snack plates."; 6 short steps; win "Three launches. Each plate pays once. Land all three: +10." |

**Text budget**

| Surface | Words visible | Limit | Replaced by |
|---|---|---|---|
| Intro, any device | 8 (SCORE, FIZZ FLOAT, SHAKE, FLOAT, LAND, SHAKE, STEER) | 20 | pictograms and a hand |
| Charge, float, steer, jelly, land | 3 (SCORE, key word, STEER), plus one callout at most | 20; callout at most 6 | arc, tube and bubble instead of labels |
| Results | 9 (SCORE, SHAKE, STEER, FULL TABLE, BEST, PLAY AGAIN) | 20 | chips instead of "Launch 1: 30" |
| World bank | sign 2, marquees 2 each, board header 1, names | sign and marquee names are art | can icon and the bubble shape |

Text sizes: 24 only on the screens (A9). World: 40 sign, 26 marquee, 20 names (BillboardGui rule: names 20, plaques 26; the sign's 40 is the one art exception, to be set against the "plaques 26" cap by Daniel).

**Immersion** — Hero: the player's head in a cyan bubble above the counter; nothing else on the field is as saturated. The stage has a far layer (jar wall), a near layer (counter with a lit edge), a neon rule and one idle twinkle. Hero art is composed (can with rim, label and shine; plates with tier-coloured rims and snacks; jelly pads as plain domes with no legs or frame). Materials: cabinet frame, keycaps, plaques, the ticket stub. Bubble contains only the avatar headshot (mascot if the thumbnail fails, no text).

**Checks** — Accessibility: text 24 px, cream on Void about 16:1, dim key text 4.9:1, colour never the only signal (value digits on every plate, tick, hatch, border plus word), reduced motion for every row of the map, no element over 25 percent of the field changes brightness more than 3 times a second. No chat needed. Ethics (`player-motivation`): no loss framing (GOOD FIZZ! for zero), no timer in flight, no purchase on the screen or results (the "+" shop button stays hidden on results; **the `refreshPlus` fix from the old brief still stands**: `hudShown and not resultsOpen and shopOffered()`), no paid random, reward fixed by skill and the daily cap. Rubric: U1-U12 pass by design (U12: Leave without a confirm is the shell's behaviour for every arcade game, flagged); S1-S8 pass pending a render. Retro rubric A1-A15 self-score below; judged by script and Sonnet judges, not by me.

**Quality score** (ten lines, 1-5; not rendered by me, so these are design scores, to be corrected by the audit)
1 Clarity 4 · 2 Feedback 4 · 3 Reward 4 · 4 Visual 4 (sprites held to 8x12 AP) · 5 Motivation 5 · 6 Mobile 4 (steering needs a second thumb) · 7 Polish 4 (about 130 field instances, 40 transient) · 8 Immersion 4 · 9 Text load 5 · 10 Fun 4 (a 10-year-old taps the big can key because the dots grow and the pop is loud). Nothing under 4.

**New tokens/components** (the main session adds them; none is added here)
- `VenuePalette.GameColors.FizzFloat = "Pink"` (decision D6: Magenta is the Lobby and Arcade zone colour; the mockup now uses Pink #FF5FC8 everywhere, so a Magenta decision changes one palette entry).
- `ArcadeLayout.Games.FizzFloat`: `frame = "cab"`, `tl = { { "score", "iStar", 3 } }`, `plaques` on the short layout, `pads = { PadL steer, PadR action }`, `band = { marquee = "plate", deck = "cells" }`; new pad kind `padSteer` (split plate) and `padCan`/`padBubble` glyphs; tube module and rack module for the short, narrow and wide layouts.
- `GameLayout.GAMES.FizzFloat` (family solo) and `MinPlay.FizzFloat = { short = {450, 270}, narrow = {369, 222}, wide = {1080, 648} }`; `PICTOS.FizzFloat = 3`.
- `GameCopy.fizzFloat` and a `pictos` branch returning SHAKE, FLOAT, LAND; flash word POP!.
- Retro sheet `rfizz` (at least 8 sprites): can, canDim, plate, three snacks, jellyPad, bubble, headFrame, burst, cloud, tick (the mockup's pixel maps are the drawing brief and are to be cut as they are: same grid, same palette); `GameAssetData` ids.
- `Sfx`: `Fizz`, `Boing` (until then the stand-ins above). `ArcadeSignPlan.Shapes` gains "bubble" (spec says 7 to 8, specs `arcadedress.spec` change).
- Sim: `FloatArmSeconds = 0.3`, `Sim.tap` returns whether the tap counted, `Sim.preview(power)` returns dots and the plate hit.

**Venue bank (R-0027.2)** — Sign: new shape "bubble" (pixel ellipse body, Pink rim, 26 bulbs, two satellite bubbles), pixel can icon, text FIZZ FLOAT, width 24 studs at (-39, 16, -37.5) yaw 90 as the spec says. Three cabinets share one marquee name and differ in silhouette and colour: CabinetUpright (navy, cyan trim), CabinetUpright_pastel (mint, rose trim, round top), CabinetB (violet, orange stripe, slanted top); screens show the attract loop (can, bubble, plates). Score board (crown icon, BEST, top 3 names and scores) hangs right of the bank. Zone `sportsCourt` is clean and bright with a cyan grade and an Orange accent; Magenta is the only accent here. Check at 30 studs by screenshot.

**Acceptance criteria** ([ui], all three devices unless stated)
- [ ] [ui] Judge v2: every `data-frame` passes M1-M8 (exit 0; WARNs only for the declared tablet `data-min-fill 67`, no `data-skip`), and the sampled frames score 8 or more on A1-A15 against the Snake and Basket Toss anchors.
- [ ] [ui] Frames and fields: lit screen 708x311 / 387x684 / 1333x962; field 450x270 / 369x330 (min 369x222) / 1080x648; field fill at least 85 percent of the short side on both phones.
- [ ] [ui] Centres: landscape columns 129 | 450 | 129 equal within 1 px; steer and action keys share y and height; Leave tab flush top right.
- [ ] [ui] Targets: SHAKE/HOLD at least 111x84; each steer key at least 54x48; Leave 48 px hit; PLAY AGAIN at least 44 high; gaps at least 9 between modules.
- [ ] [ui] Text: every string 24 px, none under 16; at most 20 words on any frame; one text size per screen.
- [ ] [ui] Counts: 6 plates labelled by value, at most 2 jelly pads, at most 12 dots, 3 rack slots, at most 3 bright modules a side, at most 160 live and 40 transient instances.
- [ ] [ui] Flash: no change of brightness above 3 per second; a 15-taps-a-second macro gives the same tube and dots as 7 a second; hand cue at most 2 Hz; idle twinkle at most 0.2 Hz.
- [ ] [ui] Response: every press shows a change within 0.1 s with no server wait; every scoring event has burst, pop and a named `Sfx` (at least 3 different names in the file, `gamekit` A12).
- [ ] [ui] Reduced motion: no tween runs (`GameFx.tween` only), every event shows its final state and sound.
- [ ] [ui] Bubble holds only the avatar headshot; thumbnail failure shows the mascot with no text; no own-name or portrait box anywhere.
- [ ] [ui] Banned words and shapes absent from copy, code, assets: slingshot, umbrella, trampoline, bullseye, concentric rings, bottle, cork, the source game's name; no "fail", "lost", "miss", "hurry", "last chance", "jackpot"; no digits counting down in charge or flight.
- [ ] [ui] Results: chips plus bonus equal the server score; stamps finish by 1.05 s; GOOD FIZZ! for 0; no shop link on the card or after `closeGame`.
- [ ] [ui] Float arming: continuous tapping through launch never pops the bubble (Sim spec, 100 of 100 seeds).
- [ ] [ui] Bank: sign shape "bubble" with Pink, three cabinets distinct at 30 studs, board shows top scores only.
- [ ] [ui] Contact sheet five-second test: someone who has not seen the game names the goal from the arcade contact sheet (lesson row 58).

**Conflicts with the card spec** (for Daniel)
1. The spec's 16:9-style single "bank" assumes one control scheme; three controls (steer, action) do not fit `ArcadeLayout`'s PadL/PadR (one key each). I propose a split steer plate (kit addition). Alternative: one pad with swipe steering, rejected for 44 px targets.
2. "Launch result strip": the spec names it without a place; I made the rack the strip (on screen) and the same four chips the results card. Confirm.
3. Tablet field fill is 67 percent (M8 wants 85); a 5:3 field cannot exceed this on a landscape tablet, as the Basket Toss anchor shows. Declared, WARN expected.
4. Spec words "Forfeit" and a two-step confirm are gone: the retro shell has only the Leave key; a mid-run confirm would change every arcade game.
5. Mockup unrendered and unaudited; the first run of `run.mjs` will need fixes.
