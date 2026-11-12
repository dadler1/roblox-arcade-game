# Aura battle scene: real Studio captures (R-0043 overlay mockups)

Captured 2026-11-12 from a Studio playtest of the code in the repo (the scripts on the mog path matched `src/` by hash). Use these as the base
image for the overlay mockups: the battle is the real player avatars in the private aura ring, the camera is the Mog cutscene's, the UI is a light
overlay on top. Nothing here is a mockup; everything on screen is the shipped game.

## How they were made

- **Scene:** a casual aura battle against an NPC regular: `game.ServerStorage.DevCommands:Invoke("regular", "PixelPete")` (the regular walks up,
  accepts, the battle starts in a private ring, `Workspace.AuraRooms`). The whole battle (about 33 s) was recorded as a burst of frames and the
  beats below were picked from it. No `shot` dev command was used: it plays the camera without the avatars, so the real battle is better.
- **Camera mode:** Full (Cinematic), the default (`Config.MogCutscene.DefaultMode = "Full"`, camera choice left on Auto). Calm (Still shots) was not
  captured. The camera drifts slowly in the pick and sweep shots, so a frame is one instant of a moving shot.
- **Avatars:** the player (left, seat 1) is the Studio test avatar wearing the Checkers Crown (hat, pink crown), the Popcorn Pack (back item,
  striped popcorn tub) and the Dice Pup (pet, a brown and white dog that follows at their side). Items were granted with `("grant", id)` and
  equipped through the real `Equip` remote. The opponent (right, seat 2) is the NPC regular Pixel Pete: a top hat, a mint jumper. His
  name and the player's name show on plaques during the opening close-ups.
- **Devices:** the Studio device simulator, "iPhone 17 Pro" landscape (Roblox `ViewportSize` 750x381, ScreenGui area 750x323 because of the 58 px top
  inset) and portrait (401x778), "iPad Pro M5 (13in)" landscape (1375x1032) and portrait (1032x1375).
- **Capture method:** `screen_capture` returns a small JPEG, so the pane was grabbed with a Windows `PrintWindow` of the Studio window instead
  (lossless), cropped to the simulated screen. **The simulator draws the screen at 0.72 (phones) or 0.83 (tablets) of its size**, so the native grabs are
  smaller than the viewport. The PNGs in this folder are the crop of the viewport resampled up to the viewport size (bicubic, factor 1.39 for phones,
  1.20 for tablets): the coordinates are exact, the pixels are soft. The unscaled grabs are in `raw/` (names end `-native<w>x<h>`; they include the
  rounded screen corners and the notch strips on a phone, which are not in the viewport).
- **In-game UI on screen:** nothing was hidden. The Roblox top bar (logo, menu, chat, headset) is top left. The Mog HUD is a **Skip** pill (only during the
  opening and the winner moment) and a **Leave** pill, top right. During the pick: the countdown number, the Signature star and the three move
  pedestals with labels (Flex, Disrespect, Goofy). An "Aura battle!" toast crosses the screen at the start. There is no Report pill against a regular.
  Mobile touch controls only show outside the battle.

## Files

| File (all PNG) | Beat and what it shows |
| --- | --- |
| `750x381-entrance.png` | About 0.9 s in: the opening two-shot of both avatars on their cyan and magenta pads, the "Aura battle!" toast, Skip and Leave |
| `750x381-entrance-plaques.png` | 0 s: the opening with the name plaques of both fighters (a plate each, the "Pixel Pete" one reads on the right) |
| `750x381-sweep.png` | About 6 s in: the wide two-shot between reads, both avatars full length at the edges of the arena, small pip rows over their heads, Leave only |
| `750x381-pick.png` | The pick window (countdown 2): the camera behind the player, pedestals ahead, Pixel Pete small behind the middle pedestal |
| `750x381-reveal.png` | The reveal: both avatars with "No move" and "Disrespect!" call-out bubbles |
| `750x381-winner.png` | The winner moment: "Pixel Pete wins the aura battle" banner top centre, both avatars, Skip and Leave |
| `750x381-end.png` | The end pedestals ("Rematch" and "Done" pads) with both avatars at the edges, "Good game! Rematch?" banner |
| `401x778-entrance.png`, `-entrance-opponent.png`, `-pick.png`, `-sweep.png` | Portrait: the first close-up (the player, plaque at the bottom), Pixel Pete's close-up, the pick (the camera is portrait aware), the two avatars at the screen edges |
| `1375x1032-sweep.png`, `-pick.png`, `-reveal.png`, `-end.png`, `-entrance-closeup.png` | Tablet landscape (`-sweep` is also the opening two-shot) |
| `1032x1375-entrance.png`, `-pick.png`, `-sweep.png` | Tablet portrait |

**Not complete:** the Studio pane is too short to show a tablet's whole screen. `1375x1032-*` hold the top 838 rows of 1032 and `1032x1375-*` the top 843
rows of 1375 (the files are 1375x838 and 1032x843). Anything in the bottom 19 % (landscape) or 39 % (portrait) of a tablet is not in these images (in
the portrait tablet the avatars' feet are in view, but the pick shot's lower half is cut). A taller Studio window would fix it. The tablet stills have no
measured boxes below.

## Facts for 750x381 (pixels in the PNGs, which are viewport pixels; measured by eye, plus or minus 8 px)

| Item | `sweep` | `entrance` | `pick` |
| --- | --- | --- | --- |
| Player head (crown above it) | x 42 to 90, y 160 to 215 (crown y 130 to 165) | x 78 to 122, y 118 to 170 (crown from y 98) | x 200 to 280, y 160 to 260 (crown y 108 to 165), seen from behind |
| Player torso | x 40 to 105, y 215 to 300 | x 85 to 135, y 175 to 265 | x 170 to 345, y 260 to 381, runs off the bottom |
| Player back item (popcorn tub) | x 0 to 45, y 205 to 300 | x 35 to 90, y 175 to 260 | x 120 to 270, y 330 to 381 |
| Pixel Pete head (top hat above it) | x 640 to 695, y 222 to 260 (hat y 185 to 225) | x 592 to 645, y 185 to 225 (hat y 146 to 185) | x 350 to 385, y 185 to 215, small, behind the middle pedestal |
| Pixel Pete torso | x 605 to 735, y 245 to 330 | x 575 to 675, y 225 to 295 | x 335 to 405, y 195 to 240 |
| Pet | off screen left | off screen left | head at x 395 to 470, y 330 to 381 |

- **Horizon and floor line:** in `sweep` and `entrance` the arena is a dark floor disc. The wall's magenta neon ring is at y 113 (`sweep`) and y 60
  (`entrance`); the floor's rim (a magenta line where the floor meets the dark wall) curves from about y 190 at the left edge to y 225 in the middle and
  back up to about y 200 at the right edge in `sweep` (y 190 to 215 in `entrance`, with the dark floor below it). Above the wall is empty dark. In `pick` the
  wall ring is at y 120 and the pedestal row at y 250 to 285.
- **Pads:** the player's cyan pad is at x 95 to 185, y 285 to 330 in `entrance` (x 40 to 120, y 350 to 381 in `sweep`); Pete's magenta pad is at x 565 to 650, y 290
  to 330 in `entrance` (x 600 to 690, y 350 to 375 in `sweep`).
- **HUD boxes:** Roblox top bar x 15 to 205, y 15 to 58. Leave pill x 645 to 738, y 68 to 113. Skip pill x 541 to 636, y 68 to 113. The toast bar in `entrance` is
  x 115 to 640, y 145 to 185. In `pick` the countdown number is x 230 to 270, y 22 to 70 and the Signature star x 345 to 420, y 12 to 85. The ScreenGui
  area starts at y 58 (so GUI coordinates are these y values minus 58).
- **Bottom quarter (y 286 to 381):** in `sweep` the middle x 130 to 590 is empty dark floor with a soft shadow; only the two pads and the avatars' feet
  (left x 40 to 120, right x 600 to 690) reach into it, so a centred strip x 130 to 590 is free. In `entrance` the same: a free dark floor, with the pads
  just above it (y 285 to 330) and long shadows. In `pick` the quarter is **not** free: the player's shoulders, the popcorn tub and the pet's head fill the lower
  left and centre (x 120 to 470), and only x 470 to 750 is empty floor. Nothing in the quarter carries information in any shot (no game text); the
  move labels sit at y 230 to 260 and the pedestals at y 250 to 285, just above it.
- Avatars are small in the wide shots (a head about 50 px, a body about 170 px) and large in the pick shot; the camera never shows the feet and the face
  of the player together in the pick.

## Notes

- Studio's window was minimised at the start, which makes the 3D view blank; it was restored (not activated) before capturing. If a later capture
  comes back white, check that Studio is not minimised.
- The opening differs by device: the landscape sizes show it as a wide two-shot, the portrait phone as two close-ups (the camera picks portrait
  variants of the same beats). Each size's battle was a later mog of the playtest session; the opening length was not checked against a first-time player's.
- Not captured: Calm (Still shots) mode, the Report pill (real players only), the tournament stage layout.
