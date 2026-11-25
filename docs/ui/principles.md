# UI and UX principles

Date: 2026-11-25. Audience: players aged 9 to 15. A reviewer runs each test on one screenshot. This file applies the findings in `PR2` and does not replace the style rules in `PR1`. If the two files disagree, `PR1` wins.

## How to measure

- Scale the screenshot to the logical viewport first: 750x381, 401x778, 1375x1032, or the desktop capture size.
- The safe areas are 750x323, 401x720 and 1375x974 (`PR1`).
- "px" means a logical pixel. "(house number)" means a proposal from this file with no source for the number.
- A test applies only when its subject is in the shot. Report "not applicable" in other cases.
- Limit of the research: we did not open screenshots of live top games. Evidence about those games comes only from examples in `S01`, `S05` and `S06`.

## 1. State of the shot

| Id | Rule | Test (one screenshot) | Groups | Sources |
| --- | --- | --- | --- | --- |
| P01 | A review shot must show the state that shows the real experience. | Pass if the shot has none of these: a forfeit or `+0` result, a crash at score 0, an empty state as the only goals shot, only exit buttons, a missing current item. A separate shot named "empty" or "error" is exempt. (house list) | HUD, Panels, Games, Venue | PR2 |

## 2. Hierarchy, grouping and grid

| Id | Rule | Test (one screenshot) | Groups | Sources |
| --- | --- | --- | --- | --- |
| P02 | A screen must have one clear primary action in easy reach. | Pass if a panel has exactly 1 coral button (a HUD has 0 or 1). On a phone, its centre must be below the top 20% of the safe height (house number) and outside the control corners. | HUD, Panels, Games | PR1, S03, S09, S28 |
| P03 | Related items must sit closer together than unrelated items. | Pass if each gap between groups is at least 1.5 times the largest gap inside a group (house number). | HUD, Panels, Games | S01, S10, S24 |
| P04 | Each element and HUD widget must align to a shared grid. | Pass if each one shares an edge or a centre line, within 2 px (house number), with another element or the 12 px margin. | HUD, Panels, Games | PR1, S11, S24 |
| P05 | Sibling controls must keep one order on all devices. | Pass if the HUD icons read Help, Battle, Emotes, Style, left to right and then top to bottom (house order from the landscape build). | HUD | PR1, S16 |

## 3. Phones: safe area and thumbs

| Id | Rule | Test (one screenshot) | Groups | Sources |
| --- | --- | --- | --- | --- |
| P06 | The full frame of each panel must stay inside the safe area. | Pass if all 4 borders show, each at least 8 px (house number) inside the safe area. | Panels, Games | PR1, S04, S24 |
| P07 | A control must not cover another control, a device control or world sign text. | Pass if the overlap area is 0 px between custom UI and the thumbstick, the jump button, other controls and sign text. A named layer from `PR1` is exempt. | HUD, Games, Venue | PR1, S02, S03 |
| P08 | Each tap target must be large and separate. | Pass if each target is at least 44x44 px with at least 8 px to the next target. | HUD, Panels, Games, Venue | PR1, S21, S22, S23, S28 |

## 4. Signifiers and meaning

| Id | Rule | Test (one screenshot) | Groups | Sources |
| --- | --- | --- | --- | --- |
| P09 | Each control must look pressable and say what it does. | Pass if each tappable item has a filled body or kit sticker outline and a visible word (the close X is exempt), and no static item uses that style. | HUD, Panels, Games | PR1, S01, S12, S13 |
| P10 | Each number, count and label must have a clear meaning and match the game state. | Pass if each number has a unit icon or word within 8 px (house number), and no fact is false (captured pieces at match start are 0, each door sign names a zone that exists). | HUD, Panels, Games, Venue | PR2, S16 |

## 5. Space and centring

| Id | Rule | Test (one screenshot) | Groups | Sources |
| --- | --- | --- | --- | --- |
| P11 | A panel must fit its content, with margin and without large empty bands. | Pass if each inner margin is at least 12 px, and no empty band (also under the last element) is more than 20% of the panel height (house number). | Panels, Games | PR1, PR3 |
| P12 | A single glyph must look centred in its circle or square. | Pass if the glyph box centre is within 1 px (house number) of the shape centre. An asymmetric glyph with a recorded optical offset is exempt. | HUD, Panels, Games | PR1, S25 |

## 6. Copy and truthful offers

| Id | Rule | Test (one screenshot) | Groups | Sources |
| --- | --- | --- | --- | --- |
| P13 | Copy must be short and plain. | Pass if the HUD shows only 1 word for each door, a toast has at most 6 words, a menu title 3, a panel 20, and a sentence in play 8. Names and numbers do not count. | HUD, Panels, Games | PR1, S17, S27 |
| P14 | Each button label and item name must show in full. | Pass if 0 button labels wrap or truncate, and each item shows its full name, including the size word. (house rule for one line) | Panels, Games | PR1, PR2, S06 |
| P15 | A value claim must be true, and an offer must not apply pressure. | Pass if "Best value" is absent or marks the one pack with strictly the most units for each price unit, and no paid item has a countdown, a "save" claim or guilt text. | Panels | PR4, S18, S29, S30, S31 |
| P16 | A paid random item must show its odds before the player spends. | Pass if the screen shows each outcome with a percent (total 100%), or a button labelled "Odds", "Info" or "Details" before the spend button. A bare `i` icon fails. | Panels, Venue | PR4, S07, S29 |

## 7. Readability

| Id | Rule | Test (one screenshot) | Groups | Sources |
| --- | --- | --- | --- | --- |
| P17 | Screen text must be large, with few sizes. | Pass if all screen text on a phone is at least 16 px and each surface has at most 3 text sizes. | HUD, Panels, Games | PR1, S09, S14 |
| P18 | All capitals and pixel fonts must stay out of help text. | Pass if each all-capitals string has at most 2 words, and no string of more than 2 words uses a pixel font (house number for the pixel font). | HUD, Panels, Games, Venue | S14, S26 |
| P19 | Text and controls must stand out from the background. | Pass if text under 24 px has a contrast of at least 4.5:1, and larger text, control edges and key icons have at least 3:1. | HUD, Panels, Games, Venue | PR1, S19, S20, S22 |

Note on `P17`: the 16 px floor is a project rule. Apple gives an iOS default of 17 pt and a minimum of 11 pt (`S23`). Xbox gives a mobile minimum that grows with screen density (`S26`), which can be higher than 16 px.

## 8. Rewards and empty states

| Id | Rule | Test (one screenshot) | Groups | Sources |
| --- | --- | --- | --- | --- |
| P20 | A reward screen must show the gain, then the next goal, then one action. | Pass if the gain with its currency icon is the largest number, a next goal shows progress as "x of y" or a bar, and exactly 1 button is coral. | Panels, Games | PR1, PR4, S01, S35 |
| P21 | An empty state must say why it is empty and give a path to fill it. | Pass if it shows a reason of at most 8 words and 1 button that starts the task, and the panel passes `P11`. | Panels, Games | PR3, S15 |

## 9. Venue views

`S34` argues that a composed frame does not guide a player in a real level. Thus `P22` judges only the review shot. The verifier must also check the view from the zone entry.

| Id | Rule | Test (one screenshot) | Groups | Sources |
| --- | --- | --- | --- | --- |
| P22 | A venue view must frame the hero object of the zone. | Pass if the hero shows whole and from its front, covers at least 15% of the frame, no foreground object covers more than 25% (house numbers), and no edge cuts a sign or large prop. | Venue | PR2, PR3, S32, S34 |
| P23 | Props must show what a player does there. | Pass if each activity station in view has its object (a board game on each game table, food at each stall, prizes at each wheel), so 0 stations are bare. | Venue | PR2, PR3, S05, S32 |
| P24 | Light must make the space and the hero easy to see. | Pass if mean brightness is at least 50 of 255 (house number, not calibrated) and the hero is brighter than that mean. | Venue | S08, S32, S33 |
| P25 | A venue view must look finished and alive. | Pass if there are 0 placeholder icons or default grey surfaces, no bare wall or floor area is more than 40% of the frame (house number), and no 2 adjacent NPCs share both build and hair. | Venue | PR2, PR3 |

Calibrate `P24` on the `finalB` shots: `venue-partyroom` must fail and `venue-arcade` must pass.

## Finding area -> rule ids

| Finding area (`PR2`) | Shots | Rule ids |
| --- | --- | --- |
| Forfeit result with +0 | results-land, results-tab | P01, P20 |
| Crash screen at score 0 | arcade-land, arcade-port | P01 |
| Clash without panel, opponent or aura | clash-land | P01 |
| Goals empty state in a large panel | goals-land | P01, P11, P21 |
| 3 wheels, 4th wheel absent | wheel-menu-land | P01 |
| Panel frame off the bottom | board-land, arcade-land | P06 |
| Wheel touches the bottom, empty area under buttons | wheel-reveal-land | P11 |
| Large empty space in panels | wheel-reveal-tab, shop-tab, results-tab, goals-land, shop-port | P11 |
| Price button wraps, pack name lost | shop-port | P14 |
| HUD icons on the PRIZES sign | hud-tab, venue-lobby | P07 |
| HUD icon order changes | hud-port | P05 |
| Steering wheel over Jump and Spin | venue-raceway | P07, P08 |
| False "Best value" badge | shop shots | P15 |
| "50/50" has no meaning | HUD shots | P10 |
| Uppercase pixel help text | board-land | P13, P18 |
| Captured count at match start | board-land | P10 |
| Lobby: outside wall and empty floor | venue-lobby | P22, P25 |
| Prize Hall: wall and benches only | venue-prizehall | P22, P23 |
| Camera inside a cabinet | venue-raceway | P22 |
| Backs of crowd through glass, same NPCs | venue-arcade | P22, P25 |
| Dark, empty room, cut neon shape | venue-partyroom | P22, P24, P25 |
| Dark corridor, bare walls, distant cabinets | venue-videoalley | P22, P24, P25 |
| Bare concrete, no stalls, annex door | venue-foodcourt | P10, P23, P25 |
| Placeholder sign icon, cut die | venue-boardcafe | P22, P25 |
| "Today 0/90" chip position | HUD shots | P04, P13 |
| Plus off-centre | HUD shots | P12 |
| Spin button position | HUD shots | P04, P07 |
| Empty game tables | venue-boardcafe | P23 |

## Sources

Project documents:

- `PR1`: `.claude/skills/hangout-ui-style/SKILL.md`
- `PR2`: `docs/reviews/gate-shots-po-eyes-2026-11-25.md`
- `PR3`: `docs/design-review-lens.md`
- `PR4`: `.claude/skills/player-motivation/SKILL.md`

Web pages, all opened on 2026-11-25. `S15` and `S30` have titles from search results.

| Id | Title | URL |
| --- | --- | --- |
| S01 | Roblox: UI and UX design | https://create.roblox.com/docs/production/game-design/ui-ux-design |
| S02 | Roblox: Position and size UI objects | https://create.roblox.com/docs/ui/position-and-size |
| S03 | Roblox: cross-platform design | https://create.roblox.com/docs/ui/cross-platform-design |
| S04 | Roblox: ScreenInsets | https://create.roblox.com/docs/reference/engine/enums/ScreenInsets.md |
| S05 | Roblox: onboarding techniques | https://create.roblox.com/docs/production/game-design/onboarding-techniques |
| S06 | Roblox: Monetization foundations | https://create.roblox.com/docs/production/game-design/monetization-foundations |
| S07 | Roblox: paid random items | https://create.roblox.com/docs/production/monetization/paid-random-items |
| S08 | Roblox: Construct your world | https://create.roblox.com/docs/tutorials/curriculums/environmental-art/construct-your-world |
| S09 | NN/g: Visual Hierarchy in UX: Definition | https://www.nngroup.com/articles/visual-hierarchy-ux-definition/ |
| S10 | NN/g: Proximity Principle in Visual Design | https://www.nngroup.com/articles/gestalt-proximity/ |
| S11 | NN/g: grids in interface designs | https://www.nngroup.com/articles/using-grids-in-interface-designs/ |
| S12 | NN/g: Icon Usability | https://www.nngroup.com/articles/icon-usability/ |
| S13 | NN/g: Beyond Blue Links: Making Clickable Elements Recognizable | https://www.nngroup.com/articles/clickable-elements/ |
| S14 | NN/g: Typography for Glanceable Reading: Bigger Is Better | https://www.nngroup.com/articles/glanceable-fonts/ |
| S15 | NN/g: Designing Empty States in Complex Applications | https://www.nngroup.com/articles/empty-state-interface-design/ |
| S16 | NN/g: ten usability heuristics | https://www.nngroup.com/articles/ten-usability-heuristics/ |
| S17 | NN/g: Children's UX: Usability Issues in Designing for Young People | https://www.nngroup.com/articles/childrens-websites-usability-issues/ |
| S18 | NN/g: Deceptive Patterns in UX | https://www.nngroup.com/articles/deceptive-patterns/ |
| S19 | W3C: Understanding contrast (minimum) | https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html |
| S20 | W3C: Understanding non-text contrast | https://www.w3.org/WAI/WCAG22/Understanding/non-text-contrast.html |
| S21 | W3C: Understanding target size (minimum) | https://www.w3.org/WAI/WCAG22/Understanding/target-size-minimum.html |
| S22 | Android: make apps more accessible | https://developer.android.com/guide/topics/ui/accessibility/apps |
| S23 | Apple HIG: Designing for games (data page) | https://developer.apple.com/tutorials/data/design/human-interface-guidelines/designing-for-games.json |
| S24 | Apple HIG: Layout (data page) | https://developer.apple.com/tutorials/data/design/human-interface-guidelines/layout.json |
| S25 | Apple HIG: Icons (data page) | https://developer.apple.com/tutorials/data/design/human-interface-guidelines/icons.json |
| S26 | Xbox Accessibility Guideline 101 | https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101 |
| S27 | Game Accessibility Guidelines: simple clear language | https://gameaccessibilityguidelines.com/use-simple-clear-language/ |
| S28 | Hoober: Design for Fingers, Touch, and People, Part 1 | https://www.uxmatters.com/mt/archives/2017/03/design-for-fingers-touch-and-people-part-1.php |
| S29 | FTC: Tips from the HoYoverse settlement | https://www.ftc.gov/business-guidance/blog/2025/01/level-tips-businesses-ftcs-settlement-genshin-impact-developer-hoyoverse |
| S30 | Deloitte: ASA and CAP guidance on in-game purchases | https://legalbriefs.deloitte.com/post/102hfov/apps-gaming-asa-and-cap-publish-new-guidance-on-responsible-in-game-purchases |
| S31 | Lewis Silkin: CAP updates guidance on in-game purchases | https://www.lewissilkin.com/insights/2024/06/13/cap-updates-guidance-on-in-game-purchases-102j9zr |
| S32 | Unity: Level design basics | https://unity.com/blog/level-design-basics |
| S33 | The Level Design Book: Lighting | https://book.leveldesignbook.com/process/lighting |
| S34 | The Level Design Book: Composition | https://book.leveldesignbook.com/process/blockout/massing/composition |
| S35 | Kivetz and others: goal-gradient abstract | https://ideas.repec.org/p/feb/natura/00658.html |
