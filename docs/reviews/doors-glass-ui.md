## UI review: doorway signs and glass look (visual, Studio Edit, 2026-11-03)
**Verdict** - fix first (no Blocker; 3 Major). Doors now read as doors and the signs are legible, but the frames look flat and pastel rather than neon, and two doors break the pattern.

Trends: the brief is current (review by 2026-12-31); nothing in it changed what I checked (pet and perk guidance does not apply). Quality lessons applied: real arcade signs, signs that fit their mesh, no overlapping UI. Studio lock released by this review; Edit mode only, nothing edited.

| Severity | Type | Issue | Where | Rule broken | Suggested fix |
|---|---|---|---|---|---|
| Major | style | Frames are flat, unlit pastel (lilac #F090FF, lemon yellow) with no glow; they read as painted planks, not neon trim. The Party and Retro yellow is also gold, which means tickets. | Party arch, Retro arch, Video Alley, Show Lounge, Jam | S5, S4, palette gold = tickets | Make frame parts Neon material in the zone's saturated colour (not near-white), thinner (about half the current width), add a PointLight or a thin outer glow line. Keep gold off doors. |
| Major | style | Frame legs lean outward (trapezoid wider at the bottom), so the door looks skewed or mis-sized rather than designed. Seen on Video Alley, Show Lounge and Jam at eye height. | Video Alley cam [174.8,5.5,-58], Jam cam [-170,5.5,-107] | S4 | Make legs vertical, or confirm the lean is a deliberate bevel and shrink it. |
| Major | style | Colour does not tell zones apart: Video Alley, Show Lounge and Jam share the same lilac frame; Party and Retro share yellow. The sign text colour changes but the frame (the thing seen from 30 studs) does not. | all arches | S5, wayfinding | One identity colour per destination (Food orange, Prize orange-gold, Show magenta, Video cyan or lilac, Party yellow-free, e.g. green) used for frame and sign text together. |
| Minor | style | Party and Retro: sign text colour clashes with the frame (Retro hot-pink text in a yellow frame; Party amber text in yellow). | c1, e1 | S1 | Text and frame from one colour family. |
| Minor | overlap/clutter | Show Lounge east door: the sign floats above the frame on bare wall with a gap, where Jam, Party and Video have it inside a header block. | cam [-22.9,5.5,-58] | consistency S3 | Seat the sign in a header like the others, or lower it to touch the frame. |
| Minor | clutter | A lone pink hexagon outline floats in the middle of the Video Alley doorway, and a magenta triangle floats by the Party arch; they read as stray props next to the sign. | Video Alley, Party arch | clutter | Remove, or tie to a wall or sign. |
| Minor | style | Video Alley and Party signs nearly touch the frame legs (little breathing room); text height is about 25% of the sign, fine. | c1, d1 | spacing | Keep 12 to 16% side margin. |
| Minor | style | Party glass shows as a flat pale grey band floating across the wall beside the arch with no frame or trim. | c1 | S4 | Give it the same cyan trim as the other glass, or darken to a tint. |

**Doorway or glass?** Mostly yes. The Prize storefront (cam [92,5.5,78]) separates well: the door is a recessed dark opening with an orange lintel, steps and floor chevrons leading to it; the glass is bracketed by cyan trim with white mullions, and the arena rails (cam [100,5.5,20]) read as frosted rails with cyan trim. Weak spot: both door and glass are dark behind, so from an angle only the trim colour and the steps tell them apart; the Prize door has no frame, only a thin orange line, so it is quieter than the framed arches and could be missed.

**Legibility.** Pixel font with a dark plate, rounded border and outline reads clearly at about 16 studs (Show Lounge, Party, Video, Retro, Food Court at 19). Not measured at 30 studs; the Prize Hall sign (about 35 studs away, cam [75,5.5,60]) is still readable but small, so 30 studs is the limit for 12-stud-wide signs. Retro and Party signs read best (high contrast on near-black).

**Text census.** Each sign 1 to 2 words (PARTY ROOM, VIDEO ALLEY, SHOW LOUNGE, FOOD COURT, PRIZE HALL, ARCADE); within the 3-word title budget; no sentences. Pass.

**Immersion.** Hero visual is the sign plate with its neon-coloured border and pixel type, which looks like an arcade marquee; nothing animates (acceptable, signs are static). What is missing: glow and bulbs on the frame, so it feels lit. Per image: Party arch shows a bold yellow frame and amber sign, heavy; Video Alley shows pink-lilac sign in a tilted lilac frame with cabinets beyond; Prize storefront shows a clean orange-lintel opening beside cyan glass and yellow chevrons; arena rails show frosted panes with cyan trim, tidy; Show Lounge shows lilac frame with the stage visible; Jam shows the lilac frame with a pink JAM neon beyond; Retro shows a yellow frame with a pink ARCADE sign; Food Court shows an orange-trimmed warm opening, the most polished of the set (text, trim and interior all match).

**Brief and criteria** - no brief supplied; judged against the hangout-ui-style neon rules and design-review-lens.

**Design-review-lens** - Colour identity per zone: finding (frames repeat). Hero: pass (sign). Clutter: finding (stray hexagon, triangle). Prototype look: finding (flat unlit frames, skewed legs). Neon fit: partial (Food Court good, yellow frames off-palette for doors).

**Data note.** Sign_JamRooms_JamRooms reads "SHOW LOUNGE" (destination from Jam, correct); Sign_DoorB_ShowLounge reads "SPORTS COURT" and Sign_DoorB_SportsCourt reads "SHOW LOUNGE" (each is the sign facing the other side, plausible). Names ambiguous, worth a glance by the author.

**Overlap audit / rubric** - not applicable (world signs, no GUI); not run.
**Screens not opened** - none of the GUI screens (not part of this task); doors not captured: Sports Court side, Photos South door, Board Cafe, LOBBY signs.
**Checked on** - Studio Edit, 11 captures at 5.5 studs eye height; signs captured twice where blank first. Not tested: 30 stud legibility on the small signs, night/lighting variants, phone viewport.
