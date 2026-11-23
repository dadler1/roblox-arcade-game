# First bumper spark after a watcher enters range (R-0044, card 6aa9e5)

Evidence: `docs/reviews/batch-322-verify/sparks-320.txt`, run B. Three bounces, two bursts. The first bump after the watcher came into range made no burst.

## What the code does

- `BumperDrive.checkCarPairs` clears the pair book on every check while the camera is out of `SparkRange` (`Rules.pairsClear`).
- When the camera comes back, `BumperRules.sweepPairs` makes a new pair state. The first check has one sample, so it reads no closing speed and cannot fire.
- The second check and the later ones have a history. The check reads a bump when the pair was apart, then touches, and closed at `BumpMinClosing` or more.

## Finding

The pure pair book does not lose the first bump. `bumperrules.spec` now has rows for this case. Clear the book, then rebuild it at any check before contact (0 s to 0.11 s of a 0.18 s approach). It still gives exactly one hit. A pair first seen after contact gives no hit. This is by design, because the bump is already over.

I tried a first-contact rule (do not latch "touching" on the first sight of a pair). It does not help. A pair that rests in contact latches "touching" on the second check anyway, and a rest pair has no closing speed. I removed the rule and did not commit it.

## Likely cause (not confirmed offline)

The probe in run B watched the `BumperSparks` part for a `Position` change. `ensureSparks` made that part inside the first burst, and the same call set its `Position`. A probe that connects when the part appears sees the new position as its baseline. It then misses the first burst. The part existed from before in run C ("warm"), and run C counted 3 of 3. Run A made no part. This fits all three runs.

## Fix made

`checkCarPairs` now calls `ensureSparks()` after the range check. The part exists before the first burst, so the first burst moves the part like every later burst. The code makes no part while nobody is in range, so run A stays true.

## Still open (verifier, engine)

Repeat run B after this build. Put the watcher out of range, then in range. Then do 3 bounces with a full cycle (3.5 s) between them. Expect 3 bursts. If the first burst is still missing, check two other causes. First, the bounce test refuses a call while the bays are in state `returning`. A second call 2 s after the first does nothing. Second, `StreamingEnabled` can delay the cars on the client.
