# Phone performance test (manual, for Daniel)

The Studio tools cannot throttle a PC to a phone: the scripted run in `docs/arcade-redesign.md` section 5 measures counts, heartbeat times, memory and the device simulator's layout, never a real phone's frame rate. **A real FPS number needs a device.** The target is the VR8 check: a 10-minute session stays above 30 FPS at the three worst views on a mid-range phone. This is the five-step test; it takes about 25 minutes and one phone (an older or mid-range one is the useful one; a flagship tells us little).

## 1. Make a private test place with the redesigned venue

The redesigned venue (`Workspace.VenueV2`) only goes live at the VR9 cutover, so the test needs a copy of the place that has had the cutover. Do **not** touch the live place.
1. In Studio, **File > Save to File As...** a copy of the place (`.rbxl`), and open the copy.
2. In the copy only, the redesigned venue must be live: `Config.Venue.Layout` set to `"redesign"` and `VenueV2.cutover(workspace.VenueV2, { retireOld = true })` run in Edit mode (this is the VR9 procedure; it is not written up as a launch-checklist step yet, and the playtest rehearsal only does it in memory). **Ask Claude to prepare the copy**: it runs that cutover in the open copy and saves it, then you do step 3. Never run it in the live place.
3. **File > Publish to Roblox As...** and publish it as a **new place** (for example "The Mog Arcade TEST") in the same experience or a throwaway one, with **Game Settings > Permissions** set to **Private** (only you).

## 2. Join it on the phone

Sign in on the phone with the same account, open the Roblox app, find the test place under your experiences and join it (a private place lists under "Created by you"). Join once in graphics mode **Automatic**, then repeat step 3 with graphics set to **Manual, level 3** (Roblox app > menu > Settings > Graphics Mode) to see the low-quality behaviour: no animation loops, no shafts, one sound bed.

## 3. Stand in the three worst views, 10 seconds each, then walk for 10 minutes

The worst views are the ones with the most triangles in sight (docs/mesh-replacement-plan.md):
1. **Spawn**: stand on the compass at the spawn and look down the lobby at the Arcade arch.
2. **The plaza**: walk through the arch and stop at the Snake arc, looking toward the joystick and the arena.
3. **The arena mouth**: walk to the glass rail at the mouth of the Mog Arena and look into the bowl (the crowd, the stage, the scoreboard).

After the three, **keep playing normally for 10 minutes**: walk the loop, sit at two cabinets, spin a wheel, visit the Show Lounge and the Sky Climb. Heat and memory are what a phone loses over time.

## 4. Read the performance stats

In the Roblox app menu > **Settings > Performance Stats** (turn it on; the overlay shows FPS, ping, memory and more, on iOS and Android). Keep it on for the whole test. Take a screenshot of the overlay at each of the three views and one after 10 minutes. If your phone offers a developer overlay (Android: "Profile GPU rendering"), it is optional.

## 5. Report these numbers back

| What | Where | Pass |
| --- | --- | --- |
| Phone model, OS version, graphics mode | | |
| FPS at the spawn, the plaza, the arena mouth (lowest it dipped in 10 s) | stats overlay | 30 or more each |
| FPS after 10 minutes of play, and the lowest dip | stats overlay | 30 or more |
| Memory shown at the start and after 10 minutes | stats overlay | no growth of more than about 100 MB |
| Did the phone get hot or the game stutter after a few minutes? | you | no |
| Did the app close or reconnect? | you | no |
| Graphics level 3: do FPS and look hold up (the shafts, attract screens and ceiling drift are off, the sound crossfade partner is off)? | you | yes |
| Sound: are the beds too loud, too busy, clicking or wrong anywhere (docs/venue-audio.md)? | ears | quiet under the game's sounds |
| Are the attract screens, the shafts, the ceiling drift and the arena scoreboard visible and nice, or distracting? | eyes | nice |

Send the numbers and the four screenshots to Claude; the answers go into `docs/arcade-redesign.md` section 5 as the measured phone row, and any view under 30 FPS gets the triangle cuts or beam and attract changes named there (the cheapest first: the beams, then `Config.ArcadeAttract.MaxScreens`).
