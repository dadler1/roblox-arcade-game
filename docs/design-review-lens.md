# Design review lens (from Anthropic's frontend-design skill)

Daniel asked that every visual change be reviewed with Anthropic's `frontend-design` skill. When the real skill is available, invoke it (`Skill: frontend-design`) and let it override this page; until then this is a paraphrase of its principles, mapped to a Roblox game. The lens judges taste. The measurable checks (sibling parity, label baseline, icon weight, X on every dismissible, safe placement) are the rubric R1 to R10 in `.claude/agents/ui-reviewer.md`, run on the contact sheet; this page does not repeat them.

Applies to every change to a screen, HUD, sign, world text, art direction, menu, wheel or result. Reviewers (`ui-reviewer`, `playtester`, `code-reviewer` on visual cards) and the main session run it after the change and report each question as pass or finding, with the screenshot or file.

## The lens, as questions

1. **Grounded in the subject.** Is each choice drawn from the world it belongs to (1980s arcade: neon tube, CRT glow, marquee bulbs, ticket stubs, carpet), not a generic UI kit? Does the zone's sub-aesthetic (`docs/venue-aesthetic-map.md`, data in `src/shared/ZoneAesthetics.luau`) say this colour, plate or material belongs here?
2. **One characteristic hero.** Does the view open with the most characteristic element of its subject (the wheel with its prizes, the arena stage, the marquee), not a default such as a big number on a gradient?
3. **Typography.** One or two distinct families, a deliberate size scale, short lines, no all-caps everywhere, no needless small label above every piece of content.
4. **Structure carries meaning.** Borders, dividers, badges and numbering encode information (a sequence, a rarity, a state). Meaningless decoration is removed.
5. **Motion is sparing and responsive.** One orchestrated moment beats scattered wiggles; motion answers an action; reduced motion and the 3 Hz flash limit are respected.
6. **Copy speaks to the player.** Active, short, kid-friendly; errors and empty states guide ("Not enough tickets: win 20 more at Snake"), not blame.
7. **Tokens first, then critique.** Before building, write a compact token set (colour, type, spacing, principles); after building, critique the result against it instead of shipping the first version.
8. **One palette.** Every colour is a token of `src/shared/VenuePalette.luau` (`docs/venue-palette.md`): large surfaces use base or soft tokens, neon and identity colours are small, cyan is a thin glow never a floor, wall or body, gold means tickets, the primary UI action is Coral. A raw colour, a second cyan or teal, a pastel wash or a cream plate anywhere is a finding (`tests/specs/venuepalette.spec.luau` fails raw colours).
9. **Quality floor.** Works at all three sizes, visible focus and selection, accessible contrast, harmonious colour, no overlap.
10. **Generic defaults to avoid.** Identical card grids, eyebrow labels on every heading, gradient hero numbers, decorative icons without meaning, thin icons beside heavy ones.
11. **Belongs to the same game.** Put the new thing on the contact sheet next to what already exists: would a player think one studio made all of it?
12. **Says what it does.** Every door, sign and button label answers "what happens if I press or enter this?" in a child's words (Battle, not Arena); a label two people could read two ways is a finding. No tooltip repeats its label.
13. **Every object has a reason.** In a room each prop has a function and a place (a real seat, a bin by a snack stop), spacing and no overlap with its neighbours, and it is sized for the tallest avatar; a plate or plaque has one hierarchy (a large title above, the number below), not a flat pill. Random scatter, floating decoration and coplanar overlaps are findings.
14. **Populated and complete.** A social space has its people (DJ, dancers, sitters, a mixed crowd in presentation and skin tone), a venue has a closed roof and clear doorways (`Config.Venue.DoorClearance`), and every interactive thing has its prompt.

## How to report
A finding on questions 1, 4, 8, 9, 11, 12, 13 or 14 is a Major; on others a Minor. When Daniel's feedback exposes a gap in this lens, add a row to `docs/quality-lessons.md`.
