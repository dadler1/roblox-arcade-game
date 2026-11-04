# Arcade floor pass: visual review (design-review-lens, frontend-design)

Reviewer: `arcade-floor` (the builder, with the `frontend-design` skill's rules: one memorable element, restraint, structure that carries meaning, no template defaults). Seen in Studio on 2026-11-03, Edit mode, player-height (eye 5.5 to 7) and overhead (y 33) shots of the Sports Court, Party Room, Video Alley, Raceway and plaza; before shots taken the same way from the same cameras. Numbers are in `arcade-floor-plan.md`.

Design intent (the token set the pass was built to): **floor** stays the dark carpet or the room's own wood; **one rug per pocket** in a dark tint of the room's palette (Trim in the Sports Court and Raceway, Violet in Video Alley, Plum in the Party Room); **kit furniture** in the venue's existing pinks and purples with balloons as the only bright note; **no neon on the floor** (neon belongs to the loop's dashes); **one hero per room** (the Party Hub's cloud and balloons, the Sports Court's scoreboard).

| # | Question | Result | Note |
| --- | --- | --- | --- |
| 1 | Grounded in the subject | Pass | An arcade hangout: couches, poufs, balloons, a scoreboard, vending, ball racks, tyre stacks: the things a 1980s arcade or a kids' party room keeps between the machines. The Raceway has tyre stacks, the Sports Court balls and a scoreboard, the Party Room balloons |
| 2 | One characteristic hero | Pass, with a note | The Party Hub reads at once from the glass arch (cloud, poufs, three balloon clusters under the Brick Buddies ring). The Sports Court's hero is the scoreboard, but it stands against the west wall and is seen from the side first. **Minor:** a lit edge on the scoreboard's face is the one neon accent the court is missing |
| 3 | Typography | n/a | No text added |
| 4 | Structure carries meaning | Pass | The rug is the only floor treatment and it says "sit here"; the plate-on-plate pads (which said nothing) are gone; the LED dashes still mark the loop's edge and nothing else |
| 5 | Motion | n/a | None added |
| 6 | Copy | n/a | None added, and no "coming soon" |
| 7 | Tokens first | Pass | Written above before the pockets were placed; the first build used beanbags that read as pears from above and was changed to poufs after the shot |
| 8 | One palette | Pass | Rugs are `Trim`, `Violet`, `Plum` tokens; no new colour; no cyan surface |
| 9 | Quality floor | Pass, one Minor | 0 coplanar and 0 stacked plates venue-wide; every piece inside its room, off aisles, station fronts, reserved footprints and walls (spec, 543 checks). **Minor:** the Raceway's Pit Corner is four small pieces in a very large dark room and reads as lost from 20 studs; scaling the tyre stacks to 6 high and adding a speaker would fix it. Not done: it needs a part and 2,000 triangles the Arcade does not have spare |
| 10 | Generic defaults | Pass | Not a row of identical benches: five recipes (couch pit, bean ring, scoreboard stand, ball wall, snack stop, party hub, pit corner), each with a different silhouette |
| 11 | Belongs to the same game | Pass | Every mesh is one the lobby or the west wing already uses; the pinks match the cabinets and the Photo Corner |

## Findings

| Sev | Finding | Where | Next step |
| --- | --- | --- | --- |
| Major (lens 4, 11) | The aisle strips are still large, flat, bright violet rectangles (the plaza axis is 20 studs wide), the loudest floor shapes in the venue; they overlap each other at every junction (invisibly, same colour) and the loop's square caps poke past its mitred corners. Not changed: `venuepalette.spec` requires the strip to contrast 2:1 with the floor, and the strips are what the regulars' legs and the first hint follow | `VenueV2.buildAisles`, `Palette.Surfaces.Aisle` | A follow-up card: build the aisle network as one mitred polygon (no overlaps, no poking corners) and ask Daniel whether a quieter runner (a Trim strip with the LED edges doing the work) is wanted, which needs the spec's contrast rule relaxed |
| Minor (lens 2) | No neon on the new pockets by design; the Sports Court's middle is calm | pockets | A lit edge on the scoreboard; optional |
| Minor (lens 9) | Raceway Pit Corner small | `RW_Pit` | see row 9 |
| Minor | The Party Room's west (688 square studs) is the biggest empty clump left; the reserved ShuffleSlide slots and the PartyWalk's end own it | `PartyRoom` | Fill it when ShuffleSlide ships, or with one more pocket if Daniel wants it now |

No Blocker. Seen and fine: couches face each other across their rug and the benches face the scoreboard; balloon clusters stand on the floor beside the couches; nothing clips into a cabinet or a wall in any shot.
