# Venue audio: the sound beds (stage VR8)

One client audio manager (`src/client/AmbientAudio.luau`) plays a quiet looping ambience for the zone the camera is in and crossfades to the next room's as the camera nears it. Where each bed plays and how loud it is: `src/shared/AudioBeds.luau` (pure, `tests/specs/audiobeds.spec.luau`). The sound ids: `Sfx.Beds` in `src/client/Sfx.luau`.

## Rules

- **Sources: Pro Sound Effects and Daily Sounds only** (the project rule; never a random user upload). Daily Sounds are 0.5 s effects, so every bed is a Pro Sound Effects library asset ("Courtesy of Pro Sound Effects", free on the Creator Store, creator `ProSoundEffects`). Each id is recorded below and in `Sfx.luau` with its library name, what it is and its length.
- **The audience includes children**: every bed starts silent and rises over 2.5 s, nothing is a transient, all are 24 dB or more below full scale and dip further under the game's own sounds. No loud sounds, no shouting beds (the gym kids' walla, the stadium crowd and the casino payoff loops were looked at and left out).
- **Decibels, not guesses**: `Sound.Volume = 10^(dB/20)`; a bed's loudness is `gainDb` in `AudioBeds.Beds`; the sound effects play at 0.6 (about -4 dB).

## Beds

| Bed | Zones | Sound id | Library name and description | Loop | Level |
| --- | --- | --- | --- | --- | --- |
| `MallMurmur` | Lobby | 9112787259 | Glendale Galleria Mall 1 (SFX): mall, distant, reverberant, families and children walla | 36.0 s | -26 dB |
| `ArcadeHum` | Arcade, EntranceTunnel, EntrancePlaza, Raceway, PhotoRest, SportsCourt, RetroCorner, PartyRoom, VideoAlley, Backstage, MogArena | 9112813693 | Las Vegas Casino 2 (SFX): air conditioning, voices, very distant machine blips | 24.9 s | -28 dB |
| `PrizeChatter` | PrizeHall | 9112766358 | Crowd Mumble 2 (SFX): interior chatter, voices, occasional laughter | 36.0 s | -30 dB |
| `FoodCourt` | FoodCourt, BoardCafe | 9112820127 | Las Vegas Shopping Mall 1 (SFX): mall court, fountain, crowd walla | 36.0 s | -28 dB |
| `LoungeAudience` | ShowLounge | 9112885788 | Theater Walla 1 (SFX): large audience, animated conversation before the show | 36.2 s | -30 dB |
| `RoomTone` | JamRooms | 9125446543 | Command Room Tone Deep Air Conditioning Hum 1 (SFX): resonant room tone | 18.0 s | -34 dB |
| `TowerWind` | SkyClimb | 9119462999 | Spiraling Wind Data Tunnel Travelling 2 (SFX): swirling air | 31.5 s | -30 dB |
| `UtilityHum` | BackHall | 9125446564 | Command Room Tone Deep Air Conditioning Hum 2 (SFX): deep hum, light machine whine | 34.6 s | -34 dB |

**Not auditioned.** The beds were chosen from the library's descriptions and lengths, and nobody has listened to them yet (the tools here cannot play audio). Daniel should walk the venue with sound on (the rehearsal plays them in the cutover playtest) and say which feel wrong: the levels are the `gainDb` column and are one-line changes. Two to check by ear: `TowerWind` is not marked as a loop in the library, so its seam may click; `ArcadeHum` is a casino floor's air-conditioning bed with very distant blips and has no coin or payoff sounds.

## Not done: music (needs Daniel's decision)

The brief asked for a Show Lounge music loop that ducks and muffled instruments in the Jam Rooms. Neither exists inside the Pro Sound Effects / Daily Sounds rule: the libraries hold effects, not music. Candidates exist in the **APM Music** library on the Creator Store (the same "Courtesy of" licensed family as Pro Sound Effects, creator `APMOfficial`, for example "Thank Funk It's Friday" 1836860536 and "Making the Grade" 1838072897), but the rule names two libraries. Until Daniel adds APM Music to the rule, the Show Lounge plays the audience murmur and the Jam Rooms a room tone, and the manager already ducks every bed under a mog show and the game's effects, so a music bed can be added as one more entry (a sound id in `Sfx.Beds`, a row in `AudioBeds.Beds`, a documented level).

## Crossfades and the budget

- The bed of the smallest zone holding the camera plays at full (1.0). The bed of any other zone fades in over `FadeDistance` (30 studs) of that zone's edge, squared, so a doorway lets the next room's sound through; the weights are shared out when they add up to more than 1, so a doorway is a crossfade and never a louder spot. At most 3 beds play (1 at graphics quality 3 or below, when only the bed of the zone you stand in plays).
- **Audio instance budget: 3 Sounds + 1 SoundGroup + 1 Folder, ever.** A bed is created only when the camera is within 30 studs of its zone and destroyed after 8 s of silence. Nothing else is made (the spec scans the manager's source for `Instance.new`).
- **One loop, 10 Hz** (`Config.VenueAudio.UpdateHz`), in `AmbientAudio`.
- **Ducking**: the beds dip 6 dB for 1.2 s after any sound effect (`Sfx.sinceLastPlay`) and 12 dB during a mog show (the `MogShow` remote the cutscene already receives), 0.15 s attack and 1.5 s release so they never pump.
- **Player settings**: the Roblox master volume and the system mute apply on top (every bed is a Sound in `SoundService`). Setting the LocalPlayer attribute `AmbienceOff` to true silences the beds, a hook for a future settings switch (there is no audio settings screen yet).
- **Inert until the cutover**: the manager does nothing unless `Config.Venue.Layout == "redesign"` (set at VR9; the rehearsal sets it in the playtest copy), so the live venue and the staged copy are silent.

## Manual listening check (Daniel)

Walk spawn, the Arcade gate, the plaza, the Prize Hall, the food court, the Show Lounge, a Jam Room, the Sky Climb and the Back Hall in a private test server with sound on. At each, the bed should be a quiet background under the game's own sounds; walking through a door should be a smooth swap, with no click, jump or pump. Report any bed that is too loud (lower its `gainDb`), too busy or wrong for its room (name a replacement library sound).
