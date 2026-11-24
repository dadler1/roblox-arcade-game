# Mockup nits build (cards 429778 and e59cbe)

Result: both cards are built in the mockups. Nothing ran in the Roblox engine. The judge was not run again for e59cbe.

## Card 429778 (Fizz Float mockup), commit 83053fb

1. The SNACK and AIR panels now use one flat lighter fill. They have no lip and no nested outline.
2. The portrait title plate is 42 high at y 66. It was 54 high at y 57. The score and the close key have more space.
3. The dim SHAKE key text and the active snack '?' are now cream.
4. Judge round 5: the targeted nits still get a median of 6. The pass score is 6. The judge is noisy. The visual call is Daniel's.
5. `src/client/Games/FizzFloat.luau` needs no change. The shipped client has flat Void slots, no '?' slot and no dim key variant.
6. The shared title plate (`Config.ArcadeHud.Band.PlateH` = 54) belongs to all arcade games. No change was made there.

## Card e59cbe (grown collection and Mastery frames)

1. `moves-full-l` in `docs/ui/aura-moves-loadout.html`: the lane header is now 64 high (one move card) and sits at the top of its row. It was as tall as the whole row.
2. `mast-game-l` in `docs/ui/progression-without-a-wall.html`: the rail height is now whole rows (`vis * 48 - 4`). No half row peeks.
3. `wish-picker-l` in the same file: the tile gap is 12 px. Four tiles fit in a row.
4. `src/shared/MasteryLayout.luau` already sets a whole-row rail in the real window (`visibleRows`). No change was needed there.
5. The lane tabs along the top were not built. That change needs one lane at a time and a new frame. Daniel decides.

## Not verified

- No frame was rendered or judged after the e59cbe change. The script syntax passes `node --check`.
