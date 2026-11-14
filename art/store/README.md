# Store page art: candidates (captured 2026-11-14)

Candidates for the Creator Hub icon and thumbnails of "The Aura Arcade" (`docs/cards/store-page.md`). Claude captured them; **Daniel picks the finals and uploads them in Creator Hub** (Claude cannot change Creator Hub). The PICK tags are a suggestion only. Overview: `contact-sheet.png`.

## Where they came from
- **Studio state:** place 138310403112781 in Edit, then one playtest (stopped afterwards). Sync check before the capture: 244 scripts, all hashes equal to `src/` at git HEAD `c3e3708` (`main`), i.e. the shots show the code of that commit. The venue is the live `Workspace.Venue` (layout "redesign", VR9 cutover of 2026-11-03), unedited; nothing was saved or published.
- **Avatar:** the Studio test avatar (default look, Neon Wizard Hat, Star Bunny pet, Popcorn Bucket back item from the test profile, no player name shown). Regulars and the arena crowd are the game's own NPCs.
- **Capture method:** `screen_capture` in the playtest. A temporary client-side script (nothing server-side, nothing saved) hid every ScreenGui and CoreGui, hid the overhead Aura plates and prompts, replaced the test account's name on leaderboards with "Player", and fixed the camera. The playtest used the test data store.
- **Staged items you should know about (so nothing is "misleading"):**
  - Icon ring: a flat magenta ring drawn under the avatar by the capture script. The game has no such ring on the floor. Remove it or build one if you want the icon strictly in-game.
  - T4: the second avatar is a copy of the test avatar with its hat, pet and shirt removed and the colours changed, seated at the other chair. The game cannot seat two real players in one Studio window.
  - T3 stage: see "T3" below.

## Sizes (the important part)
`screen_capture` returns the Studio 3D viewport as a JPG, **1566x753** here (wider than 16:9: 2.08:1). That is smaller than the 1920x1080 and 512x512 the pack expects (those sizes are unverified; Daniel checks the Creator Hub upload dialog).
- **Thumbnails:** `t<n>-<k>.png` are native crops, **1339x753** (16:9, cut from the middle; 113 px lost left and right). They are **below 1920x1080**. For the pick of each thumbnail there is `t<n>-<k>-1080p-upscaled.png`, the same crop stretched to 1920x1080 with Chrome's smooth scaling (a 1.43x interpolated upscale, so slightly soft). Nothing else is upscaled.
- **Icons:** `icon-<k>.png` are native square crops, **753x753** (above 512, so they only need shrinking). `icon-2-512.png` is the pick shrunk to 512x512 (downscale).
- **To get a true 1920x1080 or more:** make the Studio viewport bigger or exactly 16:9 and recapture: close the Explorer, Properties, Output and Toolbox panels (and maximise Studio on a 1080p or larger screen), or undock the viewport; or run the same script on a larger monitor. The camera positions are in the capture script below; rerunning them gives the same frames. The JPG compression of `screen_capture` also costs some sharpness. Studio's own screenshot feature was not used because the MCP cannot drive it.
- `raw/<asset>-<k>.jpg` are the untouched 1566x753 captures. `node art/store/build-art.mjs` rebuilds every PNG and the contact sheet from them (Node 22+ and Chrome only).

## Files
| File | Shows | Notes |
| --- | --- | --- |
| `icon-1.png` | Avatar (wizard hat) centre, pet at left, ring at feet, two cabinets behind | brief-complete, busier background |
| `icon-2.png` (+ `icon-2-512.png`) | Same, closer: one blue cabinet behind, big avatar, pet, ring edge at the bottom | PICK: best at 64 px; ring mostly cut off |
| `icon-3.png` | Side-on between an orange and a blue cabinet | avatar cut at the knees, ring hardly visible |
| `icon-4.png` | Avatar fills the frame, pet at left | no ring, dim, least iconic |
| `t1-1.png` | Plaza floor into the Arcade: Snake Square sign, arena stage behind, avatar and pet, one regular | |
| `t1-2.png` | Low wide view, regular seated at the Snake cabinets | |
| `t1-3.png` (+ `-1080p-upscaled`) | Raised view: cabinets with players, regulars, arena stage, avatar | PICK |
| `t2-1.png` (+ upscaled) | Prize Hall: floor wheel, four rarity pedestals with pets, "PRIZE WHEELS / ODDS SHOWN BEFORE EVERY SPIN", avatar and pet at left | PICK |
| `t2-2.png` | Front view, a regular's hat and the avatar block the right | |
| `t2-3.png` | Angled from the left, wheel edge-on | |
| `t2-4.png` | Close: wheel face and pedestals, avatar at the right edge | |
| `t3-1.png` (+ upscaled) | Aura Arena front: stage with bracket screen, crowd both sides | PICK |
| `t3-2.png` | From the left: avatar on a stage mark, host, crowd | |
| `t3-3.png` | Stage level: marks, host, bracket screen | |
| `t3-4.png` | After the final: "CHAMPION" on the screen | |
| `t4-1.png` (+ upscaled) | Board Cafe: two avatars face to face at a table, warm light | PICK |
| `t4-2.png` | Wide from above: table, booths, BOARD CAFE sign | |
| `t4-3.png` | Low, from behind the guest, Lobby and Food Court doors | |

## Honest review against the briefs (does it read at thumbnail size?)
- **Icon:** icon-2 reads at 64 px (face, hat, pink body, one blue cabinet), but the aura ring (the brief's third element) is nearly out of frame; icon-1 has every element and a busier background. All four are dark and the avatar skin picks up a grey-green cast from the Arcade's dark look; the avatar has no outfit, so it looks like a default test avatar. No text. Needs Daniel's eye (and probably a retouch or a lit, outfitted avatar) before it is the icon.
- **T1:** the Arcade is dark and the cabinets are not "packed banks": three or four cabinets and one or two regulars are visible. Reads as an arcade with the arena glowing at the back; it does not yet sell a crowd. A recapture in a busier moment (more regulars, a cabinet bank such as Run and Escape or Brick Buddies) would be stronger. I could not find a camera spot there with a clear view in the time (ray tests found the aisles walled by props).
- **T2:** the strongest. Wheel, pedestals with real pets and the odds sign are all readable. Not done: "an avatar receiving a Rare or Epic pet" (the reveal needs a real spin; the avatar just stands by). The top pedestal tier shows its pet as an example, not as a typical prize.
- **T3:** weakest against its brief. The brief wants two real avatars on stage marks with emotes. During the tournament the marks show white translucent avatar silhouettes (the game's stand-in look), a host in the middle, and the matches play in a private room, so there are no two avatars in colour on stage. The cannon is visible at the right (not launching). The bracket screen lists regulars' names (NPCs: "Pixel Pete", "Combo Carl", "Bonus Benny"), which may count as names. The shot is dark with a very symmetric crowd; it reads as an arena at thumbnail size because of the magenta stage front and the big screen.
- **T4:** the brief asks for Four in a Row; **no board is visible**. The board only appears for two real players in a match, which one Studio window cannot produce (needs the Test tab with 2 clients). The picks show the Board Cafe's warm room and two avatars sat at a table, which is honest but does not name the game. The second avatar is a plain stand-in (see above). Pixel versus smooth: all frames are smooth 3D; the arcade cabinet screens are pixel art as designed; no placeholder text found; the Board Cafe frames are the only warm-amber frames and clash with the neon set, which is intended (zone look).
- **Policy checklist:** no HUD, chat, player names (leaderboards were blanked; NPC names are in T3 only), Robux icons, timers or casino cues; wheel shot shows the odds sign. Not checked: "aura" trademark, Roblox's own image guidance.

## Capture script (for a recapture)
In the playtest Client datamodel, `RunService:BindToRenderStep` with `Enum.RenderPriority.Last` set `workspace.CurrentCamera` to Scriptable and `CFrame.lookAt(workspace:GetAttribute("CamPos"), workspace:GetAttribute("CamTarget"))`, `FieldOfView = workspace:GetAttribute("CamFov")`; a second one disabled all BillboardGuis each frame; a third replaced TextLabels containing the test account's name. Camera values used (position > target, field of view). Icons: the avatar stood at (59.5,4.1,48.5) facing +z on the ring for icon-1, 2 and 3 (icon-4: avatar at (82,4.1,56) facing +x). icon-1 (60.5,6.4,62)>(59.7,4.2,48.5) 40; icon-2 (60,6.2,58)>(59.5,4.6,48.5) 40; icon-3 (66,5.6,57)>(60.2,5,48.5) 42; icon-4 (91,4.6,56)>(82,5.1,56) 38. T1: t1-1 (100,5.2,62)>(76,6,20) 72; t1-2 (96,13,68)>(72,3,26) 70; t1-3 (112,15,76)>(74,2,30) 74, avatar near (96,4,50). T2 (avatar at (-9,5,84), wheel at (4,11,75)): t2-1 (6,6.5,97)>(1,8.6,76) 62; t2-2 (4,7,99)>(5,9,75) 68 with the avatar at (11,5,85); t2-3 (-16,6,93)>(5,9,76) 64; t2-4 (6,6.2,91)>(4,9.2,76) 58. T3 (after `tournament go`): t3-1 (100,9,-26)>(100,6,-62) 62; t3-2 (86,6.5,-34)>(100,7,-62) 58; t3-3 (100,4.5,-44)>(100,9,-66) 54; t3-4 (97,8,-30)>(100,6.5,-62) 60 after `tournament auto` finished. T4 (player seated at FourInRow_1, guest at its Seat2): t4-1 (-174,6.8,66)>(-185,3.6,66) 55; t4-2 (-168,11,78)>(-186,3.5,64) 66; t4-3 (-196,5.8,56)>(-185,4,68) 58.
