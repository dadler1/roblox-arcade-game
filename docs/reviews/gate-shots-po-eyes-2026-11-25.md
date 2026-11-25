# Gate shots: PO eyes-on findings (2026-11-25)

Set `docs/releases/2026-11-24-finalB`, 24 shots. The PO looked at each shot. The gate diff passed all 24, because it compares a build with itself. These findings are taste and state problems that the diff and the measured lines do not catch.

## Wrong state in the shot (the shot cannot show the real experience)

| Shot | Finding |
| --- | --- |
| results-land, results-tab | The Results panel shows a forfeit with +0 tickets. A golden shot must show a win with a payout. |
| arcade-land, arcade-port | Snake shows "CRASHED!" with score 0. No game is in play. |
| clash-land | Only Leave and Skip show. No clash panel, no opponent, no aura. |
| goals-land | Empty state only: "Play 1 game to unlock goals" in a large empty panel. |
| wheel-menu-land | 3 wheels. R-0056 adds the 4th after this set. |

## Layout

| Shot | Finding |
| --- | --- |
| board-land | The panel frame runs off the bottom of the screen. The bottom border is missing. |
| arcade-land | The same: the frame runs off the bottom edge. |
| wheel-reveal-land | The wheel touches the panel bottom. Large empty area under Done and Wheels. |
| wheel-reveal-tab, shop-tab, results-tab, goals-land, shop-port | Large empty space inside the panel. The panel is much taller than its content. |
| shop-port | "Buy R$ 50" wraps to 2 lines. The Medium pack name loses "(Medium)". |
| hud-tab, venue-lobby | The 4 HUD icons sit on top of the PRIZES neon sign text. |
| hud-port | The top-right icons change order (Emotes, Style, then Help, Battle) against landscape (Help, Battle, Emotes, Style). |
| venue-raceway | A Racers steering wheel overlaps the Jump button and the Spin button. |

## Copy and truth

| Shot | Finding |
| --- | --- |
| shop-* | "Best value" sits on the Small pack. Both packs give 2 tickets per Robux, so the badge is not true. |
| all HUD shots | "50/50" under Spin! has no meaning for a new player. |
| board-land | Uppercase pixel font for long help text ("TAP A PIECE, THEN A SQUARE") is hard to read. |
| board-land | The captured-pieces box shows 6 and 6 pieces at the start of a match. Check what it counts. |

## Venue views (camera and dress)

| Shot | Finding |
| --- | --- |
| venue-lobby | The first view is the outside of the Prize Hall over a large empty floor. It is not a hero view. |
| venue-prizehall | The camera faces a wall with 2 benches. No wheel, no prizes. |
| venue-raceway | The camera sits inside a Racers cabinet. |
| venue-arcade | The camera looks at the backs of the crowd through glass. All NPCs have the same build and hair (card 121). |
| venue-partyroom | A dark, nearly empty room with 1 cabinet. A neon shape is cut at the top. |
| venue-videoalley | A dark corridor with bare walls. The cabinets stand together at the far end. |
| venue-foodcourt | Bare grey concrete walls. No food stalls in view. A "SPORTS ANNEX" door shows. Check that the annex still exists. |
| venue-boardcafe | The sign icon looks like a grey checker placeholder. A giant die is cut at the left edge. |

## Daniel's extra findings (2026-11-25)

| Shot | Finding |
| --- | --- |
| all HUD shots | The "Today 0/90" chip looks awkward in its position. |
| all HUD shots | The Plus next to the ticket count is off-centre in its circle. |
| all HUD shots | The Spin button at the bottom is in an awkward position. |
| venue-boardcafe | The game tables are empty. A player cannot see that board games are played there. |

## Why the gate missed them

1. The diff only finds change. It cannot find a problem that both captures share.
2. The shot list chose easy states (forfeit, crash, empty) over the states players see most.
3. The venue cameras came from a script, not from a design pass.
4. M3 (outside the screen) measures the content rects, not the panel frame.
5. No check reads copy for truth ("Best value") or for meaning ("50/50").
6. No check flags empty space, darkness or a placeholder image.
