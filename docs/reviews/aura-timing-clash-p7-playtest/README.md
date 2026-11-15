# R-0043 P7 playtest evidence: world effects per rarity (2026-11-14)

No contact-sheet PNGs: Studio's 3D view was white in every `screen_capture` (Studio not drawn), so the strips would show only the overlay. These are the text traces (`scripts/studio/clash-fx-trace.luau`, Client datamodel, a casual battle in the private ring against the practice bot with `Enabled` patched true in Studio's copy). Time is seconds from the recorder start; the entrance is the first close-up (about 2.8 s in), results are at the reveals. Venue lights streaming in after the battle are left out.

## Common (full Snack Attack set: Pizza Slice Hat, Giant Pretzel, Snack Panda; Signature = Big Wave)
```
2.2 part ClashSetTrim size 0.2,7.0,7.0 color 409cff      <- the set trim (worn complete set)
2.2 part ClashFx / SpotLight on ClashFx range 18 color aab2bd   <- back spotlight, Common colour
2.2 emitter on Handle rate 0.0 life 0.8 color ffffff     <- hat glint burst
2.2 plaque on MogSigns = ffc440 x3                       <- default plaque (no frame at Common)
10.0 RingNeon colour = aab2bd -> ff3cc8 (1.3 s)           <- round win: rim pulse, 16.4 and 20.4 the same
20.4 RingNeon colour = f0b648 ...                         <- a Perfect stop: roar in gold
```
## Rare (full Space Trip set)
```
2.8 emitter on Body rate 3.0 color 409cff   <- pet trail      2.8 SpotLight on ClashFx color 409cff
2.8 emitter on Handle rate 3.0 color 409cff <- back sparkle (Rare cap 3)     2.8 emitter rate 0.0 color ffffff <- glint
2.9 pet ClashTrick = Hop#1                  2.9 plaque = 409cff x4 (Rare edge)
6.7 pet ClashTrick = Hop#2 (Perfect stop)   6.7 RingNeon pulse 509eec -> ffb82f (Perfect, gold)
```
## Epic (Jester Hat, Aurora Cape, Star Bunny)
```
2.8 SpotLight color b05cff   2.8 emitter on Handle rate 3.0 color b05cff (sparkle, under the Epic cap 5)
2.8 pet ClashTrick = Nuzzle#1   2.8 plaque seat 1 = b05cff x6 (Epic frame)   2.8 emitter rate 0.0 (glint)
6.6 RingNeon pulse b659fa (Epic) ; 14.7 and 18.6 the same
```
## Legendary (Ticket Crown, Golden Cape, Arcade Mascot; Signature = Arcade Champion)
```
2.8 SpotLight color ffb830   2.8 emitter on Handle rate 3.0 color ffb830
2.8 part ClashRing size 0.2,3.0,3.0 color ffb830        <- neon floor ring burst
2.9 pet ClashTrick = Orbit#1                            <- the lap
3.4 part ClashCrown ; emitter on ClashCrown rate 0 color ffb830 ; emitter on Handle (glint)
3.4 plaque seat 1 = ffb830 x7 (gold frame)
6.5 roundResult winnerSeat=2 perfect=[2] -> 6.6 RingNeon pulse ffb830 (Perfect roar)
11.2 roundResult winnerSeat=1 -> 11.4 RingNeon pulse ffb830 (my round win, Legendary top rarity)
15.1 roundResult winnerSeat=2 matchOver  16.9 over winnerSeat=2   (the bot won this match: no finisher of mine)
```
Camera numbers: Calm sweep Y 8.97 held (no drift); Off camera never moved (99.2, 9.1, 184.2); live 750x381 avatar and pet x 46..185 of 750 (block begins at 185); 1032x1375 x 95..235 of 1032.
