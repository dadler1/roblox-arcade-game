# Dry run of the new UI gate (2026-11-03, session ui-process)

The new rubric (R1 to R10, `.claude/agents/ui-reviewer.md`) was applied to the HUD as published on 2026-11-03 (git `HEAD`, before the HUD rebalance) and to the rebalanced HUD in the working tree, and to the aura plate. No Studio was used (the card forbids it), so only the lines that a number from code can settle were scored; the others are listed as **not measured**, which under the gate's NOT VERIFIED rule means this is not a "ship" verdict for either.

How the `HEAD` column was produced: the new specs were run in a scratch copy of the tree with the `HEAD` versions of `Config.luau`, `DoorLayout.luau`, `DrawnIcons.luau` and `AuraLayout.luau`. The fixed column is the working tree (session hud-balance's uncommitted rebalance).

## HUD

| Line | Daniel's complaint | `HEAD` | Fixed HUD | Evidence |
| --- | --- | --- | --- | --- |
| R1 sibling size | "the aura oval is much bigger than the ticket count" | **FAIL**: ticket readout 168x48; the aura chip was 96 to 176 wide and 64 tall on a tablet (33% taller, up to 43% narrower) | pass: both 136x44, 8 px apart, left edges equal, the + as tall as the readout | `siblingparity.spec`: "aura chip width 96 is within 10% of the ticket readout's 168", "aura chip height 64 is within 10% of the ticket readout's 48" |
| R2 label parity | "some doors have a word and some do not", "Spin!'s word sits low" | **FAIL**: Gift and Help had no word (5 of 7 doors labelled) | pass: 7 of 7, words share a baseline per row, art + word row + badge fit each box so a count cannot push a word | `siblingparity.spec`: "door gift has a word", "door help has a word", "every door has exactly one word (got 5, expected 7)" |
| R3 icon weight | "the check mark in the Daily Gift is small and thin" | **FAIL**: the tick was 0.15 of its square thick (mark floor 0.2), against a 0.22 plus beside it | pass: tick and plus 0.22 | `iconweight.spec`: "tick stands alone as a badge so it is bold (0.150, floor 0.20)" |
| R4 centring, negative space | "the ticket count had empty room" | not measured (needs `execute_luau` centres) | not measured | needs Studio |
| R5 safe placement | "invasive pop-up" | not measured here; the banner's placement is held by session dismiss-x's `tournamentlayout.spec` | not measured here | needs Studio |
| R6 X on dismissibles | "every optional widget needs an exit button" | not measured here; held by `closelayout.spec` and the audit in `docs/ui/dismiss-x.md` | same | session dismiss-x |
| R7 same game, R8 mockup match | "the lit caps are gone" | **not measured**: no `docs/ui/hud-doors-mockup-<device>.png` or `-built-` capture exists | not measured | the compare step is new; the first card through the gate saves the images |
| R9 numbers that must hold | n/a | the existing brief has no such list | n/a | the new brief template requires one |
| R10 words | n/a | not measured | not measured | needs the live GUI |

Result: R1, R2 and R3 reproduce three of Daniel's complaints on the published HUD by number, and pass on the rebalanced one. Verdict for both: **NOT VERIFIED** (R4 to R10 need Studio and the contact sheet).

## Aura plate (world plate over a head, `Config.Aura.Tag`, `AuraLayout`)

| Line | Finding | Evidence |
| --- | --- | --- |
| R1 sibling size | **Finding.** The full plate is 168x62 over a default name tag that is 40 px tall (the plate is 55% taller) and the plain plate is 120x40. Nothing declares why the plate may outweigh the name it labels; the old brief only sets the gap. | `Config.Aura.Tag.Shapes`, `Spacer = 40` |
| R2 label parity | Pass in code after the aura-plate session's uncommitted change: the plate carries the word AURA (a drawn word, not the flame emoji) beside its number; the starter title row is Mist grey for everyone. | `AuraLayout.titleTier(0)` |
| R3 icon weight | Pass for the plate (it now carries drawn type, "AURA", not an icon). Gap found: the HUD aura chip still takes its flame from `UI.icon("flame")` (`AuraChip.luau`), an `Icons` glyph that `iconweight.spec` cannot see. **Follow-up:** make the flame a `DrawnIcons` kind so R3 holds it. | `AuraTags.luau` word label; `AuraChip.luau` `UI.icon("flame", ...)` |
| R4 to R10 | Not measured (needs the world capture). | |

Result: the gate flags the plate's proportion to its sibling (R1) by number and names the one gap the specs cannot yet see (the flame is not a drawn icon). Verdict: **NOT VERIFIED**.

## What the gate would have changed

Daniel's HUD complaints were all on a screen whose per-element specs passed. The first three are now caught offline before a reviewer opens Studio; the rest need the contact sheet, which only exists once a card has gone through the new Part 2.
