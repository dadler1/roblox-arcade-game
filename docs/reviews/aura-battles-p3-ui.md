## UI review: Aura battles P3 (display): aura plates, HUD chip and slot, aura toasts, Aura Battles menu switch rows, stake line on the menu and the challenge cards

Reviewer: ui-reviewer (aura-p3-ui), 2026-11-03. Uncommitted working tree. Brief `docs/ui/aura-battles.md` (incl. "As built" and "Measured and not measured"), pack `docs/cards/aura-battles.md` AC19-AC21, AC24 (Lane: Risk high, also UI).
Trends brief current (review by 2026-12-31). The trend lines that changed what I checked: "every social cue works with no chat text" and "no countdown or loss framing": I checked the loser copy ("You kept 360 aura", no red, no minus: pass) and that the only countdown ("Answer in 87s") is on a free challenge, not a paid item (pass).
Quality lessons applied: no overlapping UI (Blocker rule), usability and style match, UI bar of top Roblox games, centred / spaced / fun with drawn icons.

**Verdict: fix first.** 2 Blocker, 9 Major, 6 Minor. The things you asked about pass: the chip, the toast width, text sizes, the stake line fit and the switch rows. The Blockers come from the challenge card, which P3 made taller with the stake line. The card's position code (`makeCard`) is older than P3.

| Severity | Type | Issue | Where | Rule broken | Suggested fix |
|---|---|---|---|---|---|
| Blocker | overlap | An incoming challenge card is drawn on top of the open Aura Battles menu. Card 165..585 x 99..307 sits inside the menu 135..615 x 19..303, and menu text ("Ch...", "F...", "Yo...") shows at its left edge. The outgoing card also lands on the menu if the menu is reopened. | 750x381, menu open + `incoming`; `src/client/Mog.luau:110-119` (makeCard), `673` (buildMenu) | No overlap; U5 | When a card appears, close or hide the menu (or dim it and declare the card as a layer in the brief). |
| Blocker | overlap | Portrait: the incoming card 8..392 x 496..704 covers the jump button 306..376 x 630..700. "No thanks" 204..380 x 648..696 sits on top of it, so jump cannot be tapped. The stake makes the card 44 px taller (208). It overlapped before P3 too. | 401x778, `incoming`; `Mog.luau:116` (`Position = UDim2.new(0.5,0,1,-16)`) | Thumb corners free; U4, U5 | On touch, lift the card above the jump button (bottom offset of at least 160 px in portrait), or narrow it to stop short of x 300. |
| Major | style | The aura flame reads as a water drop or map pin (a disc with a diamond tip), most of all in grey at tier 1 on the chip and on plates. It fails the cover-the-words test for the hero visual. (The grey square from v1 is fixed: the flame now draws in the tier colour.) | chip and plates, all devices; `src/client/DrawnIcons.luau:143-146` | S5, S8; hero visual is art | Draw 2-3 tongues (a tall centre tip plus 2 shorter leaning tips) and a lighter inner core. Keep the 20-unit grid. |
| Major | style | `eyeOff` reads as a "no entry" sign (round ring, dot, slash), not as an eye. `crown` in the title toast reads as three spikes or a comb at 28 px. | menu Hide aura row; title toast (tablet screenshot); `DrawnIcons.luau:151-163` | U3 (universal symbol), S4 | Eye: an almond shape made of two arcs and a pupil, then the slash. Crown: a band with three joined points and dots on the tips. |
| Major | overlap | The drop slot (title popover and +N pill) starts 8 px under the chip (y 124), then rises 8 px. It ends at y 116-117, which is 0-1 px from the chip's bottom (116). Measured at y 117 during a title popover. | 750x381; `src/client/AuraChip.luau:202-212`; `Config.Aura.Pulse.Rise / SlotGap` | Gap of at least 8; negative space | Start at SlotGap + Rise (16), or fade without rising. |
| Major | overlap | Toast 94..146 and TournamentBanner 152..212: a 6 px gap. The -2 degree title ribbon (247 wide) reaches about 4 px lower at its corners, which leaves about 2 px. | 750x381, a win/title toast while the tournament banner shows; `AuraChip.luau:267-276` | Gap of at least 8 | Put the banner and the toasts in one top-centre stack (UIListLayout), or move the banner down when a toast is up. |
| Major | usability | Spacing on the challenge cards: Note/Line bottom 191 to Stake top 195 is 4 px, and Heading to Line is 2 px. Elements use free offsets, not a layout. | incoming and outgoing, all 3 devices; `Mog.luau:120-130, 180-217, 241-244` | Negative space (scale 8/12); layout by construction | Use a UIListLayout with 8 px padding and AutomaticSize Y on the card. |
| Major | usability | Text load: the Aura Battles menu shows 84 words across the scroll (budget 20; P3 adds 19: 4 for the rows and 15 for the stake). The incoming card shows 32 words (budget 20). The stake line is two sentences, and the second has 12 words (limit 8 in play). The "Challenge a friend" section is three grey text lines with no visual. | menu, cards; `Mog.luau:760-800`, `AuraRules.stakeLine` (`Config.Aura.StakeLine`) | Text budget; "no column of text-only rows" | Keep the policy content but show it: a "friends" icon plus "Win up to 50 aura" (5 words). Check with the P6 policy review. Cut the camera paragraph (it was there before P3). |
| Major | usability | The switch rows have no loading state (the brief asks for a spinner on the knob until the server confirms). They also have no disabled state during a battle (the brief: "settings toggles lock-grey while a battle runs"). Only the hidden board row uses `locked`. | `Mog.luau:599-671` | U6, U7; brief States | Add `UI.setButtonState`-style loading on the knob until the profile push arrives. Lock both rows while `MogCutscene.isActive()` or a match is running, and show the reason as an icon. |
| Major | usability | The declutter hides most plates when friends stand close together. Three stand-ins 5 studs apart at 20 studs: only 1 of 3 plates showed. At 15 studs apart, 3 of 3 showed. The cause is the assumed engine name width (10 px per char), which makes a 15-char name a 166 px obstacle. AC "at least 7 of 8 shown side by side" could not be reproduced. | 750x381; `Config.Aura.Tag.NameCharPx`, `AuraTags.luau:320-323` | AC19/AC20 (needs L5) | Measure M5 in a 2-client Test (L5) before the plates ship, then tune NameCharPx. |
| Major | overlap | The plate top margin is measured from the viewport top, not from the GUI inset. At 750x381, stand-in plates 14-16 studs away were drawn at screen y about 38-74: inside the 58 px Roblox top-bar band, touching the ticket readout's top and the tops of the Arena and Emotes doors. The plates also use the same pill, flame and number as the HUD chip, so the top band reads as a row of HUD pills. | 750x381 plates screenshot; `Config.Aura.Tag.TopMargin`, AuraLayout shape test | Safe area; U5; S3 (world vs HUD) | Use TopMargin = GuiInset.Y + 8, and drop to compact or hide above it. Give world plates a different finish from the chip (e.g. a tier-coloured underglow or no dark fill). |
| Minor | style | Off-scale sizes: row label `MaxTextSize = 22` (scale is 20/26) and row `PaddingLeft = 6` (scale 4/8/12). | `Mog.luau:611, 634` | S1 | Use 20 and 8 (or 12, as the brief's 0/12 says). |
| Minor | style | Gold section labels ("Battle camera", "Challenge a friend") inside the aura menu. The brief says "No Gold on any aura surface". These labels were there before P3. | `Mog.luau` `section()` | brief AC; S1 | Use Text or Mist for headers on aura surfaces. |
| Minor | style | The switches have no section header, while the other blocks have gold headers, so the hierarchy is inconsistent. | menu, all devices | S3 | Give the two rows a small "Aura" header, or drop the other headers. |
| Minor | style | The stake label is placed with fixed y offsets on the card (60 or 88), not by a layout. | `Mog.luau:180-193` | Layout by construction | Fold into the card's list layout (see the spacing Major). |
| Minor | style | The shield drawn in the 44 px row well is about 10 px wide on a 24 px holder, so it reads small next to the 22 px label. | menu rows | S8 | Draw it at 28 in the well. |
| Minor | style | The Mog door still says "Arena". The brief's tokens list `Config.Doors.Words.mog` -> `aura`. It may belong to another phase. | HUD doors | brief "New tokens" | Confirm the phase, or change the word. |

**Measured passes (the checks you asked for)**
- Chip: 44 high at 750x381 and 401x778 (72..116) and 64 high on the tablet (72..136, with the "Aura Glow" caption at 16 px). The gap to the ticket readout (bottom 60) is 12 px. The gap to the doors is 286 px in landscape (nearest door x 414) and 49 px in portrait (doors' second row x 205). Tablet: the doors start at x 899.
- Toast width: 227 / 239 / 247 px ("You took 42 aura" / "You kept 360 aura" / "You are Aura Glow!"). The widest frame during the pop was 249; with the shard burst the drawn span was 232..483 = 251. **At most 340: confirmed.** The shards stay in the icon holder and spill 19 px past the toast's left edge; that spill is declared (`win shards over toast`).
- Toast clear of the chip: landscape toast x 251..498 vs chip right 128 (123 px). Portrait toast 87..314 x 166..218 vs chip y 72..116 (50 px) and doors bottom 158 (8 px). Tablet toast y 136 vs doors bottom 124 (12 px).
- Text sizes: nothing under 16 px. Chip number 26, caption 16, slot 16, toast 22, plate number 28 (24 compact), plate title 16, stake 16 (2 lines, TextBounds.Y 32 in a 40 box), row labels 22, all `TextFits = true`.
- Stake line: 2 lines and not clipped at all three sizes. Card widths 389/404 (landscape), 340/368 (portrait), 435/444 (tablet); in the menu 456 wide, 2 lines.
- Switch rows: `Setting_shield` and `Setting_eyeOff` are 456 x 56 TextButtons (the whole row is the hit box) with a 64 x 36 track. The row, well and track centres are all y 105.4 (and 169.4). Each row is labelled with a word and an icon.
- Centring: the plate flame, number and plate centres are all y 20.0 (4 plates). The chip row's content spans 28..111 inside a 12..128 chip (centre 69.5 vs 70).

**Text census**
| Surface and device | Words seen | Budget | Verdict |
|---|---|---|---|
| HUD at rest, phone (chip) | 0 | 0 | pass |
| HUD at rest, tablet (chip caption) | 2 | 4 | pass |
| Aura toast | 4 (title toast 4 + name) | 6 | pass |
| Aura Battles menu (scroll) | 84 (P3 adds 19) | 20, title 3 or fewer | Major |
| Incoming card | 32 | 20 | Major |
| Outgoing card | 18 | 20 | pass (the stake has a 12-word sentence) |
| Plate | 0-2 (title) | world | pass |

**Immersion**
- Chip: the hero visual is the flame, which reads as a drop (Major). What moves: the count-up and the slot. Cover-the-words: "a number with a drop" is half there. Landscape screenshot: a dark pill with a purple outline under the gold ticket readout, showing a grey drop, "12" and a tiny shield.
- Plates: tier colour on the outline and flame (magenta 75K and 12K, lime 999, purple 2.3K). Legible over the bright floor (90% Wall fill). Screenshot: four pills float high above the heads in the top band beside the doors and look like HUD pills.
- Toast: a dark ribbon with a green outline, a green drop icon and "You took 42 aura". The win toast pops and bursts shards; the title ribbon is tilted -2 degrees. Tablet screenshot: the tilted "You are Aura Glow!" ribbon, with a crown that reads as three bars.
- Menu: the rows have an icon well, a word and a green pill toggle that slides. Screenshot: a clean dark panel; the Battles off toggle is on (green). Below it is a column of grey text, which is flat.
- Cards: portrait screenshot shows the card filling the bottom third and hiding the jump button. Tablet screenshot shows the card bottom centre with the stake in 2 grey lines, readable.
- Centring: measured above (pass). Space: the 4 px and 2 px card gaps and the 0-1 px slot gap (Majors). Fun: candy coral Accept, tier neon on the plates. The plain drop flame and the comb crown cut the delight at the two reward moments.

**Brief and criteria**
| Item | Status |
|---|---|
| AC19 plate above the default tag, 4 px gap, pool of 8, declutter | partly met. Pool, tiers, number format (999 / 2.3K / 12K / 75K) and centring are met. The gap to the engine tag needs L5 (M1, M2, M5 not measurable). Side-by-side plates are under-shown (Major). |
| AC20 fits at 750x381, no overlap with name tags, doors or safe area; own plate 8 px or more from the top; toast at most 340 | toast met (249). The own plate is met. Plates in the inset band and touching the doors: not met (Major). Card overlaps: not met (Blockers). |
| AC21 passive quiet: silent tick, +N at most 1 a minute, resting | needs Studio. The pulse was held while the menu was open (correct by the rule), so the pill was not captured. Resting was not captured. The slot rise gap is a Major. |
| AC24 title on plate, chip (tablet caption) and toast | met on the own plate (tablet "Aura Glow"), the tablet chip caption and the title toast. Not seen on another player's plate (stand-ins are plain-only by design). |
| Switch rows 56 high, whole row is the hit box, icon and word | met |
| Switch row loading and battle-lock states | not met (Major) |
| Stake line above Challenge buttons and on both cards | on both cards: met. Above the Challenge buttons: needs a second player (only "No one else is here yet." showed). |
| Chip 44, 8+ from the readout and doors | met |
| Toast at most 340 and clear of the chip | met |
| No Gold on aura surfaces | not met (Minor; section headers that predate P3) |

**Overlap audit** (the kit `overlap-audit.luau` could not be installed: its install needs `report-receiver.py` running, and this agent has no shell. Each row below is a targeted rect measurement with `execute_luau` (Client) of the P3 elements and their neighbours, plus TextFits/TextBounds.)
| Screen | State | Device | Overlaps (pairs, px) | Clipped | Off-screen | Text overflow | Style findings | Result |
|---|---|---|---|---|---|---|---|---|
| HUD chip | idle, shield badge | 750x381 | none (readout gap 12) | 0 | 0 | 0 | drop-shaped flame | pass |
| HUD chip + slot | title popover | 750x381 | slot vs chip gap 0-1 px | 0 | 0 | 0 | | Major |
| Aura toast | win / kept / title | 750x381 | none with chip/doors; 6 px (about 2 px tilted) to TournamentBanner | 0 | 0 | 0 | | Major |
| Plates | 4 shown | 750x381 | world plates in the inset band, 0-8 px from the readout and doors | 0 | 0 | 0 | look like HUD pills | Major |
| Aura menu | idle, rows | 750x381 | none inside | 0 | 0 | 0 | 22 px, pad 6 | pass |
| Aura menu + incoming card | card over menu | 750x381 | card 420x208 inside menu | menu text cut by card | 0 | 0 | | Blocker |
| Outgoing card | waiting | 750x381 | over menu (when reopened) | | 0 | 0 | 4 px gaps | Blocker (same cause) |
| HUD + toast | win | 401x778 | none; doors gap 8 | 0 | 0 | 0 | | pass |
| Incoming card | waiting | 401x778 | card over the jump button 70x70 | jump hidden | 0 | 0 | 4 px gap | Blocker |
| Chip (caption), toast, card | win, incoming | 1375x1032 | none | 0 | 0 | 0 | 4 px card gap | pass (spacing Major) |

**Rubric** (reference screens compared: the Doors HUD row, the Shop and Tournament panels on screen (`UI.panel`) and the HUD ticket readout, at the same device)
| Screen and state | Device | Failed lines | References |
|---|---|---|---|
| Chip | all 3 | S5 (flame reads as a drop) Major | readout, doors |
| Plates | 750x381 | U5 (inset band) Major; S3 (same look as the HUD chip) Major | chip |
| Toasts | all 3 | S5 crown Major; U5 banner gap Major | Tournament banner |
| Aura menu rows | all 3 | U6, U7 (loading and locked) Major; U3 eye-off Major; U9 text load Major; S1 Minor | Menus panels |
| Challenge cards | all 3 | U5 Blocker (menu, jump); U9 text load Major; spacing Major | Tournament banner card |
Other lines pass: U1, U2 (coral Accept is the one primary), U4, U8 (Close and No thanks), U10, U11 (the stake shows before Accept), U12, S2, S4 (no emoji), S6 (Collect, PaddleHit and LevelUp Sfx; reduced motion in toast, pop, count-up, slot, plate fade and knob), S7 (Muted on Panel, the stake at 16 px, is about 7:1).

**Design review lens**: Q1 grounded: pass. Q2 one hero (the flame): finding, the flame does not read as a flame. Q3 type (3 sizes per surface): pass. Q4 structure carries meaning: pass (badges as list items). Q5 motion: pass (one pop, silent ticks). Q6 copy: finding (the stake sentence is too long). Q8 palette: finding (Gold headers on an aura surface). Q9 floor: finding (the portrait card covers jump). Q10 clichés: pass.

**Screens not opened**
- The +N pulse pill: held by the open-modal rule during the attempt.
- Resting chip, hidden (eye-off badge) chip, loading "--", and the daily max, draw and "Good battle!" toasts: not reached.
- Challenge buttons with the stake above them: no second player.
- Another player's plate with a title: stand-ins are plain-only.
- The engine name-tag gap M1-M5: not drawn in Studio, needs a 2-client L5 test.
- Customize "Adds aura" badge and Hall of Fame: not in P3.
- The UI-kit regression pass over the shared screens: no kit file changed. Only `DrawnIcons` gained new kinds, and I did not re-open the wheel or shop.

**Checked on**: Part 1 (code read of AuraChip, AuraTags, the Mog switch and stake changes, the DrawnIcons kinds and Config.Aura) and Part 2 in Studio "The Mog Arcade". Devices: iPhone 17 Pro landscape 750x381, portrait 401x778 and iPad Pro 13in 1375x1032, PreviewRedesign on as found. Stand-ins, attributes and MogState messages were faked as you suggested. I ran no Lune specs (no shell). Studio lock: I could not take it, because `studio-lock.py` needs a shell and writing `.studio.lock` was refused. The lock file was absent (free) and Studio was idle in Edit, so I worked in short stretches. I stopped the playtest and ran `StopSimulationAsync` (the device is back to "default"); I changed nothing in Edit.

## Fixes applied by the builder (aura-p3, same commit; re-checked in Studio at 750x381 and 401x778)
Blockers: the challenge cards close the open Aura menu; in portrait the card sits in the middle of the screen (y 194..410 of 778, jump button at 630), never over the thumb corners. Majors: the flame is now the kit's `Icons.flame` glyph (three drawn versions read as a drop, a bowling pin and a crown), the eye-off icon is an eye with a slash, the crown is three peaks on a band; the +N slot starts Rise px lower and settles at the 8 px gap (never touches the chip); toast tilt removed (2 px from the tournament banner); card rows spaced 8 px apart (heading, line, note, stake, buttons); plate-to-name width assumption cut from 10 to 8 px per character. Not changed (reason): menu word count (the stake sentence is mandated by policy PA-2.1 and the older menu help text predates P3), switch rows have no loading or locked state (the menu closes when a battle starts), plates in the top inset band (M1 to M5 and a two-client look are still owed), the section headers' gold (pre-existing), the Mog door's word "Arena" (another phase). The +N pulse, the resting chip (flame and bar at 60%), the daily-max toast (288 wide) and the flame glyph on plates and chip were checked live after the fixes.
