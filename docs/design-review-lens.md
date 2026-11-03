# Design review lens (from Anthropic's frontend-design skill)

Daniel asked that every visual change be reviewed with Anthropic's `frontend-design` skill. That skill is web-oriented and was **not loadable in the main session on 2026-11-02** (it is in the plugin directory but not in the session's skill list). Until it loads, this page is a paraphrase of its principles, mapped to a Roblox game. **When the real skill is available, invoke it (`Skill: frontend-design`) and let it override this page**; run the checklist below either way.

Applies to: every change to UI screens, HUD, signs, world text, art direction, menus, wheels and results. Reviewers (`ui-reviewer`, `playtester`, `code-reviewer` on visual cards) and the main session run it after the change and name the findings in the report. It complements `hangout-ui-style` (the tokens) and `docs/venue-aesthetic-map.md` (the zone look).

## The lens, as questions

1. **Grounded in the subject.** Is each visual choice drawn from the world it belongs to (a 1980s arcade: neon tube, CRT glow, marquee bulbs, ticket stubs, carpet patterns), not from a generic UI kit? Does the zone's sub-aesthetic say this colour, plate or material belongs here (look the zone up in `docs/venue-aesthetic-map.md`; data in `src/shared/ZoneAesthetics.luau`)?
2. **One characteristic hero.** Does the screen or view open with the most characteristic element of its subject (the wheel with its prizes, the arena stage, the marquee), instead of a default treatment such as a big number on a gradient?
3. **Typography.** One or two clearly distinct families, a deliberate size scale (not many near-identical sizes), short lines, no all-caps everywhere, no accenting a single word of every heading, no needless small label above every piece of content.
4. **Structure carries meaning.** Borders, dividers, badges and numbering encode information (a real sequence, a rarity, a state). Decoration that means nothing is removed.
5. **Motion is sparing and responsive.** One orchestrated moment (the wheel slowing, the reveal) beats scattered wiggles; motion answers a user action; reduced-motion and the 3 Hz flash limit are respected.
6. **Copy speaks to the player.** Active voice, short, kid-friendly, errors and empty states that guide ("Not enough tickets: win 20 more at Snake"), not blame.
7. **Process: tokens first, then critique.** Before building, write a compact token set (colour, type, spacing, principles) and check it against the brief for generic defaults; after building, critique the result against that set and fix, instead of shipping the first version.
8. **One palette.** Every colour in the world and the UI is a token of `src/shared/VenuePalette.luau` (`docs/venue-palette.md`): large surfaces use base or soft-surface tokens only, neon and identity colours are small, cyan is a thin glow and never a floor, wall or body, gold means tickets, the primary UI action is Coral. A raw colour, a second cyan or teal, or a pastel wash on a large surface is a finding on question 8 (and `tests/specs/venuepalette.spec.luau` fails it).
9. **Quality floor.** Works at all three sizes, visible focus/selection, accessible contrast, harmonious colour, no overlap (see the no-overlap protocol).
10. **Generic defaults to avoid** (the skill lists these AI-design clichés): the same cream-and-terracotta palette on everything, identical card grids, eyebrow labels on every heading, gradient hero numbers, decorative icons without meaning. **Check on our own work:** cream with coral is no zone's look any more (Daniel, 2026-11-02: the Prize Hall is dimmed and restyled to match the arcade, and no room gets cream; `docs/venue-aesthetic-map.md`); if a cream or cream-and-coral plate or palette appears anywhere, treat it as this cliché.

## How to report

List each question as pass / finding with the screenshot or file. A finding on questions 1, 4, 8 or 9 is a Major; on others a Minor. Add a row to `docs/quality-lessons.md` when Daniel's feedback exposes a gap in this lens.
