# Venue aesthetic map: which part of the venue looks like what

Status: written 2026-11-02 by `aesthetic-map`. **Palette unified 2026-11-02 (`palette`): the palette tokens below are the names of `src/shared/VenuePalette.luau`, documented in `docs/venue-palette.md` (one palette for the venue and the UI; Cyan is a glow only, large surfaces use base or soft-surface tokens).** **Updated 2026-11-02 after Daniel's answers (section 8, all answered): the Prize Hall and the photo corner are dimmed into the neon family, no other room gets cream, the lobby stays a bright mall at dusk.**

**Why this exists.** Daniel found that cream sign plates look right in the Prize Hall but contradict the neon arcade theme when they are put on arcade machines, and asked for the venue's look to be decided up front, zone by zone, under one overall aesthetic. Agents had been choosing plates, colours and lights per task, so two agents could pick different looks for the same room. This page is the decision. It is the lookup for **colours, sign plates, materials and lighting of anything placed in a zone**. The same map is data in `src/shared/ZoneAesthetics.luau` and a spec keeps the two in step (`tests/specs/zoneaesthetics.spec.luau`).

**How to use it.** (1) Find the zone in section 4. (2) Read its sub-aesthetic row in section 3. (3) Build inside that row; cross a boundary only through section 5. (4) Check yourself against sections 6 and 7. A new zone, or a zone whose look changes, gets its map entry first (data, doc table, spec) and Daniel's approval when it is a new sub-aesthetic.

Related: `docs/arcade-redesign.md` section 2 (look bible), `docs/venue-layout-v2.md` (zones and grades), `src/shared/VenueStyle.luau` (palette), `src/shared/SignStyle.luau` (sign themes and plate maths), `docs/quality-lessons.md`.

## 1. Research: how real venues and good games do it

Most sources are industry or vendor pages, so read them as practice, not proof (L = low authority). No source I found measures what 9-15 year olds prefer in an arcade or a Roblox hangout, so the Roblox findings are hypotheses to test with the playtester, not facts.

| # | Finding (paraphrased) | Source | What it means for us |
| --- | --- | --- | --- |
| 1 | Family entertainment centres give each zone its own colour palette and tie it to consistent signs and icons, so guests find their way. | [ESA Cart, FEC design lessons](https://www.esacart.com/a-family-entertainment-center-design-lessons-from-the-pros.html) (L) | Each sub-aesthetic gets one identity colour that appears on its gate, its signs and its floor trim. |
| 2 | Active play areas use brighter, high-contrast light; dining and party areas use warmer, softer light. Lighting itself steers people between zones. | same | Lighting temperature is part of the map: cool/coloured for play, warm for eating and cosy rooms, a warm tint on the dark look for prizes. |
| 3 | Buffer spaces between loud and quiet zones (for example a lounge between the arcade and a party room) let guests decompress. | same | The Lobby, the plaza and the tunnel are buffers; do not butt a cosy room straight against a loud one without a threshold. |
| 4 | A dimly lit game floor makes cabinet colours pop; neon needs darkness to read. | [Synthwave style reference](https://chrislemke.github.io/website_designs/examples/Synthwave.html) (L); a [Dave and Buster's location page](https://presentationbuilder.internationaltrucks.com/dave-busters-staten-island) (L) | The core arcade stays dark with few saturated accents; this is why light plates on dark cabinets look wrong. |
| 5 | Next to a neon arcade floor, a chain's lounge area leans old-school (wood, leather, billiard-style) instead of copying the arcade look. | [Westword on a Dave and Buster's refit](https://www.westword.com/music/dave-and-busters-unveils-new-club-like-vibe-today-5676964/) (L) | Cosy rooms (Board Cafe) may be a different material family, as long as they share the venue's anchors. |
| 6 | The redemption counter should be a focal point with bright colour and vibrant light, near the main sightline or on the exit route; an empty-looking counter reads as under-stocked. | [Unis redemption guide](https://shop.unistechnology.com/blogs/news/redemption-counter-setup-guide-how-to-design-stock-and-optimize-your-fec-s-most-profitable-square-footage), [Betson](https://www.betson.com/?p=55699) (both vendors, L) | The counter, shelves and wheel are the Prize Hall's focal points: lit by spot lights and warm neon trim and well stocked. The room itself is dimmed like the arcade (Daniel, 2026-11-02): the focal points are bright, the room is not. |
| 7 | A stage area is lit by dimming the ambient and wall lights during a show so attention goes to the stage. | [Chuck E. Cheese redesign document](https://ia802301.us.archive.org/11/items/phase-3-design-refinement/Phase%203%20Design%20Refinement_text.pdf) (L) | The Mog Arena keeps a dim base with key spots (matches the existing show-mode dim); the Show Lounge, which did too, was retired in R-0026. |
| 8 | Theme parks move between themes in small steps, use tunnels and plazas as buffers, mark the boundary on the ground, and change area music; abrupt re-themes were criticised. | [Mouse Planet, Walt Disney World theming](https://mouseplanet.com/walt-disney-world-theming-part-2/774/) (L); [a Disneyland vs Macau transition-zone essay](https://dgottwald.org/travel-blog-archive/archives/87) (L) | Section 5: every boundary has a buffer or a bridge element, never a hard cut. |
| 9 | Colour coding of zones only works if the colours are few, distinguishable and used with no exceptions, and it needs a second cue (name, number, icon) so it works without colour. Decide the logic before designing the signs. | [Colour, contrast and coding module](https://www.studiomatrx.org/students/wayfinding-and-environmental-graphics/colour-contrast-and-coding) (L); [airport signage manual](https://flycolumbus.com/wp-content/uploads/2023/11/CRAA_SignageStdsManual_March2019.pdf) (M) | One identity colour per sub-aesthetic, always paired with an icon and a name; the sign construction is shared by all zones. |
| 10 | Hospitality lighting guides put dining at about 2700-3000 K and task areas cooler; mixing colour temperatures inside one area looks inconsistent. | [Montreal Lighting](https://www.montreallighting.com/blogs/lighting-guides/restaurant-lighting-design), [Flexfire](https://flexfireleds.com/blog/color-temperature-tips-every-commercial-designer-must-know/) (both vendors, L) | Roblox has no Kelvin setting; we use it as a warm / neutral / cool hint for the zone grade and keep one temperature per room. |
| 11 | Environment language is a deliberate, consistent shape vocabulary: rounded forms read as safe and non-interactive, rectangles as usable, pointed forms as hazard. | [80.lv, defining environment language](https://80.lv/articles/defining-environment-language-for-video-games/) (L) | Chunky rounded shapes are the venue-wide vocabulary; each sub-aesthetic varies the sign outline, not the whole language. |
| 12 | Level-design practice sets colour-temperature rules per area, keeps landmark colours inside the palette, and uses a limited palette to contrast calm and busy areas. | [80.lv, level design dos and don'ts](https://80.lv/articles/the-art-of-level-design-dos-and-donts/) (L); [the Level Design Book, environment art](https://book.leveldesignbook.com/process/env-art) (M) | Matches the plan: a palette per zone, landmarks (dome ring, joystick, Sky beacon) in the venue palette. |
| 13 | Roblox hub guidance: a central hub with distinct activity zones, bright colours, neon lights and varied architecture; neon-club and lobby maps are the common hangout look on the marketplace. | [creation.dev social ideas](https://www.creation.dev/ideas/social) (L); [Roblox lounge maps listing](https://builtbybit.com/resources/roblox/maps/lounge/) (L) | Neon on dark is the recognisable hangout idiom for this age group (hypothesis); distinct zones inside one hub are the norm. |
| 14 | Brookhaven RP, the most visited Roblox experience, is a town of distinct places (houses, shops, school) players move between freely, not one uniform look. | [RoWatcher on Brookhaven](https://rowatcher.com/news/what-is-brookhaven-rp-why-400k-players-choose-roblox-s-biggest-game) (L) | Variety of places inside one coherent town is normal for the audience; consistent anchors, varied rooms. |
| 15 | Roblox's own survey: 68% of Gen Z (13-28) say branded items must match the game's theme. | [Roblox Replay 2025](https://about.roblox.com/newsroom/2025/12/roblox-replay-decoded-search-style) (H, company survey; summarised in `docs/trends.md`) | The audience notices theme mismatch in items; the same instinct likely applies to a sign that does not match its room (hypothesis). |

Principles the research gives, in one line each: one set of anchors for the whole venue; one identity colour and one temperature per room; buffers and small steps at every boundary; a second cue next to every colour; the most special room (prizes) stays inside the dark neon look and stands out by warm neon and spot lights on its prizes, not by being bright.

## 2. The overall aesthetic and its anchors

**Neon 80s mall arcade at night.** A dark base (deep navy and violet), a few saturated neon accents, glossy plastics, chunky rounded shapes, and Memphis shapes (triangles, squiggles, rings) overhead. The Arcade side is about 80% dark, 15% mid-tone and 5% neon. The "daylight" rooms (the lobby promenade, the Board Cafe and the Food Court) turn the ratio around: light, warm surfaces with neon only as accents, so the neon reads as special when you walk back into the Arcade. The Prize Hall is no longer one of them: it is dark like the Arcade with warm (coral, peach, honey) neon and spotlit prizes. Every room is still the same venue because the anchors below never change.

**Anchors that hold in every zone (nobody overrides these):**

| Anchor | Rule | Source |
| --- | --- | --- |
| Palette base | `VenuePalette` (`docs/venue-palette.md`): base darks Ink, Carpet, Wall, Body, Trim, Plum, Violet; soft surfaces Lilac, LilacDeep, Pearl, Blush, Rosewood (three tones), CoralDeep, Steel, Chain; neon Magenta and Coral (the primary pair) with Peach and Pink; identity Lime, Sun, Purple, Orange; glow Cyan (a thin line or a light, never a surface); ticket Gold. Large surfaces use base or soft-surface tokens only; a new colour is added to the palette doc first | `VenuePalette.luau`, `docs/venue-palette.md`, `tests/specs/venuepalette.spec.luau` |
| Gold | Gold is for tickets only, never decoration; no casino red and gold | `VenueStyle.luau`, redesign section 2 "Never" |
| Fonts | `Arcade` for machines and neon plates; `FredokaOne` for zone names and all UI (and for the reserved cream plates); `GothamMedium` for UI body copy | `SignStyle.Fonts`, `hangout-ui-style` |
| Shape language | Chunky, rounded, toy-like (16 px radius on UI, rounded plates with a bezel in the world); flat hand-painted meshes with one albedo; no text, logos or baked glow in any mesh or texture | redesign sections 2 and 6 |
| Sign construction | Every world sign is one plate that fills its mesh's sign area (less a small inset), with a bezel and lettering that passes contrast 4.5:1; the theme only changes colours, glow and font | `SignStyle.luau`, `quality-lessons.md` rows 13-15 |
| Glow | Glow comes from Neon-material parts, practicals and lights, never from a baked texture; no light casts shadows; nothing flashes faster than 3 times a second; no full-screen strobes; at most 8 particle emitters, 24 beams, 64 lights in the venue | redesign sections 2 and 5 |
| Light engine | Future lighting, night clock time, gentle Atmosphere haze, existing Bloom; a client-side zone grade per zone (`VenueLayout.grades`) | redesign section 2 |
| Originality | No real brand names or recreations; original names only | `CLAUDE.md` |
| Second cue | Colour never carries meaning alone: every zone identity colour travels with a name and an icon | research finding 9 |

## 3. Sub-aesthetics

Fifteen sub-aesthetics cover the 20 zones (the fifteenth, `bumperRink`, is a room inside the Sky Climb zone, not a zone: `ZoneAesthetics.Rooms`, card `docs/cards/bumper-cars.md`). They are grouped in two families: the **night family** (sign theme `neon`: the dark core and every neon variation of it, the Prize Hall now among them) and the **daylight family** (warm, light surfaces: lobby, cafe, diner). **No sub-aesthetic uses the `cream` sign theme** (Daniel, 2026-11-02): it stays in the code as a reserved theme. The daylight rooms use `neon` plates in their own warm accent, the way a real retro diner or cafe has neon signs, so every sign in the venue is one family. Ids are the data keys in `ZoneAesthetics.luau`. Palette tokens are named in section 2. "Grade" is the `VenueLayout.grades` name. Each sub-aesthetic has one **identity colour** (data field `accent`; it frames the gate, the floor strip and the sign bezel): arcadeNeon Magenta, retroCrt Sun, videoAlley Cyan, partyBay Orange, photoPop Magenta, raceway Cyan, sportsCourt Cyan, prizeHall Coral, boardCafe Sun, diner DinerRed, skyClimb Lime, bumperRink Lime, backHall Trim, lobby MallTeal, mogStage Magenta. The identity colour is always one of the row's palette tokens.

| Id | Name | Mood | Palette tokens | Materials | Lighting and grade | Sign theme | Signage shape language | Prop family | Must NOT use |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `arcadeNeon` | Arcade Neon (the core) | electric, busy, night-time energy | Magenta, Purple, Peach, Carpet, Wall, Body, Trim, Ink (small accent: Magenta), plus each game's identity colour on its own cabinet | arcade carpet, cabinet laminate, brushed metal, black rubber aprons, Neon-material lines | cool, dark: grade `dark` (tunnel `magenta`); few saturated practicals, no warm fills | `neon` | marquee bulb border or neon tube frame, pixel `Arcade` lettering with a glow stroke, a big pixel icon; hung on chains from the truss | cabinets in banks, Memphis ceiling shapes, loop LED dashes, benches, bins, giant joystick, facade arch | cream or white plates, flat black plates, warm wood, terrazzo, Gold as decoration, pastel fills |
| `retroCrt` | Retro CRT Corner | cosy, low, nostalgic | Sun, Orange, Plum, Carpet, Rosewood (small accent: Sun) | wood-grain cabinet laminate, fabric, dim plastic | warm-amber, lowest ceiling (14): grade `sunYellow` | `neon` | same plates, sun-yellow glow, chunkier pixel letters, bulbs kept sparse | wood-grain upright cabinets round a hanging CRT cluster, beanbags, string bulbs | cyan and magenta floods, chrome, cream plates |
| `videoAlley` | Video Alley | dark, cyber, black-light | Purple, Lime, Magenta, Ink, Carpet (small accent: Purple) | glossy black, rubber, Neon strips | black-light, near black: grade `blackLight`; light-lock at the door | `neon` | thin tube outlines and angular chevrons in cyan or violet only, no bulbs, small and low | haptic-style frames, light-lock baffles, glow tape, floor arrows | warm colours, white light, cream, orange |
| `partyBay` | Party Room | open, glowing, festive | Orange, Sun, Magenta, Lime, Wall (small accent: Orange; Lime only for the ball pit's balls) | glass panels, glossy plastic in confetti colours | warm-coloured glow: grade `orange` | `neon` | round, balloon-like bezels with an orange glow, friendly lettering | balloon clusters, bunting, open party tables, Brick Buddies arc | doors, "reserve" or "private" wording (hangout-label risk), cream |
| `photoPop` | Photo corner | pop, selfie-ready, hot-pink neon on dark | Magenta, Pink, Purple, Carpet, Wall, Ink (small accent: Magenta) | dark violet floor, glossy plastic booths (their own pink meshes), curtain fabric, Neon-material hot-pink trim | dark like the Arcade (it is inside the dark look; no tint of its own): grade `darkPink` | `neon` | navy plate with a hot-pink bezel and glow (as the photo sign already is) | photo booths, selfie backdrop (a deep violet panel in a hot-pink neon frame), benches, vending machines | cream plates, flat black, orange, a bright or pastel pink wash on floors, walls or panels |
| `raceway` | Raceway | fast, sharp, competitive | Cyan, Ink, Pearl, Magenta, Wall (small accent: Cyan) | glossy dark plastic, black and white checker, rubber | cool racing blue: grade `racingBlue` | `neon` | forward-leaning shapes, speed chevrons, checker bezel; cyan glow | start gantry, racing rigs in a fan, cartoon tyre stacks, colonnade | warm colours, cream, Diner Red (that is the diner's) |
| `sportsCourt` | Sports Court (and the west annex, R-0026) | clean, bright, athletic | Orange, Pearl, Sun, Trim, Wall (small accent: Orange) | lane wood, painted court lines, smooth plastic | neutral-cool, the brightest of the night family: grade `cyan` | `neon` | scoreboard-style segmented plate (square corners, cyan glow) | hoops, Ramp Roll lanes, air hockey, ball racks, bench rows | Memphis clutter, cream, dim black-light effects |
| `prizeHall` | Prize Hall | warm neon, rewarding, spotlit prizes, a destination | Coral, Peach, Pink, Plum, Carpet, Wall, Trim, Ink, Rosewood (small accent: Coral); Gold for tickets only | dark carpet and walls, glossy plastic, Neon-material trim in coral, peach and honey, honey wood shelves, glass | dark like the Arcade, a touch warmer (client tint: ambient (88, 58, 82) at brightness 1.4 against the Arcade's (62, 52, 92) at 1.3): grade `darkWarm`; spot lights on the counter, shelves and wheel | `neon` | the cabinets' construction: a navy plate with a glowing coral (or peach, ticket-honey) bezel and glow-stroked pixel lettering, filling the board or the mesh's sign area | prize counter, shelves stocked with prizes, ticket muncher, wheels with odds signs on a lit plinth, mascot, benches in the six claw slots | cream or white plates, flat black plates, a bright grade, magenta or cyan floods (the room's neon is coral, peach and honey), fake or non-playable claws |
| `boardCafe` | Board Cafe | cosy, unhurried, lamp-lit | Sun, Rosewood, RosewoodLight, Blush, Wall (small accent: Sun) | planks, fabric rugs, acoustic tile | warm (about 2700 K feel): grade `warm` | `neon` | a small amber neon plate, like a cafe window sign; no bulbs | board tables on 3 rugs, party booths, the dice sculpture, pendant lamps, shelves of board-game boxes | magenta or cyan floods, cabinets, Memphis shapes, cream |
| `diner` | Food Court and Snack Bar | retro diner, sweet, bright | Coral, CoralDeep, Pearl, Lilac, Violet, Peach (small accent: Coral) | checker tile, chrome edge, red vinyl, glass | warm (about 3000 K feel), bright: grade `warm` | `neon` | coral or peach neon script-style plate with a chrome-look bezel | curved counter with 6 stools, the soft-serve cone, menu boards, napkin and sauce props | purple and cyan neon, arcade cabinets, cream |
| `skyClimb` | Sky Climb | high, cool, night sky | Lime, Purple, Wall, Ink, Pearl (small accent: Lime) | Neon beacon, metal truss, smooth plastic | cool green night: grade `coolGreen`; the beacon is the light | `neon` | arrow and chevron plates pointing up, lime glow, big star icon | tower, perch, beacon star, cloud shapes | warm colours, cabinets, cream |
| `bumperRink` | Bumper Rink (a room inside the Sky Climb zone) | chunky, bouncy, friendly neon: a toy rink for friends | Lime, Steel, Ink, Wall, Purple, Magenta, Orange, Sun, Pink, Pearl (small accent: Lime; car tints Lime, Orange, Magenta, Sun, Purple, Pink) | DiamondPlate steel floor, Ink padded rail (Fabric), Neon-material Lime strip and underglow, generated rounded car meshes | cool green night like the Sky Climb (grade `coolGreen`, the zone's): two lights under a truss at y 18 to 20, no shadows | `neon` | no sign of its own: a neon-tube car pictogram and the retexted Sky doorway plate (BUMPER CARS) | cars, padded rail with corner meshes, bay posts with lamp caps, deck benches, a bin | Cyan as a surface (glow line only), cream, Gold, warm floods, cabinets, a counter or score on screen, text or logos in any mesh |
| `backHall` | Back Hall | utility, dim, plain | Wall, Trim, Ink (small accent: Trim) | concrete-look smooth plastic, metal | none: grade `none`, ceiling 12 | `neon` (kept to a single dim stencil sign if any) | plain stencil plate, no bulbs, no icon art | crates, shelving, a locked-door look | decorative neon, bright accents, cream |
| `lobby` | Lobby promenade | welcoming, first impression, mall at dusk | Magenta, Lilac, LilacDeep, Pearl, Violet, Wall (small accent: Magenta) | terrazzo, brushed metal, glass skylights, planters | neutral and bright (about 4000 K feel), 32 high: grade `neutral` | `neon` | storefront lightbox with a neon tube frame in the destination's identity colour | palms and planters, compass inlay at spawn, storefront gates, canopy prow | cream plates, dark cabinet-room clutter |
| `mogStage` | Aura Arena and Backstage | film set, spectacle, spotlit | Magenta, Purple, Ink, Trim, Cyan (small accent: Magenta) | stage gloss, black rubber pit, LED screens, truss | dark with key spots: grade `keySpots` (Backstage `dim`); show-mode dims the bowl | `neon` | broadcast-style ribbons and lower-third plates in magenta and cyan, huge and legible | truss, spot cans, camera dolly and crane, tiers, animated crowd, dome ring | cream, warm wood, cosy lamps, countdowns on anything paid |

**Roofs (2026-11-03, `src/shared/RoofPlan.luau`, `RoofPlan.Looks`; the audit is `docs/reviews/full-roof-audit.md`).** Every zone has a roof at its own ceiling height, one continuous roof over the whole footprint. The underside wears a token from the zone's sub-aesthetic (the spec checks it is one of its palette tokens and a base or surface token): `arcadeNeon`, `videoAlley`, `photoPop`, `raceway`, `skyClimb` and `mogStage` Ink (the arena's roof is the 72-high dome over the whole rotunda); `retroCrt` and `prizeHall` Plum; `boardCafe` Blush in Fabric (acoustic tile); `diner` Lilac; `lobby` LilacDeep; `sportsCourt` Trim; `partyBay` and `backHall` Wall. Where a wall is lower than its roof, a header in the wall's own colour closes it; where two roofs differ, a step fascia in the taller room's roof colour closes the face. Nothing is open to the sky: the Lobby's skylights are lit panels under the roof, the Sky Climb is roofed at 72 and the arena's glass is sealed by the dome.

**Which sub-aesthetic does a sign belong to?** The zone it hangs in or stands on. Two exceptions, both so thresholds read well: a **storefront gate sign** belongs to the zone it opens into (so the Prize Hall's gold-door sign on the lobby side is a neon plate in the hall's coral), and a **wayfinding blade** belongs to the zone it hangs in but borrows the destination's identity colour (a "PRIZES" blade in the Arcade is a neon plate in Gold-free warm honey).

## 4. Zone map: all 20 zones, one sub-aesthetic each

The data is `ZoneAesthetics.Zones`; a spec parses this table and fails if the two differ. The first two columns are machine-read (zone name and sub-aesthetic id, both in backticks).

| Zone | Sub-aesthetic | Why |
| --- | --- | --- |
| `Lobby` | `lobby` | The mall promenade and spawn: a bright, welcoming first impression, neutral grade. |
| `Arcade` | `arcadeNeon` | The main building and the core look; the loop and the gaps between zones are Arcade floor. |
| `EntranceTunnel` | `arcadeNeon` | The pinch before the reveal; magenta tube ribbons make it the Arcade's own airlock from the lobby. |
| `EntrancePlaza` | `arcadeNeon` | The atrium with the Snake arc, the joystick and the mascot: the Arcade's showpiece, no grade entry so it stays `dark`. |
| `Raceway` | `raceway` | Mountain Racers fan behind a colonnade; its own speed-blue identity. |
| `PhotoRest` | `photoPop` | Photo booths and benches in a hot-pink neon nook on a dark floor (dimmed to match the arcade, Daniel 2026-11-02); stays on the neon side. |
| `PrizeHall` | `prizeHall` | Redemption counter, wheels and prizes: dimmed to match the arcade (Daniel, 2026-11-02), with warm coral, peach and honey neon and spot lights on the prizes; its signs are neon plates. |
| `SportsCourt` | `sportsCourt` | Hoops, lanes and air hockey: a clean, bright court look. |
| `RetroCorner` | `retroCrt` | Low, cosy alcove with wood-grain cabinets round a CRT cluster. |
| `Backstage` | `mogStage` | The walk-on to the stage and the CHAMPIONS wall: part of the arena's film set. |
| `PartyRoom` | `partyBay` | The open glass party bay in the north-east corner. |
| `VideoAlley` | `videoAlley` | The dark black-light room behind a light-lock. |
| `MogArena` | `mogStage` | The rotunda built as a film set under key spots. |
| `BoardCafe` | `boardCafe` | Warm wood, lamps and board tables. |
| `FoodCourt` | `diner` | Curved counter, stools and the cone: a retro diner. |
| `WestAnnex` | `sportsCourt` | The small arcade annex in the old lounge's east half (R-0026): Basket Toss lanes and Bagel Tennis tables, the Sports Court's look (Orange accent, grade `cyan`), so no new look. |
| `ShowLounge` | `backHall` | The old lounge's west part, sealed since R-0026 (roof and shell stay, no door); it keeps the internal name, as `SpellVolley` and `SkyClimb` keep theirs. Plain, no grade. |
| `JamRooms` | `backHall` | The sealed Jam Rooms (R-0026): no door, plain, no grade. |
| `BackHall` | `backHall` | The storeroom: utility, dim, plain. |
| `SkyClimb` | `skyClimb` | The tower and its beacon: night-sky green. |

**Off-venue look (not a layout zone, so not a row above): `AuraRings`** (`ZoneAesthetics.OffVenue`, sub-aesthetic `mogStage`, grade `keySpots`). The private training rings far east of the venue where casual aura battles are played: a miniature of the arena's film set (Ink floor and roof, a Magenta neon floor ring, Wall and Trim low walls with a Magenta strip, Cyan only as the thin mark glows and the spot lenses, a truss arc with two spot cans). No signs, no cream, no countdowns, no crowd. See `docs/cards/aura-private-arena.md`.

## 5. Thresholds: how two sub-aesthetics meet

The venue must never look stitched. Disney-style practice (finding 8) is to move in small steps, put a buffer between very different themes, and mark the boundary on the ground. For us:

1. **Door frame in the destination's colour.** Every gate, arch or door into a sub-aesthetic is framed with a neon tube (Neon material, about 0.3 wide) in the destination's identity colour, even when the destination is a warm room. Both sides therefore share one element: the neon tube.
2. **Floor transition strip.** A 6-stud strip across the doorway (3 studs each side) blends the two floors: the source floor's trim colour on one half, the destination's on the other, with an LED line in the destination's identity colour between. No bare seam between two different floor materials.
3. **A step, not a cut.** Whenever the sub-aesthetic changes, something physical also changes: a ceiling height (tunnel 18 to 16 then atrium 40), a floor level (Prize Hall +1.2, the pit -4), a colonnade, a light-lock, an arch. The eye reads "new room" from the step, so the palette can change without a fight.
4. **Lighting blends over time and space.** The zone grade should ease in over at least 0.5 seconds or about 12 studs as the player crosses (never snap), and each room keeps one temperature. Practical lights spill 6-10 studs through a doorway so the colour of the next room is visible before the player enters.
5. **A shared accent at the boundary.** Place one object in the identity colour of the room you are leaving on the inside of the threshold, and one in the destination's: for example Magenta tube ribbons at the tunnel (the lobby's accent carried into the Arcade), a gold chevron path leading to the Prize Hall's door (the path is the only Gold decoration allowed, because it points to where tickets are spent).
6. **Buffers for big jumps.** The largest jumps are bridged by a buffer space, never adjacent: lobby (bright) to Arcade (dark) goes through the tunnel and plaza; Arcade (dark violet) to Prize Hall (dark, warm coral) goes through the glass storefront with a gold door and a lit threshold, and the warm tint fades in over the doorway; Food Court (warm) to the west annex (the Sports Court's cool, bright look) goes through the annex's own gate at (-96, 6), with an Orange frame and a warm light that fades over 12 studs (door B is the Sports Court's door into the annex, not the Food Court's).
7. **What every side keeps.** Same two fonts, same plate construction (bezel, glow stroke, contrast), same rounded chunky shapes, same Future lighting and no shadows. These make the neighbours recognisably one venue.
9. **Every doorway is lit, framed and named (2026-11-03, Daniel: the venue is too dark to tell where a room ends).** A gate gets a neon tube frame in the colour of the room it opens into (rule 1) and, on each face, a neon sign plate above it that names the room beyond in that room's identity colour (`DoorwayPlan.accentFor`: the map accent, except the Video Alley in Lime so its door does not look like a purple one; `DoorwayPlan.Names`, 12 characters or fewer; `DoorwayPlan.Doorways` lists which gate gets what). Where the wall stops at the door's top a navy header hangs in the opening and carries the plates. A pane of glass is the opposite of a doorway: frosted tint on the Glass material, a lit cyan edge along its top, and on tall panes a frosted band at chest height and chrome mullions (`GlassDress`, `Config.Venue.Glass`), so nobody mistakes it for an opening and nobody walks into it. Built by `DoorwayDress` and `GlassDress` (flags `Config.Venue.DressDoorways` and `DressGlass`); applied to the saved venue by `scripts/studio/doors-glass.luau`.
8. **Cream is reserved.** No zone has cream sign plates (Daniel, 2026-11-02). `SignStyle` keeps the cream theme in code for a future decision; nothing uses it. The Prize Hall's generated meshes keep their own cream and coral colours as lit objects in a dark room, never as plates.

**Pairs that touch and what bridges them:**

| From | To | Bridge |
| --- | --- | --- |
| `lobby` | `arcadeNeon` (tunnel) | the tunnel's magenta ribbons; terrazzo gives way to carpet over the 72-wide lip; a canopy prow marquee |
| `arcadeNeon` | `prizeHall` | the 45-degree glass storefront, the gold door with a magenta tube frame, gold chevron path, +1.2 step; the hall's coral and honey neon glows through the glass, a warm cousin of the Arcade's violet |
| `lobby` | `prizeHall` | the lobby-side gate: Violet gate frame, neon sign plate in the hall's coral (a storefront sign belongs to the room it opens into) |
| `lobby` | `boardCafe`, `diner` | storefront gates with Violet frames; the Cafe's amber and the diner's red neon plates echo the tube frame |
| `diner` | `prizeHall` | door A with the gold PrizeWalk: the diner's warm light gives way to the hall's dark warm neon over the doorway, a coral tube frame on both sides |
| `diner` | `sportsCourt` (west annex) | the annex's gate at (-96, 6), 24 wide: an Orange tube frame, the diner's warm light fading to the cool bright annex over 12 studs, a plate naming the annex on each face |
| `arcadeNeon` | `raceway` | the four-column colonnade and the speed-blue floor LEDs |
| `arcadeNeon` | `videoAlley` | the light-lock (baffles) so the black-light room is seen only after the lock; floor LEDs shift from the loop's magenta to violet |
| `arcadeNeon` | `retroCrt` | the partial wall with an arch; the loop's magenta LED turns sun-yellow under the arch |
| `arcadeNeon` | `sportsCourt` | open edge along the loop: a clean Pearl floor line and the loop's magenta LED, the court lights lift one step brighter |
| `arcadeNeon` | `partyBay` | the open archway with no door, orange tube frame |
| `arcadeNeon` | `photoPop` | a pink tube arch off the Video Alley spine and plaza edge |
| `arcadeNeon` | `mogStage` | the dome columns, stanchions and rope at the mouth; Backstage tunnel under the north loop |
| `arcadeNeon` | `sportsCourt` (west annex) | door B on the Arcade's west edge: Orange tube frame, the Arcade carpet fading to the annex floor in the 6-stud strip. The Sky Climb door at the annex's north end opens into the bumper rink (R-0044 P3, 2026-11-18): a Lime tube frame, BUMPER CARS on the annex face, SPORTS ANNEX on the rink face |

## 6. Do and don't (checkable)

**Do**
1. Look the zone up in section 4 before choosing a colour, plate, material or light, and name the sub-aesthetic in your report.
2. Take the sign theme from `ZoneAesthetics.signThemeFor(zone)`: `neon` in every zone (the cream theme is reserved and unused).
3. Give every neon plate a glow stroke in its accent and a bezel; never use the reserved cream plate.
4. Make every sign fill its mesh's own sign area (inset at most 6%), with no old frame showing and no overlapping texture.
5. Use one identity colour per room and carry it to the gate, the floor strip and the signs; add an icon and a name.
6. Keep one lighting temperature per room and set the zone grade to the one in the table.
7. Build thresholds from section 5 (tube frame, strip, step, shared accent).
8. Keep gameplay surfaces plain parts and the mesh a skin, as in the redesign.
9. Update this page, `ZoneAesthetics.luau` and the spec together when a zone or sub-aesthetic changes.

**Don't**
1. No cream, white or pastel sign plates anywhere (the cream theme is reserved, no zone uses it).
2. No flat black plate on a coloured mesh (quality lessons 14 and 15); a neon plate is deep navy with an accent bezel, not black.
3. No neon plate without a glow stroke and bezel.
4. No sign larger or differently shaped than its mesh's sign area; no sign without a theme.
5. No Gold as decoration, no casino red and gold, no slot machine or coin pusher shapes, no jackpot wording, no chasing bulbs around a wheel, no countdown on anything paid.
6. No door and no "reserve" or "private" wording on the Party Room (hangout-label risk, `docs/trends.md`).
7. No claw prop or "coming soon" sign in the six claw slots until CLAW1 is approved.
8. No second font family on world signs, no emoji as sign art, no baked glow in textures.
9. No mixing of two lighting temperatures inside one room; no hard grade snap at a doorway.
10. No zone without a map entry, and no hand-picked sign theme that contradicts the map.

## 7. Review checklist (for `ui-reviewer`, `playtester`, art builders)

Tick each for every zone you touched or visited; a failure is a Major (a Blocker if it is a cream plate anywhere or a flat black plate on a coloured mesh).

| # | Check | How |
| --- | --- | --- |
| 1 | The zone's sub-aesthetic is named in the report and matches section 4 | read the map |
| 2 | Sign theme matches (`neon` everywhere; no cream plate anywhere) | `ZoneAesthetics.signThemeFor`, plate colours in the screenshot |
| 3 | Plates fill the mesh's sign area, with a bezel, and the letters read at 30 studs | screenshot at 30 studs; `SignStyle` specs |
| 4 | Neon plates have a glow stroke and a bezel | screenshot |
| 5 | Palette: only the row's tokens (plus game identity colours on cabinets); Gold only on tickets | colour pick on three props |
| 6 | Materials match the row; no cream plates, and wood only where the row names it; no Neon material faces on a daylight prop | `execute_luau` material count per zone |
| 7 | Lighting: the grade in the table; one temperature per room; no hard snap at the door | walk the doorway |
| 8 | Threshold has a tube frame in the destination colour, a floor strip and a step | screenshot of each gate you touched |
| 9 | Props belong to the row's family and none is on its "must not" list | scan the zone |
| 10 | Colour is never the only cue: each zone has an icon and a name | look at the zone's gate sign |
| 11 | Data and doc agree | `lune run tests/run zoneaesthetics` |
| 12 | Phone landscape (750x381) check: the zone's identity colour reads from the loop | device simulator screenshot |

## 8. Open questions for Daniel

Daniel's answers (2026-11-02). All questions are answered; this section is the decisions record.

1. **Should the Board Cafe, Food Court and Lobby also get cream sign plates later?** *Answered: no other room gets cream.* The cream theme is reserved in code and unused.
2. **Is the Prize Hall allowed to stay this bright?** *Answered: no.* His words: "I think it's a good idea to dim the prize hall to match the arcade. Just make sure the aesthetic of the prize room matches the aesthetic of the arcade." The Prize Hall is a sub-aesthetic of the night family: dark like the Arcade with a slightly warmer client tint (grade `darkWarm`), coral, peach and honey neon, spot lights on the counter, shelves and wheel, and neon sign plates. *Answered as a follow-up: keep it slightly brighter and warmer than the arcade* (brightness 1.4 against 1.3, ambient (88, 58, 82) against (62, 52, 92)), so the prizes read. The first-cabinet check (Snake first, from the plaza) is repeated in the studio rehearsal.
3. **Lobby: a bright mall at dusk or a dark mall at night?** *Answered: a bright mall at dusk, neon only on storefront frames* (the lobby stays neutral and bright, grade `neutral`).
4. **The photo corner, left pale pink next to the dark hall and arcade (found while restyling the hall).** *Answered: dim it into the same neon family.* Dark violet floor, a deep violet selfie backdrop in a hot-pink neon frame, hot-pink neon lines; the booths, vending machines and benches keep their own pink mesh colours; the sign plates stay neon magenta. It is inside the dark look already, so it has no lighting tint of its own.
